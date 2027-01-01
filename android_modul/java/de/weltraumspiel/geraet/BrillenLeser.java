package de.weltraumspiel.geraet;

import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.hardware.usb.UsbConstants;
import android.hardware.usb.UsbDevice;
import android.hardware.usb.UsbDeviceConnection;
import android.hardware.usb.UsbEndpoint;
import android.hardware.usb.UsbInterface;
import android.hardware.usb.UsbManager;
import android.hardware.usb.UsbRequest;
import android.os.Build;
import android.os.Process;
import android.os.SystemClock;

import java.nio.ByteBuffer;
import java.util.ArrayDeque;
import java.util.Locale;
import java.util.concurrent.TimeoutException;

/**
 * Liest die Kopfhaltung der VITURE-Brille in einem eigenen Faden.
 *
 * Datenformat der VITURE Pro 2 nach dem Projekt viture-v2 (Holger Bartnick, MIT-Lizenz): 64-Byte-Pakete ueber HID,
 * alles little-endian: Kennung 0x0010, Nachricht, Laenge, Summe der Nutzdaten, Nutzdaten.
 */
class BrillenLeser {
	private static final int HERSTELLER = 0x35CA;
	private static final byte[] AN = { 0x10, 0x00, 0x01, 0x03, 0x02, 0x00, 0x03, 0x00, 0x01, 0x02 };
	private static final byte[] AUS = { 0x10, 0x00, 0x01, 0x03, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00 };
	private static final int KENNUNG = 0x0010;
	private static final int LAGE = 0x7308;

	private static final int OHNE = 1;
	private static final int FRAGT = 2;
	private static final int VERBINDET = 3;
	private static final int VERBUNDEN = 4;
	private static final int GESTOERT = 5;

	/** So viele Lesewuensche liegen immer bereit. Kommt die App beim Laden kurz nicht nach, geht so nichts verloren. */
	private static final int VORRAT = 12;
	/** Nach so langer Stille (ms) bekommt die Brille den Startbefehl noch einmal. */
	private static final int STILLE = 400;
	private static final int STARTS = 5;

	private final Context context;
	private volatile boolean gewuenscht = false;
	private Thread faden = null;
	private Thread vorher = null;
	private final Object sperre = new Object();
	/** Zustand, Zaehler, Quaternion w x y z, wie oft die Brille sich am USB angemeldet hat. */
	private final float[] werte = { 0, 0, 1, 0, 0, 0, 0 };
	/** Android vergibt jedem neu angemeldeten Geraet einen neuen Namen. */
	private volatile String name = "";
	private volatile int angemeldet = 0;
	private volatile boolean gefragt = false;
	private volatile boolean mitVorrat = Build.VERSION.SDK_INT >= 26;
	private final ArrayDeque<String> protokoll = new ArrayDeque<>();
	private final long start = SystemClock.elapsedRealtime();
	private int zuletztGemeldet = -1;
	private volatile boolean abgerissen = false;

	BrillenLeser(Context context) {
		this.context = context;
	}

	// ---------------------------------------------------------------- Von aussen

	void lesen(boolean an) {
		notieren(an ? "eingeschaltet" : "ausgeschaltet");
		gewuenscht = an;
		gefragt = false;
		anhalten();
		if (an) {
			starten();
		}
	}

	void pause() {
		if (gewuenscht) {
			notieren("App im Hintergrund");
		}
		anhalten();
	}

	void weiter() {
		if (gewuenscht) {
			starten();
		}
	}

	float[] werte() {
		synchronized (sperre) {
			return werte.clone();
		}
	}

	/** Die letzten Ereignisse mit Sekunden seit dem Start, fuer den Bericht. */
	String protokoll() {
		synchronized (protokoll) {
			StringBuilder s = new StringBuilder();
			for (String z : protokoll) {
				s.append(s.length() == 0 ? "" : "\n").append(z);
			}
			return s.toString();
		}
	}

	private void notieren(String was) {
		synchronized (protokoll) {
			// Scheitert es immer wieder gleich, stuende sonst bald nur noch das darin und nicht mehr, womit es anfing.
			int nr = protokoll.size();
			for (String z : protokoll) {
				if (nr-- <= 4 && z.endsWith("  " + was)) {
					return;
				}
			}
			protokoll.add(String.format(Locale.ROOT, "%.1f s  %s", (SystemClock.elapsedRealtime() - start) / 1000.0, was));
			while (protokoll.size() > 60) {
				protokoll.remove();
			}
		}
	}

	// ---------------------------------------------------------------- Faden

	private synchronized void starten() {
		if (faden != null) {
			return;
		}
		final Thread alt = vorher;
		faden = new Thread(() -> {
			try {
				// Der vorige Faden schaltet die Brille noch ab und gibt sie frei.
				if (alt != null) {
					alt.join(1500);
				}
				lauf();
			} catch (InterruptedException ex) {
				// Angehalten
			}
		}, "Brille");
		faden.setDaemon(true);
		faden.start();
	}

	private synchronized void anhalten() {
		if (faden != null) {
			faden.interrupt();
			vorher = faden;
			faden = null;
		}
		synchronized (sperre) {
			werte[0] = 0;
		}
		zuletztGemeldet = -1;
	}

	/** Ein beendeter Faden darf den Zustand nicht mehr aendern. */
	private synchronized void melden(int z) {
		if (Thread.currentThread() != faden) {
			return;
		}
		synchronized (sperre) {
			werte[0] = z;
		}
		if (z != zuletztGemeldet) {
			zuletztGemeldet = z;
			notieren(new String[] { "", "keine Brille", "Erlaubnis fehlt", "verbindet", "verbunden", "gestoert" }[z]);
		}
	}

	/** Sucht die Brille, holt die Erlaubnis und liest, bis der Faden beendet wird. */
	private void lauf() throws InterruptedException {
		vorrangGeben();
		while (!Thread.currentThread().isInterrupted()) {
			int warten = 500;
			try {
				UsbManager um = (UsbManager) context.getSystemService(Context.USB_SERVICE);
				UsbDevice d = um == null ? null : suchen(um);
				if (d != null && !d.getDeviceName().equals(name)) {
					// Neu angemeldet, auch wenn sie nur so kurz weg war, dass es hier niemand gesehen hat: Die Erlaubnis gilt nicht mehr.
					name = d.getDeviceName();
					angemeldet++;
					gefragt = false;
					abgerissen = false;
					notieren("Brille angemeldet als " + name + ", Anschluesse " + d.getInterfaceCount());
				}
				if (d == null) {
					gefragt = false;
					melden(OHNE);
				} else if (!um.hasPermission(d)) {
					melden(FRAGT);
					if (!gefragt) {
						gefragt = true;
						notieren("Android nach Erlaubnis gefragt");
						fragen(um, d);
					}
					warten = 300;
				} else {
					melden(VERBINDET);
					auslesen(um, d);
					if (!Thread.currentThread().isInterrupted()) {
						melden(GESTOERT);
					}
				}
			} catch (InterruptedException ex) {
				throw ex;
			} catch (Exception ex) {
				notieren(ex.toString());
				melden(GESTOERT);
			}
			Thread.sleep(warten);
		}
	}

	/** Beim Warp laden mehrere Faeden gleichzeitig. Dieser hier braucht fast nichts, muss aber immer drankommen. */
	void vorrangGeben() {
		Process.setThreadPriority(Process.THREAD_PRIORITY_URGENT_DISPLAY);
	}

	void fragen(UsbManager um, UsbDevice d) {
		Intent antwort = new Intent("de.weltraumspiel.BRILLE").setPackage(context.getPackageName());
		um.requestPermission(d, PendingIntent.getBroadcast(context, 0, antwort, Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0));
	}

	private static UsbDevice suchen(UsbManager um) {
		for (UsbDevice d : um.getDeviceList().values()) {
			for (int i = 0; d.getVendorId() == HERSTELLER && i < d.getInterfaceCount(); i++) {
				if (d.getInterface(i).getInterfaceClass() == UsbConstants.USB_CLASS_HID) {
					return d;
				}
			}
		}
		return null;
	}

	// ---------------------------------------------------------------- Lesen

	private void auslesen(UsbManager um, UsbDevice d) throws InterruptedException {
		UsbInterface anschluss = null;
		UsbEndpoint rein = null;
		UsbEndpoint raus = null;
		for (int i = 0; i < d.getInterfaceCount() && anschluss == null; i++) {
			UsbInterface f = d.getInterface(i);
			rein = null;
			raus = null;
			for (int k = 0; k < f.getEndpointCount(); k++) {
				UsbEndpoint e = f.getEndpoint(k);
				if (e.getType() == UsbConstants.USB_ENDPOINT_XFER_INT) {
					if (e.getDirection() == UsbConstants.USB_DIR_IN) {
						rein = e;
					} else {
						raus = e;
					}
				}
			}
			if (f.getInterfaceClass() == UsbConstants.USB_CLASS_HID && rein != null && raus != null) {
				anschluss = f;
			}
		}
		if (anschluss == null) {
			notieren("Anschluss der Brille nicht gefunden");
			return;
		}
		UsbDeviceConnection v = um.openDevice(d);
		if (v == null) {
			notieren("Brille laesst sich nicht oeffnen");
			return;
		}
		int gelesen = 0;
		try {
			if (!v.claimInterface(anschluss, true)) {
				notieren("Anschluss der Brille ist belegt");
				return;
			}
			if (abgerissen) {
				// Loest einen Anschluss, der nach einem Fehler gesperrt ist.
				v.controlTransfer(0x02, 0x01, 0, rein.getAddress(), null, 0, 100);
				v.controlTransfer(0x02, 0x01, 0, raus.getAddress(), null, 0, 100);
			}
			gelesen = mitVorrat ? lesenMitVorrat(v, rein, raus) : lesenEinzeln(v, rein, raus);
			if (Thread.currentThread().isInterrupted()) {
				v.bulkTransfer(raus, AUS, AUS.length, 100);
			} else {
				// Aus, damit der naechste Versuch ganz von vorn beginnt.
				abgerissen = true;
				notieren("Keine Werte mehr nach " + gelesen + " Werten");
				v.bulkTransfer(raus, AUS, AUS.length, 100);
			}
		} finally {
			v.releaseInterface(anschluss);
			v.close();
			if (gelesen == 0 && Build.VERSION.SDK_INT >= 26 && !Thread.currentThread().isInterrupted()) {
				mitVorrat = !mitVorrat; // Ging es so gar nicht, dann beim naechsten Mal auf dem anderen Weg.
			}
		}
	}

	/** Mehrere Lesewuensche liegen gleichzeitig beim System. Liefert, wie viele Werte ankamen, sobald laenger keine mehr kommen. */
	private int lesenMitVorrat(UsbDeviceConnection v, UsbEndpoint rein, UsbEndpoint raus) throws InterruptedException {
		UsbRequest[] wuensche = new UsbRequest[VORRAT];
		ByteBuffer[] puffer = new ByteBuffer[VORRAT];
		int offen = 0;
		int gelesen = 0;
		byte[] p = new byte[64];
		try {
			for (int i = 0; i < VORRAT; i++) {
				wuensche[i] = new UsbRequest();
				puffer[i] = ByteBuffer.allocateDirect(64);
				if (!wuensche[i].initialize(v, rein)) {
					return gelesen;
				}
				wuensche[i].setClientData(i);
				if (!wuensche[i].queue(puffer[i])) {
					return gelesen;
				}
				offen++;
			}
			int starts = 0;
			long zuletzt = 0;
			while (!Thread.currentThread().isInterrupted()) {
				long jetzt = SystemClock.elapsedRealtime();
				if (starts == 0 || jetzt - zuletzt > STILLE) {
					if (++starts > STARTS) {
						break;
					}
					v.bulkTransfer(raus, AN, AN.length, 250);
					zuletzt = SystemClock.elapsedRealtime();
				}
				UsbRequest r;
				try {
					r = v.requestWait(100);
				} catch (TimeoutException ex) {
					continue;
				}
				if (r == null) {
					Thread.sleep(20); // Fehler. Ist die Brille weg, endet es nach STARTS Versuchen.
					continue;
				}
				offen--;
				int nr = (Integer) r.getClientData();
				int n = puffer[nr].position();
				puffer[nr].flip();
				puffer[nr].get(p, 0, n);
				puffer[nr].clear();
				if (merken(p, n)) {
					gelesen++;
					starts = 1;
					zuletzt = SystemClock.elapsedRealtime();
				} else if (n == 0) {
					Thread.sleep(5);
				}
				if (!r.queue(puffer[nr])) {
					break;
				}
				offen++;
			}
			return gelesen;
		} finally {
			for (UsbRequest r : wuensche) {
				if (r != null) {
					r.cancel();
				}
			}
			// Erst wenn das System alle zurueckgegeben hat, duerfen sie weg.
			for (int i = 0; i < VORRAT && offen > 0; i++) {
				try {
					if (v.requestWait(50) != null) {
						offen--;
					}
				} catch (TimeoutException ex) {
					break;
				}
			}
			if (offen == 0) {
				for (UsbRequest r : wuensche) {
					if (r != null) {
						r.close();
					}
				}
			}
		}
	}

	private int lesenEinzeln(UsbDeviceConnection v, UsbEndpoint rein, UsbEndpoint raus) throws InterruptedException {
		byte[] p = new byte[64];
		int gelesen = 0;
		int starts = 0;
		long zuletzt = 0;
		while (!Thread.currentThread().isInterrupted()) {
			if (starts == 0 || SystemClock.elapsedRealtime() - zuletzt > STILLE) {
				if (++starts > STARTS) {
					break;
				}
				v.bulkTransfer(raus, AN, AN.length, 250);
				zuletzt = SystemClock.elapsedRealtime();
			}
			int n = v.bulkTransfer(rein, p, p.length, 200);
			if (merken(p, n)) {
				gelesen++;
				starts = 1;
				zuletzt = SystemClock.elapsedRealtime();
			} else if (n < 0) {
				Thread.sleep(20);
			}
		}
		return gelesen;
	}

	/** Liefert, ob das Paket eine Kopfhaltung war. */
	private synchronized boolean merken(byte[] p, int n) {
		if (n < 32 || zahl16(p, 0) != KENNUNG || zahl16(p, 2) != LAGE) {
			return false;
		}
		if (Thread.currentThread() != faden) {
			return true;
		}
		if (zuletztGemeldet != VERBUNDEN) {
			melden(VERBUNDEN);
		}
		synchronized (sperre) {
			werte[1] = (werte[1] + 1) % 1000000;
			werte[6] = angemeldet;
			for (int i = 0; i < 4; i++) {
				int o = 16 + i * 4;
				werte[2 + i] = Float.intBitsToFloat(zahl16(p, o) | zahl16(p, o + 2) << 16);
			}
		}
		return true;
	}

	private static int zahl16(byte[] p, int o) {
		return (p[o] & 0xFF) | (p[o + 1] & 0xFF) << 8;
	}
}

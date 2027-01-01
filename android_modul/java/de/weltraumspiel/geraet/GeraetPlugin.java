package de.weltraumspiel.geraet;

import android.app.Activity;
import android.app.ActivityManager;
import android.app.PendingIntent;
import android.app.UiModeManager;
import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.graphics.Point;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.hardware.display.DeviceProductInfo;
import android.hardware.display.DisplayManager;
import android.hardware.input.InputManager;
import android.hardware.usb.UsbConstants;
import android.hardware.usb.UsbDevice;
import android.hardware.usb.UsbDeviceConnection;
import android.hardware.usb.UsbEndpoint;
import android.hardware.usb.UsbInterface;
import android.hardware.usb.UsbManager;
import android.net.Uri;
import android.opengl.EGL14;
import android.opengl.EGLConfig;
import android.opengl.EGLContext;
import android.opengl.EGLDisplay;
import android.opengl.EGLSurface;
import android.opengl.GLES20;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.util.DisplayMetrics;
import android.view.Display;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.Window;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Proxy;
import java.net.Inet4Address;
import java.net.InetAddress;
import java.net.NetworkInterface;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashSet;
import java.util.Set;

/**
 * Verbindung zwischen dem Spiel und Android: Geraetedaten, rohe Tastencodes,
 * Bewegungssensoren, USB-Geraete und Bildschirme.
 *
 * Alle Abfragen liefern JSON-Text. Jede Abfrage faengt Fehler ab, damit eine
 * fehlende Android-Funktion nie die App beendet.
 */
public class GeraetPlugin extends GodotPlugin implements SensorEventListener {
	private static final String SIGNAL_TASTE = "taste";
	private static final String SIGNAL_ZEIGER = "zeiger";
	private static final String SIGNAL_ANZEIGE = "anzeige_geaendert";

	/** Sensor.TYPE_ACCELEROMETER_UNCALIBRATED, gibt es erst ab Android 8. */
	private static final int BESCHLEUNIGUNG_ROH = 35;
	private SensorManager sensorManager;
	private DisplayManager displayManager;
	private boolean sensorenAktiv = false;

	private final Object sensorSperre = new Object();
	private final float[] beschleunigung = new float[3];
	private final float[] drehrate = new float[3];
	private final float[] schwerkraft = new float[3];
	private int zaehlerBeschleunigung = 0;
	private int zaehlerDrehrate = 0;
	private int zaehlerSchwerkraft = 0;

	/** Linker Stick x y, rechter Stick x y, linker und rechter Abzug, 1 = Controller da. */
	private final float[] sticks = new float[7];
	private int controllerId = -1;
	private int hutX = 0;
	private int hutY = 0;
	private InputManager inputManager;

	public GeraetPlugin(Godot godot) {
		super(godot);
	}

	@Override
	public String getPluginName() {
		return "Geraet";
	}

	@Override
	public Set<SignalInfo> getPluginSignals() {
		return new HashSet<>(Arrays.asList(
				// gedrueckt, Tastencode, Name, Scancode, Wiederholung, Geraetename, Quelle
				new SignalInfo(SIGNAL_TASTE, Boolean.class, Integer.class, String.class, Integer.class,
						Integer.class, String.class, Integer.class),
				// Art, x, y, Werkzeugtyp, Quelle, Geraetename
				new SignalInfo(SIGNAL_ZEIGER, String.class, Float.class, Float.class, Integer.class,
						Integer.class, String.class),
				new SignalInfo(SIGNAL_ANZEIGE, String.class, Integer.class)));
	}

	// ---------------------------------------------------------------- Lebenszyklus

	private final DisplayManager.DisplayListener anzeigeLauscher = new DisplayManager.DisplayListener() {
		@Override
		public void onDisplayAdded(int id) {
			emitSignal(SIGNAL_ANZEIGE, "neu", id);
		}

		@Override
		public void onDisplayRemoved(int id) {
			emitSignal(SIGNAL_ANZEIGE, "entfernt", id);
		}

		@Override
		public void onDisplayChanged(int id) {
			emitSignal(SIGNAL_ANZEIGE, "geaendert", id);
		}
	};

	@Override
	public void onGodotMainLoopStarted() {
		final Activity activity = getActivity();
		if (activity == null) {
			return;
		}
		activity.runOnUiThread(() -> {
			tastenAbgreifen(activity.getWindow());
			displayManager = (DisplayManager) activity.getSystemService(Context.DISPLAY_SERVICE);
			if (displayManager != null) {
				displayManager.registerDisplayListener(anzeigeLauscher, new Handler(Looper.getMainLooper()));
			}
			inputManager = (InputManager) activity.getSystemService(Context.INPUT_SERVICE);
			if (inputManager != null) {
				inputManager.registerInputDeviceListener(controllerLauscher, new Handler(Looper.getMainLooper()));
			}
		});
	}

	private final InputManager.InputDeviceListener controllerLauscher = new InputManager.InputDeviceListener() {
		@Override
		public void onInputDeviceAdded(int id) {
		}

		@Override
		public void onInputDeviceChanged(int id) {
		}

		@Override
		public void onInputDeviceRemoved(int id) {
			if (id == controllerId) {
				controllerId = -1;
				sticksLoslassen(true);
			}
		}
	};

	@Override
	public void onMainPause() {
		sticksLoslassen(false);
		sensorenAbmelden();
		brilleAnhalten();
	}

	@Override
	public void onMainResume() {
		if (sensorenAktiv) {
			sensorenAnmelden();
		}
		if (brilleGewuenscht) {
			brilleStarten();
		}
	}

	@Override
	public void onMainDestroy() {
		sensorenAbmelden();
		brilleAnhalten();
		if (displayManager != null) {
			displayManager.unregisterDisplayListener(anzeigeLauscher);
			displayManager = null;
		}
		if (inputManager != null) {
			inputManager.unregisterInputDeviceListener(controllerLauscher);
			inputManager = null;
		}
	}

	// ---------------------------------------------------------------- Tasten und Zeiger

	/** Legt sich vor das Fenster, damit jede Taste mit ihrem echten Android-Code sichtbar ist. */
	private void tastenAbgreifen(Window window) {
		final Window.Callback original = window.getCallback();
		if (original == null || Proxy.isProxyClass(original.getClass())) {
			return;
		}
		InvocationHandler handler = (proxy, method, args) -> {
			String name = method.getName();
			if (args != null && args.length == 1) {
				if (name.equals("dispatchKeyEvent") && args[0] instanceof KeyEvent) {
					KeyEvent e = (KeyEvent) args[0];
					tasteMelden(e);
					if (istSpieltaste(e.getKeyCode())) {
						return true; // Nur diese Tasten gehoeren dem Spiel, alles andere bleibt bei Android.
					}
				} else if (name.equals("dispatchGenericMotionEvent") && args[0] instanceof MotionEvent
						&& ((MotionEvent) args[0]).isFromSource(InputDevice.SOURCE_JOYSTICK)) {
					sticksLesen((MotionEvent) args[0]);
					return true; // Sonst macht Android daraus zusaetzlich Tastendruecke.
				} else if (args[0] instanceof MotionEvent
						&& (name.equals("dispatchGenericMotionEvent") || name.equals("dispatchTouchEvent"))) {
					zeigerMelden((MotionEvent) args[0]);
				}
			}
			try {
				return method.invoke(original, args);
			} catch (InvocationTargetException ex) {
				throw ex.getCause() != null ? ex.getCause() : ex;
			}
		};
		window.setCallback((Window.Callback) Proxy.newProxyInstance(
				Window.Callback.class.getClassLoader(), new Class<?>[] { Window.Callback.class }, handler));
	}

	private static boolean istSpieltaste(int code) {
		switch (code) {
			case KeyEvent.KEYCODE_DPAD_UP:
			case KeyEvent.KEYCODE_DPAD_DOWN:
			case KeyEvent.KEYCODE_DPAD_LEFT:
			case KeyEvent.KEYCODE_DPAD_RIGHT:
			case KeyEvent.KEYCODE_DPAD_CENTER:
			case KeyEvent.KEYCODE_ENTER:
			case KeyEvent.KEYCODE_NUMPAD_ENTER:
			case KeyEvent.KEYCODE_BUTTON_A:
			case KeyEvent.KEYCODE_BUTTON_B:
			case KeyEvent.KEYCODE_BUTTON_X:
			case KeyEvent.KEYCODE_BUTTON_Y:
			case KeyEvent.KEYCODE_BUTTON_L1:
			case KeyEvent.KEYCODE_BUTTON_R1:
			case KeyEvent.KEYCODE_BUTTON_L2:
			case KeyEvent.KEYCODE_BUTTON_R2:
			case KeyEvent.KEYCODE_BUTTON_START:
			case KeyEvent.KEYCODE_BUTTON_SELECT:
			case KeyEvent.KEYCODE_BACK:
			case KeyEvent.KEYCODE_MENU:
			case KeyEvent.KEYCODE_ESCAPE:
				return true;
			default:
				return false;
		}
	}

	private static String geraetename(InputDevice d) {
		return d == null ? "?" : d.getName();
	}

	private void tasteMelden(KeyEvent e) {
		if (e.getAction() != KeyEvent.ACTION_DOWN && e.getAction() != KeyEvent.ACTION_UP) {
			return;
		}
		emitSignal(SIGNAL_TASTE, e.getAction() == KeyEvent.ACTION_DOWN, e.getKeyCode(),
				KeyEvent.keyCodeToString(e.getKeyCode()).replace("KEYCODE_", ""), e.getScanCode(),
				e.getRepeatCount(), geraetename(e.getDevice()), e.getSource());
	}

	private void zeigerMelden(MotionEvent e) {
		String art = MotionEvent.actionToString(e.getActionMasked()).replace("ACTION_", "");
		emitSignal(SIGNAL_ZEIGER, art, e.getX(), e.getY(), e.getToolType(0), e.getSource(),
				geraetename(e.getDevice()));
	}

	// ---------------------------------------------------------------- Controller

	private static boolean hatAchse(InputDevice d, int achse) {
		return d != null && d.getMotionRange(achse, InputDevice.SOURCE_JOYSTICK) != null;
	}

	/** Manche Treiber melden Abzuege von -1 bis 1 statt von 0 bis 1. */
	private static float abzug(MotionEvent e, InputDevice d, int achse) {
		InputDevice.MotionRange r = d == null ? null : d.getMotionRange(achse, InputDevice.SOURCE_JOYSTICK);
		float w = e.getAxisValue(achse);
		return r != null && r.getMin() < -0.5f ? (w + 1f) / 2f : w;
	}

	private void sticksLesen(MotionEvent e) {
		if (e.getActionMasked() != MotionEvent.ACTION_MOVE) {
			return;
		}
		InputDevice d = e.getDevice();
		// Kennt Android den Controller, liegt der rechte Stick auf Z und RZ. Unbekannte melden ihn oft auf RX und RY,
		// dann sind Z und RZ die Abzuege.
		boolean eigeneAbzuege = hatAchse(d, MotionEvent.AXIS_LTRIGGER) || hatAchse(d, MotionEvent.AXIS_RTRIGGER)
				|| hatAchse(d, MotionEvent.AXIS_BRAKE) || hatAchse(d, MotionEvent.AXIS_GAS);
		boolean rechtsAufR = !eigeneAbzuege && hatAchse(d, MotionEvent.AXIS_RX) && hatAchse(d, MotionEvent.AXIS_RY);
		synchronized (sticks) {
			sticks[0] = e.getAxisValue(MotionEvent.AXIS_X);
			sticks[1] = e.getAxisValue(MotionEvent.AXIS_Y);
			sticks[2] = e.getAxisValue(rechtsAufR ? MotionEvent.AXIS_RX : MotionEvent.AXIS_Z);
			sticks[3] = e.getAxisValue(rechtsAufR ? MotionEvent.AXIS_RY : MotionEvent.AXIS_RZ);
			if (rechtsAufR) {
				sticks[4] = abzug(e, d, MotionEvent.AXIS_Z);
				sticks[5] = abzug(e, d, MotionEvent.AXIS_RZ);
			} else {
				sticks[4] = Math.max(abzug(e, d, MotionEvent.AXIS_LTRIGGER), abzug(e, d, MotionEvent.AXIS_BRAKE));
				sticks[5] = Math.max(abzug(e, d, MotionEvent.AXIS_RTRIGGER), abzug(e, d, MotionEvent.AXIS_GAS));
			}
			sticks[6] = 1f;
		}
		controllerId = e.getDeviceId();
		steuerkreuz(Math.round(e.getAxisValue(MotionEvent.AXIS_HAT_X)),
				Math.round(e.getAxisValue(MotionEvent.AXIS_HAT_Y)), geraetename(d));
	}

	/** Das Steuerkreuz des Controllers kommt als Achse an und wird hier zu denselben Tasten wie auf der Fernbedienung. */
	private void steuerkreuz(int x, int y, String name) {
		if (x != hutX) {
			kreuzMelden(hutX, KeyEvent.KEYCODE_DPAD_LEFT, KeyEvent.KEYCODE_DPAD_RIGHT, false, name);
			kreuzMelden(x, KeyEvent.KEYCODE_DPAD_LEFT, KeyEvent.KEYCODE_DPAD_RIGHT, true, name);
			hutX = x;
		}
		if (y != hutY) {
			kreuzMelden(hutY, KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_DOWN, false, name);
			kreuzMelden(y, KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_DOWN, true, name);
			hutY = y;
		}
	}

	private void kreuzMelden(int wert, int minus, int plus, boolean gedrueckt, String name) {
		if (wert != 0) {
			int code = wert < 0 ? minus : plus;
			emitSignal(SIGNAL_TASTE, gedrueckt, code, KeyEvent.keyCodeToString(code).replace("KEYCODE_", ""), 0, 0,
					name, InputDevice.SOURCE_JOYSTICK);
		}
	}

	private void sticksLoslassen(boolean weg) {
		synchronized (sticks) {
			Arrays.fill(sticks, 0, 6, 0f);
			if (weg) {
				sticks[6] = 0f;
			}
		}
		steuerkreuz(0, 0, "?");
	}

	@UsedByGodot
	public float[] stickwerte() {
		synchronized (sticks) {
			return sticks.clone();
		}
	}

	@UsedByGodot
	public String controller() {
		InputDevice d = InputDevice.getDevice(controllerId);
		return d == null ? "Controller" : d.getName();
	}

	// ---------------------------------------------------------------- Geraetedaten

	private interface JsonTeil {
		void fuellen() throws Exception;
	}

	/** Fuehrt einen Abfrageteil aus. Ein Fehler wird vermerkt, der Rest laeuft weiter. */
	private static void teil(JSONObject ziel, String name, JsonTeil t) {
		try {
			t.fuellen();
		} catch (Exception | LinkageError ex) {
			try {
				ziel.put("fehler_" + name, ex.getClass().getSimpleName());
			} catch (JSONException ignored) {
				// Nur ein Vermerk, darf fehlen.
			}
		}
	}

	@UsedByGodot
	public String geraet() {
		final JSONObject o = new JSONObject();
		final Context c = getContext();
		teil(o, "build", () -> {
			o.put("hersteller", Build.MANUFACTURER);
			o.put("marke", Build.BRAND);
			o.put("modell", Build.MODEL);
			o.put("geraet", Build.DEVICE);
			o.put("produkt", Build.PRODUCT);
			o.put("board", Build.BOARD);
			o.put("hardware", Build.HARDWARE);
			o.put("android", Build.VERSION.RELEASE);
			o.put("api", Build.VERSION.SDK_INT);
			o.put("patch", Build.VERSION.SECURITY_PATCH);
			o.put("build", Build.DISPLAY);
			o.put("abis", new JSONArray(Arrays.asList(Build.SUPPORTED_ABIS)));
			o.put("abis64", new JSONArray(Arrays.asList(Build.SUPPORTED_64_BIT_ABIS)));
			o.put("prozess64", android.os.Process.is64Bit());
			o.put("kernel", System.getProperty("os.version") + " " + System.getProperty("os.arch"));
		});
		teil(o, "soc", () -> {
			String soc = "";
			if (Build.VERSION.SDK_INT >= 31) {
				soc = Build.SOC_MANUFACTURER + " " + Build.SOC_MODEL;
			}
			o.put("soc", soc);
			o.put("plattform", systemwert("ro.board.platform"));
		});
		teil(o, "cpu", () -> {
			int kerne = Runtime.getRuntime().availableProcessors();
			o.put("kerne", kerne);
			long max = 0;
			for (int i = 0; i < kerne; i++) {
				String s = ersteZeile("/sys/devices/system/cpu/cpu" + i + "/cpufreq/cpuinfo_max_freq");
				if (!s.isEmpty()) {
					max = Math.max(max, Long.parseLong(s.trim()));
				}
			}
			o.put("mhz", max / 1000);
		});
		teil(o, "cpu_teile", () -> o.put("cpu_teile", cpuTeile()));
		teil(o, "ram", () -> {
			ActivityManager am = (ActivityManager) c.getSystemService(Context.ACTIVITY_SERVICE);
			ActivityManager.MemoryInfo m = new ActivityManager.MemoryInfo();
			am.getMemoryInfo(m);
			o.put("ram_mb", m.totalMem / 1048576);
			o.put("ram_frei_mb", m.availMem / 1048576);
			o.put("wenig_ram", am.isLowRamDevice());
			o.put("gles", am.getDeviceConfigurationInfo().getGlEsVersion());
		});
		teil(o, "speicher", () -> {
			File f = c.getFilesDir();
			o.put("speicher_mb", f.getTotalSpace() / 1048576);
			o.put("speicher_frei_mb", f.getUsableSpace() / 1048576);
		});
		teil(o, "tv", () -> {
			UiModeManager u = (UiModeManager) c.getSystemService(Context.UI_MODE_SERVICE);
			o.put("tv", u.getCurrentModeType() == Configuration.UI_MODE_TYPE_TELEVISION);
			PackageManager p = c.getPackageManager();
			o.put("leanback", p.hasSystemFeature(PackageManager.FEATURE_LEANBACK));
			o.put("touch", p.hasSystemFeature(PackageManager.FEATURE_TOUCHSCREEN));
			o.put("usb_host", p.hasSystemFeature(PackageManager.FEATURE_USB_HOST));
			o.put("hat_beschleunigung", p.hasSystemFeature(PackageManager.FEATURE_SENSOR_ACCELEROMETER));
			o.put("hat_gyroskop", p.hasSystemFeature(PackageManager.FEATURE_SENSOR_GYROSCOPE));
			o.put("vulkan", p.hasSystemFeature(PackageManager.FEATURE_VULKAN_HARDWARE_LEVEL));
			o.put("version", p.getPackageInfo(c.getPackageName(), 0).versionName);
		});
		return o.toString();
	}

	/** Temperaturstufe: -1 unbekannt, 0 normal, ab 2 drosselt das Geraet spuerbar. */
	@UsedByGodot
	public int waermestufe() {
		if (Build.VERSION.SDK_INT < 29) {
			return -1;
		}
		try {
			PowerManager p = (PowerManager) getContext().getSystemService(Context.POWER_SERVICE);
			return p.getCurrentThermalStatus();
		} catch (RuntimeException ex) {
			return -1;
		}
	}

	/** Paket und Version einer APK-Datei und ob diese App Installationen anstossen darf. */
	@UsedByGodot
	public String apkInfo(String pfad) {
		JSONObject o = new JSONObject();
		try {
			Activity activity = getActivity();
			if (activity == null) {
				return "{}";
			}
			PackageManager pm = activity.getPackageManager();
			PackageInfo p = pm.getPackageArchiveInfo(pfad, 0);
			if (p != null) {
				o.put("paket", p.packageName);
				o.put("version", p.versionName);
				o.put("code", p.versionCode);
			}
			o.put("erlaubt", Build.VERSION.SDK_INT < 26 || pm.canRequestPackageInstalls());
		} catch (JSONException | RuntimeException ex) {
			return "{}";
		}
		return o.toString();
	}

	/** Oeffnet Androids Installationsdialog. Liefert leer oder eine Fehlermeldung. */
	@UsedByGodot
	public String apkInstallieren(String pfad) {
		Activity activity = getActivity();
		if (activity == null) {
			return "Kein Fenster";
		}
		try {
			Uri uri = UpdateProvider.getUriForFile(activity, activity.getPackageName() + ".update", new File(pfad));
			// ACTION_INSTALL_PACKAGE fuehrt immer direkt zu Android, ACTION_VIEW evtl. erst zu einer Auswahl.
			for (String art : new String[] { Intent.ACTION_INSTALL_PACKAGE, Intent.ACTION_VIEW }) {
				Intent i = new Intent(art);
				i.setDataAndType(uri, "application/vnd.android.package-archive");
				// CLEAR_TASK: Sonst holt Android einen alten, halb fertigen Dialog wieder nach vorn.
				i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
				try {
					activity.startActivity(i);
					return "";
				} catch (ActivityNotFoundException ex) {
					// Naechste Art versuchen.
				}
			}
			return "Auf diesem Gerät fehlt der Installationsdialog.";
		} catch (RuntimeException ex) {
			return String.valueOf(ex.getMessage());
		}
	}

	/** Eigene IPv4-Adresse im Heimnetz, WLAN und Kabel bevorzugt, sonst leer. */
	@UsedByGodot
	public String netzadresse() {
		String ersatz = "";
		try {
			for (NetworkInterface n : Collections.list(NetworkInterface.getNetworkInterfaces())) {
				if (!n.isUp() || n.isLoopback()) {
					continue;
				}
				for (InetAddress a : Collections.list(n.getInetAddresses())) {
					if (a instanceof Inet4Address && a.isSiteLocalAddress()) {
						if (n.getName().startsWith("wlan") || n.getName().startsWith("eth")) {
							return a.getHostAddress();
						}
						ersatz = a.getHostAddress();
					}
				}
			}
		} catch (IOException | RuntimeException ex) {
			return ersatz;
		}
		return ersatz;
	}

	private static String ersteZeile(String pfad) {
		try (BufferedReader r = new BufferedReader(new FileReader(pfad))) {
			String s = r.readLine();
			return s == null ? "" : s;
		} catch (IOException ex) {
			return "";
		}
	}

	private static String systemwert(String name) throws IOException {
		java.lang.Process p = new ProcessBuilder("getprop", name).redirectErrorStream(true).start();
		try (BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()))) {
			String s = r.readLine();
			return s == null ? "" : s.trim();
		} finally {
			p.destroy();
		}
	}

	/** Uebersetzt die Kennnummern der ARM-Kerne in bekannte Namen, z. B. "4x Cortex-A55". */
	private static String cpuTeile() throws IOException {
		java.util.TreeMap<String, Integer> anzahl = new java.util.TreeMap<>();
		try (BufferedReader r = new BufferedReader(new FileReader("/proc/cpuinfo"))) {
			String z;
			while ((z = r.readLine()) != null) {
				if (z.startsWith("CPU part")) {
					String id = z.substring(z.indexOf(':') + 1).trim().toLowerCase(java.util.Locale.ROOT);
					Integer n = anzahl.get(id);
					anzahl.put(id, n == null ? 1 : n + 1);
				}
			}
		}
		StringBuilder b = new StringBuilder();
		for (java.util.Map.Entry<String, Integer> e : anzahl.entrySet()) {
			if (b.length() > 0) {
				b.append(" + ");
			}
			b.append(e.getValue()).append("x ").append(kernname(e.getKey()));
		}
		return b.toString();
	}

	private static String kernname(String id) {
		switch (id) {
			case "0xd03": return "Cortex-A53";
			case "0xd04": return "Cortex-A35";
			case "0xd05": return "Cortex-A55";
			case "0xd08": return "Cortex-A72";
			case "0xd09": return "Cortex-A73";
			case "0xd0a": return "Cortex-A75";
			case "0xd0b": return "Cortex-A76";
			case "0xd46": return "Cortex-A510";
			default: return "Kern " + id;
		}
	}

	// ---------------------------------------------------------------- Grafikchip

	/** Eigener kleiner OpenGL-Kontext in einem eigenen Thread, damit Godots Grafik unberuehrt bleibt. */
	@UsedByGodot
	public String grafikchip() {
		final JSONObject o = new JSONObject();
		Thread t = new Thread(() -> teil(o, "gl", () -> grafikchipLesen(o)), "GrafikchipAbfrage");
		t.start();
		try {
			t.join(3000);
		} catch (InterruptedException ex) {
			Thread.currentThread().interrupt();
		}
		if (t.isAlive()) {
			return "{\"fehler_gl\":\"Zeitueberschreitung\"}";
		}
		return o.toString();
	}

	private static void grafikchipLesen(JSONObject o) throws JSONException {
		EGLDisplay d = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY);
		int[] v = new int[2];
		EGL14.eglInitialize(d, v, 0, v, 1);
		int[] wunsch = { EGL14.EGL_RENDERABLE_TYPE, 0x40, EGL14.EGL_SURFACE_TYPE, EGL14.EGL_PBUFFER_BIT, EGL14.EGL_NONE };
		EGLConfig[] cfg = new EGLConfig[1];
		int[] n = new int[1];
		EGL14.eglChooseConfig(d, wunsch, 0, cfg, 0, 1, n, 0);
		if (n[0] < 1) {
			o.put("fehler_gl", "keine Konfiguration");
			return;
		}
		EGLContext ctx = EGL14.eglCreateContext(d, cfg[0], EGL14.EGL_NO_CONTEXT,
				new int[] { EGL14.EGL_CONTEXT_CLIENT_VERSION, 3, EGL14.EGL_NONE }, 0);
		EGLSurface s = EGL14.eglCreatePbufferSurface(d, cfg[0],
				new int[] { EGL14.EGL_WIDTH, 16, EGL14.EGL_HEIGHT, 16, EGL14.EGL_NONE }, 0);
		try {
			if (!EGL14.eglMakeCurrent(d, s, s, ctx)) {
				o.put("fehler_gl", "Kontext nicht aktivierbar");
				return;
			}
			o.put("hersteller", GLES20.glGetString(GLES20.GL_VENDOR));
			o.put("chip", GLES20.glGetString(GLES20.GL_RENDERER));
			o.put("version", GLES20.glGetString(GLES20.GL_VERSION));
			int[] w = new int[1];
			GLES20.glGetIntegerv(GLES20.GL_MAX_TEXTURE_SIZE, w, 0);
			o.put("max_textur", w[0]);
			String ext = " " + GLES20.glGetString(GLES20.GL_EXTENSIONS) + " ";
			o.put("astc", ext.contains("GL_KHR_texture_compression_astc_ldr "));
			o.put("multiview", ext.contains("GL_OVR_multiview2 "));
			o.put("zeitmessung", ext.contains("GL_EXT_disjoint_timer_query "));
			o.put("anisotrop", ext.contains("GL_EXT_texture_filter_anisotropic "));
		} finally {
			// Kein eglTerminate: Der Bildschirm wird mit Godot geteilt.
			EGL14.eglMakeCurrent(d, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT);
			EGL14.eglDestroySurface(d, s);
			EGL14.eglDestroyContext(d, ctx);
			EGL14.eglReleaseThread();
		}
	}

	// ---------------------------------------------------------------- Bildschirme

	@UsedByGodot
	public String anzeigen() {
		final JSONObject o = new JSONObject();
		teil(o, "anzeigen", () -> {
			DisplayManager dm = (DisplayManager) getContext().getSystemService(Context.DISPLAY_SERVICE);
			JSONArray liste = new JSONArray();
			for (Display d : dm.getDisplays()) {
				liste.put(anzeige(d));
			}
			o.put("anzeigen", liste);
		});
		return o.toString();
	}

	@SuppressWarnings("deprecation")
	private static JSONObject anzeige(Display d) throws JSONException {
		final JSONObject a = new JSONObject();
		a.put("id", d.getDisplayId());
		a.put("name", d.getName());
		Point p = new Point();
		d.getRealSize(p);
		a.put("breite", p.x);
		a.put("hoehe", p.y);
		DisplayMetrics m = new DisplayMetrics();
		d.getRealMetrics(m);
		a.put("dichte", m.densityDpi);
		Display.Mode akt = d.getMode();
		a.put("modus", modus(akt));
		JSONArray modi = new JSONArray();
		for (Display.Mode x : d.getSupportedModes()) {
			modi.put(modus(x));
		}
		a.put("modi", modi);
		if (Build.VERSION.SDK_INT >= 31) {
			teil(a, "produkt", () -> {
				DeviceProductInfo i = d.getDeviceProductInfo();
				if (i != null) {
					a.put("produkt", i.getManufacturerPnpId() + " " + i.getName());
				}
			});
		}
		return a;
	}

	private static String modus(Display.Mode m) {
		return String.format(java.util.Locale.ROOT, "%dx%d@%.0f", m.getPhysicalWidth(), m.getPhysicalHeight(),
				m.getRefreshRate());
	}

	// ---------------------------------------------------------------- USB

	/** Listet USB-Geraete. Das Auflisten braucht keine Berechtigung, erst das Oeffnen. */
	@UsedByGodot
	public String usb() {
		final JSONObject o = new JSONObject();
		teil(o, "usb", () -> {
			UsbManager um = (UsbManager) getContext().getSystemService(Context.USB_SERVICE);
			JSONArray liste = new JSONArray();
			if (um != null) {
				for (UsbDevice d : um.getDeviceList().values()) {
					JSONObject g = new JSONObject();
					g.put("hersteller_id", d.getVendorId());
					g.put("produkt_id", d.getProductId());
					g.put("hersteller", String.valueOf(d.getManufacturerName()));
					g.put("name", String.valueOf(d.getProductName()));
					StringBuilder k = new StringBuilder();
					for (int i = 0; i < d.getInterfaceCount(); i++) {
						UsbInterface f = d.getInterface(i);
						k.append(i == 0 ? "" : ",").append(f.getInterfaceClass());
					}
					g.put("klassen", k.toString());
					liste.put(g);
				}
			}
			o.put("dienst", um != null);
			o.put("geraete", liste);
		});
		return o.toString();
	}

	// ---------------------------------------------------------------- Brille: Kopfhaltung

	// Datenformat der VITURE Pro 2 nach dem Projekt viture-v2 (Holger Bartnick, MIT-Lizenz): 64-Byte-Pakete ueber
	// HID, alles little-endian: Kennung 0x0010, Nachricht, Laenge, Summe der Nutzdaten, Nutzdaten.
	private static final int BRILLE_HERSTELLER = 0x35CA;
	private static final byte[] BRILLE_AN = { 0x10, 0x00, 0x01, 0x03, 0x02, 0x00, 0x03, 0x00, 0x01, 0x02 };
	private static final byte[] BRILLE_AUS = { 0x10, 0x00, 0x01, 0x03, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00 };
	private static final int BRILLE_KENNUNG = 0x0010;
	private static final int BRILLE_LAGE = 0x7308;

	private static final int OHNE = 1;
	private static final int FRAGT = 2;
	private static final int VERBINDET = 3;
	private static final int VERBUNDEN = 4;
	private static final int GESTOERT = 5;

	private volatile boolean brilleGewuenscht = false;
	private Thread brillenFaden = null;
	private Thread brillenAlt = null;
	private final Object brillenSperre = new Object();
	/** Zustand, Zaehler, Quaternion w x y z, wie oft die Brille sich am USB angemeldet hat. */
	private final float[] brille = { 0, 0, 1, 0, 0, 0, 0 };
	private volatile String brillenfehler = "";
	private volatile boolean brilleGefragt = false;
	/** Android vergibt jedem neu angemeldeten Geraet einen neuen Namen. Gezaehlt wird, wie oft das geschah. */
	private volatile String brillenname = "";
	private volatile int brilleNeu = 0;

	/** Schaltet das Lesen der Kopfhaltung an oder aus. Das erste Mal fragt Android nach Erlaubnis. */
	@UsedByGodot
	public void brilleLesen(boolean an) {
		brilleGewuenscht = an;
		brilleGefragt = false;
		brilleAnhalten();
		if (an) {
			brilleStarten();
		}
	}

	@UsedByGodot
	public float[] brillenwerte() {
		synchronized (brillenSperre) {
			return brille.clone();
		}
	}

	@UsedByGodot
	public String brillenfehler() {
		return brillenfehler + (brilleNeu > 1 ? " (" + brilleNeu + "-mal neu angemeldet)" : "");
	}

	private synchronized void brilleStarten() {
		if (brillenFaden != null) {
			return;
		}
		final Thread vorher = brillenAlt;
		brillenFaden = new Thread(() -> {
			try {
				// Der vorige Faden schaltet die Brille noch ab und gibt sie frei.
				if (vorher != null) {
					vorher.join(1500);
				}
			} catch (InterruptedException ex) {
				return;
			}
			brilleLauf();
		}, "Brille");
		brillenFaden.setDaemon(true);
		brillenFaden.start();
	}

	private synchronized void brilleAnhalten() {
		if (brillenFaden != null) {
			brillenFaden.interrupt();
			brillenAlt = brillenFaden;
			brillenFaden = null;
		}
		brillenZustand(0);
	}

	private void brillenZustand(int z) {
		synchronized (brillenSperre) {
			brille[0] = z;
		}
	}

	/** Sucht die Brille, holt die Erlaubnis und liest, bis der Faden beendet wird. */
	private void brilleLauf() {
		while (!Thread.currentThread().isInterrupted()) {
			try {
				UsbManager um = (UsbManager) getContext().getSystemService(Context.USB_SERVICE);
				UsbDevice d = um == null ? null : brilleSuchen(um);
				if (d != null && !d.getDeviceName().equals(brillenname)) {
					brillenname = d.getDeviceName();
					brilleNeu++;
				}
				if (d == null) {
					brilleGefragt = false;
					brilleMelden(OHNE);
					Thread.sleep(500);
				} else if (!um.hasPermission(d)) {
					brilleMelden(FRAGT);
					if (!brilleGefragt) {
						brilleGefragt = true;
						Intent antwort = new Intent("de.weltraumspiel.BRILLE").setPackage(getContext().getPackageName());
						int art = Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0;
						um.requestPermission(d, PendingIntent.getBroadcast(getContext(), 0, antwort, art));
					}
					Thread.sleep(300);
				} else {
					brilleMelden(VERBINDET);
					brilleAuslesen(um, d);
					brilleMelden(GESTOERT);
					Thread.sleep(500);
				}
			} catch (InterruptedException ex) {
				return;
			} catch (Exception ex) {
				brillenfehler = ex.toString();
				brilleMelden(GESTOERT);
				try {
					Thread.sleep(2000);
				} catch (InterruptedException ex2) {
					return;
				}
			}
		}
	}

	/** Ein beendeter Faden darf den Zustand nicht mehr aendern. */
	private synchronized void brilleMelden(int z) {
		if (Thread.currentThread() == brillenFaden) {
			brillenZustand(z);
		}
	}

	private static UsbDevice brilleSuchen(UsbManager um) {
		for (UsbDevice d : um.getDeviceList().values()) {
			for (int i = 0; d.getVendorId() == BRILLE_HERSTELLER && i < d.getInterfaceCount(); i++) {
				if (d.getInterface(i).getInterfaceClass() == UsbConstants.USB_CLASS_HID) {
					return d;
				}
			}
		}
		return null;
	}

	private void brilleAuslesen(UsbManager um, UsbDevice d) {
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
			brillenfehler = "Anschluss der Brille nicht gefunden";
			return;
		}
		UsbDeviceConnection v = um.openDevice(d);
		if (v == null) {
			brillenfehler = "Brille laesst sich nicht oeffnen";
			return;
		}
		try {
			if (!v.claimInterface(anschluss, true)) {
				brillenfehler = "Anschluss der Brille ist belegt";
				return;
			}
			byte[] p = new byte[64];
			int leer = 99; // Erst einmal den Startbefehl schicken.
			int versuche = 0;
			while (!Thread.currentThread().isInterrupted()) {
				if (leer >= 8) {
					if (++versuche > 4) {
						brillenfehler = "Brille schickt keine Werte";
						return;
					}
					v.bulkTransfer(raus, BRILLE_AN, BRILLE_AN.length, 250);
					leer = 0;
				}
				int n = v.bulkTransfer(rein, p, p.length, 200);
				if (n < 32 || zahl16(p, 0) != BRILLE_KENNUNG || zahl16(p, 2) != BRILLE_LAGE) {
					leer += n < 0 ? 1 : 0;
					continue;
				}
				leer = 0;
				versuche = 0;
				lageMerken(p);
			}
			v.bulkTransfer(raus, BRILLE_AUS, BRILLE_AUS.length, 100);
		} finally {
			v.releaseInterface(anschluss);
			v.close();
		}
	}

	private synchronized void lageMerken(byte[] p) {
		if (Thread.currentThread() != brillenFaden) {
			return;
		}
		synchronized (brillenSperre) {
			brille[0] = VERBUNDEN;
			brille[6] = brilleNeu;
			brille[1] = (brille[1] + 1) % 1000000;
			for (int i = 0; i < 4; i++) {
				int o = 16 + i * 4;
				brille[2 + i] = Float.intBitsToFloat(zahl16(p, o) | zahl16(p, o + 2) << 16);
			}
		}
		brillenfehler = "";
	}

	private static int zahl16(byte[] p, int o) {
		return (p[o] & 0xFF) | (p[o + 1] & 0xFF) << 8;
	}

	// ---------------------------------------------------------------- Eingabegeraete und Sensoren

	@UsedByGodot
	public String eingabegeraete() {
		final JSONObject o = new JSONObject();
		teil(o, "eingabe", () -> {
			JSONArray liste = new JSONArray();
			for (int id : InputDevice.getDeviceIds()) {
				InputDevice d = InputDevice.getDevice(id);
				if (d == null || d.isVirtual()) {
					continue;
				}
				JSONObject g = new JSONObject();
				g.put("name", d.getName());
				g.put("hersteller_id", d.getVendorId());
				g.put("produkt_id", d.getProductId());
				g.put("maus", d.supportsSource(InputDevice.SOURCE_MOUSE));
				g.put("tasten", d.supportsSource(InputDevice.SOURCE_KEYBOARD));
				g.put("steuerkreuz", d.supportsSource(InputDevice.SOURCE_DPAD));
				if (d.supportsSource(InputDevice.SOURCE_JOYSTICK)) {
					JSONArray achsen = new JSONArray();
					for (InputDevice.MotionRange r : d.getMotionRanges()) {
						achsen.put(MotionEvent.axisToString(r.getAxis()).replace("AXIS_", "") + " " + r.getMin() + " bis " + r.getMax());
					}
					g.put("achsen", achsen);
				}
				liste.put(g);
			}
			o.put("geraete", liste);
		});
		return o.toString();
	}

	private SensorManager sensorManager() {
		if (sensorManager == null) {
			sensorManager = (SensorManager) getContext().getSystemService(Context.SENSOR_SERVICE);
		}
		return sensorManager;
	}

	@UsedByGodot
	public String sensoren() {
		final JSONObject o = new JSONObject();
		teil(o, "sensoren", () -> {
			JSONArray liste = new JSONArray();
			for (Sensor s : sensorManager().getSensorList(Sensor.TYPE_ALL)) {
				JSONObject g = new JSONObject();
				g.put("name", s.getName());
				g.put("typ", s.getType());
				g.put("art", s.getStringType());
				g.put("hersteller", s.getVendor());
				liste.put(g);
			}
			o.put("sensoren", liste);
		});
		return o.toString();
	}

	@UsedByGodot
	public void sensorenStarten() {
		sensorenAktiv = true;
		sensorenAnmelden();
	}

	@UsedByGodot
	public void sensorenStoppen() {
		sensorenAktiv = false;
		sensorenAbmelden();
	}

	private void sensorenAnmelden() {
		SensorManager sm = sensorManager();
		if (sm == null) {
			return;
		}
		sm.unregisterListener(this);
		Handler h = new Handler(Looper.getMainLooper());
		// Manche Geraete (Homatics XR Theater G) bieten nur die unkalibrierte Fassung an.
		int[][] arten = { { Sensor.TYPE_ACCELEROMETER, BESCHLEUNIGUNG_ROH }, { Sensor.TYPE_GYROSCOPE, Sensor.TYPE_GYROSCOPE_UNCALIBRATED }, { Sensor.TYPE_GRAVITY } };
		for (int[] art : arten) {
			for (int typ : art) {
				Sensor s = sm.getDefaultSensor(typ);
				if (s == null && !sm.getSensorList(typ).isEmpty()) {
					s = sm.getSensorList(typ).get(0);
				}
				if (s != null && sm.registerListener(this, s, SensorManager.SENSOR_DELAY_GAME, h)) {
					break;
				}
			}
		}
	}

	private void sensorenAbmelden() {
		if (sensorManager != null) {
			sensorManager.unregisterListener(this);
		}
	}

	/** 12 Werte: Beschleunigung xyz, Drehrate xyz, Schwerkraft xyz, dann drei Ereigniszaehler. */
	@UsedByGodot
	public float[] sensorwerte() {
		float[] w = new float[12];
		synchronized (sensorSperre) {
			System.arraycopy(beschleunigung, 0, w, 0, 3);
			System.arraycopy(drehrate, 0, w, 3, 3);
			System.arraycopy(schwerkraft, 0, w, 6, 3);
			w[9] = zaehlerBeschleunigung;
			w[10] = zaehlerDrehrate;
			w[11] = zaehlerSchwerkraft;
		}
		return w;
	}

	@Override
	public void onSensorChanged(SensorEvent e) {
		synchronized (sensorSperre) {
			switch (e.sensor.getType()) {
				case Sensor.TYPE_ACCELEROMETER:
				case BESCHLEUNIGUNG_ROH:
					System.arraycopy(e.values, 0, beschleunigung, 0, 3);
					zaehlerBeschleunigung++;
					break;
				case Sensor.TYPE_GYROSCOPE:
				case Sensor.TYPE_GYROSCOPE_UNCALIBRATED:
					System.arraycopy(e.values, 0, drehrate, 0, 3);
					zaehlerDrehrate++;
					break;
				case Sensor.TYPE_GRAVITY:
					System.arraycopy(e.values, 0, schwerkraft, 0, 3);
					zaehlerSchwerkraft++;
					break;
				default:
					break;
			}
		}
	}

	@Override
	public void onAccuracyChanged(Sensor sensor, int accuracy) {
		// Fuer die Diagnose nicht noetig.
	}
}

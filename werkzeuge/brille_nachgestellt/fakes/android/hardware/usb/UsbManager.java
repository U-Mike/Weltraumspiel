package android.hardware.usb; import java.util.*;
/** Die nachgestellte Brille: alle Stoerungen werden hier eingeschaltet. */
public class UsbManager {
 public volatile UsbDevice da = new UsbDevice("/dev/bus/usb/001/002"); public volatile String erlaubt = ""; public volatile int gefragt = 0;
 public volatile boolean sendet = false, tot = false, ohneVorrat = false, gesperrt = false; public volatile int an = 0, aus = 0, offen = 0, geloest = 0;
 public HashMap<String,UsbDevice> getDeviceList(){ HashMap<String,UsbDevice> m=new HashMap<>(); UsbDevice d=da; if(d!=null) m.put(d.n,d); return m; }
 public boolean hasPermission(UsbDevice d){ return d.n.equals(erlaubt); }
 public void requestPermission(UsbDevice d, android.app.PendingIntent p){ gefragt++; }
 public UsbDeviceConnection openDevice(UsbDevice d){ offen++; return new UsbDeviceConnection(this,d); }
}

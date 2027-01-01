package android.hardware.usb; import java.util.*; import java.util.concurrent.*; import java.nio.*;
public class UsbDeviceConnection { UsbManager m; UsbDevice d; LinkedBlockingQueue<UsbRequest> q=new LinkedBlockingQueue<>(); volatile boolean zu; long letzte=0; static float z=0;
 UsbDeviceConnection(UsbManager m, UsbDevice d){this.m=m;this.d=d;}
 boolean lebt(){ return !zu && m.da==d; }
 public boolean claimInterface(UsbInterface i, boolean f){return lebt();} public boolean releaseInterface(UsbInterface i){return true;} public void close(){ if(zu) throw new IllegalStateException(); zu=true; m.offen--; }
 public int controlTransfer(int a,int b,int c,int e,byte[] x,int l,int t){ if(a==2&&b==1){m.geloest++; m.gesperrt=false;} return 0; }
 byte[] paket(){ long j=System.nanoTime()/1000000; if(!lebt()||!m.sendet||m.tot||m.gesperrt||j-letzte<8) return null; letzte=j; ByteBuffer b=ByteBuffer.allocate(64).order(ByteOrder.LITTLE_ENDIAN); z++; b.putShort((short)0x10).putShort((short)0x7308).putShort((short)24).putShort((short)0).putInt(1).putInt(2).putFloat(1f).putFloat(0f).putFloat(0f).putFloat(0f); return b.array(); }
 void schlaf(int t){ try{Thread.sleep(t);}catch(InterruptedException e){Thread.currentThread().interrupt();} }
 public int bulkTransfer(UsbEndpoint e, byte[] p, int l, int t){ if(!lebt()) return -1;
  if(e.getAddress()==1){ if(p[6]==0){m.aus++; m.sendet=false;} else {m.an++; if(!m.tot) m.sendet=true;} return l; }
  if(m.gesperrt) return -1;
  for(int i=0;i<t;i+=4){ byte[] b=paket(); if(b!=null){System.arraycopy(b,0,p,0,64);return 64;} try{Thread.sleep(4);}catch(InterruptedException x){Thread.currentThread().interrupt();return -1;} } return -1; }
 public UsbRequest requestWait(long t) throws TimeoutException { for(long i=0;i<=t;i+=4){ for(UsbRequest r:q) if(r.weg||!lebt()){ q.remove(r); return r; } if(m.gesperrt){schlaf(2);return null;} if(!m.ohneVorrat){ byte[] b=paket(); UsbRequest r; if(b!=null&&(r=q.poll())!=null){ r.b.put(b); return r; } } try{Thread.sleep(4);}catch(InterruptedException x){Thread.currentThread().interrupt(); break;} } throw new TimeoutException(); } }

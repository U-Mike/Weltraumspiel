package de.weltraumspiel.geraet; import android.hardware.usb.*;
public class Sim { static int f=0; static void soll(boolean b,String t){ System.out.println((b?"  ok      ":"  FEHLER  ")+t); if(!b) f++; }
 static float z(BrillenLeser l){return l.werte()[1];}
 static boolean laeuft(BrillenLeser l,int ms) throws Exception { long e=System.currentTimeMillis()+ms; while(System.currentTimeMillis()<e){ float a=z(l); Thread.sleep(150); if(l.werte()[0]==4&&z(l)!=a) return true; } return false; }
 public static void main(String[] a) throws Exception { final UsbManager m=new UsbManager();
  android.content.Context c=new android.content.ContextWrapper(null){ public Object getSystemService(String n){return m;} public String getPackageName(){return "x";} };
  BrillenLeser l=new BrillenLeser(c){ void fragen(UsbManager u, UsbDevice d){u.requestPermission(d,null);} };
  l.lesen(true); Thread.sleep(700); soll(m.gefragt==1&&l.werte()[0]==2,"fragt genau einmal nach Erlaubnis");
  l.pause(); m.erlaubt=m.da.n; l.weiter(); soll(laeuft(l,2000),"liest nach der Erlaubnis"); int an=m.an; Thread.sleep(1200); soll(m.an==an&&m.offen==1,"laeuft ruhig weiter, ein Startbefehl");
  m.sendet=false; soll(laeuft(l,2000),"Brille verstummt: wieder geweckt");
  m.gesperrt=true; Thread.sleep(300); soll(laeuft(l,6000)&&m.geloest>0,"Anschluss gesperrt: geloest und wieder da");
  m.tot=true; Thread.sleep(3500); soll(l.werte()[0]!=4,"Brille tot: wird gemeldet"); m.tot=false; soll(laeuft(l,6000),"Brille wacht spaet auf: wieder da");
  int g=m.gefragt; m.da=new UsbDevice("/dev/bus/usb/001/003"); m.sendet=false; Thread.sleep(3800); soll(m.gefragt==g+1,"blitzschnell neu angemeldet: fragt noch einmal"); m.erlaubt=m.da.n; soll(laeuft(l,2500)&&l.werte()[6]==2,"danach geht es weiter, Anmeldung 2");
  m.da=null; Thread.sleep(1500); soll(l.werte()[0]==1||l.werte()[0]==5||l.werte()[0]==3,"abgezogen"); m.erlaubt="/dev/bus/usb/001/004"; m.da=new UsbDevice(m.erlaubt); m.sendet=false; soll(laeuft(l,4500),"angesteckt mit Dauererlaubnis: ohne Frage wieder da");
  for(int i=0;i<6;i++){l.lesen(false);Thread.sleep(60);l.lesen(true);Thread.sleep(60);} soll(laeuft(l,4000),"sechsmal schnell X gedrueckt: liest"); soll(m.offen==1,"nur eine Verbindung offen: "+m.offen);
  l.lesen(false); Thread.sleep(600); soll(m.offen==0&&!m.sendet&&l.werte()[0]==0,"aus: Brille abgeschaltet und frei");
  m.ohneVorrat=true; l.lesen(true); soll(laeuft(l,8000),"Geraet kann die neue Leseart nicht: nimmt die alte");
  l.lesen(false); Thread.sleep(500); System.out.println(l.protokoll()); System.out.println(f==0?"SIM: BESTANDEN":"SIM: "+f+" FEHLER"); System.exit(0);} }

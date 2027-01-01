extends Node
## Zugang zum Android-Modul "Geraet". Am PC liefert es Beispielwerte,
## damit sich alle Seiten ohne Geraet pruefen lassen.

signal taste(gedrueckt: bool, code: int, tname: String, scancode: int, wiederholung: int, quelle_name: String, quelle: int)
signal zeiger(art: String, x: float, y: float, werkzeug: int, quelle: int, quelle_name: String)
signal anzeige_geaendert(art: String, id: int)

const VITURE_USB := 0x35CA

var _modul: Object = null
## Nur fuer Pruefungen: ersetzt die echten Stickwerte.
var probe_sticks := PackedFloat32Array()
## Nur fuer Pruefungen: ersetzt die Werte der Brille.
var probe_brille := PackedFloat32Array()


func _ready() -> void:
	if Engine.has_singleton("Geraet"):
		_modul = Engine.get_singleton("Geraet")
		_modul.connect("taste", taste.emit)
		_modul.connect("zeiger", zeiger.emit)
		_modul.connect("anzeige_geaendert", anzeige_geaendert.emit)
	elif OS.has_feature("android"):
		push_error("Android-Modul 'Geraet' fehlt in dieser APK.")


func vorhanden() -> bool:
	return _modul != null


func _lesen(methode: String, beispiel: Dictionary) -> Dictionary:
	if _modul == null:
		return beispiel
	var ergebnis: Variant = JSON.parse_string(str(_modul.call(methode)))
	return ergebnis if ergebnis is Dictionary else {"fehler": methode}


func geraet() -> Dictionary:
	return _lesen("geraet", {
		"hersteller": "PC", "modell": "Testlauf ohne Android", "android": "-", "api": 0, "abis": ["x86_64"],
		"abis64": ["x86_64"], "prozess64": true, "kerne": OS.get_processor_count(), "ram_mb": 0, "version": "PC"})


func grafikchip() -> Dictionary:
	return _lesen("grafikchip", {
		"hersteller": RenderingServer.get_video_adapter_vendor(), "chip": RenderingServer.get_video_adapter_name(),
		"version": RenderingServer.get_video_adapter_api_version()})


func anzeigen() -> Dictionary:
	return _lesen("anzeigen", {"anzeigen": [{"id": 0, "name": "PC-Fenster", "breite": 1920, "hoehe": 1080,
		"modus": "1920x1080@60", "modi": ["1920x1080@60", "3840x1080@60"]}]})


func usb() -> Dictionary:
	return _lesen("usb", {"dienst": true, "geraete": []})


func eingabegeraete() -> Dictionary:
	return _lesen("eingabegeraete", {"geraete": []})


func sensoren() -> Dictionary:
	var viele := []
	for i in 12:
		viele.append({"name": "Beispielsensor mit langem Namen %d" % i})
	return _lesen("sensoren", {"sensoren": viele})


func sensoren_starten() -> void:
	if _modul != null:
		_modul.call("sensorenStarten")


func sensoren_stoppen() -> void:
	if _modul != null:
		_modul.call("sensorenStoppen")


## 12 Werte: Beschleunigung xyz, Drehrate xyz, Schwerkraft xyz, drei Ereigniszaehler.
func sensorwerte() -> PackedFloat32Array:
	var w := PackedFloat32Array()
	if _modul != null:
		w = _modul.call("sensorwerte")
	if w.size() != 12:
		w.resize(12)
	return w


## Controller: linker Stick x y, rechter Stick x y (runter positiv), linker und rechter Abzug, 1 = Controller in Benutzung.
func stickwerte() -> PackedFloat32Array:
	if not probe_sticks.is_empty():
		return probe_sticks
	if _modul != null:
		return _modul.call("stickwerte")
	var w := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		for i in 6:
			w[i] = Input.get_joy_axis(pads[0], i as JoyAxis)
		w[6] = 1.0
	return w


## Beginnt oder beendet das Lesen der Kopfhaltung. Beim ersten Mal fragt Android nach Erlaubnis.
func brille_lesen(an: bool) -> void:
	if _modul != null:
		_modul.call("brilleLesen", an)


## Kopfhaltung: Zustand (siehe Brille.STATUS), Zaehler, Quaternion w x y z, wie oft sie sich angemeldet hat.
func brillenwerte() -> PackedFloat32Array:
	if not probe_brille.is_empty():
		return probe_brille
	var w := PackedFloat32Array()
	if _modul != null:
		w = _modul.call("brillenwerte")
	return w if w.size() == 7 else PackedFloat32Array([1, 0, 1, 0, 0, 0, 0])


## Was mit der Verbindung zur Brille geschah, eine Zeile je Ereignis.
func brillenprotokoll() -> String:
	return str(_modul.call("brillenprotokoll")) if _modul != null else ""


func controller() -> String:
	if _modul != null:
		return str(_modul.call("controller"))
	var pads := Input.get_connected_joypads()
	return Input.get_joy_name(pads[0]) if not pads.is_empty() else "Beispiel-Controller"


## Eigene IPv4-Adresse im Heimnetz oder leer.
func netzadresse() -> String:
	if _modul != null:
		return str(_modul.call("netzadresse"))
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			return a
	return ""


## Paket und Version einer APK-Datei und ob die App Installationen anstossen darf.
func apk_info(datei: String) -> Dictionary:
	if _modul == null:
		return {"paket": "de.weltraumspiel.pilot", "version": "999", "code": 999, "erlaubt": false}
	var w: Variant = JSON.parse_string(str(_modul.call("apkInfo", ProjectSettings.globalize_path(datei))))
	return w if w is Dictionary else {}


## Oeffnet Androids Installationsdialog. Liefert leer oder den Fehler.
func apk_installieren(datei: String) -> String:
	return str(_modul.call("apkInstallieren", ProjectSettings.globalize_path(datei))) if _modul != null else "Das geht nur auf dem Android-Gerät."


func waermestufe() -> int:
	return int(_modul.call("waermestufe")) if _modul != null else -1


## Name der erkannten VITURE-Brille oder leer. Sucht per USB und per Bildschirmname.
func viture() -> String:
	for g: Dictionary in usb().get("geraete", []):
		if int(g.get("hersteller_id", 0)) == VITURE_USB or "viture" in (str(g.get("hersteller", "")) + str(g.get("name", ""))).to_lower():
			return "USB: %s" % g.get("name", "?")
	for a: Dictionary in anzeigen().get("anzeigen", []):
		if "viture" in (str(a.get("name", "")) + str(a.get("produkt", ""))).to_lower():
			return "Bildschirm: %s" % a.get("produkt", a.get("name", "?"))
	return ""

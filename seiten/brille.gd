extends Seite
## USB, Bildschirmmodus und Protokoll beim Umschalten der Brille auf 3D.

var _zeit := 1.0
var _felder: Array[Label] = []
var _modi: Label
var _log: Label


func start() -> void:
	kopf("Brille und Bildschirm", "Seite offen lassen und Brille auf 3D schalten (L1 lange).     Zurück: Menü")
	for i in 6:
		_felder.append(zeile(i, ["VITURE erkannt", "USB-Geräte", "Bildschirm", "Modus jetzt", "Bild der App", "Weitere Schirme"][i], "-"))
	text("Mögliche Modi", Vector2(RAND, 561), 42, BLASS, 470)
	_modi = text("", Vector2(RAND + 480, 564), 34, TEXT, BREITE - 480)
	_modi.max_lines_visible = 3
	text("Protokoll", Vector2(RAND, 725), 42, BLASS, 470)
	_log = text("", Vector2(RAND + 480, 728), 34, TEXT, BREITE - 480)
	_aktualisieren()


func _process(delta: float) -> void:
	_zeit -= delta
	if _zeit <= 0.0:
		_zeit = 1.0
		_aktualisieren()


func _setzen(i: int, t: String, f := TEXT) -> void:
	_felder[i].text = t
	_felder[i].add_theme_color_override("font_color", f)


func _aktualisieren() -> void:
	var v := Geraet.viture()
	haupt.ergebnisse["viture"] = v
	_setzen(0, "JA   " + v if v != "" else "NEIN", jafarbe(v != ""))
	var u := Geraet.usb()
	var namen := PackedStringArray()
	for g: Dictionary in u.get("geraete", []):
		namen.append("%s %04X:%04X" % [g.get("name", "?"), int(g.get("hersteller_id", 0)), int(g.get("produkt_id", 0))])
	haupt.ergebnisse["usb"] = namen
	_setzen(1, "%d   %s" % [namen.size(), ", ".join(namen)])
	var alle: Array = Geraet.anzeigen().get("anzeigen", [])
	if alle.size() > 0:
		var a: Dictionary = alle[0]
		_setzen(2, ("%s   %s" % [a.get("name", "?"), a.get("produkt", "")]).strip_edges())
		_setzen(3, "%s Hz" % str(a.get("modus", "?")).replace("@", "  mit  ").replace("x", " x "), AKZENT)
		_modi.text = ", ".join(PackedStringArray(a.get("modi", [])))
	var g2 := get_window().size
	_setzen(4, "%d x %d     Ausgabe %s" % [g2.x, g2.y, "3D" if Einstellungen.stereo else "2D"], AKZENT)
	_setzen(5, str(maxi(0, alle.size() - 1)))
	_log.text = "\n".join(PackedStringArray(haupt.protokoll.slice(-5)))
	haupt.stereo.ui_neu()

extends Seite
## Alles Wichtige auf zwei Blaettern.

const LEISTUNG := preload("res://seiten/leistung.gd")

var _blatt := 0


func start() -> void:
	_zeichnen()


func aktion(n: String) -> void:
	if n == "links" or n == "rechts" or n == "ok":
		_blatt = 1 - _blatt
		_zeichnen()
	else:
		super(n)


func _zeichnen() -> void:
	leeren()
	kopf("Ergebnis  %d / 2" % (_blatt + 1), "Zum Verschicken: Punkt 8 der Diagnose.     Links / Rechts: Blatt wechseln     Zurück: Menü")
	var e := haupt.ergebnisse
	var offen := "noch nicht getestet"
	if _blatt == 0:
		var g := Geraet.geraet()
		var c := Geraet.grafikchip()
		var alle: Array = Geraet.anzeigen().get("anzeigen", [{}])
		var a: Dictionary = alle[0] if alle.size() > 0 else {}
		zeile(0, "Gerät", "%s %s" % [g.get("hersteller", "?"), g.get("modell", "?")], AKZENT)
		zeile(1, "Android", "%s  (API %d)" % [g.get("android", "?"), int(g.get("api", 0))])
		zeile(2, "Prozessor", ("%s %s  %s" % [g.get("soc", ""), g.get("plattform", ""), g.get("cpu_teile", "")]).strip_edges())
		zeile(3, "CPU-Typen", "%s   App: %s" % [", ".join(PackedStringArray(g.get("abis", []))), "64 Bit" if bool(g.get("prozess64", false)) else "32 Bit"])
		zeile(4, "Grafikchip", "%s   Multiview %s" % [c.get("chip", "?"), ja(bool(c.get("multiview", false)))])
		zeile(5, "RAM frei / gesamt", "%d / %d MB" % [int(g.get("ram_frei_mb", 0)), int(g.get("ram_mb", 0))])
		var f := get_window().size
		zeile(6, "Bildschirm", "%s   App %d x %d   %s" % [a.get("modus", "?"), f.x, f.y, a.get("name", "")])
		var v := Geraet.viture()
		zeile(7, "VITURE-Brille", v if v != "" else "nicht erkannt", jafarbe(v != ""))
		var usb: Array = Geraet.usb().get("geraete", [])
		zeile(8, "USB-Host / Geräte", "%s / %d" % [ja(bool(g.get("usb_host", false))), usb.size()])
		var s := offen
		if e.has("beschleunigung"):
			s = "Beschleunigung %s   Drehrate %s" % [ja(e["beschleunigung"]), ja(e["drehrate"])]
		zeile(9, "Sensordaten", s)
		zeile(10, "Air-Mouse", str(e.get("zeiger", "nichts empfangen")))
		zeile(11, "3D-Tiefe / Augen", "%d   %s" % [Einstellungen.tiefe, "getauscht" if Einstellungen.augen_tauschen else "normal"])
	else:
		if e.has("leistung"):
			LEISTUNG.tabelle(self, e["leistung"], 160.0, 62.0)
		else:
			text("Leistungstest: " + offen, Vector2(RAND, 170), 42, WARNUNG)
		var teile := PackedStringArray()
		var tasten: Dictionary = e.get("tasten", {})
		for code: int in tasten:
			teile.append("%s %d" % [tasten[code]["name"], code])
		text("Tasten (gleichzeitig max. %d):  %s" % [int(e.get("tasten_gleichzeitig", 0)), ", ".join(teile) if teile.size() > 0 else offen], Vector2(RAND, 630), 36, TEXT)
		var sensoren: PackedStringArray = e.get("sensoren_namen", PackedStringArray([offen]))
		text("Sensoren:  %s" % (", ".join(sensoren) if sensoren.size() > 0 else "keine"), Vector2(RAND, 850), 30, BLASS).max_lines_visible = 2
	haupt.stereo.ui_neu()

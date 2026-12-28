extends Seite
## Zeigt jede Taste mit Android-Code. Verlassen: Zurueck 2 Sekunden halten.

var _gross: Label
var _klein: Label
var _liste: Label
var _zeiger: Label
var _gleich: Label
var _gedrueckt := {}
var _zeiger_anzahl := 0


func start() -> void:
	kopf("Tasten-Test", "Jede Taste einmal kurz und einmal lang drücken.     Verlassen: Zurück 2 Sekunden halten")
	_gross = text("Bitte eine Taste drücken", Vector2(RAND, 150), 76, TEXT)
	_klein = text("", Vector2(RAND, 260), 40, BLASS)
	_gleich = text("", Vector2(RAND, 320), 40, BLASS)
	_liste = text("", Vector2(RAND, 400), 40, TEXT)
	_liste.add_theme_constant_override("line_spacing", 4)
	_zeiger = text("Air-Mouse / Zeiger: noch nichts empfangen", Vector2(RAND, 905), 38, BLASS)
	Geraet.taste.connect(_taste)
	Geraet.zeiger.connect(_zeiger_ereignis)
	_liste_zeichnen()


func ende() -> void:
	Geraet.taste.disconnect(_taste)
	Geraet.zeiger.disconnect(_zeiger_ereignis)


func aktion(_n: String) -> void:
	pass # Hier wird nur angezeigt, nichts bedient.


func _process(_delta: float) -> void:
	if Eingabe.dauer("zurueck") > 2.0:
		haupt.diagnose()


func _taste(unten: bool, code: int, tname: String, scan: int, wiederholung: int, gname: String, quelle: int) -> void:
	var tasten: Dictionary = haupt.ergebnisse.get_or_add("tasten", {})
	var jetzt := Time.get_ticks_msec()
	if unten:
		if not _gedrueckt.has(code):
			_gedrueckt[code] = jetzt
		var t: Dictionary = tasten.get_or_add(code, {"name": tname, "scan": scan, "geraet": gname, "lang": 0.0})
		t["wiederholung"] = maxi(int(t.get("wiederholung", 0)), wiederholung)
		haupt.ergebnisse["tasten_gleichzeitig"] = maxi(int(haupt.ergebnisse.get("tasten_gleichzeitig", 0)), _gedrueckt.size())
		_gross.text = "%s   Code %d" % [tname, code]
		_gross.add_theme_color_override("font_color", GUT)
	else:
		var d := (jetzt - int(_gedrueckt.get(code, jetzt))) / 1000.0
		_gedrueckt.erase(code)
		if tasten.has(code):
			tasten[code]["lang"] = maxf(float(tasten[code]["lang"]), d)
		_gross.text = "%s   Code %d   (%.1f s)" % [tname, code, d]
		_gross.add_theme_color_override("font_color", TEXT)
	_klein.text = "Scancode %d   Quelle 0x%X   %s" % [scan, quelle, gname]
	_liste_zeichnen()


func _liste_zeichnen() -> void:
	var tasten: Dictionary = haupt.ergebnisse.get("tasten", {})
	var teile := PackedStringArray()
	for code: int in tasten:
		teile.append("%s %d" % [tasten[code]["name"], code])
	_liste.text = "Bisher erkannt (%d):\n%s" % [teile.size(), "   |   ".join(teile)]
	_gleich.text = "Meiste Tasten gleichzeitig: %d     (bitte Hoch + Rechts zusammen drücken)" % int(haupt.ergebnisse.get("tasten_gleichzeitig", 0))
	haupt.stereo.ui_neu()


func _zeiger_ereignis(art: String, x: float, y: float, _w: int, quelle: int, gname: String) -> void:
	_zeiger_anzahl += 1
	haupt.ergebnisse["zeiger"] = gname
	_zeiger.text = "Air-Mouse / Zeiger: %s  x %d  y %d  Quelle 0x%X  %s  (%d)" % [art, int(x), int(y), quelle, gname, _zeiger_anzahl]
	_zeiger.add_theme_color_override("font_color", GUT)
	haupt.stereo.ui_neu()

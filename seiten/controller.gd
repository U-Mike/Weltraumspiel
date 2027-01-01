extends Seite
## Steuerung: Belegung waehlen und die Sticks live pruefen. Liegt als Blatt ueber den Einstellungen.

const LISTE := [["stick_mode", "Stick-Belegung"], ["stick_ziehen", "Nase hoch"], ["empfindlichkeit", "Empfindlichkeit"],
	["freier_flug", "Loopings, Rollen, Rückenflug"], ["stick_aufrichten", "Von allein aufrichten"], ["lenkhilfe", "Lenkhilfe zum Ziel"],
	["hoch_umkehren", "Fernbedienung: oben und unten tauschen"], ["autofeuer", "Laser feuert von allein"]]
const OBEN := 196.0
const HOEHE := 43.0
const RADIUS := 104.0
const MITTEN: Array[Vector2] = [Vector2(330, 740), Vector2(790, 740)]

var zurueck: Callable
var _wahl := 0
var _werte: Array[Label] = []
var _namen: Array[Label] = []
var _balken: ColorRect
var _status: Label
var _knoepfe: Label
var _punkte: Array[Panel] = []
var _texte: Array[Label] = []
var _stand := ""
var _gemeldet := ""


func start() -> void:
	# Hier werden die Sticks geprueft, sie sollen dabei nichts verstellen.
	Eingabe.menue_sticks = false
	var grund := ColorRect.new()
	grund.color = Color(0.015, 0.03, 0.065)
	grund.size = size
	add_child(grund)
	kopf("Steuerung und Controller", "Steuerkreuz: wählen und ändern     B oder Zurück: fertig")
	_status = text("", Vector2(RAND, 140), 36, BLASS)
	_balken = ColorRect.new()
	_balken.color = Color(0.10, 0.32, 0.48)
	_balken.size = Vector2(BREITE, HOEHE)
	add_child(_balken)
	for i in LISTE.size():
		_namen.append(text(LISTE[i][1], Vector2(RAND + 30, OBEN + i * HOEHE), 35, BLASS, 900))
		_werte.append(text("", Vector2(RAND + 1000, OBEN + i * HOEHE), 35, TEXT, 680))
	for i in 2:
		_kreis(MITTEN[i], RADIUS, Color(0.10, 0.18, 0.28), AKZENT)
		_punkte.append(_kreis(MITTEN[i], 26.0, AKZENT, AKZENT))
		for k in 2:
			var l := text("", MITTEN[i] + Vector2(-240, -RADIUS - 48 if k == 0 else RADIUS + 8), 30, TEXT, 480)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_texte.append(l)
	text("Freier Flug", Vector2(1090, 544), 32, AKZENT, 720)
	text("LT: schneller     LB: Ansicht     Y: Pfeile\nA: Warp, hinab, landen\nMenütaste: Ziele in diesem Sonnensystem\nRB: Sternkarte, noch einmal: Milchstraße\nX: Umsehen mit der Brille     B: Blick geradeaus", Vector2(1090, 582), 30, TEXT, 760)
	text("Missionen", Vector2(1090, 810), 32, AKZENT, 720)
	text("LT: Boost     RT: Laser     LB: Ansicht\nX: Umsehen     B, Menü: Pause", Vector2(1090, 848), 31, TEXT, 760)
	text("Racedrohne im freien Flug", Vector2(RAND, 896), 30, AKZENT, 900)
	text("Gas: Schub nach oben, Mitte trägt die Drohne     LB: Schwerkraft", Vector2(RAND, 932), 28, TEXT, 980)
	_knoepfe = text("", Vector2(1090, 940), 32, GUT, 720)
	_zeichnen()


func ende() -> void:
	Eingabe.menue_sticks = true


func _kreis(mitte: Vector2, r: float, innen: Color, rand_: Color) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = innen
	s.border_color = rand_
	s.set_border_width_all(4)
	s.set_corner_radius_all(int(r))
	p.add_theme_stylebox_override("panel", s)
	p.size = Vector2.ONE * r * 2.0
	p.position = mitte - Vector2.ONE * r
	add_child(p)
	return p


func _wert(n: String) -> String:
	var w: Variant = Einstellungen.get(n)
	match n:
		"stick_mode": return "Mode %d%s" % [w, "   (Standard)" if w == 4 else ""]
		"stick_ziehen": return "Stick zu dir ziehen" if w else "Stick nach vorn drücken"
		"empfindlichkeit": return "%d von 10" % w
	return "ja" if w else "nein"


func _zeichnen() -> void:
	for i in LISTE.size():
		_werte[i].text = "‹  %s  ›" % _wert(LISTE[i][0])
		_namen[i].add_theme_color_override("font_color", Color.WHITE if i == _wahl else BLASS)
	_balken.position = Vector2(RAND, OBEN + _wahl * HOEHE)
	var f := Eingabe.stick_aufgaben()
	for i in 2:
		_texte[i * 2].text = "%s:  hoch/runter = %s" % [["Links", "Rechts"][i], f[i * 2]]
		_texte[i * 2 + 1].text = "links/rechts = %s" % f[i * 2 + 1]
	haupt.stereo.ui_neu()


func _process(_delta: float) -> void:
	var s: Array[Vector2] = [Eingabe.links, Eingabe.rechts]
	var unten := Eingabe.knoepfe_unten()
	var stand := "%s|%s|%s|%s" % [s[0].snappedf(0.02), s[1].snappedf(0.02), unten, Eingabe.controller]
	if stand == _stand:
		return
	_stand = stand
	for i in 2:
		_punkte[i].position = MITTEN[i] + Vector2(s[i].x, -s[i].y).limit_length(1.0) * (RADIUS - 30.0) - Vector2.ONE * 26.0
	_knoepfe.text = "" if unten.is_empty() else "Gedrückt:  " + ", ".join(unten)
	if Eingabe.controller:
		_status.text = "Verbunden:  %s     Bewege die Sticks zum Testen." % Geraet.controller()
		_merken()
	else:
		_status.text = "Koppeln: Bluetooth am Gerät öffnen, am Controller die Koppeltaste halten."
	_status.add_theme_color_override("font_color", GUT if Eingabe.controller else WARNUNG)
	# Fuer den Emulatortest: welche Achse gerade weit ausgelenkt ist.
	var weit := ""
	for i in 2:
		for a in 2:
			if absf(s[i][a]) > 0.8:
				weit += " %s%s%s" % [["links", "rechts"][i], "xy"[a], "+" if s[i][a] > 0.0 else "-"]
	if unten.size() + weit.length() > 0 and weit + str(unten) != _gemeldet:
		_gemeldet = weit + str(unten)
		print("CONTROLLER%s %s" % [weit, " ".join(unten)])
	haupt.stereo.ui_neu()


## Fuer den Diagnosebericht: Name und wie weit jede Achse gekommen ist.
func _merken() -> void:
	var c: Dictionary = haupt.ergebnisse.get_or_add("controller", {"min": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "max": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]})
	c["name"] = Geraet.controller()
	var w := [Eingabe.links.x, Eingabe.links.y, Eingabe.rechts.x, Eingabe.rechts.y, Eingabe.abzug.x, Eingabe.abzug.y]
	for i in 6:
		c["min"][i] = minf(c["min"][i], w[i])
		c["max"][i] = maxf(c["max"][i], w[i])


func aktion(n: String) -> void:
	match n:
		"zurueck":
			zurueck.call()
			return
		"hoch": _wahl = posmod(_wahl - 1, LISTE.size())
		"runter": _wahl = posmod(_wahl + 1, LISTE.size())
		"links": Einstellungen.verstellen(LISTE[_wahl][0], -1)
		"rechts", "ok": Einstellungen.verstellen(LISTE[_wahl][0], 1)
	Klang.effekt("klick")
	_zeichnen()

extends Seite
## Einstellungen. Aus dem Hauptmenue und aus der Pause erreichbar.

const LISTE := [
	["stereo", "Bild"], ["tiefe", "3D-Tiefe"], ["augen_tauschen", "Augen tauschen"], ["cockpit", "Ansicht"], ["schwierigkeit", "Schwierigkeit (ab nächstem Start)"],
	["qualitaet", "Schärfe"], ["schnelle_ausgabe", "Schnelle Bildausgabe"], ["bildrate_zeigen", "Bildrate anzeigen"], ["empfindlichkeit", "Lenkung: Empfindlichkeit"],
	["freier_flug", "Loopings und Rückenflug"], ["hoch_umkehren", "Oben und unten umkehren"], ["lenkhilfe", "Lenkhilfe zum Ziel"], ["autofeuer", "Laser feuert von allein"], ["controller", "Xbox-Controller"],
	["ruhige_kamera", "Ruhige Kamera"], ["randabdunklung", "Rand abdunkeln bei Boost"], ["musik", "Musik"], ["effekte", "Effekte"], ["update", "Nach Update suchen"],
]
const HOEHE := 43.6
const OBEN := 143.0
const CONTROLLER := preload("res://seiten/controller.gd")
const UPDATE := preload("res://seiten/update.gd")

var zurueck: Callable
## Steht nach der Rueckkehr von der Update-Seite wieder auf deren Zeile.
var beim_update := false
var _wahl := 0
var _blatt: Seite
var _liste: Array = []
var _namen: Array[Label] = []
var _werte: Array[Label] = []
var _balken: ColorRect


func start() -> void:
	# In der Flugpause fehlt die Update-Zeile: Ein Update wuerde die Mission beenden.
	_liste = LISTE if haupt.seite == self else LISTE.slice(0, -1)
	if beim_update:
		_wahl = _liste.size() - 1
	var grund := ColorRect.new()
	grund.color = Color(0.015, 0.03, 0.065, 0.86)
	grund.position = Vector2(60, 30)
	grund.size = Vector2(1800, 1020)
	add_child(grund)
	kopf("Einstellungen", "Hoch / Runter: wählen     Links / Rechts: ändern     Zurück: fertig")
	_balken = ColorRect.new()
	_balken.color = Color(0.10, 0.32, 0.48)
	_balken.size = Vector2(BREITE, HOEHE)
	add_child(_balken)
	for i in _liste.size():
		_namen.append(text(_liste[i][1], Vector2(RAND + 30, OBEN + i * HOEHE), 36, BLASS, 900))
		_werte.append(text("", Vector2(RAND + 1000, OBEN + i * HOEHE), 36, TEXT, 680))
	_zeichnen()


func _wert(n: String) -> String:
	if n == "controller":
		return "Mode %d" % Einstellungen.stick_mode
	if n == "update":
		return "installiert: %s" % Geraet.geraet().get("version", "")
	var w: Variant = Einstellungen.get(n)
	match n:
		"stereo": return "3D (zwei Bildhälften)" if w else "2D"
		"cockpit": return "Cockpit" if w else "hinter dem Schiff"
		"schwierigkeit": return Einstellungen.SCHWIERIGKEITEN[w]
		"qualitaet": return Einstellungen.QUALITAETEN[w]
		"tiefe": return "%d von 10%s" % [w, "   (Standard)" if w == 4 else ""]
	if w is bool:
		return "ja" if w else "nein"
	return "%d von 10" % w if w > 0 else "aus"


func _zeichnen() -> void:
	for i in _liste.size():
		_werte[i].text = ("%s     OK" if _liste[i][0] in ["update", "controller"] else "‹  %s  ›") % _wert(_liste[i][0])
		_namen[i].add_theme_color_override("font_color", Color.WHITE if i == _wahl else BLASS)
	_balken.position = Vector2(RAND, OBEN + _wahl * HOEHE)
	haupt.stereo.ui_neu()


func ende() -> void:
	if _blatt != null:
		_blatt.ende()


func _controller_auf() -> void:
	_blatt = CONTROLLER.new()
	_blatt.haupt = haupt
	_blatt.zurueck = func() -> void:
		_blatt.ende()
		_blatt.queue_free()
		_blatt = null
		_zeichnen()
	add_child(_blatt)
	_blatt.start()
	print("BLATT-CONTROLLER")


func aktion(n: String) -> void:
	if _blatt != null:
		_blatt.aktion(n)
		return
	if _liste[_wahl][0] in ["update", "controller"] and n in ["links", "rechts", "ok"]:
		if n == "ok":
			Klang.effekt("klick", 1.3)
			if _liste[_wahl][0] == "controller":
				_controller_auf()
			else:
				haupt.oeffnen(UPDATE.new())
		return
	match n:
		"zurueck":
			if zurueck.is_valid():
				zurueck.call()
			else:
				haupt.menue()
			return
		"hoch": _wahl = posmod(_wahl - 1, _liste.size())
		"runter": _wahl = posmod(_wahl + 1, _liste.size())
		"links": Einstellungen.verstellen(_liste[_wahl][0], -1)
		"rechts", "ok": Einstellungen.verstellen(_liste[_wahl][0], 1)
	Klang.effekt("klick")
	_zeichnen()

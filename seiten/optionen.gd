extends Seite
## Einstellungen. Aus dem Hauptmenue und aus der Pause erreichbar.

const LISTE := [
	["stereo", "Bild"], ["tiefe", "3D-Tiefe"], ["augen_tauschen", "Augen tauschen"], ["qualitaet", "Schärfe"],
	["ansicht", "Ansicht"], ["pfeile", "Pfeile zu den nächsten Zielen"], ["umsehen", "Umsehen mit der Brille"],
	["ruhige_kamera", "Ruhige Kamera"], ["randabdunklung", "Rand abdunkeln bei Boost"], ["schwierigkeit", "Schwierigkeit der Missionen"],
	["musik", "Musik"], ["effekte", "Effekte"], ["steuerung", "Steuerung und Controller"],
	["update", "Nach Update suchen"], ["diagnose", "Diagnose, Bericht und Quellen"],
]
## Diese Zeilen oeffnen mit OK eine eigene Seite.
const SEITEN: Array[String] = ["steuerung", "update", "diagnose"]
const HOEHE := 54.0
const OBEN := 152.0
const CONTROLLER := preload("res://seiten/controller.gd")
const UPDATE := preload("res://seiten/update.gd")

var zurueck: Callable
var _wahl := 0
var _blatt: Seite
var _liste: Array = []
var _namen: Array[Label] = []
var _werte: Array[Label] = []
var _balken: ColorRect
var _brille := ""


func start() -> void:
	# In der Flugpause fehlen Update und Diagnose: Sie wuerden den Flug beenden.
	_liste = LISTE if haupt.seite == self else LISTE.slice(0, -2)
	if haupt.seite == self:
		_wahl = haupt.optionen_wahl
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
		_namen.append(text(_liste[i][1], Vector2(RAND + 30, OBEN + 2 + i * HOEHE), 40, BLASS, 900))
		_werte.append(text("", Vector2(RAND + 1000, OBEN + 2 + i * HOEHE), 40, TEXT, 680))
	_zeichnen()


func _wert(n: String) -> String:
	if n == "steuerung":
		return "Mode %d" % Einstellungen.stick_mode
	if n == "diagnose":
		return ""
	if n == "umsehen":
		return "aus" if not Einstellungen.umsehen else "an,  %s" % Brille.status()
	if n == "update":
		return "installiert: %s" % Geraet.geraet().get("version", "")
	var w: Variant = Einstellungen.get(n)
	match n:
		"stereo": return "3D (zwei Bildhälften)" if w else "2D"
		"ansicht": return Einstellungen.ANSICHTEN[w]
		"schwierigkeit": return Einstellungen.SCHWIERIGKEITEN[w]
		"qualitaet": return Einstellungen.QUALITAETEN[w]
		"tiefe": return "%d von 10%s" % [w, "   (Standard)" if w == 4 else ""]
	if w is bool:
		return "ja" if w else "nein"
	return "%d von 10" % w if w > 0 else "aus"


func _zeichnen() -> void:
	for i in _liste.size():
		_werte[i].text = (("%s     OK" if _liste[i][0] in SEITEN else "‹  %s  ›") % _wert(_liste[i][0])).strip_edges()
		_namen[i].add_theme_color_override("font_color", Color.WHITE if i == _wahl else BLASS)
	_balken.position = Vector2(RAND, OBEN + _wahl * HOEHE)
	haupt.stereo.ui_neu()


## Der Zustand der Brille aendert sich auch ohne Tastendruck.
func _process(_delta: float) -> void:
	if Einstellungen.umsehen and _blatt == null and _brille != Brille.status():
		_brille = Brille.status()
		_zeichnen()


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
	if _liste[_wahl][0] in SEITEN and n in ["links", "rechts", "ok"]:
		if n == "ok":
			Klang.effekt("klick", 1.3)
			if haupt.seite == self:
				haupt.optionen_wahl = _wahl
			match _liste[_wahl][0]:
				"steuerung": _controller_auf()
				"update": haupt.oeffnen(UPDATE.new())
				"diagnose": haupt.diagnose()
		return
	match n:
		"zurueck":
			if zurueck.is_valid():
				zurueck.call()
			else:
				haupt.optionen_wahl = 0
				haupt.menue()
			return
		"hoch": _wahl = posmod(_wahl - 1, _liste.size())
		"runter": _wahl = posmod(_wahl + 1, _liste.size())
		"links": Einstellungen.verstellen(_liste[_wahl][0], -1)
		"rechts", "ok": Einstellungen.verstellen(_liste[_wahl][0], 1)
	Klang.effekt("klick")
	_zeichnen()

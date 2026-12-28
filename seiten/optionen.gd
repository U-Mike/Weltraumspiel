extends Seite
## Einstellungen. Aus dem Hauptmenue und aus der Pause erreichbar.

const LISTE := [
	["stereo", "Bild"], ["tiefe", "3D-Tiefe"], ["augen_tauschen", "Augen tauschen"], ["cockpit", "Ansicht"], ["schwierigkeit", "Schwierigkeit (ab nächstem Start)"],
	["qualitaet", "Schärfe"], ["schnelle_ausgabe", "Schnelle Bildausgabe"], ["bildrate_zeigen", "Bildrate anzeigen"], ["empfindlichkeit", "Lenkung: Empfindlichkeit"],
	["hoch_umkehren", "Oben und unten umkehren"], ["lenkhilfe", "Lenkhilfe zum Ziel"], ["autofeuer", "Laser feuert von allein"],
	["ruhige_kamera", "Ruhige Kamera"], ["randabdunklung", "Rand abdunkeln bei Boost"], ["musik", "Musik"], ["effekte", "Effekte"],
]
const HOEHE := 51.0

var zurueck: Callable
var _wahl := 0
var _namen: Array[Label] = []
var _werte: Array[Label] = []
var _balken: ColorRect


func start() -> void:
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
	for i in LISTE.size():
		_namen.append(text(LISTE[i][1], Vector2(RAND + 30, 150 + i * HOEHE), 40, BLASS, 900))
		_werte.append(text("", Vector2(RAND + 1000, 150 + i * HOEHE), 40, TEXT, 680))
	_zeichnen()


func _wert(n: String) -> String:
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
	for i in LISTE.size():
		_werte[i].text = "‹  %s  ›" % _wert(LISTE[i][0])
		_namen[i].add_theme_color_override("font_color", Color.WHITE if i == _wahl else BLASS)
	_balken.position = Vector2(RAND, 150 + _wahl * HOEHE)
	haupt.stereo.ui_neu()


func aktion(n: String) -> void:
	match n:
		"zurueck":
			if zurueck.is_valid():
				zurueck.call()
			else:
				haupt.menue()
			return
		"hoch": _wahl = posmod(_wahl - 1, LISTE.size())
		"runter": _wahl = posmod(_wahl + 1, LISTE.size())
		"links": Einstellungen.verstellen(LISTE[_wahl][0], -1)
		"rechts", "ok": Einstellungen.verstellen(LISTE[_wahl][0], 1)
	Klang.effekt("klick")
	_zeichnen()

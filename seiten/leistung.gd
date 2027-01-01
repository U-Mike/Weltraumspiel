extends Seite
## Misst die Bildrate mit der echten Spielszene in mehreren Schaerfestufen.

const EINSCHWINGEN := 1.5
const MESSEN := 5.0
## Name, Augen, Schaerfestufe, direkte Ausgabe (spart einen Kopiervorgang, nur Android), weggelassener Teil.
## Gemessen wird mitten in den Saturnringen, die letzten fünf Stufen zum Vergleich an anderen Orten.
const STUFEN := [
	["2D  1280 x 720", 1, 4, true, ""],
	["3D  2 mal 640 x 360", 2, 0, true, ""],
	["3D  2 mal 960 x 540", 2, 2, true, ""],
	["3D  2 mal 1280 x 720", 2, 4, true, ""],
	["  ohne Saturn und Himmel", 2, 4, true, "himmel"],
	["  Mars-Canyon", 2, 4, true, "mars"],
	["  Jupiter-Wolken", 2, 4, true, "jupiter"],
	["  Enceladus-Tunnel", 2, 4, true, "tunnel"],
	["  Neptun-Sturm", 2, 4, true, "sturm"],
	["  Erdorbit", 2, 4, true, "erde"],
]

var _welt: Flugwelt
var _nr := -1
var _zeit := 0.0
var _misst := false
var _bilder := 0
var _messung := Messung.new()
var _cpu := 0.0
var _gpu := 0.0
var _skript := 0.0
var _oben: Label
var _werte: Array = []


func start() -> void:
	haupt.stereo.ui_klein = true
	haupt.stereo.msaa = Viewport.MSAA_2X
	_oben = text("", Vector2(RAND, 60), 48, AKZENT)
	_welt_bauen(Saturnflug.new(7, {"abschnitt": Saturnflug.PROBEN}))
	haupt.stereo.szene_an = true
	haupt.stereo.ui_streifen = [Vector2(0.04, 0.17)]
	haupt.stereo.messen(true)
	_weiter()


func _welt_bauen(neu: Flugwelt) -> void:
	if _welt != null:
		_welt.queue_free()
	_welt = neu
	_welt.automatik = true
	_welt.kopf = haupt.stereo
	# In den ersten Bildern wird alles einmal vorab gezeichnet, das soll niemand sehen.
	_bilder = 0
	haupt.stereo.schleier(1.0)
	haupt.stereo.add_sibling(_welt)
	# Wer mitten in einer Mission einsteigt, hat keinen Vorspann und steht schon am richtigen Platz.
	if _welt.im_vorspann:
		_welt.vorspann_ueberspringen()


func ende() -> void:
	if _welt != null:
		_welt.queue_free()
		_welt = null
	haupt.stereo.messen(false)
	haupt.stereo.schleier(0.0)
	haupt.stereo.direkt = Einstellungen.schnelle_ausgabe
	haupt.stereo.ui_klein = false
	haupt.stereo.msaa = Viewport.MSAA_DISABLED
	Klang.triebwerk(0.0)


func _weiter() -> void:
	_nr += 1
	_zeit = 0.0
	_misst = false
	if _nr >= STUFEN.size():
		_fertig()
		return
	var s: Array = STUFEN[_nr]
	haupt.stereo.stufe = s[2]
	haupt.stereo.augen_erzwingen = s[1]
	haupt.stereo.direkt = s[3]
	match s[4]:
		"mars": _welt_bauen(Marsflug.new(7, {"abschnitt": Marsflug.STEINE}))
		"jupiter": _welt_bauen(Jupiterflug.new(7, {"abschnitt": Jupiterflug.SUCHE}))
		"tunnel": _welt_bauen(Enceladusflug.new(7, {"abschnitt": Enceladusflug.TUNNEL}))
		"sturm": _welt_bauen(Neptunflug.new(7, {"abschnitt": Neptunflug.STURM}))
		"erde": _welt_bauen(Orbitflug.new(7))
	_welt.weglassen(s[4])
	_oben.text = "Leistungstest %d von %d:   %s\nBitte nichts drücken …" % [_nr + 1, STUFEN.size(), s[0].strip_edges()]
	haupt.stereo.ui_neu()
	print("LEISTUNG-STUFE %d" % _nr)


func _process(delta: float) -> void:
	if _welt == null:
		return
	var vorher := Time.get_ticks_usec()
	_welt.schritt(delta)
	_skript += (Time.get_ticks_usec() - vorher) / 1000.0
	_bilder += 1
	if _bilder == Flugwelt.AUFWAERMEN + 2:
		haupt.stereo.schleier(0.0)
		print("LEISTUNG-BILD %d" % _nr) # Ab jetzt ist etwas zu sehen.
	_zeit += delta
	if not _misst and _zeit >= EINSCHWINGEN:
		_misst = true
		_messung.leeren()
		_cpu = 0.0
		_gpu = 0.0
		_skript = 0.0
	if _misst:
		_messung.bild()
		var z := haupt.stereo.zeichenzeit()
		_cpu += z.x
		_gpu += z.y
		if _zeit >= EINSCHWINGEN + MESSEN:
			var n := maxf(1.0, _messung.anzahl())
			_werte.append([STUFEN[_nr][0], _messung.schnitt(), _messung.ein_prozent(), _messung.schlechtestes(), _cpu / n, _gpu / n, _skript / n])
			_weiter()


func _fertig() -> void:
	haupt.ergebnisse["leistung"] = _werte
	for w: Array in _werte:
		print("Leistung %s: %.1f Bilder/s, zaeh %.1f" % [w[0], w[1], w[2]])
	haupt.ergebnisse_sichern()
	ende()
	haupt.stereo.szene_an = false
	haupt.stereo.ui_streifen = []
	haupt.stereo.augen_erzwingen = 0
	leeren()
	kopf("Leistungstest – Ergebnis", "Wird gespeichert.     Zurück: Menü")
	tabelle(self, _werte, 175.0, 69.0)
	text("Schnitt über %d Sekunden. „Zäh“ = Bildrate im langsamsten Prozent.   Wärmestufe %d" % [int(MESSEN), Geraet.waermestufe()], Vector2(RAND, 880), 34, BLASS)
	haupt.stereo.ui_neu()
	print("LEISTUNGSTEST-FERTIG")


static func tabelle(ziel: Seite, werte: Array, oben: float, hoehe := 82.0) -> void:
	for i in werte.size():
		var w: Array = werte[i]
		var y := oben + i * hoehe
		var f := GUT if w[1] >= 55.0 else (WARNUNG if w[1] >= 29.0 else SCHLECHT)
		ziel.text(w[0], Vector2(RAND, y), 42, BLASS, 800)
		ziel.text("%d Bilder/s" % roundi(w[1]), Vector2(RAND + 800, y), 42, f, 300)
		ziel.text("zäh %d" % roundi(w[2]), Vector2(RAND + 1110, y), 42, f, 220)
		ziel.text("max %d ms" % roundi(w[3]), Vector2(RAND + 1360, y), 42, BLASS, 340)

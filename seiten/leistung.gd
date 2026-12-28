extends Seite
## Faehrt die Testszene in sieben Schaerfestufen ab und misst die Bildrate.

const SZENE := preload("res://skripte/flugszene.gd")
const EINSCHWINGEN := 2.0
const MESSEN := 6.0
## Name, Augen, Schaerfestufe, Kantenglaettung
const STUFEN := [
	["2D  1280 x 720", 1, 4, false],
	["2D  1920 x 1080", 1, 6, false],
	["3D  2 mal 960 x 540", 2, 2, false],
	["3D  2 mal 1280 x 720", 2, 4, false],
	["3D  2 mal 1280 x 720 geglättet", 2, 4, true],
	["3D  2 mal 1600 x 900", 2, 5, false],
	["3D  2 mal 1920 x 1080", 2, 6, false],
]

var _szene: Node3D
var _nr := -1
var _zeit := 0.0
var _misst := false
var _messung := Messung.new()
var _oben: Label
var _werte: Array = []


func start() -> void:
	_oben = text("", Vector2(RAND, 60), 48, AKZENT)
	_szene = SZENE.new()
	haupt.stereo.add_sibling(_szene)
	_szene.kopf = haupt.stereo
	_szene.vorfuehrung = true
	haupt.stereo.bildebene = 14.0
	haupt.stereo.szene_an = true
	_weiter()


func ende() -> void:
	if _szene != null:
		_szene.queue_free()
		_szene = null
	haupt.stereo.msaa = Viewport.MSAA_DISABLED


func _weiter() -> void:
	_nr += 1
	_zeit = 0.0
	_misst = false
	if _nr >= STUFEN.size():
		_fertig()
		return
	var s: Array = STUFEN[_nr]
	haupt.stereo.stufe = s[2]
	haupt.stereo.msaa = Viewport.MSAA_2X if s[3] else Viewport.MSAA_DISABLED
	haupt.stereo.augen_erzwingen = s[1]
	_oben.text = "Leistungstest %d von %d:   %s\nBitte nichts drücken …" % [_nr + 1, STUFEN.size(), s[0]]
	haupt.stereo.ui_neu()


func _process(delta: float) -> void:
	if _szene == null:
		return
	_zeit += delta
	if not _misst and _zeit >= EINSCHWINGEN:
		_misst = true
		_messung.leeren()
	if _misst:
		_messung.bild()
		if _zeit >= EINSCHWINGEN + MESSEN:
			_werte.append([STUFEN[_nr][0], _messung.schnitt(), _messung.ein_prozent(), _messung.schlechtestes()])
			_weiter()


func _fertig() -> void:
	haupt.ergebnisse["leistung"] = _werte
	for w: Array in _werte:
		print("Leistung %s: %.1f Bilder/s, zaeh %.1f" % [w[0], w[1], w[2]])
	haupt.ergebnisse_sichern()
	print("LEISTUNGSTEST-FERTIG")
	haupt.ergebnisse["waerme"] = Geraet.waermestufe()
	ende()
	haupt.stereo.szene_an = false
	haupt.stereo.augen_erzwingen = 0
	leeren()
	kopf("Leistungstest – Ergebnis", "Wird gespeichert.     Zurück: Menü")
	tabelle(self, _werte, 180.0)
	text("Schnitt über %d Sekunden. „Zäh“ = Bildrate im langsamsten Prozent.   Wärmestufe %d" % [int(MESSEN), Geraet.waermestufe()], Vector2(RAND, 880), 34, BLASS)
	haupt.stereo.ui_neu()


static func tabelle(ziel: Seite, werte: Array, oben: float, hoehe := 82.0) -> void:
	for i in werte.size():
		var w: Array = werte[i]
		var y := oben + i * hoehe
		var f := GUT if w[1] >= 55.0 else (WARNUNG if w[1] >= 29.0 else SCHLECHT)
		ziel.text(w[0], Vector2(RAND, y), 42, BLASS, 800)
		ziel.text("%d Bilder/s" % roundi(w[1]), Vector2(RAND + 800, y), 42, f, 300)
		ziel.text("zäh %d" % roundi(w[2]), Vector2(RAND + 1110, y), 42, f, 220)
		ziel.text("max %d ms" % roundi(w[3]), Vector2(RAND + 1360, y), 42, BLASS, 340)

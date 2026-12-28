extends Seite
## Kleiner Flug durch ein Asteroidenfeld mit Bildrate.

const SZENE := preload("res://skripte/flugszene.gd")

var _szene: Node3D
var _anzeige: Label
var _hilfe: Label
var _kreuz: Label
var _zeit := 0.0
var _seit_start := 0.0
var _messung := Messung.new()


func start() -> void:
	_anzeige = text("", Vector2(RAND, 60), 42, GUT)
	_kreuz = text("+", Vector2(860, 480), 72, AKZENT, 200)
	_kreuz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hilfe = text("Steuerkreuz: lenken     OK kurz: Schärfe ändern     OK lang: Boost     Zurück: Menü", Vector2(RAND, 960), 38, TEXT)
	_szene = SZENE.new()
	haupt.stereo.add_sibling(_szene)
	_szene.kopf = haupt.stereo
	haupt.stereo.bildebene = 14.0
	haupt.stereo.stufe = 4
	haupt.stereo.szene_an = true
	Eingabe.ok_kurz.connect(_schaerfe)


func ende() -> void:
	Eingabe.ok_kurz.disconnect(_schaerfe)
	_szene.queue_free()


func _schaerfe() -> void:
	var s := haupt.stereo
	s.stufe = 2 if s.stufe == Stereo.STUFEN.size() - 1 else s.stufe + 1
	_messung.leeren()


func _process(delta: float) -> void:
	_szene.lenken(Eingabe.richtung(), Eingabe.dauer("ok") >= Eingabe.LANG)
	_messung.bild()
	_zeit += delta
	_seit_start += delta
	if _hilfe.visible and _seit_start > 12.0:
		_hilfe.visible = false
		haupt.stereo.ui_neu()
	if _zeit >= 0.5:
		_zeit = 0.0
		var a := haupt.stereo.aufloesung()
		_anzeige.text = "%d Bilder/s    langsamstes Bild %d ms    %s%d x %d    %d km/s" % [
			roundi(_messung.schnitt()), roundi(_messung.schlechtestes()),
			"2 mal " if haupt.stereo.zwei_augen() else "", a.x, a.y, roundi(_szene.tempo)]
		_anzeige.add_theme_color_override("font_color", GUT if _messung.schnitt() >= 55 else (WARNUNG if _messung.schnitt() >= 29 else SCHLECHT))
		_messung.kuerzen()
		haupt.stereo.ui_neu()

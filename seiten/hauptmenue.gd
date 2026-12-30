extends Seite
## Startbildschirm des Spiels mit dem zuletzt besuchten Planeten im Hintergrund.

const HANGAR := preload("res://seiten/hangar.gd")
const OPTIONEN := preload("res://seiten/optionen.gd")
const TEILEN := preload("res://seiten/teilen.gd")
const QUELLEN := preload("res://seiten/quellen.gd")
const EINTRAEGE := 9
const FLUG := preload("res://seiten/flug.gd")

var _zeilen: Array[Label] = []
var _hinweis: Label
var _beenden_gefragt := false
var _himmel: Himmel
var _station: MeshInstance3D
var _zeit := 0.0


func start() -> void:
	_himmel = Himmel.new(haupt.menue_ort)
	haupt.stereo.add_sibling(_himmel)
	_station = Himmel._koerper(load("res://netze/station.res"), "netz", {"oberflaeche": load("res://grafik/oberflaeche.png"), "streulicht": 0.05}, Vector3(34, 12, -150), _himmel)
	_station.visible = haupt.menue_ort == "erde"
	haupt.stereo.stufe = 3
	haupt.stereo.msaa = Viewport.MSAA_2X
	haupt.stereo.bildebene = 40.0
	haupt.stereo.szene_an = true
	# Dunkler Verlauf hinter der Schrift, damit sie auch vor Wolken lesbar bleibt.
	var v := GradientTexture2D.new()
	v.gradient = Gradient.new()
	v.gradient.colors = PackedColorArray([Color(0, 0.01, 0.03, 0.80), Color(0, 0.01, 0.03, 0.0)])
	v.gradient.offsets = PackedFloat32Array([0.45, 1.0])
	var grund := TextureRect.new()
	grund.texture = v
	grund.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grund.size = Vector2(1250, 1080)
	add_child(grund)
	text("WELTRAUMSPIEL", Vector2(RAND, 110), 104, Color.WHITE)
	var n := 0
	for id in Karriere.FOLGE:
		n += 1 if id != "orbit" and Karriere.geschafft(id) else 0
	text("%d von %d Missionen geschafft" % [n, Karriere.FOLGE.size() - 1], Vector2(RAND + 6, 240), 42, AKZENT)
	for i in EINTRAEGE:
		_zeilen.append(text("", Vector2(RAND, 325 + i * 69), 48, BLASS, 1000))
	_hinweis = text("", Vector2(RAND, 965), 36, BLASS)
	Klang.musik("saturn" if haupt.menue_ort == "saturn" else "orbit")
	_drehen()
	_zeichnen()


func ende() -> void:
	_himmel.queue_free()
	haupt.stereo.msaa = Viewport.MSAA_DISABLED


func _process(delta: float) -> void:
	_zeit += delta
	_drehen()


func _drehen() -> void:
	RenderingServer.global_shader_parameter_set("spielzeit", _zeit)
	if _himmel.art == "saturn":
		haupt.stereo.global_transform = Saturnflug.fernblick(_himmel, _zeit * 0.004, 0.92) * Transform3D(Basis(Vector3.UP, 0.27), Vector3.ZERO)
		_himmel.sterne_folgen(haupt.stereo.global_position)
		return
	haupt.stereo.global_transform = Transform3D(Basis.from_euler(Vector3(-0.10 + sin(_zeit * 0.07) * 0.02, 0.05 + sin(_zeit * 0.05) * 0.05, 0)), Vector3.ZERO)
	_station.basis = Basis.from_euler(Vector3(0.35, 0.9, _zeit * 0.05))


func _zeichnen() -> void:
	var e := ["Freier Flug", "Karriere", "Hangar:  %s" % Schiffe.DATEN[Spielstand.daten()["schiff"]]["name"], "Bild:  %s" % ("3D (zwei Bildhälften)" if Einstellungen.stereo else "2D"), "Einstellungen",
		"Diagnose und Leistungstest", "Ergebnisse verschicken", "Quellen und Lizenzen", "Beenden"]
	for i in EINTRAEGE:
		_zeilen[i].text = ("›  " if i == haupt.menue_wahl else "    ") + e[i]
		_zeilen[i].add_theme_color_override("font_color", Color.WHITE if i == haupt.menue_wahl else BLASS)
	_hinweis.text = "Wirklich beenden? Zurück = ja, andere Taste = nein" if _beenden_gefragt else "Steuerkreuz: wählen     OK: öffnen     Zurück: beenden"
	_hinweis.add_theme_color_override("font_color", WARNUNG if _beenden_gefragt else BLASS)
	haupt.stereo.ui_neu()


func aktion(n: String) -> void:
	if n == "zurueck":
		if _beenden_gefragt:
			get_tree().quit()
			return
		_beenden_gefragt = true
	elif _beenden_gefragt:
		_beenden_gefragt = false
	elif n == "hoch":
		haupt.menue_wahl = posmod(haupt.menue_wahl - 1, EINTRAEGE)
	elif n == "runter":
		haupt.menue_wahl = posmod(haupt.menue_wahl + 1, EINTRAEGE)
	elif n == "ok":
		_oeffnen()
		return
	Klang.effekt("klick")
	_zeichnen()


func _oeffnen() -> void:
	Klang.effekt("klick", 1.3)
	match haupt.menue_wahl:
		0:
			var f: Seite = FLUG.new()
			f.mission = "frei"
			haupt.oeffnen(f)
		1: haupt.karte()
		2: haupt.oeffnen(HANGAR.new())
		3:
			Einstellungen.verstellen("stereo", 1)
			_zeichnen()
		4:
			var o: Seite = OPTIONEN.new()
			o.zurueck = haupt.menue
			haupt.oeffnen(o)
		5: haupt.diagnose()
		6:
			var t: Seite = TEILEN.new()
			t.heim = "menue"
			haupt.oeffnen(t)
		7: haupt.oeffnen(QUELLEN.new())
		8:
			_beenden_gefragt = true
			_zeichnen()

extends Seite
## Hangar: Schiff und Farbe aussuchen. Was zu sehen ist, gilt sofort.

const LAENGE := 320.0 # Balken der Schiffswerte

var _himmel: Himmel
var _buehne := Node3D.new()
var _netz: MeshInstance3D
var _nr := 0
var _lack := 0
var _zeit := 0.0
var _name: Label
var _art: Label
var _text: Label
var _farbe: Label
var _werte: Array[ColorRect] = []
var _proben: Array[ColorRect] = []


func start() -> void:
	heim = "menue"
	_himmel = Himmel.new("erde")
	haupt.stereo.add_sibling(_himmel)
	_himmel.add_child(_buehne)
	haupt.stereo.stufe = 3
	haupt.stereo.msaa = Viewport.MSAA_2X
	haupt.stereo.bildebene = 13.0
	haupt.stereo.szene_an = true
	haupt.stereo.global_transform = Transform3D(Basis.from_euler(Vector3(-0.12, 0.02, 0)), Vector3.ZERO)
	var v := GradientTexture2D.new()
	v.gradient = Gradient.new()
	v.gradient.colors = PackedColorArray([Color(0, 0.01, 0.03, 0.86), Color(0, 0.01, 0.03, 0.0)])
	v.gradient.offsets = PackedFloat32Array([0.62, 1.0])
	var g := TextureRect.new()
	g.texture = v
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.size = Vector2(1240, 1080)
	add_child(g)
	text("HANGAR", Vector2(RAND, 50), 40, AKZENT)
	_name = text("", Vector2(RAND, 92), 80, Color.WHITE, 950)
	_art = text("", Vector2(RAND, 192), 38, AKZENT, 950)
	_text = text("", Vector2(RAND, 246), 34, TEXT, 960)
	var tafel := ColorRect.new()
	tafel.color = Color(0.0, 0.015, 0.04, 0.72)
	tafel.position = Vector2(1200, 742)
	tafel.size = Vector2(620, 220)
	add_child(tafel)
	var i := 0
	for a: String in Schiffe.BALKEN:
		text(Schiffe.BALKEN[a][0], Vector2(1230, 752 + i * 50), 34, TEXT, 260)
		for hinten: bool in [true, false]:
			var b := ColorRect.new()
			b.color = Color(0.16, 0.24, 0.34) if hinten else AKZENT
			b.position = Vector2(1470, 768 + i * 50)
			b.size = Vector2(LAENGE, 20)
			add_child(b)
			if not hinten:
				_werte.append(b)
		i += 1
	text("Farbe", Vector2(RAND, 470), 38, AKZENT)
	_farbe = text("", Vector2(RAND, 520), 52, Color.WHITE, 860)
	# Eine Probe je Lack: links die Hauptfarbe, rechts die Zierfarbe
	for l in Schiffe.LACKE.size():
		for k in 2:
			var c := ColorRect.new()
			c.color = (Schiffe.LACKE[l][1 + k] as Color).linear_to_srgb()
			c.position = Vector2(RAND + l * 112 + k * 46, 620)
			c.size = Vector2(46, 46)
			add_child(c)
			_proben.append(c)
	text("Links, Rechts: Schiff     Hoch, Runter: Farbe     OK: fertig", Vector2(RAND, 985), 36, BLASS)
	_nr = Schiffe.LISTE.find(Spielstand.schiff())
	_zeigen()
	_drehen(0.0)
	Klang.musik("orbit")
	_zeichnen()


func ende() -> void:
	_himmel.queue_free()
	haupt.stereo.msaa = Viewport.MSAA_DISABLED


func _process(delta: float) -> void:
	_drehen(delta)


func _drehen(delta: float) -> void:
	_zeit += delta
	RenderingServer.global_shader_parameter_set("spielzeit", _zeit)
	_buehne.transform = Transform3D(Basis.from_euler(Vector3(0.16 + 0.05 * sin(_zeit * 0.4), 2.5 + _zeit * 0.35, 0.04)), Vector3(4.5, -0.6, -14.0))


func _id() -> String:
	return Schiffe.LISTE[_nr]


## Stellt das gewaehlte Schiff auf die Buehne.
func _zeigen() -> void:
	for k in _buehne.get_children():
		k.queue_free()
	var d: Dictionary = Schiffe.DATEN[_id()]
	_lack = Spielstand.lack(_id())
	var w := {"oberflaeche": load("res://grafik/oberflaeche.png"), "streulicht": 0.24, "glut": 1.0}
	w.merge(Schiffe.lackwerte(_lack))
	_netz = Himmel._koerper(load("res://netze/%s.res" % d["netz"]), "netz", w, Vector3.ZERO, _buehne)
	_netz.scale = Vector3.ONE * (1.25 if _id() == "renndrohne" else 0.92)
	Schiffe.rotoren(_id(), _netz)


func _lackieren() -> void:
	var w := Schiffe.lackwerte(_lack)
	for n: String in w:
		(_netz.material_override as ShaderMaterial).set_shader_parameter(n, w[n])


func _zeichnen() -> void:
	var d: Dictionary = Schiffe.DATEN[_id()]
	_name.text = "‹  %s  ›" % d["name"]
	_art.text = "%s     %d von %d" % [d["art"], _nr + 1, Schiffe.LISTE.size()]
	_text.text = d["text"]
	_farbe.text = Schiffe.LACKE[_lack][0]
	for i in _proben.size():
		var an: bool = floori(i / 2.0) == _lack
		_proben[i].position.y = 606.0 if an else 620.0
		_proben[i].size.y = 74.0 if an else 46.0
	var i := 0
	for a: String in Schiffe.BALKEN:
		var b: Array = Schiffe.BALKEN[a]
		_werte[i].size.x = LAENGE * clampf((d[a] - b[1]) / (b[2] - b[1]), 0.05, 1.0)
		i += 1
	haupt.stereo.ui_neu()


func aktion(n: String) -> void:
	match n:
		"links", "rechts":
			_nr = posmod(_nr + (1 if n == "rechts" else -1), Schiffe.LISTE.size())
			Spielstand.schiff_waehlen(_id())
			_zeigen()
		"hoch", "runter":
			_lack = posmod(_lack + (1 if n == "runter" else -1), Schiffe.LACKE.size())
			Spielstand.lackieren(_id(), _lack)
			_lackieren()
		_:
			Klang.effekt("klick", 1.3)
			haupt.menue()
			return
	Klang.effekt("klick")
	_zeichnen()

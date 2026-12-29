extends Seite
## Hangar: Schiffe ansehen, kaufen, ausbauen und lackieren. Bezahlt wird nur mit Credits aus dem Spiel.

const LAENGE := 320.0 # Balken der Schiffswerte

var _himmel: Himmel
var _buehne := Node3D.new()
var _netz: MeshInstance3D
var _nr := 0
var _wahl := 0
## Vorschau eines Lacks, der noch nicht gekauft ist.
var _lack := 0
var _zeit := 0.0
var _name: Label
var _art: Label
var _text: Label
var _geld: Label
var _werte: Array[ColorRect] = []
var _zeilen: Array[Label] = []
var _preise: Array[Label] = []
var _hinweis: Label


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
	_geld = text("", Vector2(1210, 50), 46, WARNUNG, 600)
	_geld.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_name = text("", Vector2(RAND, 92), 80, Color.WHITE, 950)
	_art = text("", Vector2(RAND, 192), 38, AKZENT, 950)
	_text = text("", Vector2(RAND, 246), 34, TEXT, 960)
	var tafel := ColorRect.new()
	tafel.color = Color(0.0, 0.015, 0.04, 0.72)
	tafel.position = Vector2(1200, 742)
	tafel.size = Vector2(620, 220)
	add_child(tafel)
	var i := 0
	for a: String in Schiffe.AUSBAU:
		text(Schiffe.AUSBAU[a][0], Vector2(1230, 752 + i * 50), 34, TEXT, 260)
		for hinten: bool in [true, false]:
			var b := ColorRect.new()
			b.color = Color(0.16, 0.24, 0.34) if hinten else AKZENT
			b.position = Vector2(1470, 768 + i * 50)
			b.size = Vector2(LAENGE, 20)
			add_child(b)
			if not hinten:
				_werte.append(b)
		i += 1
	for z in 7:
		_zeilen.append(text("", Vector2(RAND, 384 + z * 74), 46, BLASS, 860))
		var p := text("", Vector2(RAND + 740, 386 + z * 74), 40, WARNUNG, 330)
		p.autowrap_mode = TextServer.AUTOWRAP_OFF
		_preise.append(p)
	_hinweis = text("", Vector2(RAND, 920), 36, BLASS, 1000)
	text("Hoch, Runter: wählen     Links, Rechts: Schiff oder Lack wechseln     OK: bestätigen     Zurück: Hauptmenü", Vector2(RAND, 995), 32, BLASS)
	_nr = Schiffe.LISTE.find(Spielstand.daten()["schiff"])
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
	_lack = Spielstand.schiff(_id())["lack"]
	var w := {"oberflaeche": load("res://grafik/oberflaeche.png"), "streulicht": 0.24, "glut": 1.0}
	w.merge(Schiffe.lackwerte(_lack))
	_netz = Himmel._koerper(load("res://netze/%s.res" % d["netz"]), "netz", w, Vector3.ZERO, _buehne)
	_netz.scale = Vector3.ONE * 0.92
	_wahl = 0


func _lackieren() -> void:
	var w := Schiffe.lackwerte(_lack)
	for n: String in w:
		(_netz.material_override as ShaderMaterial).set_shader_parameter(n, w[n])


## Zeilen: [Kennung, Text, rechts, geht]
func _liste() -> Array:
	var id := _id()
	var d: Dictionary = Schiffe.DATEN[id]
	var geld: int = Spielstand.daten()["guthaben"]
	var e := []
	if not Spielstand.besitzt(id):
		if Spielstand.geschafft() < d["ab"]:
			e.append(["kaufen", "Kaufen", "ab %d Mission%s" % [d["ab"], "" if d["ab"] == 1 else "en"], false])
		else:
			e.append(["kaufen", "Kaufen", _tausend(d["preis"]), geld >= d["preis"]])
		return e
	if Spielstand.daten()["schiff"] == id:
		e.append(["waehlen", "Dein aktuelles Schiff", "✓", true])
	else:
		e.append(["waehlen", "Mit diesem Schiff fliegen", "", true])
	var s := Spielstand.schiff(id)
	for a: String in Schiffe.AUSBAU:
		var stufe := int(s["ausbau"].get(a, 0))
		var t := "%s verbessern   %s" % [Schiffe.AUSBAU[a][0], "● ".repeat(stufe) + "○ ".repeat(3 - stufe)]
		if stufe >= Schiffe.PREISE.size():
			e.append([a, t, "voll", false])
		elif Spielstand.geschafft() < Schiffe.AUSBAU_AB[stufe]:
			e.append([a, t, "ab %d Missionen" % Schiffe.AUSBAU_AB[stufe], false])
		else:
			e.append([a, t, _tausend(Schiffe.PREISE[stufe]), geld >= Schiffe.PREISE[stufe]])
	var l: Array = Schiffe.LACKE[_lack]
	var hat: bool = _lack in s["lacke"]
	e.append(["lack", "Lack:  ‹ %s ›" % l[0], "✓" if _lack == s["lack"] else ("" if hat else _tausend(l[3])), hat or geld >= l[3]])
	return e


static func _tausend(n: int) -> String:
	var t := str(n)
	return t if t.length() < 4 else t.left(-3) + "." + t.right(3)


func _zeichnen() -> void:
	var d: Dictionary = Schiffe.DATEN[_id()]
	var e := _liste()
	_wahl = mini(_wahl, e.size())
	_geld.text = "%s Credits" % _tausend(Spielstand.daten()["guthaben"])
	_name.text = ("›  " if _wahl == 0 else "") + d["name"] + ("  ‹" if _wahl == 0 else "")
	_art.text = "%s     Schiff %d von %d" % [d["art"], _nr + 1, Schiffe.LISTE.size()]
	_text.text = d["text"]
	var w := Schiffe.werte(_id())
	var i := 0
	for a: String in Schiffe.AUSBAU:
		var voll: float = 1.6 if a in ["tempo", "wendig"] else 2.8
		var leer: float = 0.5 if a in ["tempo", "wendig"] else 0.2
		_werte[i].size.x = LAENGE * clampf((w[a] - leer) / (voll - leer), 0.05, 1.0)
		i += 1
	for z in _zeilen.size():
		var da := z < e.size()
		_zeilen[z].text = "" if not da else ("›  " if z + 1 == _wahl else "    ") + e[z][1]
		_preise[z].text = "" if not da else e[z][2]
		var f := Color.WHITE if z + 1 == _wahl else BLASS
		_zeilen[z].add_theme_color_override("font_color", f)
		if da:
			_preise[z].add_theme_color_override("font_color", GUT if e[z][2] == "✓" else (WARNUNG if e[z][3] else Color(0.55, 0.45, 0.42)))
	haupt.stereo.ui_neu()


func aktion(n: String) -> void:
	var e := _liste()
	if n == "zurueck":
		haupt.menue()
		return
	_hinweis.text = ""
	if n == "hoch" or n == "runter":
		_wahl = posmod(_wahl + (1 if n == "runter" else -1), e.size() + 1)
		Klang.effekt("klick")
	elif n == "links" or n == "rechts":
		var s := 1 if n == "rechts" else -1
		Klang.effekt("klick")
		if _wahl > 0 and e[_wahl - 1][0] == "lack":
			_lack = posmod(_lack + s, Schiffe.LACKE.size())
			_lackieren()
		else:
			_nr = posmod(_nr + s, Schiffe.LISTE.size())
			var alt := _wahl
			_zeigen()
			_wahl = mini(alt, _liste().size()) if alt != _liste().size() else alt
	elif n == "ok":
		_ok(e)
	_zeichnen()


func _ok(e: Array) -> void:
	if _wahl == 0:
		_wahl = 1
		Klang.effekt("klick")
		return
	var z: Array = e[_wahl - 1]
	var gut := false
	match z[0]:
		"kaufen": gut = Spielstand.schiff_kaufen(_id())
		"waehlen":
			Spielstand.schiff_waehlen(_id())
			gut = true
		"lack": gut = Spielstand.lackieren(_id(), _lack)
		_: gut = Spielstand.ausbauen(_id(), z[0])
	if gut:
		Klang.effekt("bergung", 1.2)
		_hinweis.text = {"kaufen": "Gekauft! Du fliegst jetzt mit diesem Schiff.", "waehlen": "Startklar.", "lack": "Frisch lackiert."}.get(z[0], "Verbesserung eingebaut.")
		_hinweis.add_theme_color_override("font_color", GUT)
	else:
		Klang.effekt("klick", 0.6)
		_hinweis.text = "Schon voll ausgebaut." if z[2] == "voll" else ("Dafür musst du erst mehr Missionen schaffen." if (z[2] as String).begins_with("ab ") else "Dafür reichen deine Credits noch nicht.")
		_hinweis.add_theme_color_override("font_color", WARNUNG)

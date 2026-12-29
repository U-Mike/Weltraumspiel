extends Seite
## Karte des Sonnensystems. Links und rechts waehlen einen Ort, OK oeffnet die Einweisung.

const EINWEISUNG := "res://seiten/einweisung.gd" # Nicht vorab laden, die Einweisung laedt schon diese Seite.
const FARBEN: Array[Color] = [Color(0.45, 0.95, 0.55), Color(0.86, 0.55, 0.32), Color(0.80, 0.86, 0.92), Color(1.0, 0.82, 0.25)]

var _himmel: Himmel
var _planeten := {}
var _wege := {}
var _wahl := 0
var _wo := 0.0
var _zeit := 0.0
var _ort: Label
var _titel: Label
var _stand: Label
var _hinweis: Label
var _punkte: Array[ColorRect] = []


func start() -> void:
	heim = "menue"
	_himmel = Himmel.new("karte")
	haupt.stereo.add_sibling(_himmel)
	haupt.stereo.stufe = 3
	haupt.stereo.msaa = Viewport.MSAA_2X
	haupt.stereo.bildebene = 26.0
	haupt.stereo.szene_an = true
	_bauen()
	var grund := ColorRect.new()
	grund.color = Color(0.0, 0.01, 0.03, 0.62)
	grund.position = Vector2(0, 700)
	grund.size = Vector2(1920, 380)
	add_child(grund)
	text("Karriere", Vector2(RAND, 50), 64, AKZENT)
	var s := text("%d Credits" % Spielstand.daten()["guthaben"], Vector2(1210, 62), 46, WARNUNG, 600)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ort = _mittig(722, 68, Color.WHITE)
	_titel = _mittig(808, 46, AKZENT)
	_stand = _mittig(872, 40, TEXT)
	_hinweis = _mittig(985, 36, BLASS)
	for i in Karriere.LISTE.size():
		var p := ColorRect.new()
		p.size = Vector2(26, 10)
		p.position = Vector2(960 - Karriere.LISTE.size() * 22 + i * 44, 952)
		add_child(p)
		_punkte.append(p)
	if haupt.karte_wahl == "":
		haupt.karte_wahl = Karriere.naechste()
	_wahl = maxi(0, Karriere.LISTE.find(haupt.karte_wahl))
	_wo = _wahl
	Klang.musik("orbit")
	_bewegen(0.0)
	_zeichnen()


func _mittig(y: float, gr: int, f: Color) -> Label:
	var l := text("", Vector2(RAND, y), gr, f)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _bauen() -> void:
	var x := 0.0
	for id in Karriere.LISTE:
		var k: Array = Karriere.DATEN[id]["karte"]
		var r: float = k[1]
		var knoten := Node3D.new()
		x += r + 7.0
		knoten.position = Vector3(x, 0, 0)
		x += r + 7.0
		_himmel.add_child(knoten)
		var kugel := Himmel._koerper(Himmel._kugel(r, 48, 24), "planet", {"karte": load("res://grafik/%s.jpg" % k[0]), "dunst": k[2], "hell": 1.15, "weich": 0.12}, Vector3.ZERO, knoten)
		kugel.basis = Basis(Vector3.UP, deg_to_rad(k[3]))
		if id == "guertel":
			_guertel(knoten)
		elif id == "saturn":
			knoten.rotation = Vector3(0.38, 0.0, -0.22)
			var ring := Himmel._koerper(Himmel._scheibe(1.20, 2.35, false), "kartenring", {"ringe": load("res://grafik/saturnringe.png")}, Vector3.ZERO, knoten)
			ring.scale = Vector3.ONE * r * 0.86
			ring = Himmel._koerper(Himmel._scheibe(1.20, 2.35, true), "kartenring", {"ringe": load("res://grafik/saturnringe.png")}, Vector3.ZERO, knoten)
			ring.scale = Vector3.ONE * r * 0.86
		_planeten[id] = [knoten, kugel, r]


## Ein Schwarm kleiner Brocken rund um Ceres.
func _guertel(eltern: Node3D) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 5
	for i in 16:
		var b := Himmel._koerper(load("res://netze/fels_mittel.res"), "netz", {"oberflaeche": load("res://grafik/oberflaeche.png"), "streulicht": 0.15},
			Vector3(z.randf_range(-6.5, 6.5), z.randf_range(-3.2, 3.2), z.randf_range(-4.0, 3.0)), eltern)
		b.basis = Basis(Vector3(z.randfn(), z.randfn(), z.randfn()).normalized(), z.randf() * TAU).scaled(Vector3.ONE * z.randf_range(0.15, 0.55))


func ende() -> void:
	_himmel.queue_free()
	haupt.stereo.msaa = Viewport.MSAA_DISABLED


func _process(delta: float) -> void:
	_bewegen(delta)


func _bewegen(delta: float) -> void:
	_zeit += delta
	RenderingServer.global_shader_parameter_set("spielzeit", _zeit)
	_wo = lerpf(_wo, _wahl, 1.0 - exp(-5.0 * delta)) if delta > 0.0 else _wo
	var a := clampi(floori(_wo), 0, Karriere.LISTE.size() - 1)
	var b := mini(a + 1, Karriere.LISTE.size() - 1)
	var x: Array = [_planeten[Karriere.LISTE[a]], _planeten[Karriere.LISTE[b]]]
	var t := _wo - a
	# Grosse Planeten brauchen mehr Abstand, kleine rueckt die Kamera naeher.
	var weit := lerpf(_abstand(x[0][2]), _abstand(x[1][2]), t)
	var mitte: Vector3 = (x[0][0].position as Vector3).lerp(x[1][0].position, t)
	haupt.stereo.global_transform = Transform3D(Basis.from_euler(Vector3(-0.13, 0, 0)), mitte + Vector3(0, weit * 0.02, weit))
	haupt.stereo.bildebene = weit
	_himmel.sterne_folgen(haupt.stereo.global_position)
	for id: String in _planeten:
		(_planeten[id][1] as Node3D).rotate_y(delta * 0.05)


static func _abstand(r: float) -> float:
	return 11.0 + r * 3.3


func _zeichnen() -> void:
	var id: String = Karriere.LISTE[_wahl]
	var d: Dictionary = Karriere.DATEN[id]
	var m := Spielstand.mission(id)
	_ort.text = "‹   %s   ›" % d["ort"]
	_titel.text = d["titel"]
	var farbe := TEXT
	if d.get("bald", false):
		_stand.text = "Diese Mission kommt mit einem der nächsten Updates"
		farbe = BLASS
	elif not Karriere.offen(id):
		_stand.text = "Gesperrt.  Schaffe zuerst die Mission am Ort: %s" % Karriere.DATEN[d["nach"]]["ort"]
		farbe = SCHLECHT
	elif not Spielstand.zwischenstand(id).is_empty():
		_stand.text = "Angefangen.  Du kannst weiterfliegen: %s" % Karriere.abschnitte(id)[Spielstand.zwischenstand(id)["abschnitt"]]
		farbe = WARNUNG
	elif not m.is_empty():
		_stand.text = "%s   %d Punkte" % ["Geschafft" if m["medaille"] == 0 else "Medaille: " + Spielstand.MEDAILLEN[m["medaille"]], m["punkte"]]
		farbe = FARBEN[m["medaille"]]
	else:
		_stand.text = "Zum Üben, immer offen" if id == "orbit" else "Neue Mission"
		farbe = GUT
	_stand.add_theme_color_override("font_color", farbe)
	_hinweis.text = "Links und Rechts: Ort wählen     %sZurück: Hauptmenü" % ("OK: öffnen     " if Karriere.offen(id) else "")
	for i in _punkte.size():
		var p: String = Karriere.LISTE[i]
		var pm := Spielstand.mission(p)
		var f := Color(0.18, 0.24, 0.34) if not Karriere.offen(p) else (Color(0.45, 0.62, 0.80) if pm.is_empty() else FARBEN[pm["medaille"]])
		_punkte[i].color = f
		_punkte[i].size.y = 18.0 if i == _wahl else 8.0
		_punkte[i].position.y = 947.0 if i == _wahl else 952.0
	haupt.stereo.ui_neu()


func aktion(n: String) -> void:
	if n == "zurueck":
		haupt.menue()
		return
	if n == "links" or n == "rechts":
		_wahl = clampi(_wahl + (1 if n == "rechts" else -1), 0, Karriere.LISTE.size() - 1)
		haupt.karte_wahl = Karriere.LISTE[_wahl]
		Klang.effekt("klick")
	elif n == "ok":
		if not Karriere.offen(Karriere.LISTE[_wahl]):
			Klang.effekt("klick", 0.6)
			return
		Klang.effekt("klick", 1.3)
		var s: Seite = load(EINWEISUNG).new()
		s.mission = Karriere.LISTE[_wahl]
		haupt.oeffnen(s)
		return
	_zeichnen()

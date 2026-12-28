extends Node3D
## Testszene fuer 3D-Wirkung und Leistung: Planet, Mond, Sonne, Sterne,
## Asteroidenfeld, Staub und ein einfaches Cockpit. Alles selbst erzeugt.

const SONNE := Vector3(-0.55, 0.28, -0.79)
## Licht faellt etwas seitlicher als die sichtbare Sonne, sonst waere alles Schattenseite.
const LICHT := Vector3(-0.62, 0.36, 0.40)
const TEMPO := 32.0
const TEMPO_BOOST := 95.0

## Wird jedes Bild bewegt (die Stereo-Kamera).
var kopf: Node3D
## Fliegt von allein eine Kurve, fuer den Leistungstest.
var vorfuehrung := false
var tempo := TEMPO

var _himmel: Node3D
var _cockpit: Node3D
var _feld_material: Array[ShaderMaterial] = []
var _ort := Vector3.ZERO
var _drehrate := Vector2.ZERO
var _gier := 0.0
var _nick := 0.0
var _zeit := 0.0
var _eingabe := Vector2.ZERO
var _boost := false


func _ready() -> void:
	var u := WorldEnvironment.new()
	u.environment = Environment.new()
	u.environment.background_mode = Environment.BG_COLOR
	u.environment.background_color = Color(0.004, 0.006, 0.014)
	add_child(u)
	var licht := DirectionalLight3D.new()
	licht.light_energy = 1.6
	licht.light_color = Color(1.0, 0.95, 0.88)
	add_child(licht)
	licht.look_at_from_position(LICHT * 10.0, Vector3.ZERO)

	_himmel = Node3D.new()
	add_child(_himmel)
	_sterne()
	_planet(Vector3(0.42, -0.10, -1.0).normalized() * 3000.0, 900.0, "res://grafik/planet.jpg", 1.0, Color(0.30, 0.58, 1.0))
	_planet(Vector3(-0.42, 0.16, -1.0).normalized() * 1800.0, 90.0, "res://grafik/mond.jpg", 0.0, Color(0, 0, 0))
	_schein(SONNE * 5000.0, 2600.0, Color(1.0, 0.86, 0.62), 0.10)

	_feld(_brocken(2, 7), 130, 0.8, 5.5, 260.0, 11)
	_feld(_brocken(1, 3), 420, 0.12, 0.8, 200.0, 12)
	_feld(_brocken(0, 5), 700, 0.015, 0.04, 60.0, 13)
	_cockpit_bauen()


func lenken(richtung: Vector2, boost: bool) -> void:
	_eingabe = richtung
	_boost = boost


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_zeit += delta
	if vorfuehrung:
		_eingabe = Vector2(sin(_zeit * 0.5), cos(_zeit * 0.37) * 0.6)
	# Weich anfahren: Tasten kennen nur an und aus.
	_drehrate = _drehrate.lerp(_eingabe * Vector2(0.75, 0.55), 1.0 - exp(-4.0 * delta))
	tempo = lerpf(tempo, TEMPO_BOOST if _boost else TEMPO, 1.0 - exp(-2.5 * delta))
	_gier -= _drehrate.x * delta
	_nick = clampf(_nick + _drehrate.y * delta, -1.2, 1.2)
	var lage := Basis.from_euler(Vector3(_nick, _gier, -_drehrate.x * 0.28))
	_ort += lage * Vector3(0, 0, -tempo * delta)
	if kopf != null:
		kopf.global_transform = Transform3D(lage, _ort)
	_himmel.global_position = _ort
	# Das Cockpit eilt der Drehung minimal nach, das gibt Gewicht.
	_cockpit.global_transform = Transform3D(lage * Basis.from_euler(Vector3(-_drehrate.y, _drehrate.x, 0) * 0.03), _ort)
	for m in _feld_material:
		m.set_shader_parameter("mitte", _ort)


func _sterne() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 4
	var orte := PackedVector3Array()
	var farben := PackedColorArray()
	var ecken := PackedInt32Array()
	for i in 1400:
		var r := Vector3(z.randfn(), z.randfn(), z.randfn()).normalized()
		var quer := r.cross(Vector3.UP if absf(r.y) < 0.9 else Vector3.RIGHT).normalized()
		var hoch := quer.cross(r)
		var hell := pow(z.randf(), 3.5)
		var g := lerpf(3.0, 9.0, hell)
		var f := Color(1, 1, 1).lerp(Color(0.65, 0.78, 1.0) if z.randf() > 0.4 else Color(1.0, 0.8, 0.6), z.randf()) * lerpf(0.35, 1.0, hell)
		var n := orte.size()
		for e: Vector2 in [Vector2(0, 1), Vector2(-0.87, -0.5), Vector2(0.87, -0.5)]:
			orte.append(r * 5200.0 + (quer * e.x + hoch * e.y) * g)
			farben.append(f)
			ecken.append(n + ecken.size() % 3)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = orte
	a[Mesh.ARRAY_COLOR] = farben
	a[Mesh.ARRAY_INDEX] = ecken
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var k := MeshInstance3D.new()
	k.mesh = mesh
	k.material_override = m
	_himmel.add_child(k)


func _planet(ort: Vector3, radius: float, bild: String, wolken: float, saum: Color) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/planet.gdshader")
	m.set_shader_parameter("oberflaeche", load(bild))
	m.set_shader_parameter("wolken", load("res://grafik/wolken.jpg"))
	m.set_shader_parameter("wolken_staerke", wolken)
	m.set_shader_parameter("saum", saum)
	m.set_shader_parameter("sonne", LICHT.normalized())
	var k := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 64
	s.rings = 32
	k.mesh = s
	k.material_override = m
	k.position = ort
	k.rotation_degrees = Vector3(18, 200, 8)
	_himmel.add_child(k)


func _schein(ort: Vector3, groesse: float, farbe: Color, kern: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/leuchten.gdshader")
	m.set_shader_parameter("farbe", farbe)
	m.set_shader_parameter("kern", kern)
	var k := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	k.mesh = q
	k.scale = Vector3.ONE * groesse
	k.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
	k.material_override = m
	k.position = ort
	_himmel.add_child(k)


## Verbeulte Kugel aus einem verfeinerten Zwanzigflaechner: 20, 80 oder 320 Dreiecke.
func _brocken(feinheit: int, keim: int) -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var p: Array[Vector3] = []
	for v: Vector3 in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
			Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
			Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		p.append(v.normalized())
	var d := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for _i in feinheit:
		var neu := []
		var mitten := {}
		for i in range(0, d.size(), 3):
			var m := []
			for paar: Array in [[d[i], d[i + 1]], [d[i + 1], d[i + 2]], [d[i + 2], d[i]]]:
				var s := Vector2i(mini(paar[0], paar[1]), maxi(paar[0], paar[1]))
				if not mitten.has(s):
					mitten[s] = p.size()
					p.append(((p[s.x] + p[s.y]) / 2.0).normalized())
				m.append(mitten[s])
			neu.append_array([d[i], m[0], m[2], d[i + 1], m[1], m[0], d[i + 2], m[2], m[1], m[0], m[1], m[2]])
		d = neu
	var r := FastNoiseLite.new()
	r.seed = keim
	r.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in p:
		var h := r.get_noise_3dv(v)
		st.set_color(Color(clampf(h + 0.5, 0, 1), 0, 0))
		st.add_vertex(v * Vector3(1.0, 0.78, 0.88) * (1.0 + h * 0.75))
	# Godot zaehlt Vorderseiten im Uhrzeigersinn.
	for i in range(0, d.size(), 3):
		st.add_index(d[i])
		st.add_index(d[i + 2])
		st.add_index(d[i + 1])
	st.generate_normals()
	return st.commit()


func _feld(mesh: Mesh, anzahl: int, klein: float, gross: float, feld: float, keim: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = keim
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = anzahl
	for i in anzahl:
		var g := lerpf(klein, gross, pow(z.randf(), 2.5))
		var ort := Vector3(z.randf(), z.randf(), z.randf()) * feld
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * g), ort))
		mm.set_instance_custom_data(i, Color(z.randf(), z.randf(), z.randf(), z.randf()))
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/asteroiden.gdshader")
	m.set_shader_parameter("feld", feld)
	_feld_material.append(m)
	var k := MultiMeshInstance3D.new()
	k.multimesh = mm
	k.material_override = m
	# Die Lage entsteht erst im Shader, deshalb nie wegen "ausserhalb" ausblenden.
	k.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(k)


func _cockpit_bauen() -> void:
	_cockpit = Node3D.new()
	add_child(_cockpit)
	var dunkel := StandardMaterial3D.new()
	dunkel.albedo_color = Color(0.13, 0.15, 0.19)
	dunkel.emission_enabled = true
	dunkel.emission = Color(0.012, 0.016, 0.024)
	dunkel.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var licht := StandardMaterial3D.new()
	licht.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	licht.albedo_color = Color(0.05, 0.22, 0.32)
	# Pult, seitliche Streben und oberer Bogen in 4 bis 6 Metern Abstand.
	_kasten(Vector3(0, -2.55, -4.6), Vector3(7.6, 0.9, 1.6), Vector3(14, 0, 0), dunkel)
	_kasten(Vector3(0, -2.02, -5.15), Vector3(5.4, 0.035, 0.05), Vector3.ZERO, licht)
	for s: float in [-1.0, 1.0]:
		_kasten(Vector3(s * 4.15, 0.0, -5.2), Vector3(0.22, 6.4, 0.3), Vector3(0, 0, s * 13), dunkel)
		_kasten(Vector3(s * 2.5, -1.92, -4.5), Vector3(1.2, 0.5, 0.12), Vector3(-28, s * -16, 0), dunkel)
		_kasten(Vector3(s * 2.5, -1.86, -4.42), Vector3(0.98, 0.34, 0.04), Vector3(-28, s * -16, 0), licht)
	_kasten(Vector3(0, 2.55, -5.2), Vector3(7.2, 0.2, 0.3), Vector3.ZERO, dunkel)


func _kasten(ort: Vector3, groesse: Vector3, winkel: Vector3, m: Material) -> void:
	var k := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = groesse
	k.mesh = b
	k.material_override = m
	k.position = ort
	k.rotation_degrees = winkel
	_cockpit.add_child(k)

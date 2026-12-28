class_name Himmel
extends Node3D
## Alles in weiter Ferne: Sterne, Milchstrasse, Sonne, Planet und Monde. Folgt dem Schiff.

## Sonne, Lage und Drehung der Erde stecken auch in der Karte erde_orbit.jpg.
## Nach einer Aenderung muss werkzeuge/erde_backen.py neu laufen.
const SONNE_ERDE := Vector3(-0.80, 0.46, -0.12)
const ERDE := Vector3(0.30, -0.46, -0.84)
const MOND := Vector3(-0.33, 0.17, -0.93)
const ERDE_WEIT := 3200.0
## Ebenso: werkzeuge/saturn_backen.py. Der Saturn liegt genau in der Ringebene (Hoehe 0).
const SONNE_SATURN := Vector3(0.85, 0.42, 0.02)
const SATURN := Vector3(-0.62, 0.0, -0.785)
const SATURN_WEIT := 3260.0
const SATURN_RADIUS := 1455.0

var art := "erde"
var sonne := Vector3.UP
var _ebene: Node3D
var _fern := Node3D.new()
var _ringe: ShaderMaterial


func _init(wo := "erde") -> void:
	art = wo
	sonne = (SONNE_SATURN if wo == "saturn" else SONNE_ERDE).normalized()
	_fern.rotation_degrees = Vector3(35, 60, 20)
	_fern.scale = Vector3.ONE * 1.2 # Knapp vor der Sichtgrenze (9000), sonst verdeckt die Milchstrasse ferne Ringe.
	add_child(_fern)
	var k := _koerper(load("res://netze/milchstrasse.res"), "milchstrasse", {"bild": load("res://grafik/milchstrasse.jpg")}, Vector3.ZERO, _fern)
	k.material_override.render_priority = 20
	k = _koerper(load("res://netze/sterne.res"), "sterne", {}, Vector3.ZERO, _fern)
	k.material_override.render_priority = -20
	var schein := _koerper(QuadMesh.new(), "schein", {"farbe": Color(1.0, 0.84, 0.62), "kern": 0.075 if wo == "erde" else 0.03}, sonne * 6500.0, self)
	schein.scale = Vector3.ONE * 2600.0
	schein.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	if wo == "saturn":
		_saturn()
	else:
		_erde()


func _erde() -> void:
	var r := 1650.0
	var erde := _koerper(_kugel(r, 80, 40), "erde", {"karte": load("res://grafik/erde_orbit.jpg")}, ERDE.normalized() * ERDE_WEIT, self)
	erde.material_override.render_priority = 5
	# Europa und Afrika liegen am Tag vorn, die Nachtgrenze laeuft durchs Bild.
	erde.basis = Basis(Vector3(0.35, 0.1, 1.0).normalized(), 0.55) * Basis(Vector3.UP, deg_to_rad(107.0))
	var luft := _koerper(_kugel(r * 1.045, 80, 40), "luft", {"schaerfe": 3.3}, erde.position, self)
	luft.material_override.render_priority = -5
	var mond := _koerper(_kugel(115.0, 32, 16), "mond", {"bild": load("res://grafik/mond.jpg")}, MOND.normalized() * 3000.0, self)
	mond.basis = Basis(Vector3.UP, deg_to_rad(200.0))
	mond.material_override.render_priority = 5
	_licht(ERDE, Vector3(0.11, 0.17, 0.27), Vector3(0.50, 0.43, 0.37), Vector3(0.40, 0.42, 0.46))


func _saturn() -> void:
	_ebene = Node3D.new()
	_ebene.position = SATURN.normalized() * SATURN_WEIT
	add_child(_ebene)
	var netz := _kugel(SATURN_RADIUS, 72, 36)
	var k := _koerper(netz, "saturn", {"karte": load("res://grafik/saturn.jpg")}, Vector3.ZERO, _ebene)
	k.scale = Vector3(1.0, 0.902, 1.0)
	k.material_override.render_priority = 5
	for nah: bool in [false, true]:
		var werte := {"ringe": load("res://grafik/saturnringe.png")}
		if nah:
			werte["korn"] = load("res://grafik/oberflaeche.png")
		k = _koerper(_scheibe(1.20, 2.35, nah), "saturnringe" if nah else "saturnringe_fern", werte, Vector3.ZERO, _ebene)
		k.scale = Vector3.ONE * SATURN_RADIUS
		k.extra_cull_margin = 10.0
		_ringe = k.material_override
		_ringe.render_priority = -10
	# Enceladus, gross genug, um seine Eiskruste zu sehen, und der dunstige Titan.
	k = _koerper(_kugel(150.0, 40, 20), "mond", {"bild": load("res://grafik/enceladus.jpg"), "hell": 1.05}, Vector3(0.36, 0.20, -0.91).normalized() * 3000.0, self)
	k.basis = Basis(Vector3(0.3, 0, 1).normalized(), 0.4) * Basis(Vector3.UP, 0.6)
	k.material_override.render_priority = 5
	var dunst := GradientTexture2D.new()
	dunst.gradient = Gradient.new()
	dunst.gradient.colors = PackedColorArray([Color(0.62, 0.40, 0.16), Color(0.72, 0.47, 0.18), Color(0.58, 0.36, 0.13)])
	dunst.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	dunst.fill_to = Vector2(0, 1)
	k = _koerper(_kugel(62.0, 24, 12), "mond", {"bild": dunst}, Vector3(0.60, 0.42, -0.68).normalized() * 3400.0, self)
	k.material_override.render_priority = 5
	var luft := _koerper(_kugel(68.0, 24, 12), "luft", {"schaerfe": 2.4, "farbe": Color(1.0, 0.62, 0.25)}, k.position, self)
	luft.material_override.render_priority = -5
	_licht(SATURN, Vector3(0.36, 0.31, 0.24), Vector3(0.78, 0.88, 1.0), Vector3(1.0, 0.95, 0.88))


func _licht(planet: Vector3, schein: Vector3, a: Vector3, b: Vector3) -> void:
	RenderingServer.global_shader_parameter_set("sonne", sonne)
	RenderingServer.global_shader_parameter_set("erdschein", planet.normalized())
	RenderingServer.global_shader_parameter_set("scheinfarbe", schein)
	RenderingServer.global_shader_parameter_set("stein_a", a)
	RenderingServer.global_shader_parameter_set("stein_b", b)


## Die Ferne folgt fast ganz, darum kommt der Planet beim Fliegen langsam naeher.
func folgen(ort: Vector3) -> void:
	if _ebene == null:
		position = ort - (ort / 9.0).limit_length(700.0)
		return
	# Seitlich folgt alles, aber die Ringebene bleibt auf Hoehe 0. So kann das Schiff hindurchtauchen.
	position = Vector3(ort.x, ort.y, ort.z) - (Vector3(ort.x, 0, ort.z) / 40.0).limit_length(260.0)
	_ebene.position.y = -position.y


## Die Sterne haengen an der Kamera, auch wenn sie weit weg vom Schiff steht.
func sterne_folgen(kamera: Vector3) -> void:
	_fern.global_position = kamera


## Mitte des Planeten im Raum.
func planet() -> Vector3:
	return _ebene.global_position if _ebene != null else global_position + ERDE.normalized() * ERDE_WEIT


## Luecke in der Ringscheibe: Mitte und halbe Groesse. Halbe Breite unter 0 = keine.
func spalt(mitte: Vector3, breite: float, laenge: float) -> void:
	_ringe.set_shader_parameter("spalt", Vector4(mitte.x, breite, mitte.z, laenge))


## Flacher Kreisring in Einheiten des Planetenradius. Dort, wo das Schiff fliegen kann, ist er fein unterteilt,
## damit der Shader ein Loch hineinschneiden kann. Der ferne Teil besteht nur aus Feldern von innen nach aussen.
static func _scheibe(innen: float, aussen: float, nah: bool) -> ArrayMesh:
	const FEIN := 0.30 # halbe Breite des feinen Teils im Winkel
	var schiff := atan2(-SATURN.z, -SATURN.x)
	var winkel := []
	for i in (31 if nah else 121):
		winkel.append(schiff - FEIN + FEIN * 2.0 * i / 30.0 if nah else schiff + FEIN + (TAU - FEIN * 2.0) * i / 120.0)
	var bahnen := [innen * 0.999, 1.92]
	for i in range(1, 14):
		bahnen.append(lerpf(1.92, aussen * 1.001, i / 13.0))
	var p := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in winkel.size() - 1:
		var stufen: Array = bahnen if nah else [bahnen[0], bahnen[-1]]
		for j in stufen.size() - 1:
			var n := p.size()
			for w: float in [winkel[i], winkel[i + 1]]:
				for r: float in [stufen[j], stufen[j + 1]]:
					p.append(Vector3(cos(w), 0, sin(w)) * r)
			idx.append_array([n, n + 1, n + 3, n, n + 3, n + 2])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _kugel(r: float, seiten: int, ringe: int) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seiten
	s.rings = ringe
	return s


static func material(shader: String, werte := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/%s.gdshader" % shader)
	for n: String in werte:
		m.set_shader_parameter(n, werte[n])
	return m


static func _koerper(netz: Mesh, shader: String, werte: Dictionary, ort: Vector3, eltern: Node3D) -> MeshInstance3D:
	var k := MeshInstance3D.new()
	k.mesh = netz
	k.material_override = material(shader, werte)
	k.position = ort
	eltern.add_child(k)
	return k

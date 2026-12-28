class_name Himmel
extends Node3D
## Alles in weiter Ferne: Sterne, Milchstrasse, Sonne, Erde und Mond. Folgt dem Schiff.

## Sonne, Lage und Drehung der Erde stecken auch in der Karte erde_orbit.jpg.
## Nach einer Aenderung muss werkzeuge/erde_backen.py neu laufen.
const SONNE := Vector3(-0.80, 0.46, -0.12)
const ERDE := Vector3(0.30, -0.46, -0.84)
const MOND := Vector3(-0.33, 0.17, -0.93)
const ERDE_WEIT := 3200.0


func _init() -> void:
	var fern := Node3D.new()
	fern.rotation_degrees = Vector3(35, 60, 20)
	add_child(fern)
	var k := _koerper(_kugel(7400.0, 32, 16), "milchstrasse", {"bild": load("res://grafik/milchstrasse.jpg")}, Vector3.ZERO, fern)
	k.material_override.render_priority = 20
	k = _koerper(load("res://netze/sterne.res"), "sterne", {}, Vector3.ZERO, fern)
	k.material_override.render_priority = -20
	var schein := _koerper(QuadMesh.new(), "schein", {"farbe": Color(1.0, 0.84, 0.62), "kern": 0.075}, SONNE.normalized() * 6500.0, self)
	schein.scale = Vector3.ONE * 2600.0
	schein.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)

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
	RenderingServer.global_shader_parameter_set("sonne", SONNE.normalized())
	RenderingServer.global_shader_parameter_set("erdschein", ERDE.normalized())


## Die Ferne folgt fast ganz, darum kommt die Erde beim Fliegen langsam naeher.
func folgen(ort: Vector3) -> void:
	position = ort - (ort / 9.0).limit_length(700.0)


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

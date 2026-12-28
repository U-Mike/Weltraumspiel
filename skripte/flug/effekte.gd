class_name Effekte
extends Node3D
## Laser, Blitze und Splitter. Die CPU setzt nur den Start, die Bewegung rechnet der Grafikchip.

const LICHTER := 40
const SPLITTER := 140

var _licht: MultiMesh
var _splitter: MultiMesh
var _knoten: Array[MultiMeshInstance3D] = []
var _bis := [0.0, 0.0]
var _l := 0
var _s := 0
var _zufall := RandomNumberGenerator.new()


func _init() -> void:
	_licht = _menge(QuadMesh.new(), LICHTER, "effekt")
	_splitter = _menge(_splitternetz(), SPLITTER, "truemmer")


func _menge(netz: Mesh, anzahl: int, shader: String) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = netz
	mm.instance_count = anzahl
	for i in anzahl:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(-100, 0.1, 0, 0))
		mm.set_instance_color(i, Color.WHITE)
	var k := MultiMeshInstance3D.new()
	k.multimesh = mm
	k.material_override = Himmel.material(shader)
	k.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	add_child(k)
	_knoten.append(k)
	return mm


## Achtflaechner: Splitter sind winzig und schnell, mehr sieht man nicht.
func _splitternetz() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 4
	s.rings = 1
	return s


## Je Bild rufen. Ist nichts unterwegs, muss der Grafikchip auch nichts rechnen.
func schritt(zeit: float) -> void:
	for i in 2:
		_knoten[i].visible = zeit < _bis[i]


func alles_zeigen() -> void:
	for k in _knoten:
		k.visible = true


func laser(von: Vector3, nach: Vector3, zeit: float, tempo: float) -> void:
	var r := nach - von
	var weit := maxf(r.length(), 1.0)
	_l = (_l + 1) % LICHTER
	_licht.set_instance_transform(_l, Transform3D(Basis.looking_at(-r / weit, Vector3.UP if absf(r.y) < weit * 0.95 else Vector3.RIGHT), von))
	_licht.set_instance_custom_data(_l, Color(zeit, weit / tempo, 0, tempo))
	_licht.set_instance_color(_l, Color(0.25, 1.0, 0.55))
	_bis[0] = maxf(_bis[0], zeit + weit / tempo)


func blitz(ort: Vector3, groesse: float, zeit: float, dauer := 0.45, farbe := Color(1.0, 0.55, 0.2)) -> void:
	_l = (_l + 1) % LICHTER
	_licht.set_instance_transform(_l, Transform3D(Basis.from_scale(Vector3.ONE * groesse), ort))
	_licht.set_instance_custom_data(_l, Color(zeit, dauer, 1, 0))
	_licht.set_instance_color(_l, farbe)
	_bis[0] = maxf(_bis[0], zeit + dauer)


func splittern(ort: Vector3, radius: float, anzahl: int, zeit: float, mitnahme := Vector3.ZERO) -> void:
	_bis[1] = zeit + 1.5
	for i in anzahl:
		_s = (_s + 1) % SPLITTER
		var r := Vector3(_zufall.randfn(), _zufall.randfn(), _zufall.randfn()).normalized()
		var v := r * _zufall.randf_range(0.8, 3.2) * (3.0 + radius) + mitnahme
		_splitter.set_instance_transform(_s, Transform3D(Basis.from_scale(Vector3.ONE * radius * _zufall.randf_range(0.08, 0.26)), ort + r * radius * 0.5))
		_splitter.set_instance_custom_data(_s, Color(zeit, v.x, v.y, v.z))

extends Node3D
## Ringe in drei Entfernungen und ein eigener Text je Auge.


func _ready() -> void:
	var umgebung := WorldEnvironment.new()
	umgebung.environment = Environment.new()
	umgebung.environment.background_mode = Environment.BG_COLOR
	umgebung.environment.background_color = Color(0.02, 0.03, 0.06)
	add_child(umgebung)
	# Gleiche scheinbare Groesse, damit nur die Tiefe den Unterschied macht.
	_ring(Vector3(-0.42, 0.02, -1.0), 5.0, Color(1.0, 0.55, 0.25), "NAH")
	_ring(Vector3(0.0, 0.02, -1.0), 12.0, Color(0.95, 0.97, 1.0), "MITTE")
	_ring(Vector3(0.42, 0.02, -1.0), 80.0, Color(0.35, 0.75, 1.0), "FERN")
	_text("LINKES AUGE", Vector3(-0.36, 0.30, -1.0), 12.0, Color(1.0, 0.35, 0.35), Stereo.LAYER_NUR_LINKS)
	_text("RECHTES AUGE", Vector3(0.36, 0.30, -1.0), 12.0, Color(0.35, 1.0, 0.5), Stereo.LAYER_NUR_RECHTS)
	_rahmen()


func _ring(richtung: Vector3, abstand: float, farbe: Color, name_: String) -> void:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.105 * abstand
	t.outer_radius = 0.125 * abstand
	t.rings = 64
	t.ring_segments = 12
	m.mesh = t
	m.material_override = _farbe(farbe)
	m.rotation_degrees.x = 90
	m.position = richtung * abstand
	add_child(m)
	_text(name_, richtung, abstand, farbe, 1)


func _text(t: String, richtung: Vector3, abstand: float, farbe: Color, layer: int) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 96
	l.outline_size = 12
	l.pixel_size = 0.00045 * abstand
	l.modulate = farbe
	l.position = richtung * abstand
	l.layers = layer
	add_child(l)


## Rahmen in der Bildebene. In beiden Haelften muessen alle vier Seiten sichtbar sein.
func _rahmen() -> void:
	var h := tan(deg_to_rad(25.0)) * 12.0
	var b := h * 16.0 / 9.0
	for s: float in [-1.0, 1.0]:
		_balken(Vector3(0, s * h * 0.97, -12), Vector3(b * 1.94, 0.06, 0.02))
		_balken(Vector3(s * b * 0.97, 0, -12), Vector3(0.06, h * 1.94, 0.02))


func _balken(ort: Vector3, groesse: Vector3) -> void:
	var m := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = groesse
	m.mesh = q
	m.material_override = _farbe(Color(0.4, 0.5, 0.65))
	m.position = ort
	add_child(m)


func _farbe(f: Color) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.albedo_color = f
	return s

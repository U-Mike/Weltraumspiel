class_name Felder
extends Node3D
## Endloses Asteroidenfeld, lose Bruchstuecke und Kristalle.
##
## Die Brocken stehen fest in einem Wuerfel, der sich um das Schiff herum wiederholt.
## Jeder ist ein eigener Knoten: Von 60 sind meist nur etwa acht im Blick, den Rest laesst Godot weg.

signal zerstoert(ort: Vector3, radius: float, art: String)

const FELD := 300.0
const STUECKE := 22
const KRISTALLE := 14
## Netz, Anzahl, kleinster und groesster Radius
const EIS := [["fels_a", 5, 5.5, 10.0], ["fels_b", 5, 4.0, 7.0], ["fels_mittel", 46, 1.2, 3.4]]
const SORTEN := [["fels_a", 6, 7.0, 12.0], ["fels_b", 6, 5.0, 8.0], ["fels_mittel", 48, 1.6, 4.6]]

var orte := PackedVector3Array()
var radien := PackedFloat32Array()
var leben := PackedFloat32Array()
var frei_ort := Vector3.ZERO
var frei_radius := 130.0
## Halbe Dicke der Ringebene. 0 = Feld in alle Richtungen endlos.
var flach := 0.0
## Nur so viele grosse Brocken werden aufgestellt.
var hoechstens := 60
## Freie Gasse laengs der Z-Achse: Mitte x und halbe Breite (0 = keine).
var gasse := Vector2.ZERO
## Bruchstuecke: [Ort, Tempo, Radius, Leben, Ablaufzeit, gluehend]. Leben 0 = frei.
var stuecke: Array[Array] = []
## Groesse der Kristalle, 1 = wie sie aus Asteroiden fallen.
var kristall_gross := 1.0
## Kristalle: [Ort, Tempo, da]
var kristalle: Array[Array] = []

var _brocken: Array[MeshInstance3D] = []
var _mat: Array[ShaderMaterial] = []
var _menge_von := PackedInt32Array()
var _seite := PackedVector3Array()
var _leer := false
## Kleine Brocken, Bruchstuecke, Meteore, Kristalle
var _knoten: Array[MultiMeshInstance3D] = []
var _stueck_menge: MultiMesh
var _meteor_menge: MultiMesh
var _kristall_menge: MultiMesh
var _zufall := RandomNumberGenerator.new()


## leer: keine schwebenden Brocken, nur Bruchstuecke, Meteore und Kristalle (ueber festem Boden).
func _init(keim := 1, dicke := 0.0, leer := false) -> void:
	flach = dicke
	if flach > 0.0:
		frei_radius = 0.0
	_zufall.seed = keim
	var stein := Himmel.material("brocken", {"oberflaeche": load("res://grafik/oberflaeche.png"), "feld": FELD})
	_mat.append(stein)
	for sorte in 0 if leer else _sorten().size():
		var s: Array = _sorten()[sorte]
		for i: int in s[1]:
			var k := MeshInstance3D.new()
			k.mesh = load("res://netze/%s.res" % s[0])
			k.material_override = stein
			k.custom_aabb = AABB(Vector3.ONE * -1.35, Vector3.ONE * 2.7)
			k.basis = Basis(Vector3(_zufall.randfn(), _zufall.randfn(), _zufall.randfn()).normalized(), _zufall.randf() * TAU)
			add_child(k)
			_brocken.append(k)
			_menge_von.append(sorte)
			orte.append(Vector3(_zufall.randf(), _zufall.randf(), _zufall.randf()) * FELD)
			if flach > 0.0:
				orte[-1].y = _zufall.randfn() * flach * 0.55
			radien.append(1.0)
			leben.append(0.0)
			_seite.append(Vector3.ONE * 1e6) # Damit der erste Schritt jeden Brocken aufstellt.
	# Kleine Brocken nur fuers Auge, ohne Treffer.
	var viele := 1 if leer else (170 if flach > 0.0 else 60)
	var klein := _menge(load("res://netze/eis_klein.res" if flach > 0.0 else "res://netze/fels_klein.res"), viele, "fels", 190.0 if flach > 0.0 else 150.0)
	_mat[-1].set_shader_parameter("flach", 1.0 if flach > 0.0 else 0.0)
	for i in viele:
		var wo := Vector3(_zufall.randf(), _zufall.randf(), _zufall.randf()) * (190.0 if flach > 0.0 else 150.0)
		if flach > 0.0:
			wo.y = _zufall.randfn() * flach * 0.40
		klein.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _zufall.randf_range(0.12, 0.45) * (1.5 if flach > 0.0 else 1.0)), wo))
		klein.set_instance_custom_data(i, Color(_zufall.randf(), _zufall.randf(), _zufall.randf(), _zufall.randf()))
	_knoten[0].visible = not leer
	_leer = leer
	_stueck_menge = _menge(load("res://netze/fels_mittel.res"), STUECKE, "fels", 0.0)
	_meteor_menge = _menge(load("res://netze/fels_klein.res"), STUECKE, "fels", 0.0)
	_mat[-1].set_shader_parameter("gluehen", Vector3(1.5, 0.45, 0.08))
	for i in STUECKE:
		stuecke.append([Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, 0.0, false])
		for m: MultiMesh in [_stueck_menge, _meteor_menge]:
			m.set_instance_transform(i, _lage_klein(Vector3.ZERO, 0.0))
			m.set_instance_custom_data(i, Color(_zufall.randf(), _zufall.randf(), _zufall.randf(), 0.0 if i % 2 else 1.0))
	_kristall_menge = _menge(load("res://netze/kristall.res"), KRISTALLE, "kristall", -1.0)
	for i in KRISTALLE:
		kristalle.append([Vector3.ZERO, Vector3.ZERO, false])
		_kristall_menge.set_instance_transform(i, _lage_klein(Vector3.ZERO, 0.0))
		_kristall_menge.set_instance_custom_data(i, Color(_zufall.randf(), 0, 0, 0))


func _sorten() -> Array:
	return EIS if flach > 0.0 else SORTEN


func _menge(netz: Mesh, anzahl: int, shader: String, feld: float) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# Ohne eigene Farbe je Brocken liefert der Renderer im Shader Schwarz statt der Netzfarbe.
	mm.use_colors = true
	mm.mesh = netz
	mm.instance_count = anzahl
	for i in anzahl:
		mm.set_instance_color(i, Color.WHITE)
	var m := Himmel.material(shader)
	if feld >= 0.0:
		m.set_shader_parameter("oberflaeche", load("res://grafik/oberflaeche.png"))
		m.set_shader_parameter("feld", feld)
		_mat.append(m)
	var k := MultiMeshInstance3D.new()
	k.multimesh = mm
	k.material_override = m
	k.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	add_child(k)
	_knoten.append(k)
	return mm


static func _lage_klein(ort: Vector3, r: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * maxf(r, 0.0001)), ort)


## Neuer Brocken am selben Platz, sobald der alte weit hinter uns liegt.
func _erneuern(i: int, ort: Vector3) -> void:
	var s: Array = _sorten()[_menge_von[i]]
	radien[i] = lerpf(s[2], s[3], pow(_zufall.randf(), 1.8))
	leben[i] = ceilf(radien[i] * 0.95)
	var k := _brocken[i]
	k.transform = Transform3D(k.basis.orthonormalized().scaled(Vector3.ONE * radien[i]), ort)
	k.visible = i < hoechstens and ort.distance_to(frei_ort) > frei_radius and absf(ort.x - gasse.x) >= gasse.y
	if not k.visible and (i >= hoechstens or gasse.y > 0.0):
		leben[i] = 0.0


## Stellt alle Brocken neu auf, zum Beispiel nach einem Wechsel des Abschnitts.
## Was gerade nah vor dem Schiff ist, bleibt stehen, sonst wuerde es sichtbar verschwinden.
func neu_aufstellen(schiff: Vector3) -> void:
	for i in orte.size():
		var r := lage(i, schiff)
		if r.length() > 110.0:
			_erneuern(i, schiff + r)


## Raeumt alle schwebenden Brocken weg, zum Beispiel beim Eintauchen in Wolken.
func leeren() -> void:
	hoechstens = 0
	_leer = true
	_knoten[0].visible = false
	for i in orte.size():
		leben[i] = 0.0
		_brocken[i].visible = false


## Lage des Brockens relativ zum Schiff.
func lage(i: int, mitte: Vector3) -> Vector3:
	var r := orte[i] - mitte
	return Vector3(r.x - FELD * roundf(r.x / FELD), r.y if flach > 0.0 else r.y - FELD * roundf(r.y / FELD), r.z - FELD * roundf(r.z / FELD))


func shader_folgen(mitte: Vector3) -> void:
	for m in _mat:
		m.set_shader_parameter("mitte", mitte)
		m.set_shader_parameter("frei", Vector4(frei_ort.x, frei_ort.y, frei_ort.z, frei_radius))


## Bewegt alles und sucht Ziele. Ergebnis: Zusammenstoss mit Radius 0 = keiner.
## ziel = [Art, Nummer, Ort, Radius] oder leer.
func schritt(delta: float, zeit: float, schiff: Vector3, vorn: Vector3, ziel: Array) -> float:
	var stoss := 0.0
	var best := 0.09 # rund 5 Grad neben dem Fadenkreuz
	ziel.clear()
	var frei2 := frei_radius * frei_radius
	for i in orte.size():
		var r := lage(i, schiff)
		if (r - _seite[i]).length_squared() > FELD * FELD * 0.5:
			_erneuern(i, schiff + r)
		_seite[i] = r
		if leben[i] <= 0.0:
			continue
		var d2 := r.length_squared()
		if d2 > 28900.0 or (schiff + r - frei_ort).length_squared() < frei2:
			continue
		var d := sqrt(d2)
		if d < radien[i] * 0.92 + 1.5:
			stoss = maxf(stoss, radien[i])
			treffen("fels", i, 1000.0, zeit, schiff, false)
			continue
		var w := acos(clampf(r.dot(vorn) / d, -1.0, 1.0)) - radien[i] / d
		if w < best and d < 135.0:
			best = w
			ziel.assign(["fels", i, schiff + r, radien[i]])
	var da := [false, false]
	for i in STUECKE:
		var s: Array = stuecke[i]
		if s[3] <= 0.0:
			continue
		da[1 if s[5] else 0] = true
		s[0] += s[1] * delta
		var r: Vector3 = s[0] - schiff
		var d := r.length()
		if zeit > s[4] or d > 260.0:
			s[3] = 0.0
			_stueck_zeigen(i, true)
			continue
		_stueck_zeigen(i, false)
		if d < s[2] * 0.9 + 1.4:
			stoss = maxf(stoss, s[2])
			treffen("stueck", i, 1000.0, zeit, schiff, false)
			continue
		var w: float = acos(clampf(r.dot(vorn) / d, -1.0, 1.0)) - (s[2] as float) / d
		if w < best and d < 150.0:
			best = w
			ziel.assign(["stueck", i, s[0], s[2]])
	# Leere Mengen ganz weglassen, sonst rechnet der Grafikchip unsichtbare Ecken.
	_knoten[1].visible = da[0]
	_knoten[2].visible = da[1]
	return stoss


func alles_zeigen() -> void:
	for k in _knoten:
		k.visible = true
	_knoten[0].visible = not _leer


func _stueck_zeigen(i: int, weg: bool) -> void:
	var s: Array = stuecke[i]
	(_meteor_menge if s[5] else _stueck_menge).set_instance_transform(i, _lage_klein(s[0], 0.0 if weg else s[2]))


## Schaden an einem Brocken. Bei 0 Leben zerbricht er.
func treffen(art: String, i: int, schaden: float, zeit: float, schiff: Vector3, belohnen := true) -> void:
	if art == "fels":
		if leben[i] <= 0.0:
			return
		leben[i] -= schaden
		if leben[i] <= 0.0:
			var ort := schiff + lage(i, schiff)
			var r := radien[i]
			_brocken[i].visible = false
			if schaden < 100.0 and r > 3.2:
				_zerbrechen(ort, r, zeit)
			if belohnen and (r > 6.0 or _zufall.randf() < 0.30):
				kristall(ort, 3 if r > 6.0 else 1)
			zerstoert.emit(ort, r, "fels" if belohnen else "stoss")
	else:
		var s: Array = stuecke[i]
		if s[3] <= 0.0:
			return
		s[3] -= schaden
		if s[3] <= 0.0:
			_stueck_zeigen(i, true)
			zerstoert.emit(s[0], s[2], ("meteor" if s[5] else "stueck") if belohnen else "stoss")


func _zerbrechen(ort: Vector3, r: float, zeit: float) -> void:
	for k in 3:
		var a := Vector3(_zufall.randfn(), _zufall.randfn(), _zufall.randfn()).normalized()
		stueck(ort + a * r * 0.55, a * _zufall.randf_range(3.0, 8.0), r * _zufall.randf_range(0.34, 0.5), zeit + 14.0, false)


func stueck(ort: Vector3, tempo: Vector3, r: float, bis: float, meteor: bool) -> void:
	for i in STUECKE:
		if stuecke[i][3] <= 0.0:
			stuecke[i] = [ort, tempo, r, 1.0 if meteor else ceilf(r * 0.8), bis, meteor]
			_stueck_zeigen(i, false)
			return


func kristall(ort: Vector3, anzahl: int) -> void:
	for i in KRISTALLE:
		if anzahl <= 0:
			return
		if not kristalle[i][2]:
			kristalle[i] = [ort, Vector3(_zufall.randfn(), _zufall.randfn(), _zufall.randfn()) * 3.0, true]
			anzahl -= 1


## Ein ruhender Kristall an fester Stelle.
func kristall_setzen(ort: Vector3) -> void:
	for i in KRISTALLE:
		if not kristalle[i][2]:
			kristalle[i] = [ort, Vector3.ZERO, true]
			return


## Kristalle fliegen dem Schiff entgegen. Liefert die Zahl der eingesammelten.
func kristalle_schritt(delta: float, schiff: Vector3, tempo: float) -> int:
	var n := 0
	for i in KRISTALLE:
		var k: Array = kristalle[i]
		if not k[2]:
			continue
		var zu: Vector3 = schiff - k[0]
		var d := zu.length()
		if d < 32.0:
			k[1] = (k[1] as Vector3).lerp(zu / maxf(d, 0.1) * (tempo + 45.0), 1.0 - exp(-5.0 * delta))
		else:
			k[1] = (k[1] as Vector3) * exp(-0.8 * delta)
		k[0] += k[1] * delta
		if d < 3.5:
			n += 1
		if d < 3.5 or d > 240.0:
			k[2] = false
		_kristall_menge.set_instance_transform(i, _lage_klein(k[0], kristall_gross if k[2] else 0.0))
	_knoten[3].visible = kristalle.any(func(k: Array) -> bool: return k[2])
	return n


## Raeumt beim Neuanfang alles im Umkreis weg, liefert die Anzahl.
func welle(schiff: Vector3, weit: float, zeit: float) -> int:
	var n := 0
	for i in orte.size():
		if leben[i] > 0.0 and lage(i, schiff).length() < weit + radien[i] and (schiff + lage(i, schiff)).distance_to(frei_ort) > frei_radius:
			treffen("fels", i, 1000.0, zeit, schiff)
			n += 1
	for i in STUECKE:
		if stuecke[i][3] > 0.0 and (stuecke[i][0] as Vector3).distance_to(schiff) < weit:
			treffen("stueck", i, 1000.0, zeit, schiff)
			n += 1
	return n


## Meteore, die von vorn schraeg auf die Flugbahn zufliegen.
func meteorschauer(schiff: Vector3, lage_: Basis, tempo: float, zeit: float, anzahl := 9) -> void:
	for i in anzahl:
		var t := 2.6 + i * 0.55
		var ziel := schiff - lage_.z * tempo * t + lage_ * Vector3(_zufall.randf_range(-16, 16), _zufall.randf_range(-9, 9), 0)
		var her := (lage_ * Vector3(_zufall.randf_range(-0.9, 0.9), _zufall.randf_range(0.15, 0.7), -1.0)).normalized()
		var v := _zufall.randf_range(34.0, 48.0)
		stueck(ziel + her * v * t, -her * v, _zufall.randf_range(1.0, 2.0), zeit + t + 5.0, true)

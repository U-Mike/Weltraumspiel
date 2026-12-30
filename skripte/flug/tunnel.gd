class_name Tunnel
extends Node3D
## Gewundener Eistunnel entlang einer Achse. Das Netz entsteht beim Laden, in Stuecken, damit Godot
## alles ausserhalb des Blicks weglassen kann.

const SCHRITT := 12.0
const SEITEN := 18
## Dahinter ist das Eis schwarz (siehe tunnel.gdshader), dort muss nichts mehr gezeichnet werden.
const SICHT := 470.0

var achse := PackedVector3Array()
var weiten := PackedFloat32Array()
var material: ShaderMaterial
var _nr := 0


## punkte: Verlauf der Achse. weite: Halbmesser. Am Ende oeffnet sich der Tunnel zu einer Hoehle mit Halbmesser hoehle.
func _init(punkte: Array[Vector3], weite: float, hoehle: float, keim: int) -> void:
	var k := Curve3D.new()
	k.bake_interval = SCHRITT
	for i in punkte.size():
		var zug := (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(i - 1, 0)]) * 0.18
		k.add_point(punkte[i], -zug, zug)
	var lang := k.get_baked_length()
	var n := int(lang / SCHRITT)
	for i in n + 1:
		achse.append(k.sample_baked(i * SCHRITT))
		var ende := (n - i) * SCHRITT
		weiten.append(lerpf(weite * (1.0 + 0.14 * sin(i * 0.31 + keim)), hoehle, smoothstep(230.0, 60.0, ende)) * smoothstep(-20.0, 45.0, ende))
	material = Himmel.material("tunnel", {"korn": load("res://grafik/oberflaeche.png")})
	var reihen: Array[PackedVector3Array] = []
	var z := RandomNumberGenerator.new()
	z.seed = keim
	for i in n + 1:
		var b := Basis.looking_at(richtung(i))
		var r := PackedVector3Array()
		for j in SEITEN + 1:
			var w := TAU * (j % SEITEN) / SEITEN
			var beule := 1.0 + 0.09 * sin(w * 3.0 + i * 0.7 + keim) + 0.07 * sin(w * 5.0 - i * 1.1) + 0.05 * sin(w * 2.0 + i * 1.9)
			r.append(achse[i] + b * Vector3(cos(w), sin(w), 0) * weiten[i] * beule)
		reihen.append(r)
	for von in range(0, n, 8):
		_stueck(reihen, von, mini(von + 8, n))


func _stueck(reihen: Array[PackedVector3Array], von: int, bis: int) -> void:
	var p := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var f := PackedColorArray()
	var idx := PackedInt32Array()
	for i in range(von, bis + 1):
		for j in SEITEN + 1:
			p.append(reihen[i][j])
			var a := reihen[i][(j + 1) % SEITEN] - reihen[i][(j - 1 + SEITEN) % SEITEN]
			var b := reihen[mini(i + 1, reihen.size() - 1)][j] - reihen[maxi(i - 1, 0)][j]
			var m := a.cross(b).normalized()
			nr.append(m if m.dot(achse[i] - reihen[i][j]) > 0.0 else -m)
			uv.append(Vector2(j * 5.0 / SEITEN, i * 0.30))
			var nah := reihen[i][j].distance_to(achse[i]) / maxf(weiten[i], 1.0)
			f.append(Color(clampf(1.9 - nah, 0.5, 1.2), 0.5 + 0.5 * sin(i * 0.42), 0, 1))
	var w := SEITEN + 1
	for i in bis - von:
		for j in SEITEN:
			var a := i * w + j
			idx.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = p
	d[Mesh.ARRAY_NORMAL] = nr
	d[Mesh.ARRAY_TEX_UV] = uv
	d[Mesh.ARRAY_COLOR] = f
	d[Mesh.ARRAY_INDEX] = idx
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	var k := MeshInstance3D.new()
	k.mesh = netz
	k.material_override = material
	k.visibility_range_end = SICHT
	add_child(k)


func laenge() -> float:
	return (achse.size() - 1) * SCHRITT


func richtung(i: int) -> Vector3:
	return (achse[mini(i + 1, achse.size() - 1)] - achse[maxi(i - 1, 0)]).normalized()


## Ort auf der Achse nach dieser Strecke.
func punkt(weg: float) -> Vector3:
	var t := clampf(weg / SCHRITT, 0.0, achse.size() - 1.001)
	return achse[int(t)].lerp(achse[int(t) + 1], t - int(t))


func suchen(ort: Vector3) -> void:
	_nr = 0
	for i in achse.size():
		if achse[i].distance_squared_to(ort) < achse[_nr].distance_squared_to(ort):
			_nr = i


## Wo steckt dieser Ort? Liefert [Mitte des Tunnels dort, Halbmesser, zurueckgelegter Weg].
func lage(ort: Vector3, merken := true) -> Array:
	var best := _nr
	for i in range(maxi(_nr - 8, 0), mini(_nr + 9, achse.size())):
		if achse[i].distance_squared_to(ort) < achse[best].distance_squared_to(ort):
			best = i
	if merken:
		_nr = best
	var h := richtung(best)
	var laengs := (ort - achse[best]).dot(h)
	return [achse[best] + h * laengs, weiten[best], best * SCHRITT + laengs]

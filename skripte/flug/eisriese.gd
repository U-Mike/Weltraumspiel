class_name Eisriese
extends Node3D
## Riesiger Eisbrocken mit sechs gluehenden Schwachstellen, der vor dem Schiff her auf die Station zutreibt.

const STELLEN := 6

## So weit bleibt er vor dem Schiff.
var abstand := 104.0
var radius := 34.0
var ziele: Array[Flugwelt.Sonderziel] = []
var hindernis := Flugwelt.Hindernis.new()
var richtung := Vector3.FORWARD
var tempo := 30.0
var _koerper: MeshInstance3D
var _stellen: Array[MeshInstance3D] = []
var _seiten: Array[Vector3] = []
var _drehung := 0.0
var _treffer := 0.0
var _basis_y := 0.0
## Der Kern des Kometen ist eine Doppelkugel, darum liegt die Oberflaeche je Richtung verschieden weit draussen.
var _weit := PackedFloat32Array()


func _init(leben: float, komet := false) -> void:
	_koerper = MeshInstance3D.new()
	_koerper.mesh = load("res://netze/komet.res" if komet else "res://netze/eisriese.res")
	_koerper.material_override = Himmel.material("riese", {"oberflaeche": load("res://grafik/oberflaeche.png"), "risse": 0.35, "muster": 2.2})
	if komet:
		(_koerper.material_override as ShaderMaterial).set_shader_parameter("farbe", Vector3(0.42, 0.44, 0.50))
		radius = 58.0
		abstand = 135.0
	add_child(_koerper)
	for i in STELLEN:
		_seiten.append(Vector3.FORWARD.rotated(Vector3.UP, TAU * i / STELLEN) + Vector3.UP * (0.42 if i % 2 else -0.30))
		_seiten[i] = _seiten[i].normalized()
		_weit.append(_huelle(_seiten[i]) if komet else 0.92)
		var k := MeshInstance3D.new()
		k.mesh = load("res://netze/fels_klein.res")
		k.material_override = Himmel.material("probe", {"leuchten": Color(1.0, 0.30, 0.10), "staerke": 1.6})
		_koerper.add_child(k)
		_stellen.append(k)
		var z := Flugwelt.Sonderziel.new()
		z.radius = 6.0
		z.leben = leben
		z.offen = false
		ziele.append(z)
	hindernis.da = false
	_groesse()


func _groesse() -> void:
	_koerper.scale = Vector3.ONE * radius
	hindernis.radius = radius * (0.95 if _weit[0] == 0.92 else 0.72)
	for i in STELLEN:
		_stellen[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * 6.2 / radius), _seiten[i] * (_weit[i] - 0.06))


## Dieselbe Doppelkugel wie in werkzeuge/netze_erzeugen.py, komet().
static func _huelle(r: Vector3) -> float:
	var h := 0.3
	for k: Array in [[Vector3(-0.36, 0, 0), 0.62], [Vector3(0.52, 0.10, 0.05), 0.44]]:
		var b := r.dot(k[0])
		var w: float = b * b - ((k[0] as Vector3).length_squared() - k[1] * k[1])
		if w > 0.0:
			h = maxf(h, b + sqrt(w))
	return h


func aufstellen(wo: Vector3, hin: Vector3) -> void:
	position = wo
	richtung = hin
	_basis_y = wo.y
	visible = true
	hindernis.da = true


## Bewegt sich so, dass er stets ein Stueck vor dem Schiff bleibt.
func schritt(delta: float, zeit: float, schiff: Vector3) -> void:
	var vor := (position - schiff).dot(richtung)
	tempo = lerpf(tempo, clampf(40.0 + (abstand - vor) * 0.55, 8.0, 135.0), 1.0 - exp(-2.0 * delta))
	position += richtung * tempo * delta
	position.y = _basis_y + sin(zeit * 0.35) * 14.0
	_drehung += delta * 0.30
	_koerper.basis = (Basis(Vector3(0.18, 1, 0.1).normalized(), _drehung) * Basis(Vector3.RIGHT, 0.12)).scaled(Vector3.ONE * radius)
	hindernis.ort = position
	_treffer = maxf(0.0, _treffer - delta * 6.0)
	for i in STELLEN:
		var z := ziele[i]
		var nach := (_koerper.basis * _seiten[i]).normalized()
		z.ort = position + nach * radius * _weit[i]
		z.offen = z.leben > 0.0 and nach.dot((schiff - position).normalized()) > 0.22
		_stellen[i].visible = z.leben > 0.0
		(_stellen[i].material_override as ShaderMaterial).set_shader_parameter("treffer", _treffer if z.offen else 0.0)


func getroffen() -> void:
	_treffer = 1.0


func uebrig() -> int:
	return ziele.filter(func(z: Flugwelt.Sonderziel) -> bool: return z.leben > 0.0).size()


## Lebensanteil aller Schwachstellen zusammen, fuer den Balken.
func rest(voll: float) -> float:
	var s := 0.0
	for z in ziele:
		s += maxf(z.leben, 0.0)
	return s / (voll * STELLEN)


## Die aeussere Kruste platzt ab.
func schrumpfen(neu: float) -> void:
	radius = neu
	_groesse()


## Welche Stelle liegt gerade am besten? Sonst die Mitte.
func zielpunkt(schiff: Vector3, vorn: Vector3) -> Vector3:
	var best := 9.0
	var wo := position
	for z in ziele:
		if z.offen:
			var w := vorn.angle_to(z.ort - schiff)
			if w < best:
				best = w
				wo = z.ort
	return wo


func verschwinden() -> void:
	visible = false
	hindernis.da = false

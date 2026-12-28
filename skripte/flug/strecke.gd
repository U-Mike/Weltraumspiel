class_name Strecke
extends Node3D
## Kurs aus Navigationsringen.

signal durchflogen(nr: int, ort: Vector3)
signal verfehlt(nr: int)

const RADIUS := 9.0

var orte: Array[Vector3] = []
var richtungen: Array[Vector3] = []
var naechster := 0
var treffer := 0
var _ringe: Array[MeshInstance3D] = []
var _davor := 0.0


## Stellt die Ringe auf. Jeder Eintrag: Ort und Flugrichtung.
func aufbauen(punkte: Array[Vector3], hin: Array[Vector3]) -> void:
	orte = punkte
	richtungen = hin
	for i in orte.size():
		var k := MeshInstance3D.new()
		k.mesh = load("res://netze/ring.res")
		k.material_override = Himmel.material("ring")
		k.transform = Transform3D(Basis.looking_at(hin[i]), orte[i])
		add_child(k)
		_ringe.append(k)
	_farben()


## Ringe entlang fester Punkte, jeder zeigt zum naechsten. Der letzte zeigt in Richtung ende.
func entlang(punkte: Array[Vector3], ende: Vector3) -> void:
	var hin: Array[Vector3] = []
	for i in punkte.size():
		var davor := punkte[maxi(i - 1, 0)]
		var danach := punkte[mini(i + 1, punkte.size() - 1)]
		hin.append((danach - davor).normalized() if i < punkte.size() - 1 else ende)
	aufbauen(punkte, hin)


func zufallskurs(start: Vector3, anzahl: int, keim: int) -> void:
	var punkte: Array[Vector3] = []
	var hin: Array[Vector3] = []
	var z := RandomNumberGenerator.new()
	z.seed = keim
	var ort := start
	var gier := 0.0
	var nick := 0.0
	for i in anzahl:
		# Anfangs leichte Kurven, spaeter staerkere.
		var kurve := 0.16 + 0.30 * minf(1.0, i / 12.0)
		gier = clampf(gier + z.randf_range(0.5, 1.0) * kurve * (1.0 if z.randf() < 0.5 else -1.0), -0.9, 0.9)
		nick = clampf(nick * 0.6 + z.randf_range(-1.0, 1.0) * kurve * 0.6, -0.35, 0.35)
		var r := Basis.from_euler(Vector3(nick, gier, 0)) * Vector3.FORWARD
		ort += r * z.randf_range(165.0, 205.0)
		punkte.append(ort)
		hin.append(r)
	aufbauen(punkte, hin)


func fertig() -> bool:
	return naechster >= orte.size()


func ziel() -> Vector3:
	return orte[naechster]


func _farben() -> void:
	for i in _ringe.size():
		_ringe[i].visible = i >= naechster - 1 and i < naechster + 3
		if i >= naechster:
			(_ringe[i].material_override as ShaderMaterial).set_shader_parameter("zustand", 1.0 if i == naechster else 0.0)
	_davor = 0.0


func schritt(schiff: Vector3) -> void:
	if fertig():
		return
	var rel := schiff - orte[naechster]
	var laengs := rel.dot(richtungen[naechster])
	# Wer weit daran vorbei ist, muss nicht umkehren: Auch dann zaehlt der Ring als verfehlt.
	if laengs >= 0.0 and (_davor < 0.0 or laengs > 25.0):
		var nr := naechster
		var gut := (rel - richtungen[nr] * laengs).length() < RADIUS + 0.8 and _davor < 0.0
		naechster += 1
		_farben()
		if gut:
			treffer += 1
			(_ringe[nr].material_override as ShaderMaterial).set_shader_parameter("zustand", 2.0)
			durchflogen.emit(nr, orte[nr])
		else:
			_ringe[nr].visible = false
			verfehlt.emit(nr)
		return
	_davor = laengs

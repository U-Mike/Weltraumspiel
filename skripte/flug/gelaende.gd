class_name Gelaende
extends Node3D
## Landschaft, die sich in alle Richtungen wiederholt. Die Felder ruecken mit dem Schiff mit und
## werden in der Ferne groeber. Netze und Hoehen baut werkzeuge/gelaende_bauen.gd.

const FELD := 320.0
const RASTER := 10.0
## Aussehen je Landschaft. netz: benutzt die Hoehen einer anderen (alle Wolkenmeere haben dieselbe Form).
const WERTE := {
	"mond": {"kornkraft": 0.75, "kornmass": 53.0},
	"mars": {"kruemmung": 0.00001, "rand": Vector2(1400, 1600), "dunst": Vector2(150, 1500), "dunstfarbe": Color(0.86, 0.62, 0.43), "kornkraft": 0.45, "kornmass": 47.0},
	"jupiter": {"kruemmung": 0.00003, "dunst": Vector2(100, 1150), "dunstfarbe": Color(0.86, 0.66, 0.50), "kornkraft": 0.0},
	"merkur": {"kruemmung": 0.00005, "kornkraft": 0.8, "kornmass": 51.0},
	"venus": {"netz": "jupiter", "kruemmung": 0.00003, "dunst": Vector2(80, 1050), "dunstfarbe": Color(0.93, 0.80, 0.50), "kornkraft": 0.0},
	"venusboden": {"kruemmung": 0.00001, "rand": Vector2(1400, 1600), "dunst": Vector2(60, 1150), "dunstfarbe": Color(0.62, 0.32, 0.12), "kornkraft": 0.5, "kornmass": 47.0},
	"enceladus": {"kruemmung": 0.00009, "kornkraft": 0.35, "kornmass": 39.0},
	"neptun": {"netz": "jupiter", "kruemmung": 0.00003, "dunst": Vector2(80, 1100), "dunstfarbe": Color(0.22, 0.42, 0.80), "kornkraft": 0.0},
	"pluto": {"kruemmung": 0.00007, "kornkraft": 0.35, "kornmass": 43.0},
	"erde": {"kruemmung": 0.00001, "rand": Vector2(1400, 1600), "dunst": Vector2(250, 1550), "dunstfarbe": Color(0.66, 0.80, 0.92), "kornkraft": 0.35, "kornmass": 43.0},
	# Eigene Farbe (ton) auf der Landschaft einer anderen Welt: netz sind die Hoehen, bild die Karte. Die Sonne muss dieselbe sein.
	"io": {"netz": "venusboden", "bild": "venusboden", "ton": Vector3(1.55, 1.75, 1.30), "kruemmung": 0.00007, "kornkraft": 0.5, "kornmass": 47.0},
	"europa": {"netz": "enceladus", "bild": "enceladus", "ton": Vector3(0.98, 0.88, 0.76), "kruemmung": 0.00007, "kornkraft": 0.35, "kornmass": 39.0},
	"ganymed": {"netz": "mond", "bild": "mond", "ton": Vector3(0.98, 0.88, 0.78), "kruemmung": 0.00005, "kornkraft": 0.6, "kornmass": 53.0},
	"titan": {"netz": "mond", "bild": "mond", "ton": Vector3(1.10, 0.62, 0.24), "kruemmung": 0.00001, "rand": Vector2(1400, 1600), "dunst": Vector2(40, 1000), "dunstfarbe": Color(0.80, 0.50, 0.18), "kornkraft": 0.5, "kornmass": 53.0},
	"phobos": {"netz": "mond", "bild": "mond", "ton": Vector3(0.66, 0.55, 0.48), "kruemmung": 0.00022, "kornkraft": 0.8, "kornmass": 53.0},
	"ceres": {"netz": "merkur", "bild": "merkur", "ton": Vector3(0.50, 0.54, 0.60), "kruemmung": 0.00014, "kornkraft": 0.8, "kornmass": 51.0},
	"rhea": {"netz": "mond", "bild": "mond", "ton": Vector3(1.22, 1.24, 1.30), "kruemmung": 0.00008, "kornkraft": 0.6, "kornmass": 53.0},
	"charon": {"netz": "mond", "bild": "mond", "ton": Vector3(0.86, 0.76, 0.74), "kruemmung": 0.00010, "kornkraft": 0.7, "kornmass": 53.0},
	"deimos": {"netz": "mond", "bild": "mond", "ton": Vector3(0.96, 0.82, 0.70), "kruemmung": 0.00026, "kornkraft": 0.35, "kornmass": 53.0},
	"kallisto": {"netz": "mond", "bild": "mond", "ton": Vector3(0.74, 0.65, 0.57), "kruemmung": 0.00005, "kornkraft": 0.9, "kornmass": 47.0},
	"miranda": {"netz": "enceladus", "bild": "enceladus", "ton": Vector3(0.72, 0.68, 0.64), "kruemmung": 0.00011, "kornkraft": 0.6, "kornmass": 43.0},
	"ariel": {"netz": "enceladus", "bild": "enceladus", "ton": Vector3(0.86, 0.79, 0.73), "kruemmung": 0.00009, "kornkraft": 0.4, "kornmass": 39.0},
	"umbriel": {"netz": "mond", "bild": "mond", "ton": Vector3(0.58, 0.58, 0.59), "kruemmung": 0.00009, "kornkraft": 0.7, "kornmass": 53.0},
	"titania": {"netz": "mond", "bild": "mond", "ton": Vector3(0.96, 0.89, 0.84), "kruemmung": 0.00008, "kornkraft": 0.6, "kornmass": 51.0},
	"oberon": {"netz": "merkur", "bild": "merkur", "ton": Vector3(0.84, 0.77, 0.74), "kruemmung": 0.00008, "kornkraft": 0.7, "kornmass": 51.0},
	"triton": {"netz": "enceladus", "bild": "enceladus", "ton": Vector3(1.02, 0.82, 0.70), "kruemmung": 0.00006, "kornkraft": 0.5, "kornmass": 43.0},
	"komet": {"netz": "mond", "bild": "mond", "ton": Vector3(0.42, 0.39, 0.37), "kruemmung": 0.00016, "kornkraft": 0.9, "kornmass": 41.0},
	"saturn": {"netz": "jupiter", "bild": "venus", "ton": Vector3(1.02, 1.02, 1.15), "kruemmung": 0.00003, "dunst": Vector2(100, 1150), "dunstfarbe": Color(0.92, 0.82, 0.58), "kornkraft": 0.0},
	"uranus": {"netz": "jupiter", "bild": "neptun", "ton": Vector3(2.3, 1.75, 1.05), "kruemmung": 0.00003, "dunst": Vector2(80, 1100), "dunstfarbe": Color(0.56, 0.86, 0.90), "kornkraft": 0.0},
}

var name_ := ""
var material: ShaderMaterial
var kruemmung := 0.0
## Bis hierher reicht der Boden, dahinter faellt er ab.
var sichtweite := 950.0
## Mittlere Hoehe
var mittel := 0.0
var _nx := 0
var _nz := 0
var _hoehen := PackedFloat32Array()
var _netze: MeshLibrary
var _felder: Array[MeshInstance3D] = []
var _fein := PackedInt32Array()
var _fx := 0
var _fz := 0


## Auch fuer die Planeten anderer Sterne.
static func werte_fuer(n: String) -> Dictionary:
	return WERTE[n] if WERTE.has(n) else Sterne.gelaende(n)


## tag: im freien Flug wandert die Sonne (tageszeit.gd), sonst steckt ihr Licht fest in der Karte.
func _init(name__: String, werte := {}, tag := false) -> void:
	name_ = name__
	kruemmung = werte.get("kruemmung", 0.0)
	sichtweite = (werte.get("rand", Vector2(950.0, 1250.0)) as Vector2).x
	_netze = load("res://netze/gelaende_%s.res" % werte.get("netz", name_))
	_nx = _netze.get_meta("breite")
	_nz = _netze.get_meta("laenge")
	_hoehen = _netze.get_meta("hoehen")
	for i in range(0, _hoehen.size(), 97):
		mittel += _hoehen[i] * 97.0 / _hoehen.size()
	_fx = roundi(_nx * RASTER / FELD)
	_fz = roundi(_nz * RASTER / FELD)
	var w := {"korn": load("res://grafik/oberflaeche.png"), "groesse": Vector2(_nx, _nz) * RASTER}
	for p: String in bilder(name_, werte, tag):
		w["karte" if not tag else "licht" if p.contains("/licht_") else "grund"] = load(p)
	w.merge(werte, true)
	w.erase("netz")
	w.erase("bild")
	if tag:
		w.erase("dunstfarbe") # Der Dunst hat dann die Farbe des Himmels dahinter.
		w["glut"] = 1.0 if werte.get("bild", name_) == "venusboden" else 0.0
		w["meer"] = 1.0 if werte.get("netz", name_) == "erde" else 0.0
	material = Himmel.material("tagboden" if tag else "boden", w)
	for i in _fx * _fz:
		var k := MeshInstance3D.new()
		k.material_override = material
		k.custom_aabb = AABB(Vector3(0, -420, 0), Vector3(FELD, 640, FELD))
		k.visible = false
		add_child(k)
		_felder.append(k)
		_fein.append(-1)


## Die Bilder einer Landschaft
static func bilder(n: String, werte: Dictionary, tag: bool) -> Array[String]:
	var b: String = werte.get("bild", n)
	if not tag:
		return ["res://grafik/gelaende_%s.jpg" % b]
	var netz: String = werte.get("netz", n)
	return ["res://grafik/grund_%s.jpg" % b, "res://grafik/licht_%s.png" % netz]


## Hoehe des Bodens an dieser Stelle.
func hoehe(x: float, z: float) -> float:
	var u := x / RASTER
	var v := z / RASTER
	var i := floori(u)
	var j := floori(v)
	var fu := u - i
	var fv := v - j
	var i0 := posmod(i, _nx)
	var i1 := posmod(i + 1, _nx)
	var j0 := posmod(j, _nz) * _nx
	var j1 := posmod(j + 1, _nz) * _nx
	return lerpf(lerpf(_hoehen[j0 + i0], _hoehen[j0 + i1], fu), lerpf(_hoehen[j1 + i0], _hoehen[j1 + i1], fu), fv)


func normale(x: float, z: float) -> Vector3:
	return Vector3(hoehe(x - 6.0, z) - hoehe(x + 6.0, z), 12.0, hoehe(x, z - 6.0) - hoehe(x, z + 6.0)).normalized()


## Liegt diese Stelle im Schatten eines Berges? sonne zeigt zur Sonne.
func im_schatten(x: float, z: float, sonne: Vector3) -> bool:
	if normale(x, z).dot(sonne) < 0.15:
		return true
	var h := hoehe(x, z) + 2.0
	for i in 16:
		var weit := 12.0 + 3.0 * i * i
		var p := sonne * weit
		if hoehe(x + p.x, z + p.z) > h + p.y:
			return true
	return false


## Hoechster Punkt im Umkreis, damit Ringe und Ziele nicht im Hang stecken.
func gipfel(x: float, z: float, weit: float) -> float:
	var h := hoehe(x, z)
	for i in 8:
		var r := Vector2.from_angle(TAU * i / 8.0) * weit
		h = maxf(h, maxf(hoehe(x + r.x, z + r.y), hoehe(x + r.x * 0.5, z + r.y * 0.5)))
	return h


## Sucht im Umkreis die Stelle mit dem niedrigsten Boden.
func senke(x: float, z: float, weit: float) -> Vector2:
	var best := Vector2(x, z)
	var tief := gipfel(x, z, 20.0)
	for r: float in [0.35, 0.7, 1.0]:
		for i in 10:
			var p := Vector2(x, z) + Vector2.from_angle(TAU * i / 10.0) * weit * r
			var h := gipfel(p.x, p.y, 20.0)
			if h < tief:
				tief = h
				best = p
	return best


func folgen(ort: Vector3) -> void:
	material.set_shader_parameter("mitte", ort)
	var bx := _nx * RASTER
	var bz := _nz * RASTER
	for j in _fz:
		for i in _fx:
			var nr := j * _fx + i
			# Das Abbild dieses Felds, dessen Mitte dem Schiff am naechsten liegt.
			var x := i * FELD + bx * roundf((ort.x - (i + 0.5) * FELD) / bx)
			var z := j * FELD + bz * roundf((ort.z - (j + 0.5) * FELD) / bz)
			var d := Vector2(maxf(absf(x + FELD * 0.5 - ort.x) - FELD * 0.5, 0.0), maxf(absf(z + FELD * 0.5 - ort.z) - FELD * 0.5, 0.0)).length()
			var k := _felder[nr]
			k.visible = d < 1250.0
			if not k.visible:
				continue
			k.position = Vector3(x, 0, z)
			var fein := 0 if d < 240.0 else (1 if d < 620.0 else 2)
			if fein != _fein[nr]:
				_fein[nr] = fein
				k.mesh = _netze.get_item_mesh(nr * 3 + fein)

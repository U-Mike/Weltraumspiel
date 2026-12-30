class_name Wegweiser
extends Node3D
## Zeigt im freien Flug, wo die anderen Planeten heute wirklich stehen: als Punkt mit Namen. Auch nahe Koerper bekommen ihren Namen.
## Haengt an der Kamera, denn die fernen Planeten sind unerreichbar weit weg.

## Reihenfolge wie im Bild grafik/schilder.png (werkzeuge/schilder_malen.gd).
const NAMEN: Array[String] = ["Merkur", "Venus", "Erde", "Mond", "Mars", "Phobos", "Ceres", "Jupiter", "Io", "Europa", "Ganymed", "Saturn", "Enceladus", "Titan", "Uranus", "Neptun", "Pluto", "Charon", "Sonne"]
## Ziel: [Name, Farbe des Punkts, Groesse]
const FERNE := {
	"merkur": ["Merkur", Color(0.86, 0.80, 0.72), 0.75],
	"venus": ["Venus", Color(1.0, 0.96, 0.82), 1.15],
	"erde": ["Erde", Color(0.50, 0.74, 1.0), 1.1],
	"mars": ["Mars", Color(1.0, 0.50, 0.30), 0.95],
	"guertel": ["Ceres", Color(0.78, 0.74, 0.70), 0.65],
	"jupiter": ["Jupiter", Color(1.0, 0.86, 0.68), 1.25],
	"saturn": ["Saturn", Color(1.0, 0.86, 0.55), 1.1],
	"uranus": ["Uranus", Color(0.55, 0.92, 0.96), 0.85],
	"neptun": ["Neptun", Color(0.40, 0.56, 1.0), 0.85],
	"pluto": ["Pluto", Color(0.88, 0.76, 0.64), 0.65],
}
const MOND_PUNKT := ["Mond", Color(0.85, 0.85, 0.85), 0.8]
const WEIT := 7500.0
const PUNKT := 0.028
const NAH := 4
const RUHIG := Color(0.74, 0.90, 1.0)
const GEWAEHLT := Color(1.0, 0.86, 0.42)
## Echter Radius der Erde, vom Mond aus gesehen, im Bogenmass.
const ERDE_VOM_MOND := 0.0166

## Fernes Ziel -> Richtung im Raum
var richtungen := {}
var _reihe: Array[String] = []
var _hoch := {}
var _koerper: Array[Dictionary] = []
var _schilder := MultiMesh.new()
var _punkte := MultiMesh.new()
var _schild_mat: ShaderMaterial
var _punkt_mat: ShaderMaterial
var _markiert := ""
var _nur := ""
## Ferne Ziele, deren Name gerade in einem nahen Planeten oder Mond haengen wuerde
var _verdeckt := {}
var _erdkugel: MeshInstance3D
## Vom Mond aus: Erde als Kugel statt als Punkt
var _mit_kugel := false
var _kugel_gross := ERDE_VOM_MOND
## Im Fernflug: der Ort, dessen Planet als Kugel zu sehen ist. Von weitem wird auch er zum Punkt.
var _platz := ""
var _platz_punkt := 0.0
var _hoch_soll := {}
var _hoch_rest := 0.0


func _init() -> void:
	for m: MultiMesh in [_schilder, _punkte]:
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.use_colors = true
		m.mesh = QuadMesh.new()
		m.instance_count = 16 if m == _schilder else 24
		for i in m.instance_count:
			m.set_instance_transform(i, Transform3D.IDENTITY)
			m.set_instance_color(i, Color.WHITE)
			m.set_instance_custom_data(i, Color(0, 0, 0, 0))
	_punkt_mat = _knoten(_punkte, "punkt", {}, 24)
	_schild_mat = _knoten(_schilder, "schild", {"tafel": load("res://grafik/schilder.png")}, 25)


func _knoten(m: MultiMesh, shader: String, werte: Dictionary, rang: int) -> ShaderMaterial:
	var k := MultiMeshInstance3D.new()
	k.multimesh = m
	k.material_override = Himmel.material(shader, werte)
	k.material_override.render_priority = rang
	k.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	add_child(k)
	return k.material_override


## Neuer Ort: Richtungen rechnen und die Namen so verteilen, dass sie sich nicht verdecken.
func aufstellen(von: String, system: Sonnensystem, himmel: Himmel, koerper: Array[Dictionary]) -> void:
	_koerper = koerper
	_markiert = ""
	_nur = ""
	_platz = ""
	richtungen.clear()
	_reihe.clear()
	_verdeckt.clear()
	var dreh := system.lage(von, himmel.sonne)
	var hier: String = {"mond": "", "enceladus": "saturn"}.get(von, von)
	for n: String in FERNE:
		if n != hier:
			richtungen[n] = (dreh * system.richtung(von, n)).normalized()
			_reihe.append(n)
	_erde_vom_mond(von, himmel.sonne)
	_hoch = _verteilen(himmel.sonne)
	for i in _schilder.instance_count:
		_schilder.set_instance_custom_data(i, Color(0, 0, 0, 0))
	for i in _punkte.instance_count:
		_punkte.set_instance_custom_data(i, Color(0, 0, 0, 0))
	for i in _reihe.size():
		var n := _reihe[i]
		var lage_ := Transform3D(Basis.IDENTITY, (richtungen[n] as Vector3) * WEIT)
		_schilder.set_instance_transform(i, lage_)
		_punkte.set_instance_transform(i, lage_)
		_punkte.set_instance_transform(12 + i, lage_)
		_zeichnen(i)
	_schilder.set_instance_transform(11, Transform3D(Basis.IDENTITY, himmel.sonne * WEIT))
	_schilder.set_instance_color(11, RUHIG)
	_schilder.set_instance_custom_data(11, Color(NAMEN.find("Sonne"), _hoch["sonne"], 1.0, 1.0))


func _zeichnen(i: int) -> void:
	var n := _reihe[i]
	var an := (_nur == "" or _nur == n) and not _verdeckt.has(n)
	var gross := 1.25 if n == _markiert else 1.0
	var hoch: float = _hoch[n]
	var kugel := n == "erde" and _mit_kugel
	_schilder.set_instance_color(i, GEWAEHLT if n == _markiert else RUHIG)
	_schilder.set_instance_custom_data(i, Color(NAMEN.find(FERNE[n][0]), hoch + (0.012 if n == _markiert else 0.0), gross, 1.0 if an else 0.0))
	var r: float = 0.0 if kugel or not an else PUNKT * (FERNE[n][2] as float)
	_punkte.set_instance_color(i, FERNE[n][1])
	_punkte.set_instance_custom_data(i, Color(r, r, 0, 0))
	# Steht der Name weiter weg, fuehrt ein Strich zu ihm.
	var strich := maxf(0.0, hoch - 0.075) if an and hoch > 0.10 else 0.0
	_punkte.set_instance_color(12 + i, GEWAEHLT if n == _markiert else RUHIG)
	_punkte.set_instance_custom_data(12 + i, Color(0.0018 if strich > 0.0 else 0.0, strich * 0.5, 0.028 + strich * 0.5, 1))


## Von weit draussen draengen sich die inneren Planeten dicht um die Sonne. Ihre Namen stehen dann uebereinander.
func _verteilen(sonne: Vector3) -> Dictionary:
	var erg := {}
	var alle: Array[Array] = [["sonne", sonne, 100.0]]
	for n in _reihe:
		alle.append([n, richtungen[n], 26.0 + 19.0 * (FERNE[n][0] as String).length()])
	# Grad -> halbe Bildhoehen, nahe der Bildmitte
	var punkte: Array[Array] = []
	for a in alle:
		var r: Vector3 = a[1]
		punkte.append([a[0], rad_to_deg(atan2(r.x, -r.z)), rad_to_deg(asin(clampf(r.y, -1.0, 1.0))) * 0.0374, (a[2] as float) / 1080.0, cos(asin(clampf(r.y, -1.0, 1.0)))])
	punkte.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	var fertig: Array[Array] = []
	for p in punkte:
		var hoch := 0.075
		var frei := false
		while not frei and hoch < 1.2:
			frei = true
			for q in punkte:
				# Auch die Punkte der anderen bleiben frei.
				if q[0] != p[0] and absf(_quer(p, q)) < p[3] and absf(p[2] + hoch - q[2]) < 0.045:
					frei = false
			for f in fertig:
				if absf(_quer(p, f[0])) < p[3] + f[0][3] and absf(p[2] + hoch - f[1]) < 0.074:
					frei = false
			if not frei:
				hoch += 0.012
		erg[p[0]] = hoch
		fertig.append([p, p[2] + hoch])
	return erg


func fern_an(platz: String) -> void:
	_platz = platz
	_hoch_soll = _hoch.duplicate()
	_hoch_rest = 0.5


## Fernflug: Mit dem Schiff wandern auch die Richtungen. punkt: wie deutlich der Planet dieses Orts schon ein Punkt ist.
func unterwegs(neu: Dictionary, sonne: Vector3, punkt: float, erde: float, delta: float) -> void:
	richtungen = neu
	_hoch_rest -= delta
	if _hoch_rest <= 0.0:
		_hoch_rest = 0.5
		_hoch_soll = _verteilen(sonne)
	for n: String in _hoch:
		_hoch[n] = move_toward(_hoch[n], _hoch_soll.get(n, _hoch[n]), delta * 0.15)
	for i in _reihe.size():
		var l := Transform3D(Basis.IDENTITY, (richtungen[_reihe[i]] as Vector3) * WEIT)
		_schilder.set_instance_transform(i, l)
		_punkte.set_instance_transform(i, l)
		_punkte.set_instance_transform(12 + i, l)
		_zeichnen(i)
	_schilder.set_instance_transform(11, Transform3D(Basis.IDENTITY, sonne * WEIT))
	_schilder.set_instance_custom_data(11, Color(NAMEN.find("Sonne"), _hoch["sonne"], 1.0, 1.0))
	_platz_punkt = punkt
	_punkte.set_instance_transform(10, Transform3D(Basis.IDENTITY, (richtungen[_platz] as Vector3) * WEIT))
	_punkte.set_instance_color(10, (FERNE[_platz] if FERNE.has(_platz) else MOND_PUNKT)[1])
	_platz_zeichnen()
	if _mit_kugel:
		_kugel_gross = erde
		_erdkugel.position = (richtungen["erde"] as Vector3) * WEIT
		_erdkugel.scale = Vector3.ONE * minf(erde, 0.5) / ERDE_VOM_MOND


func _platz_zeichnen() -> void:
	var r: float = PUNKT * ((FERNE[_platz] if FERNE.has(_platz) else MOND_PUNKT)[2] as float) * _platz_punkt if _platz != "" and _nur in ["", _platz] else 0.0
	_punkte.set_instance_custom_data(10, Color(r, r, 0, 0))


static func _quer(a: Array, b: Array) -> float:
	return wrapf(a[1] - b[1], -180.0, 180.0) * 0.0374 * (a[4] as float)


## Vom Mond aus ist die Erde kein Punkt, sondern eine kleine Kugel. Tag und Nacht stecken in ihrer Karte, darum wird sie zur Sonne gedreht.
func _erde_vom_mond(von: String, sonne: Vector3) -> void:
	_mit_kugel = von == "mond"
	if not _mit_kugel:
		if _erdkugel != null:
			_erdkugel.visible = false
		return
	if _erdkugel == null:
		_erdkugel = Himmel._koerper(Himmel._kugel(tan(ERDE_VOM_MOND) * WEIT, 32, 16), "erde", {"karte": load("res://grafik/erde_orbit.jpg")}, Vector3.ZERO, self)
	_erdkugel.visible = true
	_kugel_gross = ERDE_VOM_MOND
	_erdkugel.position = (richtungen["erde"] as Vector3) * WEIT
	var alt := Basis(Vector3(0.35, 0.1, 1.0).normalized(), 0.55) * Basis(Vector3.UP, deg_to_rad(107.0))
	_erdkugel.basis = Basis(Quaternion(Himmel.SONNE_ERDE.normalized(), sonne)) * alt


func markieren(n: String) -> void:
	if n == _markiert:
		return
	var alt := _markiert
	_markiert = n
	for x: String in [alt, n]:
		if x in _reihe:
			_zeichnen(_reihe.find(x))


## Im Warp bleibt nur das Ziel stehen. Leer = wieder alle.
func nur(n: String) -> void:
	if n == _nur:
		return
	_nur = n
	if _mit_kugel:
		_erdkugel.visible = n in ["", "erde"]
	for i in _reihe.size():
		_zeichnen(i)
	_platz_zeichnen()


## 0 = unsichtbar, 1 = ganz da
func ferne(w: float) -> void:
	_schild_mat.set_shader_parameter("ferne", w)
	_punkt_mat.set_shader_parameter("ferne", w)
	visible = w > 0.0


## Wie gross das Ziel gerade erscheint, halber Winkel im Bogenmass.
func winkel(n: String) -> float:
	return _kugel_gross if n == "erde" and _mit_kugel else 0.0024


## Der Punkt des Ziels waechst waehrend der Reise ein wenig.
func wachsen(n: String, w: float) -> void:
	var i := _reihe.find(n)
	if i >= 0 and winkel(n) < 0.01:
		var r: float = PUNKT * (FERNE[n][2] as float) * w
		_punkte.set_instance_custom_data(i, Color(r, r, 0, 0))


func _verdecken(kamera: Vector3) -> void:
	for i in _reihe.size():
		var n := _reihe[i]
		var weg := false
		for k in _koerper:
			var zu: Vector3 = (k["ort"] as Vector3) - kamera
			var d := zu.length()
			var w := asin(clampf(float(k["radius"]) / d, 0.0, 1.0)) + 0.05
			if zu.dot(richtungen[n]) > d * cos(w):
				weg = true
		if weg != _verdeckt.has(n):
			if weg:
				_verdeckt[n] = true
			else:
				_verdeckt.erase(n)
			_zeichnen(i)


## kamera: Ort der Kamera. nah: wie deutlich die Namen der Koerper hier am Ort zu sehen sind.
## wo_: dasselbe im Bild dieses Orts. Im Fernflug liegt das weit draussen.
func folgen(kamera: Vector3, wo_: Vector3, nah: float, gewaehlt := "") -> void:
	position = kamera
	kamera = wo_
	if nah > 0.0:
		_verdecken(kamera)
	for i in NAH:
		var da := nah > 0.0 and i < _koerper.size()
		var grund := 0.0
		if da:
			var k := _koerper[i]
			var zu: Vector3 = (k["ort"] as Vector3) - kamera
			var d := zu.length()
			var w := asin(clampf(float(k["radius"]) / d, 0.0, 1.0))
			# Wer schon davorsteht, braucht kein Schild mehr.
			grund = nah * (1.0 - smoothstep(0.26, 0.34, w))
			# Von weitem steht nur noch der Name des Planeten da, nicht mehr die seiner Monde.
			if _platz != "" and (k["name"] as String) != (FERNE[_platz] if FERNE.has(_platz) else MOND_PUNKT)[0]:
				grund *= 1.0 - smoothstep(6000.0, 9000.0, d)
			if grund > 0.0:
				_schilder.set_instance_transform(12 + i, Transform3D(Basis.IDENTITY, zu / d * clampf(d - float(k["radius"]) * 1.02, 1.0, 7500.0)))
				_schilder.set_instance_color(12 + i, GEWAEHLT if k["name"] == gewaehlt else RUHIG)
				_schilder.set_instance_custom_data(12 + i, Color(NAMEN.find(k["name"]), tan(w) / 0.4663 + 0.06, 1.25 if k["name"] == gewaehlt else 1.0, grund))
		if grund <= 0.0:
			_schilder.set_instance_custom_data(12 + i, Color(0, 0, 0, 0))

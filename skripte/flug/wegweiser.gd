class_name Wegweiser
extends Node3D
## Zeigt im freien Flug, wo die anderen Planeten heute wirklich stehen: als Punkt mit Namen. Auch nahe Koerper bekommen ihren Namen.
## Haengt an der Kamera, denn die fernen Planeten sind unerreichbar weit weg.

## Reihenfolge wie im Bild grafik/schilder.png (werkzeuge/schilder_malen.gd).
const NAMEN: Array[String] = ["Merkur", "Venus", "Erde", "Mond", "Mars", "Phobos", "Ceres", "Jupiter", "Io", "Europa", "Ganymed", "Saturn", "Enceladus", "Rhea", "Titan", "Uranus", "Neptun", "Pluto", "Charon", "Sonne",
	"Deimos", "Kallisto", "Miranda", "Ariel", "Umbriel", "Titania", "Oberon", "Triton", "Halley", "Encke", "Tschuri"]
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
	"halley": ["Halley", Color(0.66, 0.74, 0.80), 0.35],
	"encke": ["Encke", Color(0.66, 0.74, 0.80), 0.35],
	"tschuri": ["Tschuri", Color(0.66, 0.74, 0.80), 0.35],
}
## Namen, die danach im Bild stehen: Sterne, ihre Begleiter und Planeten.
static var _nummern := {}
## Schriftgroesse der Namen, 1.0 waeren etwa 41 Punkte. Der Name des angewaehlten Ziels ist etwas groesser.
const SCHRIFT := 0.58
const SCHRIFT_GEWAEHLT := 0.72
const WEIT := 7500.0
const PUNKT := 0.028
const NAH := 6
## So viele ferne Ziele kann ein System haben. Dahinter liegen die uebrigen Schilder und Punkte.
const REIHE := 13
const RUHIG := Color(0.74, 0.90, 1.0)
const GEWAEHLT := Color(1.0, 0.86, 0.42)

## Fernes Ziel -> Richtung im Raum
var richtungen := {}
## Halber Winkel der Sonnenscheibe, wie sie gemalt ist
var sonne_w := 0.0
## Der Stern in der Mitte dieses Systems
var _stern := "sonne"
var _sternname := "Sonne"
var _fernziele := {}
## Ein anderer Stern, auf den das Schiff zeigt oder zu dem es fliegt
var _anderer := ""
var _anderer_name := ""
var _reihe: Array[String] = []
var _hoch := {}
var _koerper: Array[Dictionary] = []
## Namen ausgedachter Sterne stehen in keinem fertigen Bild. Sie werden bei Bedarf in 20 Felder geschrieben.
var _neue := SubViewport.new()
var _neue_felder: Array[Label] = []
var _neue_zeit := PackedInt64Array()
var _schilder := MultiMesh.new()
var _punkte := MultiMesh.new()
var _schild_mat: ShaderMaterial
var _punkt_mat: ShaderMaterial
var _markiert := ""
var _nur := ""
## Ferne Ziele, deren Name gerade in einem nahen Planeten oder Mond haengen wuerde
var _verdeckt := {}
## Im Fernflug: der Ort, dessen Planet als Kugel zu sehen ist. Von weitem wird auch er zum Punkt.
var _platz := ""
var _hier := ""
var _von := ""
var _platz_punkt := 0.0
## Ferner Komet -> [Staubschweif, Gasschweif, wie aktiv er gerade ist]. Wer tief gefroren ist, hat keinen und bleibt ohne Namen.
var _kometen := {}
var _ferne := 1.0
var _system: Sonnensystem
var _dreh := Basis.IDENTITY
## Pfeile am Bildrand zu dem, was gerade nicht im Bild ist
var pfeile: Randpfeile
var _hoch_soll := {}
var _hoch_rest := 0.0


func _init() -> void:
	for m: MultiMesh in [_schilder, _punkte]:
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.use_colors = true
		m.mesh = QuadMesh.new()
		m.instance_count = REIHE + 2 + NAH if m == _schilder else REIHE * 2 + 4
		for i in m.instance_count:
			m.set_instance_transform(i, Transform3D.IDENTITY)
			m.set_instance_color(i, Color.WHITE)
			m.set_instance_custom_data(i, Color(0, 0, 0, 0))
	_punkt_mat = _knoten(_punkte, "punkt", {}, 24)
	_neue.size = Vector2i(1024, 256)
	_neue.transparent_bg = true
	_neue.disable_3d = true
	_neue.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_neue)
	for i in 20:
		_neue_felder.append(schrift("", i))
		_neue_zeit.append(0)
		_neue.add_child(_neue_felder[i])
	var bilder := {"tafel": load("res://grafik/schilder.png"), "neue": _neue.get_texture()}
	_schild_mat = _knoten(_schilder, "schild", bilder, 25)
	pfeile = Randpfeile.new(self, bilder)
	add_child(pfeile)


func _knoten(m: MultiMesh, shader: String, werte: Dictionary, rang: int) -> ShaderMaterial:
	var k := MultiMeshInstance3D.new()
	k.multimesh = m
	k.material_override = Himmel.material(shader, werte)
	k.material_override.render_priority = rang
	k.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	add_child(k)
	return k.material_override


## Neuer Ort: Richtungen rechnen und die Namen so verteilen, dass sie sich nicht verdecken.
## hier_: Richtungen, falls das Schiff weit weg von der Mitte des Orts steht.
func aufstellen(von: String, system: Sonnensystem, himmel: Himmel, koerper: Array[Dictionary], hier_ := {}) -> void:
	_koerper = koerper
	_system = system
	_markiert = ""
	_nur = ""
	_platz = ""
	_stern = system.stern
	_sternname = Sterne.ort(_stern)["name"]
	_fernziele = system.fern
	_von = von
	sonne_w = atan(Himmel.kern(himmel.art) * 0.2)
	_anderer = ""
	richtungen = {}
	_reihe.clear()
	_verdeckt.clear()
	_dreh = system.lage(von, himmel.sonne)
	var hier: String = Sonnensystem.MONDE[von][0] if Sonnensystem.MONDE.has(von) else von
	for n: String in _fernziele:
		if n != hier:
			richtungen[n] = hier_[n] if hier_.has(n) else (_dreh * system.richtung(von, n)).normalized()
			_reihe.append(n)
	richtungen[_stern] = himmel.sonne
	kometen_stellen(_dreh, PackedFloat64Array())
	_hoch = _verteilen(himmel.sonne)
	_hoch_rest = 0.0
	for i in _schilder.instance_count:
		_schilder.set_instance_custom_data(i, Color(0, 0, 0, 0))
	for i in _punkte.instance_count:
		_punkte.set_instance_custom_data(i, Color(0, 0, 0, 0))
	for i in _reihe.size():
		var n := _reihe[i]
		var lage_ := Transform3D(Basis.IDENTITY, (richtungen[n] as Vector3) * WEIT)
		_schilder.set_instance_transform(i, lage_)
		_punkte.set_instance_transform(i, lage_)
		_punkte.set_instance_transform(REIHE + 1 + i, lage_)
		_zeichnen(i)
	_hier = von
	_stern_zeichnen()


## Stellt die Schweife der fernen Kometen. dreh: vom Sonnensystem in den Raum des Spiels. von: Ort des Schiffs, leer = am Ort selbst
func kometen_stellen(dreh: Basis, von: PackedFloat64Array) -> void:
	_dreh = dreh
	if von.is_empty():
		von = _system.orte[_von]
	for n: String in Sonnensystem.KOMETEN:
		var da := _system.stern == "sonne" and richtungen.has(n) and not (n == _von and _platz == "")
		if not da and not _kometen.has(n):
			continue
		if not _kometen.has(n):
			_kometen[n] = [_schweif(false), _schweif(true), 0.0]
		var k: Array = _kometen[n]
		k[2] = _system.aktiv(n) if da else 0.0
		for i in 2:
			(k[i] as Node3D).visible = k[2] > 0.0
		if k[2] <= 0.0:
			continue
		var o: PackedFloat64Array = _system.orte[n]
		var d := sqrt(pow(o[0] - von[0], 2) + pow(o[1] - von[1], 2) + pow(o[2] - von[2], 2)) / Sonnensystem.AE
		var kraft: float = k[2] * float(Sonnensystem.KOMETEN[n][6])
		for i in 2:
			var m := (k[i] as MeshInstance3D).material_override as ShaderMaterial
			(k[i] as Node3D).transform = Transform3D(Basis.from_scale(Vector3.ONE * WEIT / maxf(d, 1e-4)), (richtungen[n] as Vector3) * WEIT)
			m.set_shader_parameter("achse", dreh * _system.richtung("sonne", n))
			m.set_shader_parameter("biegung", dreh * _system.flugrichtung(n) * (-0.32 if i == 0 else -0.03))
			m.set_shader_parameter("lang", (0.20 if i == 0 else 0.30) * kraft)
			m.set_shader_parameter("farbe", ([Vector3(0.46, 0.43, 0.36), Vector3(0.16, 0.28, 0.48)][i] as Vector3) * sqrt(kraft))
	_kometen_zeigen()


## Im Warp ist nur das Ziel zu sehen. Beim Kometen dieses Orts uebernimmt aus der Naehe der Schweif in himmel.gd.
func _kometen_zeigen() -> void:
	for n: String in _kometen:
		var w := _ferne if _nur in ["", n] else 0.0
		if n == _platz:
			w *= _platz_punkt
		for i in 2:
			((_kometen[n][i] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("ferne", w)


func _schweif(gas: bool) -> MeshInstance3D:
	var k := Himmel.schweif(gas)
	var m := k.material_override as ShaderMaterial
	m.set_shader_parameter("vorn", 0.004)
	m.set_shader_parameter("hinten", 0.012 if gas else 0.040)
	m.set_shader_parameter("weit", WEIT)
	m.render_priority = 23
	add_child(k)
	return k


## Gefrorene Kometen sind von weitem nicht zu sehen. Ihren Namen zeigen sie erst, wenn man genau auf sie zielt.
func _still(n: String) -> bool:
	return Sonnensystem.KOMETEN.has(n) and n != _markiert and (not _kometen.has(n) or _kometen[n][2] < 0.02)


## Name des Sterns in der Mitte. Steht das Schiff bei ihm, traegt er seinen Namen wie jeder nahe Koerper.
func _stern_zeichnen() -> void:
	var an := _nur in ["", _stern] and _hier != _stern
	_schilder.set_instance_transform(REIHE + 1, Transform3D(Basis.IDENTITY, (richtungen[_stern] as Vector3) * WEIT))
	_schilder.set_instance_color(REIHE + 1, GEWAEHLT if _markiert == _stern else RUHIG)
	_schilder.set_instance_custom_data(REIHE + 1, Color(nummer(_sternname), _hoch["sonne"], SCHRIFT_GEWAEHLT if _markiert == _stern else SCHRIFT, 1.0 if an else 0.0))


## Zeigt einen fernen Stern mit Punkt und Namen. Leer = keinen.
func anderer_stern(id: String, richtung: Vector3) -> void:
	if id == "" and _anderer == "":
		return
	if id != _anderer:
		_anderer = id
		_anderer_name = Sterne.ort(id).get("name", "")
	var l := Transform3D(Basis.IDENTITY, richtung * WEIT)
	_schilder.set_instance_transform(REIHE, l)
	_schilder.set_instance_color(REIHE, GEWAEHLT)
	_schilder.set_instance_custom_data(REIHE, Color(nummer(_anderer_name), 0.070, SCHRIFT_GEWAEHLT, 1.0 if id != "" else 0.0))
	_punkte.set_instance_transform(REIHE * 2 + 1, l)
	_punkte.set_instance_color(REIHE * 2 + 1, Color.WHITE)
	var r := PUNKT * 0.7 if id != "" else 0.0
	_punkte.set_instance_custom_data(REIHE * 2 + 1, Color(r, r, 0, 0))


func nummer(name_: String) -> int:
	if _nummern.is_empty():
		for n in alle_namen():
			_nummern[n] = _nummern.size()
	if _nummern.has(name_):
		return _nummern[name_]
	var jetzt := Time.get_ticks_usec()
	var alt := 0
	for i in _neue_felder.size():
		if _neue_felder[i].text == name_:
			_neue_zeit[i] = jetzt
			return 200 + i
		if _neue_zeit[i] < _neue_zeit[alt]:
			alt = i
	# Das Feld, das am laengsten niemand gebraucht hat
	_neue_felder[alt].text = name_
	_passend(_neue_felder[alt])
	_neue_zeit[alt] = jetzt
	_neue.render_target_update_mode = SubViewport.UPDATE_ONCE
	return 200 + alt


## Weisse Schrift mit dunklem Rand im Feld nr, vier Felder nebeneinander
static func schrift(t: String, nr: int) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_constant_override("outline_size", 9)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(nr % 4 * 256, nr / 4 * 51)
	l.size = Vector2(256, 51)
	_passend(l)
	return l


## Lange Namen etwas kleiner, damit sie in ihr Feld passen
static func _passend(l: Label) -> void:
	var gross := 38
	while l.get_theme_default_font().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x > 240.0:
		gross -= 1
	l.add_theme_font_size_override("font_size", gross)


static func alle_namen() -> Array[String]:
	var l := NAMEN.duplicate()
	for tafel: Dictionary in [Sterne.STERNE, Sterne.BEGLEITER, Sterne.PLANETEN, Sterne.WUNDER]:
		for id: String in tafel:
			l.append(Sterne.ort(id)["name"])
	return l


func _zeichnen(i: int) -> void:
	var n := _reihe[i]
	var an := (_nur == "" or _nur == n) and not _verdeckt.has(n) and not _still(n)
	var gross := SCHRIFT_GEWAEHLT if n == _markiert else SCHRIFT
	var hoch: float = _hoch[n]
	_schilder.set_instance_color(i, GEWAEHLT if n == _markiert else RUHIG)
	_schilder.set_instance_custom_data(i, Color(nummer(_fernziele[n][0]), hoch + (0.012 if n == _markiert else 0.0), gross, 1.0 if an else 0.0))
	var r: float = 0.0 if not an else PUNKT * (_fernziele[n][2] as float)
	_punkte.set_instance_color(i, _fernziele[n][1])
	_punkte.set_instance_custom_data(i, Color(r, r, 0, 0))
	# Steht der Name weiter weg, fuehrt ein Strich zu ihm.
	var strich := maxf(0.0, hoch - 0.060) if an and hoch > 0.085 else 0.0
	_punkte.set_instance_color(REIHE + 1 + i, GEWAEHLT if n == _markiert else RUHIG)
	_punkte.set_instance_custom_data(REIHE + 1 + i, Color(0.0018 if strich > 0.0 else 0.0, strich * 0.5, 0.028 + strich * 0.5, 1))


## Von weit draussen draengen sich die inneren Planeten dicht um die Sonne. Ihre Namen stehen dann uebereinander.
func _verteilen(sonne: Vector3) -> Dictionary:
	var erg := {}
	var alle: Array[Array] = [["sonne", sonne, 26.0 + 19.0 * minf(_sternname.length(), 11.0) if _sternname != "Sonne" else 100.0]]
	for n in _reihe:
		if _still(n):
			erg[n] = 0.060
			continue
		alle.append([n, richtungen[n], 26.0 + 19.0 * minf((_fernziele[n][0] as String).length(), 11.0)])
	# Grad -> halbe Bildhoehen, nahe der Bildmitte
	var punkte: Array[Array] = []
	for a in alle:
		var r: Vector3 = a[1]
		punkte.append([a[0], rad_to_deg(atan2(r.x, -r.z)), rad_to_deg(asin(clampf(r.y, -1.0, 1.0))) * 0.0374, (a[2] as float) * SCHRIFT / 1080.0, cos(asin(clampf(r.y, -1.0, 1.0)))])
	punkte.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	var fertig: Array[Array] = []
	for p in punkte:
		var hoch := 0.060 if p[0] != "sonne" else maxf(0.060, tan(sonne_w) / 0.4663 + 0.052)
		var frei := false
		while not frei and hoch < 1.2:
			frei = true
			for q in punkte:
				# Auch die Punkte der anderen bleiben frei.
				if q[0] != p[0] and absf(_quer(p, q)) < p[3] and absf(p[2] + hoch - q[2]) < 0.034:
					frei = false
			for f in fertig:
				if absf(_quer(p, f[0])) < p[3] + f[0][3] and absf(p[2] + hoch - f[1]) < 0.055:
					frei = false
			if not frei:
				hoch += 0.012
		erg[p[0]] = hoch
		fertig.append([p, p[2] + hoch])
	return erg


func fern_an(platz: String) -> void:
	_platz = platz
	_hier = platz
	_hoch_soll = _hoch.duplicate()
	_hoch_rest = 0.5


## Fernflug: Mit dem Schiff wandern auch die Richtungen. punkt: wie deutlich der Planet dieses Orts schon ein Punkt ist.
func unterwegs(neu: Dictionary, sonne: Vector3, punkt: float, delta: float) -> void:
	nachfuehren(neu, sonne, delta)
	_platz_punkt = punkt
	_punkte.set_instance_transform(REIHE, Transform3D(Basis.IDENTITY, (richtungen[_platz] as Vector3) * WEIT))
	_punkte.set_instance_color(REIHE, _platz_werte()[1])
	_platz_zeichnen()


## Die Planeten stehen jetzt woanders am Himmel.
func nachfuehren(neu: Dictionary, sonne: Vector3, delta: float) -> void:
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
		_punkte.set_instance_transform(REIHE + 1 + i, l)
		_zeichnen(i)
	_stern_zeichnen()


func _platz_werte() -> Array:
	return _fernziele[_platz] if _fernziele.has(_platz) else [_sternname, Color.WHITE, 0.0]


func _platz_zeichnen() -> void:
	var r: float = PUNKT * (_platz_werte()[2] as float) * _platz_punkt if _platz != "" and _nur in ["", _platz] else 0.0
	_punkte.set_instance_custom_data(REIHE, Color(r, r, 0, 0))


static func _quer(a: Array, b: Array) -> float:
	return wrapf(a[1] - b[1], -180.0, 180.0) * 0.0374 * (a[4] as float)


func markieren(n: String) -> void:
	if n == _markiert:
		return
	var alt := _markiert
	_markiert = n
	for x: String in [alt, n]:
		if x in _reihe:
			_zeichnen(_reihe.find(x))
	if not richtungen.is_empty():
		_stern_zeichnen()


## Im Warp bleibt nur das Ziel stehen. Leer = wieder alle.
func nur(n: String) -> void:
	if n == _nur:
		return
	_nur = n
	for i in _reihe.size():
		_zeichnen(i)
	_stern_zeichnen()
	_platz_zeichnen()
	_kometen_zeigen()


## 0 = unsichtbar, 1 = ganz da
func ferne(w: float) -> void:
	_schild_mat.set_shader_parameter("ferne", w)
	_punkt_mat.set_shader_parameter("ferne", w)
	visible = w > 0.0
	_ferne = w
	_kometen_zeigen()


## Wie gross das Ziel gerade erscheint, halber Winkel im Bogenmass.
func winkel(n: String) -> float:
	if n == _stern:
		return maxf(sonne_w, 0.0024)
	return 0.0024


## Der Punkt des Ziels waechst waehrend der Reise ein wenig.
func wachsen(n: String, w: float) -> void:
	if n == _anderer:
		_punkte.set_instance_custom_data(REIHE * 2 + 1, Color(PUNKT * w, PUNKT * w, 0, 0))
		return
	var i := _reihe.find(n)
	if i >= 0 and winkel(n) < 0.01:
		var r: float = PUNKT * (_fernziele[n][2] as float) * w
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
			if _platz != "" and (k["name"] as String) != _platz_werte()[0]:
				grund *= 1.0 - smoothstep(6000.0, 9000.0, d)
			if grund > 0.0:
				_schilder.set_instance_transform(REIHE + 2 + i, Transform3D(Basis.IDENTITY, zu / d * clampf(d - float(k["radius"]) * 1.02, 1.0, 7500.0)))
				_schilder.set_instance_color(REIHE + 2 + i, GEWAEHLT if k["name"] == gewaehlt else RUHIG)
				_schilder.set_instance_custom_data(REIHE + 2 + i, Color(nummer(k["name"]), tan(w) / 0.4663 + 0.048, SCHRIFT_GEWAEHLT if k["name"] == gewaehlt else SCHRIFT, grund))
		if grund <= 0.0:
			_schilder.set_instance_custom_data(REIHE + 2 + i, Color(0, 0, 0, 0))

class_name Erkundung
extends Missionsflug
## Freier Flug durch das ganze Sonnensystem, ohne Aufgaben: mit Warp von Ort zu Ort, um Planeten und Monde herum,
## hinab auf den Boden oder in die Wolken. Gelandet wird nur, wo es festen Boden gibt.
##
## Ein Ort (ORTE) ist ein Stueck Weltraum mit einem oder mehreren Koerpern. Zu jedem Koerper gehoeren die Ebenen darunter (BODEN).

## Das Schiff ist nach einem Warpflug angekommen.
signal angekommen(id: String)

enum { FLUG, WENDE, SPRUNG, REISE, ANKUNFT, LANDUNG, GELANDET, START }

## Alle Warpziele von der Sonne nach aussen.
const ZIELE: Array[String] = ["merkur", "venus", "erde", "mond", "mars", "guertel", "jupiter", "saturn", "enceladus", "uranus", "neptun", "pluto"]
## bahn: mittlerer Abstand zur Sonne in Millionen Kilometern.
## koerper: [Name, welcher ("haupt" oder Nummer des Monds im Himmel), echter Radius in km, Ebenen von oben nach unten]
const ORTE := {
	"merkur": {"name": "Merkur", "himmel": "merkur", "musik": "glut", "bahn": 58.0, "art": "Fester Boden, Landen möglich",
		"koerper": [["Merkur", "haupt", 2440.0, ["merkur"]]], "fakt": "Am Tag 430 Grad heiß, in der Nacht minus 180. Kein Planet ist näher an der Sonne."},
	"venus": {"name": "Venus", "himmel": "venus", "musik": "glut", "bahn": 108.0, "art": "Dichte Wolken, darunter fester Boden",
		"koerper": [["Venus", "haupt", 6052.0, ["venus_wolken", "venus"]]], "fakt": "Die Venus dreht sich so langsam, dass ihr Tag länger dauert als ihr Jahr."},
	"erde": {"name": "Erde", "himmel": "erde", "musik": "orbit", "bahn": 150.0, "art": "Fester Boden, Landen möglich",
		"koerper": [["Erde", "haupt", 6371.0, ["erde"]], ["Mond", 0, 1737.0, ["mond"]]], "fakt": "Unser Zuhause. Der einzige Ort, von dem wir wissen, dass es dort Leben gibt."},
	"mond": {"name": "Mond", "himmel": "mond", "musik": "mond", "bahn": 150.0, "nahe": ["erde", "384.000 km"], "art": "Fester Boden, Landen möglich",
		"koerper": [["Mond", "haupt", 1737.0, ["mond"]]], "fakt": "Der einzige fremde Boden, auf dem schon Menschen standen."},
	"mars": {"name": "Mars", "himmel": "mars", "musik": "mars", "bahn": 228.0, "art": "Fester Boden, Landen möglich",
		"koerper": [["Mars", "haupt", 3390.0, ["mars"]], ["Phobos", 0, 11.0, ["phobos"]]], "fakt": "Hier steht Olympus Mons, ein Vulkan, mehr als doppelt so hoch wie der Mount Everest."},
	"guertel": {"name": "Asteroidengürtel", "himmel": "guertel", "musik": "saturn", "bahn": 414.0, "art": "Zwergplanet Ceres, Landen möglich",
		"koerper": [["Ceres", 0, 470.0, ["ceres"]]], "fakt": "Ceres ist der größte Körper im Gürtel. In Wirklichkeit liegen die Asteroiden viel weiter auseinander."},
	"jupiter": {"name": "Jupiter", "himmel": "jupiter", "musik": "jupiter", "bahn": 778.0, "art": "Gasriese ohne Boden, Landen nur auf den Monden",
		"koerper": [["Jupiter", "haupt", 69911.0, ["jupiter"]], ["Io", 0, 1822.0, ["io"]], ["Europa", 1, 1561.0, ["europa"]], ["Ganymed", 2, 2634.0, ["ganymed"]]],
		"fakt": "Jupiter ist schwerer als alle anderen Planeten zusammen."},
	"saturn": {"name": "Saturn", "himmel": "saturn", "musik": "saturn", "bahn": 1434.0, "art": "Gasriese ohne Boden, Landen nur auf den Monden",
		"koerper": [["Saturn", "haupt", 58232.0, ["saturn"]], ["Enceladus", 0, 252.0, ["enceladus"]], ["Titan", 1, 2575.0, ["titan"]]],
		"fakt": "Die Ringe sind riesig, aber fast überall nur ungefähr zehn Meter dick."},
	"enceladus": {"name": "Enceladus", "himmel": "saturn", "musik": "eis", "bahn": 1434.0, "nahe": ["saturn", "238.000 km"], "art": "Eismond des Saturn, Landen möglich",
		"koerper": [["Enceladus", 0, 252.0, ["enceladus"]], ["Saturn", "haupt", 58232.0, ["saturn"]], ["Titan", 1, 2575.0, ["titan"]]],
		"fakt": "Unter dem Eis dieses kleinen Monds liegt ein Ozean aus Salzwasser."},
	"uranus": {"name": "Uranus", "himmel": "uranus", "musik": "eis", "bahn": 2871.0, "art": "Eisriese ohne festen Boden",
		"koerper": [["Uranus", "haupt", 25362.0, ["uranus"]]], "fakt": "Der Uranus ist umgekippt und rollt auf der Seite um die Sonne."},
	"neptun": {"name": "Neptun", "himmel": "neptun", "musik": "neptun", "bahn": 4495.0, "art": "Eisriese ohne festen Boden",
		"koerper": [["Neptun", "haupt", 24622.0, ["neptun"]]], "fakt": "Hier wehen die schnellsten Winde aller Planeten: rund 2000 Kilometer pro Stunde."},
	"pluto": {"name": "Pluto", "himmel": "pluto", "musik": "pluto", "bahn": 5906.0, "art": "Fester Boden, Landen möglich",
		"koerper": [["Pluto", "haupt", 1188.0, ["pluto"]], ["Charon", 0, 606.0, ["charon"]]], "fakt": "Das helle Herz auf dem Pluto ist eine Ebene aus gefrorenem Stickstoff."},
}
## Was unter dem Weltraum liegt. weich = Wolken ohne Boden. wo: Einflugort. funde: [Netz, x, z, Hoehe ueber Boden, Groesse, Gier, Text]
const BODEN := {
	"merkur": {"himmel": "merkur_boden", "fakt": "Ohne Luft bleibt der Himmel schwarz, auch wenn die Sonne scheint."},
	"venus_wolken": {"himmel": "venus_wolken", "gelaende": "venus", "weich": true, "fakt": "Die Wolken bestehen aus Schwefelsäure. Tauch hinein, dann geht es weiter hinab.",
		"funde": [["ballonstadt", 1240.0, 520.0, 60.0, 1.0, 0.4, "Aphrodite, die schwebende Stadt"]]},
	"venus": {"himmel": "venus_boden", "gelaende": "venusboden", "fakt": "460 Grad, und die Luft drückt wie das Meer in 900 Metern Tiefe."},
	"erde": {"himmel": "erde_boden", "fakt": "Willkommen zu Hause. Such dir einen schönen Platz zum Landen."},
	"mond": {"himmel": "mond_boden", "fakt": "Ohne Wind bleiben die Fußspuren der Astronauten sehr lange erhalten.",
		"funde": [["landestufe", 1300.0, 900.0, 0.0, 1.6, 0.5, "Landestufe einer alten Mondmission"]]},
	"mars": {"himmel": "mars_boden", "fakt": "Der Staub ist voller Eisenoxid, also Rost. Darum ist hier alles rot.",
		"funde": [["rover", 700.0, 900.0, 0.0, 1.6, 0.8, "Ein Rover auf Spurensuche"]], "wo": Vector2(640, 1500)},
	"phobos": {"himmel": "phobos_boden", "fakt": "Phobos ist nur 27 Kilometer lang und kommt dem Mars langsam immer näher."},
	"ceres": {"himmel": "ceres_boden", "fakt": "Ceres ist so klein, dass ein Erwachsener hier nur gut zwei Kilo wiegen würde."},
	"jupiter": {"himmel": "jupiter_wolken", "weich": true, "fakt": "Unter dir liegen Tausende Kilometer Gas. Einen festen Boden gibt es nicht."},
	"io": {"himmel": "io_boden", "fakt": "Nirgendwo gibt es mehr aktive Vulkane als auf Io."},
	"europa": {"himmel": "europa_boden", "fakt": "Unter dem Eis von Europa liegt vermutlich ein tiefer Ozean."},
	"ganymed": {"himmel": "ganymed_boden", "fakt": "Ganymed ist der größte Mond im Sonnensystem, größer noch als der Merkur."},
	"saturn": {"himmel": "saturn_wolken", "weich": true, "fakt": "Saturn ist so leicht, dass er im Wasser schwimmen würde. Landen geht hier nicht."},
	"enceladus": {"himmel": "enceladus_boden", "fakt": "Aus den blauen Spalten schießt Wasser ins All. Du kannst hindurchfliegen.", "fontaenen": true},
	"titan": {"himmel": "titan_boden", "fakt": "Der einzige Mond mit dichter Luft. Im Jahr 2005 ist hier die Sonde Huygens gelandet."},
	"uranus": {"himmel": "uranus_wolken", "weich": true, "fakt": "Methan in der Luft färbt den Uranus blaugrün. Landen kann man hier nicht."},
	"neptun": {"himmel": "neptun_wolken", "weich": true, "fakt": "Tief unten regnet es vielleicht Diamanten. Einen festen Boden gibt es nicht."},
	"pluto": {"himmel": "pluto_boden", "fakt": "Minus 230 Grad. Die Sonne ist von hier aus nur ein sehr heller Stern."},
	"charon": {"himmel": "charon_boden", "fakt": "Charon und Pluto zeigen sich immer dieselbe Seite."},
}

const DAUER_WENDE := 1.7 # Danach kommt im Klang "warp" der Schlag.
const DAUER_SPRUNG := 0.9
const DAUER_REISE := 5.6
const DAUER_ANKUNFT := 1.5
## Hoehe ueber dem Gelaende-Nullpunkt, ab der es zurueck in den Weltraum geht.
const DECKE := 400.0
const EINFLUG := 270.0
## Weiter kommt man vom Hauptkoerper nicht weg, dahinter ist nur Leere.
const LEINE := 5600.0
const RINGDICKE := 26.0
const BILDER := {"erde": ["erde_orbit", "mond"], "saturn": ["saturn", "enceladus"]}

var phase := FLUG
var platz := "erde"
## Warpziel waehrend der Reise.
var ziel_id := ""
## Koerper am Ort: {name, ort, radius, km, ebenen, platt}
var koerper: Array[Dictionary] = []
## Unter welchem Koerper und auf welcher Ebene das Schiff gerade ist. -1 = im Weltraum.
var unter := 0
var ebene := -1
var besucht: Array[String] = []

var _t := 0.0
var _hin := Vector3.FORWARD
var _lage_von := Basis.IDENTITY
var _ab := Vector3.UP
var _kam_fest := Transform3D.IDENTITY
var _streckung := 1.0
var _striche: MultiMeshInstance3D
var _strich: ShaderMaterial
var _lauf := 0.0
var _blitz_schein: MeshInstance3D
var _angefragt := {}
var _vorrat := []
var _im_ring := false
var _tief_gesagt := false
var _seit_ankunft := 0.0
var _von := Vector3.ZERO
var _lande_ort := Vector3.ZERO
var _lande_lage := Basis.IDENTITY
var _lande_dauer := 1.0
var _fuss := 1.2
var _schau := Vector2(0.6, 0.22)
var _schau_a := 0.0
var _schau_ruht := 0.0
var _gehoert := false
var _gehoert_landung := false
var _start_hoch := 0.0
## Sehenswuerdigkeiten: [Knoten, x, z, Hoehe, Text, schon genannt]
var _funde: Array[Array] = []
var _saeulen: Array[MeshInstance3D] = []


func _init(keim := 0, stand_ := {}) -> void:
	super(keim, stand_)
	platz = stand_.get("ort", Spielstand.daten().get("frei_ort", "erde"))
	if not ORTE.has(platz):
		platz = "erde"


func _himmel_bauen() -> Himmel:
	return _himmel_fuer(platz)


func _himmel_fuer(id: String) -> Himmel:
	var h := Himmel.new(ORTE[id]["himmel"])
	h.fest = true
	# Hier kommt man auch an die Nachtseiten heran. Ganz schwarz saehe man nicht, dass dort etwas ist.
	for k in h.get_children():
		var m := (k as GeometryInstance3D).material_override as ShaderMaterial if k is GeometryInstance3D else null
		if m != null:
			m.set_shader_parameter("nacht", 0.11)
	return h


func _felder_bauen() -> Felder:
	return _felder_fuer(platz)


## Brocken gibt es nur, wo es sie wirklich gibt: im Guertel und in den Saturnringen.
func _felder_fuer(id: String) -> Felder:
	if id == "guertel":
		return Felder.new(_keim)
	if ORTE[id]["himmel"] == "saturn":
		return Felder.new(_keim, RINGDICKE)
	return Felder.new(_keim, 0.0, true)


func _schauplatz() -> void:
	im_vorspann = false
	vorspann_dauer = 0.0
	tempo = reise
	reparaturen = 99
	_fuss = maxf(0.8, -_rumpf.mesh.get_aabb().position.y + 0.1)
	_warp_bauen()
	_shader_vorwaermen()
	_ankommen(platz)
	_versetzen(ort, _gier, _nick)


func _warp_bauen() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 320
	for i in 320:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(z.randf(), pow(z.randf(), 0.7), z.randf(), z.randf()))
	_striche = MultiMeshInstance3D.new()
	_striche.multimesh = mm
	_strich = Himmel.material("warp")
	_striche.material_override = _strich
	_striche.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	_striche.visible = false
	add_child(_striche)
	_spaeter_dabei(_striche)
	_blitz_schein = Himmel._koerper(QuadMesh.new(), "schein", {"farbe": Color(0.65, 0.82, 1.0), "kern": 0.10}, Vector3.ZERO, self)
	_blitz_schein.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	_blitz_schein.visible = false
	_spaeter_dabei(_blitz_schein)


## Jeden Shader, der spaeter irgendwo vorkommt, schon beim Laden uebersetzen lassen.
func _shader_vorwaermen() -> void:
	for s: String in ["boden", "dom", "planet", "luft", "erde", "mond", "saturn", "saturnringe", "saturnringe_fern", "kartenring", "fontaene", "netz", "brocken", "milchstrasse", "sterne"]:
		var k := Himmel._koerper(QuadMesh.new(), s, {}, Vector3.ZERO, self)
		k.visible = false
		_spaeter_dabei(k)


# ---------------------------------------------------------------- Orte

## Stellt das Schiff an seinen Platz an diesem Ort. Himmel und Brocken stehen schon.
func _ankommen(id: String) -> void:
	platz = id
	ebene = -1
	gelaende = null
	boden_weich = false
	_koerper_lesen(id)
	var k := koerper[0]
	var zu: Vector3 = (k["ort"] as Vector3).normalized()
	var r: float = k["radius"]
	if ORTE[id]["himmel"] == "saturn" and r > 1000.0:
		ort = Vector3(0, 420, 260)
	elif r > 1000.0:
		ort = Vector3.ZERO
	else:
		# Kleine Koerper: naeher heran. Beim Enceladus steht dann der Saturn dahinter.
		if koerper.size() > 1:
			zu = (zu * 0.6 + ((koerper[1]["ort"] as Vector3) - (k["ort"] as Vector3)).normalized() * 0.5).normalized()
		ort = (k["ort"] as Vector3) - zu * (r * 3.0 + 160.0)
	# Der Planet liegt etwas neben der Flugrichtung, so verdeckt ihn das Schiff nicht.
	var rel: Vector3 = (k["ort"] as Vector3) - ort
	_gier = atan2(-rel.x, -rel.z) + 0.24
	_nick = clampf(asin(rel.normalized().y) + 0.10, -0.6, 0.6)
	_im_ring = true
	_brocken_im_ring()
	_vorladen(k["ebenen"][0])
	if ORTE[id]["himmel"] == "guertel":
		felder.frei_ort = k["ort"]
		felder.frei_radius = r + 90.0
	else:
		felder.frei_ort = ort
		felder.frei_radius = 60.0
	_seit_ankunft = 0.0
	if not id in besucht:
		besucht.append(id)
	if not automatik:
		Spielstand.daten()["frei_ort"] = id
		Spielstand.sichern()


func _koerper_lesen(id: String) -> void:
	koerper.clear()
	var art: String = ORTE[id]["himmel"]
	var o: Dictionary = Himmel.ORTE.get(art, {})
	for k: Array in ORTE[id]["koerper"]:
		var d := {"name": k[0], "km": k[2], "ebenen": k[3], "platt": 1.0}
		if art == "erde":
			d["ort"] = Himmel.ERDE.normalized() * Himmel.ERDE_WEIT if k[1] is String else Himmel.MOND.normalized() * 3000.0
			d["radius"] = 1650.0 if k[1] is String else 115.0
		elif art == "saturn":
			d["ort"] = Himmel.SATURN.normalized() * Himmel.SATURN_WEIT if k[1] is String else [Vector3(0.36, 0.20, -0.91).normalized() * 3000.0, Vector3(0.60, 0.42, -0.68).normalized() * 3400.0][k[1]]
			d["radius"] = Himmel.SATURN_RADIUS if k[1] is String else [150.0, 66.0][k[1]]
			if k[1] is String:
				d["platt"] = 0.902
		elif k[1] is String:
			d["ort"] = (o["hin"] as Vector3).normalized() * Himmel.ERDE_WEIT
			d["radius"] = o["radius"]
			d["platt"] = o.get("flach", 1.0)
		else:
			var m: Array = o["monde"][k[1]]
			d["ort"] = (m[2] as Vector3).normalized() * float(m[3])
			d["radius"] = m[1]
		koerper.append(d)


## Hoehe ueber der Oberflaeche eines Koerpers, in Spielmetern.
func _ueber(k: Dictionary, wo: Vector3) -> float:
	var r: Vector3 = wo - (k["ort"] as Vector3)
	r.y /= float(k["platt"])
	return r.length() - float(k["radius"])


## So nah heran beginnt der Sinkflug.
func _eintritt(k: Dictionary) -> float:
	return clampf(float(k["radius"]) * 0.14, 32.0, 200.0)


func naechster() -> int:
	var best := 0
	for i in koerper.size():
		if _ueber(koerper[i], ort) < _ueber(koerper[best], ort):
			best = i
	return best


func boden_id() -> String:
	return koerper[unter]["ebenen"][ebene] if ebene >= 0 else ""


func fester_boden() -> bool:
	return ebene >= 0 and not boden_weich


func _felder_tauschen(neu: Felder) -> void:
	felder.zerstoert.disconnect(_zerstoert)
	felder.queue_free()
	felder = neu
	add_child(felder)
	felder.zerstoert.connect(_zerstoert)
	ziel.clear()
	_schuesse.clear()


func _himmel_tauschen(neu: Himmel) -> void:
	himmel.queue_free()
	himmel = neu
	add_child(himmel)
	himmel.leuchten()


# ---------------------------------------------------------------- Vorab laden

## Laedt Bilder und Netze im Hintergrund, damit der Ortswechsel nicht haengt.
func _anfragen(pfade: Array[String]) -> void:
	for p in pfade:
		if not _angefragt.has(p) and not ResourceLoader.has_cached(p) and ResourceLoader.load_threaded_request(p) == OK:
			_angefragt[p] = true


func _abholen() -> void:
	_vorrat.clear()
	for p: String in _angefragt:
		_vorrat.append(ResourceLoader.load_threaded_get(p))
	_angefragt.clear()


func _vorladen(boden: String) -> void:
	var b: Dictionary = BODEN[boden]
	var g: String = b.get("gelaende", boden)
	var w: Dictionary = Gelaende.WERTE[g]
	var p: Array[String] = ["res://netze/gelaende_%s.res" % w.get("netz", g), "res://grafik/gelaende_%s.jpg" % w.get("bild", g)]
	_anfragen(p + _bilder(b["himmel"]))


func _bilder(art: String) -> Array[String]:
	var o: Dictionary = Himmel.ORTE.get(art, {})
	var p: Array[String] = []
	for n: String in BILDER.get(art, [o["karte"]] if o.has("karte") else []):
		p.append("res://grafik/%s.jpg" % n)
	for m: Array in o.get("monde", []):
		if m[0] != "oberflaeche":
			p.append("res://grafik/%s.jpg" % m[0])
	return p


# ---------------------------------------------------------------- Auswahl

## Was man gerade tun kann: [Kennung, Name, Zusatzzeile]
func wahl() -> Array[Array]:
	var w: Array[Array] = []
	if phase == GELANDET:
		w.append(["abheben", "Abheben", "Weiterfliegen über %s" % koerper[unter]["name"]])
	elif phase != FLUG or _wechsel >= 0.0:
		return w
	elif ebene >= 0:
		if fester_boden():
			w.append(["landen", "Landen", "Das Schiff sucht sich selbst einen ebenen Platz"])
		elif ebene + 1 < (koerper[unter]["ebenen"] as Array).size():
			w.append(["tiefer", "Hinab zum Boden", "Durch die Wolken hindurch"])
		w.append(["hinauf", "Zurück in den Weltraum", "Über %s" % koerper[unter]["name"]])
	else:
		for i in koerper.size():
			var fest: bool = not BODEN[koerper[i]["ebenen"][-1]].get("weich", false)
			w.append(["hinab:%d" % i, "Hinab:  %s" % koerper[i]["name"], "Fester Boden, Landen möglich" if fest else "Kein fester Boden, nur Flug über den Wolken"])
	for id in ZIELE:
		if id != platz:
			w.append(["warp:" + id, "Warp:  %s" % ORTE[id]["name"], "%s     %s" % [_entfernung(platz, id), ORTE[id]["art"]]])
	return w


## Aendert sich, sobald eine schon geoeffnete Auswahl nicht mehr passt.
func lage_kurz() -> String:
	return "%s %d %d %d %s" % [platz, unter, ebene, phase, _wechsel >= 0.0]


## Welcher Eintrag beim Oeffnen vorgewaehlt ist: im Weltraum das naechste Warpziel, sonst das Naheliegende.
func vorauswahl() -> int:
	var w := wahl()
	if ebene < 0 and phase == FLUG:
		var n := ZIELE[(ZIELE.find(platz) + 1) % ZIELE.size()]
		for i in w.size():
			if w[i][0] == "warp:" + n:
				return i
	return 0


## Kleinster Abstand der Bahnen, grob gerundet.
static func _entfernung(a: String, b: String) -> String:
	for p: Array in [[a, b], [b, a]]:
		if ORTE[p[0]].get("nahe", [""])[0] == p[1]:
			return ORTE[p[0]]["nahe"][1]
	var d := absf(float(ORTE[a]["bahn"]) - float(ORTE[b]["bahn"]))
	return "%d Mio. km" % roundi(d) if d < 1000.0 else "%s Mrd. km" % ("%.1f" % (d / 1000.0)).replace(".", ",")


func waehlen(id: String) -> void:
	var t := id.split(":")
	match t[0]:
		"landen": _landung_beginnen()
		"abheben": _start_beginnen()
		"hinauf": _wechseln(_hinauf)
		"tiefer": _hinab(unter, ebene + 1)
		"hinab": _hinab(int(t[1]), 0)
		"warp":
			ziel_id = t[1]
			if ebene >= 0:
				_wechseln(func() -> void:
					ebene = 0 # Auch von ganz unten geradewegs in den Weltraum.
					_hinauf()
					_warp_beginnen())
			else:
				_warp_beginnen()


# ---------------------------------------------------------------- Hinab und hinauf

func _hinab(i: int, tiefe: int) -> void:
	if _wechsel >= 0.0:
		return
	var k := koerper[i]
	if ebene < 0:
		_ab = (ort - (k["ort"] as Vector3)).normalized()
	_vorladen(k["ebenen"][tiefe])
	Klang.effekt("schub", 0.7)
	_wechseln(func() -> void: _unten_ankommen(i, tiefe))


func _unten_ankommen(i: int, tiefe: int) -> void:
	_abholen()
	unter = i
	ebene = tiefe
	var id := boden_id()
	var b: Dictionary = BODEN[id]
	_himmel_tauschen(Himmel.new(b["himmel"]))
	_felder_tauschen(Felder.new(_keim, 0.0, true))
	_im_ring = false
	_boden_weg()
	var g: String = b.get("gelaende", id)
	_gelaende_bauen(g)
	boden_weich = b.get("weich", false)
	var wo: Vector2 = b.get("wo", Vector2(1240, 1500))
	_versetzen(Vector3(wo.x, maxf(EINFLUG, gelaende.gipfel(wo.x, wo.y, 60.0) + 90.0), wo.y), 0.0, -0.16)
	phase = FLUG
	tempo = TEMPO * float(schiff["tempo"])
	_funde_bauen(b)
	_tief_gesagt = false
	if tiefe + 1 < (koerper[i]["ebenen"] as Array).size():
		_vorladen(koerper[i]["ebenen"][tiefe + 1])
	else:
		_anfragen(_bilder(ORTE[platz]["himmel"]))
	funk.emit("BORDCOMPUTER", b["fakt"])
	print("UNTEN %s" % id)


func _boden_weg() -> void:
	if gelaende != null:
		gelaende.queue_free()
		gelaende = null
	boden_weich = false
	for f in _funde:
		f[0].queue_free()
	_funde.clear()
	_saeulen.clear()


func _hinauf() -> void:
	_abholen()
	_boden_weg()
	var k := koerper[unter]
	if ebene > 0:
		# Aus der Tiefe erst wieder ueber die Wolken.
		_unten_ankommen(unter, ebene - 1)
		return
	ebene = -1
	_schau_a = 0.0
	Klang.triebwerk(1.0)
	_himmel_tauschen(_himmel_fuer(platz))
	_felder_tauschen(_felder_fuer(platz))
	_im_ring = true
	var r: float = k["radius"]
	var wo: Vector3 = (k["ort"] as Vector3) + _ab * (r + _eintritt(k) + maxf(r * 0.22, 60.0))
	# Blick schraeg ueber den Planeten hinweg zu seiner hellen Seite, dann sieht man, wo man gerade war.
	var quer := himmel.sonne - _ab * himmel.sonne.dot(_ab)
	quer = quer.normalized() if quer.length() > 0.1 else _ab.cross(Vector3.UP).normalized()
	var hin := (quer * 0.86 - _ab * 0.50).normalized()
	_versetzen(wo, atan2(-hin.x, -hin.z), clampf(asin(hin.y), -0.9, 0.9))
	phase = FLUG
	if ORTE[platz]["himmel"] == "guertel":
		felder.frei_ort = koerper[0]["ort"]
		felder.frei_radius = float(koerper[0]["radius"]) + 90.0
	else:
		felder.frei_ort = wo
		felder.frei_radius = 60.0
	_brocken_im_ring()
	_vorladen(k["ebenen"][0])
	print("OBEN %s" % platz)


func _funde_bauen(b: Dictionary) -> void:
	for f: Array in b.get("funde", []):
		var k := _netz(f[0], {"oberflaeche": load("res://grafik/oberflaeche.png"), "streulicht": 0.20}, self)
		k.scale = Vector3.ONE * float(f[4])
		k.rotation.y = f[5]
		_funde.append([k, f[1], f[2], f[3], f[6], false])
	if b.get("fontaenen", false):
		for i in 5:
			var z := 180.0 + i * 500.0
			var p := TAU * z / 2560.0
			var nr := i % 3
			var x := 427.0 + 853.0 * nr + 70.0 * sin(p + 1.3 * nr) + 34.0 * sin(p * 3.0 + 2.1 * nr) # Mitte der Spalte, wie in enceladus.gd
			var k := _netz("saeule", {"korn": load("res://grafik/oberflaeche.png"), "farbe": Color(0.60, 0.82, 1.0), "staerke": 1.2}, self, "fontaene")
			k.scale = Vector3(46.0, 330.0 + 60.0 * nr, 46.0)
			_funde.append([k, x, z, 0.0, "", true])


## Die Landschaft wiederholt sich, darum stehen die Funde immer am naechsten Abbild ihres Platzes.
func _funde_schritt() -> void:
	var bx := gelaende._nx * Gelaende.RASTER
	var bz := gelaende._nz * Gelaende.RASTER
	for f in _funde:
		var x: float = f[1] + bx * roundf((ort.x - f[1]) / bx)
		var z: float = f[2] + bz * roundf((ort.z - f[2]) / bz)
		var k: Node3D = f[0]
		k.position = Vector3(x, gelaende.hoehe(x, z) + f[3], z)
		k.visible = Vector2(x - ort.x, z - ort.z).length() < 1000.0
		if not f[5] and k.position.distance_to(ort) < 170.0:
			f[5] = true
			funk.emit("BORDCOMPUTER", "Entdeckt:  %s." % f[4])
			Klang.effekt("kristall")
	# Nach sehr langem Geradeausflug wuerden die Zahlen ungenau. Ein Sprung um ganze Landschaften faellt nicht auf.
	if absf(ort.x) > bx * 4.0 or absf(ort.z) > bz * 4.0:
		ort -= Vector3(bx * roundf(ort.x / bx), 0, bz * roundf(ort.z / bz))


# ---------------------------------------------------------------- Umgebung

func _umgebung(delta: float) -> float:
	if ebene >= 0:
		if phase != FLUG:
			if gelaende != null:
				gelaende.folgen(ort)
				_funde_schritt()
			return 0.0
		_funde_schritt()
		if _wechsel < 0.0:
			if ort.y > DECKE and -lage.z.y > -0.05:
				Klang.effekt("schub")
				_wechseln(_hinauf)
			elif boden_weich and ort.y < gelaende.hoehe(ort.x, ort.z) + 7.0:
				if ebene + 1 < (koerper[unter]["ebenen"] as Array).size():
					_hinab(unter, ebene + 1)
				elif not _tief_gesagt:
					_tief_gesagt = true
					funk.emit("BORDCOMPUTER", "Tiefer geht es nicht. Der Druck dort unten würde jedes Schiff zerquetschen.")
		return super(delta)
	if phase != FLUG:
		return 0.0
	_brocken_im_ring()
	for i in koerper.size():
		var k := koerper[i]
		var h := _ueber(k, ort)
		if h < _eintritt(k) and _wechsel < 0.0:
			_hinab(i, 0)
		# Waehrend das Bild dunkel wird, nicht in den Planeten hineinfliegen.
		var rand := _eintritt(k) * 0.35
		if h < rand:
			ort += (ort - (k["ort"] as Vector3)).normalized() * (rand - h)
	var mitte: Vector3 = _hauptkoerper()
	if ort.distance_to(mitte) > LEINE:
		ort = mitte + (ort - mitte).normalized() * LEINE
	return 0.0


func _hauptkoerper() -> Vector3:
	var g := 0
	for i in koerper.size():
		if koerper[i]["radius"] > koerper[g]["radius"]:
			g = i
	return koerper[g]["ort"]


## Eisbrocken schweben nur in den Ringen, nicht rund um den Saturn.
func _brocken_im_ring() -> void:
	if ORTE[platz]["himmel"] != "saturn" or felder.flach <= 0.0:
		return
	var weit := Vector2(ort.x - _hauptkoerper().x, ort.z - _hauptkoerper().z).length() / Himmel.SATURN_RADIUS
	var drin := absf(ort.y) < 330.0 and weit > 1.24 and weit < 2.27
	if drin == _im_ring:
		return
	_im_ring = drin
	felder.visible = drin
	if drin:
		felder.hoechstens = 60
		felder.neu_aufstellen(ort)
	else:
		felder.hoechstens = 0
		felder.neu_aufstellen(Vector3(1e6, 1e6, 1e6))


## Beruehrungen schaden nicht, hier geht es ums Erkunden.
func _zusammenstoss(_r: float) -> void:
	zusammenstoesse += 1
	_ruetteln = 0.8
	Klang.effekt("treffer", 1.0, -6.0)


func _schild_leer() -> void:
	schild = 1.0


# ---------------------------------------------------------------- Fliegen

func _lenken(delta: float) -> void:
	if phase == FLUG:
		super(delta)
		return
	_rate = _rate.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
	_roll = lerpf(_roll, 0.0, 1.0 - exp(-4.0 * delta))
	_kreis = 0.0


func _werte_nachfuehren(delta: float) -> void:
	# Im Weltraum sind die Wege weit: Je weiter weg vom naechsten Koerper, desto schneller fliegt das Schiff.
	var f := 1.0
	if ebene < 0 and not koerper.is_empty():
		f = 1.0 + 3.2 * smoothstep(120.0, 1500.0, _ueber(koerper[naechster()], ort))
		if _im_ring and ORTE[platz]["himmel"] == "saturn" and absf(ort.y) < 120.0 or ORTE[platz]["himmel"] == "guertel":
			f = minf(f, 1.5) # Zwischen Brocken braucht es Zeit zum Ausweichen.
	reise = TEMPO * float(schiff["tempo"]) * f
	renn = TEMPO_BOOST * float(schiff["tempo"]) * f
	super(delta)
	boost = 1.0
	schild = 1.0
	impuls = 1.0
	if phase != FLUG:
		tempo = 0.0


## Der Laser feuert hier nie von allein, nur mit RT am Controller.
func _schiessen(delta: float) -> void:
	_feuer = maxf(0.0, _feuer - delta)


func schuss_von_hand() -> void:
	if phase == FLUG:
		super()


func _automatik() -> void:
	var wohin: Variant = umweg
	eingabe = Vector2.ZERO
	boost_wunsch = false
	if wohin != null:
		var r: Vector3 = lage.inverse() * ((wohin as Vector3) - ort)
		eingabe = Vector2(clampf(r.x / maxf(-r.z, 1.0) * 6.0, -1.0, 1.0), 0.0) if absf(r.x) > absf(r.y) else Vector2(0.0, clampf(r.y / maxf(-r.z, 1.0) * 6.0, -1.0, 1.0))


func zielort() -> Variant:
	return null


# ---------------------------------------------------------------- Ablauf

func _ablauf(delta: float) -> void:
	_t += delta
	_seit_ankunft += delta
	if not _gehoert and _seit_ankunft > 1.2 and ebene < 0 and phase == FLUG:
		_gehoert = true
		funk.emit("BORDCOMPUTER", ORTE[platz]["fakt"])
	match phase:
		WENDE: _wende_schritt()
		SPRUNG: _sprung_schritt(delta)
		REISE: _reise_schritt(delta)
		ANKUNFT: _ankunft_schritt()
		LANDUNG: _landung_schritt()
		GELANDET: _gelandet_schritt(delta)
		START: _start_schritt(delta)
	if _wechsel >= 0.0:
		_wechsel_schritt(delta)


# ---------------------------------------------------------------- Warp

func _warp_beginnen() -> void:
	phase = WENDE
	_t = 0.0
	_lage_von = lage
	_hin = _freie_richtung()
	_anfragen(_bilder(ORTE[ziel_id]["himmel"]))
	Klang.effekt("warp")
	print("WARP %s" % ziel_id)


## Richtung, in der kein Planet im Weg steht, moeglichst nah an der jetzigen.
func _freie_richtung() -> Vector3:
	var gier := atan2(lage.z.x, lage.z.z)
	for w: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.5, -1.5, 2.1, -2.1, PI]:
		var r := Basis.from_euler(Vector3(0.06, gier + w, 0)) * Vector3.FORWARD
		var frei := true
		for k in koerper:
			var zu: Vector3 = (k["ort"] as Vector3) - ort
			var vor := zu.dot(r)
			if vor > 0.0 and (zu - r * vor).length() < float(k["radius"]) * 1.12:
				frei = false
		if frei:
			return r
	return Vector3.UP


func _wende_schritt() -> void:
	var a := smoothstep(0.0, 0.85, _t / DAUER_WENDE)
	var zu := Basis.looking_at(_hin, Vector3.UP if absf(_hin.y) < 0.95 else Vector3.RIGHT)
	lage = Basis(_lage_von.get_rotation_quaternion().slerp(zu.get_rotation_quaternion(), a))
	ort += -lage.z * reise * 0.12 * (1.0 - a) * 0.02
	if Einstellungen.cockpit:
		_striche_zeigen(_t / DAUER_WENDE * 6.0, smoothstep(0.55, 1.0, _t / DAUER_WENDE))
	if _t >= DAUER_WENDE:
		phase = SPRUNG
		_t = 0.0
		_von = ort
		_kam_fest = Transform3D(_kamera_lage, ort + _kamera_lage * Vector3(0, 2.15, _kamera_weit))
		_ruetteln = 0.7


## Das Schiff wird lang und schiesst davon, die Kamera bleibt zurueck. Weit vorn blitzt es auf.
func _sprung_schritt(delta: float) -> void:
	var a := clampf(_t / (DAUER_SPRUNG * 0.55), 0.0, 1.0)
	_streckung = 1.0 + 16.0 * a * a
	if Einstellungen.cockpit:
		_lauf += delta * 1500.0 * a
		_striche_zeigen(6.0 + 90.0 * a, 1.0)
	else:
		ort = _von - lage.z * 1500.0 * a * a * a
		var b := clampf((_t - DAUER_SPRUNG * 0.42) / (DAUER_SPRUNG * 0.58), 0.0, 1.0)
		_blitz_zeigen(_von - lage.z * 1500.0, 1300.0 * sin(PI * sqrt(b)))
	if _t >= DAUER_SPRUNG:
		phase = REISE
		_t = 0.0
		_streckung = 1.0
		_blitz_schein.visible = false
		himmel.visible = false
		felder.visible = false
		_staub_knoten.visible = false
		_versetzen(Vector3.ZERO, _gier_aus(lage), 0.0)


static func _gier_aus(b: Basis) -> float:
	return atan2(b.z.x, b.z.z)


func _reise_schritt(delta: float) -> void:
	var rest := DAUER_REISE - _t
	_lauf += delta * (1500.0 - 700.0 * smoothstep(0.8, 0.0, rest))
	_striche_zeigen(lerpf(12.0, 96.0, smoothstep(0.0, 0.7, _t)) * lerpf(0.25, 1.0, smoothstep(0.0, 0.7, rest)), 1.0)
	# Das Schiff schwebt ganz leicht, die Kamera folgt.
	lage = Basis.from_euler(Vector3(0.012 * sin(_t * 1.3), _gier + 0.02 * sin(_t * 0.9), 0.05 * sin(_t * 0.7)))
	if kopf != null:
		kopf.schleier(smoothstep(0.30, 0.05, rest))
	if _t >= DAUER_REISE:
		_am_ziel()


func _am_ziel() -> void:
	_abholen()
	_himmel_tauschen(_himmel_fuer(ziel_id))
	_felder_tauschen(_felder_fuer(ziel_id))
	_staub_knoten.visible = true
	_striche.visible = false
	_gehoert = false
	_ankommen(ziel_id)
	Klang.musik(ORTE[ziel_id]["musik"])
	Klang.effekt("ankunft")
	phase = ANKUNFT
	_t = 0.0
	_versetzen(ort, _gier, _nick)
	_von = ort
	_kam_fest = Transform3D(lage, ort + lage * Vector3(0, 2.15, _kamera_weit))
	_ruetteln = 0.8
	print("ANGEKOMMEN %s" % ziel_id)
	angekommen.emit(ziel_id)


## Das Schiff schiesst von hinten an der Kamera vorbei ins Bild und bremst.
func _ankunft_schritt() -> void:
	var a := clampf(_t / (DAUER_ANKUNFT * 0.7), 0.0, 1.0)
	var rest := pow(1.0 - a, 3.0)
	ort = _von + lage.z * (420.0 if Einstellungen.cockpit else 170.0) * rest
	_streckung = 1.0 + 10.0 * rest
	_blitz_zeigen(_von - lage.z * 600.0, 900.0 * sin(PI * clampf(_t / 0.55, 0.0, 1.0)))
	if kopf != null:
		kopf.schleier(1.0 - smoothstep(0.0, 0.22, _t))
	if _t >= DAUER_ANKUNFT:
		ort = _von
		_streckung = 1.0
		_blitz_schein.visible = false
		phase = FLUG
		tempo = 6.0


func _striche_zeigen(lang: float, staerke: float) -> void:
	_lauf = fmod(_lauf, 900.0)
	_striche.visible = true
	_striche.global_transform = Transform3D(Basis(Vector3.UP, _gier) if phase == REISE else lage, ort)
	_strich.set_shader_parameter("lauf", _lauf)
	_strich.set_shader_parameter("laenge", lang)
	_strich.set_shader_parameter("staerke", staerke)


func _blitz_zeigen(wo: Vector3, gross: float) -> void:
	_blitz_schein.visible = gross > 1.0
	_blitz_schein.position = wo
	_blitz_schein.scale = Vector3.ONE * maxf(gross, 0.1)


# ---------------------------------------------------------------- Landen und Starten

func _wasser(x: float, z: float) -> bool:
	return boden_id() == "erde" and gelaende.hoehe(x, z) < -59.6


## Wie uneben es rund um diese Stelle ist, in Metern.
func _uneben(x: float, z: float) -> float:
	var h := gelaende.hoehe(x, z)
	var u := 0.0
	for i in 8:
		var r := Vector2.from_angle(TAU * i / 8.0)
		u = maxf(u, absf(gelaende.hoehe(x + r.x * 6.0, z + r.y * 6.0) - h))
		u = maxf(u, absf(gelaende.hoehe(x + r.x * 14.0, z + r.y * 14.0) - h) * 0.4)
	return u


func _landung_beginnen() -> void:
	var b := _kurs_jetzt()
	var best := 1e9
	for weit: float in [90.0, 120.0, 150.0, 180.0, 215.0, 250.0, 300.0]:
		for quer: float in [0.0, -30.0, 30.0, -65.0, 65.0, -110.0, 110.0]:
			var p := ort + b * Vector3(quer, 0, -weit)
			if _wasser(p.x, p.z) or _wasser(p.x + 9.0, p.z) or _wasser(p.x - 9.0, p.z) or _wasser(p.x, p.z + 9.0) or _wasser(p.x, p.z - 9.0):
				continue
			var kosten := _uneben(p.x, p.z) + absf(quer) * 0.012 + absf(weit - 150.0) * 0.004
			if gelaende.im_schatten(p.x, p.z, himmel.sonne):
				kosten += 5.0
			for f in _funde:
				if (f[0] as Node3D).position.distance_to(Vector3(p.x, (f[0] as Node3D).position.y, p.z)) < 30.0:
					kosten += 50.0 # Nicht auf dem Rover landen.
			if kosten < best:
				best = kosten
				_lande_ort = p
	if best > 40.0:
		funk.emit("BORDCOMPUTER", "Hier ist kein Platz zum Landen. Flieg ein Stück weiter und versuch es noch einmal.")
		Klang.effekt("klick", 0.6)
		return
	var x := _lande_ort.x
	var z := _lande_ort.z
	var h := gelaende.hoehe(x, z)
	for i in 6:
		var r := Vector2.from_angle(TAU * i / 6.0) * 2.2
		h = maxf(h, gelaende.hoehe(x + r.x, z + r.y))
	_lande_ort.y = h + _fuss
	# Am Boden steht das Schiff so schraeg wie der Hang.
	var oben := gelaende.normale(x, z)
	var hin := (_lande_ort - ort)
	hin = (hin - oben * hin.dot(oben)).normalized()
	_lande_lage = Basis.looking_at(hin, oben)
	# Zuletzt steht die Kamera seitlich zur Sonne, dann ist das Schiff gut beleuchtet.
	_schau = Vector2(wrapf(atan2(himmel.sonne.x, himmel.sonne.z) + 0.7 - _gier_aus(_lande_lage), -PI, PI), 0.22)
	_von = ort
	_lage_von = lage
	_lande_dauer = clampf(ort.distance_to(_lande_ort) / 26.0, 6.5, 11.0)
	phase = LANDUNG
	_t = 0.0
	_gehoert_landung = false
	print("LANDUNG")


func _landung_schritt() -> void:
	var a := clampf(_t / _lande_dauer, 0.0, 1.0)
	var weg := 1.0 - pow(1.0 - clampf(a / 0.86, 0.0, 1.0), 2.4)
	var p := _von.lerp(_lande_ort, weg)
	# Erst bis dicht ueber den Platz gleiten, dann senkrecht aufsetzen.
	var schweben := _lande_ort.y + 15.0
	p.y = lerpf(_von.y, schweben, smoothstep(0.0, 0.74, a))
	p.y = maxf(p.y, gelaende.gipfel(p.x, p.z, 10.0) + 7.0 * (1.0 - smoothstep(0.70, 0.8, a)))
	p.y = lerpf(p.y, _lande_ort.y, smoothstep(0.76, 1.0, a))
	ort = p
	var hin := _lande_ort - _von
	var eben := Basis.from_euler(Vector3(0.10 * sin(PI * clampf(a / 0.8, 0.0, 1.0)), atan2(-hin.x, -hin.z), 0))
	var q := _lage_von.get_rotation_quaternion().slerp(eben.get_rotation_quaternion(), smoothstep(0.0, 0.30, a))
	lage = Basis(q.slerp(_lande_lage.get_rotation_quaternion(), smoothstep(0.80, 1.0, a)))
	_gier = _gier_aus(lage)
	if not _gehoert_landung and _lande_dauer - _t < 1.25:
		_gehoert_landung = true
		Klang.effekt("landung")
	if a > 0.80 and a < 0.99 and boden_id() != "europa" and fmod(_t, 0.12) < 0.035:
		_effekte.splittern(Vector3(ort.x, _lande_ort.y - _fuss + 0.3, ort.z) + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), 0.9, 2, zeit)
	_schau_a = smoothstep(0.45, 1.0, a)
	if a >= 1.0:
		phase = GELANDET
		_t = 0.0
		_ruetteln = 0.35
		_schau_ruht = 9.0
		Klang.triebwerk(0.0)
		meldung.emit("Gelandet:  %s" % koerper[unter]["name"], "gut")
		print("GELANDET %s" % boden_id())


## Am Boden dreht das Steuerkreuz den Blick rund ums Schiff. Ohne Taste wandert er langsam weiter.
func _gelandet_schritt(delta: float) -> void:
	ort = _lande_ort
	lage = _lande_lage
	_schau_a = 1.0
	if eingabe != Vector2.ZERO:
		_schau_ruht = 0.0
		_schau += Vector2(-eingabe.x * 1.1, eingabe.y * 0.6) * delta
		_schau.y = clampf(_schau.y, -0.12, 1.1)
	else:
		_schau_ruht += delta
		_schau.x += 0.07 * smoothstep(4.0, 7.0, _schau_ruht) * delta


func _start_beginnen() -> void:
	phase = START
	_t = 0.0
	_von = ort
	_lage_von = lage
	_schau.x = wrapf(_schau.x, -PI, PI)
	_start_hoch = maxf(34.0, gelaende.gipfel(ort.x, ort.z, 70.0) + 26.0 - ort.y)
	Klang.triebwerk(1.0)
	Klang.effekt("schub", 0.8)
	print("ABGEHOBEN %s" % boden_id())


func _start_schritt(delta: float) -> void:
	var dauer := 3.4
	var a := clampf(_t / dauer, 0.0, 1.0)
	var eben := Basis.from_euler(Vector3(0.10 * a, _gier_aus(_lage_von), 0))
	lage = Basis(_lage_von.get_rotation_quaternion().slerp(eben.get_rotation_quaternion(), smoothstep(0.0, 0.5, a)))
	ort.y = _von.y + _start_hoch * a * a * (3.0 - 2.0 * a)
	var vor := -lage.z * TEMPO * smoothstep(0.55, 1.0, a) * delta
	ort += Vector3(vor.x, 0, vor.z)
	_schau_a = 1.0 - smoothstep(0.35, 1.0, a)
	if a < 0.25 and fmod(_t, 0.12) < 0.035:
		_effekte.splittern(_von + Vector3(randf_range(-2, 2), -_fuss + 0.3, randf_range(-2, 2)), 0.9, 2, zeit)
	if a >= 1.0:
		phase = FLUG
		_schau_a = 0.0
		_nick = 0.10
		_gier = _gier_aus(lage)
		tempo = TEMPO


# ---------------------------------------------------------------- Bild

func _cockpit_erlaubt() -> bool:
	return not phase in [LANDUNG, GELANDET, START]


func _kamera_schau(blick: Transform3D) -> Transform3D:
	if not Einstellungen.cockpit and phase in [SPRUNG, ANKUNFT]:
		return _kam_fest
	if _schau_a <= 0.0 or not phase in [LANDUNG, GELANDET, START]:
		return blick
	# Beim Landen und Starten schwenkt der Blick im Bogen um das Schiff herum, nie hindurch.
	var r := Basis.from_euler(Vector3(-_schau.y, _gier + _schau.x * _schau_a, 0))
	var wo := ort + Vector3.UP * 1.2 + r * Vector3(0, 0, 13.5)
	if gelaende != null:
		wo.y = maxf(wo.y, gelaende.hoehe(wo.x, wo.z) + 1.3)
	var schau := Transform3D(Basis.looking_at((ort + Vector3.UP * 1.6 - wo).normalized()), wo)
	return ueberblenden(blick, schau, smoothstep(0.0, 0.4, _schau_a))


func _darstellen(delta: float) -> void:
	super(delta)
	if _streckung != 1.0:
		_schiff.basis = _schiff.basis * Basis.from_scale(Vector3(1.0 - 0.02 * minf(_streckung, 12.0), 1.0 - 0.02 * minf(_streckung, 12.0), _streckung))
	var glut := 1.0
	match phase:
		WENDE: glut = 1.0 + 1.5 * (_t / DAUER_WENDE)
		REISE: glut = 1.8 + 0.15 * sin(zeit * 31.0)
		GELANDET: glut = 0.0
		LANDUNG: glut = 1.0 - 0.6 * smoothstep(0.5, 1.0, _t / _lande_dauer)
		START: glut = 1.4
	if glut != 1.0:
		for f in _flammen:
			f.scale = Vector3.ONE * maxf(2.4 * glut * float(schiff["flamme"]), 0.001)
		(_rumpf.material_override as ShaderMaterial).set_shader_parameter("glut", 0.25 + glut)


func _marken(delta: float, blick: Transform3D) -> void:
	super(delta, blick)
	_rahmen.visible = false # Hier wird nichts gejagt.
	if phase != FLUG:
		_kreuz.visible = false


# ---------------------------------------------------------------- Anzeige

func begruessung() -> Array:
	return [["", "FREIER FLUG"], ["", "OK kurz: Warp, Sinkflug und Landen"], ["", "OK halten: Boost"]] if not Eingabe.controller else [["", "FREIER FLUG"], ["", "A kurz: Warp, Sinkflug und Landen"], ["", "LT: Boost   LB: Ansicht"]]


func ortsname() -> String:
	if phase == REISE:
		return "Kurs:  %s" % ORTE[ziel_id]["name"]
	return koerper[unter]["name"] if ebene >= 0 else ORTE[platz]["name"]


func auftrag() -> String:
	if _wechsel >= 0.0:
		return ""
	match phase:
		LANDUNG: return "Landeanflug"
		GELANDET: return "Steuerkreuz: umsehen     OK: abheben oder Warp" if not Eingabe.controller else "Stick: umsehen     A: abheben oder Warp"
		FLUG:
			var t := "A" if Eingabe.controller else "OK"
			return "%s: Landen oder Warp" % t if fester_boden() else "%s: Warp" % t
	return ""


func anzeige() -> Array[String]:
	if phase == REISE:
		return ["Warp 9", ""]
	if phase != FLUG or _wechsel >= 0.0:
		return ["", ""]
	if ebene >= 0:
		var h := maxf(ort.y - gelaende.hoehe(ort.x, ort.z), 0.0)
		return ["Höhe  %d m" % (snappedi(roundi(h), 10) if h > 20.0 else snappedi(roundi(h), 5)), ""]
	var k := koerper[naechster()]
	return ["%s km" % _rund(maxf(_ueber(k, ort), 0.0) / float(k["radius"]) * float(k["km"])), "über %s" % k["name"] if koerper.size() > 1 else ""]


## Zwei gueltige Stellen und Tausenderpunkte. So aendert sich die Anzeige nicht in jedem Bild.
static func _rund(km: float) -> String:
	var n := roundi(km)
	var stufe := 1
	while n / stufe >= 100:
		stufe *= 10
	var t := str(snappedi(n, stufe))
	return t if t.length() < 4 else t.left(-3) + "." + t.right(3)


func notiz() -> String:
	return "Freier Flug, zuletzt %s%s, besucht %s" % [platz, "" if ebene < 0 else "/" + boden_id(), "/".join(PackedStringArray(besucht))]

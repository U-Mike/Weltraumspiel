class_name Erkundung
extends Missionsflug
## Freier Flug durch das ganze Sonnensystem, ohne Aufgaben: mit Warp von Ort zu Ort, um Planeten und Monde herum,
## hinab auf den Boden oder in die Wolken. Gelandet wird nur, wo es festen Boden gibt.
##
## Alle anderen Planeten sind von ueberall zu sehen, dort wo sie heute wirklich stehen (sonnensystem.gd, wegweiser.gd).
## Ein Ort (ORTE) ist ein Stueck Weltraum mit einem oder mehreren Koerpern. Zu jedem Koerper gehoeren die Ebenen darunter (BODEN).

## Das Schiff ist nach einem Warpflug angekommen.
signal angekommen(id: String)

## HUEPFER: kurzer Warp zwischen zwei Koerpern desselben Himmels, zum Beispiel vom Saturn zum Enceladus.
enum { FLUG, WENDE, SPRUNG, REISE, ANKUNFT, LANDUNG, GELANDET, START, HUEPFER }

## Alle Warpziele von der Sonne nach aussen.
const ZIELE: Array[String] = ["merkur", "venus", "erde", "mond", "mars", "guertel", "jupiter", "saturn", "enceladus", "uranus", "neptun", "pluto"]
## koerper: [Name, welcher ("haupt" oder Nummer des Monds im Himmel), echter Radius in km, Ebenen von oben nach unten]
const ORTE := {
	"merkur": {"name": "Merkur", "himmel": "merkur", "musik": "glut", "art": "Fester Boden, Landen möglich",
		"koerper": [["Merkur", "haupt", 2440.0, ["merkur"]]], "fakt": "Am Tag 430 Grad heiß, in der Nacht minus 180. Kein Planet ist näher an der Sonne."},
	"venus": {"name": "Venus", "himmel": "venus", "musik": "glut", "art": "Dichte Wolken, darunter fester Boden",
		"koerper": [["Venus", "haupt", 6052.0, ["venus_wolken", "venus"]]], "fakt": "Die Venus dreht sich so langsam, dass ihr Tag länger dauert als ihr Jahr."},
	"erde": {"name": "Erde", "himmel": "erde", "musik": "orbit", "art": "Fester Boden, Landen möglich",
		"koerper": [["Erde", "haupt", 6371.0, ["erde"]], ["Mond", 0, 1737.0, ["mond"]]], "fakt": "Unser Zuhause. Der einzige Ort, von dem wir wissen, dass es dort Leben gibt."},
	"mond": {"name": "Mond", "himmel": "mond", "musik": "mond", "art": "Fester Boden, Landen möglich",
		"koerper": [["Mond", "haupt", 1737.0, ["mond"]]], "fakt": "Der einzige fremde Boden, auf dem schon Menschen standen."},
	"mars": {"name": "Mars", "himmel": "mars", "musik": "mars", "art": "Fester Boden, Landen möglich",
		"koerper": [["Mars", "haupt", 3390.0, ["mars"]], ["Phobos", 0, 11.0, ["phobos"]]], "fakt": "Hier steht Olympus Mons, ein Vulkan, mehr als doppelt so hoch wie der Mount Everest."},
	"guertel": {"name": "Asteroidengürtel", "himmel": "guertel", "musik": "saturn", "art": "Zwergplanet Ceres, Landen möglich",
		"koerper": [["Ceres", 0, 470.0, ["ceres"]]], "fakt": "Ceres ist der größte Körper im Gürtel. In Wirklichkeit liegen die Asteroiden viel weiter auseinander."},
	"jupiter": {"name": "Jupiter", "himmel": "jupiter", "musik": "jupiter", "art": "Gasriese ohne Boden, Landen nur auf den Monden",
		"koerper": [["Jupiter", "haupt", 69911.0, ["jupiter"]], ["Io", 0, 1822.0, ["io"]], ["Europa", 1, 1561.0, ["europa"]], ["Ganymed", 2, 2634.0, ["ganymed"]]],
		"fakt": "Jupiter ist schwerer als alle anderen Planeten zusammen."},
	"saturn": {"name": "Saturn", "himmel": "saturn", "musik": "saturn", "art": "Gasriese ohne Boden, Landen nur auf den Monden",
		"koerper": [["Saturn", "haupt", 58232.0, ["saturn"]], ["Enceladus", 0, 252.0, ["enceladus"]], ["Titan", 1, 2575.0, ["titan"]]],
		"fakt": "Die Ringe sind riesig, aber fast überall nur ungefähr zehn Meter dick."},
	"enceladus": {"name": "Enceladus", "himmel": "saturn", "musik": "eis", "art": "Eismond des Saturn, Landen möglich",
		"koerper": [["Enceladus", 0, 252.0, ["enceladus"]], ["Saturn", "haupt", 58232.0, ["saturn"]], ["Titan", 1, 2575.0, ["titan"]]],
		"fakt": "Unter dem Eis dieses kleinen Monds liegt ein Ozean aus Salzwasser."},
	"uranus": {"name": "Uranus", "himmel": "uranus", "musik": "eis", "art": "Eisriese ohne festen Boden",
		"koerper": [["Uranus", "haupt", 25362.0, ["uranus"]]], "fakt": "Der Uranus ist umgekippt und rollt auf der Seite um die Sonne."},
	"neptun": {"name": "Neptun", "himmel": "neptun", "musik": "neptun", "art": "Eisriese ohne festen Boden",
		"koerper": [["Neptun", "haupt", 24622.0, ["neptun"]]], "fakt": "Hier wehen die schnellsten Winde aller Planeten: rund 2000 Kilometer pro Stunde."},
	"pluto": {"name": "Pluto", "himmel": "pluto", "musik": "pluto", "art": "Fester Boden, Landen möglich",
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

## Der ganze Warp samt Wende und Ankunft: so lang mindestens und hoechstens, dazwischen je nach echter Entfernung.
const WARP_KURZ := 5.0
const WARP_LANG := 15.0
## Weiter als das (in Kilometern) sind zwei Ziele nie voneinander entfernt: 66-mal so weit wie die Erde von der Sonne.
const WARP_WEIT := 66.0 * Sonnensystem.AE
const DAUER_WENDE := 1.7 # Danach kommt im Klang "warp" der Schlag.
const DAUER_SPRUNG := 1.1
const DAUER_ANKUNFT := 2.6
## So nah muss ein Planet am Fadenkreuz sein, damit OK sofort dorthin fliegt (Grad).
const ANVISIERT := 6.5
## Das Tempo stellt der Nutzer selbst ein. Die Zahl ist gestaucht: 100.000 km/h sind so schnell wie frueher der Boost,
## sonst waere man allein von der Ankunft bis zum Planeten mehrere Minuten unterwegs.
const KMH_MAX := 100000
const KMH_ANFANG := 35000
const ZU := {"merkur": "zum Merkur", "venus": "zur Venus", "erde": "zur Erde", "mond": "zum Mond", "mars": "zum Mars", "guertel": "zu Ceres", "jupiter": "zum Jupiter",
	"saturn": "zum Saturn", "enceladus": "zum Enceladus", "uranus": "zum Uranus", "neptun": "zum Neptun", "pluto": "zum Pluto"}
## Wechsel zwischen Weltraum und Boden: dunkel nach so vielen Sekunden, wieder hell ab, fertig
const DUNKEL := 0.55
const HELL := 0.75
const WIEDER_DA := 1.35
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
var system := Sonnensystem.new()
var wegweiser: Wegweiser
var _anvisiert := ""
## Eingestelltes Tempo, 0 bis KMH_MAX
var kmh := KMH_ANFANG
## Mehrere Ziele dicht beieinander, zum Beispiel die inneren Planeten von Neptun aus. Dann fragt OK lieber nach.
var _mehrere := false
var _streckung := 1.0
var _striche: MultiMeshInstance3D
var _strich: ShaderMaterial
var _lauf := 0.0
var _blitz_schein: MeshInstance3D
## Was laedt, was da ist und welche Boeden noch aufgebaut werden. Alles bleibt da, damit kein Wechsel haengt.
var _angefragt := {}
var _vorrat := {}
var _zu_bauen: Array[String] = []
var _himmel_lager := {}
var _felder_lager := {}
var _boden_lager := {}
var _aufwaermen_boden: Array[Node3D] = []
## Auf diesen Boden wartet der Wechsel im Dunkeln.
var _warten_auf := ""
var _gewartet := 0.0
## Warp: Dauer von Wende und Reise, Bogen um einen Planeten herum, Lage in Flugrichtung, Ziel am selben Ort
var _dauer_wende := DAUER_WENDE
var _dauer_reise := 1.0
var _bogen := {}
var _fahrt := Basis.IDENTITY
var _fahrt_von := Quaternion.IDENTITY
var _fahrt_bis := Quaternion.IDENTITY
var _ziel_knoten: Node3D
var _ziel_abstand := 0.0
var _winkel := 0.0024
var _tempo_von := 0.0
var _klang_in := -1.0
var _ende := {}
var _abstand_von := 1.0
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


func _init(keim := 0, stand_ := {}) -> void:
	super(keim, stand_)
	platz = stand_.get("ort", Spielstand.daten().get("frei_ort", "erde"))
	if not ORTE.has(platz):
		platz = "erde"


func _himmel_bauen() -> Himmel:
	return _himmel_neu(ORTE[platz]["himmel"], platz)


## Jeder Himmel wird nur einmal gebaut und danach nur noch aus- und eingeblendet. id = Ort im Weltraum, leer = Himmel ueber dem Boden.
func _himmel_neu(art: String, id := "") -> Himmel:
	if not _himmel_lager.has(art):
		var h := Himmel.new(art)
		_himmel_lager[art] = h
		if id != "":
			h.festmachen(system.lage(id, h.sonne) * Sonnensystem.sterne())
			# Hier kommt man auch an die Nachtseiten heran. Ganz schwarz saehe man nicht, dass dort etwas ist.
			for k in h.get_children():
				var m := (k as GeometryInstance3D).material_override as ShaderMaterial if k is GeometryInstance3D else null
				if m != null:
					m.set_shader_parameter("nacht", 0.11)
		if himmel != null:
			h.visible = false
			add_child(h)
			himmel.leuchten() # Ein neuer Himmel stellt sonst schon sein eigenes Licht ein.
	return _himmel_lager[art]


func _himmel_fuer(id: String) -> Himmel:
	return _himmel_neu(ORTE[id]["himmel"], id)


func _felder_bauen() -> Felder:
	return _felder_fuer(platz)


## Brocken gibt es nur, wo es sie wirklich gibt: im Guertel und in den Saturnringen.
func _felder_fuer(id: String) -> Felder:
	return _felder_neu("guertel" if id == "guertel" else ("ringe" if ORTE[id]["himmel"] == "saturn" else "leer"))


func _felder_neu(art: String) -> Felder:
	if not _felder_lager.has(art):
		var f := Felder.new(_keim, RINGDICKE if art == "ringe" else 0.0, art == "leer")
		_felder_lager[art] = f
		if felder != null:
			f.visible = false
			add_child(f)
	return _felder_lager[art]


func _schauplatz() -> void:
	im_vorspann = false
	vorspann_dauer = 0.0
	tempo = reise
	reparaturen = 99
	_fuss = maxf(0.8, -_rumpf.mesh.get_aabb().position.y + 0.1)
	wegweiser = Wegweiser.new()
	add_child(wegweiser)
	_warp_bauen()
	_shader_vorwaermen()
	# Hinter dem schwarzen Startbild: die Bilder aller Planeten (zusammen nur rund 14 MB) und die Boeden dieses Orts.
	for id: String in ORTE:
		_sofort(_bilder(ORTE[id]["himmel"]))
	_ankommen(platz)
	_ort_vorladen(platz)
	while not _zu_bauen.is_empty():
		_sofort(_pfade(_zu_bauen[0]))
		_bauen_schritt()
	for k in _aufwaermen_boden:
		_spaeter_dabei(k)
	_aufwaermen_boden.clear()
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

## Wo das Schiff an diesem Ort ankommt: {ort, gier, nick, hin}. hin zeigt genau auf den Hauptkoerper.
func _ankunftslage(id: String, liste: Array[Dictionary]) -> Dictionary:
	var k := liste[0]
	var zu: Vector3 = (k["ort"] as Vector3).normalized()
	var r: float = k["radius"]
	var wo := Vector3.ZERO
	if ORTE[id]["himmel"] == "saturn" and r > 1000.0:
		wo = Vector3(0, 420, 260)
	elif r <= 1000.0:
		# Kleine Koerper: naeher heran. Beim Enceladus steht dann der Saturn dahinter.
		if liste.size() > 1:
			zu = (zu * 0.6 + ((liste[1]["ort"] as Vector3) - (k["ort"] as Vector3)).normalized() * 0.5).normalized()
		wo = (k["ort"] as Vector3) - zu * (r * 3.0 + 160.0)
	# Der Planet liegt etwas neben der Flugrichtung, so verdeckt ihn das Schiff nicht.
	var rel: Vector3 = (k["ort"] as Vector3) - wo
	return {"ort": wo, "gier": atan2(-rel.x, -rel.z) + 0.24, "nick": clampf(asin(rel.normalized().y) + 0.10, -0.6, 0.6), "hin": rel.normalized()}


## Stellt das Schiff an seinen Platz an diesem Ort. Himmel und Brocken stehen schon.
func _ankommen(id: String) -> void:
	platz = id
	ebene = -1
	gelaende = null
	boden_weich = false
	koerper = _koerper_lesen(id)
	var k := koerper[0]
	var r: float = k["radius"]
	var l := _ankunftslage(id, koerper)
	ort = l["ort"]
	_gier = l["gier"]
	_nick = l["nick"]
	wegweiser.aufstellen(id, system, himmel, koerper)
	_im_ring = true
	_brocken_im_ring()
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


func _koerper_lesen(id: String) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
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
		liste.append(d)
	return liste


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
	if neu != felder:
		felder.zerstoert.disconnect(_zerstoert)
		felder.visible = false
		felder = neu
		felder.zerstoert.connect(_zerstoert)
	felder.visible = true
	felder.position = Vector3.ZERO
	for i in Felder.STUECKE:
		felder.stuecke[i][3] = 0.0
	if felder.orte.size() > 0:
		felder.hoechstens = 60
		felder.neu_aufstellen(ort)
	ziel.clear()
	_schuesse.clear()


func _himmel_tauschen(neu: Himmel) -> void:
	himmel.visible = false
	himmel = neu
	himmel.visible = true
	himmel.leuchten()


# ---------------------------------------------------------------- Vorab laden

## Laedt Bilder und Netze im Hintergrund, damit der Ortswechsel nicht haengt.
func _anfragen(pfade: Array[String]) -> void:
	for p in pfade:
		if not _angefragt.has(p) and not _vorrat.has(p) and ResourceLoader.load_threaded_request(p) == OK:
			_angefragt[p] = true


## Holt fertig Geladenes ab, ohne je darauf zu warten.
func _abholen() -> void:
	for p: String in _angefragt.keys():
		if ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_vorrat[p] = ResourceLoader.load_threaded_get(p)
			_angefragt.erase(p)


func _sofort(pfade: Array[String]) -> void:
	for p in pfade:
		if not _vorrat.has(p):
			_vorrat[p] = ResourceLoader.load_threaded_get(p) if _angefragt.has(p) else load(p)
			_angefragt.erase(p)


## Alle Bilder und Netze eines Bodens.
func _pfade(boden: String) -> Array[String]:
	var b: Dictionary = BODEN[boden]
	var g: String = b.get("gelaende", boden)
	var w: Dictionary = Gelaende.WERTE[g]
	var p: Array[String] = ["res://netze/gelaende_%s.res" % w.get("netz", g), "res://grafik/gelaende_%s.jpg" % w.get("bild", g)]
	for f: Array in b.get("funde", []):
		p.append("res://netze/%s.res" % f[0])
	return p + _bilder(b["himmel"])


## Alle Boeden, die man an diesem Ort erreichen kann.
func _ort_vorladen(id: String) -> void:
	for k: Array in ORTE[id]["koerper"]:
		for b: String in k[3]:
			if not _boden_lager.has(b) and not b in _zu_bauen:
				_zu_bauen.append(b)
				_anfragen(_pfade(b))


## Baut hoechstens einen Boden je Bild auf. Er bleibt unsichtbar, bis das Schiff dort ankommt.
func _bauen_schritt() -> void:
	for k in _aufwaermen_boden:
		k.visible = false
	_aufwaermen_boden.clear()
	if _zu_bauen.is_empty():
		return
	var id := _zu_bauen[0]
	for p in _pfade(id):
		if not _vorrat.has(p):
			return
	_zu_bauen.pop_front()
	var b: Dictionary = BODEN[id]
	var g: String = b.get("gelaende", id)
	var netz := Gelaende.new(g, Gelaende.WERTE.get(g, {}))
	add_child(netz)
	var wo: Vector2 = b.get("wo", Vector2(1240, 1500))
	netz.folgen(Vector3(wo.x, 0, wo.y))
	var h := _himmel_neu(b["himmel"])
	var liste := _funde_bauen(b)
	netz.visible = false
	for f in liste:
		f[0].visible = false
	_boden_lager[id] = {"gelaende": netz, "himmel": h, "funde": liste}
	_aufwaermen_boden.append(netz)
	_aufwaermen_boden.append(h)
	for f in liste:
		_aufwaermen_boden.append(f[0])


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
			w.append(["warp:" + id, "Warp:  %s" % ORTE[id]["name"], "%s     %s" % [system.weit(platz, id), ORTE[id]["art"]]])
	return w


## Aendert sich, sobald eine schon geoeffnete Auswahl nicht mehr passt.
func lage_kurz() -> String:
	return "%s %d %d %d %s" % [platz, unter, ebene, phase, _wechsel >= 0.0]


## Welcher Eintrag beim Oeffnen vorgewaehlt ist: was vor der Nase liegt, sonst das naechste Warpziel oder das Naheliegende.
func vorauswahl() -> int:
	var w := wahl()
	if ebene < 0 and phase == FLUG:
		var n := "warp:" + ZIELE[(ZIELE.find(platz) + 1) % ZIELE.size()]
		if _anvisiert != "":
			n = "warp:" + _anvisiert
		else:
			var k := _davor()
			if k >= 0 and _ueber(koerper[k], ort) < 1200.0:
				n = "hinab:%d" % k
		for i in w.size():
			if w[i][0] == n:
				return i
	return 0


## Der Koerper dieses Orts, auf den die Nase zeigt, oder -1.
func _davor() -> int:
	var best := -1
	for i in koerper.size():
		var zu: Vector3 = (koerper[i]["ort"] as Vector3) - ort
		var w := (-lage.z).angle_to(zu) - asin(clampf(float(koerper[i]["radius"]) / zu.length(), 0.0, 1.0))
		if w < deg_to_rad(4.0) and (best < 0 or zu.length() < ort.distance_to(koerper[best]["ort"])):
			best = i
	return best


## Ziel, auf das die Nase gerade zeigt, oder leer. OK fliegt dann sofort los.
func anvisiert() -> String:
	return _anvisiert if phase == FLUG and ebene < 0 and _wechsel < 0.0 and not _mehrere else ""


func _ziel_suchen() -> void:
	var vorn := -lage.z
	var neu := ""
	if phase == FLUG and ebene < 0 and _wechsel < 0.0:
		var best := deg_to_rad(ANVISIERT)
		for n: String in wegweiser.richtungen:
			var w := vorn.angle_to(wegweiser.richtungen[n])
			if n == _anvisiert:
				w -= deg_to_rad(1.0) # Nicht staendig zwischen zwei Nachbarn wechseln.
			if w < best and _im_weg(ort, wegweiser.richtungen[n], 1e9) < 0:
				best = w
				neu = n
		for i in koerper.size():
			var id := (koerper[i]["name"] as String).to_lower()
			if not id in ZIELE or id == platz or _ueber(koerper[i], ort) < 700.0:
				continue
			var zu: Vector3 = (koerper[i]["ort"] as Vector3) - ort
			var w := vorn.angle_to(zu) - asin(clampf(float(koerper[i]["radius"]) / zu.length(), 0.0, 1.0))
			if w < best and _im_weg(ort, zu.normalized(), zu.length(), i) < 0:
				best = w
				neu = id
	_anvisiert = neu
	_mehrere = false
	if wegweiser.richtungen.has(neu):
		for n: String in wegweiser.richtungen:
			if n != neu and (wegweiser.richtungen[n] as Vector3).angle_to(wegweiser.richtungen[neu]) < deg_to_rad(2.5):
				_mehrere = true
	wegweiser.markieren(_schild_von(ziel_id) if phase in [WENDE, SPRUNG, REISE] else neu)


## Welcher Koerper in dieser Richtung den Weg versperrt: der groesste, oder -1.
func _im_weg(von: Vector3, hin: Vector3, weit: float, ausser := -1, platz_ := 1.0) -> int:
	var best := -1
	for i in koerper.size():
		if i == ausser:
			continue
		var zu: Vector3 = (koerper[i]["ort"] as Vector3) - von
		var vor := zu.dot(hin)
		if vor > 0.0 and vor < weit and (zu - hin * vor).length() < float(koerper[i]["radius"]) * platz_ and (best < 0 or koerper[i]["radius"] > koerper[best]["radius"]):
			best = i
	return best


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
	_warten_auf = k["ebenen"][tiefe]
	Klang.effekt("schub", 0.7)
	_wechseln(func() -> void: _unten_ankommen(i, tiefe))


## Bild wird dunkel, der Schauplatz wechselt, Bild wird wieder hell. Anders als in den Missionen zittert dabei nichts, und
## gewartet wird nur im Dunkeln.
func _wechsel_schritt(delta: float) -> void:
	var vorher := _wechsel
	_wechsel += delta
	if vorher < DUNKEL and _wechsel >= DUNKEL:
		if _warten_auf != "" and not _boden_lager.has(_warten_auf):
			_gewartet += delta
			_wechsel = DUNKEL - 0.0001
			if _gewartet > 4.0:
				_sofort(_pfade(_warten_auf))
			if kopf != null:
				kopf.schleier(1.0)
			return
		_warten_auf = ""
		_gewartet = 0.0
		_wechsel_tun.call()
	if kopf != null:
		kopf.schleier(smoothstep(0.0, DUNKEL - 0.03, _wechsel) if _wechsel < DUNKEL else 1.0 - smoothstep(HELL, WIEDER_DA, _wechsel))
	if _wechsel >= WIEDER_DA:
		_wechsel = -1.0


func _unten_ankommen(i: int, tiefe: int) -> void:
	_boden_weg()
	unter = i
	ebene = tiefe
	var id := boden_id()
	var b: Dictionary = BODEN[id]
	var l: Dictionary = _boden_lager[id]
	wegweiser.ferne(0.0)
	_himmel_tauschen(l["himmel"])
	_felder_tauschen(_felder_neu("leer"))
	_im_ring = false
	gelaende = l["gelaende"]
	gelaende.visible = true
	_funde = l["funde"]
	boden_weich = b.get("weich", false)
	var wo: Vector2 = b.get("wo", Vector2(1240, 1500))
	_versetzen(Vector3(wo.x, maxf(EINFLUG, gelaende.gipfel(wo.x, wo.y, 60.0) + 90.0), wo.y), 0.0, -0.16)
	phase = FLUG
	tempo = TEMPO_BOOST * float(schiff["tempo"]) * kmh / KMH_MAX
	_tief_gesagt = false
	funk.emit("BORDCOMPUTER", b["fakt"])
	print("UNTEN %s" % id)


func _boden_weg() -> void:
	if gelaende != null:
		gelaende.visible = false
		gelaende = null
	boden_weich = false
	for f in _funde:
		f[0].visible = false
	_funde = []


func _hinauf() -> void:
	var k := koerper[unter]
	if ebene > 0:
		# Aus der Tiefe erst wieder ueber die Wolken.
		_unten_ankommen(unter, ebene - 1)
		return
	_boden_weg()
	ebene = -1
	_schau_a = 0.0
	Klang.triebwerk(ton())
	_himmel_tauschen(_himmel_fuer(platz))
	wegweiser.ferne(1.0)
	_im_ring = true
	var r: float = k["radius"]
	var wo: Vector3 = (k["ort"] as Vector3) + _ab * (r + _eintritt(k) + maxf(r * 0.22, 60.0))
	# Blick schraeg ueber den Planeten hinweg zu seiner hellen Seite, dann sieht man, wo man gerade war.
	var quer := himmel.sonne - _ab * himmel.sonne.dot(_ab)
	quer = quer.normalized() if quer.length() > 0.1 else _ab.cross(Vector3.UP).normalized()
	var hin := (quer * 0.86 - _ab * 0.50).normalized()
	_versetzen(wo, atan2(-hin.x, -hin.z), clampf(asin(hin.y), -0.9, 0.9))
	_felder_tauschen(_felder_fuer(platz))
	phase = FLUG
	if ORTE[platz]["himmel"] == "guertel":
		felder.frei_ort = koerper[0]["ort"]
		felder.frei_radius = float(koerper[0]["radius"]) + 90.0
	else:
		felder.frei_ort = wo
		felder.frei_radius = 60.0
	_brocken_im_ring()
	print("OBEN %s" % platz)


func _funde_bauen(b: Dictionary) -> Array[Array]:
	var liste: Array[Array] = []
	for f: Array in b.get("funde", []):
		var k := _netz(f[0], {"oberflaeche": load("res://grafik/oberflaeche.png"), "streulicht": 0.20}, self)
		k.scale = Vector3.ONE * float(f[4])
		k.rotation.y = f[5]
		liste.append([k, f[1], f[2], f[3], f[6], false])
	if b.get("fontaenen", false):
		for i in 5:
			var z := 180.0 + i * 500.0
			var p := TAU * z / 2560.0
			var nr := i % 3
			var x := 427.0 + 853.0 * nr + 70.0 * sin(p + 1.3 * nr) + 34.0 * sin(p * 3.0 + 2.1 * nr) # Mitte der Spalte, wie in enceladus.gd
			var k := _netz("saeule", {"korn": load("res://grafik/oberflaeche.png"), "farbe": Color(0.60, 0.82, 1.0), "staerke": 1.2}, self, "fontaene")
			k.scale = Vector3(46.0, 330.0 + 60.0 * nr, 46.0)
			liste.append([k, x, z, 0.0, "", true])
	return liste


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
		# Waehrend das Bild dunkel wird, nicht in den Planeten hineinfliegen, sondern sanft langsamer werden.
		var rand := _eintritt(k) * 0.35
		if _wechsel >= 0.0 and h < _eintritt(k):
			tempo = minf(tempo, maxf((h - rand) * 2.5, 3.0))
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
	renn = TEMPO_BOOST * float(schiff["tempo"]) * f
	reise = renn * kmh / KMH_MAX
	super(delta)
	if kmh == 0 and not boost_aktiv() and tempo < 0.05:
		tempo = 0.0
	boost = 1.0
	schild = 1.0
	impuls = 1.0
	if phase != FLUG:
		tempo = 0.0


## Eine Stufe schneller (1) oder langsamer (-1). Unter 10.000 km/h sind die Stufen feiner. false: es geht nicht weiter.
func tempo_stufe(r: int) -> bool:
	var stufe := 1000 if kmh < 10000 or (kmh == 10000 and r < 0) else 5000
	var neu := clampi(kmh + r * stufe, 0, KMH_MAX)
	if neu == kmh:
		return false
	kmh = neu
	if phase == FLUG and not boost_aktiv():
		Klang.triebwerk(ton())
	return true


func tempo_text() -> String:
	var t := str(kmh)
	return (t if kmh < 1000 else t.left(-3) + "." + t.right(3)) + " km/h"


func ton() -> float:
	return 0.35 + 1.75 * kmh / KMH_MAX


func _antrieb() -> float:
	return tempo / renn * 1.5 - 0.5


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
	_abholen()
	_bauen_schritt()
	if _klang_in >= 0.0:
		_klang_in -= delta
		if _klang_in < 0.0:
			Klang.effekt("warp")
	if not _gehoert and _seit_ankunft > 1.2 and ebene < 0 and phase == FLUG:
		_gehoert = true
		funk.emit("BORDCOMPUTER", ORTE[platz]["fakt"])
	match phase:
		WENDE: _wende_schritt(delta)
		SPRUNG: _sprung_schritt(delta)
		REISE: _reise_schritt(delta)
		ANKUNFT: _ankunft_schritt(delta)
		HUEPFER: _huepfer_schritt(delta)
		LANDUNG: _landung_schritt()
		GELANDET: _gelandet_schritt(delta)
		START: _start_schritt(delta)
	if _wechsel >= 0.0:
		_wechsel_schritt(delta)
	_ziel_suchen()


# ---------------------------------------------------------------- Warp

## Wie lange der ganze Warp dauert, in Sekunden. Die Wurzel sorgt dafuer, dass auch nahe Ziele sich deutlich unterscheiden.
func warpdauer(a: String, b: String) -> float:
	return lerpf(WARP_KURZ, WARP_LANG, minf(sqrt(system.km(a, b) / WARP_WEIT), 1.0))


func _warp_beginnen() -> void:
	phase = WENDE
	_t = 0.0
	_lage_von = lage
	_tempo_von = tempo
	_ort_vorladen(ziel_id)
	var liste := _koerper_lesen(ziel_id)
	_ende = _ankunftslage(ziel_id, liste)
	var hier := _koerper_nr(ziel_id)
	var huepfen: bool = ORTE[ziel_id]["himmel"] == ORTE[platz]["himmel"]
	_bogen = _bogen_suchen(hier, huepfen)
	_hin = _bogen["hin"]
	_dauer_wende = DAUER_WENDE + 1.6 * minf(float(_bogen["laenge"]) / 1800.0, 1.0)
	_klang_in = _dauer_wende - DAUER_WENDE
	var ganz := warpdauer(platz, ziel_id)
	if huepfen:
		_dauer_reise = maxf(ganz - _dauer_wende, 2.6)
	else:
		_dauer_reise = maxf(ganz - _dauer_wende - DAUER_SPRUNG - DAUER_ANKUNFT, 0.5)
	_ziel_knoten = null
	_winkel = wegweiser.winkel(_schild_von(ziel_id))
	if hier >= 0 and not huepfen:
		_ziel_knoten = himmel.knoten_bei(koerper[hier]["ort"])
		_ziel_abstand = (_bogen["ort"] as Vector3).distance_to(koerper[hier]["ort"])
		_winkel = asin(clampf(float(koerper[hier]["radius"]) / _ziel_abstand, 0.0, 1.0))
	wegweiser.markieren(_schild_von(ziel_id))
	print("WARP %s  %s  %.1f s" % [ziel_id, system.weit(platz, ziel_id), ganz])


## Mond und Enceladus haben von weitem keinen eigenen Punkt, sie stehen dort, wo ihr Planet steht.
func _schild_von(id: String) -> String:
	return id if wegweiser.richtungen.has(id) else str({"mond": "erde", "enceladus": "saturn"}.get(id, id))


## Nummer des Warpziels, falls es an diesem Ort schon als Koerper am Himmel steht, sonst -1.
func _koerper_nr(id: String) -> int:
	for i in koerper.size():
		if (koerper[i]["name"] as String).to_lower() == id:
			return i
	return -1


## Steht ein Planet im Weg, fliegt das Schiff erst im Bogen um ihn herum, bis das Ziel frei vor ihm liegt.
func _bogen_suchen(hier: int, huepfen: bool) -> Dictionary:
	var ziel_von := func(p: Vector3) -> Vector3:
		if huepfen:
			return (_ende["ort"] as Vector3) - p
		return (koerper[hier]["ort"] as Vector3) - p if hier >= 0 else (wegweiser.richtungen[_schild_von(ziel_id)] as Vector3) * 1e6
	var zu: Vector3 = ziel_von.call(ort)
	var nr := _im_weg(ort, zu.normalized(), zu.length(), -1 if huepfen else hier, 1.12)
	var erg := {"laenge": 0.0, "ort": ort, "hin": zu.normalized()}
	if nr < 0:
		return erg
	var mitte: Vector3 = koerper[nr]["ort"]
	var r: float = koerper[nr]["radius"]
	var p := ort - mitte
	var achse := p.cross(zu)
	achse = achse.normalized() if achse.length() > 1.0 else p.cross(Vector3.UP if absf(p.normalized().y) < 0.9 else Vector3.RIGHT).normalized()
	var weit := maxf(p.length(), r * 1.3)
	for i in range(1, 60):
		var w := PI * i / 60.0
		var wo := mitte + p.normalized().rotated(achse, w) * weit
		zu = ziel_von.call(wo)
		erg = {"laenge": w * weit, "ort": wo, "hin": zu.normalized(), "mitte": mitte, "achse": achse, "winkel": w, "von": p, "weit": weit}
		if _im_weg(wo, zu.normalized(), zu.length(), -1 if huepfen else hier, 1.12) < 0:
			break
	return erg


func _wende_schritt(delta: float) -> void:
	var a := clampf(_t / _dauer_wende, 0.0, 1.0)
	_fahrt = _blick(_hin)
	var zu := _fahrt.get_rotation_quaternion()
	if _bogen["laenge"] > 0.0:
		var e := smoothstep(0.0, 1.0, a)
		var von: Vector3 = _bogen["von"]
		var p := von.normalized().rotated(_bogen["achse"], (_bogen["winkel"] as float) * e)
		ort = (_bogen["mitte"] as Vector3) + p * lerpf(von.length(), _bogen["weit"], smoothstep(0.0, 0.5, a))
		var laengs := _blick((_bogen["achse"] as Vector3).cross(p)).get_rotation_quaternion()
		zu = laengs.slerp(zu, smoothstep(0.45, 0.95, a))
	else:
		# Das Schiff fliegt weiter und wird vor dem Sprung etwas langsamer.
		ort += -lage.z * lerpf(_tempo_von, 14.0, smoothstep(0.0, 1.0, a)) * delta
	lage = Basis(_lage_von.get_rotation_quaternion().slerp(zu, smoothstep(0.0, 0.5 if _bogen["laenge"] > 0.0 else 0.85, a)))
	if a >= 1.0:
		_von = ort
		_t = 0.0
		lage = _fahrt
		phase = HUEPFER if ORTE[ziel_id]["himmel"] == ORTE[platz]["himmel"] else SPRUNG
		Klang.triebwerk(2.6)


static func _blick(hin: Vector3) -> Basis:
	return Basis.looking_at(hin, Vector3.UP if absf(hin.normalized().y) < 0.97 else Vector3.RIGHT)


## Das Bild vor dem Schiff wird zum Warpbild: Dieselben Sterne ziehen sich zu Strichen, die Planeten daneben fliegen vorbei,
## nur das Ziel bleibt genau in der Mitte stehen.
func _sprung_schritt(delta: float) -> void:
	var a := clampf(_t / DAUER_SPRUNG, 0.0, 1.0)
	ort = _von + _hin * 40.0 * (exp(6.5 * a) - 1.0)
	if _ziel_knoten != null:
		_ziel_knoten.position = ort + _hin * _ziel_abstand
	himmel.warp(_hin, 0.75 * a * a, 0.45 * a * a * a, 1.0, 1.0 - 0.75 * smoothstep(0.2, 1.0, a))
	_lauf += delta * 1500.0 * a
	_striche_zeigen(4.0 + 92.0 * a * a, smoothstep(0.3, 1.0, a))
	wegweiser.ferne(1.0)
	if a > 0.12:
		wegweiser.nur(_schild_von(ziel_id))
	_blitz_zeigen(ort + _hin * 6000.0, 2600.0 * sin(PI * clampf(a / 0.45, 0.0, 1.0)))
	_streckung = 1.0 + 2.0 * sin(PI * a)
	_kamera_weit = 11.0 + 7.0 * sin(PI * smoothstep(0.0, 1.0, a))
	if a >= 1.0:
		phase = REISE
		_t = 0.0
		_streckung = 1.0
		_blitz_schein.visible = false
		himmel.koerper_zeigen(false, _ziel_knoten)
		felder.visible = false
		_staub_knoten.visible = false
		_von = Vector3.ZERO
		ort = Vector3.ZERO
		_reise_schritt(0.0) # Sonst stuenden Ziel und Striche ein Bild lang noch am alten Platz.


func _reise_schritt(delta: float) -> void:
	_lauf += delta * 1500.0
	_striche_zeigen(96.0, 1.0)
	# Die echten Sterne sind bald alle vorbeigezogen, dann bleiben nur die Striche.
	var weg := clampf(_t / 0.7, 0.0, 1.0)
	himmel.warp(_hin, 0.75, 0.45 + 0.8 * weg, 1.0 - weg, 0.25 * (1.0 - weg))
	himmel.ferne_zeigen(weg < 1.0, weg < 0.5)
	if _ziel_knoten != null:
		_ziel_knoten.position = ort + _hin * _ziel_abstand
	wegweiser.wachsen(_schild_von(ziel_id), 1.0 + 0.5 * clampf(_t / _dauer_reise, 0.0, 1.0))
	# Das Schiff schwebt ganz leicht, die Kamera folgt.
	lage = _fahrt * Basis.from_euler(Vector3(0.012 * sin(_t * 1.3), 0.016 * sin(_t * 0.9), 0.05 * sin(_t * 0.7)))
	var neu := _himmel_fuer(ziel_id) if weg >= 1.0 or _dauer_reise < 1.0 else null
	if _t >= _dauer_reise and neu != null:
		_umsteigen(neu)


## Mitten in den Strichen wechselt unbemerkt der Himmel. Das Ziel steht dabei in derselben Richtung und ist genauso gross wie vorher.
func _umsteigen(neu: Himmel) -> void:
	# Den alten Himmel wieder in Ordnung bringen, vielleicht kommt das Schiff zurueck.
	himmel.koerper_zeigen(true)
	himmel.ferne_zeigen(true, true)
	himmel.warp(_hin, 0.0, 0.0, 1.0, 1.0)
	if _ziel_knoten != null:
		_ziel_knoten.position = koerper[_koerper_nr(ziel_id)]["ort"]
		_ziel_knoten = null
	var alt := _fahrt.transposed() * himmel.sonne
	_himmel_tauschen(neu)
	_felder_tauschen(_felder_fuer(ziel_id))
	_gehoert = false
	_ankommen(ziel_id)
	# Zuerst steht die Sonne genauso zum Schiff wie eben noch. So bleiben Licht und Mondsichel gleich, erst danach fliegt das
	# Schiff auf die schoene Seite herum.
	_fahrt_bis = _blick(_ende["hin"]).get_rotation_quaternion()
	var dort := Basis(_fahrt_bis) * alt
	_fahrt_von = (Quaternion(dort, neu.sonne) if dort.dot(neu.sonne) > -0.999 else Quaternion(Vector3.UP, PI)) * _fahrt_bis
	var dreh := Basis(_fahrt_von) * _fahrt.transposed()
	_fahrt = Basis(_fahrt_von)
	lage = dreh * lage
	_kamera_lage = dreh * _kamera_lage
	_abstand_von = float(koerper[0]["radius"]) / tan(_winkel)
	wegweiser.ferne(0.0)
	Klang.musik(ORTE[ziel_id]["musik"])
	Klang.effekt("ankunft")
	phase = ANKUNFT
	_t = 0.0
	_ankunft_schritt(0.0)
	print("ANGEKOMMEN %s" % ziel_id)
	angekommen.emit(ziel_id)


## Aus dem Punkt wird der Planet. Die Striche werden wieder zu Sternen.
func _ankunft_schritt(delta: float) -> void:
	var a := clampf(_t / DAUER_ANKUNFT, 0.0, 1.0)
	var davor := _fahrt
	_fahrt = Basis(_fahrt_von.slerp(_fahrt_bis, smoothstep(0.0, 0.62, a)))
	_kamera_lage = _fahrt * davor.transposed() * _kamera_lage
	_hin = -_fahrt.z
	var mitte: Vector3 = koerper[0]["ort"]
	var nah := mitte.distance_to(_ende["ort"])
	var e := 1.0 - pow(1.0 - a, 2.3)
	var d := exp(lerpf(log(maxf(_abstand_von, nah)), log(nah), e))
	himmel.ziehen(ort, mitte - _hin * d, minf(1.0, 6000.0 / d))
	himmel.ferne_zeigen(a > 0.34, a > 0.34)
	himmel.warp(_hin, 0.75 * (1.0 - smoothstep(0.34, 0.80, a)), 0.0, smoothstep(0.34, 0.65, a), smoothstep(0.40, 0.85, a))
	himmel.sonnenfleck.scale = Vector3.ONE * 2600.0 * maxf(smoothstep(0.34, 0.75, a), 0.01) * _sonne_gross()
	_lauf += delta * lerpf(1500.0, 200.0, smoothstep(0.0, 0.6, a))
	_striche_zeigen(lerpf(96.0, 3.0, smoothstep(0.1, 0.72, a)), 1.0 - smoothstep(0.30, 0.72, a), float(koerper[0]["radius"]) / d * 1.05)
	_striche.visible = a < 0.72
	wegweiser.ferne(smoothstep(0.6, 1.0, a))
	if felder.orte.size() > 0:
		felder.position = _hin * 2200.0 * pow(1.0 - a, 2.0)
	# Zuletzt dreht das Schiff etwas zur Seite, damit es den Planeten nicht verdeckt.
	var ende := Basis.from_euler(Vector3(_ende["nick"], _ende["gier"], 0))
	lage = Basis(_fahrt.get_rotation_quaternion().slerp(ende.get_rotation_quaternion(), smoothstep(0.35, 1.0, a)))
	if a >= 1.0:
		_warp_fertig()


func _sonne_gross() -> float:
	return (Himmel.ORTE.get(himmel.art, {}) as Dictionary).get("gross", 1.0)


func _warp_fertig() -> void:
	himmel.transform = Transform3D.IDENTITY
	himmel.ferne_zeigen(true, true)
	himmel.warp(_hin, 0.0, 0.0, 1.0, 1.0)
	himmel.sonnenfleck.scale = Vector3.ONE * 2600.0 * _sonne_gross()
	felder.position = Vector3.ZERO
	_striche.visible = false
	_staub_knoten.visible = true
	wegweiser.ferne(1.0)
	_gier = _ende["gier"]
	_nick = _ende["nick"]
	_kreis = 0.0
	phase = FLUG
	tempo = 14.0
	_seit_ankunft = 0.0
	Klang.triebwerk(ton())


## Saturn und Enceladus stehen am selben Himmel. Dort fliegt das Schiff wirklich hinueber, nur sehr schnell.
func _huepfer_schritt(delta: float) -> void:
	var a := clampf(_t / _dauer_reise, 0.0, 1.0)
	var nach: Vector3 = _ende["ort"]
	ort = _von.lerp(nach, a * a * a * (a * (a * 6.0 - 15.0) + 10.0))
	var schwung := sin(PI * a)
	_lauf += delta * 1500.0 * schwung
	_striche_zeigen(4.0 + 50.0 * schwung, 0.8 * smoothstep(0.1, 0.5, schwung))
	himmel.warp(_hin, 0.25 * schwung * schwung, 0.0, 1.0, 1.0)
	wegweiser.ferne(1.0 - smoothstep(0.1, 0.4, schwung))
	var ende := Basis.from_euler(Vector3(_ende["nick"], _ende["gier"], 0))
	lage = Basis(_fahrt.get_rotation_quaternion().slerp(ende.get_rotation_quaternion(), smoothstep(0.6, 1.0, a)))
	if a >= 1.0:
		_ankommen(ziel_id)
		_felder_tauschen(felder)
		_im_ring = true
		_brocken_im_ring()
		_gehoert = false
		_warp_fertig()
		Klang.musik(ORTE[ziel_id]["musik"])
		print("ANGEKOMMEN %s" % ziel_id)
		angekommen.emit(ziel_id)


static func _gier_aus(b: Basis) -> float:
	return atan2(b.z.x, b.z.z)


func _striche_zeigen(lang: float, staerke: float, scheibe := 0.0) -> void:
	_lauf = fmod(_lauf, 900.0)
	_striche.visible = true
	_striche.global_transform = Transform3D(_fahrt, ort)
	_strich.set_shader_parameter("lauf", _lauf)
	_strich.set_shader_parameter("laenge", lang)
	_strich.set_shader_parameter("staerke", staerke)
	_strich.set_shader_parameter("scheibe", tan(_winkel) * 1.05 if phase in [SPRUNG, REISE] else scheibe)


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
	Klang.triebwerk(ton())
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
		WENDE: glut = 1.0 + 1.5 * (_t / _dauer_wende)
		SPRUNG, HUEPFER: glut = 2.5
		REISE: glut = 1.8 + 0.15 * sin(zeit * 31.0)
		GELANDET: glut = 0.0
		LANDUNG: glut = 1.0 - 0.6 * smoothstep(0.5, 1.0, _t / _lande_dauer)
		START: glut = 1.4
	if phase == FLUG:
		# Bei wenig Tempo sind auch die Flammen klein.
		for f in _flammen:
			f.scale *= lerpf(0.25, 1.0, clampf(tempo / renn * 3.0, 0.0, 1.0))
	if glut != 1.0:
		for f in _flammen:
			f.scale = Vector3.ONE * maxf(2.4 * glut * float(schiff["flamme"]), 0.001)
		(_rumpf.material_override as ShaderMaterial).set_shader_parameter("glut", 0.25 + glut)


func _marken(delta: float, blick: Transform3D) -> void:
	super(delta, blick)
	wegweiser.folgen(blick.origin, smoothstep(0.0, 0.6, _seit_ankunft) if phase in [FLUG, WENDE] and ebene < 0 else 0.0, ORTE[ziel_id]["name"] if phase == WENDE else (ORTE[_anvisiert]["name"] if _anvisiert != "" else ""))
	_rahmen.visible = false # Hier wird nichts gejagt.
	if phase != FLUG:
		_kreuz.visible = false


# ---------------------------------------------------------------- Anzeige

func begruessung() -> Array:
	var t := "A" if Eingabe.controller else "OK"
	return [["", "FREIER FLUG"], ["", "Auf einen Namen zufliegen, dann %s: Warp" % t], ["", "Sonst %s kurz: Ziel wählen" % t], ["", "OK halten: Tempo einstellen" if not Eingabe.controller else "Gas-Stick: Tempo   LT: Vollgas   LB: Ansicht"]]


func ortsname() -> String:
	if phase in [WENDE, SPRUNG, REISE, HUEPFER]:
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
			if ebene >= 0:
				return "%s: Landen oder Warp" % t if fester_boden() else "%s: Warp" % t
			return "%s: Warp %s" % [t, ZU[_anvisiert]] if anvisiert() != "" else "%s: Ziel wählen" % t
	return ""


func anzeige() -> Array[String]:
	if phase in [SPRUNG, REISE, HUEPFER]:
		return ["Warp 9", system.weit(platz, ziel_id)]
	if phase != FLUG or _wechsel >= 0.0:
		return ["", ""]
	if ebene >= 0:
		var h := maxf(ort.y - gelaende.hoehe(ort.x, ort.z), 0.0)
		return ["Höhe  %d m" % (snappedi(roundi(h), 10) if h > 20.0 else snappedi(roundi(h), 5)), ""]
	if _anvisiert != "":
		return [system.weit(platz, _anvisiert), "bis %s" % ORTE[_anvisiert]["name"]]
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

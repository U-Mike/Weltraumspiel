class_name Umlaufkarte
extends Control
## Bildschirm "Umlaufbahnen": was um diesen Planeten oder Stern kreist, von schraeg oben, mit eigener schneller Zeit.
## Alle Koerper stehen dort, wo sie an diesem Tag wirklich stehen (mondbahn.gd, sonnensystem.gd), und alle Umlaufzeiten haben zueinander
## das echte Verhaeltnis. Die Uhr des Flugs laeuft davon unabhaengig weiter.

const MITTE := Vector2(960, 500)
## So weit reicht die aeusserste Bahn zur Seite, und so weit hoechstens nach oben und unten.
const BREIT := 850.0
const HOCH := 425.0
## Reihenfolge in grafik/kugeln.webp, siehe werkzeuge/kugeln_backen.py
const KARTEN: Array[String] = ["merkur", "venus", "erde", "mars", "jupiter", "saturn", "uranus", "neptun", "pluto", "mond", "phobos", "deimos", "io", "europa", "ganymed", "kallisto", "enceladus", "titan", "rhea",
	"miranda", "ariel", "umbriel", "titania", "oberon", "triton", "charon", "fremd_fels", "fremd_wueste", "fremd_glut", "fremd_meer", "fremd_eis", "fremd_gas"]
const DUNST := {"erde": Color(0.30, 0.55, 1.0), "venus": Color(1.0, 0.85, 0.55), "mars": Color(0.5, 0.3, 0.2), "jupiter": Color(0.55, 0.42, 0.32), "saturn": Color(0.6, 0.5, 0.35), "uranus": Color(0.5, 0.85, 0.95),
	"neptun": Color(0.35, 0.55, 1.0), "titan": Color(0.9, 0.5, 0.2)}
const DUNKEL := {"uranus": 0.85, "mond": 0.85, "phobos": 0.8, "charon": 0.8}
## Radius unserer Planeten im Bild. Nur die Reihenfolge ist echt, sonst waere ausser Jupiter nichts zu sehen.
const GROESSE := {"merkur": 12.0, "venus": 16.0, "erde": 17.0, "mars": 14.0, "guertel": 9.0, "jupiter": 34.0, "saturn": 28.0, "uranus": 22.0, "neptun": 22.0, "pluto": 11.0, "halley": 8.0, "encke": 8.0, "tschuri": 8.0}
## Sekunden im Weltall je Sekunde am Bildschirm
const STUFEN: Array[float] = [1.0, 60.0, 600.0, 1800.0, 3600.0, 7200.0, 10800.0, 21600.0, 43200.0, 86400.0, 172800.0, 432000.0, 864000.0, 1728000.0, 4320000.0, 8640000.0, 15778800.0, 31557600.0, 63115200.0,
	157788000.0, 315576000.0, 631152000.0]
const STUFENNAMEN: Array[String] = ["Echtzeit", "1 Minute", "10 Minuten", "30 Minuten", "1 Stunde", "2 Stunden", "3 Stunden", "6 Stunden", "12 Stunden", "1 Tag", "2 Tage", "5 Tage", "10 Tage", "20 Tage", "50 Tage",
	"100 Tage", "ein halbes Jahr", "1 Jahr", "2 Jahre", "5 Jahre", "10 Jahre", "20 Jahre"]
## So stark werden sehr verschiedene Abstaende angeglichen, 1 = gar nicht. Sonst laegen alle inneren Planeten auf der Sonne.
const GESTAUCHT := 0.36
const PUNKTE := 128
## So viele Punkte der Bahn leuchten hinter jedem Koerper nach.
const SPUR := 18
## Schneller als so oft in der Sekunde dreht sich keine Kugel, sonst flimmerte sie nur.
const DREHUNGEN := 0.5

## "monde" oder "stern"
var ansicht := ""
## Je Koerper: id, name, tage (Umlauf), weit (km), r (Bildpunkte), knoten, linie (Punkte der Bahn), flach (dieselben in ihrer Ebene), a, b (Achsen dieser Ebene), nr (Punkt, den er gerade passiert), ort
var ziele: Array[Dictionary] = []
var gewaehlt := 0
var tag := 0.0
var stufe := 0
var hoechste := 0
## Blick: um die Achse gedreht, von oben, naeher heran
var dreh := 0.0
var hoehe := deg_to_rad(30.0)
var zoom := 1.0
var _flug: Erkundung
var _mitte := ""
var _titel := ""
var _hinweis := ""
## Dreht die echten Richtungen so, dass die Bahnen liegen und die Sonne von links vorn scheint.
var _liegend := Basis.IDENTITY
var _sonne := Vector3.ZERO
var _gestaucht := false
var _mass := 1.0
var _sicht := Basis.IDENTITY
var _mittelpunkt := {}
var _faktor := 1.0
var _linien := Control.new()
var _spuren := Control.new()
var _vorn := Control.new()
var _namen := Control.new()
var _schrift := Control.new()
var _text_stand := ""
var _karten: Texture2D
var _mond_tag := 0.0


## Was es an diesem Ort zu sehen gibt: erst die Monde des Planeten, dann alles um den Stern
static func moeglich(flug: Erkundung) -> Array[String]:
	var l: Array[String] = []
	if not flug.fern and Himmel.MONDE.has(Erkundung.orts_werte(flug.platz)["himmel"]):
		l.append("monde")
	if flug.system.stern == "sonne" or not flug.system.ziele.is_empty():
		l.append("stern")
	return l


func fuellen(flug: Erkundung, ansicht_: String) -> void:
	_flug = flug
	ansicht = ansicht_
	tag = flug._uhr if ansicht == "monde" or flug.system.stern == "sonne" else flug.system.tag
	_karten = load("res://grafik/kugeln.webp")
	size = Vector2(1920, 1080)
	clip_contents = true
	for z: Array in [[_linien, 1], [_spuren, 1], [_vorn, 62], [_namen, 130], [_schrift, 131]]:
		z[0].size = size
		z[0].z_index = z[1]
		add_child(z[0])
	_linien.draw.connect(_linien_malen.bind(false))
	_vorn.draw.connect(_linien_malen.bind(true))
	_spuren.draw.connect(_spuren_malen)
	_namen.draw.connect(_namen_malen)
	_schrift.draw.connect(_text_malen)
	if ansicht == "monde":
		_monde_sammeln()
	elif flug.system.stern == "sonne":
		_planeten_sammeln()
	else:
		_fremde_sammeln()
	ziele.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["weit"] < y["weit"])
	gewaehlt = maxi(ziele.find_custom(func(z: Dictionary) -> bool: return z["id"] == flug.platz), 0)
	_bahnen_bauen()
	_tempo_waehlen()
	_blicken()
	bewegen(0.0)


# ---------------------------------------------------------------- Was kreist

func _monde_sammeln() -> void:
	_mitte = Erkundung.orts_werte(_flug.platz)["himmel"]
	_titel = "%s und %s" % [Erkundung.orts_werte(_mitte)["name"], "sein Mond" if Himmel.MONDE[_mitte].size() == 1 else "seine Monde"]
	if _mitte == "erde":
		_titel = "Die Erde und ihr Mond"
	elif _mitte in ["jupiter", "saturn", "uranus", "neptun"]: # Alle haben noch viele kleine.
		_titel = "%s und sein größter Mond" % Erkundung.orts_werte(_mitte)["name"] if Himmel.MONDE[_mitte].size() == 1 else "%s und seine großen Monde" % Erkundung.orts_werte(_mitte)["name"]
	_hinweis = "Abstände und Umlaufzeiten sind echt. Die Kugeln sind vergrößert."
	_sonne = (Sonnensystem.sterne().transposed() * (Sonnensystem.ort_am(_mitte, tag) * -1.0)).normalized()
	var oben := Mondbahn.pol(_mitte) if _mitte != "erde" else Sonnensystem.sterne().transposed() * Vector3(0, 0, 1)
	if _mitte == "uranus" and _sonne.dot(oben) < 0.0: # Er liegt auf der Seite. Zu sehen ist der Pol, auf den gerade die Sonne scheint.
		oben = -oben
	var quer := (_sonne - oben * _sonne.dot(oben)).normalized()
	var hin := Vector3(-0.80, 0.0, 0.60)
	_liegend = Basis(hin, Vector3.UP, hin.cross(Vector3.UP)) * Basis(quer, oben, quer.cross(oben)).transposed()
	for m: Array in Himmel.MONDE[_mitte]:
		var id: String = (m[2] as String).to_lower()
		ziele.append({"id": id, "name": m[2], "tage": float(m[3]) / 24.0, "weit": Erkundung.ABSTAND[m[2]], "abstand": float(m[4]), "r": 11.0 + 20.0 * sqrt(float(m[5])), "karte": id})
	_mittelpunkt = {"id": _mitte, "karte": _mitte, "r": 0.0}


func _planeten_sammeln() -> void:
	_mitte = "sonne"
	_titel = "Die Sonne und ihre Planeten"
	_hinweis = "Orte und Umlaufzeiten sind echt. Die Abstände sind gestaucht, die Kugeln vergrößert."
	_gestaucht = true
	_liegend = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	for id: String in Sonnensystem.BAHNEN.keys() + Sonnensystem.KOMETEN.keys():
		var tage: float
		var a: float
		if Sonnensystem.KOMETEN.has(id):
			tage = Sonnensystem.KOMETEN[id][5]
			a = pow(tage / 365.256898, 2.0 / 3.0)
		else:
			a = Sonnensystem.BAHNEN[id][0]
			tage = 365.256898 * pow(a, 1.5)
		ziele.append({"id": id, "name": "Ceres" if id == "guertel" else Erkundung.orts_werte(id)["name"], "tage": tage, "weit": a * Sonnensystem.AE, "abstand": a, "r": GROESSE[id],
			"karte": {"guertel": "charon", "halley": "deimos", "encke": "deimos", "tschuri": "deimos"}.get(id, id)})
	_mittelpunkt = {"id": "sonne", "stern": Sterne.farbe(5772.0), "r": 30.0}


func _fremde_sammeln() -> void:
	_mitte = _flug.system.stern
	var name_: String = Erkundung.orts_werte(_mitte)["name"]
	var planeten := Sterne.planeten(_mitte)
	_titel = "%s und %s" % [name_, "sein Planet" if planeten.size() == 1 else "seine Planeten"] if not planeten.is_empty() else "%s und sein Begleiter" % name_
	_hinweis = ("Diesen Stern und seine Planeten hat das Spiel erfunden." if Milchstrasse.ist(_mitte) else "Abstände und Umlaufzeiten sind echt. Wo sie gerade stehen, ist geschätzt.") + " Die Kugeln sind vergrößert."
	_liegend = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	var innen := INF
	var aussen := 0.0
	for id: String in _flug.system.ziele:
		var p: Array = planeten[id] if planeten.has(id) else Sterne.BEGLEITER[id]
		var z := {"id": id, "name": p[1], "tage": float(p[3]), "weit": float(p[2]) * Sonnensystem.AE, "abstand": float(p[2])}
		if planeten.has(id):
			z["karte"] = p[5]
			z["ton"] = p[6]
			z["dunst"] = p[7]
			z["stunden"] = Sterne.stunden(p)
			z["r"] = clampf(13.0 + 9.0 * log(maxf(float(p[4]), 3000.0) / 3000.0), 13.0, 36.0)
		else:
			z["stern"] = Sterne.punktfarbe(id)
			z["r"] = clampf(20.0 * pow(float(p[5]), 0.3), 9.0, 26.0)
		innen = minf(innen, p[2])
		aussen = maxf(aussen, p[2])
		ziele.append(z)
	_gestaucht = aussen > innen * 9.0
	if _gestaucht:
		_hinweis = _hinweis.replace(" Die Kugeln", " Die Abstände sind gestaucht, die Kugeln")
	var loch := Sterne.wunder(_mitte) == "loch"
	_mittelpunkt = {"id": _mitte, "stern": Color(1.0, 0.62, 0.25) if loch else Sterne.farbe(float(Sterne.zeile(_mitte)[5])), "r": 32.0, "loch": loch}


# ---------------------------------------------------------------- Bahnen

## Abstand in der Karte, 1 = ganz aussen
func _weite(r: float) -> float:
	return (pow(r, GESTAUCHT) if _gestaucht else r) * _faktor


## Echter Ort eines Koerpers an diesem Tag, in Planetenradien oder AE
func _echt(z: Dictionary, t: float) -> Vector3:
	if ansicht == "monde":
		return Mondbahn.erdmond(t) if _mitte == "erde" else Mondbahn.lage(z["name"], t)[1] * float(z["abstand"])
	if _mitte == "sonne":
		return Sonnensystem.ort_am(z["id"], t)
	var p := _flug.system.ort_am_tag(z["id"], t)
	return Vector3(p[0], p[1], p[2]) / Sonnensystem.AE


func _in_karte(v: Vector3) -> Vector3:
	return v.normalized() * _weite(v.length())


func _bahnen_bauen() -> void:
	var aussen := 0.0
	for z in ziele:
		var l := PackedVector3Array()
		if ansicht == "monde" and _mitte == "erde":
			# Die Bahn des Erdmonds veraendert sich dauernd. Gezeigt wird sein Weg im letzten Umlauf.
			for i in PUNKTE / 2 + 1:
				l.append(_echt(z, tag - float(z["tage"]) * (1.0 - 2.0 * i / PUNKTE)))
			_mond_tag = tag
		elif _mitte == "sonne":
			l = Sonnensystem.bahnlinie(z["id"], tag, PUNKTE)
		else:
			var v := _echt(z, tag)
			var achse := Mondbahn.lage(z["name"], tag)[0] if ansicht == "monde" else Vector3(0, 0, 1)
			for i in PUNKTE:
				l.append(v.rotated(achse, TAU * i / PUNKTE))
		z["linie"] = l
		for p in l:
			aussen = maxf(aussen, p.length())
	_faktor = 1.0 / (pow(aussen, GESTAUCHT) if _gestaucht else aussen)
	for z in ziele:
		var l: PackedVector3Array = z["linie"]
		for i in l.size():
			l[i] = _in_karte(l[i])
		z["linie"] = l
		z["nr"] = 0
		if not _rollt(z):
			_einebnen(z)
	if ansicht == "monde":
		# Der Planet hat die echte Groesse, wenn sie gross genug ist, und laesst der innersten Bahn Platz.
		_mittelpunkt["r"] = clampf(_faktor * BREIT, 46.0, 0.6 * float(ziele.map(func(z: Dictionary) -> float: return z["abstand"]).min()) * _faktor * BREIT)
	for z in ziele + [_mittelpunkt]:
		_kugel_bauen(z)


func _rollt(z: Dictionary) -> bool:
	return z["id"] == "mond" and ansicht == "monde"


## Jede Bahn liegt in einer Ebene. Ihre Punkte dort braucht man beim Drehen nur noch zu kippen, das erledigt der Rechner in einem Zug.
func _einebnen(z: Dictionary) -> void:
	var l: PackedVector3Array = z["linie"]
	var a := l[0].normalized()
	var n := a.cross(l[PUNKTE / 4]).normalized()
	var b := n.cross(a)
	var f := PackedVector2Array()
	for p in l:
		f.append(Vector2(p.dot(a), p.dot(b)))
	f.append(f[0])
	z["flach"] = f
	z["a"] = a
	z["b"] = b


func _kugel_bauen(z: Dictionary) -> void:
	var k := ColorRect.new()
	var m := ShaderMaterial.new()
	k.material = m
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	z["knoten"] = k
	z["material"] = m
	z["winkel"] = Mondbahn.greenwich(tag) if z["id"] == "erde" else 0.0
	add_child(k)
	if z.has("stern"):
		m.shader = load("res://shader/sternbild.gdshader")
		m.set_shader_parameter("farbe", z["stern"])
		m.set_shader_parameter("loch", 1.0 if z.get("loch", false) else 0.0)
		return
	m.shader = load("res://shader/kugelbild.gdshader")
	var nr := KARTEN.find(z["karte"])
	m.set_shader_parameter("karten", _karten)
	m.set_shader_parameter("grund", 0.035 if z == _mittelpunkt else (0.10 if ansicht == "monde" else 0.20)) # Sonst waere vorn jeder schwarz, denn die Sonne steht hinter ihm.
	m.set_shader_parameter("feld", Vector2(nr % 4, nr / 4))
	m.set_shader_parameter("dunst", z.get("dunst", DUNST.get(z["karte"], Color.BLACK)))
	m.set_shader_parameter("ton", (z.get("ton", Vector3.ONE) as Vector3) * (float(DUNKEL.get(z["id"], 1.0)) if z["id"] != "halley" else 0.6))
	if z["id"] == "saturn":
		var r := ColorRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.material = ShaderMaterial.new()
		(r.material as ShaderMaterial).shader = load("res://shader/ringbild.gdshader")
		(r.material as ShaderMaterial).set_shader_parameter("ringe", load("res://grafik/saturnringe.png"))
		z["ring"] = r
		add_child(r)


# ---------------------------------------------------------------- Zeit und Blick

## Zu Beginn so schnell, dass der innerste Koerper nicht rast und der aeusserste sich schon sichtbar bewegt.
func _tempo_waehlen() -> void:
	var kurz := INF
	var lang := 0.0
	for z in ziele:
		kurz = minf(kurz, z["tage"])
		lang = maxf(lang, z["tage"])
	stufe = 0
	hoechste = 1
	for i in STUFEN.size():
		if STUFEN[i] <= kurz * 86400.0 / 4.0:
			stufe = i
		if STUFEN[i] <= lang * 86400.0 / 5.0:
			hoechste = i
	hoechste = maxi(hoechste, stufe)


## Steuerkreuz. true: es hat sich etwas geaendert.
func schritt(n: String) -> bool:
	match n:
		"hoch", "runter":
			var neu := clampi(stufe + (1 if n == "hoch" else -1), 0, hoechste)
			if neu == stufe:
				return false
			stufe = neu
		"links", "rechts":
			gewaehlt = posmod(gewaehlt + (1 if n == "rechts" else -1), ziele.size())
			_linien.queue_redraw()
			_vorn.queue_redraw()
	_text_stand = ""
	return true


func _blicken() -> void:
	_mass = minf(BREIT, HOCH / maxf(sin(hoehe), 0.1)) * zoom
	_sicht = Basis(Vector3.RIGHT, hoehe) * Basis(Vector3.UP, dreh) * _liegend
	_linien.queue_redraw()
	_vorn.queue_redraw()


func _im_bild(v: Vector3) -> Vector2:
	var p := _sicht * v
	return MITTE + Vector2(p.x, -p.y) * _mass


## Jedes Bild: Uhr, Blick und alle Koerper
func bewegen(delta: float) -> void:
	if Eingabe.controller:
		var l := Eingabe.links if Eingabe.links.length() > 0.2 else Vector2.ZERO
		var r := Eingabe.rechts.y if absf(Eingabe.rechts.y) > 0.25 else 0.0
		if l != Vector2.ZERO or r != 0.0:
			dreh = wrapf(dreh + l.x * absf(l.x) * 1.6 * delta, -PI, PI)
			hoehe = clampf(hoehe + l.y * absf(l.y) * 1.0 * delta, deg_to_rad(8.0), PI / 2.0)
			zoom = clampf(zoom * exp(r * 1.3 * delta), 1.0, 6.0)
			_blicken()
	var tage := delta * STUFEN[stufe] / 86400.0
	tag += tage
	for z in ziele:
		_stellen(z, tage, delta)
	_planet_stellen(tage, delta)
	_namen.queue_redraw()
	_spuren.queue_redraw()
	var stand := "%s%d%d" % [zeit_worte(), gewaehlt, stufe]
	if stand != _text_stand:
		_text_stand = stand
		_schrift.queue_redraw()


func _stellen(z: Dictionary, tage: float, delta: float) -> void:
	var echt := _echt(z, tag)
	var v := _in_karte(echt)
	z["ort"] = v
	if _rollt(z):
		_spur_weiter(z)
	else:
		_mitzaehlen(z, v)
	var b := _sicht * v
	var nah := b.z
	# Wer schneller als einmal in der Sekunde herumkommt, verblasst. Dann zeigt nur noch die Bahn, wo er ist.
	var hell := clampf(1.6 - 1.0 * (STUFEN[stufe] / 86400.0 / float(z["tage"])), 0.25, 1.0)
	_hinstellen(z, MITTE + Vector2(b.x, -b.y) * _mass, float(z["r"]) * (1.0 + 0.22 * nah), 61 + (clampi(roundi(nah * 58.0), 2, 60) if nah >= 0.0 else clampi(roundi(nah * 58.0), -58, -2)), hell)
	if z.has("stern"):
		return
	var achse: Vector3
	var vorn: Vector3
	if ansicht == "monde": # Monde zeigen ihrem Planeten immer dieselbe Seite.
		achse = Mondbahn.lage(z["name"], tag)[0] if _mitte != "erde" else Sonnensystem.sterne().transposed() * Vector3(0, 0, 1)
		vorn = -echt
	else:
		achse = Sonnensystem.sterne() * Mondbahn.pol(z["id"]) if Mondbahn.ACHSEN.has(z["id"]) or z["id"] == "erde" else Vector3(0, 0, 1)
		var h: float = z["stunden"] if z.has("stunden") else Himmel.STUNDEN.get("ceres" if z["id"] == "guertel" else z["id"], 0.0)
		if h == 0.0:
			vorn = -echt
		else:
			vorn = _gedreht(z, achse, h, tage, delta)
	_beleuchten(z, achse, vorn, _sonne if ansicht == "monde" else -echt.normalized())


## Richtung des Laengengrads 0
func _gedreht(z: Dictionary, achse: Vector3, stunden: float, tage: float, delta: float) -> Vector3:
	z["winkel"] = fposmod(float(z["winkel"]) + TAU * clampf(tage * 24.0 / stunden, -DREHUNGEN * delta, DREHUNGEN * delta), TAU)
	var null_ := Vector3(1, 0, 0) if absf(achse.x) < 0.9 else Vector3(0, 1, 0)
	return (null_ - achse * null_.dot(achse)).normalized().rotated(achse, z["winkel"])


func _planet_stellen(tage: float, delta: float) -> void:
	var z := _mittelpunkt
	_hinstellen(z, MITTE, float(z["r"]) * sqrt(zoom), 61, 1.0)
	if z.has("stern"):
		return
	_sonne = (Sonnensystem.sterne().transposed() * (Sonnensystem.ort_am(_mitte, tag) * -1.0)).normalized()
	var achse := Mondbahn.pol(_mitte)
	_beleuchten(z, achse, _gedreht(z, achse, Himmel.STUNDEN[_mitte], tage, delta), _sonne)


func _hinstellen(z: Dictionary, wo: Vector2, r: float, ebene: int, hell: float) -> void:
	var k: ColorRect = z["knoten"]
	var halb := r * (4.0 if z.has("stern") else 1.0 + 1.5 / r)
	k.position = wo - Vector2.ONE * halb
	k.size = Vector2.ONE * halb * 2.0
	k.z_index = ebene
	k.color.a = hell
	z["bild"] = wo
	z["gross"] = r
	if z.has("ring"):
		var g: ColorRect = z["ring"]
		g.position = wo - Vector2.ONE * r * 2.35
		g.size = Vector2.ONE * r * 4.7
		g.z_index = ebene
		g.color.a = hell


func _beleuchten(z: Dictionary, achse: Vector3, vorn: Vector3, licht: Vector3) -> void:
	var m: ShaderMaterial = z["material"]
	var o := (_sicht * achse).normalized()
	var v := _sicht * vorn
	v = (v - o * v.dot(o)).normalized()
	m.set_shader_parameter("lage", Basis(o.cross(v), o, v).transposed())
	m.set_shader_parameter("licht", _sicht * licht)
	m.set_shader_parameter("gross", z["gross"])
	m.set_shader_parameter("stufe", clampf(log(128.0 / (PI * float(z["gross"]))) / log(2.0) + 0.4, 0.0, 4.0))
	if z.has("ring"):
		var g: ShaderMaterial = (z["ring"] as ColorRect).material
		g.set_shader_parameter("achse", o)
		g.set_shader_parameter("licht", _sicht * licht)


## An welchem Punkt seiner Bahn der Koerper zuletzt vorbeigekommen ist
func _mitzaehlen(z: Dictionary, v: Vector3) -> void:
	var l: PackedVector3Array = z["linie"]
	var nr: int = z["nr"]
	for i in PUNKTE:
		var weiter := (nr + 1) % PUNKTE
		if l[weiter].distance_squared_to(v) >= l[nr].distance_squared_to(v):
			if i > 0 or l[nr].distance_to(v) < 0.2 * l[nr].length():
				break
		nr = weiter
	# Der naechste Punkt kann auch noch vor ihm liegen.
	z["nr"] = nr


func _spur_weiter(z: Dictionary) -> void:
	var weite := float(z["tage"]) * 2.0 / PUNKTE
	if tag - _mond_tag < weite:
		return
	var l: PackedVector3Array = z["linie"]
	while tag - _mond_tag >= weite:
		_mond_tag += weite
		l.append(_in_karte(_echt(z, _mond_tag)))
	z["linie"] = l.slice(maxi(l.size() - PUNKTE / 2 - 1, 0))
	_linien.queue_redraw()
	_vorn.queue_redraw()


# ---------------------------------------------------------------- Zeichnen

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.006, 0.012, 0.028))
	var z := RandomNumberGenerator.new()
	z.seed = 11
	for i in 260:
		draw_circle(Vector2(z.randf() * 1920.0, z.randf() * 1080.0), 0.8 + z.randf() * 1.1, Color(0.8, 0.87, 1.0, 0.12 + 0.35 * z.randf()))


func _linien_malen(vorn: bool) -> void:
	var c := _vorn if vorn else _linien
	if not vorn and _mitte == "sonne":
		_guertel_malen(c)
	for i in ziele.size():
		var z := ziele[i]
		var an := i == gewaehlt
		var farbe := Color(0.55, 0.85, 1.0, 0.75) if an else (Color(0.42, 0.55, 0.68, 0.22) if Sonnensystem.KOMETEN.has(z["id"]) else Color(0.38, 0.56, 0.78, 0.42))
		var breit := 3.0 if an else 2.0
		if _rollt(z):
			var l := PackedVector2Array()
			for p: Vector3 in z["linie"]:
				if vorn == ((_sicht * p).z >= 0.0) or l.size() > 1 and not vorn:
					l.append(_im_bild(p))
			if not vorn: # Der ganze Weg liegt hinten, der vordere Teil kommt darueber noch einmal.
				l.clear()
				for p: Vector3 in z["linie"]:
					l.append(_im_bild(p))
				c.draw_polyline(l, farbe, breit, true)
			continue
		var a := _sicht * (z["a"] as Vector3)
		var b := _sicht * (z["b"] as Vector3)
		if not vorn:
			c.draw_polyline(Transform2D(Vector2(a.x, -a.y) * _mass, Vector2(b.x, -b.y) * _mass, MITTE) * (z["flach"] as PackedVector2Array), farbe, breit, true)
			continue
		# Nur was vor dem Planeten oder Stern in der Mitte vorbeizieht, muss ueber ihm liegen.
		var r := float(_mittelpunkt["r"]) * sqrt(zoom)
		var stueck := PackedVector2Array()
		for p: Vector3 in z["linie"]:
			var q := _sicht * p
			if q.z > 0.0 and Vector2(q.x, q.y).length() * _mass < r * 1.3:
				stueck.append(MITTE + Vector2(q.x, -q.y) * _mass)
			elif stueck.size() > 1:
				break
		if stueck.size() > 1:
			c.draw_polyline(stueck, farbe, breit, true)


## Der Asteroidenguertel, angedeutet: Zwischen 2,1 und 3,3 AE kreisen ueber eine Million Brocken.
func _guertel_malen(c: Control) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 5
	for i in 420:
		var w := z.randf() * TAU
		var r := 2.1 + 1.2 * (z.randf() + z.randf()) * 0.5
		c.draw_circle(_im_bild(_in_karte(Vector3(cos(w) * r, sin(w) * r, (z.randf() - 0.5) * 0.35))), 1.0 + z.randf() * 0.7, Color(0.72, 0.66, 0.58, 0.20 + 0.25 * z.randf()))


func _spuren_malen() -> void:
	for i in ziele.size():
		_spur_malen(ziele[i], i == gewaehlt)
		if Sonnensystem.KOMETEN.has(ziele[i]["id"]) and ansicht == "stern":
			_schweif_malen(ziele[i])


## Namen stehen unter ihrem Koerper. Ist dort schon etwas, rutschen sie darueber oder daneben und bleiben dann moeglichst dort.
func _namen_malen() -> void:
	var schrift := get_theme_default_font()
	var belegt: Array[Rect2] = [Rect2(MITTE - Vector2.ONE * float(_mittelpunkt["gross"]), Vector2.ONE * 2.0 * float(_mittelpunkt["gross"]))]
	for z in ziele:
		belegt.append(Rect2((z["bild"] as Vector2) - Vector2.ONE * float(z["gross"]), Vector2.ONE * 2.0 * float(z["gross"])))
	for n in ziele.size():
		var i := posmod(gewaehlt + n, ziele.size()) # Der gewaehlte zuerst
		var z := ziele[i]
		var an := i == gewaehlt
		var wo: Vector2 = z["bild"]
		var r: float = z["gross"]
		if an:
			_namen.draw_arc(wo, r + 9.0, 0.0, TAU, 40, Seite.WARNUNG, 3.0, true)
			r += 8.0
		var g := 30 if an else 24
		var b := schrift.get_string_size(z["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
		var unten := r * (2.1 if z.has("ring") and hoehe > 0.9 else 1.0) + 4.0
		var plaetze: Array[Vector2] = [Vector2(-b / 2.0, unten + g), Vector2(r + 8.0, g * 0.35), Vector2(-b / 2.0, -r - 10.0), Vector2(-r - 8.0 - b, g * 0.35)]
		var erst: int = z.get("platz", 0)
		var o := wo + plaetze[erst]
		for k in 4:
			var q := wo + plaetze[(erst + k) % 4]
			var feld := Rect2(q - Vector2(0, g * 0.8), Vector2(b, g))
			if not belegt.any(func(x: Rect2) -> bool: return x.intersects(feld)):
				o = q
				z["platz"] = (erst + k) % 4
				break
		belegt.append(Rect2(o - Vector2(0, g * 0.8), Vector2(b, g)))
		_namen.draw_string_outline(schrift, o, z["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, g, 6, Color(0.0, 0.01, 0.03, 0.8))
		_namen.draw_string(schrift, o, z["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, g, Seite.WARNUNG if an else Color(0.74, 0.82, 0.92))


## Der Weg, den er zuletzt geflogen ist, leuchtet nach. Daran sieht man auch im Stand, wie herum er kreist.
func _spur_malen(z: Dictionary, an: bool) -> void:
	var l: PackedVector3Array = z["linie"]
	var p := PackedVector2Array([z["bild"]])
	var f := PackedColorArray([Color(0.70, 0.90, 1.0, 0.9)])
	var da: Vector3 = z["ort"]
	var nr: int = l.size() - 1 if _rollt(z) else z["nr"]
	# Liegt der gemerkte Punkt schon vor ihm, faengt die Spur einen dahinter an.
	if not _rollt(z) and (l[nr] - da).dot(l[(nr + 1) % PUNKTE] - l[nr]) >= 0.0:
		nr -= 1
	for i in SPUR:
		var q := l[posmod(nr - i, l.size())]
		p.append(_im_bild(q))
		f.append(Color(0.55, 0.80, 1.0, 0.75 * (1.0 - (i + 1.0) / SPUR)))
	_spuren.draw_polyline_colors(p, f, 5.0 if an else 4.0, true)


func _schweif_malen(z: Dictionary) -> void:
	var ae := Sonnensystem.ort_am(z["id"], tag).length()
	var stark := (1.0 - smoothstep(0.9, 3.2, ae)) * float(Sonnensystem.KOMETEN[z["id"]][6])
	if stark < 0.02:
		return
	var v: Vector3 = z["ort"]
	var hin := (_im_bild(v * 1.01) - _im_bild(v)).normalized()
	var wo: Vector2 = z["bild"]
	var lang := 40.0 + 130.0 * stark
	var quer := hin.orthogonal()
	_spuren.draw_polygon(PackedVector2Array([wo - quer * 6.0, wo + quer * 6.0, wo + hin * lang + quer * 20.0, wo + hin * lang - quer * 20.0]),
		PackedColorArray([Color(0.75, 0.90, 1.0, 0.75), Color(0.75, 0.90, 1.0, 0.75), Color(0.5, 0.75, 1.0, 0.0), Color(0.5, 0.75, 1.0, 0.0)]))


# ---------------------------------------------------------------- Texte

static func dauer_worte(tage: float) -> String:
	if tage < 2.0:
		return "%s Stunden" % Zielbild._zahl(tage * 24.0)
	return "%s Tage" % Zielbild._zahl(tage) if tage < 700.0 else "%s Jahre" % Zielbild._zahl(tage / 365.25)


func zeit_worte() -> String:
	var s := STUFEN[stufe]
	if s >= 8640000.0: # So schnell waere ein Datum nicht mehr zu lesen.
		return "Jahr %d" % floori(2000.0 + (tag - Mondbahn.J2000) / 365.25)
	return Erkundung.datum(tag, 7 if s > 21600.0 else (3 if s > 60.0 else 0))


## Was OK hier tut: Kennung fuer Erkundung.waehlen, oder "", wenn es nichts gibt
func tat() -> String:
	var z := ziele[gewaehlt]
	for w in _flug.wahl():
		var t := (w[0] as String).split(":")
		if t[0] == "warp" and t[1] == z["id"] or t[0] == "hinab" and ansicht == "monde" and _flug.koerper[int(t[1])]["name"] == z["name"]:
			return w[0]
	return ""


func _text_malen() -> void:
	var schrift := get_theme_default_font()
	var z := ziele[gewaehlt]
	_schrift.draw_string(schrift, Vector2(70, 84), _titel, HORIZONTAL_ALIGNMENT_LEFT, 1200, 46, Seite.AKZENT)
	_schrift.draw_string(schrift, Vector2(70, 122), _hinweis, HORIZONTAL_ALIGNMENT_LEFT, 1250, 24, Seite.BLASS)
	_schrift.draw_string(schrift, Vector2(1250, 80), "Echtzeit" if stufe == 0 else "1 Sekunde = %s" % STUFENNAMEN[stufe], HORIZONTAL_ALIGNMENT_RIGHT, 600, 36, Color.WHITE)
	_schrift.draw_string(schrift, Vector2(1250, 120), zeit_worte(), HORIZONTAL_ALIGNMENT_RIGHT, 600, 28, Seite.BLASS)
	_schrift.draw_string(schrift, Vector2(70, 946), z["name"], HORIZONTAL_ALIGNMENT_LEFT, 560, 44, Color.WHITE)
	_schrift.draw_string(schrift, Vector2(70, 986), "Ein Umlauf:  %s     Abstand:  %s" % [dauer_worte(z["tage"]), Sonnensystem.worte(z["weit"])], HORIZONTAL_ALIGNMENT_LEFT, 900, 28, Seite.TEXT)
	var t := tat()
	var ok := "A" if Eingabe.controller else "OK"
	var zeile := "Steuerkreuz hoch, runter: Zeit     links, rechts: auswählen"
	if t != "":
		zeile += "     %s: %s" % [ok, "Warp dorthin" if t.begins_with("warp") else "dort hinab"]
	if Eingabe.controller:
		zeile += "     Sticks: drehen, näher heran"
	_schrift.draw_string(schrift, Vector2(70, 1040), zeile + ("     B: schließen" if Eingabe.controller else "     Zurück: schließen"), HORIZONTAL_ALIGNMENT_LEFT, 1790, 28, Seite.BLASS)

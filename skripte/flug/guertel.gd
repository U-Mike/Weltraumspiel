class_name Guertelflug
extends Missionsflug
## Mission "Schild fuer Ceres": durch den dichten Asteroidenguertel, eine ziehende Bergbaustation
## beschuetzen, einen riesigen Brocken verminen und sprengen, heim.

enum { KURS, GELEIT, RIESE, HEIM }
const ABSCHNITTE: Array[String] = ["Durch den Gürtel", "Schutz für Station Ceres", "Der lange Brocken", "Heimflug durch die Trümmer"]
const ERZZAHL := 5
const LADUNGEN := 6
const NOETIG := 4
const WELLEN: Array[int] = [5, 7, 8]
## Der lange Brocken: halbe Laenge und mittlerer Radius. Form wie in werkzeuge/netze_erzeugen.py, brocken().
const LANG := 420.0
const DICK := 52.0

var _erz: Array[Sonderziel] = []
var _erz_netze: Array[MeshInstance3D] = []
var _erz_da := 0
var _sonde: MeshInstance3D
var _sondenlicht: MeshInstance3D
## Angreifende Brocken: Sonderziel, Netz, Richtung zur Station, Entfernung, Tempo
var _angriff: Array[Dictionary] = []
var _welle_nr := 0
var _uebrig := 0
var _naechster := 5.0
var _station_leben := 1.0
var _schutz := Hindernis.new()
var _brocken: MeshInstance3D
var _bohrer: Array[MeshInstance3D] = []
var _strahl: MeshInstance3D
var _loch := 0
var _naht := true
var _flucht := 0.0
var _film := 0.0
var _verschnaufen := 0.0
var _anlaeufe := 0


func _himmel_bauen() -> Himmel:
	return Himmel.new("guertel")


func abschnitte() -> Array[String]:
	return ABSCHNITTE


func _aufbauen() -> void:
	vorspann_dauer = 8.5
	felder.frei_ort = Vector3(0, 0, 40)
	for i in ERZZAHL:
		var s := Sonderziel.new()
		s.radius = 5.5
		sonderziele.append(s)
		_erz.append(s)
		_erz_netze.append(_spaet("fels_b", {"leuchten": Color(1.0, 0.66, 0.12), "staerke": 0.75}, "probe"))
	for i in 4:
		var s := Sonderziel.new()
		s.fern = 330.0
		s.breit = [0.14, 0.09, 0.04][Einstellungen.schwierigkeit]
		sonderziele.append(s)
		_angriff.append({"ziel": s, "netz": _spaet("fels_a" if i % 2 else "fels_b", {"farbe": Vector3(0.50, 0.40, 0.33), "muster": 1.5}, "riese"), "hin": Vector3.ZERO, "weit": 0.0, "tempo": 0.0})
	_schutz.da = false
	_schutz.radius = 40.0
	hindernisse.append(_schutz)
	_station_bauen()
	_sonde = _spaet("sonde")
	_sondenlicht = _blinklicht(Color(1.0, 0.25, 0.15), Vector3(0, 2.6, 0), _sonde)
	_brocken = _spaet("brocken", {"farbe": Vector3(0.46, 0.38, 0.33), "muster": 1.0}, "riese")
	for i in LADUNGEN:
		var b := _spaet("messstation")
		_bohrer.append(b)
	_strahl = _spaet("saeule", {"farbe": Color(1.0, 0.62, 0.15)}, "saeule")
	ort = Vector3(0, 0, 60)


func _startplatz_mitte() -> void:
	ort = Vector3.ZERO
	felder.gasse = Vector2(0, 90)
	felder.neu_aufstellen(ort)


func _abschnitt_beginnen(nr: int) -> void:
	match nr:
		KURS:
			var p: Array[Vector3] = []
			for i in 11:
				p.append(Vector3(sin(i * 0.9 + _keim) * 70.0 * minf(i / 2.0, 1.0) * (0.0 if i > 9 else 1.0), sin(i * 1.3 + _keim * 0.5) * 34.0 * (0.0 if i > 9 else 1.0), -150.0 - i * 150.0))
			_kurs(p, Vector3.FORWARD)
			for i in ERZZAHL:
				var s := _erz[i]
				s.leben = 3.0
				s.ort = p[i * 2 + 1] + Vector3(44.0 if (i + _keim) % 2 else -44.0, 10.0 - i * 5.0, -30.0)
				_erz_netze[i].visible = true
				_erz_netze[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * s.radius), s.ort)
			_sonde.position = p[6] + Vector3(-95.0 if p[6].x > 0.0 else 95.0, 26.0, -40.0)
			_sonde.rotation = Vector3(0.6, 1.1, 0.4)
			_sonde.scale = Vector3.ONE * 1.6
			_sonde.visible = true
		GELEIT:
			felder.gasse = Vector2(0, 90)
			felder.neu_aufstellen(ort)
			_station.visible = true
			_station.basis = Basis.IDENTITY
			_station.position = Vector3(0, 32, ort.z - 420.0)
			_schutz.da = true
			_welle_nr = 0
			_uebrig = WELLEN[0]
			_naechster = 6.0
			_brocken.visible = true
			Klang.musik("spannung")
			funk.emit("CERES", "Hier Bergbaustation Ceres. Wir ziehen um und kommen kaum vom Fleck. Halte uns die Brocken vom Leib!")
			funk.emit("CERES", "Bleib hinter uns. Der orange Rahmen zeigt dir immer den Brocken, der als Nächstes einschlägt.")
		RIESE:
			_naht = true
			_loch = 0
			zaehler = 0
			_flucht = 0.0
			_schutz.da = false
			_brocken.visible = true
			if _anlaeufe > 0 or _dauer == 0.0 and _brocken.position == Vector3.ZERO:
				_brocken.position = Vector3(0, -85, ort.z - LANG - 900.0)
			for b in _bohrer:
				b.visible = false
			funk.emit("CERES", "Da kommt der größte von allen! Den hält kein Laser auf. Unsere Bohrtürme stehen schon auf ihm.")
			funk.emit("CERES", "Flieg dicht über jeden Bohrturm, dann landet deine Sprengladung im Schacht.")
		HEIM:
			_strahl.visible = false
			felder.gasse = Vector2.ZERO
			felder.neu_aufstellen(ort)
			_heimkurs(12, 2150.0, 20.0, 90.0)
			funk.emit("CERES", "Der ganze Gürtel hat das gesehen! Flieg den Ringen nach, bei uns wartet warmes Essen.")


func _abschnitt_schritt(nr: int, delta: float) -> void:
	_erz_schritt(delta)
	match nr:
		KURS:
			if strecke.fertig():
				_geschafft()
		GELEIT: _geleit_schritt(delta)
		RIESE: _riese_schritt(delta)
		HEIM: _heimflug_schritt(delta)


func _erz_schritt(delta: float) -> void:
	for i in ERZZAHL:
		if _erz_netze[i].visible:
			_erz_netze[i].rotate_y(delta * 0.4)
			if _erz[i].ort.z > ort.z + 200.0:
				_erz_netze[i].visible = false
				_erz[i].leben = 0.0
	if _sonde.visible:
		_sonde.rotate_y(delta * 0.2)
		_blinken(_sondenlicht)
		if ort.distance_to(_sonde.position) < 42.0 and _entdeckt("Vergessene Raumsonde", 1500):
			funk.emit("CERES", "Eine alte Forschungssonde! Im Gürtel ist so viel Platz, dass sie nie einen Brocken getroffen hat.")
		if _sonde.position.z > ort.z + 300.0:
			_sonde.visible = false


# ---------------------------------------------------------------- Geleitschutz

func _geleit_schritt(delta: float) -> void:
	# Die Station haelt sich vor dem Schiff, damit man sie nie verliert.
	var vor := ort.z - _station.position.z
	var v := reise * (1.2 if vor < 85.0 else (0.9 if vor < 125.0 else (0.5 if vor < 200.0 else 0.1)))
	if vor < 0.0:
		v = reise * 2.5
	_station.position.z -= v * delta
	_station.rotate_object_local(Vector3.BACK, delta * 0.05)
	_schutz.ort = _station.position
	felder.frei_ort = _station.position
	felder.frei_radius = 48.0
	_brocken.position = Vector3(0, 110, _station.position.z - 1500.0 - LANG)
	_naechster -= delta
	if _uebrig > 0 and _naechster <= 0.0 and _los():
		_uebrig -= 1
		_naechster = [4.6, 3.8, 3.2][_welle_nr] * [1.2, 1.0, 0.85][Einstellungen.schwierigkeit]
	# Wer sich verflogen hat, bekommt Zeit zurueckzufinden.
	var eile := 1.0 if vor < 260.0 and vor > 0.0 else 0.35
	var noch := _uebrig
	for a in _angriff:
		var s: Sonderziel = a["ziel"]
		var n: MeshInstance3D = a["netz"]
		if s.leben <= 0.0:
			continue
		noch += 1
		a["weit"] -= a["tempo"] * eile * delta
		s.ort = _station.position + a["hin"] * a["weit"]
		n.transform = Transform3D((n.basis.orthonormalized() * Basis(Vector3(0.6, 0.8, 0).normalized(), delta * 0.7)).scaled(Vector3.ONE * s.radius), s.ort)
		if a["weit"] < 38.0:
			s.leben = 0.0
			n.visible = false
			_station_leben -= [0.08, 0.12, 0.18][Einstellungen.schwierigkeit] * (1.6 if s.radius > 8.0 else 1.0)
			_effekte.blitz(s.ort, 34.0, zeit, 0.7)
			_effekte.splittern(s.ort, s.radius, 14, zeit)
			Klang.effekt("explosion_gross", 0.7, 1.0)
			meldung.emit("Station getroffen!", "schlecht")
			if _station_leben <= 0.0:
				_scheitern("Station Ceres musste aufgegeben werden.")
				return
		elif s.ort.distance_to(ort) < s.radius + 3.0:
			s.leben = 0.0
			n.visible = false
			_effekte.blitz(s.ort, 14.0, zeit)
			_zusammenstoss(s.radius)
	if noch == 0:
		_welle_nr += 1
		if _welle_nr >= WELLEN.size():
			_gutschreiben(500)
			_geschafft()
			return
		_uebrig = WELLEN[_welle_nr]
		_naechster = 5.0
		boost = 1.0
		meldung.emit("Welle %d abgewehrt!" % _welle_nr, "gut")
		funk.emit("CERES", ["", "Sauber! Aber da kommt schon der nächste Schwarm.", "Letzte Welle! Ein ganz dicker ist dabei."][_welle_nr])


func _los() -> bool:
	for a in _angriff:
		var s: Sonderziel = a["ziel"]
		if s.leben > 0.0:
			continue
		var dick := _welle_nr == 2 and _uebrig == 3
		var g := randf_range(-0.85, 0.85)
		a["hin"] = (Basis(Vector3.UP, g) * Basis(Vector3.RIGHT, randf_range(-0.40, 0.30)) * Vector3.FORWARD).normalized()
		a["weit"] = 215.0
		a["tempo"] = (10.0 if dick else 11.5 + 1.5 * _welle_nr) * [0.85, 1.0, 1.15][Einstellungen.schwierigkeit]
		s.radius = 11.0 if dick else randf_range(4.0, 6.0)
		s.leben = 13.0 if dick else 3.0
		s.ort = _station.position + a["hin"] * a["weit"]
		(a["netz"] as MeshInstance3D).visible = true
		return true
	return false


func _sonder_treffer(nr: int) -> void:
	var s := sonderziele[nr]
	if s.leben > 0.0:
		return
	_effekte.blitz(s.ort, s.radius * 2.6, zeit)
	_effekte.splittern(s.ort, s.radius, 14, zeit)
	Klang.effekt("explosion_gross", randf_range(0.9, 1.1), -2.0)
	asteroiden += 1
	if nr < ERZZAHL:
		_erz_netze[nr].visible = false
		_erz_da += 1
		_gutschreiben(200)
		felder.kristall(s.ort, 4)
		meldung.emit("Golderz %d von %d" % [_erz_da, ERZZAHL], "gut")
		if _erz_da == ERZZAHL:
			_entdeckt("Goldrausch: alle Erzbrocken", 1000)
		return
	(_angriff[nr - ERZZAHL]["netz"] as MeshInstance3D).visible = false
	_gutschreiben(roundi(150 + s.radius * 10.0))
	if s.radius > 8.0:
		felder.kristall(s.ort, 5)
		for i in 5:
			var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
			felder.stueck(s.ort + d * 6.0, d * 9.0, 2.6, zeit + 12.0, false)


# ---------------------------------------------------------------- Der lange Brocken

## Abstand der Oberflaeche von der Laengsachse.
static func dicke(z: float, w: float) -> float:
	var t := clampf(z / LANG, -1.0, 1.0)
	return DICK * sqrt(maxf(1.0 - t * t, 0.0)) * (1.0 + 0.12 * sin(z * 0.021 + 1.0) + 0.07 * sin(z * 0.047)) * (1.0 + 0.10 * sin(2.0 * w + z * 0.012) + 0.05 * sin(3.0 * w - z * 0.02 + 1.0))


func _lochlage(i: int) -> Transform3D:
	var z := LANG - 90.0 - i * 128.0
	var w := PI / 2.0 + (i - 0.5) * 0.62 * (1.0 if _keim % 2 else -1.0)
	var n := Vector3(cos(w), sin(w), 0)
	return Transform3D(Basis(n.cross(Vector3.BACK), n, Vector3.BACK), n * dicke(z, w) + Vector3(0, 0, z))


func _loecher_setzen() -> void:
	for i in LADUNGEN:
		var l := _lochlage(i)
		_bohrer[i].visible = true
		_bohrer[i].transform = Transform3D(l.basis.scaled(Vector3.ONE * 2.2), _brocken.position + l.origin)
	_strahl_setzen()


func _strahl_setzen() -> void:
	_strahl.visible = _loch < LADUNGEN and _flucht <= 0.0
	if _strahl.visible:
		var l := _lochlage(_loch)
		_strahl.transform = Transform3D(l.basis * Basis.from_scale(Vector3(6.0, 120.0, 6.0)), _brocken.position + l.origin)


func _riese_schritt(delta: float) -> void:
	if _station.visible: # Die Station bringt sich in Sicherheit.
		_station.position += Vector3(30, 60, -90) * delta
		_station.visible = _dauer < 14.0
	if _film > 0.0:
		_sprengfilm(delta)
		return
	if _verschnaufen > 0.0:
		_verschnaufen -= delta
		if _verschnaufen <= 0.0:
			_geschafft()
		return
	if _naht:
		var ende := ort.z - 230.0 - LANG
		_brocken.position.z = minf(_brocken.position.z + 95.0 * delta, ende)
		_brocken.position.y = lerpf(_brocken.position.y, -85.0, 1.0 - exp(-0.8 * delta))
		if _brocken.position.z >= ende - 0.5 and _dauer > 3.0:
			_naht = false
			_loecher_setzen()
		return
	if _flucht > 0.0:
		var vorher := ceili(_flucht)
		_flucht -= delta
		if ceili(_flucht) < vorher:
			Klang.effekt("klick", 1.5 if vorher > 4 else 2.0)
		if _flucht <= 0.0:
			_sprengen()
		return
	var l := _lochlage(_loch)
	var wo := _brocken.position + l.origin
	if ort.distance_to(wo) < 36.0:
		zaehler += 1
		_gutschreiben(300)
		boost = minf(1.0, boost + 0.25)
		Klang.effekt("bergung")
		_effekte.blitz(wo + l.basis.y * 8.0, 10.0, zeit, 0.5, Color(1.0, 0.5, 0.15))
		meldung.emit("Ladung %d sitzt" % zaehler, "gut")
		_loch += 1
	elif not im_looping() and ort.z < wo.z - 12.0:
		meldung.emit("Bohrturm verpasst", "schlecht")
		_loch += 1
	else:
		return
	_strahl_setzen()
	if _loch < LADUNGEN:
		return
	if zaehler < NOETIG:
		_anlaeufe += 1
		funk.emit("CERES", "Das reicht noch nicht, wir brauchen mindestens %d Ladungen. Neuer Anflug!" % NOETIG)
		_loch = 0
		zaehler = 0
		_naht = true
		_dauer = 0.0
		for b in _bohrer:
			b.visible = false
		_brocken.position = Vector3(0, -85, ort.z - LANG - 1200.0)
		return
	_flucht = [13.0, 11.0, 10.0][Einstellungen.schwierigkeit]
	boost = 1.0
	Klang.effekt("warnung")
	funk.emit("CERES", "Alle Ladungen scharf! Weg da, so schnell du kannst!")


func _sprengen() -> void:
	_film = 4.2
	im_abspann = true
	ziel.clear()
	restzeit = maxf(0.0, _brocken.position.z - LANG - ort.z)
	Klang.effekt("explosion_gross", 0.4, 6.0)
	for i in 14:
		var z := lerpf(-LANG, LANG, i / 13.0) * 0.9
		_effekte.blitz(_brocken.position + Vector3(randf_range(-30, 30), randf_range(-30, 30), z), randf_range(120.0, 230.0), zeit + 0.0, randf_range(1.0, 2.2))
		_effekte.splittern(_brocken.position + Vector3(0, 0, z), 40.0, 8, zeit)
	for i in 14:
		var d := Vector3(randfn(0, 1), randfn(0, 1), -absf(randfn(0, 1)) - 0.6).normalized()
		felder.stueck(_brocken.position + Vector3(0, 0, -LANG * 0.8) + d * 40.0, d * randf_range(30.0, 75.0), randf_range(3.0, 9.0), zeit + 9.0, false)


## Blick zurueck auf die Sprengung, waehrend das Schiff davonfliegt.
func _sprengfilm(delta: float) -> void:
	var vorher := _film
	_film -= delta
	_ruetteln = 0.8
	_brocken.visible = _film > 3.9
	for b in _bohrer:
		b.visible = _brocken.visible
	if int(vorher * 3.0) != int(_film * 3.0) and _film > 1.5:
		_effekte.blitz(_brocken.position + Vector3(randf_range(-60, 60), randf_range(-50, 50), randf_range(-LANG, LANG) * 0.8), randf_range(90.0, 190.0), zeit, 1.4)
		Klang.effekt("explosion_gross", randf_range(0.5, 0.7), 0.0)
	if kopf != null:
		kopf.schleier(smoothstep(0.4, 0.0, _film))
	if _film <= 0.0:
		if kopf != null:
			kopf.schleier(0.0)
		im_abspann = false
		tempo = reise
		_gutschreiben(1000)
		if restzeit < 90.0:
			_zusammenstoss(6.0)
			meldung.emit("Zu nah dran!", "schlecht")
		else:
			meldung.emit("Volltreffer!  Der Brocken ist Geschichte", "gut")
		_verschnaufen = 2.0


func _abspann(ende: Transform3D) -> Transform3D:
	if _film <= 0.0:
		return super(ende)
	var platz := ort + lage * Vector3(7.0, 1.5, -21.0 - (4.2 - _film) * 2.0)
	return Transform3D(Basis.looking_at((ort.lerp(_brocken.position, 0.06) - platz).normalized()), platz)


func _umgebung(delta: float) -> float:
	_unten += delta
	if not _brocken.visible or abschnitt != RIESE or im_abspann:
		return 0.0
	var r := ort - _brocken.position
	if absf(r.z) > LANG:
		return 0.0
	var w := atan2(r.y, r.x)
	var soll := dicke(r.z, w) + 3.0
	var ist := Vector2(r.x, r.y).length()
	# Dicht darueber dreht die Nase sanft nach aussen, wie ueber festem Boden.
	var aussen := Vector3(cos(w), sin(w), 0)
	var sinkt := lage.z.dot(aussen)
	if ist < soll + 16.0 and sinkt > -0.1 and not im_looping():
		var achse := (-lage.z).cross(aussen)
		if achse.length() > 0.05:
			_kippen(achse.normalized(), (1.0 - maxf(ist - soll, 0.0) / 16.0) * (1.2 + sinkt * 2.0) * delta)
	if ist >= soll:
		return 0.0
	ort += aussen * (soll - ist)
	if _unten < 1.2:
		return 0.0
	_unten = 0.0
	return 3.0


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == KURS and nr == 1:
		funk.emit("ZENTRALE", "Die goldenen Brocken stecken voller Erz. Schieß sie auf, wenn du Zeit hast.")
	elif abschnitt == KURS and nr == 6:
		_meteore(7)
	elif abschnitt == HEIM and nr in [3, 7]:
		_meteore(9)


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	var platz := Vector3(-9.0, 5.0, ort.z - 26.0 + minf(zeit, 4.0) * 1.5)
	if zeit < 4.0:
		platz.z = 60.0 - 40.0
	var schau := Transform3D(Basis.looking_at((ort + Vector3(0, 0, -4) - Vector3(platz.x, platz.y, 20.0)).normalized()), Vector3(platz.x, platz.y, 20.0))
	return ueberblenden(schau, ende, smoothstep(3.0, 7.6, zeit))


func begruessung() -> Array:
	if abschnitt != KURS:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "ASTEROIDENGÜRTEL"], ["", "Mission:  Schild für Ceres"], ["ZENTRALE", "Zwischen Mars und Jupiter ziehen Millionen Brocken um die Sonne. Die Station Ceres braucht dich."]]


## Der Brocken, der als naechster einschlaegt.
func _gefahr() -> Sonderziel:
	var best: Sonderziel = null
	var rest := 1e9
	for a in _angriff:
		var s: Sonderziel = a["ziel"]
		if s.leben > 0.0 and a["weit"] / a["tempo"] < rest:
			rest = a["weit"] / a["tempo"]
			best = s
	return best


func zielort() -> Variant:
	match abschnitt:
		GELEIT:
			var s := _gefahr()
			return s.ort if s != null else _station.position + Vector3(0, -34, 40)
		RIESE:
			if _naht or _film > 0.0 or _verschnaufen > 0.0:
				return Vector3(0, 0, ort.z - 300.0)
			if _flucht > 0.0:
				return Vector3(0, 10, ort.z - 400.0)
			var l := _lochlage(_loch)
			return _brocken.position + l * Vector3(0, 15, 0)
	return super()


func zielmarke() -> Variant:
	if abschnitt == GELEIT:
		var s := _gefahr()
		return s.ort if s != null else null
	return zielort() if abschnitt == RIESE and not _naht and _flucht <= 0.0 and _film <= 0.0 and _verschnaufen <= 0.0 else null


func auftrag() -> String:
	match abschnitt:
		GELEIT: return "Schieß die Brocken ab, bevor sie treffen" if _gefahr() != null else "Bleib hinter der Station"
		RIESE:
			if _film > 0.0 or _verschnaufen > 0.0:
				return ""
			if _naht:
				return "Der große Brocken kommt näher"
			if _flucht > 0.0:
				return "Weg hier!  Boost!   Noch %d s" % ceili(_flucht)
			return "Flieg dicht über den Bohrturm   %s" % _weit(_brocken.position + _lochlage(_loch).origin)
		HEIM: return "Folge den Ringen zur Station"
	return "Flieg durch den hellen Ring"


func hoehe_max() -> float:
	return 150.0 if abschnitt in [GELEIT, RIESE] and _dauer > 3.0 else 0.0


func anzeige() -> Array[String]:
	match abschnitt:
		GELEIT: return ["Welle  %d / %d" % [_welle_nr + 1, WELLEN.size()], ""]
		RIESE: return ["Ladungen  %d / %d" % [zaehler, LADUNGEN], ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	return ["Station Ceres", snappedf(_station_leben, 0.02)] if abschnitt == GELEIT else []


func ergebnis() -> Dictionary:
	return _wertung("Schild für Ceres", [["Sprengladungen", "%d von %d" % [zaehler, LADUNGEN]]], zaehler >= LADUNGEN - 1, 2)

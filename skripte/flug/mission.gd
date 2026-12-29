class_name Missionsflug
extends Flugwelt
## Gemeinsames Geruest aller Karriere-Missionen: Abschnitte, Fortsetzen, Reparaturen, Entdeckungen,
## fester Boden und der Heimflug in eine Station. Den Inhalt liefern saturn.gd, mond.gd und so weiter.

## Nach jedem Abschnitt, damit die Mission dort fortgesetzt werden kann.
signal zwischenstand(stand: Dictionary)

const STAND: Array[String] = ["abschnitt", "punkte", "asteroiden", "kristalle", "zusammenstoesse", "flugzeit", "ringe_getroffen", "ringe_gesamt", "bester_combo", "entdeckungen", "restzeit", "reparaturen", "zaehler"]

var abschnitt := 0
var reparaturen: int = [99, 3, 1][Einstellungen.schwierigkeit]
var entdeckungen: Array[String] = []
var restzeit := 0.0
var grund := ""
## Frei verwendbar fuer die Mission: Proben, Stationen, Kapseln.
var zaehler := 0
var gelaende: Gelaende
## Wolken statt Fels: Eintauchen schadet nur langsam und hebt das Schiff sanft heraus.
var boden_weich := false

var _start := {}
var _dauer := 0.0
var _zeiten: Array[String] = []
var _station: MeshInstance3D
var _station_hin := Vector3.FORWARD
var _abspann_zeit := 0.0
var _unten := 9.0


func _init(keim := 0, stand_ := {}) -> void:
	super(keim if keim != 0 else int(stand_.get("keim", 0)))
	_start = stand_


# ---------------------------------------------------------------- Von der Mission

func abschnitte() -> Array[String]:
	return []


## Kulisse und alle Koerper aufstellen, Startplatz festlegen.
func _aufbauen() -> void:
	pass


func _abschnitt_beginnen(_nr: int) -> void:
	pass


func _abschnitt_schritt(_nr: int, _delta: float) -> void:
	pass


## Startplatz, wenn die Mission mitten drin weitergeht.
func _startplatz_mitte() -> void:
	ort = Vector3(0, 24, 0)


# ---------------------------------------------------------------- Ablauf

func _schauplatz() -> void:
	_aufbauen()
	abschnitt = _start.get("abschnitt", 0)
	if abschnitt != 0:
		for n: String in STAND:
			if n != "reparaturen":
				set(n, _start.get(n, get(n)))
		if _start.get("schwierigkeit", -1) == Einstellungen.schwierigkeit:
			reparaturen = _start.get("reparaturen", reparaturen)
		_startplatz_mitte()
		im_vorspann = false
		zeit = vorspann_dauer
		tempo = reise
	_beginnen(abschnitt)


## Alles, was fuer die Fortsetzung noetig ist.
func stand() -> Dictionary:
	var s := {"schwierigkeit": Einstellungen.schwierigkeit, "keim": _keim}
	for n in STAND:
		s[n] = get(n)
	return s


func _beginnen(nr: int) -> void:
	abschnitt = nr
	_dauer = 0.0
	_abschnitt_beginnen(nr)
	print("ABSCHNITT %d" % nr)


func _geschafft() -> void:
	_zeiten.append("%d" % roundi(_dauer))
	abschnitt += 1
	zwischenstand.emit(stand())
	Klang.effekt("impuls", 1.6, -8.0)
	_beginnen(abschnitt)


func _ablauf(delta: float) -> void:
	_dauer += delta
	_abschnitt_schritt(abschnitt, delta)


func _scheitern(warum: String) -> void:
	grund = warum
	gescheitert = true


func _schild_leer() -> void:
	reparaturen -= 1
	if reparaturen < 0:
		_scheitern("Der Schild ist zusammengebrochen.")
		return
	schild = 0.6
	_druckwelle()
	meldung.emit("Notreparatur!" + ("  Noch %d möglich" % reparaturen if reparaturen < 50 else ""), "schlecht")


func _entdeckt(name_: String, punkte_: int) -> bool:
	if name_ in entdeckungen:
		return false
	entdeckungen.append(name_)
	punkte += punkte_
	meldung.emit("Entdeckung:  %s   +%d" % [name_, punkte_], "gut")
	Klang.effekt("ring", 1.5)
	return true


func notiz() -> String:
	return "Abschnitt %d, Zaehler %d, Schiff %s, Abschnittszeiten %s s" % [abschnitt + 1, zaehler, schiff["id"], "/".join(PackedStringArray(_zeiten + ["%d" % roundi(_dauer)]))]


## Flugrichtung ohne Hoehe.
func _kurs_jetzt() -> Basis:
	return Basis(Vector3.UP, _gier)


## Entfernung in Schritten, die sich nicht staendig aendern: Jedes Neuzeichnen der Anzeige kostet Zeit.
func _weit(wo: Vector3) -> String:
	var d := ort.distance_to(wo)
	return "%d m" % (snappedi(roundi(d), 50) if d > 125.0 else snappedi(roundi(d), 25))


func _ringanzeige() -> Array[String]:
	return ["Ring  %d / %d" % [mini(strecke.naechster + 1, strecke.orte.size()), strecke.orte.size()], ""]


## Ergebnis mit Medaille nach Ringquote, Zusammenstoessen und einer Zusatzbedingung fuer Gold.
func _wertung(titel: String, zeilen: Array, gold: bool, funde: int) -> Dictionary:
	if gescheitert:
		return {"titel": "Mission gescheitert", "grund": grund}
	var quote := float(ringe_getroffen) / maxf(ringe_gesamt, 1.0)
	var m := 1
	if quote >= 0.75 and zusammenstoesse <= 8:
		m = 2
	if quote >= 0.9 and zusammenstoesse <= 3 and gold:
		m = 3
	var lohn := roundi((400 + [0, 100, 250, 500][m] + kristalle * 5 + entdeckungen.size() * 150) * [0.8, 1.0, 1.4][Einstellungen.schwierigkeit])
	zeilen.insert(1, ["Ringe", "%d von %d" % [ringe_getroffen, ringe_gesamt]])
	zeilen.insert(2, ["Zusammenstöße", str(zusammenstoesse)])
	zeilen.append(["Entdeckungen", "%d von %d" % [entdeckungen.size(), funde]])
	return {"titel": titel, "medaille": m, "lohn": lohn, "zeilen": zeilen}


## Koerper, der erst spaeter vorkommt: unsichtbar, aber schon beim Laden vorgezeichnet.
func _spaet(netz: String, werte := {}, shader := "netz") -> MeshInstance3D:
	if shader in ["netz", "riese"]:
		werte.merge({"oberflaeche": load("res://grafik/oberflaeche.png")})
	if shader == "netz":
		werte.merge({"streulicht": 0.10})
	var k := _netz(netz, werte, self, shader)
	k.visible = false
	_spaeter_dabei(k)
	return k


## Blinklicht, das auch aus grosser Entfernung zu sehen ist.
func _blinklicht(farbe: Color, wo: Vector3, eltern: Node3D) -> MeshInstance3D:
	var l := Himmel._koerper(QuadMesh.new(), "schein", {"farbe": farbe, "kern": 0.05}, wo, eltern)
	l.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	return l


func _blinken(l: MeshInstance3D, klein := 4.0, takt := 1.4) -> void:
	var g := maxf(klein, ort.distance_to(l.global_position) * 0.045) if fmod(zeit, takt) < 0.3 else 0.01
	l.scale = Vector3.ONE * g / maxf(l.get_parent_node_3d().scale.x, 0.001)


# ---------------------------------------------------------------- Boden

func _gelaende_bauen(name_: String) -> void:
	gelaende = Gelaende.new(name_, Gelaende.WERTE.get(name_, {}))
	add_child(gelaende)


## Haelt das Schiff ueber dem Boden. Vorausschauend dreht es sanft von Haengen weg, streift es doch, prallt es ab.
func _umgebung(delta: float) -> float:
	_unten += delta
	if gelaende == null:
		return 0.0
	gelaende.folgen(ort)
	if im_vorspann or im_abspann:
		return 0.0
	var stoss := 0.0
	var h := gelaende.hoehe(ort.x, ort.z)
	if boden_weich:
		if ort.y < h + 5.0:
			ort.y += minf((h + 5.0 - ort.y) * 1.8, 40.0) * delta
			_ruetteln = maxf(_ruetteln, 0.45)
			_seit_treffer = 0.0
			schild -= 0.03 * delta / float(schiff["schild"])
			if schild <= 0.0:
				_schild_leer()
	elif ort.y < h + 2.6:
		var n := gelaende.normale(ort.x, ort.z)
		ort += n * (h + 2.6 - ort.y) * maxf(n.y, 0.25)
		ort.y = maxf(ort.y, gelaende.hoehe(ort.x, ort.z) + 1.5)
		if _unten > 1.2:
			_unten = 0.0
			stoss = 2.5
			_effekte.splittern(ort + Vector3.DOWN * 2.0, 2.0, 6, zeit)
	var vorn := -lage.z
	if im_looping() and vorn.y > 0.0:
		return stoss
	for t: float in [0.5, 1.1, 1.9]:
		var p := ort + vorn * tempo * t
		var fehlt := gelaende.hoehe(p.x, p.z) + 8.0 - p.y
		if fehlt <= 0.0:
			continue
		var n := gelaende.normale(p.x, p.z)
		var kraft := clampf(fehlt / 14.0, 0.0, 1.0) * (1.9 if t < 1.0 else 1.2) * delta
		# Vor einer Wand zur Seite, vor einem Hang nach oben.
		if n.y < 0.72:
			_kippen(Vector3.UP * signf(vorn.cross(n).y), kraft * 1.1)
		var hoch := vorn.cross(Vector3.UP)
		if hoch.length() > 0.05:
			_kippen(hoch.normalized(), kraft)
	return stoss


func _kippen(achse: Vector3, w: float) -> void:
	lage = (Basis(achse, w) * lage).orthonormalized()
	_nick = asin(clampf(-lage.z.y, -1.0, 1.0))
	_gier = atan2(lage.z.x, lage.z.z)


func _kamera_frei(blick: Transform3D) -> Transform3D:
	if gelaende != null:
		blick.origin.y = maxf(blick.origin.y, gelaende.hoehe(blick.origin.x, blick.origin.z) + 1.2)
	return blick


## Kurs dicht ueber dem Boden: sucht Schritt fuer Schritt den flachsten Weg. drall lenkt ihn in Kurven.
func _bodenkurs(von: Vector3, gier: float, anzahl: int, schritt_: float, ueber: float, drall := 0.35) -> Array[Vector3]:
	var z := RandomNumberGenerator.new()
	z.seed = _keim + anzahl
	var p: Array[Vector3] = []
	var wo := von
	var w := gier
	for i in anzahl:
		var best := w
		var gut := 1e9
		var lust := sin(i * 1.3 + _keim) * drall
		for k in 7:
			var v := w + (k - 3) * 0.17
			var r := Basis(Vector3.UP, v) * Vector3.FORWARD * schritt_
			var h := maxf(gelaende.gipfel(wo.x + r.x, wo.z + r.z, 26.0), gelaende.gipfel(wo.x + r.x * 0.5, wo.z + r.z * 0.5, 14.0) - 8.0)
			var kosten := h + absf(v - w - lust) * 55.0 + absf(wrapf(v - gier, -PI, PI)) * 14.0
			if kosten < gut:
				gut = kosten
				best = v
		w = best
		wo += Basis(Vector3.UP, w) * Vector3.FORWARD * schritt_
		wo.y = gelaende.gipfel(wo.x, wo.z, 24.0) + ueber + z.randf_range(0.0, 9.0)
		p.append(wo)
	# Zu steile Stufen glaetten, indem der tiefere Ring steigt.
	for durch in 2:
		for i in p.size() - 1:
			p[i].y = maxf(p[i].y, p[i + 1].y - schritt_ * 0.28)
			p[i + 1].y = maxf(p[i + 1].y, p[i].y - schritt_ * 0.28)
	return p


# ---------------------------------------------------------------- Heimflug

func _station_bauen() -> void:
	_station = _spaet("station", {"streulicht": 0.05})


## Ringkurs zur Station, die weit voraus wartet.
func _heimkurs(anzahl: int, weit: float, hoehe: float, seitlich := 85.0) -> void:
	_station_hin = _voraus() * Vector3.FORWARD
	_station.visible = true
	_station.basis = Basis.looking_at(_station_hin)
	_station.position = Vector3(ort.x, hoehe, ort.z) + _station_hin * weit
	var rechts := _station_hin.cross(Vector3.UP)
	var tor := _station.position - _station_hin * 120.0
	var p: Array[Vector3] = []
	for i in anzahl:
		var t := (i + 1) / float(anzahl)
		var q := ort.lerp(tor, t) + (rechts * sin(t * 8.5) * seitlich + Vector3.UP * sin(t * 11.0) * 24.0) * (1.0 - t * t)
		if gelaende != null:
			q.y = maxf(q.y, gelaende.gipfel(q.x, q.z, 30.0) + 18.0)
		p.append(q)
	_kurs(p, _station_hin)


## Liefert true, solange noch selbst geflogen wird. Danach gleitet das Schiff von allein in die Station.
func _heimflug_schritt(delta: float) -> bool:
	_station.rotate_object_local(Vector3.BACK, delta * 0.03)
	if not im_abspann:
		if strecke.fertig():
			im_abspann = true
			ziel.clear()
			felder.hoechstens = 12
			Klang.triebwerk(1.0)
		return true
	_abspann_zeit += delta
	var k := 1.0 - exp(-1.8 * delta)
	var achse := _station.position + _station_hin * (ort - _station.position).dot(_station_hin)
	ort = ort.lerp(achse, k)
	_gier = lerp_angle(_gier, atan2(-_station_hin.x, -_station_hin.z), k)
	_nick = lerpf(_nick, 0.0, k)
	if (ort - _station.position).dot(_station_hin) > 8.0:
		_ohne_schiff = true
	if kopf != null:
		kopf.schleier(smoothstep(5.0, 6.0, _abspann_zeit))
	fertig = _abspann_zeit > 6.1
	return false


func _abspann(ende: Transform3D) -> Transform3D:
	if _station == null:
		return _abspann_steigen(ende)
	var rechts := _station_hin.cross(Vector3.UP)
	var platz := _station.position - _station_hin * 104.0 + rechts * 27.0 + Vector3.UP * (13.0 + _abspann_zeit * 0.6)
	var schau := Transform3D(Basis.looking_at((_station.position.lerp(ort, 0.25) - platz).normalized()), platz)
	return ueberblenden(ende, schau, smoothstep(0.0, 1.6, _abspann_zeit))


## Abschluss ohne Station: Das Schiff steigt zum Himmel, die Kamera bleibt zurueck.
var _steig_kamera := Transform3D()


func _steigflug_beginnen() -> void:
	im_abspann = true
	ziel.clear()
	_abspann_zeit = 0.0
	_steig_kamera = Transform3D(_kurs_jetzt(), ort + _kurs_jetzt() * Vector3(14.0, 4.0, -30.0))
	Klang.effekt("schub")


func _steigflug_schritt(delta: float) -> void:
	_abspann_zeit += delta
	_nick = lerpf(_nick, 0.42, 1.0 - exp(-0.9 * delta))
	ort += -lage.z * reise * 1.1 * smoothstep(0.5, 2.5, _abspann_zeit) * delta
	if kopf != null:
		kopf.schleier(smoothstep(5.2, 6.2, _abspann_zeit))
	fertig = _abspann_zeit > 6.3


func _abspann_steigen(ende: Transform3D) -> Transform3D:
	var platz := _steig_kamera.origin
	if gelaende != null:
		platz.y = maxf(platz.y, gelaende.hoehe(platz.x, platz.z) + 4.0)
	var schau := Transform3D(Basis.looking_at((ort - platz).normalized()), platz)
	return ueberblenden(ende, schau, smoothstep(0.0, 1.8, _abspann_zeit))


## Weicher Uebergang zwischen zwei Kamerastellungen.
static func ueberblenden(von: Transform3D, nach: Transform3D, a: float) -> Transform3D:
	return Transform3D(Basis(von.basis.get_rotation_quaternion().slerp(nach.basis.get_rotation_quaternion(), a)), von.origin.lerp(nach.origin, a))

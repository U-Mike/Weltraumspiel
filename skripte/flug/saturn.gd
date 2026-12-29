class_name Saturnflug
extends Flugwelt
## Mission "Eis der Ringe": Abstieg, Eisproben, Daphnis, Eisriese, Heimflug.

## Nach jedem Abschnitt, damit die Mission dort fortgesetzt werden kann.
signal zwischenstand(stand: Dictionary)

enum { ABSTIEG, PROBEN, DAPHNIS, RIESE, HEIMFLUG }
const ABSCHNITTE: Array[String] = ["Abstieg in die Ringe", "Eisproben", "Der Mond Daphnis", "Der Eisriese", "Heimflug"]
const PROBENZAHL := 8
## ruhig: steht still. haufen: von losem Eis umgeben. flieht: treibt davon.
const ARTEN := ["ruhig", "haufen", "flieht", "ruhig", "haufen", "flieht", "haufen", "flieht"]
const RINGDICKE := 34.0
const DAPHNIS_RADIUS := 46.0

var abschnitt := ABSTIEG
var reparaturen: int = [99, 3, 1][Einstellungen.schwierigkeit]
var proben := 0
var entdeckungen: Array[String] = []
var restzeit := 0.0
var grund := ""

var _start := {}
var _dauer := 0.0
var _probe := Sonderziel.new()
var _probe_netz: MeshInstance3D
var _probe_leben := 0.0
var _probe_drift := Vector3.ZERO
var _gut_netz: MeshInstance3D
var _gut_da := false
var _gut_tempo := Vector3.ZERO
var _ereignisse := ["meteore", "ader", "meteore"]
## Der Riese haelt kurz seine Kruste geschlossen und wirft dafuer viele Splitter.
var _zu := 0.0
var _sonde: Node3D
var _sonde_licht: MeshInstance3D
var _piep := 0.0
var _daphnis: MeshInstance3D
var _daphnis_fest := Hindernis.new()
var _wellen: Array[MeshInstance3D] = []
var _riese: Eisriese
var _riese_leben: float = [11.0, 16.0, 23.0][Einstellungen.schwierigkeit]
var _wurf := 4.0
## Sekunden, seit die Probe hinter dem Schiff liegt, und Alter des freigelegten Kerns.
var _verloren := 0.0
var _gut_alter := 0.0
var _zeiten: Array[String] = []
var _ende_riese := 0.0
var _station: MeshInstance3D
var _station_hin := Vector3.FORWARD
var _abspann_zeit := 0.0


func _init(keim := 0, stand := {}) -> void:
	super(keim)
	_start = stand


func _himmel_bauen() -> Himmel:
	return Himmel.new("saturn")


func _felder_bauen() -> Felder:
	return Felder.new(_keim, RINGDICKE)


func _schauplatz() -> void:
	vorspann_dauer = 12.0
	var z := RandomNumberGenerator.new()
	z.seed = _keim
	if z.randf() < 0.5:
		_ereignisse.reverse()
	var platten: Texture2D = load("res://grafik/oberflaeche.png")
	_probe_netz = _netz("fels_b", {}, self, "probe")
	_gut_netz = _netz("kristall", {"leuchten": Color(1.0, 0.72, 0.15), "staerke": 1.5}, self, "probe")
	sonderziele.append(_probe)
	_sonde = Node3D.new()
	add_child(_sonde)
	_netz("sonde", {"oberflaeche": platten, "streulicht": 0.10}, _sonde)
	_sonde_licht = Himmel._koerper(QuadMesh.new(), "schein", {"farbe": Color(1.0, 0.25, 0.15), "kern": 0.05}, Vector3(0, 2.6, 0), _sonde)
	_sonde_licht.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	_daphnis = _netz("daphnis", {"oberflaeche": platten, "farbe": Vector3(0.80, 0.77, 0.72), "muster": 3.0}, self, "riese")
	_daphnis.scale = Vector3.ONE * DAPHNIS_RADIUS
	_daphnis_fest.da = false
	_daphnis_fest.radius = DAPHNIS_RADIUS * 0.98
	hindernisse.append(_daphnis_fest)
	for i in 2:
		var w := MeshInstance3D.new()
		w.mesh = _wellennetz()
		w.material_override = Himmel.material("ringwelle", {"korn": platten})
		w.custom_aabb = AABB(Vector3(0, -60, 0), Vector3(180, 120, 1200))
		add_child(w)
		_wellen.append(w)
	_riese = Eisriese.new(_riese_leben)
	add_child(_riese)
	sonderziele.append_array(_riese.ziele)
	hindernisse.append(_riese.hindernis)
	_station = _netz("station", {"oberflaeche": platten, "streulicht": 0.05}, self)
	for k: Node3D in [_probe_netz, _gut_netz, _sonde, _daphnis, _wellen[0], _wellen[1], _riese, _station]:
		k.visible = false
		_spaeter_dabei(k)
	ort = Vector3(0, 300, 345)
	abschnitt = _start.get("abschnitt", ABSTIEG)
	if abschnitt != ABSTIEG:
		for n: String in ["punkte", "asteroiden", "kristalle", "proben", "zusammenstoesse", "flugzeit", "ringe_getroffen", "ringe_gesamt", "bester_combo", "entdeckungen", "restzeit"]:
			set(n, _start.get(n, get(n)))
		if _start.get("schwierigkeit", -1) == Einstellungen.schwierigkeit:
			reparaturen = _start.get("reparaturen", reparaturen)
		ort = Vector3(0, 24, 0)
		im_vorspann = false
		zeit = vorspann_dauer
		tempo = TEMPO
	_beginnen(abschnitt)


func vorspann_ueberspringen() -> void:
	super()
	if abschnitt == ABSTIEG:
		ort = Vector3(0, 300, -20)


## Alles, was fuer die Fortsetzung noetig ist.
func stand() -> Dictionary:
	var s := {"schwierigkeit": Einstellungen.schwierigkeit, "keim": _keim}
	for n: String in ["abschnitt", "punkte", "asteroiden", "kristalle", "proben", "zusammenstoesse", "flugzeit", "ringe_getroffen", "ringe_gesamt", "bester_combo", "entdeckungen", "restzeit", "reparaturen"]:
		s[n] = get(n)
	return s


## Streifen von der Kante der Luecke nach aussen (x) und am Rand entlang (z).
static func _wellennetz() -> ArrayMesh:
	var p := PackedVector3Array()
	var idx := PackedInt32Array()
	for z in 121:
		for x in 9:
			p.append(Vector3(170.0 * pow(x / 8.0, 1.4), 0, z * 9.8))
			if z < 120 and x < 8:
				var n := z * 9 + x
				idx.append_array([n, n + 1, n + 10, n, n + 10, n + 9])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# ---------------------------------------------------------------- Ablauf

func _beginnen(nr: int) -> void:
	abschnitt = nr
	_dauer = 0.0
	match nr:
		ABSTIEG: _abstieg_beginnen()
		PROBEN: _proben_beginnen()
		DAPHNIS: _daphnis_beginnen()
		RIESE: _riese_beginnen()
		HEIMFLUG: _heimflug_beginnen()
	print("ABSCHNITT %d" % nr)


func _geschafft() -> void:
	_zeiten.append("%d" % roundi(_dauer))
	abschnitt += 1
	zwischenstand.emit(stand())
	Klang.effekt("impuls", 1.6, -8.0)
	_beginnen(abschnitt)


func _ablauf(delta: float) -> void:
	_dauer += delta
	match abschnitt:
		ABSTIEG:
			if strecke.fertig():
				_geschafft()
		PROBEN: _proben_schritt(delta)
		DAPHNIS: _daphnis_schritt()
		RIESE: _riese_schritt(delta)
		HEIMFLUG: _heimflug_schritt(delta)


func zielort() -> Variant:
	match abschnitt:
		PROBEN: return _gut_netz.position if _gut_da else _probe.ort
		RIESE: return _riese.zielpunkt(ort, -lage.z) if _riese.visible else null
	return super()


func _schild_leer() -> void:
	reparaturen -= 1
	if reparaturen < 0:
		grund = "Der Schild ist zusammengebrochen."
		gescheitert = true
		return
	schild = 0.6
	_druckwelle()
	meldung.emit("Notreparatur!" + ("  Noch %d möglich" % reparaturen if reparaturen < 50 else ""), "schlecht")


func _entdeckt(name_: String, punkte_: int) -> void:
	if name_ in entdeckungen:
		return
	entdeckungen.append(name_)
	punkte += punkte_
	meldung.emit("Entdeckung:  %s   +%d" % [name_, punkte_], "gut")
	Klang.effekt("ring", 1.5)


# ---------------------------------------------------------------- 1 Abstieg

func _abstieg_beginnen() -> void:
	var p: Array[Vector3] = []
	for i in 9:
		p.append(Vector3(sin(i * 0.95) * 58.0, lerpf(278.0, 8.0, smoothstep(0.0, 1.0, i / 8.0)), -210.0 - i * 172.0))
	_kurs(p, Vector3.FORWARD)


# ---------------------------------------------------------------- 2 Eisproben

func _proben_beginnen() -> void:
	funk.emit("DR. RENN", "Die grüne Raute zeigt dir die Eisprobe. Flieg hin, der Laser schießt sie von allein auf." if Einstellungen.autofeuer else "Die grüne Raute zeigt dir die Eisprobe. Flieg hin und schieß sie mit OK auf.")
	funk.emit("DR. RENN", "Du bist in der Ringebene. Hier ist alles aus Wassereis, meist nur zehn Meter dick.")
	_naechste_probe()


## Eine Probe, die jemand verpasst hat, taucht wieder vor dem Schiff auf. Niemand muss lange suchen.
func _probe_nachholen(delta: float) -> void:
	var wo: Vector3 = _gut_netz.position if _gut_da else _probe.ort
	if im_looping():
		return # Mitten im Looping liegt alles kurz hinter dem Schiff.
	var r := wo - ort
	_verloren = _verloren + delta if r.dot(-lage.z) < 0.0 and r.length() > 60.0 else 0.0
	if _gut_da or (_verloren < 3.0 and r.length() < 620.0):
		return
	_verloren = 0.0
	_probe.ort = ort + _kurs_jetzt() * Vector3(0, 0, -300.0)
	_probe.ort.y = clampf(ort.y * 0.5, -20.0, 20.0)
	_probe_drift = Vector3.ZERO
	meldung.emit("Neue Eisprobe direkt voraus!", "gut")


## Flugrichtung ohne Hoehe.
func _kurs_jetzt() -> Basis:
	return Basis(Vector3.UP, _gier)


func _naechste_probe() -> void:
	_verloren = 0.0
	var art: String = ARTEN[proben]
	var seite := 1.0 if (proben + _keim) % 2 else -1.0
	var wo := ort + _kurs_jetzt() * Vector3(seite * (60.0 + 8.0 * proben), 0, -320.0)
	wo.y = sin(proben * 2.4 + _keim) * 20.0
	_probe.ort = wo
	_probe.radius = 6.0
	_probe_leben = [7.0, 10.0, 14.0][Einstellungen.schwierigkeit]
	_probe.leben = _probe_leben
	_probe_drift = Vector3.ZERO
	_probe_netz.visible = true
	_probe_netz.transform = Transform3D(Basis.from_scale(Vector3.ONE * 6.0), wo)
	match art:
		"haufen":
			for i in 9:
				var r := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0) + Vector3.UP * (0.8 * sin(i * 2.1))
				felder.stueck(wo + r * 17.0, r * 0.25, 2.0 + 0.5 * (i % 3), zeit + 60.0, false)
			if proben == 1 and Einstellungen.autofeuer:
				funk.emit("DR. RENN", "Diese Probe steckt mitten in losem Eis. OK kurz drücken: Impulswelle!")
		"flieht":
			_probe_drift = _kurs_jetzt() * Vector3(-seite * 6.0, 0, -18.0)
			if proben == 2:
				funk.emit("DR. RENN", "Diese Probe treibt langsam davon. OK halten: Boost!")


func _probe_oeffnen() -> void:
	_probe.leben = 0.0
	_probe_netz.visible = false
	_effekte.blitz(_probe.ort, 14.0, zeit, 0.6, Color(0.3, 0.9, 1.0))
	_effekte.splittern(_probe.ort, 5.0, 14, zeit)
	Klang.effekt("explosion_gross", 1.35, -4.0)
	_gut_da = true
	_gut_alter = 0.0
	_gut_tempo = _probe_drift * 0.4
	_gut_netz.visible = true
	_gut_netz.transform = Transform3D(Basis.from_scale(Vector3.ONE * 2.1), _probe.ort)


func _proben_schritt(delta: float) -> void:
	if _probe.leben > 0.0:
		if _probe_drift != Vector3.ZERO:
			# Sie treibt nur davon, solange das Schiff in der Naehe ist. Weit weg wartet sie.
			_probe.ort += (_probe_drift * clampf((330.0 - ort.distance_to(_probe.ort)) / 100.0, 0.0, 1.0) + Vector3(0, cos(_dauer * 0.9) * 7.0, 0)) * delta
		_probe_netz.position = _probe.ort
		_probe_netz.rotate_y(delta * 0.5)
		if ort.distance_to(_probe.ort) < _probe.radius + 2.0:
			_probe_oeffnen()
			_zusammenstoss(2.0)
	elif _gut_da:
		var zu := ort - _gut_netz.position
		var d := zu.length()
		_gut_netz.rotate_y(delta * 2.5)
		_gut_alter += delta
		# Der Kern kommt von allein heran, nach kurzer Zeit auch von weit weg.
		if d < 85.0 + _gut_alter * 45.0:
			_gut_tempo = _gut_tempo.lerp(zu / maxf(d, 0.1) * (tempo + 55.0), 1.0 - exp(-5.0 * delta))
		_gut_netz.position += _gut_tempo * delta
		if d < 5.0:
			_probe_geborgen()
	_probe_nachholen(delta)
	_sonde_schritt(delta)


func _probe_geborgen() -> void:
	_gut_da = false
	_gut_netz.visible = false
	proben += 1
	_gutschreiben(300)
	boost = minf(1.0, boost + 0.4)
	Klang.effekt("bergung")
	meldung.emit("Eisprobe %d von %d geborgen" % [proben, PROBENZAHL], "gut")
	if proben >= PROBENZAHL:
		_sonde.visible = false
		_geschafft()
		return
	if proben == 1:
		funk.emit("DR. RENN", "Wunderbar! Wie alt die Ringe sind, weiß bis heute niemand genau. Diese Probe hilft uns.")
	elif proben % 2 == 0:
		if _ereignisse.pop_front() == "meteore":
			_meteore()
		else:
			_kristallader()
	elif proben == 3:
		var seite := 1.0 if _keim % 2 else -1.0
		_sonde.position = ort + _kurs_jetzt() * Vector3(seite * 170.0, 0, -300.0)
		_sonde.position.y = 78.0
		_sonde.rotation = Vector3(0.6, 0.4, 0.9)
		_sonde.visible = true
		funk.emit("ZENTRALE", "Nur wenn du magst: %s oben piept etwas. Auf unserer Karte ist da nichts." % ("Rechts" if seite > 0.0 else "Links"))
	_naechste_probe()


## Eine Reihe Kristalle, die zum Einsammeln einlaedt.
func _kristallader() -> void:
	meldung.emit("Kristallader voraus!", "gut")
	for i in Felder.KRISTALLE:
		felder.kristall_setzen(ort + _voraus() * Vector3(sin(i * 0.55) * 22.0, 0, -70.0 - i * 12.0) + Vector3(0, sin(i * 0.4) * 6.0, 0))


## Versteckte alte Raumsonde abseits des Wegs.
func _sonde_schritt(delta: float) -> void:
	if not _sonde.visible:
		return
	_sonde.rotate_object_local(Vector3.UP, delta * 0.15)
	var d := ort.distance_to(_sonde.position)
	var an := fmod(_dauer, 1.4) < 0.25
	_sonde_licht.scale = Vector3.ONE * (maxf(5.0, d * 0.05) if an else 0.01)
	_piep -= delta
	if _piep <= 0.0 and d < 480.0 and not "Verschollene Ringsonde" in entdeckungen:
		_piep = 1.4
		Klang.effekt("signal", 1.0, -4.0 - d * 0.045)
	if d < 45.0 and not "Verschollene Ringsonde" in entdeckungen:
		_entdeckt("Verschollene Ringsonde", 1500)
		funk.emit("ZENTRALE", "Das ist eine alte Ringsonde! Seit Jahrzehnten verschollen. Gut gemacht!")


# ---------------------------------------------------------------- 3 Daphnis

func _daphnis_beginnen() -> void:
	funk.emit("DR. RENN", "Alle Proben an Bord! Vor dir liegt die Keeler-Lücke. Der kleine Mond Daphnis räumt sie frei.")
	funk.emit("DR. RENN", "Seine Schwerkraft zieht den Ringrand zu Wellen hoch. Bleib zwischen den Wellen!")
	var o := ort + _voraus() * Vector3(0, 0, -240.0)
	var p: Array[Vector3] = []
	for i in 13:
		var x := sin(i * 1.15) * (30.0 + 2.0 * i)
		if i == 6 or i == 7:
			x = 66.0
		p.append(Vector3(o.x + x, cos(i * 1.7) * 13.0, o.z - i * 160.0))
	_kurs(p, Vector3.FORWARD)
	var mond := Vector3(o.x - 14.0, 2.0, o.z - 6.5 * 160.0)
	_daphnis.position = mond
	_daphnis.visible = true
	_daphnis_fest.ort = mond
	_daphnis_fest.da = true
	# Der aeussere Rand laeuft langsamer um den Saturn als der Mond, der innere schneller.
	# Darum stehen die Wellen aussen hinter dem Mond und innen vor ihm.
	_wellen[0].transform = Transform3D(Basis.IDENTITY, Vector3(o.x + 92.0, 0, mond.z))
	_wellen[1].transform = Transform3D(Basis(Vector3.UP, PI), Vector3(o.x - 92.0, 0, mond.z))
	for w in _wellen:
		w.visible = true
	himmel.spalt(mond, 92.0, 1500.0)
	felder.gasse = Vector2(o.x, 96.0)
	felder.neu_aufstellen(ort)


func _daphnis_schritt() -> void:
	_daphnis.rotation = Vector3(0.1, _dauer * 0.03, 0)
	if ort.distance_to(_daphnis.position) < DAPHNIS_RADIUS + 15.0:
		_entdeckt("Streifflug an Daphnis", 1000)
	if strecke.fertig():
		_geschafft()


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == ABSTIEG and nr == 3:
		funk.emit("DR. RENN", "Unter dir liegt der A-Ring. Milliarden Eisbrocken, von Staubkorn bis Hausgröße.")
	if abschnitt == DAPHNIS:
		if nr == 2 or nr == 9:
			_meteore(8)
		elif nr == 6:
			funk.emit("ZENTRALE", "Daphnis, nur acht Kilometer groß. Näher war ihm noch niemand.")
	if abschnitt == HEIMFLUG and nr == 4:
		_meteore(7)


# ---------------------------------------------------------------- 4 Eisriese

func _riese_beginnen() -> void:
	Klang.musik("spannung")
	Klang.effekt("warnung")
	funk.emit("DR. RENN", "Notruf! Ein Eisriese hat sich gelöst und treibt genau auf unsere Station zu!")
	funk.emit("ZENTRALE", "Triff die glühenden Schwachstellen. Sie drehen sich mit, warte auf die nächste.")
	restzeit = [225.0, 175.0, 130.0][Einstellungen.schwierigkeit]
	var hin := _voraus() * Vector3.FORWARD
	_riese.aufstellen(Vector3(ort.x, 52.0, ort.z) + hin * 430.0, hin)
	_station.visible = true
	_station.basis = Basis.looking_at(hin)
	_station_hin = hin
	felder.hoechstens = 24
	felder.gasse = Vector2.ZERO
	felder.neu_aufstellen(ort)


func _riese_schritt(delta: float) -> void:
	if _ende_riese > 0.0:
		_ende_riese -= delta
		zeitlupe = move_toward(zeitlupe, 1.0, delta * 0.7)
		if _ende_riese <= 0.0:
			zeitlupe = 1.0
			_geschafft()
		return
	_riese.schritt(delta, zeit, ort)
	if _dauer > 5.0:
		restzeit -= delta
	_station.position = _riese.position + _station_hin * (230.0 + restzeit * 13.0) + Vector3(0, 20, 0)
	_station.rotate_object_local(Vector3.BACK, delta * 0.03)
	_daphnis_weg()
	if restzeit <= 0.0:
		grund = "Der Eisriese hat die Station erreicht."
		gescheitert = true
		return
	if _zu > 0.0:
		_zu -= delta
		for z in _riese.ziele:
			z.offen = false
		if _zu <= 0.0:
			funk.emit("DR. RENN", "Die Schwachstellen liegen wieder frei. Jetzt!")
	_wurf -= delta * (3.2 if _zu > 0.0 else 1.0)
	if _wurf <= 0.0 and ort.distance_to(_riese.position) < 230.0:
		_wurf = [4.2, 3.0, 2.1][Einstellungen.schwierigkeit]
		_werfen()


## Der Riese verliert Splitter, die auf das Schiff zutreiben.
func _werfen() -> void:
	var seite := lage * Vector3(randf_range(-1, 1), randf_range(-0.6, 0.9), 0)
	var von := _riese.position + (seite + (ort - _riese.position).normalized() * 0.7).normalized() * _riese.radius * 0.9
	var t := 3.2
	var nach := ort - lage.z * tempo * t + lage * Vector3(randf_range(-7, 7), randf_range(-5, 5), 0)
	felder.stueck(von, (nach - von) / t, randf_range(1.3, 2.4), zeit + t + 3.0, true)
	Klang.effekt("explosion_klein", 0.7, -10.0)


func _sonder_treffer(nr: int) -> void:
	if nr == 0:
		(_probe_netz.material_override as ShaderMaterial).set_shader_parameter("staerke", 1.0 + 1.2 * (1.0 - _probe.leben / _probe_leben))
		if _probe.leben <= 0.0:
			_probe_oeffnen()
			(_probe_netz.material_override as ShaderMaterial).set_shader_parameter("staerke", 1.0)
		return
	_riese.getroffen()
	var z := sonderziele[nr]
	if z.leben > 0.0:
		return
	_gutschreiben(400)
	_effekte.blitz(z.ort, 26.0, zeit, 0.7)
	_effekte.splittern(z.ort, 7.0, 18, zeit, _station_hin * _riese.tempo * 0.6)
	Klang.effekt("explosion_gross", 0.85, 1.0)
	_ruetteln = maxf(_ruetteln, 0.6)
	var n := _riese.uebrig()
	if n == 0:
		_riese_besiegt()
	elif n == 3:
		meldung.emit("Die Kruste platzt ab!", "gut")
		funk.emit("ZENTRALE", "Er wirft mit Splittern um sich! Schieß sie ab oder weich aus!")
		_zu = 9.0
		_riese.schrumpfen(28.0)
		_zerplatzen(6, 10.0)
	else:
		meldung.emit("Noch %d Schwachstelle%s" % [n, "" if n == 1 else "n"], "gut")


func _zerplatzen(anzahl: int, wucht: float) -> void:
	for i in anzahl:
		var r := Vector3.UP.rotated(-lage.z, TAU * i / anzahl)
		felder.stueck(_riese.position + r * _riese.radius, r * wucht + _station_hin * _riese.tempo, 3.0 + i % 3, zeit + 9.0, false)
		_effekte.splittern(_riese.position + r * _riese.radius * 0.7, 6.0, 8, zeit, _station_hin * _riese.tempo * 0.7)


func _riese_besiegt() -> void:
	var bonus := roundi(restzeit) * 40
	punkte += bonus
	_ende_riese = 2.6
	zeitlupe = 0.25
	_ruetteln = 1.0
	_effekte.blitz(_riese.position, 95.0, zeit, 1.3, Color(0.65, 0.85, 1.0))
	_effekte.blitz(_riese.position, 48.0, zeit, 0.9)
	_zerplatzen(10, 26.0)
	_riese.verschwinden()
	Klang.effekt("explosion_gross", 0.55, 4.0)
	Klang.effekt("impuls", 0.6)
	for i in Felder.KRISTALLE:
		felder.kristall(_riese.position, 1)
	meldung.emit("Eisriese zerstört!   Zeitbonus +%d" % bonus, "gut")


func _daphnis_weg() -> void:
	if _daphnis.visible and _dauer > 14.0:
		_daphnis.visible = false
		_daphnis_fest.da = false
		himmel.spalt(Vector3.ZERO, -1.0, 1.0)
		for w in _wellen:
			w.visible = false


# ---------------------------------------------------------------- 5 Heimflug

func _heimflug_beginnen() -> void:
	Klang.musik("saturn")
	funk.emit("DR. RENN", "Ihr habt uns gerettet! Folge den Ringen nach Hause, die Schleuse ist offen.")
	_station_hin = _voraus() * Vector3.FORWARD
	_station.visible = true
	_station.basis = Basis.looking_at(_station_hin)
	_station.position = Vector3(ort.x, 74.0, ort.z) + _station_hin * 2500.0
	felder.hoechstens = 34
	felder.gasse = Vector2.ZERO
	felder.neu_aufstellen(ort)
	var rechts := _station_hin.cross(Vector3.UP)
	var tor := _station.position - _station_hin * 120.0
	var p: Array[Vector3] = []
	for i in 13:
		var t := (i + 1) / 13.0
		p.append(Vector3(ort.x, lerpf(ort.y, 74.0, t), ort.z).lerp(tor, t) + (rechts * sin(t * 8.5) * 85.0 + Vector3.UP * sin(t * 11.0) * 24.0) * (1.0 - t * t))
		p[-1].y = lerpf(ort.y, 74.0, t) + sin(t * 11.0) * 24.0 * (1.0 - t * t)
	_kurs(p, _station_hin)


func _heimflug_schritt(delta: float) -> void:
	_station.rotate_object_local(Vector3.BACK, delta * 0.03)
	_daphnis_weg()
	if not im_abspann:
		if strecke.fertig():
			im_abspann = true
			ziel.clear()
			felder.hoechstens = 12
			Klang.triebwerk(1.0)
		return
	# Ab hier fliegt das Schiff von allein in die Station.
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


func _abspann(ende: Transform3D) -> Transform3D:
	var rechts := _station_hin.cross(Vector3.UP)
	var platz := _station.position - _station_hin * 104.0 + rechts * 27.0 + Vector3.UP * (13.0 + _abspann_zeit * 0.6)
	var schau := Transform3D(Basis.looking_at((_station.position.lerp(ort, 0.25) - platz).normalized()), platz)
	var a := smoothstep(0.0, 1.6, _abspann_zeit)
	return Transform3D(Basis(ende.basis.get_rotation_quaternion().slerp(schau.basis.get_rotation_quaternion(), a)), ende.origin.lerp(schau.origin, a))


# ---------------------------------------------------------------- Kamera und Anzeige

## Erst der ganze Saturn von weitem, dann ein Schnitt: Das Schiff zieht vorbei und taucht zu den Ringen ab.
func _vorspann(ende: Transform3D) -> Transform3D:
	const SCHNITT := 4.6
	if kopf != null:
		kopf.schleier(clampf(1.0 - absf(zeit - SCHNITT) / 0.35, 0.0, 1.0) if zeit > 1.0 else 0.0)
	if zeit < SCHNITT:
		return fernblick(himmel, zeit * 0.02, 1.0 - zeit * 0.02)
	var platz := Vector3(-4.6, 297.4, 194)
	var schau := Transform3D(Basis.looking_at(Vector3(-0.24, -0.12, -1.0).normalized()), platz)
	var a := smoothstep(6.0, 11.4, zeit)
	return Transform3D(Basis(schau.basis.get_rotation_quaternion().slerp(ende.basis.get_rotation_quaternion(), a)), schau.origin.lerp(ende.origin, a))


## Blick auf den ganzen Planeten samt Ringen, auch fuer Menue und Einweisung.
static func fernblick(h: Himmel, schwenk: float, naehe := 1.0) -> Transform3D:
	var p := h.planet()
	var platz := p + Vector3(0.80, 0.26, 0.60).rotated(Vector3.UP, schwenk).normalized() * 6100.0 * naehe
	return Transform3D(Basis.looking_at(p - platz) * Basis(Vector3.BACK, 0.20), platz)


func begruessung() -> Array:
	if abschnitt != ABSTIEG:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "SATURN"], ["", "Mission:  Eis der Ringe"], ["", ""], ["", ""], # Freie Sicht, waehrend das Schiff vorbeizieht.
		["ZENTRALE", "Willkommen am Saturn. Die Ringe reichen 280.000 Kilometer weit hinaus."],
		["DR. RENN", "Hier Forschungsstation Huygens. Folge den Ringen nach unten, wir brauchen Eisproben."]]


func auftrag() -> String:
	match abschnitt:
		PROBEN:
			var d := ort.distance_to(zielort())
			var weit := "%d m" % (snappedi(roundi(d), 50) if d > 125.0 else snappedi(roundi(d), 25))
			return ("Sammle den goldenen Kern ein   %s" if _gut_da else "Schieß die Eisprobe auf   %s") % weit
		RIESE:
			if _ende_riese > 0.0:
				return ""
			return "Weich den Splittern aus" if _zu > 0.0 else "Triff die glühenden Stellen"
		HEIMFLUG: return "Folge den Ringen zur Station"
	return "Flieg durch den hellen Ring"


## In der Ringebene spielt alles nahe an Hoehe 0.
func hoehe_max() -> float:
	return 120.0 if abschnitt in [PROBEN, DAPHNIS, RIESE] and _dauer > 3.0 else 0.0


func notiz() -> String:
	return "Abschnitt %d, Proben %d, Abschnittszeiten %s s" % [abschnitt + 1, proben, "/".join(PackedStringArray(_zeiten + ["%d" % roundi(_dauer)]))]


func zielmarke() -> Variant:
	return zielort() if abschnitt == PROBEN else null


func anzeige() -> Array[String]:
	match abschnitt:
		PROBEN: return ["Proben  %d / %d" % [proben, PROBENZAHL], ""]
		RIESE: return ["Station  %d s" % ceili(maxf(restzeit, 0.0)), ""]
	return ["Ring  %d / %d" % [mini(strecke.naechster + 1, strecke.orte.size()), strecke.orte.size()], ""]


func grosser_balken() -> Array:
	return ["Eisriese", _riese.rest(_riese_leben)] if abschnitt == RIESE and _ende_riese <= 0.0 else []


func ergebnis() -> Dictionary:
	if gescheitert:
		return {"titel": "Mission gescheitert", "grund": grund}
	var quote := float(ringe_getroffen) / maxf(ringe_gesamt, 1.0)
	var m := 1
	if quote >= 0.75 and zusammenstoesse <= 8:
		m = 2
	if quote >= 0.9 and zusammenstoesse <= 3 and restzeit >= 25.0:
		m = 3
	var lohn := roundi((400 + [0, 100, 250, 500][m] + kristalle * 5 + entdeckungen.size() * 150) * [0.8, 1.0, 1.4][Einstellungen.schwierigkeit])
	return {"titel": "Eis der Ringe", "medaille": m, "rekord_name": "saturn", "lohn": lohn,
		"zeilen": [["Eisproben", "%d von %d" % [proben, PROBENZAHL]], ["Ringe", "%d von %d" % [ringe_getroffen, ringe_gesamt]],
			["Zusammenstöße", str(zusammenstoesse)], ["Station gerettet mit", "%d s Vorsprung" % roundi(restzeit)],
			["Entdeckungen", "%d von 2" % entdeckungen.size()]]}

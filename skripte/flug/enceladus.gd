class_name Enceladusflug
extends Missionsflug
## Mission "Fontaenen aus Eis": Proben mitten aus ausbrechenden Geysiren holen, durch einen Tunnel unter das Eis
## tauchen, eine Messkugel im Ozean absetzen und vor dem aufsteigenden Wasser wieder hinaus.

enum { ANFLUG, FONTAENEN, TUNNEL, AUSBRUCH }
const ABSCHNITTE: Array[String] = ["Anflug auf die Tigerstreifen", "Mitten durch die Fontänen", "Unter das Eis", "Schneller als das Wasser"]
const PROBEN := 5
const RINGWEIT := 135.0
const TUNNELWEIT := 28.0

var _fontaenen: Array[MeshInstance3D] = []
var _quelle := Vector3.ZERO
var _da := false
var _pause := 1.0
## Sekunden, die die Fontaene noch sprueht. Unter 0 ruht sie.
var _spruehen := -1.0
var _kraft := 0.15
var _auftrieb := 0.0
## Nach jedem Fehlversuch wird die naechste Fontaene etwas breiter.
var _hilfe := 0.0
var _tunnel: Tunnel
var _im_tunnel := false
var _eingang := Vector3.ZERO
var _strahl: MeshInstance3D
var _pfeiler: Array[Dictionary] = []
var _seit_wand := 9.0
var _block := 3.0
var _kugel: MeshInstance3D
var _wasser: MeshInstance3D
var _wasser_weg := 0.0
var _rover: MeshInstance3D
var _roverlicht: MeshInstance3D
var _blume: MeshInstance3D
var _hinaus_kamera := Transform3D()


func _himmel_bauen() -> Himmel:
	return Himmel.new("enceladus_boden")


func _felder_bauen() -> Felder:
	return Felder.new(_keim, 0.0, true)


func abschnitte() -> Array[String]:
	return ABSCHNITTE


## Mitte des naechsten Tigerstreifens, dieselbe Formel wie in werkzeuge/gelaende_backen.py.
func _spalte(z: float) -> float:
	var p := TAU * z / 2560.0
	var best := 1e9
	for i in 3:
		var x := 427.0 + 853.0 * i + 70.0 * sin(p + 1.3 * i) + 34.0 * sin(p * 3.0 + 2.1 * i)
		x += 2560.0 * roundf((ort.x - x) / 2560.0)
		if absf(x - ort.x) < absf(best - ort.x):
			best = x
	return best


func _aufbauen() -> void:
	vorspann_dauer = 9.0
	_gelaende_bauen("enceladus")
	var korn := load("res://grafik/oberflaeche.png")
	for i in 3:
		_fontaenen.append(_spaet("saeule", {"korn": korn, "farbe": Color(0.60, 0.82, 1.0)}, "fontaene"))
	_strahl = _spaet("saeule", {"farbe": Color(0.2, 0.7, 1.0)}, "saeule")
	_tunnel_bauen()
	_kugel = _spaet("fels_b", {"leuchten": Color(0.2, 1.0, 0.75), "staerke": 1.6}, "probe")
	_kugel.scale = Vector3.ONE * 7.0
	_wasser = _spaet("fels_a", {"leuchten": Color(0.45, 0.80, 1.0), "staerke": 1.4}, "probe")
	_wasser.scale = Vector3.ONE * 20.0
	_rover = _spaet("rover", {"streulicht": 0.16})
	_rover.scale = Vector3.ONE * 2.4
	_roverlicht = _blinklicht(Color(1.0, 0.6, 0.2), Vector3(0.5, 3.4, -0.9), _rover)
	_blume = _spaet("kristall", {"leuchten": Color(0.95, 0.35, 1.0), "staerke": 1.8}, "probe")
	_blume.scale = Vector3.ONE * 5.5
	ort = Vector3(1290, 330, 2150)


func _tunnel_bauen() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = _keim
	var p: Array[Vector3] = [Vector3.ZERO]
	var gier := 0.0
	for i in 22:
		gier = clampf(gier + z.randf_range(0.25, 0.60) * (1.0 if z.randf() < 0.5 else -1.0), -1.1, 1.1) if i > 0 and i < 20 else gier
		var nick := z.randf_range(-0.42, -0.02) if i > 0 and i < 20 else -0.12
		p.append(p[-1] + Basis.from_euler(Vector3(nick, gier, 0)) * Vector3(0, 0, -132.0))
	_tunnel = Tunnel.new(p, TUNNELWEIT, 85.0, _keim % 50)
	add_child(_tunnel)
	_tunnel.visible = false
	_spaeter_dabei(_tunnel)
	# Eissaeulen quer im Tunnel, immer zwischen zwei Ringen und etwas neben der Mitte.
	var eis := Himmel.material("riese", {"oberflaeche": load("res://grafik/oberflaeche.png"), "farbe": Vector3(0.50, 0.75, 0.92), "muster": 1.5})
	for i in 11:
		var weg := RINGWEIT * (2.5 + i * 1.5)
		var nr := int(weg / Tunnel.SCHRITT)
		var b := Basis.looking_at(_tunnel.richtung(nr)) * Basis(Vector3.BACK, z.randf() * TAU)
		var mitte := _tunnel.punkt(weg) + b.x * z.randf_range(8.0, 12.0)
		var k := MeshInstance3D.new()
		k.mesh = load("res://netze/fels_b.res")
		k.material_override = eis
		k.visibility_range_end = Tunnel.SICHT
		k.transform = Transform3D(b.scaled_local(Vector3(4.2, _tunnel.weiten[nr] * 1.15, 4.2)), mitte)
		_tunnel.add_child(k)
		_pfeiler.append({"mitte": mitte, "achse": b.y})


func _startplatz_mitte() -> void:
	if abschnitt >= TUNNEL:
		_hinein(abschnitt == AUSBRUCH)
	else:
		ort = Vector3(1290, 0, 900)
		ort.x = _spalte(900.0) + 30.0
		ort.y = gelaende.gipfel(ort.x, 900, 60.0) + 40.0


func vorspann_ueberspringen() -> void:
	super()
	if abschnitt == ANFLUG:
		ort = Vector3(1290, 315, 1980)


func _abschnitt_beginnen(nr: int) -> void:
	match nr:
		ANFLUG:
			var p: Array[Vector3] = []
			for i in 11:
				var z := 1810.0 - i * 150.0
				var x := _spalte(z)
				# Die letzten Ringe stehen unten in der Spalte.
				p.append(Vector3(x + sin(i * 1.4 + _keim) * 40.0 * (1.0 - smoothstep(4.0, 7.0, i)), lerpf(290.0, gelaende.hoehe(x, z) + 34.0, smoothstep(0.0, 7.0, i)), z))
			_kurs(p, Vector3.FORWARD)
		FONTAENEN:
			funk.emit("DR. LINDQVIST", "In diesen Spalten lauern Geysire. Sie brechen aus, sobald du nahe kommst.")
			funk.emit("DR. LINDQVIST", "Flieg mitten durch die Fontäne, solange sie sprüht! So fängst du Proben aus dem Ozean darunter.")
			_naechste_fontaene()
			_rover_stellen()
		TUNNEL:
			if not _im_tunnel:
				funk.emit("DR. LINDQVIST", "Salzwasser! Unter dem Eis liegt ein Ozean. Da vorn ist eine Fontäne erloschen, ihr Schlot ist offen.")
				funk.emit("DR. LINDQVIST", "Flieg in den blauen Lichtstrahl. Dort geht es hinein, tief unter das Eis.")
				_eingang_stellen()
		AUSBRUCH:
			Klang.musik("spannung")
			if _dauer == 0.0 and _im_tunnel and strecke != null and strecke.fertig():
				funk.emit("DR. LINDQVIST", "Die Messkugel sendet! Aber der Druck steigt, das Wasser kommt hoch. Raus da, schnell!")
				_wechseln(func() -> void: _hinein(true))


func _abschnitt_schritt(nr: int, delta: float) -> void:
	if _auftrieb > 0.0:
		_auftrieb -= delta
		ort.y += 30.0 * minf(_auftrieb, 1.0) * delta
	match nr:
		ANFLUG:
			if strecke.fertig():
				_geschafft()
		FONTAENEN:
			_fontaenen_schritt(delta)
			_rover_schritt()
		TUNNEL: _tunnel_schritt(delta)
		AUSBRUCH: _ausbruch_schritt(delta)


# ---------------------------------------------------------------- Fontaenen

func _naechste_fontaene() -> void:
	var z := ort.z - 350.0
	var x := _spalte(z)
	_quelle = Vector3(x, gelaende.hoehe(x, z), z)
	_da = true
	_spruehen = -1.0
	for i in 3:
		_fontaenen[i].visible = true


func _fontaenen_schritt(delta: float) -> void:
	_kraft = lerpf(_kraft, 1.0 if _spruehen > 0.0 else 0.12, 1.0 - exp(-(4.0 if _spruehen > 0.0 else 2.0) * delta))
	for i in 3:
		var q := _quelle
		var k := _kraft
		if i > 0: # Zwei weitere spruehen in der Ferne, nur fuers Auge.
			q.z -= 330.0 * i
			q.x = _spalte(q.z)
			q.y = gelaende.hoehe(q.x, q.z)
			k = 0.55 + 0.35 * sin(zeit * 0.5 + i * 2.0)
		_fontaenen[i].transform = Transform3D(Basis.from_scale(Vector3(40.0 + _hilfe, 60.0 + 260.0 * k, 40.0 + _hilfe)), q)
		(_fontaenen[i].material_override as ShaderMaterial).set_shader_parameter("staerke", 0.4 + 1.1 * k)
	if not _da:
		_pause -= delta
		if _pause <= 0.0:
			_naechste_fontaene()
		return
	var r := _quelle - ort
	var flach := Vector2(r.x, r.z).length()
	if _spruehen <= 0.0 and _spruehen > -1.5 and flach < 180.0:
		_spruehen = [9.0, 7.5, 6.0][Einstellungen.schwierigkeit]
		_ruetteln = 0.7
		Klang.effekt("explosion_gross", 0.6, 0.0)
		Klang.effekt("impuls", 0.6, -4.0)
		meldung.emit("Sie bricht aus!  Jetzt hindurch!", "gut")
		for i in 4:
			var w := Vector3(randf_range(-1, 1), randf_range(1.5, 3.0), randf_range(-1, 1)).normalized()
			felder.stueck(_quelle + Vector3.UP * 45.0 + w * 10.0, w * randf_range(9.0, 17.0), randf_range(1.6, 3.0), zeit + 9.0, false)
	elif _spruehen > 0.0:
		_spruehen -= delta
		if flach < 26.0 + _hilfe and -r.y < 200.0:
			_probe_gefangen()
			return
		if _spruehen <= 0.0:
			_spruehen = -2.0
			meldung.emit("Zu spät!  Die nächste wartet schon", "warnung")
	if _spruehen < -1.5 or _vorbei(_quelle, 90.0):
		_hilfe = minf(_hilfe + 8.0, 32.0)
		_naechste_fontaene()


func _probe_gefangen() -> void:
	_da = false
	_pause = 1.0
	_spruehen = -1.0
	zaehler += 1
	_hilfe = 0.0
	_auftrieb = 1.6
	_ruetteln = 1.0
	_gutschreiben(400)
	boost = minf(1.0, boost + 0.5)
	Klang.effekt("bergung")
	_effekte.blitz(ort - lage.z * 14.0, 16.0, zeit, 0.6, Color(0.5, 0.85, 1.0))
	meldung.emit("Eisprobe %d von %d" % [zaehler, PROBEN], "gut")
	if zaehler >= PROBEN:
		_geschafft()
	elif zaehler == 1:
		funk.emit("DR. LINDQVIST", "Prima! Das Wasser schießt so weit ins All, dass daraus ein ganzer Saturnring entsteht.")
	elif zaehler == 3:
		_meteore(6)


func _rover_stellen() -> void:
	var z := ort.z - 1000.0
	var x := _spalte(z) + (100.0 if _keim % 2 else -100.0)
	_rover.position = Vector3(x, gelaende.hoehe(x, z), z)
	_rover.basis = Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 2.4)
	_rover.visible = true


func _rover_schritt() -> void:
	if not _rover.visible:
		return
	_blinken(_roverlicht)
	if ort.distance_to(_rover.position) < 58.0 and _entdeckt("Eingeschneiter Rover", 1500):
		funk.emit("DR. LINDQVIST", "Unser verlorener Rover! Er ist über und über mit frischem Eisschnee bedeckt.")
		Klang.effekt("signal")
	if _rover.position.z > ort.z + 300.0:
		if "Eingeschneiter Rover" in entdeckungen:
			_rover.visible = false
		else:
			_rover_stellen()


# ---------------------------------------------------------------- Tunnel

func _eingang_stellen() -> void:
	var z := ort.z - 420.0
	var x := _spalte(z)
	_eingang = Vector3(x, gelaende.hoehe(x, z), z)
	_strahl.visible = true
	_strahl.transform = Transform3D(Basis.from_scale(Vector3(22.0, 260.0, 22.0)), _eingang)
	for f in _fontaenen:
		f.visible = false


## Hinunter in den Tunnel oder, beim Ausbruch, vom Ende wieder nach oben.
func _hinein(rueckwaerts: bool) -> void:
	_im_tunnel = true
	_strahl.visible = false
	_rover.visible = false
	for f in _fontaenen:
		f.visible = false
	_schauplatz_wechseln(himmel, null)
	himmel.visible = false
	_tunnel.visible = true
	var lang := _tunnel.laenge()
	var p: Array[Vector3] = []
	var n := int((lang - 330.0) / RINGWEIT)
	for i in n:
		p.append(_tunnel.punkt(lang - 330.0 - i * RINGWEIT if rueckwaerts else RINGWEIT * (i + 1)))
	var start := lang - 210.0 if rueckwaerts else 14.0
	var hin := (p[0] - _tunnel.punkt(start)).normalized()
	_versetzen(_tunnel.punkt(start), atan2(-hin.x, -hin.z), asin(hin.y))
	_tunnel.suchen(ort)
	_kurs(p, (p[-1] - p[-2]).normalized())
	_kugel.visible = not rueckwaerts
	_kugel.position = _tunnel.punkt(lang - 130.0)
	var nr := int(lang * 0.52 / Tunnel.SCHRITT)
	var b := Basis.looking_at(_tunnel.richtung(nr))
	_blume.position = _tunnel.punkt(nr * Tunnel.SCHRITT) + b * Vector3(0.75, -0.5, 0).normalized() * (_tunnel.weiten[nr] * 0.80)
	_blume.visible = true
	_wasser_weg = lang - 30.0
	_wasser.visible = rueckwaerts
	if not rueckwaerts:
		funk.emit("DR. LINDQVIST", "Du bist drin! Folge den Ringen durch das Eis und weich den Säulen aus.")


func _tunnel_schritt(delta: float) -> void:
	if not _im_tunnel:
		var r := _eingang - ort
		if Vector2(r.x, r.z).length() < 34.0 and _wechsel < 0.0:
			Klang.effekt("schub", 0.6)
			_wechseln(func() -> void: _hinein(false))
		elif _vorbei(_eingang, 120.0) and _wechsel < 0.0:
			_eingang_stellen()
		return
	_bloecke(delta)
	_blume_schritt()
	_kugel.rotate_y(delta * 0.6)
	if strecke.fertig() and ort.distance_to(_kugel.position) < 34.0:
		_gutschreiben(800)
		Klang.effekt("bergung")
		_effekte.blitz(_kugel.position, 26.0, zeit, 0.8, Color(0.3, 1.0, 0.8))
		_kugel.visible = false
		meldung.emit("Messkugel im Ozean!", "gut")
		_geschafft()


## Eisbrocken loesen sich von der Decke und treiben in die Bahn.
func _bloecke(delta: float) -> void:
	_block -= delta
	if _block > 0.0 or _wechsel >= 0.0:
		return
	_block = [4.0, 2.9, 1.9][Einstellungen.schwierigkeit]
	var l := _tunnel.lage(ort)
	var vor := signf((-lage.z).dot(_tunnel.richtung(int(l[2] / Tunnel.SCHRITT))))
	var weg: float = l[2] + vor * 190.0
	if weg < 90.0 or weg > _tunnel.laenge() - 200.0:
		return
	felder.stueck(_tunnel.punkt(weg) + Vector3(randf_range(-9, 9), 13.0, randf_range(-9, 9)), Vector3(randf_range(-1, 1), -3.0, randf_range(-1, 1)), randf_range(1.8, 3.2), zeit + 9.0, false)


func _blume_schritt() -> void:
	if _blume.visible and ort.distance_to(_blume.position) < 19.0 and _entdeckt("Leuchtende Eisblume", 1500):
		funk.emit("DR. LINDQVIST", "Was leuchtet denn da? So einen Kristall hat noch nie jemand gesehen. Vielleicht lebt hier unten doch etwas!")


## Im Tunnel gelten die Waende statt des Bodens.
func _umgebung(delta: float) -> float:
	if not _im_tunnel:
		return super(delta)
	_seit_wand += delta
	_tunnel.material.set_shader_parameter("mitte", ort)
	if im_abspann:
		return 0.0
	var l := _tunnel.lage(ort)
	var mitte: Vector3 = l[0]
	var weit: float = maxf(l[1], 12.0)
	var r := ort - mitte
	var stoss := 0.0
	if r.length() > weit * 0.86 - 2.0:
		ort = mitte + r.normalized() * (weit * 0.86 - 2.0)
		if _seit_wand > 2.0:
			_seit_wand = 0.0
			stoss = 1.2
			_effekte.splittern(ort + r.normalized() * 2.0, 2.0, 6, zeit)
	var nr := int(l[2] / Tunnel.SCHRITT)
	var hin := _tunnel.richtung(clampi(nr, 0, _tunnel.achse.size() - 1)) * (-1.0 if abschnitt == AUSBRUCH else 1.0)
	var vor := _tunnel.punkt(l[2] + 55.0 * (-1.0 if abschnitt == AUSBRUCH else 1.0))
	# Sanft zurueck in die Mitte und nie verkehrt herum.
	var kraft := smoothstep(0.15, 0.62, r.length() / weit) * 2.3
	if (-lage.z).dot(hin) < 0.25:
		kraft = maxf(kraft, 1.6)
	if kraft > 0.0:
		_hindrehen((vor - ort).normalized(), kraft * delta)
	for p in _pfeiler:
		var q: Vector3 = ort - p["mitte"]
		var a: Vector3 = p["achse"]
		var quer := q - a * q.dot(a)
		if quer.length() < 6.2 and q.length() < 40.0:
			ort += quer.normalized() * (6.2 - quer.length())
			if _seit_wand > 1.2:
				_seit_wand = 0.0
				stoss = 3.0
				_effekte.splittern(ort, 3.0, 10, zeit)
	return stoss


func _kamera_frei(blick: Transform3D) -> Transform3D:
	if not _im_tunnel:
		return super(blick)
	var l := _tunnel.lage(blick.origin, false)
	var r: Vector3 = blick.origin - l[0]
	blick.origin = l[0] + r.limit_length(maxf(l[1] * 0.80 - 1.0, 4.0))
	return blick


# ---------------------------------------------------------------- Ausbruch

func _ausbruch_schritt(delta: float) -> void:
	if im_abspann:
		_steigflug_schritt(delta)
		_fontaenen[0].transform = Transform3D(Basis.from_scale(Vector3(44.0, 620.0, 44.0)), _quelle)
		return
	if _wechsel >= 0.0 or not _im_tunnel:
		return
	_bloecke(delta)
	_blume_schritt()
	var weg: float = _tunnel.lage(ort)[2]
	var vorsprung := _wasser_weg - weg
	# Das Wasser ist etwa so schnell wie das Schiff, holt aber auf, wenn es weit zurueckliegt.
	var v: float = reise * [0.92, 1.0, 1.08][Einstellungen.schwierigkeit] * (1.0 + 0.6 * smoothstep(140.0, 380.0, vorsprung))
	if _dauer > 4.0:
		_wasser_weg -= v * delta
	vorsprung = _wasser_weg - weg
	restzeit = clampf(vorsprung / 260.0, 0.0, 1.0)
	_wasser.position = _tunnel.punkt(_wasser_weg + 16.0)
	_wasser.rotate_x(delta * 1.5)
	var nah := 1.0 - restzeit
	_tunnel.material.set_shader_parameter("ferne", Color(0.02, 0.16, 0.30).lerp(Color(0.20, 0.50, 0.75), nah * nah))
	_ruetteln = maxf(_ruetteln, 0.15 + nah * 0.35)
	if vorsprung < 14.0:
		_wasser_weg = weg + 75.0
		_treffer_licht = 1.0
		_seit_treffer = 0.0
		schild -= ([0.16, 0.24, 0.34][Einstellungen.schwierigkeit] as float) / float(schiff["schild"])
		Klang.effekt("treffer", 0.7)
		meldung.emit("Das Wasser hat dich!  Boost!", "schlecht")
		if schild <= 0.0:
			_schild_leer()
			_wasser_weg = weg + 180.0
	if strecke.fertig():
		var bonus := roundi(restzeit * 1500.0)
		punkte += bonus
		meldung.emit("Geschafft!   Vorsprung +%d" % bonus, "gut")
		_wechseln(_hinaus)


## Mit der Fontaene hinaus ins Freie, vor Saturn.
func _hinaus() -> void:
	_im_tunnel = false
	_tunnel.visible = false
	_wasser.visible = false
	_blume.visible = false
	_schauplatz_wechseln(himmel, find_children("*", "Gelaende", false, false)[0])
	ort = Vector3(1290, 0, 700)
	var x := _spalte(700.0)
	_quelle = Vector3(x, gelaende.hoehe(x, 700.0), 700.0)
	_versetzen(_quelle + Vector3(0, 95.0, -34.0), -0.22, 0.42)
	_fontaenen[0].visible = true
	(_fontaenen[0].material_override as ShaderMaterial).set_shader_parameter("staerke", 1.3)
	gelaende.folgen(ort)
	_steigflug_beginnen()
	var k := _quelle + Vector3(-70.0, 0, 130.0)
	_hinaus_kamera = Transform3D(Basis(), Vector3(k.x, gelaende.gipfel(k.x, k.z, 25.0) + 14.0, k.z))
	funk.emit("DR. LINDQVIST", "Was für ein Ritt! Der Ozean hat dich einfach ausgespuckt. Willkommen zurück!")


func _abspann(ende: Transform3D) -> Transform3D:
	if _hinaus_kamera.origin == Vector3.ZERO:
		return ende
	return Transform3D(Basis.looking_at((ort + Vector3(0, 14, 0) - _hinaus_kamera.origin).normalized()), _hinaus_kamera.origin)


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == ANFLUG:
		if nr == 1:
			funk.emit("DR. LINDQVIST", "Kein Ort im Sonnensystem ist heller. Enceladus wirft fast alles Sonnenlicht zurück.")
		elif nr == 5:
			funk.emit("DR. LINDQVIST", "Die vier großen Spalten heißen Tigerstreifen. Trau dich hinein!")
	elif abschnitt == TUNNEL and nr == 6:
		funk.emit("DR. LINDQVIST", "Über dir liegen jetzt Kilometer von Eis. Unter dir ein Meer, das noch nie jemand gesehen hat.")


func versteck() -> Variant:
	if _rover.visible and abschnitt == FONTAENEN and entdeckungen.is_empty() and ort.distance_to(_rover.position) < 380.0 and _rover.position.z < ort.z:
		return _rover.position + Vector3.UP * 16.0
	if _im_tunnel and abschnitt == TUNNEL and not "Leuchtende Eisblume" in entdeckungen and ort.distance_to(_blume.position) < 100.0:
		return _blume.position.lerp(_tunnel.lage(ort)[0], 0.0) if (_blume.position - ort).dot(_tunnel.richtung(int(_tunnel.lage(ort)[2] / Tunnel.SCHRITT))) > 0.0 else null
	return null


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	var platz := Vector3(1210.0 + zeit * 4.0, 300.0 - zeit * 6.0, 2080.0 - zeit * 10.0)
	var schau := Transform3D(Basis.from_euler(Vector3(deg_to_rad(lerpf(8.0, -8.0, smoothstep(0.5, 5.5, zeit))), deg_to_rad(-20.0), 0)), platz)
	return ueberblenden(schau, ende, smoothstep(5.0, 8.7, zeit))


func begruessung() -> Array:
	if abschnitt != ANFLUG:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "ENCELADUS"], ["", "Mission:  Fontänen aus Eis"], ["DR. LINDQVIST", "Ein Mond, kaum größer als ein Land auf der Erde, und doch voller Rätsel. Folge den Ringen!"]]


func zielort() -> Variant:
	match abschnitt:
		FONTAENEN:
			return Vector3(_quelle.x, maxf(_quelle.y + 95.0, gelaende.gipfel(_quelle.x, _quelle.z, 50.0) + 14.0), _quelle.z) if _da else null
		TUNNEL:
			if not _im_tunnel:
				return _eingang + Vector3.UP * 70.0
			return super() if not strecke.fertig() else _kugel.position
	return null if im_abspann or strecke == null else super()


func zielmarke() -> Variant:
	if abschnitt == TUNNEL and _im_tunnel and strecke != null and not strecke.fertig():
		return null
	return zielort() if abschnitt in [FONTAENEN, TUNNEL] else null


func auftrag() -> String:
	match abschnitt:
		FONTAENEN:
			if not _da:
				return ""
			return "Jetzt mitten durch die Fontäne!   %s" % _weit(_quelle) if _spruehen > 0.0 else "Flieg zur nächsten Fontäne   %s" % _weit(_quelle)
		TUNNEL:
			if not _im_tunnel:
				return "Flieg in den blauen Lichtstrahl   %s" % _weit(_eingang)
			return "Folge den Ringen durch das Eis" if not strecke.fertig() else "Setz die Messkugel ab   %s" % _weit(_kugel.position)
		AUSBRUCH: return "" if im_abspann else "Raus hier!  Boost einsetzen!"
	return "Flieg durch den hellen Ring"


func hoehe_max() -> float:
	return 175.0 if abschnitt == FONTAENEN and _dauer > 3.0 or abschnitt == TUNNEL and not _im_tunnel else 0.0


func anzeige() -> Array[String]:
	if abschnitt == FONTAENEN:
		return ["Proben  %d / %d" % [zaehler, PROBEN], ""]
	if strecke == null:
		return ["", ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	return ["Vorsprung vor dem Wasser", snappedf(restzeit, 0.02)] if abschnitt == AUSBRUCH and _im_tunnel else []


func ergebnis() -> Dictionary:
	return _wertung("Fontänen aus Eis", [["Eisproben", "%d von %d" % [zaehler, PROBEN]], ["Vorsprung vor dem Wasser", "%d %%" % roundi(restzeit * 100.0)]], restzeit > 0.3, 2)

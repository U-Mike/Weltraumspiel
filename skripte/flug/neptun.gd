class_name Neptunflug
extends Missionsflug
## Mission "Sturm am Rand": durch Boeen in die Wolken, fallende Diamanten einsammeln, auf einem Riesensturm
## reiten und die Wetterstation aus seinem Auge holen, bevor es sich schliesst.

enum { ABSTIEG, DIAMANTEN, STURM, AUGE }
const ABSCHNITTE: Array[String] = ["Hinab in den Wind", "Diamantregen", "Ritt auf dem Sturm", "Im Auge des Sturms"]
const BAHN := 430.0
const WAND := 350.0

var _diamantziel: int = [35, 42, 50][Einstellungen.schwierigkeit]
var _boe := 4.0
var _wind := Vector3.ZERO
var _wind_soll := Vector3.ZERO
var _wolke := 1.0
var _wolkenort := Vector3.ZERO
var _vorher_kristalle := 0
## Wand des Sturms: von aussen und von innen gesehen.
var _wirbel: Array[MeshInstance3D] = []
var _wirbel_hoch := 520.0
var _sichtbar := 0.0
var _soll_sichtbar := 1.0
var _wirbel_ort := Vector3.ZERO
var _wirbel_weit := WAND
var _wandung := false
var _eis := 2.0
var _boje: MeshInstance3D
var _bojenlicht: MeshInstance3D
var _geholt := false
var _auge := 1.0
var _riese: MeshInstance3D
var _kugelblitz: MeshInstance3D
var _kugelschein: MeshInstance3D


func _himmel_bauen() -> Himmel:
	return Himmel.new("neptun_wolken")


func _felder_bauen() -> Felder:
	return Felder.new(_keim, 0.0, true)


func abschnitte() -> Array[String]:
	return ABSCHNITTE


func _aufbauen() -> void:
	vorspann_dauer = 9.0
	_gelaende_bauen("neptun")
	boden_weich = true
	var netz := CylinderMesh.new()
	netz.top_radius = 1.0
	netz.bottom_radius = 1.0
	netz.height = 1.0
	netz.radial_segments = 48
	netz.rings = 8
	netz.cap_top = false
	netz.cap_bottom = false
	for s: String in ["sturm", "sturm_innen"]:
		var k := _spaet("saeule", {"korn": load("res://grafik/oberflaeche.png")}, s)
		k.mesh = netz
		k.custom_aabb = AABB(Vector3(-1.6, -0.5, -1.6), Vector3(3.2, 1.0, 3.2))
		_wirbel.append(k)
	_blitze_bauen(Color(0.55, 0.70, 1.0))
	_boje = _spaet("boje", {"streulicht": 0.24})
	_boje.scale = Vector3.ONE * 1.8
	_bojenlicht = _blinklicht(Color(1.0, 0.45, 0.15), Vector3(0, 5.6, 0), _boje)
	_riese = _spaet("kristall", {"leuchten": Color(0.75, 0.92, 1.0), "staerke": 1.7}, "probe")
	_riese.scale = Vector3.ONE * 11.0
	_kugelblitz = _spaet("fels_b", {"leuchten": Color(0.75, 0.80, 1.0), "staerke": 2.4}, "probe")
	_kugelblitz.scale = Vector3.ONE * 5.0
	_kugelschein = _blinklicht(Color(0.55, 0.60, 1.0), Vector3.ZERO, _kugelblitz)
	ort = Vector3(0, 330, 60)


func _startplatz_mitte() -> void:
	ort = Vector3(0, _ueber(0, 0, 60.0), 0)


func vorspann_ueberspringen() -> void:
	super()
	if abschnitt == ABSTIEG:
		ort = Vector3(0, 315, -40)


func _ueber(x: float, z: float, h: float) -> float:
	return gelaende.gipfel(x, z, 40.0) + h


func _abschnitt_beginnen(nr: int) -> void:
	match nr:
		ABSTIEG:
			# Der grosse Sturm ist von Anfang an in der Ferne zu sehen.
			_wirbel_stellen(ort + Vector3(-1150.0, 0, -1900.0))
			_wirbel_weit = 520.0
			_wirbel_hoch = 1500.0
			var p: Array[Vector3] = []
			for i in 11:
				var x := sin(i * 0.85 + _keim) * 70.0
				var z := -210.0 - i * 160.0
				p.append(Vector3(x, maxf(lerpf(300.0, 90.0, smoothstep(0.0, 10.0, i)), _ueber(x, z, 30.0)), z))
			_kurs(p, Vector3.FORWARD)
		DIAMANTEN:
			_wind_soll = Vector3.ZERO
			_soll_sichtbar = 0.0
			funk.emit("DR. FALK", "Da ist er: der Diamantregen! Tief im Neptun wird Kohlenstoff so stark gepresst, dass Diamanten entstehen.")
			funk.emit("DR. FALK", "Flieg mitten durch die glitzernden Schauer und sammle so viele, wie du kannst.")
			felder.kristall_gross = 2.0
			_vorher_kristalle = kristalle
			zaehler = 0
			_wolke = 0.5
			_blitz_pause = 9.0
			var q := ort + _kurs_jetzt() * Vector3(170.0, 0, -900.0)
			_riese.position = Vector3(q.x, _ueber(q.x, q.z, 14.0), q.z)
			_riese.visible = true
		STURM:
			felder.kristall_gross = 1.0
			for k in felder.kristalle:
				k[2] = false
			_blitze_aus()
			Klang.musik("spannung")
			funk.emit("DR. FALK", "Voraus dreht sich ein Sturm, größer als die Erde! Setz dich an seinen Rand und reite mit dem Wind.")
			_wirbel_stellen(ort + _kurs_jetzt() * Vector3(BAHN, 0, -260.0))
			var p: Array[Vector3] = []
			var links := _kurs_jetzt() * Vector3(-BAHN, 0, 0)
			for i in 22:
				var q := _wirbel_ort + Basis(Vector3.UP, -0.36 * i) * links
				q.y = clampf(_ueber(q.x, q.z, 34.0) + sin(i * 1.2 + _keim) * 16.0, 50.0, 190.0)
				p.append(q)
			_kurs(p, (p[-1] - p[-2]).normalized())
			_kugelblitz.visible = true
			_kugelblitz.position = p[6] + (p[6] - _wirbel_ort).normalized() * 75.0
		AUGE:
			if _soll_sichtbar < 1.0 or _sichtbar <= 0.0:
				_wirbel_stellen(ort + _kurs_jetzt() * Vector3(180.0, 0, -300.0))
			funk.emit("DR. FALK", "Jetzt das Schwerste: Hinein in die Mitte! Im Auge des Sturms ist es ganz still.")
			_boje.position = Vector3(_wirbel_ort.x, _ueber(_wirbel_ort.x, _wirbel_ort.z, 45.0), _wirbel_ort.z)
			_boje.visible = true


func _abschnitt_schritt(nr: int, delta: float) -> void:
	_wind_schritt(delta)
	_verstecke_schritt(delta)
	_wirbel_schritt(delta)
	match nr:
		ABSTIEG:
			if strecke.fertig():
				_geschafft()
		DIAMANTEN: _diamanten_schritt(delta)
		STURM: _sturm_schritt(delta)
		AUGE: _auge_schritt(delta)


# ---------------------------------------------------------------- Wind und Diamanten

func _wind_schritt(delta: float) -> void:
	_wind = _wind.lerp(_wind_soll, 1.0 - exp(-1.6 * delta))
	if im_abspann or im_vorspann:
		return
	ort += _wind * delta
	if abschnitt != ABSTIEG:
		return
	_boe -= delta
	if _boe <= 0.0:
		if _wind_soll == Vector3.ZERO:
			_boe = 3.2
			var seite := 1.0 if randf() < 0.5 else -1.0
			_wind_soll = _kurs_jetzt() * Vector3(seite * ([8.0, 11.0, 14.0][Einstellungen.schwierigkeit] as float), 0, 0)
			_ruetteln = maxf(_ruetteln, 0.6)
			Klang.effekt("schub", 0.7, -4.0)
			meldung.emit("Böe von %s!  Gegenlenken" % ("links" if seite > 0.0 else "rechts"), "warnung")
		else:
			_boe = randf_range(3.5, 5.5)
			_wind_soll = Vector3.ZERO


## Ein Schauer: sieben Diamanten auf einer geschwungenen Linie voraus, die langsam sinken.
func _schauer() -> void:
	var gier := sin(zaehler * 0.7 + _keim) * 0.55
	var b := _kurs_jetzt() * Basis(Vector3.UP, gier)
	var bogen := randf_range(-1.0, 1.0)
	for i in 7:
		var q := ort + b * Vector3(sin(i * 0.55) * 34.0 * bogen, 0, -125.0 - i * 15.0)
		q.y = clampf(ort.y, _ueber(q.x, q.z, 30.0), 190.0) + 24.0 + cos(i * 0.8) * 7.0
		felder.kristall_setzen(q)
	_wolkenort = ort + b * Vector3(0, 0, -170.0)
	Klang.effekt("signal", 1.6, -8.0)


func _diamant_ziel() -> Variant:
	var best := 1e9
	var wo: Variant = null
	for k in felder.kristalle:
		if not k[2]:
			continue
		var r: Vector3 = k[0] - ort
		if r.dot(-lage.z) > 8.0 and r.length() < best:
			best = r.length()
			wo = k[0]
	return wo


func _diamanten_schritt(delta: float) -> void:
	_blitze_schritt(delta)
	for k in felder.kristalle:
		if k[2] and ort.distance_to(k[0]) > 32.0:
			k[1] = Vector3(0, -7.0, 0)
			if gelaende.hoehe(k[0].x, k[0].z) > k[0].y:
				k[2] = false
	var neu := kristalle - _vorher_kristalle
	_vorher_kristalle = kristalle
	if neu > 0:
		var alt := zaehler
		zaehler = mini(zaehler + neu, _diamantziel)
		if alt < _diamantziel / 2 and zaehler >= _diamantziel / 2:
			funk.emit("DR. FALK", "Schon die Hälfte! So ein Regen fällt hier vielleicht seit Milliarden Jahren.")
		if zaehler >= _diamantziel:
			restzeit = _dauer
			_gutschreiben(600)
			meldung.emit("Alle Diamanten eingesammelt!", "gut")
			_geschafft()
			return
	_wolke -= delta
	if _wolke <= 0.0 and _diamant_ziel() == null:
		_wolke = 1.0
		_schauer()


func _blitze_aus() -> void:
	for b in _blitze:
		(b["netz"] as MeshInstance3D).visible = false
		b["da"] = true
		b["wann"] = -9.0


# ---------------------------------------------------------------- Sturm

func _wirbel_stellen(wo: Vector3) -> void:
	_wirbel_ort = Vector3(wo.x, -40.0, wo.z)
	_wirbel_weit = WAND
	_wirbel_hoch = 520.0
	_sichtbar = 0.0
	_soll_sichtbar = 1.0


func _wirbel_schritt(delta: float) -> void:
	_sichtbar = move_toward(_sichtbar, _soll_sichtbar, delta * 0.5)
	for i in 2:
		_wirbel[i].visible = _sichtbar > 0.0 and (_vom_auge() < _wirbel_weit * 1.05) == (i == 1)
		_wirbel[i].transform = Transform3D(Basis.from_scale(Vector3(_wirbel_weit, _wirbel_hoch, _wirbel_weit)), _wirbel_ort + Vector3.UP * (480.0 - _wirbel_hoch * 0.5))
		var m: ShaderMaterial = _wirbel[i].material_override
		m.set_shader_parameter("staerke", _sichtbar)
		# Wetterleuchten in der Wand
		m.set_shader_parameter("blitz", maxf(0.0, sin(zeit * 1.7) * sin(zeit * 0.9 + 1.0) - 0.75) * (2.0 + sin(zeit * 40.0)))
	if _sichtbar <= 0.0 or abschnitt < STURM:
		return
	var innen := _vom_auge() < _wirbel_weit
	if innen != _wandung:
		_wandung = innen
		if not im_abspann:
			_ruetteln = 1.0
			Klang.effekt("schub", 0.5, 2.0)


func _vom_auge() -> float:
	return Vector2(ort.x - _wirbel_ort.x, ort.z - _wirbel_ort.z).length()


## Windrichtung am Rand des Wirbels. Er dreht sich von oben gesehen im Uhrzeigersinn.
func _drehwind() -> Vector3:
	return (_wirbel_ort - Vector3(ort.x, _wirbel_ort.y, ort.z)).normalized().cross(Vector3.UP) * -1.0


func _sturm_schritt(delta: float) -> void:
	_wind_soll = _drehwind() * 14.0
	_ruetteln = maxf(_ruetteln, 0.16)
	# Eisbrocken, die der Sturm mitreisst, etwas langsamer als das Schiff.
	_eis -= delta
	if _eis <= 0.0 and _dauer > 4.0:
		_eis = [2.4, 1.7, 1.15][Einstellungen.schwierigkeit]
		var w := -0.36 * randf_range(1.3, 1.7)
		var r := Vector3(ort.x - _wirbel_ort.x, 0, ort.z - _wirbel_ort.z)
		var q := _wirbel_ort + Basis(Vector3.UP, w) * r.normalized() * (BAHN + randf_range(-30, 30))
		q.y = maxf(ort.y + randf_range(-14, 18), _ueber(q.x, q.z, 10.0))
		var hin := Basis(Vector3.UP, w) * _drehwind()
		felder.stueck(q, hin * 14.0, randf_range(2.0, 4.6), zeit + 11.0, false)
	if strecke.fertig():
		_geschafft()


func _auge_schritt(delta: float) -> void:
	if im_abspann:
		_steigflug_schritt(delta)
		return
	_blinken(_bojenlicht, 4.0, 0.9)
	_boje.rotate_y(delta * 0.5)
	if not _geholt:
		_wind_soll = _drehwind() * (10.0 if _vom_auge() > WAND else 0.0)
		if ort.distance_to(_boje.position) < 24.0:
			_geholt = true
			_boje.scale = Vector3.ONE
			_gutschreiben(600)
			Klang.effekt("bergung")
			_effekte.blitz(_boje.position, 18.0, zeit, 0.6, Color(1.0, 0.7, 0.3))
			meldung.emit("Wetterstation am Haken!", "gut")
			funk.emit("DR. FALK", "Du hast sie! Aber das Auge schließt sich! Hinauf und hinaus, den Ringen nach!")
			Klang.effekt("warnung")
			last = 0.92
			var p: Array[Vector3] = []
			var wo := ort
			var g := _gier
			for i in 11:
				g -= 0.17
				wo += Basis(Vector3.UP, g) * Vector3(0, 0, -125.0)
				wo.y = maxf(lerpf(ort.y, 290.0, (i + 1) / 11.0), _ueber(wo.x, wo.z, 26.0))
				p.append(wo)
			_kurs(p, (p[-1] - p[-2]).normalized())
		return
	_wind_soll = Vector3.ZERO
	var platz := ort + lage * Vector3(_rate.x * 2.5, -9.0, -1.0)
	_boje.position = _boje.position.lerp(platz, 1.0 - exp(-9.0 * delta))
	_auge -= delta / ([105.0, 82.0, 62.0][Einstellungen.schwierigkeit] as float)
	_wirbel_weit = lerpf(80.0, WAND, clampf(_auge, 0.0, 1.0))
	_ruetteln = maxf(_ruetteln, 0.15 + 0.3 * (1.0 - _auge))
	if _auge < 0.3 and fmod(_dauer, 1.5) < delta:
		Klang.effekt("warnung", 1.2, -6.0)
	if _auge <= 0.0:
		# Der Sturm ruettelt am Schild, aber noch ist nichts verloren.
		_seit_treffer = 0.0
		_treffer_licht = maxf(_treffer_licht, 0.4)
		schild -= 0.05 * delta / float(schiff["schild"])
		if fmod(_dauer, 4.0) < delta:
			meldung.emit("Der Sturm hat dich!  Schnell hinaus!", "schlecht")
		if schild <= 0.0:
			_schild_leer()
	if strecke.fertig():
		_auge = maxf(_auge, 0.0)
		restzeit = _auge
		var bonus := roundi(_auge * 2000.0)
		punkte += bonus
		meldung.emit("Geschafft!   Vorsprung +%d" % bonus, "gut")
		funk.emit("DR. FALK", "Unglaublich! Jetzt können wir jeden Sturm vorhersagen. Danke, Pilot!")
		last = 1.0
		_steigflug_beginnen()


# ---------------------------------------------------------------- Verstecke

func _verstecke_schritt(delta: float) -> void:
	if _riese.visible:
		_riese.rotate_y(delta * 0.4)
		if ort.distance_to(_riese.position) < 34.0 and _entdeckt("Der Riesendiamant", 1500):
			funk.emit("DR. FALK", "Der ist ja so groß wie ein Haus! Den lassen wir lieber, wo er ist. Aber das glaubt uns keiner.")
			_effekte.blitz(_riese.position, 26.0, zeit, 0.8, Color(0.8, 0.95, 1.0))
		if _vorbei(_riese.position, 300.0):
			if abschnitt == DIAMANTEN and not "Der Riesendiamant" in entdeckungen:
				var q := ort + _kurs_jetzt() * Vector3(-150.0, 0, -700.0)
				_riese.position = Vector3(q.x, _ueber(q.x, q.z, 14.0), q.z)
			else:
				_riese.visible = false
	if _kugelblitz.visible:
		_kugelblitz.scale = Vector3.ONE * (5.0 + sin(zeit * 13.0) * 0.6)
		_kugelblitz.position.y += sin(zeit * 0.9) * 4.0 * delta
		_kugelschein.scale = Vector3.ONE * (5.0 + sin(zeit * 17.0))
		if ort.distance_to(_kugelblitz.position) < 42.0 and _entdeckt("Kugelblitz", 1500):
			funk.emit("DR. FALK", "Ein Kugelblitz! Über so etwas streiten Forscher seit Jahrhunderten. Und du fliegst einfach daran vorbei!")
			boost = 1.0
			Klang.effekt("impuls", 1.4)
		if abschnitt == AUGE and _dauer > 5.0:
			_kugelblitz.visible = false


func versteck() -> Variant:
	if _riese.visible and abschnitt == DIAMANTEN and not "Der Riesendiamant" in entdeckungen and ort.distance_to(_riese.position) < 420.0 and not _vorbei(_riese.position, 0.0):
		return _riese.position + Vector3.UP * 6.0
	if _kugelblitz.visible and abschnitt == STURM and not "Kugelblitz" in entdeckungen and ort.distance_to(_kugelblitz.position) < 200.0 and not _vorbei(_kugelblitz.position, 0.0):
		return _kugelblitz.position
	return null


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == ABSTIEG:
		if nr == 1:
			funk.emit("DR. FALK", "Hier weht der schnellste Wind aller Planeten: über 2000 Kilometer pro Stunde!")
		elif nr == 6:
			funk.emit("DR. FALK", "Ein Jahr auf dem Neptun dauert 165 Erdenjahre. Hier hat noch niemand Geburtstag gefeiert.")
	elif abschnitt == STURM:
		if nr == 5:
			funk.emit("DR. FALK", "Spürst du den Rückenwind? Du bist gerade schneller als je zuvor!")
		elif nr == 14:
			funk.emit("DR. FALK", "Noch eine halbe Runde! Solche Stürme leben hier nur ein paar Jahre, dann lösen sie sich einfach auf.")
			_meteore(6)
	elif abschnitt == AUGE:
		_auge = minf(1.0, _auge + 0.05)


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	var platz := Vector3(-20.0, 300.0 - zeit * 4.0, 40.0 - zeit * 12.0)
	var schau := Transform3D(Basis.from_euler(Vector3(deg_to_rad(lerpf(2.0, -9.0, smoothstep(0.5, 5.5, zeit))), deg_to_rad(28.0), 0)), platz)
	return ueberblenden(schau, ende, smoothstep(5.0, 8.8, zeit))


func begruessung() -> Array:
	if abschnitt != ABSTIEG:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "NEPTUN"], ["", "Mission:  Sturm am Rand"], ["DR. FALK", "Willkommen am windigsten Ort im Sonnensystem. Folge den Ringen hinab, und lass dich nicht wegpusten!"]]


func zielort() -> Variant:
	match abschnitt:
		DIAMANTEN: return _diamant_ziel()
		AUGE:
			if not _geholt:
				return _boje.position
	return null if im_abspann or strecke == null else super()


func zielmarke() -> Variant:
	return zielort() if abschnitt == DIAMANTEN or abschnitt == AUGE and not _geholt else null


func auftrag() -> String:
	match abschnitt:
		DIAMANTEN: return "Flieg durch die glitzernden Diamanten"
		STURM: return "Reite auf dem Sturm, von Ring zu Ring"
		AUGE:
			if im_abspann:
				return ""
			return "Hinaus!  Folge den Ringen nach oben" if _geholt else "Durch die Wolkenwand zur Wetterstation   %s" % _weit(_boje.position)
	return "Flieg durch den hellen Ring"


func hoehe_max() -> float:
	return 205.0 if abschnitt == DIAMANTEN or abschnitt == AUGE and not _geholt else 0.0


func anzeige() -> Array[String]:
	if abschnitt == DIAMANTEN:
		return ["Diamanten  %d / %d" % [zaehler, _diamantziel], ""]
	if strecke == null or abschnitt == AUGE and not _geholt:
		return ["", ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	return ["Auge des Sturms", snappedf(clampf(_auge, 0.0, 1.0), 0.02)] if abschnitt == AUGE and _geholt and not im_abspann else []


func ergebnis() -> Dictionary:
	return _wertung("Sturm am Rand", [["Diamanten", "%d von %d" % [zaehler, _diamantziel]], ["Vorsprung vor dem Sturm", "%d %%" % roundi(restzeit * 100.0)]], restzeit > 0.45, 2)

class_name Mondflug
extends Missionsflug
## Mission "Stille Signale": im Tiefflug ueber den Mond, Messstationen wecken, Drohne einfangen, heim.

enum { ANFLUG, STATIONEN, DROHNE, HEIM }
const ABSCHNITTE: Array[String] = ["Sinkflug", "Die Messstationen", "Die ausgerissene Drohne", "Heimflug im Meteorregen"]
const STATIONENZAHL := 5
## frei: nur ueberfliegen. verschuettet: erst die Brocken wegschiessen.
const ARTEN := ["frei", "verschuettet", "frei", "verschuettet", "verschuettet"]
const WECKWEITE := 42.0

var _netz_station: MeshInstance3D
var _strahl: MeshInstance3D
var _steine: Array[Sonderziel] = []
var _stein_netze: Array[MeshInstance3D] = []
var _ziel_ort := Vector3.ZERO
var _da := false
var _pause := 0.0
var _drohne: MeshInstance3D
var _drohnenlicht: MeshInstance3D
var _drohne_gier := 0.0
var _funkstand := 0.0
var _seit_funk := 0.0
var _lander: MeshInstance3D
var _lander_da := false
var _tief := 0.0
var _einschlag := 6.0


func _himmel_bauen() -> Himmel:
	return Himmel.new("mond_boden")


func _felder_bauen() -> Felder:
	return Felder.new(_keim, 0.0, true)


func abschnitte() -> Array[String]:
	return ABSCHNITTE


func _aufbauen() -> void:
	vorspann_dauer = 9.0
	_gelaende_bauen("mond")
	_netz_station = _spaet("messstation")
	_netz_station.scale = Vector3.ONE * 2.2
	_strahl = _spaet("saeule", {"farbe": Color(0.25, 1.0, 0.5)}, "saeule")
	for i in 3:
		var s := Sonderziel.new()
		sonderziele.append(s)
		_steine.append(s)
		_stein_netze.append(_spaet("fels_b", {"farbe": Vector3(0.40, 0.40, 0.41), "muster": 1.0}, "riese"))
	_drohne = _spaet("drohne", {"streulicht": 0.16})
	_drohne.scale = Vector3.ONE * 1.5
	_drohnenlicht = _blinklicht(Color(1.0, 0.45, 0.2), Vector3(0, 1.2, 0), _drohne)
	_lander = _spaet("landestufe")
	_lander.scale = Vector3.ONE * 1.6
	_station_bauen()
	ort = Vector3(1240, 330, 1500)


func _startplatz_mitte() -> void:
	ort = Vector3(1240, gelaende.gipfel(1240, 1000, 60.0) + 50.0, 1000)


func vorspann_ueberspringen() -> void:
	super()
	ort = Vector3(1240, 330, 1300)


func _abschnitt_beginnen(nr: int) -> void:
	match nr:
		ANFLUG:
			var p := _bodenkurs(Vector3(1240, 0, 1200), 0.0, 10, 165.0, 20.0)
			for i in p.size():
				p[i].y = lerpf(300.0, p[i].y, smoothstep(0.0, 1.0, minf(i / 6.0, 1.0)))
			_kurs(p, (p[-1] - p[-2]).normalized())
		STATIONEN:
			funk.emit("BASIS LUNA", "Unsere Seismometer schweigen seit dem letzten Beben. Flieg dicht über jede Station, dann wacht sie auf.")
			_naechste_station()
		DROHNE:
			funk.emit("BASIS LUNA", "Alle Stationen senden wieder! Aber das Beben hat eine Frachtdrohne aufgeschreckt.")
			funk.emit("BASIS LUNA", "Bleib dicht hinter ihr, bis der Funkbalken voll ist. Dann bekomme ich sie unter Kontrolle.")
			_strahl.visible = false
			_drohne_gier = _gier
			_drohne.position = ort + _kurs_jetzt() * Vector3(0, 0, -150.0)
			_drohne.visible = true
			_funkstand = 0.0
		HEIM:
			Klang.musik("spannung")
			funk.emit("BASIS LUNA", "Achtung, ein Meteorstrom trifft den Mond! Komm nach Hause, schnell!")
			_heimkurs(14, 2500.0, 210.0, 110.0)


func _abschnitt_schritt(nr: int, delta: float) -> void:
	_entdeckungen_suchen(delta)
	match nr:
		ANFLUG:
			if strecke.fertig():
				_geschafft()
		STATIONEN: _stationen_schritt(delta)
		DROHNE: _drohne_schritt(delta)
		HEIM:
			if _heimflug_schritt(delta):
				_einschlaege(delta)


# ---------------------------------------------------------------- Stationen

func _naechste_station() -> void:
	var seite := 1.0 if (zaehler + _keim) % 2 else -1.0
	var w := _kurs_jetzt() * Vector3(seite * (80.0 + 14.0 * zaehler), 0, -450.0)
	_stelle(ort + w)
	_da = true
	if ARTEN[zaehler] == "verschuettet":
		for i in 3:
			var r := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + 0.4) * 9.0
			var s := _steine[i]
			s.radius = 5.0 + i * 0.7
			s.leben = [2.0, 3.0, 5.0][Einstellungen.schwierigkeit] + i
			s.ort = _ziel_ort + r
			s.ort.y = gelaende.hoehe(s.ort.x, s.ort.z) + 3.0
			_stein_netze[i].visible = true
			_stein_netze[i].transform = Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), i * 2.0).scaled(Vector3.ONE * s.radius), s.ort)
		if zaehler == 1:
			funk.emit("BASIS LUNA", "Diese Station liegt unter Geröll. Schieß die drei Brocken weg, dann überflieg sie.")
	if zaehler == 2:
		_lander_da = true
		var q := gelaende.senke(_ziel_ort.x - seite * 260.0, _ziel_ort.z - 60.0, 80.0)
		_lander.position = Vector3(q.x, gelaende.hoehe(q.x, q.y), q.y)
		_lander.visible = true
		funk.emit("BASIS LUNA", "Seltsam, %s von dir glänzt etwas Goldenes im Staub." % ("links" if seite > 0.0 else "rechts"))


func _stelle(wo: Vector3) -> void:
	var q := gelaende.senke(wo.x, wo.z, 70.0)
	_ziel_ort = Vector3(q.x, gelaende.hoehe(q.x, q.y), q.y)
	_netz_station.position = _ziel_ort
	_netz_station.visible = true
	_strahl.visible = true
	_strahl.transform = Transform3D(Basis.from_scale(Vector3(7.0, 210.0, 7.0)), _ziel_ort)


func _steine_da() -> bool:
	return _steine.any(func(s: Sonderziel) -> bool: return s.leben > 0.0)


func _stationen_schritt(delta: float) -> void:
	if not _da:
		_pause -= delta
		if _pause <= 0.0:
			_naechste_station()
		return
	var r := _ziel_ort - ort
	var flach := Vector2(r.x, r.z).length()
	if flach < WECKWEITE and not _steine_da():
		_geweckt()
	elif not im_looping() and r.dot(-lage.z) < 0.0 and flach > 330.0:
		# Verpasste Stationen rufen noch einmal, etwas weiter voraus. Niemand muss zurueckfliegen.
		for i in 3:
			_steine[i].leben = 0.0
			_stein_netze[i].visible = false
		meldung.emit("Die nächste Station liegt voraus", "gut")
		_naechste_station()


func _geweckt() -> void:
	_da = false
	_pause = 1.2
	zaehler += 1
	_gutschreiben(300)
	boost = minf(1.0, boost + 0.4)
	Klang.effekt("bergung")
	Klang.effekt("signal", 1.2)
	_strahl.visible = false
	_effekte.blitz(_ziel_ort + Vector3.UP * 11.0, 12.0, zeit, 0.6, Color(0.3, 1.0, 0.5))
	meldung.emit("Station %d von %d sendet wieder" % [zaehler, STATIONENZAHL], "gut")
	if zaehler >= STATIONENZAHL:
		_geschafft()
	elif zaehler == 1:
		funk.emit("BASIS LUNA", "Erste Daten kommen an. Auf dem Mond hallt ein Beben bis zu einer Stunde nach.")
	elif zaehler == 3:
		_meteore(7)


func _sonder_treffer(nr: int) -> void:
	var s := _steine[nr]
	(_stein_netze[nr].material_override as ShaderMaterial).set_shader_parameter("risse", 1.0 - s.leben / 7.0)
	if s.leben > 0.0:
		return
	_stein_netze[nr].visible = false
	_effekte.blitz(s.ort, 12.0, zeit)
	_effekte.splittern(s.ort, s.radius, 12, zeit)
	Klang.effekt("explosion_gross", 1.1, -2.0)
	_gutschreiben(100)
	felder.kristall(s.ort + Vector3.UP * 4.0, 1)
	if not _steine_da():
		meldung.emit("Station liegt frei!", "gut")


# ---------------------------------------------------------------- Drohne

func _drohne_schritt(delta: float) -> void:
	var d := ort.distance_to(_drohne.position)
	# Sie weicht in Boegen aus und nimmt Ruecksicht: Wer zurueckfaellt oder abdreht, hat sie bald wieder vor der Nase.
	var v := reise * (1.18 if d < 80.0 else (0.95 if d < 130.0 else (0.6 if d < 190.0 else 0.3)))
	var r := _drohne.position - ort
	var daneben := wrapf(atan2(-r.x, -r.z) - _gier, -PI, PI)
	_drohne_gier += (sin(_dauer * 0.55) * 0.42 + sin(_dauer * 0.23 + 1.0) * 0.2) * delta
	if absf(daneben) > 0.45 or d > 190.0:
		var soll_ort := ort + _kurs_jetzt() * Vector3(0, 0, -150.0) - _drohne.position
		_drohne_gier = lerp_angle(_drohne_gier, atan2(-soll_ort.x, -soll_ort.z), 1.0 - exp(-2.2 * delta))
		v = maxf(v, reise * 1.25)
	var hin := Basis(Vector3.UP, _drohne_gier)
	var p := _drohne.position - hin.z * v * delta
	var vor := p - hin.z * 70.0
	var soll := maxf(gelaende.gipfel(p.x, p.z, 18.0), gelaende.hoehe(vor.x, vor.z)) + 17.0 + sin(_dauer * 0.8) * 6.0
	p.y = lerpf(p.y, soll, 1.0 - exp(-1.6 * delta))
	_drohne.position = p
	_drohne.basis = (hin * Basis(Vector3.BACK, sin(_dauer * 0.55) * 0.4)).scaled(Vector3.ONE * 1.5)
	_blinken(_drohnenlicht, 5.0, 0.7)
	var nah := d < 150.0
	_seit_funk = 0.0 if nah else _seit_funk + delta
	_funkstand = clampf(_funkstand + (delta / [16.0, 22.0, 28.0][Einstellungen.schwierigkeit] if nah else (-delta / 90.0 if _seit_funk > 3.0 else 0.0)), 0.0, 1.0)
	if d > 600.0:
		_drohne.position = ort + _kurs_jetzt() * Vector3(0, 0, -200.0)
		_drohne_gier = _gier
	if _funkstand >= 1.0:
		_gutschreiben(600)
		Klang.effekt("bergung")
		meldung.emit("Drohne unter Kontrolle!", "gut")
		funk.emit("BASIS LUNA", "Ich hab sie! Sie fliegt jetzt brav nach Hause.")
		_effekte.blitz(_drohne.position, 14.0, zeit, 0.7, Color(0.3, 1.0, 0.6))
		_geschafft()


# ---------------------------------------------------------------- Heimflug

func _einschlaege(delta: float) -> void:
	if _drohne.visible:
		_drohne.position += (-lage.z * reise * 0.4 + Vector3.UP * 30.0) * delta
		_drohne.visible = _dauer < 8.0
	_einschlag -= delta
	if _einschlag > 0.0:
		return
	_einschlag = randf_range(0.5, 1.3)
	# Einschlaege im Gelaende ringsum, dazu ab und zu Meteore quer ueber die Bahn.
	var q := ort + _kurs_jetzt() * Vector3(randf_range(-260, 260), 0, randf_range(-520, -180))
	q.y = gelaende.hoehe(q.x, q.z) + 4.0
	_effekte.blitz(q, randf_range(18.0, 34.0), zeit, 0.5)
	_effekte.splittern(q, 7.0, 10, zeit, Vector3.UP * 16.0)
	Klang.effekt("explosion_gross", randf_range(0.6, 0.8), -9.0)


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == ANFLUG and nr == 2:
		funk.emit("BASIS LUNA", "Der Mond hat keine Luft. Darum ist sein Himmel auch am Tag schwarz.")
	if abschnitt == HEIM and nr in [3, 7, 11]:
		_meteore(8)


func _entdeckungen_suchen(delta: float) -> void:
	if _lander_da and ort.distance_to(_lander.position) < 55.0 and _entdeckt("Altes Landegerät", 1500):
		funk.emit("BASIS LUNA", "Eine Landestufe aus der Zeit der ersten Mondflüge! Ohne Wind liegt hier jede Spur noch wie am ersten Tag.")
	_tief = _tief + delta if ort.y - gelaende.hoehe(ort.x, ort.z) < 13.0 and _unten > 3.0 else 0.0
	if _tief > 4.0:
		_entdeckt("Staubflieger: 4 Sekunden im Tiefflug", 800)


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	# Weiter Blick ueber die Krater mit der Erde am Himmel, dann zieht das Schiff dicht unter der Kamera hindurch.
	var platz := Vector3(1250, 346.0 - zeit * 3.0, 1430.0 - zeit * 6.0)
	var schau := Transform3D(Basis.from_euler(Vector3(deg_to_rad(lerpf(-13.0, -9.0, smoothstep(0.0, 5.0, zeit))), deg_to_rad(-9.0), 0)), platz)
	return ueberblenden(schau, ende, smoothstep(5.4, 8.8, zeit))


func begruessung() -> Array:
	if abschnitt != ANFLUG:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "MOND"], ["", "Mission:  Stille Signale"], ["BASIS LUNA", "Willkommen am Mond, Pilot. Folge den Ringen hinunter in die Täler."]]


func zielort() -> Variant:
	match abschnitt:
		STATIONEN:
			if not _da:
				return null
			for s in _steine:
				if s.leben > 0.0 and ort.distance_to(s.ort) < 200.0:
					return s.ort
			return _ziel_ort + Vector3.UP * 22.0
		DROHNE: return _drohne.position
	return super()


func zielmarke() -> Variant:
	return zielort() if abschnitt in [STATIONEN, DROHNE] else null


func auftrag() -> String:
	match abschnitt:
		STATIONEN:
			if not _da:
				return ""
			return ("Schieß die Brocken weg   %s" if _steine_da() else "Flieg dicht über die Station   %s") % _weit(_ziel_ort)
		DROHNE: return "Bleib dicht hinter der Drohne   %s" % _weit(_drohne.position)
		HEIM: return "Folge den Ringen zur Station"
	return "Flieg durch den hellen Ring"


func hoehe_max() -> float:
	return 190.0 if abschnitt in [STATIONEN, DROHNE] and _dauer > 3.0 else 0.0


func anzeige() -> Array[String]:
	match abschnitt:
		STATIONEN: return ["Stationen  %d / %d" % [zaehler, STATIONENZAHL], ""]
		DROHNE: return ["", ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	return ["Funkverbindung", snappedf(_funkstand, 0.02)] if abschnitt == DROHNE else []


func ergebnis() -> Dictionary:
	return _wertung("Stille Signale", [["Messstationen", "%d von %d" % [zaehler, STATIONENZAHL]]], true, 2)

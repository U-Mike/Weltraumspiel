class_name Jupiterflug
extends Missionsflug
## Mission "Tauchgang im Riesen": vorbei an Io, hinab in die Wolken, verlorene Datenkapseln nach
## Signalstaerke suchen, die Sonde bergen und gegen den Druck wieder hinauf.

enum { ANFLUG, SUCHE, SONDE, AUFSTIEG }
const ABSCHNITTE: Array[String] = ["Anflug auf Jupiter", "Signale im Wolkenmeer", "Die verlorene Sonde", "Zurück ans Licht"]
const KAPSELN := 5
const SICHT := 340.0

var _himmel_oben: Himmel
var _himmel_unten: Himmel
var _boden: Gelaende
var _abtauchen := 0.0
var _kapsel: MeshInstance3D
var _kapsel_da := false
var _gesucht := 0.0
var _staerke := 0.0
var _piep := 0.0
var _pause := 1.0
var _sonde: MeshInstance3D
var _sondenlicht: MeshInstance3D
var _am_haken := false
var _huelle := 1.0
var _ballon: MeshInstance3D
var _ballonlicht: MeshInstance3D
var _mond: MeshInstance3D
var _mond_fest := Hindernis.new()
## Blitze: Netz, Ort, Zeitpunkt des Einschlags, schon eingeschlagen
var _blitze: Array[Dictionary] = []
var _blitz_pause := 4.0


func _himmel_bauen() -> Himmel:
	_himmel_oben = Himmel.new("jupiter")
	return _himmel_oben


func abschnitte() -> Array[String]:
	return ABSCHNITTE


func _aufbauen() -> void:
	vorspann_dauer = 9.5
	felder.hoechstens = 26
	felder.frei_ort = Vector3(0, 0, 40)
	_himmel_unten = Himmel.new("jupiter_wolken")
	add_child(_himmel_unten)
	_himmel_unten.visible = false
	_spaeter_dabei(_himmel_unten)
	himmel.leuchten()
	_boden = Gelaende.new("jupiter", Gelaende.WERTE["jupiter"])
	add_child(_boden)
	_boden.folgen(Vector3.ZERO)
	_boden.visible = false
	_spaeter_dabei(_boden)
	_kapsel = _spaet("kapsel", {"streulicht": 0.2})
	_ballon = _spaet("kapsel", {"streulicht": 0.2})
	_ballon.scale = Vector3.ONE * 2.2
	_ballonlicht = _blinklicht(Color(1.0, 0.7, 0.2), Vector3(0, -1.6, 0), _ballon)
	_sonde = _spaet("sonde", {"streulicht": 0.2})
	_sonde.scale = Vector3.ONE * 1.3
	_sondenlicht = _blinklicht(Color(1.0, 0.25, 0.15), Vector3(0, 2.6, 0), _sonde)
	_mond = _spaet("daphnis", {"farbe": Vector3(0.52, 0.42, 0.36), "muster": 3.0}, "riese")
	_mond.scale = Vector3.ONE * 38.0
	_mond_fest.radius = 37.0
	_mond_fest.da = false
	hindernisse.append(_mond_fest)
	for i in 3:
		_blitze.append({"netz": _spaet("saeule", {"farbe": Color(0.62, 0.55, 1.0)}, "saeule"), "ort": Vector3.ZERO, "wann": -1.0, "da": true})
	ort = Vector3(0, 0, 60)


func _startplatz_mitte() -> void:
	_unten_ankommen()
	ort = Vector3(0, 60, 0)


## Wechsel vom All in die Wolken, hinter dunklem Bild.
func _unten_ankommen() -> void:
	felder.leeren()
	_himmel_oben.visible = false
	_himmel_unten.visible = true
	himmel = _himmel_unten
	himmel.leuchten()
	gelaende = _boden
	_boden.visible = true
	boden_weich = true
	_mond.visible = false
	_mond_fest.da = false
	if strecke != null:
		strecke.queue_free()
		strecke = null


func _abschnitt_beginnen(nr: int) -> void:
	match nr:
		ANFLUG:
			var p: Array[Vector3] = []
			for i in 9:
				p.append(Vector3(sin(i * 0.8 + _keim) * 55.0 + i * i * 3.0, -i * 7.0 + sin(i * 1.4) * 20.0, -170.0 - i * 160.0))
			_kurs(p, (p[-1] - p[-2]).normalized())
			_mond.position = p[5] + Vector3(-125.0, 12.0, -60.0)
			_mond.visible = true
			_mond_fest.ort = _mond.position
			_mond_fest.da = true
		SUCHE:
			funk.emit("DR. OKORO", "Unsere Sonde ist zerbrochen. Fünf Datenkapseln treiben an Ballons durch die Wolken.")
			funk.emit("DR. OKORO", "Der Balken oben zeigt ihr Funksignal. Dreh das Schiff dorthin, wo er wächst!")
			_pause = 2.0
			_blitz_pause = 14.0
			var q := ort + _kurs_jetzt() * Vector3(-190.0, 0, -760.0)
			_ballon.position = Vector3(q.x, _boden.gipfel(q.x, q.z, 40.0) + 45.0, q.z)
			_ballon.visible = true
		SONDE:
			funk.emit("DR. OKORO", "Alle Daten da! Und ich empfange die Sonde selbst! Hol sie, bevor sie versinkt.")
			_sonde_stellen()
		AUFSTIEG:
			Klang.musik("spannung")
			_am_haken = true
			_sonde.visible = true
			last = 0.82
			_huelle = 1.0
			_blitz_pause = 5.0
			funk.emit("DR. OKORO", "Sie hängt am Haken! Ihre Hülle hält den Druck nicht mehr lange aus. Hinauf, den Ringen nach!")
			var p: Array[Vector3] = []
			var hin := _voraus()
			for i in 13:
				var q := ort + hin * Vector3(sin(i * 0.95 + _keim) * 80.0, 0, -190.0 - i * 165.0)
				q.y = maxf(_boden.gipfel(q.x, q.z, 40.0) + 26.0, lerpf(ort.y, 250.0, i / 12.0) + sin(i * 1.5) * 16.0)
				p.append(q)
			_kurs(p, hin * Vector3.FORWARD)


func _abschnitt_schritt(nr: int, delta: float) -> void:
	if gelaende != null and not im_abspann:
		_blitze_schritt(delta)
		_ballon_schritt()
	match nr:
		ANFLUG:
			if _mond.visible and ort.distance_to(_mond.position) < 78.0 and _entdeckt("Unbekannter Kleinmond", 1200):
				funk.emit("DR. OKORO", "Der steht in keiner Liste! Jupiter hat fast hundert bekannte Monde. Jetzt einen mehr!")
			if strecke.fertig():
				_eintauchen(delta)
		SUCHE: _suche_schritt(delta)
		SONDE: _sonde_schritt(delta)
		AUFSTIEG: _aufstieg_schritt(delta)


func _eintauchen(delta: float) -> void:
	if _abtauchen == 0.0:
		funk.emit("DR. OKORO", "Hitzeschild hält. Du tauchst jetzt in die Atmosphäre ein!")
		Klang.effekt("schub", 0.6)
	_abtauchen += delta
	_ruetteln = maxf(_ruetteln, 0.75)
	if kopf != null:
		kopf.schleier(smoothstep(1.2, 2.2, _abtauchen))
	if _abtauchen > 2.4:
		_unten_ankommen()
		ort = Vector3(0, 175, 0)
		lage = Basis.from_euler(Vector3(-0.28, 0, 0))
		_gier = 0.0
		_nick = -0.28
		_kamera_lage = lage
		_geschafft()


# ---------------------------------------------------------------- Kapseln

func _kapsel_stellen(nochmal := false) -> void:
	var seite := 1.0 if (zaehler + _keim) % 2 else -1.0
	var r := _kurs_jetzt() * Basis(Vector3.UP, seite * (0.2 if nochmal else 0.55 + 0.18 * (zaehler % 3))) * Vector3(0, 0, -330.0 if nochmal else -560.0)
	var q := ort + r
	_kapsel.position = Vector3(q.x, maxf(_boden.gipfel(q.x, q.z, 40.0) + 24.0, 0.0), q.z)
	_kapsel.visible = false
	_kapsel_da = true
	_gesucht = 99.0 if nochmal else 0.0


func _suche_schritt(delta: float) -> void:
	if kopf != null and _abtauchen > 0.0:
		_abtauchen = maxf(0.0, _abtauchen - delta * 1.6)
		kopf.schleier(clampf(_abtauchen, 0.0, 1.0))
	if not _kapsel_da:
		_pause -= delta
		if _pause <= 0.0:
			_kapsel_stellen()
		return
	_gesucht += delta
	var r := _kapsel.position - ort
	var d := r.length()
	var w := (-lage.z).angle_to(r)
	_staerke = clampf((1.0 - w / 2.4) * (1.15 - 0.55 * clampf(d / 700.0, 0.0, 1.0)), 0.04, 1.0)
	_piep -= delta
	if _piep <= 0.0:
		_piep = lerpf(1.7, 0.28, _staerke)
		Klang.effekt("signal", lerpf(0.7, 1.5, _staerke), -9.0)
	if not _kapsel.visible and d < SICHT:
		_kapsel.visible = true
		Klang.effekt("ring", 1.4)
		meldung.emit("Kapsel in Sicht!", "gut")
	_kapsel.position.y += sin(zeit * 0.9) * 1.5 * delta
	if d < 21.0:
		_kapsel_da = false
		_kapsel.visible = false
		zaehler += 1
		_pause = 2.0
		_gutschreiben(400)
		boost = minf(1.0, boost + 0.5)
		Klang.effekt("bergung")
		_effekte.blitz(_kapsel.position, 13.0, zeit, 0.5, Color(0.3, 1.0, 0.7))
		meldung.emit("Datenkapsel %d von %d geborgen" % [zaehler, KAPSELN], "gut")
		if zaehler == 1:
			funk.emit("DR. OKORO", "Hervorragend! Hier unten weht der Wind mit 400 Kilometern pro Stunde und mehr.")
		if zaehler >= KAPSELN:
			_geschafft()
	elif not im_looping() and (r.dot(-lage.z) < 0.0 and d > 330.0 or d > 900.0):
		_kapsel_stellen(true) # Zu weit daneben: Das naechste Signal kommt wieder von vorn.


func _geortet() -> bool:
	return _kapsel_da and (_kapsel.visible or _gesucht > [9.0, 14.0, 22.0][Einstellungen.schwierigkeit])


# ---------------------------------------------------------------- Sonde

func _sonde_stellen() -> void:
	var q := ort + _kurs_jetzt() * Vector3(60.0, 0, -520.0)
	_sonde.position = Vector3(q.x, maxf(_boden.gipfel(q.x, q.z, 40.0) + 20.0, -10.0), q.z)
	_sonde.visible = true


func _sonde_schritt(delta: float) -> void:
	_sonde.rotate_y(delta * 0.6)
	_sonde.position.y += (-1.2 + sin(zeit) * 1.0) * delta
	_sonde.position.y = maxf(_sonde.position.y, _boden.hoehe(_sonde.position.x, _sonde.position.z) + 9.0)
	_blinken(_sondenlicht, 5.0, 0.9)
	var r := _sonde.position - ort
	if r.length() < 24.0:
		_gutschreiben(500)
		Klang.effekt("bergung")
		_effekte.blitz(_sonde.position, 14.0, zeit, 0.6, Color(0.3, 1.0, 0.7))
		meldung.emit("Sonde am Haken!", "gut")
		_geschafft()
	elif not im_looping() and r.dot(-lage.z) < 0.0 and r.length() > 320.0:
		_sonde_stellen()


func _aufstieg_schritt(delta: float) -> void:
	# Die Sonde haengt am unsichtbaren Schleppstrahl unter dem Schiff und pendelt nach.
	var platz := ort + lage * Vector3(_rate.x * 2.5, -6.5, -2.0)
	_sonde.position = platz if _dauer < 0.1 else _sonde.position.lerp(platz, 1.0 - exp(-9.0 * delta))
	_sonde.basis = (lage * Basis.from_euler(Vector3(0.2, zeit * 0.3, _roll * 1.5))).scaled(Vector3.ONE * 1.1)
	_blinken(_sondenlicht, 2.0, 0.6)
	if im_abspann:
		last = 1.0
		_steigflug_schritt(delta)
		return
	# Kurz vor dem Ende wird sie langsamer schwach, das haelt es spannend, aber schaffbar.
	_huelle -= delta / [210.0, 155.0, 100.0][Einstellungen.schwierigkeit] * (0.6 if _huelle < 0.25 else 1.0)
	if _huelle < 0.25 and int(_dauer) % 3 == 0 and fmod(_dauer, 1.0) < delta:
		Klang.effekt("warnung", 1.2, -6.0)
	if _huelle <= 0.0:
		_scheitern("Die Hülle der Sonde hat dem Druck nicht standgehalten.")
	elif strecke.fertig():
		restzeit = _huelle
		punkte += roundi(_huelle * 2000.0)
		meldung.emit("Geschafft!   Hülle heil +%d" % roundi(_huelle * 2000.0), "gut")
		_steigflug_beginnen()


func _ballon_schritt() -> void:
	if not _ballon.visible:
		return
	_blinken(_ballonlicht)
	if ort.distance_to(_ballon.position + Vector3.UP * 14.0) < 50.0 and _entdeckt("Uralter Wetterballon", 1500):
		funk.emit("DR. OKORO", "Den hat jemand vor Jahrzehnten hier ausgesetzt. Und er fliegt immer noch!")
	if ort.distance_to(_ballon.position) > 1400.0:
		_ballon.visible = false


# ---------------------------------------------------------------- Blitze

## Eine blasse Saeule zeigt, wo es gleich einschlaegt.
func _blitze_schritt(delta: float) -> void:
	_blitz_pause -= delta
	for b in _blitze:
		var n: MeshInstance3D = b["netz"]
		var m: ShaderMaterial = n.material_override
		var bis: float = b["wann"] - zeit
		if b["da"]:
			if bis < -0.35:
				n.visible = false
				if _blitz_pause <= 0.0:
					_blitz_pause = randf_range(1.6, 3.0) * [1.5, 1.0, 0.75][Einstellungen.schwierigkeit]
					var weit := tempo * randf_range(1.9, 2.6)
					var p := ort + _kurs_jetzt() * Vector3(randf_range(-45, 45), 0, -weit)
					b["ort"] = Vector3(p.x, -160.0, p.z)
					b["wann"] = zeit + 1.7
					b["da"] = false
					n.visible = true
			else:
				m.set_shader_parameter("staerke", 9.0 * (1.0 - (-bis / 0.35)))
		else:
			n.transform = Transform3D(Basis.from_scale(Vector3(9.0, 620.0, 9.0)), b["ort"])
			m.set_shader_parameter("staerke", 0.5 + 0.35 * sin(zeit * 30.0))
			if bis <= 0.0:
				b["da"] = true
				n.transform = Transform3D(Basis.from_scale(Vector3(3.0, 900.0, 3.0)), b["ort"])
				Klang.effekt("explosion_gross", randf_range(1.1, 1.5), -3.0)
				var q := Vector2(ort.x - b["ort"].x, ort.z - b["ort"].z).length()
				_ruetteln = maxf(_ruetteln, 1.0 - q / 90.0)
				if q < 12.0:
					_zusammenstoss(5.0)
					if _am_haken:
						_huelle -= 0.08
					meldung.emit("Blitzschlag!", "schlecht")


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == ANFLUG and nr == 1:
		funk.emit("DR. OKORO", "Der gelbe Mond links ist Io. Dort speien Vulkane bis zu 400 Kilometer hoch.")
	elif abschnitt == ANFLUG and nr == 4:
		_meteore(7)
	elif abschnitt == AUFSTIEG:
		_huelle = minf(1.0, _huelle + 0.035)


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	var platz := Vector3(-8.0, 3.5, 24.0)
	var hin := (Vector3(0.30, -0.06, -0.95)).normalized()
	var schau := Transform3D(Basis.looking_at(hin), platz)
	return ueberblenden(schau, ende, smoothstep(4.8, 9.0, zeit))


func begruessung() -> Array:
	if abschnitt != ANFLUG:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "JUPITER"], ["", "Mission:  Tauchgang im Riesen"], ["DR. OKORO", "Jupiter ist so groß, dass alle anderen Planeten zusammen hineinpassen. Und wir fliegen jetzt hinein."]]


func zielort() -> Variant:
	match abschnitt:
		ANFLUG:
			return super() if not strecke.fertig() else null
		SUCHE:
			return _kapsel.position if _geortet() else null
		SONDE: return _sonde.position
	return null if im_abspann else super()


func zielmarke() -> Variant:
	return zielort() if abschnitt in [SUCHE, SONDE] else null


func auftrag() -> String:
	match abschnitt:
		ANFLUG:
			return "Flieg durch den hellen Ring" if not strecke.fertig() else ""
		SUCHE:
			if not _kapsel_da:
				return ""
			if _geortet():
				return "Sammle die Datenkapsel ein   %s" % _weit(_kapsel.position)
			return "Such das Signal: Dreh dorthin, wo es stärker wird"
		SONDE: return "Flieg zur Sonde   %s" % _weit(_sonde.position)
	return "" if im_abspann else "Folge den Ringen nach oben"


func hoehe_max() -> float:
	return 200.0 if abschnitt in [SUCHE, SONDE] else 0.0


func anzeige() -> Array[String]:
	match abschnitt:
		SUCHE: return ["Kapseln  %d / %d" % [zaehler, KAPSELN], ""]
		SONDE: return ["", ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	match abschnitt:
		SUCHE: return ["Funksignal", snappedf(_staerke, 0.04)] if _kapsel_da else []
		AUFSTIEG: return ["Hülle der Sonde", snappedf(_huelle, 0.02)]
	return []


func ergebnis() -> Dictionary:
	return _wertung("Tauchgang im Riesen", [["Datenkapseln", "%d von %d" % [zaehler, KAPSELN]], ["Hülle der Sonde", "%d %%" % roundi(restzeit * 100.0)]], restzeit > 0.35, 2)

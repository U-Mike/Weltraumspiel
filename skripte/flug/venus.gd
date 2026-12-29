class_name Venusflug
extends Missionsflug
## Mission "Ueber den gelben Wolken": eine schwebende Stadt mit Helium versorgen, dann unter die Wolken zu Lava
## und Vulkan, Gesteinsproben holen und vor dem Ausbruch zurueck nach oben.

enum { ANKUNFT, TANKS, TAUCHGANG, AUFSTIEG }
const ABSCHNITTE: Array[String] = ["Anflug auf Aphrodite", "Helium für die Stadt", "Unter die Wolken", "Der Vulkan bricht aus"]
const TANKZAHL := 4
const PROBEN := 4
const VULKAN := Vector3(1280, 0, 1280)
const FALL := 16.0

var _himmel_oben: Himmel
var _himmel_unten: Himmel
var _wolken: Gelaende
var _boden: Gelaende
var _stadt: MeshInstance3D
var _stadt_y := 110.0
var _hub := 0.6
var _huelle := Hindernis.new()
var _plattform := Hindernis.new()
var _tank: MeshInstance3D
var _tank_da := false
var _am_haken := false
var _pause := 1.0
var _am_boden := false
var _zurueck := false
var _probe: Array[MeshInstance3D] = []
var _probe_nr := 0
var _kuehlung := 1.0
var _heiss := 0.0
var _feuer_netz: MeshInstance3D
var _rauch: MeshInstance3D
var _glut: MeshInstance3D
var _bombe := 3.0
var _sonde: MeshInstance3D
var _sondenlicht: MeshInstance3D


func _himmel_bauen() -> Himmel:
	_himmel_oben = Himmel.new("venus_wolken")
	return _himmel_oben


func _felder_bauen() -> Felder:
	return Felder.new(_keim, 0.0, true)


func abschnitte() -> Array[String]:
	return ABSCHNITTE


func _aufbauen() -> void:
	vorspann_dauer = 9.0
	_gelaende_bauen("venus")
	_wolken = gelaende
	boden_weich = true
	_himmel_unten = _zweiter_himmel("venus_boden")
	_boden = _zweites_gelaende("venusboden")
	_stadt = _spaet("ballonstadt", {"streulicht": 0.20})
	for h: Hindernis in [_huelle, _plattform]:
		h.da = false
		hindernisse.append(h)
	_huelle.radius = 36.0
	_plattform.radius = 17.0
	_tank = _spaet("heliumtank", {"streulicht": 0.20})
	_blitze_bauen(Color(1.0, 0.85, 0.45))
	for i in PROBEN:
		var p := _spaet("fels_b", {"leuchten": Color(1.0, 0.55, 0.12), "staerke": 1.5}, "probe")
		p.scale = Vector3.ONE * 5.0
		_probe.append(p)
	_feuer_netz = _spaet("saeule", {"korn": load("res://grafik/oberflaeche.png"), "farbe": Color(1.0, 0.42, 0.08), "staerke": 2.2, "fluss": 3.0}, "fontaene")
	_rauch = _spaet("saeule", {"korn": load("res://grafik/oberflaeche.png"), "farbe": Color(0.26, 0.13, 0.08)}, "wirbel")
	_glut = _spaet("saeule", {}, "schein")
	_glut.mesh = QuadMesh.new()
	(_glut.material_override as ShaderMaterial).set_shader_parameter("farbe", Color(1.0, 0.35, 0.08))
	(_glut.material_override as ShaderMaterial).set_shader_parameter("kern", 0.0)
	_glut.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	_sonde = _spaet("boje", {"streulicht": 0.22})
	_sonde.scale = Vector3.ONE * 1.7
	_sondenlicht = _blinklicht(Color(0.4, 1.0, 0.6), Vector3(0, 5.6, 0), _sonde)
	ort = Vector3(0, 235, 60)
	_stadt_stellen(Vector3(60, 0, -1620))


func _stadt_stellen(wo: Vector3) -> void:
	_stadt_y = maxf(105.0, _wolken.gipfel(wo.x, wo.z, 90.0) + 50.0)
	_stadt.position = Vector3(wo.x, _stadt_y, wo.z)
	_stadt.visible = true
	_stadt_schritt(0.0)


func _stadt_schritt(delta: float) -> void:
	var soll := _stadt_y - (1.0 - _hub) * 42.0 if abschnitt == TANKS else _stadt_y
	_stadt.position.y = lerpf(_stadt.position.y, soll + sin(zeit * 0.4) * 1.5, 1.0 - exp(-0.8 * delta))
	_huelle.ort = _stadt.position + Vector3.UP * 76.0
	_plattform.ort = _stadt.position + Vector3.UP * 33.0
	_huelle.da = _stadt.visible and not im_abspann
	_plattform.da = _huelle.da


func _startplatz_mitte() -> void:
	if abschnitt >= TAUCHGANG:
		_hinunter()
	else:
		# Dort anfangen, wo die wenigsten Wolken zwischen Schiff und Stadt stehen.
		var tief := INF
		for i in 12:
			var weg := Vector3(sin(i * TAU / 12.0), 0, cos(i * TAU / 12.0))
			var hoch := -INF
			for m: float in [180.0, 270.0, 360.0, 450.0]:
				var q := _stadt.position + weg * m
				hoch = maxf(hoch, _wolken.gipfel(q.x, q.z, 60.0))
			if hoch < tief:
				tief = hoch
				var platz := _stadt.position + weg * 450.0
				platz.y = maxf(platz.y, hoch + 25.0)
				_versetzen(platz, i * TAU / 12.0)


func vorspann_ueberspringen() -> void:
	super()
	if abschnitt == ANKUNFT:
		ort = Vector3(0, 225, -40)


func _abschnitt_beginnen(nr: int) -> void:
	match nr:
		ANKUNFT:
			var p: Array[Vector3] = []
			for i in 10:
				var t := i / 9.0
				var q := Vector3(0, 215, -190).lerp(_stadt.position, t) + Vector3(sin(i * 0.95 + _keim) * 75.0, 0, 0) * sin(t * PI)
				q.y = maxf(lerpf(205.0, _stadt.position.y, smoothstep(0.0, 0.85, t)), _wolken.gipfel(q.x, q.z, 40.0) + 20.0)
				p.append(q)
			p[-1] = _stadt.position
			p[-2] = _stadt.position + Vector3(0, 0, 165.0)
			_kurs(p, Vector3.FORWARD)
		TANKS:
			_hub = 0.6
			funk.emit("APHRODITE", "Pilot, unser Helium entweicht und die Stadt sinkt! Vier volle Tanks treiben ringsum.")
			funk.emit("APHRODITE", "Hol sie einzeln und flieg damit durch unseren Andockring. Der liegt genau unter der Stadt.")
			_pause = 2.0
		TAUCHGANG:
			_tank.visible = false
			last = 1.0
			if not _am_boden:
				_blitze_aus()
				funk.emit("APHRODITE", "Wir steigen wieder, die Stadt ist gerettet! Unsere Forscher haben noch eine Bitte an dich.")
			_probe_nr = 0
			_kuehlung = 1.0
		AUFSTIEG:
			Klang.musik("spannung")
			Klang.effekt("explosion_gross", 0.45, 4.0)
			_ruetteln = 1.0
			funk.emit("DR. ADEYEMI", "Der Vulkan bricht aus! Folge den Ringen nach oben, zurück in die Wolken!")
			_zurueck = false
			var m := _vulkan()
			var w0 := atan2(ort.x - m.x, ort.z - m.z)
			var r0 := Vector2(ort.x - m.x, ort.z - m.z).length()
			var dreh := 1.0 if Vector3(cos(w0), 0, -sin(w0)).dot(-lage.z) > 0.0 else -1.0
			var p: Array[Vector3] = []
			for i in 12:
				var w := w0 + dreh * 0.36 * (i + 1)
				var r := lerpf(r0, 360.0, minf((i + 1) / 5.0, 1.0))
				var q := m + Vector3(sin(w), 0, cos(w)) * r
				q.y = maxf(lerpf(ort.y, 350.0, (i + 1) / 12.0), _boden.gipfel(q.x, q.z, 30.0) + 24.0)
				p.append(q)
			_kurs(p, (p[-1] - p[-2]).normalized())


func _abschnitt_schritt(nr: int, delta: float) -> void:
	if not _am_boden:
		_stadt_schritt(delta)
	else:
		_vulkan_schritt(delta, nr == AUFSTIEG)
	match nr:
		ANKUNFT:
			if strecke.fertig():
				_geschafft()
		TANKS: _tanks_schritt(delta)
		TAUCHGANG: _tauch_schritt(delta)
		AUFSTIEG: _aufstieg_schritt(delta)


# ---------------------------------------------------------------- Helium

func _tank_stellen() -> void:
	var w: float = ([0.7, -0.6, 2.5, -2.3][(zaehler + _keim) % 4]) as float
	var q := _stadt.position + Basis(Vector3.UP, w) * Vector3(0, 0, -420.0)
	_tank.position = Vector3(q.x, maxf(_stadt.position.y + 12.0, _wolken.gipfel(q.x, q.z, 40.0) + 26.0), q.z)
	_tank.visible = true
	_tank_da = true


func _tanks_schritt(delta: float) -> void:
	_blitze_schritt(delta)
	_hub -= delta / ([280.0, 210.0, 155.0][Einstellungen.schwierigkeit] as float)
	if _hub <= 0.0:
		_scheitern("Die Stadt Aphrodite ist in die Wolken gesunken.")
		return
	if _hub < 0.2 and fmod(_dauer, 3.0) < delta:
		Klang.effekt("warnung", 1.1, -6.0)
	if _am_haken:
		var platz := ort + lage * Vector3(_rate.x * 2.5, -8.0, -1.0)
		_tank.position = _tank.position.lerp(platz, 1.0 - exp(-9.0 * delta))
		_tank.basis = lage * Basis.from_euler(Vector3(0.1, zeit * 0.3, _roll * 1.4))
		if ort.distance_to(_stadt.position) < 20.0:
			_am_haken = false
			_tank.visible = false
			last = 1.0
			zaehler += 1
			_hub = minf(1.0, _hub + 0.30)
			_pause = 2.5
			_gutschreiben(500)
			boost = 1.0
			Klang.effekt("bergung")
			_effekte.blitz(_stadt.position, 22.0, zeit, 0.6, Color(0.3, 1.0, 0.7))
			meldung.emit("Tank %d von %d geliefert" % [zaehler, TANKZAHL], "gut")
			if zaehler == 1:
				funk.emit("APHRODITE", "Danke! In dieser Höhe ist es warm wie an einem Sommertag. Nur atmen darf man die Luft nicht.")
			if zaehler >= TANKZAHL:
				_hub = 1.0
				_geschafft()
		return
	if not _tank_da:
		_pause -= delta
		if _pause <= 0.0:
			_tank_stellen()
		return
	_tank.rotate_y(delta * 0.5)
	_tank.position.y += sin(zeit * 0.8) * 1.2 * delta
	if ort.distance_to(_tank.position) < 21.0:
		_tank_da = false
		_am_haken = true
		last = 0.88
		_gutschreiben(200)
		Klang.effekt("ring", 1.4)
		meldung.emit("Tank am Haken!  Zurück zur Stadt", "gut")


func _vom_blitz() -> void:
	if _am_haken:
		_hub -= 0.03


func _blitze_aus() -> void:
	for b in _blitze:
		(b["netz"] as MeshInstance3D).visible = false
		b["da"] = true
		b["wann"] = -9.0


# ---------------------------------------------------------------- Unter den Wolken

## Die Landschaft wiederholt sich. Gemeint ist immer der Vulkan, der dem Schiff am naechsten steht.
func _vulkan() -> Vector3:
	return Vector3(VULKAN.x + 2560.0 * roundf((ort.x - VULKAN.x) / 2560.0), 0, VULKAN.z + 2560.0 * roundf((ort.z - VULKAN.z) / 2560.0))


func _hinunter() -> void:
	_am_boden = true
	_schauplatz_wechseln(_himmel_unten, _boden)
	_stadt.visible = false
	_huelle.da = false
	_plattform.da = false
	_versetzen(Vector3(1250, 150, 2230), 0.0, -0.12)
	for i in PROBEN:
		var w: float = [0.55, 1.65, 2.75, 3.85][i]
		var q := VULKAN + Vector3(sin(w), 0, cos(w)) * 430.0
		_probe[i].position = Vector3(q.x, _boden.gipfel(q.x, q.z, 14.0) + 13.0, q.z)
	var s := VULKAN + Vector3(sin(2.2), 0, cos(2.2)) * 520.0
	_sonde.position = Vector3(s.x, _boden.hoehe(s.x, s.z) + 6.0, s.z)
	_sonde.rotation = Vector3(0.12, 0.4, 0.16)
	_sonde.visible = true
	funk.emit("DR. ADEYEMI", "Du bist unter den Wolken! Hier sind es 460 Grad. Dein Schiff hält das nur eine Weile aus.")
	funk.emit("DR. ADEYEMI", "Rund um den Vulkan schweben vier glühende Gesteinsproben. Jede bringt frisches Kühlmittel mit.")


func _tauch_schritt(delta: float) -> void:
	if not _am_boden:
		if _dauer > 5.0 and _wechsel < 0.0:
			Klang.effekt("schub", 0.6)
			_wechseln(_hinunter)
		return
	for i in PROBEN:
		_probe[i].visible = i >= _probe_nr
		_probe[i].rotate_y(delta * 0.7)
	_kuehlen(delta)
	if ort.distance_to(_probe[_probe_nr].position) < 24.0:
		_effekte.blitz(_probe[_probe_nr].position, 14.0, zeit, 0.5, Color(1.0, 0.6, 0.2))
		_probe[_probe_nr].visible = false
		_probe_nr += 1
		_kuehlung = minf(1.0, _kuehlung + 0.35)
		_gutschreiben(400)
		boost = minf(1.0, boost + 0.5)
		Klang.effekt("bergung")
		meldung.emit("Gesteinsprobe %d von %d" % [_probe_nr, PROBEN], "gut")
		if _probe_nr == 1:
			funk.emit("DR. ADEYEMI", "Die Luft drückt hier so stark wie 900 Meter unter dem Meer. Halte durch!")
		if _probe_nr >= PROBEN:
			_geschafft()


func _kuehlen(delta: float) -> void:
	_kuehlung = maxf(0.0, _kuehlung - delta / ([150.0, 115.0, 80.0][Einstellungen.schwierigkeit] as float))
	_heiss += delta
	if _kuehlung > 0.0:
		return
	_seit_treffer = 0.0
	schild -= 0.05 * delta / float(schiff["schild"])
	if _heiss > 2.5:
		_heiss = 0.0
		_treffer_licht = 1.0
		Klang.effekt("warnung", 1.2)
		meldung.emit("Kühlmittel leer!  Hol die nächste Probe", "schlecht")
	if schild <= 0.0:
		_schild_leer()
		_kuehlung = 0.3


func _vulkan_schritt(delta: float, bricht_aus: bool) -> void:
	var m := _vulkan()
	var h := _boden.hoehe(m.x, m.z)
	var kraft := 1.0 if bricht_aus else 0.45 + 0.15 * sin(zeit * 0.7)
	_feuer_netz.visible = true
	_feuer_netz.transform = Transform3D(Basis.from_scale(Vector3(62.0, 330.0 * kraft, 62.0)), Vector3(m.x, h, m.z))
	_rauch.visible = true
	_rauch.transform = Transform3D(Basis.from_scale(Vector3(120.0, 700.0, 120.0)), Vector3(m.x, h + 30.0, m.z))
	_glut.visible = true
	_glut.transform = Transform3D(Basis.from_scale(Vector3.ONE * (420.0 + 40.0 * sin(zeit * 3.0)) * (0.6 + 0.6 * kraft)), Vector3(m.x, h + 40.0, m.z))
	# Lavabomben: Sie steigen aus Richtung des Vulkans auf und fallen im Bogen vor das Schiff.
	for s: Array in felder.stuecke:
		if s[5] and s[3] > 0.0:
			s[1].y -= FALL * delta
	_bombe -= delta
	if _bombe <= 0.0 and not im_abspann and _dauer > 3.0 and _wechsel < 0.0:
		_bombe = ([2.6, 1.8, 1.2][Einstellungen.schwierigkeit] as float) * (0.6 if bricht_aus else 1.0)
		var t := 3.4
		var nach := ort - lage.z * tempo * t + Vector3(randf_range(-26, 26), randf_range(-14, 14), randf_range(-26, 26))
		var her := (Vector3(m.x, 0, m.z) - Vector3(nach.x, 0, nach.z)).normalized()
		var von := nach + her * 120.0 + Vector3.UP * 70.0
		felder.stueck(von, (nach - von) / t + Vector3.UP * FALL * t * 0.5, randf_range(1.8, 3.6), zeit + t + 3.0, true)
		if randf() < 0.4:
			Klang.effekt("explosion_gross", randf_range(0.5, 0.7), -10.0)
	_sonde_schritt()


func _sonde_schritt() -> void:
	_blinken(_sondenlicht)
	if ort.distance_to(_sonde.position) < 52.0 and _entdeckt("Alte Venussonde", 1500):
		funk.emit("DR. ADEYEMI", "Eine Landesonde aus dem letzten Jahrhundert! Damals hielt so eine hier unten kaum zwei Stunden durch.")
	var m := _vulkan()
	if Vector2(ort.x - m.x, ort.z - m.z).length() < 70.0 and ort.y < _boden.hoehe(m.x, m.z) + 125.0 and _entdeckt("Blick in den Krater", 1200):
		funk.emit("DR. ADEYEMI", "Bist du verrückt? Du fliegst direkt über den Krater! Aber diese Bilder sind unglaublich.")


# ---------------------------------------------------------------- Aufstieg

func _aufstieg_schritt(delta: float) -> void:
	if _zurueck:
		_heimflug_schritt(delta, false)
		return
	if _wechsel < 0.0:
		_kuehlen(delta * 0.4)
		_ruetteln = maxf(_ruetteln, 0.2)
	if strecke.fertig() and _wechsel < 0.0:
		restzeit = _kuehlung
		Klang.effekt("schub", 0.7)
		_wechseln(_hinauf)


func _hinauf() -> void:
	_am_boden = false
	_zurueck = true
	for k: Node3D in [_feuer_netz, _rauch, _glut, _sonde]:
		k.visible = false
	_schauplatz_wechseln(_himmel_oben, _wolken, true)
	Klang.musik("glut")
	_stadt_stellen(_stadt.position)
	_stadt.position.y = _stadt_y
	_station = _stadt
	_station_hin = Vector3.FORWARD
	_versetzen(_stadt.position + Vector3(-60.0, 20.0, 760.0), 0.0)
	var p: Array[Vector3] = []
	for i in 4:
		p.append(_stadt.position + Vector3([-40.0, 25.0, 0.0, 0.0][i], [16.0, 8.0, 0.0, 0.0][i], [570.0, 390.0, 220.0, 100.0][i]))
	_kurs(p, Vector3.FORWARD)
	funk.emit("APHRODITE", "Da bist du ja! Die ganze Stadt steht am Fenster und winkt. Komm in den Andockring!")


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == ANKUNFT:
		if nr == 1:
			funk.emit("APHRODITE", "Die Wolken bestehen aus Schwefelsäure. Von oben sehen sie trotzdem wunderschön aus, oder?")
		elif nr == 5:
			_meteore(5)
	elif abschnitt == AUFSTIEG and _am_boden:
		_kuehlung = minf(1.0, _kuehlung + 0.04)


func versteck() -> Variant:
	if not _am_boden:
		return null
	var m := _vulkan()
	if not "Blick in den Krater" in entdeckungen and _probe_nr >= 1:
		return Vector3(m.x, _boden.gipfel(m.x, m.z, 80.0) + 40.0, m.z)
	if not "Alte Venussonde" in entdeckungen and _probe_nr >= 2:
		return _sonde.position + Vector3.UP * 14.0
	return null


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	# Langsam an der Stadt vorbei, dann hinueber zum Schiff.
	var a := smoothstep(0.0, 6.5, zeit)
	var platz := _stadt.position + Vector3(lerpf(-190.0, -120.0, a), lerpf(24.0, 60.0, a), lerpf(150.0, 235.0, a))
	var schau := Transform3D(Basis.looking_at((_stadt.position + Vector3(0, lerpf(30.0, 46.0, a), 0) - platz).normalized()), platz)
	if zeit < 5.0:
		if kopf != null:
			kopf.schleier(smoothstep(4.4, 5.0, zeit))
		return schau
	if kopf != null:
		kopf.schleier(1.0 - smoothstep(5.0, 5.7, zeit))
	var neben := Transform3D(Basis.from_euler(Vector3(-0.10, 0.35, 0)), ort + Vector3(13.0, 4.0, 16.0))
	return ueberblenden(neben, ende, smoothstep(5.6, 8.8, zeit))


func vorspann_ende() -> void:
	if kopf != null:
		kopf.schleier(0.0)


func begruessung() -> Array:
	if abschnitt != ANKUNFT:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "VENUS"], ["", "Mission:  Über den gelben Wolken"], ["APHRODITE", "Hier Wolkenstadt Aphrodite. Gut, dass du kommst! Folge den Ringen bis zu unserem Andockring."]]


func zielort() -> Variant:
	match abschnitt:
		TANKS:
			if _am_haken:
				return _stadt.position
			return _tank.position if _tank_da else null
		TAUCHGANG:
			return _probe[mini(_probe_nr, PROBEN - 1)].position if _am_boden else null
	return null if im_abspann or strecke == null else super()


func zielmarke() -> Variant:
	return zielort() if abschnitt in [TANKS, TAUCHGANG] else null


func auftrag() -> String:
	match abschnitt:
		TANKS:
			if _am_haken:
				return "Bring den Tank in den Andockring   %s" % _weit(_stadt.position)
			return "Hol den Heliumtank   %s" % _weit(_tank.position) if _tank_da else ""
		TAUCHGANG:
			return "Hol die glühende Probe   %s" % _weit(_probe[mini(_probe_nr, PROBEN - 1)].position) if _am_boden else "Halte dich fest, es geht abwärts!"
		AUFSTIEG:
			if im_abspann:
				return ""
			return "Folge den Ringen in den Andockring" if _zurueck else "Folge den Ringen nach oben, weg vom Vulkan!"
	return "Flieg durch den hellen Ring"


func hoehe_max() -> float:
	match abschnitt:
		TANKS: return 215.0
		TAUCHGANG: return 190.0
	return 0.0


func anzeige() -> Array[String]:
	match abschnitt:
		TANKS: return ["Tanks  %d / %d" % [zaehler, TANKZAHL], ""]
		TAUCHGANG: return ["Proben  %d / %d" % [_probe_nr, PROBEN], ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	match abschnitt:
		TANKS: return ["Höhe der Stadt", snappedf(_hub, 0.02)]
		TAUCHGANG: return ["Kühlmittel", snappedf(_kuehlung, 0.02)] if _am_boden else []
	return []


func ergebnis() -> Dictionary:
	return _wertung("Über den gelben Wolken", [["Heliumtanks", "%d von %d" % [zaehler, TANKZAHL]], ["Kühlmittel übrig", "%d %%" % roundi(restzeit * 100.0)]], restzeit > 0.35, 2)

class_name Merkurflug
extends Missionsflug
## Mission "Im Schatten der Sonne": Messsonden in der gluehenden Ebene auslesen und bei jeder Sonneneruption hinter
## einer hohen Klippe Schutz suchen, danach im Schatten eines Frachters mit Sonnenschild zur Station.

enum { ANFLUG, SONDEN, SCHIRM, HEIM }
const ABSCHNITTE: Array[String] = ["Hinunter zur großen Klippe", "Messsonden in der Glut", "Im Schatten der Parasol", "Heimflug"]
const SONDENZAHL := 4
const LESEWEITE := 50.0
const ERUPTION := 4.5
## Der Frachter: So weit vor dem Leuchtring fliegt er, so breit ist sein Schatten.
const SCHIRMWEIT := 115.0
const SCHATTEN := 33.0

var _sonde: MeshInstance3D
var _strahl: MeshInstance3D
var _sonde_ort := Vector3.ZERO
var _da := false
var _pause := 0.0
var _hitze := 0.0
var _eruption := 22.0
var _schatten := false
var _seit_probe := 9.0
var _heiss := 0.0
var _vorwarnung: float = [10.0, 8.0, 6.5][Einstellungen.schwierigkeit]
var _parasol: MeshInstance3D
var _ring_netz: MeshInstance3D
var _ring_ort := Vector3.ZERO
var _fahrt := Vector3.FORWARD
var _quer := Vector3.RIGHT
var _schirm_da := false
var _weg := 0.0
var _wrack: MeshInstance3D
var _wracklicht: MeshInstance3D
var _eis: MeshInstance3D


func _himmel_bauen() -> Himmel:
	return Himmel.new("merkur_boden")


func _felder_bauen() -> Felder:
	return Felder.new(_keim, 0.0, true)


func abschnitte() -> Array[String]:
	return ABSCHNITTE


## Verlauf der Klippe, dieselbe Formel wie in werkzeuge/gelaende_backen.py. Rechts davon liegt das Hochland mit der Sonne.
func _klippe(z: float) -> float:
	var p := TAU * z / 2560.0
	var x := 1500.0 + 95.0 * sin(p + 0.5) + 48.0 * sin(p * 3.0 + 1.7)
	return x + 2560.0 * roundf((ort.x + 300.0 - x) / 2560.0)


func _aufbauen() -> void:
	vorspann_dauer = 9.0
	_gelaende_bauen("merkur")
	ort = Vector3(1090, 290, 1950)
	_sonde = _spaet("messstation", {"streulicht": 0.16})
	_sonde.scale = Vector3.ONE * 2.2
	_strahl = _spaet("saeule", {"farbe": Color(1.0, 0.62, 0.15)}, "saeule")
	_parasol = _spaet("parasol", {"streulicht": 0.20})
	_ring_netz = _spaet("tor_kreis", {"farbe": Color(0.2, 1.0, 0.4)}, "tor")
	_wrack = _spaet("sonde", {"streulicht": 0.22})
	_wrack.scale = Vector3.ONE * 1.6
	_wracklicht = _blinklicht(Color(1.0, 0.25, 0.15), Vector3(0, 2.6, 0), _wrack)
	_eis = _spaet("fels_b", {"leuchten": Color(0.25, 0.85, 1.0), "staerke": 0.9}, "probe")
	_eis.scale = Vector3(9.0, 4.0, 7.0)
	_station_bauen()


func _startplatz_mitte() -> void:
	ort = Vector3(1200, 0, 900)
	ort.y = gelaende.gipfel(1200, 900, 60.0) + 40.0


func vorspann_ueberspringen() -> void:
	super()
	ort = Vector3(1090, 290, 1780)


func _abschnitt_beginnen(nr: int) -> void:
	match nr:
		ANFLUG:
			var p: Array[Vector3] = []
			for i in 10:
				var z := 1620.0 - i * 155.0
				var x := _klippe(z) - lerpf(420.0, 170.0, smoothstep(1.0, 6.0, i)) + sin(i * 1.7 + _keim) * 45.0
				p.append(Vector3(x, lerpf(270.0, gelaende.gipfel(x, z, 26.0) + 24.0 + 10.0 * sin(i * 1.3), smoothstep(0.0, 6.0, i)), z))
			_kurs(p, Vector3.FORWARD)
			_eis.position = Vector3(_klippe(p[7].z) - 62.0, 0, p[7].z - 40.0)
			_eis.position.y = gelaende.hoehe(_eis.position.x, _eis.position.z) + 2.0
			_eis.visible = true
		SONDEN:
			funk.emit("DR. SOLEY", "Vier Messsonden stehen in der Glut. Flieg dicht darüber, dann bekomme ich ihre Daten.")
			funk.emit("DR. SOLEY", "Achtung: Die Sonne ist unruhig. Bei Alarm musst du sofort in den Schatten der Klippe!")
			_eruption = 24.0
			_naechste_sonde()
			_wrack_stellen()
		SCHIRM:
			_strahl.visible = false
			_sonde.visible = false
			himmel.sonnenfleck.scale = Vector3.ONE * 3510.0
			_hitze = 0.0
			funk.emit("DR. SOLEY", "Alle Daten da! Aber jetzt kommt eine Riesen-Eruption. Steig auf, der Frachter Parasol holt dich ab!")
			Klang.musik("spannung")
			_aufstieg()
		HEIM:
			funk.emit("PARASOL", "Wir sind durch! Ab hier schafft es dein Schild allein. Guten Heimflug, Pilot!")
			_ring_netz.visible = false
			_heimkurs(9, 1650.0, ort.y - 30.0, 75.0)


func _abschnitt_schritt(nr: int, delta: float) -> void:
	_verstecke_schritt()
	match nr:
		ANFLUG:
			if strecke.fertig():
				_geschafft()
		SONDEN: _sonden_schritt(delta)
		SCHIRM: _schirm_schritt(delta)
		HEIM:
			_parasol.position += (_fahrt * 55.0 + Vector3.UP * 6.0) * delta
			if _heimflug_schritt(delta) and _dauer > 14.0:
				_parasol.visible = false


# ---------------------------------------------------------------- Sonden und Eruptionen

func _naechste_sonde() -> void:
	var z := ort.z - 340.0
	var x := _klippe(z) - 390.0 - 18.0 * (zaehler % 3)
	var q := gelaende.senke(x, z, 45.0)
	_sonde_ort = Vector3(q.x, gelaende.hoehe(q.x, q.y), q.y)
	_sonde.position = _sonde_ort
	_sonde.visible = true
	_strahl.visible = true
	_strahl.transform = Transform3D(Basis.from_scale(Vector3(7.0, 190.0, 7.0)), _sonde_ort)
	_da = true


## Steht zwischen hier und der Sonne ein Berg?
func _verdeckt(wo: Vector3) -> bool:
	var s := himmel.sonne
	var t := 12.0
	while t < 520.0:
		var p := wo + s * t
		if gelaende.hoehe(p.x, p.z) > p.y:
			return true
		t += 9.0 + t * 0.05
	return false


func _alarm() -> bool:
	return abschnitt == SONDEN and _eruption < _vorwarnung


func _schattenplatz() -> Vector3:
	var z := ort.z - 110.0
	var x := _klippe(z) - 165.0
	return Vector3(x, gelaende.gipfel(x, z, 22.0) + 18.0, z)


func _sonden_schritt(delta: float) -> void:
	_seit_probe += delta
	if _seit_probe > 0.15:
		_seit_probe = 0.0
		_schatten = _verdeckt(ort)
	var vorher := _eruption
	_eruption -= delta
	if _alarm() and vorher >= _vorwarnung:
		Klang.effekt("warnung")
		meldung.emit("Sonneneruption!  In den Schatten!", "warnung")
	elif _alarm() and ceili(_eruption) < ceili(vorher):
		Klang.effekt("klick" if _eruption > 0.0 else "warnung", 1.4, -2.0)
	var glut := _eruption < 0.0
	himmel.sonnenfleck.scale = Vector3.ONE * 3510.0 * (1.0 + (1.6 * sin(clampf(-_eruption / ERUPTION, 0.0, 1.0) * PI) if glut else 0.0))
	if glut:
		_ruetteln = maxf(_ruetteln, 0.25 if _schatten else 0.7)
		if vorher >= 0.0:
			Klang.effekt("explosion_gross", 0.5, 1.0)
	# Sonne heizt, Schatten kuehlt. Bei einer Eruption geht es sehr schnell.
	if _schatten:
		_hitze -= delta / 8.0
	else:
		_hitze += delta / (([6.5, 4.6, 3.4] if glut else [95.0, 70.0, 52.0])[Einstellungen.schwierigkeit] as float)
	_hitze = clampf(_hitze, 0.0, 1.0)
	_ueberhitzen(delta)
	if _eruption < -ERUPTION:
		_eruption = [31.0, 27.0, 23.0][Einstellungen.schwierigkeit]
		if _hitze < 0.55:
			_gutschreiben(250)
			meldung.emit("Eruption überstanden!", "gut")
	if not _da:
		_pause -= delta
		if _pause <= 0.0:
			_naechste_sonde()
		return
	var flach := Vector2(_sonde_ort.x - ort.x, _sonde_ort.z - ort.z).length()
	if flach < LESEWEITE:
		_da = false
		_pause = 1.2
		zaehler += 1
		_gutschreiben(300)
		boost = minf(1.0, boost + 0.4)
		Klang.effekt("bergung")
		Klang.effekt("signal", 1.2)
		_strahl.visible = false
		_effekte.blitz(_sonde_ort + Vector3.UP * 11.0, 12.0, zeit, 0.6, Color(1.0, 0.7, 0.3))
		meldung.emit("Sonde %d von %d ausgelesen" % [zaehler, SONDENZAHL], "gut")
		if zaehler >= SONDENZAHL:
			_geschafft()
		elif zaehler == 1:
			funk.emit("DR. SOLEY", "Hier in der Sonne sind es 430 Grad. Drüben im Schatten 180 Grad unter null!")
		elif zaehler == 3:
			funk.emit("DR. SOLEY", "Diese Klippe entstand, als der ganze Planet beim Abkühlen geschrumpft ist. Wie ein alter Apfel.")
	elif _vorbei(_sonde_ort, 300.0) or _sonde_ort.z > ort.z + 130.0:
		if not _alarm():
			meldung.emit("Die nächste Sonde liegt voraus", "gut")
		_naechste_sonde()


func _ueberhitzen(delta: float) -> void:
	_heiss += delta
	if _hitze < 1.0:
		return
	_seit_treffer = 0.0
	_treffer_licht = 0.6
	schild -= 0.10 * delta / float(schiff["schild"])
	if _heiss > 1.6:
		_heiss = 0.0
		Klang.effekt("warnung", 1.2)
		meldung.emit("Überhitzt!  Du brauchst Schatten!", "schlecht")
	if schild <= 0.0:
		_schild_leer()
		_hitze = 0.4


# ---------------------------------------------------------------- Im Schatten des Frachters

func _aufstieg() -> void:
	var s := himmel.sonne
	_fahrt = Vector3(s.x, 0.20, s.z).normalized()
	_quer = _fahrt.cross(Vector3.UP).normalized()
	var ziel_gier := atan2(-s.x, -s.z)
	var p: Array[Vector3] = []
	var wo := ort
	for i in 8:
		var g := lerp_angle(lerpf(_gier, 0.0, minf(i / 2.0, 1.0)), ziel_gier, smoothstep(2.5, 7.0, i))
		wo += Basis(Vector3.UP, g) * Vector3.FORWARD * 150.0
		wo.y = maxf(ort.y + (i + 1) * 34.0, gelaende.gipfel(wo.x, wo.z, 60.0) + 40.0)
		p.append(wo)
	_kurs(p, _fahrt)
	_schirm_da = false


func _schirm_schritt(delta: float) -> void:
	if not _schirm_da:
		if not strecke.fertig():
			return
		_schirm_da = true
		_dauer = 0.0
		_ring_ort = ort + _fahrt * 190.0
		_parasol.visible = true
		_ring_netz.visible = true
		funk.emit("PARASOL", "Hier Frachter Parasol. Unser Schild ist dreißig Meter dick! Bleib genau hinter uns, im grünen Ring.")
	var s := himmel.sonne
	var vor := (_ring_ort - ort).dot(_fahrt)
	_ring_ort += _fahrt * clampf(reise + (52.0 - vor) * 0.5, 6.0, 130.0) * delta
	var a := smoothstep(4.0, 14.0, _dauer) * ([20.0, 32.0, 44.0][Einstellungen.schwierigkeit] as float)
	var mitte := _ring_ort + _quer * sin(_dauer * 0.30) * a + Vector3.UP * sin(_dauer * 0.43) * a * 0.5
	_parasol.transform = Transform3D(Basis.looking_at(s), mitte + s * SCHIRMWEIT)
	# Wie weit neben der Schattenachse fliegt das Schiff?
	var r := ort - _parasol.position
	var neben := (r + s * maxf(-r.dot(s), 0.0)).length()
	_schatten = neben < SCHATTEN and r.dot(s) < 0.0
	_ring_netz.transform = Transform3D(Basis.looking_at(s).scaled(Vector3.ONE * 2.5), mitte)
	(_ring_netz.material_override as ShaderMaterial).set_shader_parameter("farbe", Color(0.2, 1.0, 0.4) if _schatten else Color(1.0, 0.45, 0.1))
	himmel.sonnenfleck.scale = Vector3.ONE * 3510.0 * (1.5 + 0.15 * sin(zeit * 2.3))
	if _dauer < 7.0:
		return # Zeit, sich dahinterzusetzen.
	var vorher := _weg
	_weg += delta / 48.0 * (1.0 if _schatten else 0.45)
	_hitze = clampf(_hitze + (-delta / 6.0 if _schatten else delta / ([22.0, 16.0, 11.0][Einstellungen.schwierigkeit] as float)), 0.0, 1.0)
	if not _schatten:
		_ruetteln = maxf(_ruetteln, 0.35)
	_ueberhitzen(delta)
	for m: float in [0.25, 0.6]:
		if vorher < m and _weg >= m:
			_meteore(6)
	if vorher < 0.45 and _weg >= 0.45:
		funk.emit("PARASOL", "Siehst du den leuchtenden Kranz? Das ist die Korona, die Hülle der Sonne. Über eine Million Grad heiß!")
	if _weg >= 1.0:
		restzeit = 1.0 - _hitze
		_gutschreiben(800)
		_geschafft()


# ---------------------------------------------------------------- Verstecke

func _wrack_stellen() -> void:
	var z := ort.z - 950.0
	_wrack.position = Vector3(_klippe(z) - 95.0, 0, z)
	_wrack.position.y = gelaende.hoehe(_wrack.position.x, z) + 3.0
	_wrack.rotation = Vector3(0.5, 0.8, 0.6)
	_wrack.visible = true


func _verstecke_schritt() -> void:
	if _wrack.visible:
		_blinken(_wracklicht)
		if ort.distance_to(_wrack.position) < 60.0 and _entdeckt("Alte Merkursonde", 1500):
			funk.emit("DR. SOLEY", "Eine Sonde aus alter Zeit! Sie hat den Merkur jahrelang umrundet und ist am Ende hier gelandet.")
		if _wrack.position.z > ort.z + 420.0 and abschnitt == SONDEN: # Rueckt nach, bis sie gefunden ist.
			if "Alte Merkursonde" in entdeckungen:
				_wrack.visible = false
			else:
				_wrack_stellen()
	if _eis.visible:
		if ort.distance_to(_eis.position) < 52.0 and _entdeckt("Eis auf dem heißesten Boden", 1200):
			funk.emit("DR. SOLEY", "Wassereis, so nah an der Sonne! Wo nie Licht hinkommt, bleibt es für immer gefroren.")
		_eis.visible = _eis.position.z < ort.z + 300.0


func versteck() -> Variant:
	if _eis.visible and entdeckungen.is_empty() and ort.distance_to(_eis.position) < 330.0 and _eis.position.z < ort.z:
		return _eis.position + Vector3(-14.0, 16.0, 0)
	if _wrack.visible and not "Alte Merkursonde" in entdeckungen and ort.distance_to(_wrack.position) < 420.0 and _wrack.position.z < ort.z:
		return _wrack.position + Vector3(-16.0, 20.0, 0)
	return null


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == ANFLUG and nr == 2:
		funk.emit("DR. SOLEY", "Vom Merkur aus sieht die Sonne dreimal so groß aus wie von der Erde.")
	elif abschnitt == HEIM and nr in [2, 5]:
		_meteore(7)


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	# Blick auf die Klippe, hinter der die riesige Sonne steht.
	var platz := Vector3(1010, 215.0 - zeit * 5.0, 1900.0 - zeit * 14.0)
	var schau := Transform3D(Basis.from_euler(Vector3(deg_to_rad(4.0), deg_to_rad(lerpf(-66.0, -44.0, smoothstep(0.0, 6.0, zeit))), 0)), platz)
	return ueberblenden(schau, ende, smoothstep(5.0, 8.7, zeit))


func begruessung() -> Array:
	if abschnitt != ANFLUG:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "MERKUR"], ["", "Mission:  Im Schatten der Sonne"], ["DR. SOLEY", "Willkommen am heißesten Arbeitsplatz im Sonnensystem. Die Ringe bringen dich zur großen Klippe."]]


func zielort() -> Variant:
	match abschnitt:
		SONDEN:
			if _alarm():
				return _schattenplatz()
			return _sonde_ort + Vector3.UP * 20.0 if _da else null
		SCHIRM:
			return _ring_netz.position if _schirm_da else super()
	return null if im_abspann else super()


func zielmarke() -> Variant:
	return zielort() if abschnitt == SONDEN else null


func auftrag() -> String:
	match abschnitt:
		SONDEN:
			if _alarm():
				if _eruption < 0.0:
					return "Im Schatten bleiben!" if _schatten else "Raus aus der Sonne!  Nach rechts zur Klippe!"
				return ("Gut!  Bleib im Schatten   %d s" if _schatten else "Ab in den Schatten der Klippe!   noch %d s") % ceili(_eruption)
			return "Flieg dicht über die Sonde   %s" % _weit(_sonde_ort) if _da else ""
		SCHIRM:
			if not _schirm_da:
				return "Folge den Ringen nach oben"
			return "Bleib im grünen Ring hinter dem Frachter" if _schatten else "Flieg in den Ring, zurück in den Schatten!"
		HEIM: return "" if im_abspann else "Folge den Ringen zur Station"
	return "Flieg durch den hellen Ring"


func hoehe_max() -> float:
	return 170.0 if abschnitt == SONDEN and _dauer > 3.0 else 0.0


func anzeige() -> Array[String]:
	match abschnitt:
		SONDEN: return ["Sonden  %d / %d" % [zaehler, SONDENZAHL], ""]
		SCHIRM:
			if _schirm_da:
				return ["Weg  %d %%" % (roundi(_weg * 20.0) * 5), ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	return ["Hitze", snappedf(_hitze, 0.04)] if abschnitt == SONDEN or abschnitt == SCHIRM and _schirm_da else []


func ergebnis() -> Dictionary:
	return _wertung("Im Schatten der Sonne", [["Messsonden", "%d von %d" % [zaehler, SONDENZAHL]], ["Kühl geblieben", "%d %%" % roundi(restzeit * 100.0)]], restzeit > 0.6, 2)

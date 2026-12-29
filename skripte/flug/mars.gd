class_name Marsflug
extends Missionsflug
## Mission "Im Tal der Mariner": durch den groessten Canyon des Sonnensystems, Staubteufel vermessen, dem Sturm entkommen.

enum { EINFLUG, TEUFEL, STEINE, STURM }
const ABSCHNITTE: Array[String] = ["Abstieg in den Canyon", "Staubteufel", "Steinschlag", "Vor dem Sturm her"]
const TEUFELZAHL := 5

var _teufel: Array[MeshInstance3D] = []
var _teufel_z := 0.0
var _teufel_da := false
var _teufel_ort := Vector3.ZERO
var _bogen: MeshInstance3D
var _bogen_da := false
var _bogen_davor := 0.0
var _pfeiler: Array[Hindernis] = []
var _rover: MeshInstance3D
var _roverlicht: MeshInstance3D
var _fallen := 3.0
var _sturm := 0.0
var _sturm_wut := 0.0
var _mitte := 800.0
var _seit_mitte := 9.0


func _himmel_bauen() -> Himmel:
	return Himmel.new("mars_boden")


func _felder_bauen() -> Felder:
	return Felder.new(_keim, 0.0, true)


func abschnitte() -> Array[String]:
	return ABSCHNITTE


func _aufbauen() -> void:
	vorspann_dauer = 9.0
	_gelaende_bauen("mars")
	for i in 3:
		_teufel.append(_spaet("saeule", {"korn": load("res://grafik/oberflaeche.png")}, "wirbel"))
	_bogen = _spaet("bogen", {"farbe": Vector3(0.62, 0.30, 0.17), "muster": 1.0}, "riese")
	for i in 3:
		var h := Hindernis.new()
		h.da = false
		h.radius = 12.0
		_pfeiler.append(h)
		hindernisse.append(h)
	_rover = _spaet("rover")
	_rover.scale = Vector3.ONE * 2.4
	_roverlicht = _blinklicht(Color(0.3, 1.0, 0.5), Vector3(0.5, 3.4, -0.9), _rover)
	ort = Vector3(_talmitte(3400.0, 800.0), 300, 3400)


func _startplatz_mitte() -> void:
	ort = Vector3(_talmitte(2600.0, 800.0), 10.0, 2600)


func vorspann_ueberspringen() -> void:
	super()
	ort = Vector3(_talmitte(3100.0, 800.0), 285, 3100)


## Mitte des Talbodens auf dieser Hoehe des Kurses. nahe entscheidet, welcher der gleichen Canyons gemeint ist.
func _talmitte(z: float, nahe: float) -> float:
	var x0 := 1600.0 * floorf(nahe / 1600.0)
	var summe := 0.0
	var n := 0
	for i in 80:
		if gelaende.hoehe(i * 20.0, z) < -52.0:
			summe += i * 20.0
			n += 1
	return x0 + (summe / n if n > 0 else 800.0)


func _talkurs(z: float, anzahl: int, schritt_: float, hoch: float, quer: float) -> Array[Vector3]:
	var p: Array[Vector3] = []
	for i in anzahl:
		var zi := z - i * schritt_
		var q := Vector3(_talmitte(zi, ort.x) + sin(i * 1.7 + _keim) * quer, 0, zi)
		q.y = gelaende.gipfel(q.x, q.z, 24.0) + hoch + 14.0 * (0.5 + 0.5 * sin(i * 1.1 + _keim))
		p.append(q)
	return p


## Wer aus dem Canyon hinausklettert, wird sanft zurueckgedreht. Oben gibt es nichts zu tun.
func _umgebung(delta: float) -> float:
	var stoss := super(delta)
	if im_vorspann or im_abspann or abschnitt == EINFLUG:
		return stoss
	_seit_mitte += delta
	if _seit_mitte > 0.3:
		_seit_mitte = 0.0
		_mitte = _talmitte(ort.z - 60.0, ort.x if absf(ort.x - _mitte) < 500.0 else _mitte)
	var weg := ort.x - _mitte
	if absf(weg) > 150.0 and signf(-lage.z.x) == signf(weg) and not im_looping():
		_kippen(Vector3.UP * signf(weg) * signf(lage.z.z + 0.001), 1.3 * delta)
	return stoss


func _abschnitt_beginnen(nr: int) -> void:
	match nr:
		EINFLUG:
			var p := _talkurs(2960.0, 9, 165.0, 24.0, 30.0)
			for i in p.size():
				p[i].y = lerpf(250.0, p[i].y, smoothstep(0.0, 1.0, minf(i / 5.0, 1.0)))
			_kurs(p, Vector3.FORWARD)
		TEUFEL:
			funk.emit("FORSCHERIN", "Siehst du die Wirbel aus Staub? Flieg mitten durch sie hindurch, dann misst dein Schiff ihren Wind.")
			_naechster_teufel()
			_rover_stellen()
		STEINE:
			Klang.effekt("explosion_gross", 0.5, 2.0)
			_ruetteln = 1.0
			funk.emit("FORSCHERIN", "Marsbeben! Die Wände brechen! Folge den Ringen und weich den Felsen aus!")
			var p := _talkurs(ort.z - 230.0, 13, 155.0, 26.0, 38.0)
			_kurs(p, Vector3.FORWARD)
			_bogen_stellen(p[7], p[8])
		STURM:
			Klang.musik("spannung")
			Klang.effekt("warnung")
			funk.emit("ZENTRALE", "Hinter dir kommt ein Staubsturm! Jeder Ring lädt deinen Boost. Gib Gas!")
			_sturm = 420.0
			_kurs(_talkurs(ort.z - 230.0, 18, 175.0, 30.0, 34.0), Vector3.FORWARD)
			for i in 4:
				strecke.orte[-1 - i].y += (4 - i) * 26.0


func _abschnitt_schritt(nr: int, delta: float) -> void:
	_rover_schritt()
	match nr:
		EINFLUG:
			if strecke.fertig():
				_geschafft()
		TEUFEL: _teufel_schritt(delta)
		STEINE:
			_steinschlag(delta)
			_bogen_schritt()
			if strecke.fertig():
				_geschafft()
		STURM: _sturm_schritt(delta)


# ---------------------------------------------------------------- Staubteufel

func _naechster_teufel() -> void:
	var z := ort.z - 330.0
	_teufel_da = true
	_teufel_ort = Vector3(_talmitte(z, ort.x) + (45.0 if (zaehler + _keim) % 2 else -45.0), 0, z)
	_teufel_ort.y = gelaende.hoehe(_teufel_ort.x, z)
	for i in 3:
		_teufel[i].visible = true


func _teufel_schritt(delta: float) -> void:
	if zaehler > 1:
		_teufel_ort.x += sin(_dauer * 0.8) * 14.0 * delta # Spaeter wandern sie.
	# Er wandert dem Schiff ein wenig entgegen, das verzeiht ungenaues Zielen.
	_teufel_ort.x = move_toward(_teufel_ort.x, ort.x - lage.z.x * absf(_teufel_ort.z - ort.z), 7.0 * delta)
	_teufel_ort.y = gelaende.hoehe(_teufel_ort.x, _teufel_ort.z)
	for i in 3: # Drei ineinander wirken dichter als einer.
		_teufel[i].transform = Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3(13.0, 125.0, 13.0) * (0.55 + 0.28 * i)), _teufel_ort)
	var r := _teufel_ort - ort
	var flach := Vector2(r.x, r.z).length()
	if flach < 16.0 and -r.y < 110.0:
		zaehler += 1
		_ruetteln = 0.8
		_gutschreiben(300)
		boost = minf(1.0, boost + 0.4)
		Klang.effekt("impuls", 0.7)
		Klang.effekt("bergung")
		meldung.emit("Wirbel %d von %d vermessen" % [zaehler, TEUFELZAHL], "gut")
		if zaehler >= TEUFELZAHL:
			for t in _teufel:
				t.visible = false
			_teufel_da = false
			_geschafft()
			return
		if zaehler == 2:
			funk.emit("FORSCHERIN", "Großartig! Manche dieser Wirbel werden viele Kilometer hoch.")
		elif zaehler == 3:
			_meteore(7)
		_naechster_teufel()
	elif not im_looping() and r.dot(-lage.z) < 0.0 and flach > 60.0:
		meldung.emit("Der nächste Wirbel ist voraus", "gut")
		_naechster_teufel()


# ---------------------------------------------------------------- Rover

func _rover_stellen() -> void:
	var z := ort.z - 1050.0
	var seite := 1.0 if _keim % 2 else -1.0
	var x := _talmitte(z, ort.x)
	while gelaende.hoehe(x + seite * 15.0, z) < -46.0:
		x += seite * 10.0
	_rover.position = Vector3(x, gelaende.hoehe(x, z), z)
	_rover.basis = Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 2.4)
	_rover.visible = true


func _rover_schritt() -> void:
	if not _rover.visible:
		return
	_blinken(_roverlicht)
	if ort.distance_to(_rover.position) < 48.0 and _entdeckt("Verschollener Rover", 1500):
		funk.emit("FORSCHERIN", "Unser alter Rover! Er hat viel länger durchgehalten als geplant. Er funkt sogar noch!")
		Klang.effekt("signal")
	if _rover.position.z > ort.z + 300.0:
		_rover.visible = false


# ---------------------------------------------------------------- Steinschlag

## Felsen loesen sich an den Waenden und rollen ins Tal.
func _steinschlag(delta: float) -> void:
	_fallen -= delta
	if _fallen <= 0.0:
		_fallen = [1.5, 1.0, 0.7][Einstellungen.schwierigkeit]
		var t := randf_range(2.4, 3.6)
		var z := ort.z - reise * t
		var seite := 1.0 if randf() < 0.5 else -1.0
		var m := _talmitte(z, ort.x)
		var von := Vector3(m + seite * randf_range(110.0, 150.0), ort.y + randf_range(60.0, 100.0), z)
		var nach := Vector3(ort.x + randf_range(-28, 28), ort.y + randf_range(-8, 10), z)
		felder.stueck(von, (nach - von) / t, randf_range(2.6, 5.0), zeit + t + 3.0, false)
		if randf() < 0.4:
			Klang.effekt("explosion_klein", 0.6, -8.0)
	_ruetteln = maxf(_ruetteln, 0.22 if fmod(_dauer, 7.0) < 1.6 else 0.0)


func _bogen_stellen(a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5
	var boden := gelaende.hoehe(m.x, m.z)
	var hin := (b - a).normalized()
	hin.y = 0.0
	_bogen.basis = Basis.looking_at(hin.normalized()).scaled(Vector3(1.25, 1.35, 1.25))
	_bogen.position = Vector3(m.x, minf(boden - 4.0, m.y - 22.0), m.z)
	_bogen.visible = true
	_bogen_da = true
	var quer := hin.normalized().cross(Vector3.UP)
	for i in 2:
		_pfeiler[i].ort = _bogen.position + quer * (44.0 if i else -44.0) + Vector3.UP * 14.0
		_pfeiler[i].da = true
	_pfeiler[2].ort = _bogen.position + Vector3.UP * 45.0
	_pfeiler[2].radius = 6.0
	_pfeiler[2].da = true


func _bogen_schritt() -> void:
	if not _bogen_da:
		return
	var r := _bogen.basis.orthonormalized().inverse() * (ort - _bogen.position)
	# Das Tal windet sich, darum zaehlt nur der Durchflug selbst und nicht jedes Kreuzen der gedachten Ebene.
	var hindurch := _bogen_davor > 0.0 and r.z <= 0.0
	_bogen_davor = r.z
	if hindurch and absf(r.x) < 34.0 and r.y < 44.0:
		_bogen_da = false
		if _entdeckt("Durch den Felsbogen", 1000):
			funk.emit("FORSCHERIN", "Mitten hindurch! Diesen Bogen hat der Wind in Jahrmillionen geschliffen.")


# ---------------------------------------------------------------- Sturm

func _sturm_schritt(delta: float) -> void:
	if im_abspann:
		_steigflug_schritt(delta)
		return
	# Der Sturm haelt mit: etwas schneller als der Reiseflug, langsamer als der Boost.
	var v: float = reise * [1.0, 1.06, 1.12][Einstellungen.schwierigkeit]
	_sturm = clampf(_sturm + (tempo * maxf(0.0, lage.z.z) - v * lerpf(0.42, 1.0, clampf(_sturm / 260.0, 0.0, 1.0))) * delta if _dauer > 3.0 else _sturm, 0.0, 650.0)
	restzeit = maxf(restzeit, 0.0)
	var nah := 1.0 - clampf(_sturm / 450.0, 0.0, 1.0)
	gelaende.material.set_shader_parameter("dunst", Vector2(lerpf(150.0, 10.0, nah), lerpf(1500.0, 260.0, nah)))
	_ruetteln = maxf(_ruetteln, nah * 0.35)
	if _sturm < 30.0:
		_sturm_wut += delta
		_seit_treffer = 0.0
		schild -= [0.02, 0.035, 0.06][Einstellungen.schwierigkeit] * delta / float(schiff["schild"])
		if _sturm_wut > 1.5:
			_sturm_wut = 0.0
			meldung.emit("Der Sturm hat dich! Boost!", "schlecht")
			Klang.effekt("treffer", 0.7)
		if schild <= 0.0:
			_schild_leer()
			_sturm = 260.0
	if strecke.fertig():
		restzeit = _sturm
		var bonus := roundi(_sturm) * 5
		punkte += bonus
		meldung.emit("Dem Sturm entkommen!   Vorsprung +%d" % bonus, "gut")
		_steigflug_beginnen()


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == EINFLUG and nr == 2:
		funk.emit("FORSCHERIN", "Die Valles Marineris sind über 4000 Kilometer lang und bis zu sieben Kilometer tief.")
	elif abschnitt == STURM:
		_sturm += 22.0
		if nr == 7:
			_meteore(6)
	elif abschnitt == STEINE and nr == 5:
		funk.emit("FORSCHERIN", "Da vorn steht ein Felsbogen quer im Tal. Wenn du dich traust: mitten hindurch!")


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	var platz := Vector3(_talmitte(3250.0, 800.0) + 26.0, 272, 3262)
	# Leicht nach unten, damit der Canyon das Bild fuellt.
	var schau := Transform3D(Basis.looking_at((ort + Vector3(0, -6, -14) - platz).normalized() + Vector3(0, -0.14, 0)), platz)
	return ueberblenden(schau, ende, smoothstep(3.4, 8.4, zeit))


func begruessung() -> Array:
	if abschnitt != EINFLUG:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "MARS"], ["", "Mission:  Im Tal der Mariner"], ["ZENTRALE", "Vor dir liegt der größte Canyon des Sonnensystems. Die Ringe führen dich hinein."]]


func zielort() -> Variant:
	if abschnitt == TEUFEL:
		return _teufel_ort + Vector3.UP * 34.0
	return null if im_abspann else super()


func zielmarke() -> Variant:
	return zielort() if abschnitt == TEUFEL else null


func auftrag() -> String:
	match abschnitt:
		TEUFEL: return "Flieg mitten durch den Staubwirbel   %s" % _weit(_teufel_ort)
		STEINE: return "Folge den Ringen, weich den Felsen aus"
		STURM: return "" if im_abspann else "Entkomm dem Sturm!  Boost einsetzen!"
	return "Flieg durch den hellen Ring"


func hoehe_max() -> float:
	return 130.0 if abschnitt in [TEUFEL, STEINE] and _dauer > 3.0 else 0.0


func anzeige() -> Array[String]:
	if abschnitt == TEUFEL:
		return ["Wirbel  %d / %d" % [zaehler, TEUFELZAHL], ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	return ["Abstand zum Sturm", snappedf(minf(_sturm / 450.0, 1.0), 0.02)] if abschnitt == STURM else []


func ergebnis() -> Dictionary:
	return _wertung("Im Tal der Mariner", [["Staubwirbel", "%d von %d" % [zaehler, TEUFELZAHL]], ["Vorsprung vor dem Sturm", "%d m" % roundi(restzeit)]], restzeit > 120.0, 2)

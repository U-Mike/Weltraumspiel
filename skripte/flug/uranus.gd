class_name Uranusflug
extends Missionsflug
## Mission "Der gekippte Planet": einen Energiefunken von Relais zu Relais tragen, bevor er erlischt, und im
## Polarlicht immer das richtige von drei Farbtoren treffen.

enum { ANFLUG, STAFFEL, TORE, HEIM }
const ABSCHNITTE: Array[String] = ["Durch die dunklen Ringe", "Die Funkenstaffel", "Tore im Polarlicht", "Heimflug"]
const RELAIS := 7
const TORZAHL := 7
const TORWEIT := 54.0
## Farbe und Form gehoeren fest zusammen, damit niemand Farben unterscheiden muss.
const TOR := [["tor_dreieck", Color(0.15, 1.0, 0.35), "GRÜNE Dreieck"], ["tor_viereck", Color(1.0, 0.45, 0.08), "ORANGE Viereck"], ["tor_kreis", Color(0.25, 0.50, 1.0), "BLAUEN Kreis"]]

var _relais: Array[MeshInstance3D] = []
var _strahlen: Array[MeshInstance3D] = []
var _relais_nr := 0
var _funke := 1.0
var _zeit_je := 1.0
var _erloschen := 0
var _funke_netz: MeshInstance3D
var _tore: Array[MeshInstance3D] = []
var _tor_mitte := Vector3.ZERO
var _tor_hin := Basis.IDENTITY
var _platz := [0, 1, 2]
var _richtig := 0
var _tor_da := false
var _tor_seit := 0.0
var _pause := 1.0
var _vorhaenge: Array[MeshInstance3D] = []
var _mond: MeshInstance3D
var _mond_fest := Hindernis.new()
var _sonde: MeshInstance3D
var _sondenlicht: MeshInstance3D


func _himmel_bauen() -> Himmel:
	return Himmel.new("uranus")


func abschnitte() -> Array[String]:
	return ABSCHNITTE


func _aufbauen() -> void:
	vorspann_dauer = 9.0
	felder.hoechstens = 46
	for i in 3:
		_relais.append(_spaet("relais", {"streulicht": 0.20}))
		_relais[i].scale = Vector3.ONE * 2.0
		_strahlen.append(_spaet("saeule", {"korn": load("res://grafik/oberflaeche.png"), "farbe": Color(0.30, 0.95, 1.0), "weite": 0.0, "oben": 0.0, "staerke": 1.8, "fluss": 6.0}, "fontaene"))
	_funke_netz = _blinklicht(Color(0.45, 0.95, 1.0), Vector3.ZERO, self)
	_funke_netz.visible = false
	_spaeter_dabei(_funke_netz)
	for t: Array in TOR:
		_tore.append(_spaet(t[0], {"farbe": t[1]}, "tor"))
	var netz := _vorhangnetz()
	for i in 4:
		var k := Himmel._koerper(netz, "vorhang", {"korn": load("res://grafik/oberflaeche.png")}, Vector3.ZERO, self)
		k.custom_aabb = AABB(Vector3(-0.6, -0.1, -0.3), Vector3(1.2, 1.2, 0.6))
		if i % 2:
			(k.material_override as ShaderMaterial).set_shader_parameter("unten", Color(0.10, 0.75, 1.0))
			(k.material_override as ShaderMaterial).set_shader_parameter("oben", Color(0.75, 0.15, 0.90))
		k.visible = false
		_spaeter_dabei(k)
		_vorhaenge.append(k)
	_mond = _spaet("daphnis", {"farbe": Vector3(0.30, 0.31, 0.34), "muster": 3.0}, "riese")
	_mond.scale = Vector3.ONE * 34.0
	_mond_fest.radius = 33.0
	_mond_fest.da = false
	hindernisse.append(_mond_fest)
	_sonde = _spaet("sonde", {"streulicht": 0.18})
	_sonde.scale = Vector3.ONE * 1.5
	_sondenlicht = _blinklicht(Color(1.0, 0.8, 0.3), Vector3(0, 2.6, 0), _sonde)
	_station_bauen()
	ort = Vector3(0, 0, 60)


## Senkrechte Flaeche mit vielen Spalten, 1 breit und 1 hoch. Der Shader laesst sie wehen.
func _vorhangnetz() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.center_offset = Vector3(0, 0.5, 0)
	q.subdivide_width = 40
	q.subdivide_depth = 6
	return q


func _abschnitt_beginnen(nr: int) -> void:
	match nr:
		ANFLUG:
			var p: Array[Vector3] = []
			for i in 11:
				p.append(Vector3(sin(i * 0.9 + _keim) * 60.0, sin(i * 1.3 + _keim * 0.7) * 34.0, -170.0 - i * 158.0))
			_kurs(p, (p[-1] - p[-2]).normalized())
			_mond.position = p[6] + Vector3(128.0, -8.0, -40.0)
			_mond.visible = true
			_mond_fest.ort = _mond.position
			_mond_fest.da = true
		STAFFEL:
			felder.hoechstens = 24
			felder.neu_aufstellen(ort)
			funk.emit("KAPITÄN YILMAZ", "Unser Funknetz ist tot. Trag den Energiefunken von Relais zu Relais, dann springt es wieder an.")
			funk.emit("KAPITÄN YILMAZ", "Beeil dich, der Funke hält nicht lange! Boost hilft.")
			_relais_nr = 0
			for i in 3:
				_relais[i].position = _naechster_platz(ort if i == 0 else _relais[i - 1].position, i, 330.0 if i == 0 else 300.0)
				_relais[i].visible = true
			_funke_laden(1.5)
			var q := _relais[2].position
			_sonde.position = q + _kurs_jetzt() * Vector3(-85.0, 22.0, -120.0)
			_sonde.visible = true
		TORE:
			felder.hoechstens = 12
			felder.neu_aufstellen(ort)
			_funke_netz.visible = false
			zaehler = 0
			_tor_da = false
			_pause = 5.0
			funk.emit("KAPITÄN YILMAZ", "Das Netz läuft! Jetzt die Schilde: Flieg durch die Farbtore, aber immer durch das richtige.")
			funk.emit("KAPITÄN YILMAZ", "Oben steht, welches dran ist. Jedes Tor hat seine eigene Farbe und Form.")
			for i in 4:
				_vorhang_stellen(i, 260.0 + i * 230.0)
		HEIM:
			for t in _tore:
				t.visible = false
			funk.emit("KAPITÄN YILMAZ", "Alles leuchtet wieder! Wir hören sogar die Erde. Folge den Ringen zu uns nach Hause.")
			felder.hoechstens = 34
			felder.neu_aufstellen(ort)
			_heimkurs(11, 2050.0, ort.y + 20.0)


func _abschnitt_schritt(nr: int, delta: float) -> void:
	_verstecke_schritt()
	if nr != STAFFEL and _relais[0].visible and _dauer > 12.0:
		for i in 3:
			_relais[i].visible = false
			_strahlen[i].visible = false
	match nr:
		ANFLUG:
			if strecke.fertig():
				_geschafft()
		STAFFEL: _staffel_schritt(delta)
		TORE:
			_vorhaenge_schritt()
			_tore_schritt(delta)
		HEIM:
			_vorhaenge_schritt()
			_heimflug_schritt(delta)


# ---------------------------------------------------------------- Funkenstaffel

func _naechster_platz(von: Vector3, nr: int, weit: float) -> Vector3:
	var gier := sin(nr * 2.1 + _keim) * 0.75
	var nick := sin(nr * 1.7 + _keim * 0.5) * 0.30
	return von + _voraus() * Basis.from_euler(Vector3(nick, gier, 0)) * Vector3(0, 0, -weit)


func _funke_laden(mal := 1.0) -> void:
	_funke = 1.0
	_zeit_je = maxf(ort.distance_to(_relais[0].position), 120.0) / reise * ([2.1, 1.6, 1.32][Einstellungen.schwierigkeit] as float) * mal


## Lichtstrahl zwischen zwei Relais. Er geht an, sobald der Funke uebergeben ist.
func _strahl_legen(k: MeshInstance3D, von: Vector3, nach: Vector3) -> void:
	var r := nach - von
	var y := r.normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized()
	k.transform = Transform3D(Basis(x, y, x.cross(y)).scaled_local(Vector3(2.4, r.length(), 2.4)), von)
	k.visible = true


func _staffel_schritt(delta: float) -> void:
	for r in _relais:
		r.rotate_y(delta * 0.5)
	_funke_netz.visible = true
	_funke_netz.position = ort + lage * Vector3(0, 1.4, -4.0)
	_funke_netz.scale = Vector3.ONE * (2.0 + 5.0 * _funke) * (0.85 + 0.15 * sin(zeit * 21.0))
	var vorher := _funke
	_funke -= delta / _zeit_je
	if _funke < 0.3 and fmod(_dauer, 0.8) < delta:
		Klang.effekt("klick", 1.5, -2.0)
	var ziel_ := _relais[0].position
	if ort.distance_to(ziel_) < 25.0:
		zaehler += 1
		_relais_nr += 1
		restzeit += maxf(_funke, 0.0)
		_gutschreiben(200 + roundi(maxf(_funke, 0.0) * 300.0))
		boost = minf(1.0, boost + 0.45)
		Klang.effekt("ring", pow(2.0, [0, 2, 4, 7, 9, 12, 16][mini(zaehler, 7) - 1] / 12.0))
		_effekte.blitz(ziel_, 20.0, zeit, 0.6, Color(0.4, 0.95, 1.0))
		meldung.emit("Relais %d von %d leuchtet" % [zaehler, RELAIS], "gut")
		if zaehler >= RELAIS:
			_geschafft()
			return
		if zaehler == 2:
			funk.emit("KAPITÄN YILMAZ", "Wusstest du? Der Uranus rollt auf der Seite um die Sonne, wie eine Kugel. Ein Winter dauert 21 Jahre!")
		elif zaehler == 5:
			_meteore(6)
		# Das vorderste rueckt nach hinten, die anderen eins vor.
		var alt: MeshInstance3D = _relais.pop_front()
		_strahl_legen(_strahlen[zaehler % 3], ziel_, _relais[0].position)
		alt.position = _naechster_platz(_relais[1].position, zaehler + 2, 300.0)
		_relais.append(alt)
		_funke_laden()
	elif _funke <= 0.0 and vorher > 0.0:
		_erloschen += 1
		_seit_treffer = 0.0
		_treffer_licht = 0.6
		combo = 0
		Klang.effekt("warnung", 0.8)
		meldung.emit("Funke erloschen!  Hier kommt ein neuer", "schlecht")
		_neu_voraus()
	elif _vorbei(ziel_, 140.0):
		_neu_voraus()


## Verpasst oder erloschen: Das Relais kommt wieder von vorn, mit frischem Funken.
func _neu_voraus() -> void:
	for i in 3:
		_relais[i].position = ort - lage.z * 300.0 if i == 0 else _naechster_platz(_relais[i - 1].position, zaehler + i, 300.0)
		_strahlen[i].visible = false
	_funke_laden(1.2)


# ---------------------------------------------------------------- Farbtore

func _tore_stellen() -> void:
	_tor_da = true
	_tor_seit = 0.0
	_tor_hin = Basis.from_euler(Vector3(clampf(_nick * 0.5, -0.25, 0.25), _gier + sin(zaehler * 2.3 + _keim) * 0.35, 0))
	_tor_mitte = ort + _tor_hin * Vector3(0, 0, -285.0)
	_platz.shuffle()
	var alt := _richtig
	_richtig = randi() % 3
	if _richtig == alt:
		_richtig = (alt + 1 + randi() % 2) % 3
	for t in _tore:
		t.visible = true
	Klang.effekt("signal", [1.0, 1.25, 1.5][_richtig])


## spaeter: so viele Sekunden im Voraus, damit man zielen kann.
func _torort(nr: int, spaeter := 0.0) -> Vector3:
	var bewegt: bool = zaehler >= [6, 4, 2][Einstellungen.schwierigkeit]
	var w: float = (_tor_seit + spaeter) * [0.28, 0.36, 0.46][Einstellungen.schwierigkeit]
	var x: float = (_platz[nr] - 1) * TORWEIT
	var y := 0.0
	if bewegt: # Sie kreisen gemeinsam um die Mitte.
		x = cos(w + _platz[nr] * TAU / 3.0) * 37.0
		y = sin(w + _platz[nr] * TAU / 3.0) * 37.0
	return _tor_mitte + _tor_hin * Vector3(x, y, 0)


func _tore_schritt(delta: float) -> void:
	if not _tor_da:
		_pause -= delta
		if _pause <= 0.0:
			_tore_stellen()
		return
	_tor_seit += delta
	for i in 3:
		_tore[i].transform = Transform3D(_tor_hin.scaled(Vector3.ONE * 1.5), _torort(i))
	var r := _tor_hin.inverse() * (ort - _tor_mitte)
	if r.z > 0.0 and not _vorbei(_tor_mitte, 170.0):
		return
	var durch := -1
	for i in 3:
		var q := _tor_hin.inverse() * (ort - _torort(i))
		if absf(q.z) < 12.0 and Vector2(q.x, q.y).length() < 18.5:
			durch = i
	_tor_da = false
	for t in _tore:
		t.visible = false
	_pause = 1.3
	if durch == _richtig:
		zaehler += 1
		_gutschreiben(400)
		boost = minf(1.0, boost + 0.4)
		Klang.effekt("ring", 1.0 + 0.07 * zaehler)
		_effekte.blitz(ort - lage.z * 20.0, 30.0, zeit, 0.6, TOR[_richtig][1])
		meldung.emit("Richtig!   %d von %d" % [zaehler, TORZAHL], "gut")
		if zaehler >= TORZAHL:
			_geschafft()
		elif zaehler == 2:
			funk.emit("KAPITÄN YILMAZ", "Siehst du das Leuchten? Das ist Polarlicht. Hier flackert es fast um den ganzen Planeten.")
		elif zaehler == [6, 4, 2][Einstellungen.schwierigkeit]:
			funk.emit("KAPITÄN YILMAZ", "Vorsicht, jetzt bewegen sich die Tore. Schau genau hin, wohin deins wandert!")
	elif durch >= 0:
		_zusammenstoss(2.0)
		_erloschen += 1
		meldung.emit("Falsches Tor!  Gleich noch einmal", "schlecht")
	else:
		meldung.emit("Vorbei!  Gleich noch einmal", "warnung")


# ---------------------------------------------------------------- Polarlicht und Verstecke

func _vorhang_stellen(i: int, weit: float) -> void:
	var seite := 1.0 if i % 2 else -1.0
	var b := _kurs_jetzt()
	_vorhaenge[i].transform = Transform3D(b * Basis(Vector3.UP, PI / 2 + seite * 0.35).scaled_local(Vector3(620.0, 290.0, 300.0)), ort + b * Vector3(seite * randf_range(120.0, 190.0), -130.0, -weit))
	_vorhaenge[i].visible = true


func _vorhaenge_schritt() -> void:
	for i in 4:
		if _vorhaenge[i].visible and _vorbei(_vorhaenge[i].position, 330.0):
			if abschnitt == TORE:
				_vorhang_stellen(i, 720.0)
			else:
				_vorhaenge[i].visible = false


func _verstecke_schritt() -> void:
	if _mond.visible:
		if ort.distance_to(_mond.position) < 74.0 and _entdeckt("Unbekannter Ringhirte", 1200):
			funk.emit("KAPITÄN YILMAZ", "Ein Mond, den keine Karte kennt! Er hält die schmalen Ringe zusammen, wie ein Hirte seine Herde.")
		if _vorbei(_mond.position, 400.0):
			_mond.visible = false
			_mond_fest.da = false
	if _sonde.visible:
		_blinken(_sondenlicht)
		_sonde.rotate_y(0.004)
		if ort.distance_to(_sonde.position) < 48.0 and _entdeckt("Der ferne Besucher", 1500):
			funk.emit("KAPITÄN YILMAZ", "Eine sehr alte Raumsonde! Nur ein einziges Mal kam früher eine hier vorbei, im Jahr 1986.")
		if _vorbei(_sonde.position, 300.0):
			if abschnitt <= TORE and not "Der ferne Besucher" in entdeckungen:
				_sonde.position = ort + _kurs_jetzt() * Vector3(-95.0, 24.0, -620.0)
			else:
				_sonde.visible = false


func versteck() -> Variant:
	if _mond.visible and not "Unbekannter Ringhirte" in entdeckungen and ort.distance_to(_mond.position) < 420.0 and _mond.position.z < ort.z:
		return _mond.position + Vector3(0, 58.0, 0)
	if _sonde.visible and abschnitt == TORE and not "Der ferne Besucher" in entdeckungen and not _vorbei(_sonde.position, 0.0):
		return _sonde.position
	return null


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == ANFLUG:
		if nr == 1:
			funk.emit("KAPITÄN YILMAZ", "Die Brocken hier sind schwarz wie Kohle. Halte die Augen offen!")
		elif nr == 4:
			funk.emit("KAPITÄN YILMAZ", "Der Uranus hat dreizehn Ringe. Sie stehen fast senkrecht, weil der ganze Planet umgekippt ist.")
		elif nr == 8:
			_meteore(6)
	elif abschnitt == HEIM and nr in [2, 6]:
		_meteore(7)


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	var platz := Vector3(-12.0, 5.0, 30.0)
	var hin := Vector3(0.36, lerpf(0.10, -0.12, smoothstep(0.0, 5.0, zeit)), -0.92).normalized()
	return ueberblenden(Transform3D(Basis.looking_at(hin), platz), ende, smoothstep(4.8, 8.8, zeit))


func begruessung() -> Array:
	if abschnitt != ANFLUG:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "URANUS"], ["", "Mission:  Der gekippte Planet"], ["KAPITÄN YILMAZ", "Endlich ein Schiff! Seit dem Magnetsturm sind wir hier draußen ganz allein. Folge den Ringen zu mir."]]


func zielort() -> Variant:
	match abschnitt:
		STAFFEL: return _relais[0].position
		TORE:
			if _tor_da and (automatik or Einstellungen.schwierigkeit == 0):
				return _torort(_richtig)
			# Nur aus der Ferne zeigt der Pfeil, wo die drei Tore stehen. Welches richtig ist, muss man sehen.
			return _tor_mitte if _tor_da and ort.distance_to(_tor_mitte) > 200.0 else null
	return null if im_abspann else super()


func wunschort() -> Variant:
	return _torort(_richtig, ort.distance_to(_tor_mitte) / tempo) if abschnitt == TORE and _tor_da else zielort()


func zielmarke() -> Variant:
	if abschnitt == TORE:
		return _torort(_richtig) if _tor_da and Einstellungen.schwierigkeit == 0 else null
	return zielort() if abschnitt == STAFFEL else null


func auftrag() -> String:
	match abschnitt:
		STAFFEL: return "Bring den Funken zum Relais   %s" % _weit(_relais[0].position)
		TORE: return ("Flieg durch das %s" if _richtig < 2 else "Flieg durch den %s") % TOR[_richtig][2] if _tor_da else ""
		HEIM: return "" if im_abspann else "Folge den Ringen zur Station"
	return "Flieg durch den hellen Ring"


func anzeige() -> Array[String]:
	match abschnitt:
		STAFFEL: return ["Relais  %d / %d" % [zaehler, RELAIS], ""]
		TORE: return ["Tore  %d / %d" % [zaehler, TORZAHL], ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	return ["Energiefunke", snappedf(clampf(_funke, 0.0, 1.0), 0.04)] if abschnitt == STAFFEL else []


func ergebnis() -> Dictionary:
	return _wertung("Der gekippte Planet", [["Relais und Tore", "%d von %d" % [RELAIS + TORZAHL, RELAIS + TORZAHL]], ["Fehler", str(_erloschen)]], _erloschen <= 1, 2)

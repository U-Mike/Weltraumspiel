class_name Plutoflug
extends Missionsflug
## Finale "Das ferne Herz": sechs Leuchtfeuer in Herzform setzen, einen Kometen zerschiessen, der darauf zurast,
## die Lichter vor seinen Truemmern schuetzen und zum Schluss ueber das leuchtende Herz fliegen, waehrend alle Funkpartner gruessen.

enum { ANFLUG, FEUER, KOMET, TRUEMMER, FINALE }
const ABSCHNITTE: Array[String] = ["Über die Eisberge", "Sechs Lichter für das Herz", "Der Komet", "Trümmer über dem Herzen", "Das leuchtende Herz"]
const FEUERZAHL := 6
## Die ebenste Gegend der Landschaft, hier liegt das Herz.
const HERZ := Vector3(2140, 0, 610)
const GROSS := 330.0
const TEILE := 10
const GRUESSE := [["BASIS LUNA", "Hier Mondbasis! Wir sehen dein Licht. Ohne dich wären unsere Messstationen noch immer stumm."],
	["CERES", "Ceres grüßt den mutigsten Piloten im ganzen Gürtel!"],
	["DR. OKORO", "Jupiter an Pluto: Die Sonde, die du gerettet hast, sendet noch immer."],
	["APHRODITE", "Die ganze Wolkenstadt winkt dir von der Venus zu!"],
	["DR. RENN", "Station Huygens hier. Vom Merkur bis zum Pluto: Du hast alle verbunden. Danke, Pilot!"]]

var _platz := PackedVector3Array()
var _leuchten: Array[MeshInstance3D] = []
var _lichter: Array[MeshInstance3D] = []
var _saeulen: Array[MeshInstance3D] = []
var _marke_strahl: MeshInstance3D
var _linie: MeshInstance3D
var _komet: Eisriese
var _komet_leben: float = [8.0, 13.0, 18.0][Einstellungen.schwierigkeit]
var _schweif: MeshInstance3D
var _wurf := 4.0
var _ende_komet := 0.0
## Der Komet dreht seine Schwachstellen weg und schleudert Eis.
var _zu := 0.0
## Fallende Truemmer: {netz, schein, feuer (Nummer), von, t}. Ihre Ziele stehen in sonderziele hinter denen des Kometen.
var _teile: Array[Dictionary] = []
var _teil_nr := 0
var _teil_pause := 3.0
var _aus: Array[int] = []
var _verloren := 0
var _hin := Vector3.FORWARD
var _kapsel: MeshInstance3D
var _kapsellicht: MeshInstance3D
var _vulkan: MeshInstance3D
var _vulkan_ort := Vector3.ZERO
var _finale_da := false
var _gegruesst := 0


func _himmel_bauen() -> Himmel:
	return Himmel.new("pluto_boden")


func _felder_bauen() -> Felder:
	return Felder.new(_keim, 0.0, true)


func abschnitte() -> Array[String]:
	return ABSCHNITTE


## Herzkurve, t von 0 bis 1, Spitze unten bei t = 0. Liefert x (rechts) und z (unten positiv).
static func _herz(t: float) -> Vector2:
	var w := PI + t * TAU
	return Vector2(-pow(absf(sin(w)), 3.0) * signf(sin(w)), -(13.0 * cos(w) - 5.0 * cos(2.0 * w) - 2.0 * cos(3.0 * w) - cos(4.0 * w)) / 16.0) + Vector2(0, -0.08)


func _boden(x: float, z: float, ueber := 0.0) -> Vector3:
	return Vector3(x, gelaende.hoehe(x, z) + ueber, z)


func _aufbauen() -> void:
	vorspann_dauer = 9.5
	_gelaende_bauen("pluto")
	var korn := load("res://grafik/oberflaeche.png")
	for i in FEUERZAHL:
		var q := _herz([0.0, 0.22, 0.38, 0.5, 0.62, 0.78][i]) * GROSS
		_platz.append(_boden(HERZ.x + q.x, HERZ.z + q.y))
		var k := _spaet("leuchtfeuer", {"streulicht": 0.22})
		k.scale = Vector3.ONE * 2.6
		k.position = _platz[i]
		_leuchten.append(k)
		_lichter.append(_blinklicht(Color(1.0, 0.78, 0.40), Vector3(0, 3.8, 0), k))
		_lichter[i].scale = Vector3.ONE * 5.0
		var s := _spaet("saeule", {"korn": korn, "farbe": Color(1.0, 0.72, 0.40), "weite": 0.0, "staerke": 1.3, "fluss": 0.8}, "fontaene")
		s.transform = Transform3D(Basis.from_scale(Vector3(9.0, 480.0, 9.0)), _platz[i])
		_saeulen.append(s)
	_marke_strahl = _spaet("saeule", {"farbe": Color(0.2, 1.0, 0.5)}, "saeule")
	_linie_bauen()
	_komet = Eisriese.new(_komet_leben, true)
	add_child(_komet)
	_komet.visible = false
	_spaeter_dabei(_komet)
	sonderziele.append_array(_komet.ziele)
	hindernisse.append(_komet.hindernis)
	for i in 3:
		var n := _spaet("fels_a", {"leuchten": Color(1.0, 0.42, 0.12), "staerke": 1.5}, "probe")
		n.scale = Vector3.ONE * 10.0
		var glut := _spaet("saeule", {"korn": korn, "farbe": Color(1.0, 0.45, 0.15), "staerke": 1.8, "fluss": 3.0}, "fontaene")
		_teile.append({"netz": n, "glut": glut, "feuer": 0, "von": Vector3.ZERO, "t": -1.0})
		var z := Sonderziel.new()
		z.radius = 10.0
		z.breit = 0.04
		z.fern = 330.0
		z.offen = false
		sonderziele.append(z)
	_schweif = _spaet("saeule", {"korn": korn, "farbe": Color(0.35, 0.75, 1.0), "staerke": 1.5, "fluss": 2.2}, "fontaene")
	_kapsel = _spaet("landestufe", {"streulicht": 0.20})
	_kapsel.scale = Vector3.ONE * 1.8
	_kapsellicht = _blinklicht(Color(1.0, 0.80, 0.25), Vector3(0, 5.0, 0), _kapsel)
	_vulkan = _spaet("saeule", {"korn": korn, "farbe": Color(0.85, 0.55, 0.70), "staerke": 1.2}, "fontaene")
	var v := HERZ + Vector3(-560.0, 0, -140.0)
	_vulkan_ort = _boden(v.x, v.z)
	_vulkan.transform = Transform3D(Basis.from_scale(Vector3(24.0, 170.0, 24.0)), _vulkan_ort)
	_vulkan.visible = true
	_versetzen(Vector3(1190, 330, 2330), _gier_nach(Vector3(1190, 0, 2330), HERZ))


static func _gier_nach(von: Vector3, nach: Vector3) -> float:
	return atan2(von.x - nach.x, von.z - nach.z)


## Leuchtendes Band am Boden entlang der ganzen Herzkurve.
func _linie_bauen() -> void:
	var p := PackedVector3Array()
	var idx := PackedInt32Array()
	var n := 96
	for i in n + 1:
		var a := _herz(float(i % n) / n) * GROSS
		var b := _herz(float((i + 1) % n) / n) * GROSS
		var quer := (b - a).orthogonal().normalized() * 3.2
		for s: float in [-1.0, 1.0]:
			p.append(_boden(HERZ.x + a.x + quer.x * s, HERZ.z + a.y + quer.y * s, 3.0))
		if i < n:
			idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = p
	d[Mesh.ARRAY_INDEX] = idx
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	_linie = MeshInstance3D.new()
	_linie.mesh = netz
	_linie.material_override = Himmel.material("tor", {"farbe": Color(1.0, 0.45, 0.42)})
	_linie.visible = false
	add_child(_linie)
	_spaeter_dabei(_linie)


func _startplatz_mitte() -> void:
	var wo := HERZ + Vector3(-80.0, 0, 760.0)
	_versetzen(_boden(wo.x, wo.z, 60.0), 0.0)


func vorspann_ueberspringen() -> void:
	super()
	if abschnitt == ANFLUG:
		ort += _kurs_jetzt() * Vector3(0, -10.0, -110.0)


func _abschnitt_beginnen(nr: int) -> void:
	for i in FEUERZAHL:
		_leuchten[i].visible = nr > FEUER
	match nr:
		ANFLUG:
			var p: Array[Vector3] = []
			var ziel_ := HERZ + Vector3(-30.0, 0, 560.0)
			for i in 11:
				var t := (i + 0.7) / 10.7
				var q := ort.lerp(ziel_, t) + _kurs_jetzt() * Vector3(sin(i * 1.15 + _keim) * 70.0 * sin(t * PI), 0, 0)
				q.y = maxf(lerpf(300.0, 0.0, smoothstep(0.0, 0.8, t)), gelaende.gipfel(q.x, q.z, 30.0) + 30.0)
				p.append(q)
			_kurs(p, Vector3.FORWARD)
			var k := p[4] + _kurs_jetzt() * Vector3(-95.0, 0, -20.0)
			var tief := gelaende.senke(k.x, k.z, 50.0)
			_kapsel.position = _boden(tief.x, tief.y)
			_kapsel.visible = true
		FEUER:
			zaehler = 0
			funk.emit("ZENTRALE", "Da ist es, das berühmte Herz des Pluto! Eine Ebene aus gefrorenem Stickstoff, groß wie ein ganzes Land.")
			funk.emit("ZENTRALE", "Flieg tief durch jeden grünen Lichtstrahl. Dabei setzt du ein Leuchtfeuer ab.")
			_marke_stellen()
		KOMET:
			_marke_strahl.visible = false
			Klang.musik("spannung")
			Klang.effekt("warnung")
			funk.emit("ZENTRALE", "Achtung! Ein Komet rast auf das Herz zu! Er würde alle Lichter zerstören.")
			funk.emit("ZENTRALE", "Triff seine sechs glühenden Schwachstellen. Er dreht sich, warte auf die nächste!")
			restzeit = [190.0, 150.0, 115.0][Einstellungen.schwierigkeit]
			_hin = _kurs_jetzt() * Vector3.FORWARD
			_komet.aufstellen(Vector3(ort.x, 95.0, ort.z) + _hin * 420.0, _hin)
			_schweif.visible = true
		TRUEMMER:
			_teil_nr = 0
			_teil_pause = 4.0
			_wechseln(_zurueck)
		FINALE:
			_linie.visible = true
			for s in _saeulen:
				s.visible = true
			Klang.musik("pluto")
			_wechseln(_zum_herz)


func _abschnitt_schritt(nr: int, delta: float) -> void:
	_verstecke_schritt()
	match nr:
		ANFLUG:
			if strecke.fertig():
				_geschafft()
		FEUER: _feuer_schritt()
		KOMET: _komet_schritt(delta)
		TRUEMMER: _truemmer_schritt(delta)
		FINALE: _finale_schritt(delta)


# ---------------------------------------------------------------- Leuchtfeuer

func _marke_stellen() -> void:
	_marke_strahl.visible = true
	_marke_strahl.transform = Transform3D(Basis.from_scale(Vector3(24.0, 240.0, 24.0)), _platz[zaehler])


func _feuer_schritt() -> void:
	var q := _platz[zaehler]
	if Vector2(ort.x - q.x, ort.z - q.z).length() > 30.0:
		return
	_leuchten[zaehler].visible = true
	_effekte.blitz(q + Vector3.UP * 12.0, 24.0, zeit, 0.8, Color(1.0, 0.80, 0.45))
	_gutschreiben(400)
	boost = minf(1.0, boost + 0.5)
	Klang.effekt("bergung", pow(2.0, [0, 2, 4, 7, 9, 12][zaehler] / 12.0))
	zaehler += 1
	meldung.emit("Leuchtfeuer %d von %d brennt" % [zaehler, FEUERZAHL], "gut")
	if zaehler >= FEUERZAHL:
		_geschafft()
		return
	_marke_stellen()
	if zaehler == 1:
		funk.emit("ZENTRALE", "Es leuchtet! Von hier braucht sein Licht über fünf Stunden bis zur Erde.")
	elif zaehler == 3:
		funk.emit("ZENTRALE", "Der große Mond über dir heißt Charon. Er und Pluto zeigen sich immer dasselbe Gesicht.")
	if zaehler in [2, 4]:
		_meteore(7)


# ---------------------------------------------------------------- Komet

func _komet_schritt(delta: float) -> void:
	if _ende_komet > 0.0:
		_ende_komet -= delta
		zeitlupe = move_toward(zeitlupe, 1.0, delta * 0.6)
		if _ende_komet <= 0.0:
			zeitlupe = 1.0
			_geschafft()
		return
	_komet.schritt(delta, zeit, ort)
	_schweif_legen()
	if _zu > 0.0:
		_zu -= delta
		for z in _komet.ziele:
			z.offen = false
		if _zu <= 0.0:
			funk.emit("ZENTRALE", "Er dreht sich zurück. Jetzt!")
	if _dauer > 6.0:
		restzeit -= delta
	if restzeit <= 0.0:
		_scheitern("Der Komet hat das Herz getroffen.")
		return
	_wurf -= delta
	if _wurf <= 0.0 and ort.distance_to(_komet.position) < 260.0:
		_wurf = ([4.0, 2.8, 2.0][Einstellungen.schwierigkeit] as float) * (0.35 if _zu > 0.0 else 0.7 if _komet.uebrig() <= 3 else 1.0)
		var seite := lage * Vector3(randf_range(-1, 1), randf_range(-0.6, 0.9), 0)
		var von := _komet.position + (seite + (ort - _komet.position).normalized() * 0.7).normalized() * _komet.radius
		var t := 3.2
		var nach := ort - lage.z * tempo * t + lage * Vector3(randf_range(-8, 8), randf_range(-5, 6), 0)
		felder.stueck(von, (nach - von) / t, randf_range(1.5, 2.8), zeit + t + 3.0, true)
		Klang.effekt("explosion_klein", 0.7, -10.0)


## Der Schweif eines Kometen zeigt immer von der Sonne weg.
func _schweif_legen() -> void:
	var y := -himmel.sonne
	var x := y.cross(Vector3.UP).normalized()
	_schweif.transform = Transform3D(Basis(x, y, x.cross(y)).scaled_local(Vector3(75.0, 640.0, 75.0)), _komet.position + y * 20.0)


func _sonder_treffer(nr: int) -> void:
	if nr >= _komet.ziele.size():
		_teil_getroffen(nr - _komet.ziele.size())
		return
	_komet.getroffen()
	var z := sonderziele[nr]
	if z.leben > 0.0:
		return
	_gutschreiben(500)
	_effekte.blitz(z.ort, 32.0, zeit, 0.7, Color(0.6, 0.85, 1.0))
	_effekte.splittern(z.ort, 8.0, 18, zeit, _hin * _komet.tempo * 0.6)
	Klang.effekt("explosion_gross", 0.8, 1.0)
	_ruetteln = maxf(_ruetteln, 0.7)
	var n := _komet.uebrig()
	if n == 0:
		_komet_besiegt()
		return
	meldung.emit("Noch %d Schwachstelle%s" % [n, "" if n == 1 else "n"], "gut")
	if n == 3:
		funk.emit("ZENTRALE", "Er bricht auf und schleudert Eis! Weich aus, gleich liegen die Stellen wieder frei!")
		_zu = 9.0
		_komet.schrumpfen(48.0)


func _komet_besiegt() -> void:
	var bonus := roundi(restzeit) * 40
	punkte += bonus
	_ende_komet = 3.4
	zeitlupe = 0.22
	_ruetteln = 1.0
	_schweif.visible = false
	for g: Array in [[150.0, 1.6, Color(0.55, 0.85, 1.0)], [80.0, 1.0, Color(1.0, 0.95, 0.85)]]:
		_effekte.blitz(_komet.position, g[0], zeit, g[1], g[2])
	for i in 12:
		var r := Vector3.UP.rotated(-lage.z, TAU * i / 12.0)
		felder.stueck(_komet.position + r * 30.0, r * 30.0 + _hin * _komet.tempo, 3.0 + i % 4, zeit + 8.0, i % 2 == 0)
		_effekte.splittern(_komet.position + r * 26.0, 8.0, 7, zeit, _hin * _komet.tempo * 0.7)
	_komet.verschwinden()
	Klang.effekt("explosion_gross", 0.5, 4.0)
	Klang.effekt("impuls", 0.6)
	for i in Felder.KRISTALLE:
		felder.kristall(_komet.position, 1)
	meldung.emit("Komet zerstört!   Zeitbonus +%d" % bonus, "gut")


# ---------------------------------------------------------------- Truemmer

func _zurueck() -> void:
	_versetzen(HERZ + Vector3(60.0, 90.0, 820.0), 0.07)
	gelaende.folgen(ort)
	_vulkan.visible = false
	for i in Felder.STUECKE:
		felder.stuecke[i][3] = 0.0
	Klang.effekt("warnung")
	funk.emit("ZENTRALE", "Seine Trümmer fallen auf das Herz! Schieß sie ab, bevor sie unsere Lichter treffen.")


func _teil_starten(i: int) -> void:
	var t := _teile[i]
	# Nie zwei Truemmer auf dasselbe Leuchtfeuer.
	var frei := []
	for k in FEUERZAHL:
		if not k in _aus and not _teile.any(func(a: Dictionary) -> bool: return a["t"] >= 0.0 and a["feuer"] == k):
			frei.append(k)
	if frei.is_empty():
		return
	t["feuer"] = frei[randi() % frei.size()]
	t["von"] = _platz[t["feuer"]] + Vector3(randf_range(-190, 190), 400.0, randf_range(-190, 190))
	t["t"] = 0.0
	t["netz"].visible = true
	t["glut"].visible = true
	var z := sonderziele[_komet.ziele.size() + i]
	z.leben = [2.0, 3.0, 5.0][Einstellungen.schwierigkeit]
	z.ort = t["von"]
	z.offen = true
	_teil_nr += 1


func _truemmer_schritt(delta: float) -> void:
	if _wechsel >= 0.0 and _wechsel < 1.0:
		return
	_teil_pause -= delta
	var unterwegs := 0
	for i in 3:
		var t := _teile[i]
		if t["t"] < 0.0:
			if _teil_nr < TEILE and _teil_pause <= 0.0 and i <= _teil_nr / 3:
				_teil_starten(i)
				_teil_pause = 3.5
			continue
		unterwegs += 1
		t["t"] += delta / ([44.0, 34.0, 27.0][Einstellungen.schwierigkeit] as float)
		var nach := _platz[t["feuer"]]
		var wo: Vector3 = (t["von"] as Vector3).lerp(nach, t["t"])
		var y := ((t["von"] as Vector3) - nach).normalized()
		var x := y.cross(Vector3.RIGHT).normalized()
		t["netz"].position = wo
		t["netz"].rotate_y(delta * 1.7)
		t["glut"].transform = Transform3D(Basis(x, y, x.cross(y)).scaled_local(Vector3(26.0, 120.0, 26.0)), wo)
		sonderziele[_komet.ziele.size() + i].ort = wo
		if t["t"] >= 1.0:
			_teil_weg(i)
			_aus.append(t["feuer"])
			_leuchten[t["feuer"]].visible = false
			_verloren += 1
			_effekte.blitz(nach, 60.0, zeit, 1.0)
			Klang.effekt("explosion_gross", 0.7, 1.0)
			_ruetteln = maxf(_ruetteln, 0.6)
			meldung.emit("Ein Leuchtfeuer ist erloschen!", "schlecht")
	if _teil_nr < TEILE or unterwegs > 0:
		return
	if _aus.is_empty():
		_geschafft()
		return
	# Was erloschen ist, wird neu angezuendet.
	var q := _platz[_aus[0]]
	_marke_strahl.visible = true
	_marke_strahl.transform = Transform3D(Basis.from_scale(Vector3(24.0, 240.0, 24.0)), q)
	if Vector2(ort.x - q.x, ort.z - q.z).length() < 30.0:
		_leuchten[_aus.pop_front()].visible = true
		_marke_strahl.visible = false
		_effekte.blitz(q + Vector3.UP * 12.0, 24.0, zeit, 0.8, Color(1.0, 0.80, 0.45))
		Klang.effekt("bergung")
		meldung.emit("Es brennt wieder!", "gut")


func _teil_weg(i: int) -> void:
	_teile[i]["t"] = -1.0
	_teile[i]["netz"].visible = false
	_teile[i]["glut"].visible = false
	sonderziele[_komet.ziele.size() + i].offen = false
	sonderziele[_komet.ziele.size() + i].leben = 0.0


func _teil_getroffen(i: int) -> void:
	var z := sonderziele[_komet.ziele.size() + i]
	if z.leben > 0.0:
		return
	_teil_weg(i)
	_gutschreiben(300)
	boost = minf(1.0, boost + 0.3)
	_effekte.blitz(z.ort, 42.0, zeit, 0.7)
	_effekte.splittern(z.ort, 9.0, 16, zeit)
	Klang.effekt("explosion_gross", 0.95)
	meldung.emit("Abgeschossen!", "gut")


## Das Stueck, das als naechstes einschlaegt, oder null.
func _teil_ziel() -> Variant:
	var best := -1.0
	var wo: Variant = null
	for i in 3:
		if _teile[i]["t"] > best:
			best = _teile[i]["t"]
			wo = sonderziele[_komet.ziele.size() + i].ort
	return wo


# ---------------------------------------------------------------- Finale

func _zum_herz() -> void:
	_finale_da = true
	_versetzen(HERZ + Vector3(140.0, 120.0, 1180.0), 0.12, -0.04)
	var p: Array[Vector3] = []
	for i in 9:
		var t := i / 8.0
		var q := HERZ + Vector3(lerpf(120.0, 0.0, t) + sin(i * 1.1) * 55.0, 0, lerpf(1010.0, -160.0, t))
		q.y = maxf(lerpf(112.0, -10.0, sin(t * PI * 0.85)), gelaende.gipfel(q.x, q.z, 30.0) + 26.0)
		p.append(q)
	_kurs(p, Vector3.FORWARD)
	_schauplatz_licht()
	funk.emit("ZENTRALE", "Der Himmel ist frei. Sieh nur, dein Herz leuchtet! Flieg noch einmal darüber, das hast du dir verdient.")


func _schauplatz_licht() -> void:
	gelaende.folgen(ort)
	_vulkan.visible = false


func _gruessen() -> void:
	if _gegruesst < GRUESSE.size():
		funk.emit(GRUESSE[_gegruesst][0], GRUESSE[_gegruesst][1])
		_gegruesst += 1


func _finale_schritt(delta: float) -> void:
	if not _finale_da:
		return
	for i in FEUERZAHL:
		(_saeulen[i].material_override as ShaderMaterial).set_shader_parameter("staerke", 1.2 + 0.7 * sin(zeit * 1.6 - i * 1.05))
	if not im_abspann:
		if strecke.fertig():
			im_abspann = true
			ziel.clear()
			_abspann_zeit = 0.0
			Klang.effekt("impuls", 0.7)
		return
	_abspann_zeit += delta
	# Das Schiff zieht einen weiten Bogen um das Herz, die Kamera steigt hoch hinauf.
	_gier += delta * 0.16
	_nick = lerpf(_nick, 0.10 * (1.0 - smoothstep(3.0, 7.0, _abspann_zeit)), 1.0 - exp(-1.2 * delta))
	if fmod(_abspann_zeit, 0.7) < delta and _abspann_zeit < 11.0:
		var q := _platz[randi() % FEUERZAHL] + Vector3(randf_range(-60, 60), randf_range(150, 330), randf_range(-60, 60))
		_effekte.blitz(q, randf_range(60.0, 110.0), zeit, 0.9, [Color(1.0, 0.5, 0.35), Color(0.4, 0.8, 1.0), Color(0.5, 1.0, 0.5), Color(1.0, 0.8, 0.3)][randi() % 4])
		_effekte.splittern(q, 14.0, 12, zeit)
	if kopf != null:
		kopf.schleier(smoothstep(12.0, 13.6, _abspann_zeit))
	fertig = _abspann_zeit > 13.8


func _abspann(ende: Transform3D) -> Transform3D:
	var a := smoothstep(0.0, 6.0, _abspann_zeit)
	var platz := HERZ + Vector3(sin(_abspann_zeit * 0.05) * 90.0, lerpf(60.0, 560.0, a), lerpf(200.0, 660.0, a))
	var schau := Transform3D(Basis.looking_at((HERZ + Vector3(0, -40.0, 10.0) - platz).normalized()), platz)
	return ueberblenden(ende, schau, smoothstep(0.0, 3.5, _abspann_zeit))


# ---------------------------------------------------------------- Verstecke

func _verstecke_schritt() -> void:
	if _kapsel.visible:
		_blinken(_kapsellicht)
		if ort.distance_to(_kapsel.position) < 60.0 and _entdeckt("Die goldene Zeitkapsel", 1500):
			funk.emit("ZENTRALE", "Eine Zeitkapsel mit Musik und Grüßen von der Erde! Jemand war schon vor uns hier und hat sie versteckt.")
			Klang.effekt("signal", 1.2)
	if _vulkan.visible and Vector2(ort.x - _vulkan_ort.x, ort.z - _vulkan_ort.z).length() < 38.0 and ort.y < _vulkan_ort.y + 170.0 and _entdeckt("Ein Vulkan aus Eis", 1200):
		funk.emit("ZENTRALE", "Ein Eisvulkan, und er ist wach! Er spuckt keinen Feuerstein, sondern matschiges Eis. Unfassbar!")


func versteck() -> Variant:
	if abschnitt == ANFLUG and not "Die goldene Zeitkapsel" in entdeckungen and ort.distance_to(_kapsel.position) < 330.0 and not _vorbei(_kapsel.position, 0.0):
		return _kapsel.position + Vector3.UP * 20.0
	if abschnitt == FEUER and zaehler >= 2 and not "Ein Vulkan aus Eis" in entdeckungen:
		return _vulkan_ort + Vector3.UP * 45.0
	return null


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if abschnitt == ANFLUG:
		if nr == 1:
			funk.emit("ZENTRALE", "Diese Berge sind so hoch wie die Alpen, aber aus Wassereis. Es ist hier so kalt, dass Eis hart wie Stein ist.")
		elif nr == 6:
			_meteore(6)
	elif abschnitt == FINALE and nr in [0, 2, 4, 6, 8]:
		_gruessen()


# ---------------------------------------------------------------- Kamera und Anzeige

func _vorspann(ende: Transform3D) -> Transform3D:
	var platz := Vector3(1150.0 + zeit * 7.0, 285.0 - zeit * 5.0, 2300.0 - zeit * 13.0)
	var schau := Transform3D(Basis.from_euler(Vector3(deg_to_rad(lerpf(12.0, -7.0, smoothstep(0.8, 5.8, zeit))), deg_to_rad(-30.0), 0)), platz)
	return ueberblenden(schau, ende, smoothstep(5.2, 9.2, zeit))


func begruessung() -> Array:
	if abschnitt != ANFLUG:
		return [["", ABSCHNITTE[abschnitt]]]
	return [["", "PLUTO"], ["", "Mission:  Das ferne Herz"], ["ZENTRALE", "Du bist am Rand des Sonnensystems. Die Sonne ist hier nur noch ein heller Stern. Folge den Ringen!"]]


func zielort() -> Variant:
	match abschnitt:
		FEUER: return _platz[mini(zaehler, FEUERZAHL - 1)] + Vector3.UP * 30.0
		TRUEMMER:
			if _teil_nr >= TEILE and _teil_ziel() == null and not _aus.is_empty():
				return _platz[_aus[0]] + Vector3.UP * 30.0
			var wo: Variant = _teil_ziel()
			# Wer am Rand wartet, kehrt zur Mitte zurueck.
			return wo if wo != null else HERZ + Vector3.UP * 60.0
		KOMET: return _komet.zielpunkt(ort, -lage.z) if _ende_komet <= 0.0 else null
	return null if im_abspann or strecke == null else super()


func zielmarke() -> Variant:
	return zielort() if abschnitt == FEUER or abschnitt == TRUEMMER and (_teil_ziel() != null or _teil_nr >= TEILE) else null


func auftrag() -> String:
	match abschnitt:
		FEUER: return "Flieg durch den grünen Lichtstrahl   %s" % _weit(_platz[mini(zaehler, FEUERZAHL - 1)])
		KOMET:
			if _ende_komet > 0.0:
				return ""
			return "Weich den Eisbrocken aus!" if _zu > 0.0 else "Triff die glühenden Schwachstellen!"
		TRUEMMER:
			var wo: Variant = _teil_ziel()
			if wo != null:
				return "Schieß das fallende Trümmerstück ab   %s" % _weit(wo)
			return "Zünde das Leuchtfeuer neu an   %s" % _weit(_platz[_aus[0]]) if _teil_nr >= TEILE and not _aus.is_empty() else "Halte dich bereit!"
		FINALE: return "" if im_abspann else "Flieg über das leuchtende Herz"
	return "Flieg durch den hellen Ring"


func hoehe_max() -> float:
	match abschnitt:
		FEUER: return 150.0
		KOMET: return 230.0
		TRUEMMER: return 380.0
	return 0.0


func anzeige() -> Array[String]:
	match abschnitt:
		FEUER: return ["Lichter  %d / %d" % [zaehler, FEUERZAHL], ""]
		TRUEMMER: return ["Trümmer  %d / %d" % [_teil_nr, TEILE], ""]
		KOMET: return ["Einschlag in  %d:%02d" % [int(restzeit) / 60, int(restzeit) % 60], ""]
	if strecke == null:
		return ["", ""]
	return _ringanzeige()


func grosser_balken() -> Array:
	return ["Komet", snappedf(_komet.rest(_komet_leben), 0.02)] if abschnitt == KOMET and _ende_komet <= 0.0 else []


func ergebnis() -> Dictionary:
	return _wertung("Das ferne Herz", [["Lichter beschützt", "%d von %d" % [TEILE - _verloren, TEILE]], ["Zeit bis zum Einschlag", "%d s" % roundi(restzeit)]], restzeit > 25.0 and _verloren <= 2, 2)

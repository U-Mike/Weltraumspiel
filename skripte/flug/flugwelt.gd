class_name Flugwelt
extends Node3D
## Der Flug selbst: Schiff, Kamera, Laser, Punkte. Die Seite "flug" zeigt an und steuert den Ablauf.
## Laeuft nur, wenn schritt() gerufen wird. Pause heisst einfach: nicht rufen.
##
## Diese Klasse ist das gemeinsame Geruest. Schauplatz und Ablauf stehen in orbit.gd und saturn.gd,
## sie ueberschreiben die Funktionen unter "Vom Schauplatz".

## Kurze Meldung zu einem Ereignis. art: gut, warnung, schlecht
signal meldung(text: String, art: String)
## Funkspruch mit Sprecher
signal funk(sprecher: String, text: String)


## Ziel fuer den Laser, das kein gewoehnlicher Brocken ist.
class Sonderziel:
	var ort := Vector3.ZERO
	var radius := 1.0
	var leben := 0.0
	## Nur dann nimmt der Laser es ins Visier.
	var offen := true


## Fester grosser Koerper, an dem das Schiff abprallt.
	## Zielhilfe: So viel weiter (im Bogenmass) darf das Fadenkreuz danebenliegen.
	var breit := 0.0
	## Reichweite des Lasers fuer dieses Ziel.
	var fern := 175.0


class Hindernis:
	var ort := Vector3.ZERO
	var radius := 1.0
	var da := true

const TEMPO := 40.0
const TEMPO_BOOST := 118.0
const LASER_TEMPO := 420.0
const NICK_MAX := 0.95
const FEUERPAUSE := 0.15
const IMPULS_WEIT := 75.0
const IMPULS_PAUSE := 12.0
const COMBO_ZEIT := 6.0
## So viele Bilder lang wird alles einmal vorbereitet.
const AUFWAERMEN := 6
const COCKPIT_RANG := 29

## Wird bewegt: der Stereo-Knoten.
var kopf: Stereo
var eingabe := Vector2.ZERO
var boost_wunsch := false
## Controller: Dann ist die Eingabe stufenlos, dazu kommen Rollen (rechts positiv) und Gas (-1 bis 1).
var stick := false
var rollen := 0.0
var schub := 0.0
## Steuert sich selbst (Leistungstest und Pruefung).
var automatik := false
## Werte des Schiffs samt Ausbau, siehe skripte/schiffe.gd.
var schiff := {}
## Reisetempo und Boosttempo dieses Schiffs
var reise := TEMPO
var renn := TEMPO_BOOST
## Wendigkeit: Hangar mal das, was die Mission gerade verlangt (Schlepplast).
var last := 1.0
## Pruefung: Der Autopilot fliegt statt zum Ziel hierhin.
var umweg: Variant = null

var zeit := 0.0
var flugzeit := 0.0
var ort := Vector3(0, 0, 14)
var lage := Basis.IDENTITY
var tempo := 16.0
var schild := 1.0
var boost := 1.0
var impuls := 1.0
var punkte := 0
var combo := 0
var bester_combo := 1
var asteroiden := 0
var kristalle := 0
var zusammenstoesse := 0
var im_vorspann := true
## Die Mission ist geschafft, das Schiff fliegt noch zu Ende.
var im_abspann := false
var fertig := false
var gescheitert := false
var vorspann_dauer := 6.2
var ringe_getroffen := 0
var ringe_gesamt := 0
var strecke: Strecke
var felder: Felder
var himmel: Himmel
var ziel: Array = []
var sonderziele: Array[Sonderziel] = []
var hindernisse: Array[Hindernis] = []
## Zeitlupe bei grossen Ereignissen: 1 = normal.
var zeitlupe := 1.0

var _keim := 0
var _effekte := Effekte.new()
var _schiff := Node3D.new()
var _rumpf: MeshInstance3D
var _cockpit := Node3D.new()
var _schirme: ShaderMaterial
var _flammen: Array[MeshInstance3D] = []
var _staub: ShaderMaterial
var _staub_weg := Vector3.ZERO
var _staub_knoten: MultiMeshInstance3D
var _welle: MeshInstance3D
var _welle_zeit := 9.0
var _kreuz: MeshInstance3D
var _rahmen: MeshInstance3D
var _pfeil: MeshInstance3D
var _marke_ziel: MeshInstance3D
## Sekunden ohne gedrueckte Lenktaste.
var _ohne_taste := 0.0
var _gier := 0.0
var _nick := 0.0
var _rate := Vector2.ZERO
var _gehalten := Vector2.ZERO
var _roll := 0.0
var _aufrichten := 0.0
## Liegt das Schiff nach einem Wechsel des Himmels schraeg, richtet es sich so langsam auf, dass es kaum auffaellt.
var schraeg := 0.0
## Wie weit das Schiff bei gehaltener Taste schon herum ist, im Bogenmass.
var _kreis := 0.0
var _kreis_kopf := false
var _seit_looping := 99.0
var loopings := 0
var _kamera_lage := Basis.IDENTITY
var _kamera_weit := 11.0
var _ruetteln := 0.0
var _treffer_licht := 0.0
var _seit_treffer := 9.0
var _combo_rest := 0.0
var _feuer := 0.0
var _rohr := 1
var _schuesse: Array[Array] = []
var _kreuz_weit := 70.0
var _boost_an := false
var _ohne_schiff := false
var _aufwaermen := AUFWAERMEN
var _seit_prall := 9.0
## Diese Teile kommen erst spaeter vor und werden beim Laden einmal vorgezeichnet: Knoten -> [Lage, sichtbar]
var _spaeter := {}


func _init(keim := 0) -> void:
	_keim = keim if keim != 0 else randi() % 100000 + 1
	schiff_setzen(Spielstand.daten()["schiff"])


func schiff_setzen(id: String) -> void:
	schiff = Schiffe.werte(id)
	reise = TEMPO * schiff["tempo"]
	renn = TEMPO_BOOST * schiff["tempo"]


func _ready() -> void:
	himmel = _himmel_bauen()
	add_child(himmel)
	felder = _felder_bauen()
	add_child(felder)
	felder.zerstoert.connect(_zerstoert)
	add_child(_effekte)
	var platten: Texture2D = load("res://grafik/oberflaeche.png")
	add_child(_schiff)
	var lack := {"oberflaeche": platten, "streulicht": 0.05}
	lack.merge(Schiffe.lackwerte(schiff["lack"]))
	_rumpf = _netz(schiff["netz"], lack, _schiff)
	for o: Vector3 in schiff["flammen"]:
		for s: float in ([-1.0, 1.0] if o.x != 0.0 else [1.0]):
			var f := MeshInstance3D.new()
			f.mesh = QuadMesh.new()
			f.material_override = Himmel.material("schein", {"farbe": schiff["glut"], "kern": 0.045})
			f.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
			f.position = Vector3(s * o.x, o.y, o.z)
			_schiff.add_child(f)
			_flammen.append(f)
	add_child(_cockpit)
	# Das Cockpit ist ein fertig ausgeleuchtetes Bild auf einem groben Relief (werkzeuge/cockpit_rechnen.py).
	var bilder := {"farbe": load("res://grafik/%s_farbe.webp" % schiff["cockpit"]), "licht": load("res://grafik/%s_licht.webp" % schiff["cockpit"])}
	_netz(schiff["cockpit"] + "_fest", bilder, _cockpit, "cockpit")
	# Erst nach allem, was draussen durchsichtig ist (Nebel, Luft, Himmel, Namen). Sonst malt es ueber den weichen Rand, und der wird zur Treppe.
	_netz(schiff["cockpit"] + "_rand", bilder, _cockpit, "cockpit_rand").material_override.render_priority = COCKPIT_RANG
	var sch := _netz("cockpit_schirme", {"bild": load("res://grafik/schirme.png")}, _cockpit, "schirme")
	_schirme = sch.material_override
	_staub_bauen()
	_welle = MeshInstance3D.new()
	_welle.mesh = Himmel._kugel(1.0, 40, 20)
	_welle.material_override = Himmel.material("welle")
	_welle.visible = false
	add_child(_welle)
	_kreuz = _marke(0, Color(0.55, 0.95, 1.0, 0.85))
	_rahmen = _marke(1, Color(1.0, 0.62, 0.20, 0.95))
	_pfeil = _marke(2, Color(0.35, 0.85, 1.0, 0.90))
	_marke_ziel = _marke(3, Color(0.25, 1.0, 0.35, 1.0))
	_schauplatz()


# ---------------------------------------------------------------- Vom Schauplatz

func _himmel_bauen() -> Himmel:
	return Himmel.new()


func _felder_bauen() -> Felder:
	return Felder.new(_keim)


## Alles Weitere aufstellen: Station, Kurs, Startplatz.
func _schauplatz() -> void:
	pass


## Ablauf der Mission, einmal je Bild.
func _ablauf(_delta: float) -> void:
	pass


## Wohin es als Naechstes geht: Vector3 oder null.
func zielort() -> Variant:
	return strecke.ziel() if strecke != null and not strecke.fertig() else null


func _ring(nr: int, _wo: Vector3) -> void:
	ringe_getroffen += 1
	boost = minf(1.0, boost + 0.35)
	var ton := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 28]
	Klang.effekt("ring", pow(2.0, (ton[nr % ton.size()] - 7) / 12.0))
	_gutschreiben(100)


## Wohin ein Spieler fliegt, der den Auftrag liest. Meist zeigt die Zielmarke dasselbe.
func wunschort() -> Variant:
	return zielort()


## Ein Schuss ist an einem Sonderziel angekommen.
func _sonder_treffer(_nr: int) -> void:
	pass


func _schild_leer() -> void:
	schild = 0.5
	punkte = maxi(0, punkte - 500)
	_druckwelle()
	meldung.emit("Schild zusammengebrochen!  -500", "schlecht")


## Kamera im Vorspann. ende ist die normale Kamera, dort muss die Fahrt enden.
func _vorspann(ende: Transform3D) -> Transform3D:
	return ende


func _abspann(ende: Transform3D) -> Transform3D:
	return ende


## Funksprueche und Hinweise am Anfang: [Sprecher oder leer, Text]
func begruessung() -> Array:
	return []


## Boden, Sturm und Aehnliches. Liefert die Staerke eines Stosses oder 0.
func _umgebung(_delta: float) -> float:
	return 0.0


## Letzte Korrektur der Kamera, zum Beispiel ueber den Boden heben.
func _kamera_frei(blick: Transform3D) -> Transform3D:
	return blick


## Eigene Kamerafahrt mitten im Flug, zum Beispiel beim Landen.
func _kamera_schau(blick: Transform3D) -> Transform3D:
	return blick


## Ob die Ansicht aus dem Cockpit gerade erlaubt ist.
func _cockpit_erlaubt() -> bool:
	return true


## Was gerade zu tun ist, in wenigen Worten. Steht den ganzen Flug ueber oben in der Mitte.
func auftrag() -> String:
	return ""


## Verlauf fuer den Diagnosebericht.
func notiz() -> String:
	return ""


## So weit darf das Schiff ueber oder unter Hoehe 0 fliegen. 0 = beliebig.
func hoehe_max() -> float:
	return 0.0


## Ort, der eine gut sichtbare Zielmarke bekommt, oder null.
func zielmarke() -> Variant:
	return null


## Text oben rechts und kleine Zeile darunter.
func anzeige() -> Array[String]:
	return ["", ""]


## Balken oben in der Mitte: [Name, 0 bis 1] oder leer.
func grosser_balken() -> Array:
	return []


## Fuer die Ergebnistafel: titel, medaille, zeilen, rekord_name, fuss
func ergebnis() -> Dictionary:
	return {}


# ---------------------------------------------------------------- Hilfen

## Neuer Ringkurs. Der alte verschwindet.
func _kurs(punkte_: Array[Vector3], ende: Vector3) -> void:
	if strecke != null:
		strecke.queue_free()
	strecke = Strecke.new()
	add_child(strecke)
	strecke.entlang(punkte_, ende)
	_kurs_verbinden()


func _kurs_verbinden() -> void:
	ringe_gesamt += strecke.orte.size()
	strecke.durchflogen.connect(_ring)
	strecke.verfehlt.connect(func(_n: int) -> void:
		if not im_abspann:
			meldung.emit("Ring verfehlt", "schlecht"))


func _druckwelle() -> void:
	felder.welle(ort, 60.0, zeit)
	_welle_zeit = 0.0


## Blickrichtung ohne Hoehe, halb zur Hauptrichtung -Z zurueckgedreht.
func _voraus() -> Basis:
	return Basis(Vector3.UP, wrapf(_gier, -PI, PI) * 0.5)


func _spaeter_dabei(k: Node3D) -> void:
	_spaeter[k] = []


func _netz(n: String, werte: Dictionary, eltern: Node3D, shader := "netz") -> MeshInstance3D:
	var k := MeshInstance3D.new()
	k.mesh = load("res://netze/%s.res" % n)
	k.material_override = Himmel.material(shader, werte)
	eltern.add_child(k)
	return k


func _marke(art: int, farbe: Color) -> MeshInstance3D:
	var k := MeshInstance3D.new()
	k.mesh = QuadMesh.new()
	k.material_override = Himmel.material("marke", {"art": art, "farbe": farbe})
	k.material_override.render_priority = 30 + art
	k.visible = false
	add_child(k)
	return k


func _staub_bauen() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 9
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 150
	for i in 150:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(z.randf(), z.randf(), z.randf()) * 70.0))
		mm.set_instance_custom_data(i, Color(z.randf(), 0, 0, 0))
	var k := MultiMeshInstance3D.new()
	k.multimesh = mm
	_staub = Himmel.material("staub")
	k.material_override = _staub
	_staub_knoten = k
	k.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	add_child(k)


## Gleich mitten ins Geschehen, fuer den Leistungstest und zum Abkuerzen mit OK.
func vorspann_ueberspringen() -> void:
	im_vorspann = false
	zeit = maxf(zeit, vorspann_dauer)
	tempo = reise


## Fuer den Leistungstest: laesst einen Teil weg, um zu messen, was er kostet.
func weglassen(teil: String) -> void:
	himmel.visible = teil != "himmel"
	felder.visible = teil != "felder"
	_ohne_schiff = teil == "schiff"


func vervielfacher() -> int:
	return mini(1 + combo / 4, 5)


func schritt(delta: float) -> void:
	delta = minf(delta, 0.05) * zeitlupe
	zeit += delta
	if im_vorspann and zeit > vorspann_dauer:
		im_vorspann = false
	if not im_vorspann and not im_abspann:
		flugzeit += delta
	if automatik:
		_automatik()
	_lenken(delta)
	_werte_nachfuehren(delta)
	var vorn := -lage.z
	ort += vorn * tempo * delta
	var stoss := felder.schritt(delta, zeit, ort, vorn, ziel)
	stoss = maxf(stoss, maxf(_abprallen(delta), _umgebung(delta)))
	if stoss > 0.0 and not im_abspann:
		_zusammenstoss(stoss)
	_sonderziele_suchen(vorn)
	var k := felder.kristalle_schritt(delta, ort, tempo)
	if k > 0:
		kristalle += k
		boost = minf(1.0, boost + 0.12 * k)
		_gutschreiben(50 * k)
		Klang.effekt("kristall", 1.0 + 0.06 * (kristalle % 6))
	if strecke != null and not im_abspann:
		strecke.schritt(ort)
	if not im_vorspann and not im_abspann:
		_schiessen(delta)
	_schuesse_ankommen()
	if delta > 0.0:
		_ablauf(delta)
	_darstellen(delta)


## Sonderziele gehen vor: Liegt eines nahe am Fadenkreuz, wird es statt eines Brockens beschossen.
func _sonderziele_suchen(vorn: Vector3) -> void:
	var best := 0.12
	for i in sonderziele.size():
		var s := sonderziele[i]
		if s.leben <= 0.0 or not s.offen:
			continue
		var r := s.ort - ort
		var d := r.length()
		if d > s.fern or d < 1.0:
			continue
		var w := vorn.angle_to(r) - s.radius / d - s.breit
		if w < best:
			best = w
			ziel.assign(["sonder", i, s.ort, s.radius])


## Haelt das Schiff aus grossen Koerpern heraus. Liefert die Staerke des Stosses.
func _abprallen(delta: float) -> float:
	_seit_prall += delta
	for h in hindernisse:
		var r := ort - h.ort
		var d := r.length()
		if not h.da or d > h.radius + 3.0:
			continue
		ort = h.ort + r / maxf(d, 0.01) * (h.radius + 3.0)
		if _seit_prall > 1.2:
			_seit_prall = 0.0
			return 4.0
	return 0.0


# ---------------------------------------------------------------- Fliegen

func _automatik() -> void:
	var wohin: Variant = umweg if umweg != null else wunschort()
	if wohin == null:
		eingabe = Vector2(sin(zeit * 0.5), cos(zeit * 0.37) * 0.5)
		return
	var r: Vector3 = lage.inverse() * (wohin - ort)
	if r.z > -r.length() * 0.35 and r.length() < 100.0:
		# Dicht daneben: erst Abstand gewinnen, sonst kreist man endlos darum.
		eingabe = Vector2.ZERO
		return
	eingabe = Vector2(
		0.0 if absf(r.x) < -r.z * 0.05 else signf(r.x),
		0.0 if absf(r.y) < -r.z * 0.05 else signf(r.y))
	# Wie am Geraet: immer nur eine Taste.
	if absf(r.x) > absf(r.y):
		eingabe.y = 0.0
	else:
		eingabe.x = 0.0
	boost_wunsch = strecke != null and not strecke.fertig() and strecke.naechster % 3 == 2


func _lenken(delta: float) -> void:
	schraeg = move_toward(schraeg, 0.0, 0.15 * delta)
	var e := Vector2.ZERO if im_vorspann or im_abspann else eingabe
	# Kurzes Antippen lenkt fein, Halten zieht nach kurzer Zeit kraeftig.
	var dreh := rollen if stick and not im_vorspann and not im_abspann else 0.0
	if not Einstellungen.freier_flug:
		e.x = clampf(e.x + dreh, -1.0, 1.0) # Ohne Rollen lenkt auch dieser Stick.
	_ohne_taste = _ohne_taste + delta if e == Vector2.ZERO and dreh == 0.0 else 0.0
	for a in 2:
		_gehalten[a] = _gehalten[a] + delta if e[a] != 0.0 else 0.0
	var kraft := Vector2(smoothstep(0.0, 0.42, _gehalten.x), smoothstep(0.0, 0.42, _gehalten.y)) * 0.62 + Vector2(0.38, 0.38)
	var stark: float = (0.55 + 0.09 * Einstellungen.empfindlichkeit) * float(schiff["wendig"]) * last
	var soll := e * kraft * Vector2(0.98, 0.78) * stark
	if stick:
		soll = e * Vector2(1.15, 1.45) * stark
	elif Einstellungen.freier_flug:
		# Wer Hoch oder Runter lange haelt, will herum: Dann zieht das Schiff enger.
		soll.y *= 1.0 + 0.85 * smoothstep(0.9, 1.8, _gehalten.y)
	var wohin: Variant = zielort()
	if Einstellungen.lenkhilfe and not im_vorspann and not im_abspann and wohin != null:
		# Achsen ohne Taste gleiten sanft Richtung Ziel, das ersetzt schraeges Lenken.
		var r: Vector3 = lage.inverse() * (wohin - ort)
		var w := Vector2(atan2(r.x, -r.z), atan2(r.y, Vector2(r.x, r.z).length()))
		if r.z < 0.0 and absf(w.x) < 0.5 and absf(w.y) < 0.5:
			for a in 2:
				if e[a] == 0.0 and absf(_kreis) < 0.9:
					soll[a] = clampf(w[a] * 1.3, -0.26, 0.26)
		elif _ohne_taste > 2.0:
			# Wer das Ziel verloren hat und loslaesst, wird sanft dorthin zurueckgedreht.
			soll = Vector2(clampf(w.x, -0.5, 0.5), clampf(w.y, -0.3, 0.3)) * smoothstep(2.0, 3.0, _ohne_taste)
	for a in 2:
		_rate[a] = lerpf(_rate[a], soll[a], 1.0 - exp(-((10.0 if stick else 6.0) if e[a] != 0.0 else 4.0) * delta))
	if im_abspann and Einstellungen.freier_flug:
		lage = lage.slerp(Basis.from_euler(Vector3(_nick, _gier, 0.0)), 1.0 - exp(-3.0 * delta)).orthonormalized()
	elif im_vorspann or not Einstellungen.freier_flug:
		_drehen_begrenzt(delta)
	else:
		_drehen_frei(delta, e, dreh)
	_roll = lerpf(_roll, -_rate.x * (0.4 if stick else 0.85), 1.0 - exp(-5.0 * delta))


## Ohne Loopings: Der Horizont bleibt immer waagerecht, die Nase geht nie ganz nach oben oder unten.
func _drehen_begrenzt(delta: float) -> void:
	_gier -= _rate.x * delta
	_nick += _rate.y * delta
	# Steil nach oben oder unten verliert man leicht die Orientierung und den Schauplatz. Darum wird die Nase
	# sanft begrenzt, und am Rand der erlaubten Hoehe dreht sie von allein zurueck.
	var h := hoehe_max()
	var rauf := NICK_MAX if h <= 0.0 else lerpf(NICK_MAX, -0.12, smoothstep(0.55, 1.0, ort.y / h))
	var runter := NICK_MAX if h <= 0.0 else lerpf(NICK_MAX, -0.12, smoothstep(0.55, 1.0, -ort.y / h))
	if not im_abspann:
		_nick = move_toward(_nick, clampf(_nick, -runter, rauf), 1.3 * delta)
	lage = Basis.from_euler(Vector3(_nick, _gier, schraeg))


## Voller 3D-Flug: Gedreht wird immer um die Achsen des Schiffs, auch kopfueber.
func _drehen_frei(delta: float, e: Vector2, dreh := 0.0) -> void:
	lage = lage * Basis(Vector3.UP, -_rate.x * delta) * Basis(Vector3.RIGHT, _rate.y * delta)
	# Von allein aufrichten, damit oben oben bleibt. Nicht waehrend eines Loopings, dort soll es kopfueber gehen.
	var flach := sqrt(maxf(0.0, 1.0 - lage.z.y * lage.z.y))
	var schief := atan2(-lage.x.y, lage.y.y)
	var soll := 0.0
	if dreh != 0.0:
		soll = -dreh * (1.8 if Einstellungen.ruhige_kamera else 2.8) * (0.55 + 0.09 * Einstellungen.empfindlichkeit)
	elif stick and (not Einstellungen.stick_aufrichten or e != Vector2.ZERO):
		pass # Mit den Sticks bestimmt allein der Pilot die Lage.
	elif e.y == 0.0 or absf(schief) < 0.5:
		soll = clampf(schief * 2.5, -1.0, 1.0) * (1.1 if Einstellungen.ruhige_kamera else 1.8) * smoothstep(0.1, 0.5, flach)
	_aufrichten = lerpf(_aufrichten, soll * (1.0 if schraeg == 0.0 else 0.15), 1.0 - exp(-8.0 * delta))
	lage = lage * Basis(Vector3.BACK, _aufrichten * delta)
	# Weit ueber oder unter dem Schauplatz neigt sich die Nase zurueck. Ein Looping darf dabei hoeher hinaus.
	var h := hoehe_max() * 1.25
	if h > 0.0:
		var seite := signf(ort.y)
		var hoch := absf(ort.y) / h
		var zug := smoothstep(0.55, 1.0, hoch) if e.y == 0.0 else smoothstep(1.3, 2.0, hoch)
		var hinaus := clampf((-lage.z.y * seite + 0.2) * 2.0, 0.0, 1.0)
		if zug * hinaus > 0.0:
			var achse := (-lage.z).cross(Vector3.DOWN * seite)
			achse = achse.normalized() if achse.length() > 0.05 else lage.x
			lage = Basis(achse, zug * hinaus * 1.6 * maxf(1.0, hoch * 0.6) * delta) * lage
	lage = lage.orthonormalized()
	# Kurs und Neigung fuer alles, was sich danach richtet. Kopfueber gilt der Kurs von vorher weiter.
	_nick = asin(clampf(-lage.z.y, -1.0, 1.0))
	if (lage.y.y > 0.1 or absf(_kreis) < 0.5) and flach > 0.3:
		_gier = atan2(lage.z.x, lage.z.z)
	_looping_zaehlen(delta, e.y)


## Einmal ganz herum gibt Punkte.
func _looping_zaehlen(delta: float, taste: float) -> void:
	_seit_looping += delta
	_kreis = _kreis + _rate.y * delta if taste != 0.0 else 0.0
	# Auf der Seite liegend waere es nur eine Kurve. Darum muss das Schiff zwischendurch wirklich kopfueber sein.
	_kreis_kopf = _kreis != 0.0 and (_kreis_kopf or lage.y.y < -0.7)
	if absf(_kreis) > TAU * 0.97:
		_kreis = 0.0
		if not _kreis_kopf:
			return
		_kreis_kopf = false
		loopings += 1
		if _seit_looping > 15.0:
			_seit_looping = 0.0
			_gutschreiben(200)
			meldung.emit("Looping!", "gut")
			Klang.effekt("ring", 1.5)


func im_looping() -> bool:
	return lage.y.y < 0.0 and absf(_kreis) > 0.5


func _werte_nachfuehren(delta: float) -> void:
	var will := boost_wunsch and not im_vorspann and not im_abspann and (boost > 0.12 or (_boost_an and boost > 0.0))
	if will and not _boost_an:
		Klang.effekt("schub")
	if will != _boost_an:
		Klang.triebwerk(2.0 if will else ton())
	_boost_an = will
	boost = clampf(boost + (-0.24 / float(schiff["boost"]) if will else 0.085) * delta, 0.0, 1.0)
	var soll := renn if will else reise * (1.0 + (schub * (0.5 if schub > 0.0 else 0.6) if stick else 0.0))
	if im_vorspann or im_abspann:
		soll = 30.0
	tempo = lerpf(tempo, soll, 1.0 - exp(-(2.6 if will else 1.7) * delta))
	impuls = minf(1.0, impuls + delta / IMPULS_PAUSE)
	_seit_treffer += delta
	if _seit_treffer > 4.0:
		schild = minf(1.0, schild + 0.05 * delta)
	if combo > 0:
		_combo_rest -= delta
		if _combo_rest <= 0.0:
			combo = 0


## Wie laut und hoch das Triebwerk ohne Boost brummt.
func ton() -> float:
	return 1.0


## Wie kraeftig die Triebwerke gluehen: 0 bei Reisetempo, 1 bei vollem Tempo.
func _antrieb() -> float:
	return (tempo - reise) / (renn - reise)


## Fuer die Anzeige im Cockpit, 0 bis 1.
func _tempo_anteil() -> float:
	return tempo / renn


func boost_aktiv() -> bool:
	return _boost_an


# ---------------------------------------------------------------- Laser und Impuls

func _schiessen(delta: float) -> void:
	_feuer = maxf(0.0, _feuer - delta)
	if Einstellungen.autofeuer and not ziel.is_empty() and _feuer <= 0.0:
		_schuss()


## Ein Schuss von Hand, wenn der Laser nicht von allein feuert.
func schuss_von_hand() -> void:
	if _feuer <= 0.0 and not im_vorspann:
		_schuss()


func _schuss() -> void:
	_feuer = FEUERPAUSE
	_rohr = -_rohr
	var gekippt := lage * Basis(Vector3.BACK, _roll)
	var von := ort + gekippt * (schiff["rohr"] as Vector3) * Vector3(_rohr, 1, 1)
	if Einstellungen.ansicht > 0:
		von = ort + lage * Vector3(3.2 * _rohr, -2.4, -4.0)
	var nach := ort - lage.z * 150.0
	if not ziel.is_empty():
		nach = ziel[2]
		_schuesse.append([zeit + von.distance_to(nach) / LASER_TEMPO, ziel[0], ziel[1]])
	_effekte.laser(von, nach, zeit, LASER_TEMPO)
	Klang.effekt("laser", randf_range(0.94, 1.06), -9.0)


func _schuesse_ankommen() -> void:
	while not _schuesse.is_empty() and _schuesse[0][0] <= zeit:
		var s: Array = _schuesse.pop_front()
		var i: int = s[2]
		if s[1] == "sonder":
			if i < sonderziele.size() and sonderziele[i].leben > 0.0:
				var p := sonderziele[i].ort + (ort - sonderziele[i].ort).normalized() * sonderziele[i].radius
				_effekte.blitz(p, 1.6 + sonderziele[i].radius * 0.3, zeit, 0.18, Color(0.35, 1.0, 0.8))
				_effekte.splittern(p, 1.2, 2, zeit)
				sonderziele[i].leben -= schiff["laser"]
				_sonder_treffer(i)
			continue
		var wo: Vector3 = ort + felder.lage(i, ort) if s[1] == "fels" else felder.stuecke[i][0]
		var r: float = felder.radien[i] if s[1] == "fels" else felder.stuecke[i][2]
		var lebt: bool = (felder.leben[i] if s[1] == "fels" else felder.stuecke[i][3]) > 0.0
		if not lebt:
			continue
		var rand := wo + (ort - wo).normalized() * r * 0.9
		_effekte.blitz(rand, 1.0 + r * 0.25, zeit, 0.18, Color(0.35, 1.0, 0.6))
		_effekte.splittern(rand, r * 0.35, 2, zeit)
		felder.treffen(s[1], i, schiff["laser"], zeit, ort)


## Spezialfaehigkeit. Liefert false, wenn sie noch laedt.
func impuls_ausloesen() -> bool:
	if impuls < 1.0 or im_vorspann or im_abspann:
		return false
	impuls = 0.0
	_welle_zeit = 0.0
	Klang.effekt("impuls")
	var n := felder.welle(ort, IMPULS_WEIT, zeit)
	if n >= 3:
		meldung.emit("%d auf einen Schlag!" % n, "gut")
	return true


# ---------------------------------------------------------------- Ereignisse

func _gutschreiben(p: int) -> void:
	combo += 1
	_combo_rest = COMBO_ZEIT
	bester_combo = maxi(bester_combo, vervielfacher())
	punkte += p * vervielfacher()


func _zerstoert(wo: Vector3, r: float, art: String) -> void:
	var gross := r > 3.0
	_effekte.blitz(wo, 2.0 + r * 1.9, zeit)
	_effekte.splittern(wo, r, 12 if gross else 6, zeit, -lage.z * tempo * 0.15)
	var fern := clampf(ort.distance_to(wo) / 9.0, 0.0, 14.0)
	Klang.effekt("explosion_gross" if gross else "explosion_klein", randf_range(0.85, 1.15), 2.0 - fern)
	if art == "stoss":
		return
	asteroiden += 1
	_gutschreiben(roundi(r * 10.0) * (3 if art == "meteor" else 1))


func _zusammenstoss(r: float) -> void:
	zusammenstoesse += 1
	_seit_treffer = 0.0
	_treffer_licht = 1.0
	_ruetteln = 1.0
	combo = 0
	schild -= clampf(0.10 + r * 0.035, 0.12, 0.40) * [0.6, 1.0, 1.45][Einstellungen.schwierigkeit] / float(schiff["schild"])
	Klang.effekt("treffer")
	if schild <= 0.0:
		_schild_leer()
	elif schild < 0.3:
		Klang.effekt("warnung")
		meldung.emit("Schild schwach", "schlecht")


func _meteore(anzahl := 9) -> void:
	meldung.emit("Achtung, Meteorschauer!", "warnung")
	Klang.effekt("warnung")
	felder.meteorschauer(ort, lage, reise, zeit, anzahl + [-3, 0, 3][Einstellungen.schwierigkeit])


# ---------------------------------------------------------------- Bild

func _darstellen(delta: float) -> void:
	RenderingServer.global_shader_parameter_set("spielzeit", zeit)
	var innen := Einstellungen.ansicht > 0 and not im_vorspann and not im_abspann and _cockpit_erlaubt()
	_ruetteln = maxf(0.0, _ruetteln - delta * 2.2)
	_treffer_licht = maxf(0.0, _treffer_licht - delta * 2.5)
	var ruhig := Einstellungen.ruhige_kamera
	var zittern := Vector3(sin(zeit * 61.0), cos(zeit * 53.0), 0) * _ruetteln * _ruetteln * (0.05 if ruhig else 0.22)
	_schiff.transform = Transform3D(lage * Basis.from_euler(Vector3(_rate.y * 0.22, -_rate.x * 0.16, _roll)), ort)
	# Beim freien Blick fehlt das Schiff auch beim Landen. Nur im Vor- und Abspann spielt es mit.
	_schiff.visible = not innen and not _ohne_schiff and (Einstellungen.ansicht < 2 or im_vorspann or im_abspann)
	_cockpit.visible = innen and Einstellungen.cockpit and not _ohne_schiff
	(_rumpf.material_override as ShaderMaterial).set_shader_parameter("treffer", _treffer_licht)
	var glut := 0.75 + 0.75 * _antrieb() + 0.06 * sin(zeit * 47.0)
	(_rumpf.material_override as ShaderMaterial).set_shader_parameter("glut", 1.0 + maxf(glut, 0.0))
	for f in _flammen:
		f.scale = Vector3.ONE * (2.4 + 2.2 * maxf(glut - 0.5, 0.0)) * float(schiff["flamme"])

	# Die Kamera dreht verzoegert nach, dadurch schwingt das Schiff sichtbar in die Kurve.
	var folge := 1.0 - exp(-(7.0 if innen else 4.2 + 3.5 * maxf(absf(_rate.y) - 0.7, 0.0)) * delta)
	_kamera_lage = _kamera_lage.slerp(lage, folge).orthonormalized()
	_kamera_weit = lerpf(_kamera_weit, 13.0 if _boost_an else 11.0, 1.0 - exp(-2.0 * delta))
	var kipp := 0.0 if ruhig else _roll * (0.30 if innen else 0.22)
	var blick := Transform3D()
	if innen:
		blick = Transform3D(lage * Basis(Vector3.BACK, kipp), ort + lage * zittern)
		_cockpit.transform = Transform3D(blick.basis * Basis.from_euler(Vector3(-_rate.y, _rate.x, 0) * 0.022), blick.origin)
		_schirme.set_shader_parameter("werte", Vector4(schild, boost, impuls, _tempo_anteil()))
		var wohin: Variant = zielort()
		if wohin != null:
			var r: Vector3 = (lage.inverse() * (wohin - ort)).normalized()
			_schirme.set_shader_parameter("kurs", Vector2(r.x, -r.y).limit_length(1.0) if r.z < 0.0 else Vector2(r.x, -r.y).normalized())
	else:
		blick = Transform3D(_kamera_lage * Basis(Vector3.BACK, kipp), ort + _kamera_lage * (Vector3(0, 2.15, _kamera_weit) + zittern))
	blick = _kamera_frei(blick)
	if im_vorspann:
		blick = _vorspann(blick)
	elif im_abspann:
		blick = _abspann(blick)
	else:
		blick = _kamera_schau(blick)
	if kopf != null:
		kopf.global_transform = blick
		kopf.bildebene = 15.0
	_effekte.schritt(zeit)
	himmel.folgen(ort)
	himmel.sterne_folgen(blick.origin)
	felder.shader_folgen(ort)
	_staub.set_shader_parameter("mitte", ort)
	# Der Staub zieht hoechstens mit 70 Metern je Sekunde vorbei. Schneller kaeme jedes Korn mehrmals je Sekunde an derselben
	# Stelle wieder, und auf dem Bildschirm stuende ein Muster.
	var zug := minf(absf(tempo), 45.0) + 25.0 * (1.0 - exp(-maxf(absf(tempo) - 45.0, 0.0) / 60.0))
	_staub_weg += -lage.z * zug * delta * (-1.0 if tempo < 0.0 else 1.0)
	_staub_weg -= (_staub_weg / 70.0).floor() * 70.0
	_staub.set_shader_parameter("weg", _staub_weg)
	_staub.set_shader_parameter("fahrt", -lage.z * maxf(zug * 0.018, 0.1))
	_welle_zeit += delta
	_welle.visible = _welle_zeit < 0.7
	if _welle.visible:
		var a := _welle_zeit / 0.7
		_welle.transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(4.0, IMPULS_WEIT, 1.0 - pow(1.0 - a, 2.5))), ort)
		(_welle.material_override as ShaderMaterial).set_shader_parameter("staerke", (1.0 - a) * 1.4)
	_marken(delta, blick)
	if _aufwaermen > 0:
		_aufwaermen -= 1
		_vorbereiten(blick)
		if _aufwaermen == 0:
			_alles_zeichnen(false)


## Laesst Godot auch alles zeichnen, was gerade nicht im Blick liegt.
func _alles_zeichnen(an: bool) -> void:
	for k: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		k.extra_cull_margin = 16384.0 if an else 0.0


## Zeigt in den ersten Bildern alles winzig klein vor der Kamera. So uebersetzt der Grafikchip
## jeden Shader hinter dem schwarzen Startbild und nicht erst mitten im Flug, was sichtbar haengen wuerde.
func _vorbereiten(blick: Transform3D) -> void:
	if _aufwaermen == AUFWAERMEN - 1:
		_alles_zeichnen(true)
	_effekte.alles_zeigen()
	felder.alles_zeigen()
	for k: Node3D in [_welle, _kreuz, _rahmen, _pfeil, _marke_ziel, _cockpit]:
		k.visible = true
		k.global_transform = Transform3D(blick.basis.scaled(Vector3.ONE * 0.002), blick * Vector3(0, 0, -5))
	for k: Node3D in _spaeter:
		if _spaeter[k].is_empty():
			_spaeter[k] = [k.transform, k.visible]
		k.visible = true
		k.global_transform = Transform3D(blick.basis.scaled(Vector3.ONE * 0.0005), blick * Vector3(0, 0, -5))
		if _aufwaermen == 0:
			k.transform = _spaeter[k][0]
			k.visible = _spaeter[k][1]


func _marken(delta: float, blick: Transform3D) -> void:
	var frei := not im_vorspann and not im_abspann
	# Das Fadenkreuz liegt in der Tiefe des Ziels, sonst saehe man es doppelt.
	var weit := 90.0
	if not ziel.is_empty():
		weit = clampf(ort.distance_to(ziel[2]) - ziel[3], 25.0, 130.0)
	_kreuz_weit = lerpf(_kreuz_weit, weit, 1.0 - exp(-5.0 * delta))
	_kreuz.visible = frei
	_setzen(_kreuz, ort - lage.z * _kreuz_weit, blick, 0.075)
	_rahmen.visible = frei and not ziel.is_empty()
	if _rahmen.visible:
		var d: float = blick.origin.distance_to(ziel[2])
		_setzen(_rahmen, (ziel[2] as Vector3).lerp(blick.origin, minf(ziel[3] / d, 0.5)), blick, maxf(0.06, ziel[3] * 2.7 / d))
	var dort: Variant = zielmarke()
	_marke_ziel.visible = frei and dort != null and not (_rahmen.visible and (ziel[2] as Vector3).distance_to(dort) < 12.0)
	if _marke_ziel.visible:
		# Pulsiert leicht und wird nie kleiner als ein gut erkennbares Zeichen.
		_setzen(_marke_ziel, dort, blick, clampf(20.0 / maxf(blick.origin.distance_to(dort), 1.0), 0.11, 0.28) * (1.0 + 0.10 * sin(zeit * 6.0)))
	_pfeil.visible = false
	var wohin: Variant = zielort()
	if frei and wohin != null:
		var r: Vector3 = blick.basis.inverse() * (wohin - blick.origin)
		var winkel := Vector3(0, 0, -1).angle_to(r)
		if winkel > 0.36:
			_pfeil.visible = true
			# Oben naeher an der Mitte, sonst liegt er hinter dem Funktext.
			var q := Vector2(r.x, r.y).normalized()
			_pfeil.global_transform = blick * Transform3D(Basis(Vector3.BACK, q.angle() - PI / 2.0).scaled(Vector3.ONE * 1.8), Vector3(q.x * 5.2, q.y * (1.6 if q.y > 0.0 else 4.2), -17.0))


func _setzen(k: MeshInstance3D, wo: Vector3, blick: Transform3D, winkelgroesse: float) -> void:
	k.global_transform = Transform3D(blick.basis.scaled(Vector3.ONE * blick.origin.distance_to(wo) * winkelgroesse), wo)

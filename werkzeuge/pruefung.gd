extends Node
## Automatische Pruefung am PC: Rechenwerte der 3D-Kameras, Tastenlogik und
## Bildschirmfotos aller Seiten in 2D und 3D.
## Aufruf: godot res://werkzeuge/pruefung.tscn -- ZIELORDNER

const SEITEN := ["diagnose", "info", "tasten", "sensoren", "brille", "testbild", "ergebnis", "teilen", "optionen", "quellen", "einweisung"]

var _fehler := 0
var _ordner := "user://"
var _haupt: Haupt


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		_ordner = a[0]
	_haupt = load("res://haupt.tscn").instantiate()
	add_child(_haupt)
	await _bilder(3)
	# Ohne Zeichnen laeuft die Logik auf Rechnern ohne Grafikkarte viel schneller.
	RenderingServer.render_loop_enabled = false
	await _kameras()
	await _tasten()
	await _netz()
	await _update()
	_himmelsrichtungen()
	_neigen()
	await _streifen()
	_schaerfe()
	_kunstflug()
	await _controller()
	if a.size() > 1 and a[1] == "laie":
		await _laie()
	elif a.size() > 1 and a[1] == "mission":
		await _mission()
	else:
		await _runde()
	if a.size() > 1 and a[1] in ["mission", "laie"]:
		pass
	elif a.size() > 1 and a[1].begins_with("saturn"):
		await _saturnfotos(a[1])
	elif a.size() > 1:
		await _flugfotos()
	else:
		await _fotos()
	print("PRUEFUNG: %s" % ("BESTANDEN" if _fehler == 0 else "%d FEHLER" % _fehler))
	get_tree().quit(0 if _fehler == 0 else 1)


func _soll(gut: bool, was: String) -> void:
	print(("  ok      " if gut else "  FEHLER  ") + was)
	if not gut:
		_fehler += 1


func _bilder(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kameras() -> void:
	print("3D-Kameras")
	var s := _haupt.stereo
	_haupt.diagnose() # Seite ohne eigene Kamerafahrt
	Einstellungen.stereo = true
	Einstellungen.tiefe = 5
	s.szene_an = true
	s.stufe = 4
	s.bildebene = 12.0
	await _bilder(3)
	var l := s.kamera(0)
	var r := s.kamera(1)
	var breite := float(s.aufloesung().x)
	_soll(l.global_position.x < r.global_position.x, "linkes Auge sitzt links")
	_soll(l.global_basis.is_equal_approx(r.global_basis), "Kameras stehen parallel")
	var versatz := func(p: Vector3) -> float: return (r.unproject_position(p).x - l.unproject_position(p).x) / breite
	_soll(absf(versatz.call(Vector3(1, 0, -12))) < 0.0005, "Bildebene ohne Versatz (%.5f)" % versatz.call(Vector3(1, 0, -12)))
	_soll(absf(versatz.call(Vector3(0, 0, -5000)) - 0.01) < 0.0005, "Ferne: rechtes Bild 1 %% weiter rechts (%.5f)" % versatz.call(Vector3(0, 0, -5000)))
	_soll(versatz.call(Vector3(0, 0, -5)) < -0.005, "Nahes liegt vor der Bildebene (%.5f)" % versatz.call(Vector3(0, 0, -5)))
	var m := l.unproject_position(Vector3(0, 0, -12))
	var kx := l.unproject_position(Vector3(1, 0, -12)).distance_to(m)
	var ky := l.unproject_position(Vector3(0, 1, -12)).distance_to(m)
	_soll(absf(kx / ky - 1.0) < 0.002, "Kreise bleiben rund (Verhaeltnis %.4f)" % (kx / ky))
	var h := absf(l.unproject_position(Vector3(0, tan(deg_to_rad(25.0)) * 12.0, -12)).y)
	_soll(h < 1.5, "Sichtfeld 50 Grad senkrecht (Abweichung %.2f Pixel)" % h)
	Einstellungen.stereo = false
	s.anwenden()
	await _bilder(2)
	_soll(l.global_position.is_equal_approx(s.global_position), "2D: Kamera genau in der Mitte")
	s.szene_an = false


func _tasten() -> void:
	print("Tasten")
	var log_: Array[String] = []
	var kurz := func() -> void: log_.append("kurz")
	var lang := func(an: bool) -> void: log_.append("lang_an" if an else "lang_aus")
	Eingabe.ok_kurz.connect(kurz)
	Eingabe.ok_lang.connect(lang)
	var taste := func(code: int, unten: bool) -> void: Geraet.taste.emit(unten, code, "T", 0, 0, "Test", 0)
	_haupt.oeffnen(load("res://seiten/sensoren.gd").new())
	taste.call(23, true)
	await get_tree().create_timer(0.1).timeout
	taste.call(23, false)
	_soll(log_ == ["kurz"], "OK kurz erkannt")
	log_.clear()
	taste.call(23, true)
	taste.call(23, true) # Android wiederholt gehaltene Tasten.
	await get_tree().create_timer(0.7).timeout
	taste.call(23, false)
	_soll(log_ == ["lang_an", "lang_aus"], "OK lang erkannt, ohne zusaetzliches kurz %s" % [log_])
	taste.call(19, true)
	taste.call(22, true)
	_soll(Eingabe.richtung() == Vector2(1, 1), "Hoch und Rechts gleichzeitig")
	taste.call(19, false)
	taste.call(22, false)
	_soll(Eingabe.richtung() == Vector2.ZERO, "Losgelassen")
	log_.clear()
	taste.call(23, true)
	_haupt.menue()
	taste.call(23, false)
	_soll(log_.is_empty(), "Seitenwechsel verwirft gedrueckte Taste")
	_haupt.menue_wahl = 0
	taste.call(19, true)
	taste.call(19, false)
	_soll(_haupt.menue_wahl == 7, "Menue laeuft oben herum")
	_haupt.diagnose_wahl = 2
	_haupt.diagnose()
	taste.call(23, true)
	taste.call(23, false)
	_soll(_haupt.seite.get_script().resource_path.ends_with("tasten.gd"), "OK oeffnet Tasten-Test")
	for c: int in [19, 20, 21, 22, 23, 4, 82]:
		taste.call(c, true)
		taste.call(c, false)
	_soll(_haupt.seite.get_script().resource_path.ends_with("tasten.gd"), "Zurueck kurz bleibt im Tasten-Test")
	taste.call(4, true)
	await get_tree().create_timer(2.4).timeout
	_soll(_haupt.seite.get_script().resource_path.ends_with("diagnose.gd"), "Zurueck 2 s verlaesst Tasten-Test")
	taste.call(4, false)
	Eingabe.ok_kurz.disconnect(kurz)
	Eingabe.ok_lang.disconnect(lang)


func _netz() -> void:
	print("Bericht im WLAN")
	_haupt.ergebnisse["zeiger"] = "Maus <b>&"
	_haupt.oeffnen(load("res://seiten/teilen.gd").new())
	var h := HTTPRequest.new()
	add_child(h)
	h.request("http://127.0.0.1:8080/")
	var r: Array = await h.request_completed
	var t: String = r[3].get_string_from_utf8()
	_soll(r[1] == 200 and t.contains("[LEISTUNG]") and t.contains("[TASTEN]"), "Bericht kommt vollstaendig an")
	_soll(t.contains("Maus &lt;b&gt;&amp;") and not t.contains("Maus <b>"), "Sonderzeichen werden entschaerft")
	h.request("http://127.0.0.1:8080/anderes")
	r = await h.request_completed
	_soll(r[1] == 404, "Andere Adressen gibt es nicht")
	_haupt.menue()
	h.request("http://127.0.0.1:8080/")
	r = await h.request_completed
	_soll(r[0] != HTTPRequest.RESULT_SUCCESS, "Zugang nur, solange die Seite offen ist")
	h.queue_free()


## Update gegen einen kleinen Server auf diesem Rechner, also ohne Internet.
func _update() -> void:
	print("Update")
	var U: GDScript = load("res://seiten/update.gd")
	_soll(U.neuer("0.1.22", "0.1.9") and U.neuer("v0.2.0", "0.1.99") and not U.neuer("0.1.22", "0.1.22") and not U.neuer("0.1.9", "0.1.10"), "Versionen werden als Zahlen verglichen")
	var server := TCPServer.new()
	server.listen(0, "127.0.0.1")
	var basis := "http://127.0.0.1:%d" % server.get_local_port()
	var datei := Crypto.new().generate_random_bytes(3000000)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(datei)
	var summe := h.finish().hex_encode()
	var kunden := []
	# Ein Schritt des Servers. Er sendet stueckweise ohne zu warten, denn der Empfaenger laeuft im selben Thread.
	# Kunde: [Verbindung, Anfrage, noch zu sendende Bytes]. "menge" begrenzt die Datei, der Rest kommt nie.
	var bedienen := func(antwort: String, menge: int) -> void:
		while server.is_connection_available():
			kunden.append([server.take_connection(), "", PackedByteArray()])
		for k: Array in kunden.duplicate():
			var s: StreamPeerTCP = k[0]
			s.poll()
			if s.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				kunden.erase(k)
				continue
			if s.get_available_bytes() > 0:
				k[1] += s.get_utf8_string(s.get_available_bytes())
			if k[1].contains("\r\n\r\n"):
				var ist_datei: bool = k[1].begins_with("GET /apk")
				var koerper := datei if ist_datei else antwort.to_utf8_buffer()
				k[1] = ""
				k[2] = ("HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % koerper.size()).to_utf8_buffer()
				k[2].append_array(koerper.slice(0, menge) if ist_datei else koerper)
			if not k[2].is_empty():
				var r: Array = s.put_partial_data(k[2].slice(0, 65536))
				k[2] = k[2].slice(r[1])
	var auf := func(antwort: String, ziel: Array, menge := 99999999) -> Seite:
		var u: Seite = U.new()
		u.quelle = basis + "/neueste"
		u.meine_version = "0.1.22"
		_haupt.oeffnen(u)
		var ende := Time.get_ticks_msec() + 8000
		while not u.zustand in ziel and Time.get_ticks_msec() < ende:
			bedienen.call(antwort, menge)
			await get_tree().process_frame
		return u
	var warten := func(u: Seite, antwort: String, ziel: Array, menge := 99999999) -> void:
		var ende := Time.get_ticks_msec() + 8000
		while not u.zustand in ziel and Time.get_ticks_msec() < ende:
			bedienen.call(antwort, menge)
			await get_tree().process_frame
	var antwort := func(v: String, sha: String) -> String:
		return JSON.stringify({"tag_name": "v" + v, "assets": [{"name": "Weltraumspiel.apk", "size": datei.size(), "digest": "sha256:" + sha, "browser_download_url": basis + "/apk"}]})
	DirAccess.remove_absolute(U.DATEI)
	var a: String = antwort.call("0.1.22", summe)
	var u: Seite = await auf.call(a, ["aktuell", "fehler", "gefunden"])
	_soll(u.zustand == "aktuell", "Gleiche Version: nichts zu tun (%s)" % u.zustand)
	a = antwort.call("0.1.23", "00")
	u = await auf.call(a, ["aktuell", "fehler", "gefunden"])
	_soll(u.zustand == "gefunden", "Neuere Version wird gefunden (%s)" % u.zustand)
	u.aktion("ok")
	await warten.call(u, a, ["bereit", "fehler"])
	_soll(u.zustand == "fehler" and not FileAccess.file_exists(U.TEIL) and not FileAccess.file_exists(U.DATEI), "Beschaedigte Datei wird geloescht (%s)" % u._status.text)
	a = antwort.call("0.1.23", summe)
	u = await auf.call(a, ["aktuell", "fehler", "gefunden"])
	u.aktion("ok")
	await warten.call(u, a, ["bereit", "fehler"], 500000)
	var halb: bool = u.zustand == "laedt" and FileAccess.file_exists(U.TEIL)
	u.aktion("zurueck")
	_soll(halb and not FileAccess.file_exists(U.TEIL) and _haupt.seite._liste[_haupt.seite._wahl][0] == "update", "Abbrechen raeumt auf und fuehrt zurueck")
	kunden.clear()
	u = await auf.call(a, ["aktuell", "fehler", "gefunden"])
	u.aktion("ok")
	await warten.call(u, a, ["bereit", "fehler"])
	_soll(u.zustand == "bereit" and FileAccess.get_sha256(U.DATEI) == summe, "Download kommt vollstaendig an (%s)" % u.zustand)
	server.stop()
	u = await auf.call(a, ["aktuell", "fehler", "gefunden", "bereit"])
	_soll(u.zustand == "bereit", "Geladenes Update geht auch ohne Internet (%s)" % u.zustand)
	DirAccess.remove_absolute(U.DATEI)
	u = await auf.call(a, ["aktuell", "fehler", "gefunden", "bereit"])
	_soll(u.zustand == "fehler", "Ohne Internet: %s" % u._status.text)
	_haupt.menue()
	await _bilder(2)


## Der Sternenhimmel stammt aus NASA-Karten. Stimmt die Lage bekannter Sterne zueinander?
func _himmelsrichtungen() -> void:
	print("Sternenhimmel")
	var p: PackedVector3Array = (load("res://netze/sterne.res") as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var hat := func(ra: float, dekl: float) -> bool:
		var w := deg_to_rad(ra * 15.0)
		var d := deg_to_rad(dekl)
		var r := Vector3(cos(d) * cos(w), sin(d), -cos(d) * sin(w))
		for i in range(0, 400, 4):
			if p[i].normalized().angle_to(r) < 0.01:
				return true
		return false
	for s: Array in [["Sirius", 6.752, -16.72], ["Wega", 18.616, 38.78], ["Beteigeuze", 5.919, 7.41], ["Rigel", 5.242, -8.2]]:
		_soll(hat.call(s[1], s[2]), s[0])


## Zeigen und Kippen, mit erfundenen Sensorwerten samt Eigendrift.
func _neigen() -> void:
	print("Neigen")
	var drift := Vector3(0.03, -0.02, 0.04)
	var lauf := func(n: Neigung, g: Vector3, d: Vector3, sekunden: float) -> void:
		for i in int(sekunden * 60.0):
			var r := d + drift
			n.schritt(PackedFloat32Array([g.x, g.y, g.z, r.x, r.y, r.z, 0, 0, 0, 1, 1, 0]), 1.0 / 60.0)
	var flach := Vector3(0, 0, 9.81)
	var n := Neigung.new()
	lauf.call(n, flach, Vector3.ZERO, 3.0)
	n.mitte_setzen()
	lauf.call(n, flach, Vector3.ZERO, 10.0)
	_soll(n.zeigen.length() < 0.02, "Ruhe bleibt Ruhe (%.3f)" % n.zeigen.length())
	lauf.call(n, flach, Vector3(0, 0, -0.5), 1.0)
	_soll(absf(n.zeigen.x - 0.5) < 0.05 and absf(n.zeigen.y) < 0.01, "Nach rechts zeigen (%.2f)" % n.zeigen.x)
	n.mitte_setzen()
	lauf.call(n, flach, Vector3.ZERO, 0.1)
	lauf.call(n, Vector3(0, sin(0.4), cos(0.4)) * 9.81, Vector3.ZERO, 1.0)
	_soll(absf(n.zeigen.y - 0.4) < 0.05, "Nach oben zeigen (%.2f)" % n.zeigen.y)


## Das Endbild besteht aus Streifen. Es darf keine Luecke und keine Ueberlappung geben.
func _streifen() -> void:
	print("Bildausgabe")
	Einstellungen.stereo = true
	var s := _haupt.stereo
	s.anwenden()
	s.ui_streifen = [Vector2(0.045, 0.185), Vector2(0.22, 0.33), Vector2(0.905, 0.97)]
	var gr := get_viewport().get_visible_rect().size
	var flaeche := 0.0
	var sauber := true
	var da := s._streifen.filter(func(k: ColorRect) -> bool: return k.visible)
	for i in da.size():
		flaeche += da[i].size.x * da[i].size.y
		for k in i:
			sauber = sauber and not (da[i].get_rect() as Rect2).intersects(da[k].get_rect())
	_soll(da.size() == 14 and sauber and is_equal_approx(flaeche, gr.x * gr.y), "Streifen decken das Bild genau einmal ab")
	s.ui_streifen = []
	Einstellungen.stereo = false
	s.anwenden()
	await _bilder(1)


## Spielt der automatischen Aufloesung ein Geraet vor, das Stufe 2 schafft, Stufe 3 nicht.
func _schaerfe() -> void:
	print("Automatische Aufloesung")
	Einstellungen.stereo = true
	var s := Schaerfe.new(_haupt.stereo)
	var lauf := func(sekunden: float, knapp := false) -> void:
		var t := 0.0
		while t < sekunden:
			var ms := 24.0 if _haupt.stereo.stufe >= 3 else (19.5 if knapp else 16.6)
			s.bild(ms / 1000.0, ms)
			t += ms / 1000.0
	lauf.call(60.0)
	_soll(s.verlauf == "232", "Zu hohe Stufe wird nur einmal versucht (%s)" % s.verlauf)
	lauf.call(1.5, true)
	lauf.call(10.0)
	_soll(s.verlauf == "232", "Eine knappe Sekunde aendert nichts (%s)" % s.verlauf)
	_soll(s.merken() == [2, 2], "Merkt sich die richtige Stufe %s" % [s.merken()])
	lauf.call(8.0, true)
	_soll(_haupt.stereo.stufe < 2, "Dauerhaft zu langsam senkt (%s)" % s.verlauf)
	s = Schaerfe.new(_haupt.stereo, [2, 2])
	lauf.call(60.0)
	_soll(s.verlauf == "2", "Naechster Flug bleibt ohne Wechsel (%s)" % s.verlauf)
	Einstellungen.stereo = false
	_haupt.stereo.anwenden()


## Xbox-Controller: Stick-Belegung, Menues, Flug nur mit Sticks, Abschalten mitten im Flug.
func _controller() -> void:
	print("Controller")
	var E: GDScript = load("res://skripte/eingabe.gd")
	var l := Vector2(1.0, 0.0)
	var h := Vector2(0.0, 1.0)
	var n := Vector2.ZERO
	# Ergebnis: drehen, nicken, rollen, Gas. Nicken umgekehrt, weil Ziehen die Nase hebt.
	for f: Array in [[1, 0, -1, 2, 3], [2, 0, 3, 2, -1], [3, 2, -1, 0, 3], [4, 2, 3, 0, -1]]:
		var ist := []
		for paar: Array in [[l, n], [h, n], [n, l], [n, h]]:
			var v: Vector4 = E.mischen(paar[0], paar[1], f[0], true)
			var wo := v.abs().max_axis_index()
			ist.append(-wo if v[wo] < 0.0 else wo)
		_soll(ist == f.slice(1), "Mode %d richtig verteilt %s" % [f[0], ist])
	_soll(E.mischen(n, h, 4, false).y > 0.9 and E.mischen(n, h * 0.1, 4, true) == Vector4.ZERO, "Nase umkehrbar, kleine Bewegungen zaehlen nicht")
	var sticks := func(lx: float, ly: float, rx: float, ry: float, lt := 0.0, rt := 0.0) -> void:
		Geraet.probe_sticks = PackedFloat32Array([lx, -ly, rx, -ry, lt, rt, 1.0])
	var taste := func(code: int, unten: bool) -> void: Geraet.taste.emit(unten, code, "T", 0, 0, "Test", 0)
	sticks.call(0.0, 0.0, 0.0, 0.0)
	_haupt.menue_wahl = 0
	_haupt.menue()
	await _bilder(3)
	sticks.call(0.0, -1.0, 0.0, 0.0)
	await _bilder(2)
	sticks.call(0.0, 0.0, 0.0, 0.0)
	await _bilder(2)
	_soll(_haupt.menue_wahl == 1, "Linker Stick waehlt im Menue genau einen Eintrag weiter (%d)" % _haupt.menue_wahl)
	_haupt.menue_wahl = 0
	# Einstellungen, Controller-Blatt: Dort verstellen die Sticks nichts.
	_haupt.oeffnen(load("res://seiten/optionen.gd").new())
	for i in 2:
		_haupt.seite.aktion("hoch")
	while _haupt.seite._liste[_haupt.seite._wahl][0] != "controller":
		_haupt.seite.aktion("hoch")
	_haupt.seite.aktion("ok")
	var mode := Einstellungen.stick_mode
	sticks.call(1.0, 0.3, -0.5, 0.8, 0.0, 1.0)
	await _bilder(4)
	_soll(_haupt.seite._blatt != null and Einstellungen.stick_mode == mode, "Controller-Seite offen, Sticks verstellen nichts")
	await _foto("controller", false)
	_haupt.seite.aktion("rechts")
	_soll(Einstellungen.stick_mode == mode % 4 + 1, "Stick-Belegung waehlbar")
	_haupt.seite.aktion("links")
	_haupt.seite.aktion("zurueck")
	_soll(_haupt.seite._blatt == null and Eingabe.menue_sticks, "Zurueck fuehrt in die Einstellungen")
	sticks.call(0.0, 0.0, 0.0, 0.0)
	await _bilder(2)

	# Flug allein mit den Sticks, durch dieselbe Steuerung wie am Geraet.
	var fl := _flug(5, "orbit")
	fl.automatik = false
	var w: Flugwelt = fl.welt
	w.automatik = false
	w.vorspann_ueberspringen()
	var flieg := func(sekunden: float) -> void:
		for i in int(sekunden * 60.0):
			Eingabe._sticks_lesen()
			(_haupt.seite as Object).call("_steuern") # Immer der gerade laufende Flug.
			_haupt.seite.get("welt").schritt(1.0 / 60.0)
	Einstellungen.lenkhilfe = false
	flieg.call(3.0)
	sticks.call(0.6, 0.0, 0.0, 0.0)
	flieg.call(1.0)
	sticks.call(0.0, 0.0, 0.0, 0.0)
	flieg.call(0.6)
	var x := w.lage.x.y
	flieg.call(4.0)
	_soll(x < -0.3 and absf(w.lage.x.y - x) < 0.02, "Rollen nach rechts, Lage bleibt stehen (%.2f, %.2f)" % [x, w.lage.x.y])
	sticks.call(0.0, 1.0, 0.0, 0.0)
	flieg.call(4.0)
	var schnell := w.tempo
	sticks.call(0.0, -1.0, 0.0, 0.0)
	flieg.call(5.0)
	var langsam := w.tempo
	sticks.call(0.0, 0.0, 0.0, 0.0, 1.0)
	flieg.call(2.0)
	_soll(schnell > 57.0 and langsam < 18.0 and w.boost_aktiv(), "Gas: %.0f, %.0f, Boost %.0f" % [schnell, langsam, w.tempo])
	Einstellungen.stick_aufrichten = true
	sticks.call(0.0, 0.0, 0.0, 0.0)
	flieg.call(4.0)
	_soll(absf(w.lage.x.y) < 0.05 and w.lage.y.y > 0.0, "Aufrichten einschaltbar")
	Einstellungen.stick_aufrichten = false
	var vorher := w.loopings
	sticks.call(0.0, 0.0, 0.0, -1.0)
	flieg.call(0.5)
	var nase := w.lage.z.y
	flieg.call(5.0)
	_soll(nase < -0.2 and w.loopings > vorher, "Ziehen hebt die Nase, Looping mit dem Stick")
	sticks.call(0.0, 0.0, 0.0, 0.0)
	taste.call(19, true)
	flieg.call(0.1)
	_soll(not w.stick and w.eingabe == Vector2(0, 1), "Steuerkreuz uebernimmt wieder")
	taste.call(19, false)
	Einstellungen.lenkhilfe = true

	# Ein Pilot steuert mit beiden Sticks durch die Ringe und rollt dabei immer wieder.
	fl = _flug(5, "orbit")
	fl.automatik = false
	w = fl.welt
	w.automatik = false
	w.vorspann_ueberspringen()
	var t := 0.0
	while not w.strecke.fertig() and t < 240.0:
		var r: Vector3 = w.lage.inverse() * (w.zielort() - w.ort)
		var a := Vector2(atan2(r.x, -r.z), atan2(r.y, Vector2(r.x, r.z).length()))
		sticks.call(0.7 if fmod(t, 9.0) < 1.0 else 0.0, 0.0, clampf(a.x * 2.5, -1, 1), clampf(-a.y * 2.5, -1, 1))
		flieg.call(1.0 / 60.0)
		t += 1.0 / 60.0
	_soll(w.strecke.treffer >= 16, "Orbit-Runde mit Sticks: %d von 18 Ringen in %.0f s" % [w.strecke.treffer, t])
	Geraet.probe_sticks = PackedFloat32Array([1, 0, 1, 0, 0, 0, 0])
	Eingabe._sticks_lesen()
	_soll(fl._pause != null and not Eingabe.controller, "Controller weg: Spiel haelt an")
	Geraet.probe_sticks = PackedFloat32Array()
	Eingabe.controller = false
	Eingabe.stick_lenkt = false
	_haupt.menue()


## Loopings, Rueckenflug und wildes Herumlenken, im Orbit und in den engen Saturnringen.
func _kunstflug() -> void:
	print("Kunstflug")
	for wo: Array in [["orbit", {}], ["saturn", {"abschnitt": 1}]]:
		var w: Flugwelt = _flug(5, wo[0], wo[1]).welt
		w.automatik = false
		w.vorspann_ueberspringen()
		var lauf := func(e: Vector2, sekunden: float, wenn := Callable()) -> void:
			for i in int(sekunden * 60.0):
				w.eingabe = e
				w.schritt(1.0 / 60.0)
				if wenn.is_valid():
					wenn.call()
		lauf.call(Vector2.ZERO, 4.0)
		for taste: float in [1.0, -1.0]:
			var vorher := w.loopings
			var m := {"kopf": false, "dauer": 0, "hoehe": 0.0}
			lauf.call(Vector2(0, taste), 7.0, func() -> void:
				m["kopf"] = m["kopf"] or w.lage.y.y < -0.8
				m["dauer"] += 1 if w.loopings == vorher else 0
				m["hoehe"] = maxf(m["hoehe"], absf(w.ort.y)))
			_soll(w.loopings > vorher and m["kopf"], "%s: Looping %s in %.1f s, Hoehe bis %.0f" % [wo[0], "hoch" if taste > 0.0 else "runter", m["dauer"] / 60.0, m["hoehe"]])
			lauf.call(Vector2.ZERO, 5.0)
			_soll(w.lage.y.y > 0.6 and absf(w.lage.x.y) < 0.15, "%s: danach wieder aufrecht (%.2f, schief %.2f)" % [wo[0], w.lage.y.y, w.lage.x.y])
		# Kopfueber loslassen
		var n := 0
		while w.lage.y.y > -0.95 and n < 600:
			lauf.call(Vector2(0, 1), 1.0 / 60.0)
			n += 1
		lauf.call(Vector2.ZERO, 3.5)
		_soll(n < 600 and w.lage.y.y > 0.5, "%s: aus dem Rueckenflug in 3,5 s aufrecht (%.2f)" % [wo[0], w.lage.y.y])
		var z := RandomNumberGenerator.new()
		z.seed = 4
		var hoehe := {"max": 0.0}
		for i in 90:
			w.boost_wunsch = z.randf() < 0.3
			var e: Vector2 = [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][z.randi() % 5]
			lauf.call(e, z.randf_range(0.1, 4.0), func() -> void: hoehe["max"] = maxf(hoehe["max"], absf(w.ort.y)))
		_soll(w.lage.is_finite() and w.lage.is_conformal() and (w.hoehe_max() == 0.0 or hoehe["max"] < 400.0), "%s: 3 Minuten wildes Lenken (Hoehe bis %.0f)" % [wo[0], hoehe["max"]])
	Einstellungen.freier_flug = false
	var w: Flugwelt = _flug(5, "orbit").welt
	w.automatik = false
	w.vorspann_ueberspringen()
	for i in 600:
		w.eingabe = Vector2(0, 1)
		w.schritt(1.0 / 60.0)
	_soll(w.loopings == 0 and w.lage.y.y > 0.5, "Abgeschaltet: Horizont bleibt waagerecht")
	Einstellungen.freier_flug = true
	_haupt.menue()


func _flug(keim: int, mission := "orbit", ab := {}) -> Seite:
	var f: Seite = load("res://seiten/flug.gd").new()
	f.automatik = true
	f.fester_kurs = keim
	f.mission = mission
	f.fortsetzen = ab
	_haupt.oeffnen(f)
	f.set_process(false)
	# Vorbereitung hinter dem schwarzen Bild abwarten.
	for i in 400:
		if not f._laedt:
			break
		f._process(1.0 / 60.0)
	_soll(not f._laedt, "Flug ist vorbereitet")
	return f


## Spielt ganze Runden mit einem einfachen Autopiloten, der wie am Geraet nur eine Taste auf einmal drueckt.
func _runde() -> void:
	print("Flug")
	for keim: int in [7, 21, 99]:
		var f := _flug(keim)
		var t := 0
		var start := Time.get_ticks_usec()
		while t < 60 * 240 and f._ergebnis == null:
			f._process(1.0 / 60.0)
			t += 1
			if t % 900 == 0:
				f._ok_kurz()
		var w: Flugwelt = f.welt
		print("          Kurs %d: %d s, Punkte %d, Ringe %d, Asteroiden %d, Kristalle %d, Stoesse %d, Schild %.2f, Combo x%d, Rechenzeit %.2f ms je Bild" % [
			keim, roundi(w.flugzeit), w.punkte, w.strecke.treffer, w.asteroiden, w.kristalle, w.zusammenstoesse, w.schild, w.bester_combo, (Time.get_ticks_usec() - start) / 1000.0 / t])
		_soll(f._ergebnis != null and w.strecke.treffer >= 14 and w.asteroiden >= 8, "Runde laeuft bis zum Ergebnis")
		var bewegt := w.ort
		f._pause_an()
		f._process(0.1)
		_soll(w.ort == bewegt, "Pause haelt alles an")
		f.aktion("zurueck")
		f._process(0.1)
		_soll(w.ort != bewegt, "Weiter nach der Pause")
		await _bilder(1)
	_haupt.menue()
	await _bilder(2)
	_soll(get_tree().root.find_children("*", "Flugwelt", true, false).is_empty(), "Flug wird aufgeraeumt")


## Spielt die ganze Saturn-Mission, je einmal pro Schwierigkeit.
func _mission() -> void:
	print("Saturn-Mission")
	for grad in 3:
		Einstellungen.schwierigkeit = grad
		var f := _flug([7, 22, 99][grad], "saturn")
		var t := 0
		var ab := -1
		var start := Time.get_ticks_usec()
		var gesehen := {}
		while t < 60 * 900 and f._ergebnis == null:
			f._process(1.0 / 60.0)
			t += 1
			if t % 700 == 0:
				f._ok_kurz()
			var w: Saturnflug = f.welt
			if w.abschnitt != ab:
				ab = w.abschnitt
				print("          %4d s  Abschnitt %d  Punkte %d  Stoesse %d  Schild %.2f" % [t / 60, ab + 1, w.punkte, w.zusammenstoesse, w.schild])
			if f._sprecher.text != "":
				gesehen[f._nachricht.text] = true
		var w: Saturnflug = f.welt
		print("          %s: %d s, Punkte %d, Ringe %d/%d, Proben %d, Eis %d, Kristalle %d, Stoesse %d, Rest %d s, Funk %d, Entdeckt %s, Grund %s, Rechenzeit %.2f ms je Bild" % [
			Einstellungen.SCHWIERIGKEITEN[grad], roundi(w.flugzeit), w.punkte, w.ringe_getroffen, w.ringe_gesamt, w.proben, w.asteroiden, w.kristalle,
			w.zusammenstoesse, roundi(w.restzeit), gesehen.size(), w.entdeckungen, w.grund, (Time.get_ticks_usec() - start) / 1000.0 / t])
		_soll(f._ergebnis != null and w.fertig and w.proben == 8, "Mission laeuft bis zum Ende (%s)" % Einstellungen.SCHWIERIGKEITEN[grad])
		await _bilder(1)
	Einstellungen.schwierigkeit = 1
	# Fortsetzen: Jeder Abschnitt muss auch einzeln starten.
	for nr in range(1, 5):
		var f := _flug(5, "saturn", {"abschnitt": nr, "punkte": 1234, "proben": 8 if nr > 1 else 0})
		for i in 600:
			f._process(1.0 / 60.0)
		_soll(f.welt.abschnitt == nr and f.welt.punkte >= 1234 and not f.welt.gescheitert, "Fortsetzen ab Abschnitt %d" % (nr + 1))
		await _bilder(1)
	# Scheitern: Schild so lange leeren, bis keine Reparatur mehr uebrig ist.
	var f := _flug(5, "saturn", {"abschnitt": 3, "punkte": 500, "proben": 8})
	for i in 60:
		f._process(1.0 / 60.0)
	for i in 40:
		f.welt._zusammenstoss(9.0)
	f._process(1.0 / 60.0)
	_soll(f._gescheitert and f._ergebnis != null, "Schild leer ohne Reparatur: gescheitert")
	f.aktion("ok")
	_soll(f._ergebnis == null and f.welt.abschnitt == 3 and f.welt.punkte == 500 and not f.welt.gescheitert, "OK versucht es ab demselben Abschnitt")
	_haupt.menue()
	await _bilder(2)
	await _entdeckungen()
	_spielstand()


## Jeder Abschnitt mit einem ungeuebten Spieler: reagiert langsam, zielt grob, nutzt nie Boost oder Impuls
## und fliegt immer wieder einige Sekunden irgendwohin.
func _laie() -> void:
	print("Ungeuebter Spieler")
	for nr in range(0, 5):
		var dauer := []
		var gescheitert := 0
		for keim: int in [3, 8, 15, 21, 40, 77]:
			var f := _flug(keim, "saturn", {"abschnitt": nr, "proben": 8 if nr > 1 else 0} if nr > 0 else {})
			var w: Saturnflug = f.welt
			w.automatik = false
			w.vorspann_ueberspringen()
			var z := RandomNumberGenerator.new()
			z.seed = keim
			var t := 0
			var bis := 0.0
			var abgelenkt := false
			var taste := Vector2.ZERO
			while t < 60 * 300 and w.abschnitt == nr and not w.im_abspann and f._ergebnis == null:
				if t / 60.0 >= bis:
					abgelenkt = not abgelenkt and z.randf() < 0.16
					bis = t / 60.0 + (z.randf_range(2.0, 5.0) if abgelenkt else 0.55)
					taste = Vector2.ZERO
					if abgelenkt:
						taste = [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][z.randi() % 5]
					elif w.zielort() != null:
						var r: Vector3 = w.lage.inverse() * (w.zielort() - w.ort)
						var q := Vector2(atan2(r.x, -r.z), atan2(r.y, Vector2(r.x, r.z).length()))
						if q.length() > 0.22:
							taste = Vector2(signf(q.x), 0) if absf(q.x) > absf(q.y) else Vector2(0, signf(q.y))
				f.automatik = true # So bleibt die Eingabe, wie sie hier gesetzt wird.
				w.eingabe = taste
				f._process(1.0 / 60.0)
				t += 1
			gescheitert += 1 if w.gescheitert else 0
			dauer.append("%d s%s" % [t / 60, " gescheitert: " + w.grund if w.gescheitert else ""])
			if t >= 60 * 300:
				gescheitert += 100
			if nr == 2 or nr == 4 or nr == 0:
				dauer[-1] += " (%d von %d Ringen)" % [w.strecke.treffer, w.strecke.orte.size()] if w.abschnitt == nr else ""
			await _bilder(1)
		_soll(gescheitert <= 1, "Abschnitt %d: %s" % [nr + 1, ", ".join(PackedStringArray(dauer))])
	_haupt.menue()


## Beide Verstecke anfliegen wie ein Spieler, danach die Mission mit echtem Ergebnis beenden.
func _entdeckungen() -> void:
	print("Entdeckungen")
	Spielstand.profile = [Spielstand._LEER.duplicate(true)]
	var f := _flug(7, "saturn", {"abschnitt": 1})
	var w: Saturnflug = f.welt
	var t := 0
	var funde := 0
	while t < 60 * 500 and f._ergebnis == null:
		w.umweg = null
		if w._sonde.visible and w.entdeckungen.is_empty():
			w.umweg = w._sonde.position
		elif w.abschnitt == Saturnflug.DAPHNIS and not "Streifflug an Daphnis" in w.entdeckungen and w._daphnis.position.z < w.ort.z and w.ort.distance_to(w._daphnis.position) < 420.0:
			w.umweg = w._daphnis.position + Vector3(0, Saturnflug.DAPHNIS_RADIUS + 9.0, 0)
		if w.im_abspann:
			f.automatik = false
		f._process(1.0 / 60.0)
		t += 1
		if w.entdeckungen.size() > funde:
			funde = w.entdeckungen.size()
			print("          %3d s  %s, Proben %d, Stoesse %d" % [t / 60, w.entdeckungen[-1], w.proben, w.zusammenstoesse])
	_soll(w.entdeckungen.size() == 2, "Beide Verstecke sind im Flug erreichbar")
	var m := Spielstand.mission("saturn")
	_soll(w.fertig and m.get("punkte", 0) == w.punkte and Spielstand.daten()["guthaben"] > 500, "Ergebnis und Credits landen im Spielstand (%s)" % Spielstand.daten()["guthaben"])
	_soll(Spielstand.daten()["entdeckungen"].size() == 2 and Spielstand.zwischenstand("saturn").is_empty(), "Entdeckungen gemerkt, Zwischenstand geleert")
	await _bilder(2)
	await _foto("ergebnis_mission", false)


func _spielstand() -> void:
	print("Spielstand")
	var vorher: Array = Spielstand.profile.duplicate(true)
	Spielstand.profile = [Spielstand._LEER.duplicate(true)]
	Spielstand.zwischenstand_setzen("saturn", {"abschnitt": 2, "punkte": 77})
	var e := Spielstand.abschliessen("probe", 1000, 2, 300, ["A", "A"])
	_soll(e["lohn"] == 800 and Spielstand.daten()["guthaben"] == 800, "Erstbonus und Guthaben")
	e = Spielstand.abschliessen("probe", 900, 3, 300, ["A"])
	_soll(not e["rekord"] and Spielstand.mission("probe")["punkte"] == 1000 and Spielstand.mission("probe")["medaille"] == 3, "Bestwerte bleiben erhalten")
	Spielstand.profile = []
	Spielstand._ready()
	_soll(Spielstand.daten()["guthaben"] == 1100 and Spielstand.zwischenstand("saturn").get("punkte") == 77 and Spielstand.daten()["entdeckungen"] == ["A"], "Nach dem Neuladen ist alles noch da")
	Spielstand.profile = vorher
	Spielstand.sichern()


func _bis(f: Seite, sekunden: float) -> void:
	for i in roundi(sekunden * 60.0):
		f._process(1.0 / 60.0)


func _saturnfotos(was: String) -> void:
	Einstellungen.cockpit = was.ends_with("cockpit")
	if was == "saturn1":
		_haupt.oeffnen(load("res://seiten/einweisung.gd").new())
		await _foto("einweisung", false)
		Einstellungen.stereo = true
		_haupt.stereo.anwenden()
		await _foto("einweisung", true)
		Einstellungen.stereo = false
		_haupt.stereo.anwenden()
		_haupt.menue()
		await _foto("menue_saturn", false)
		var f := _flug(7, "saturn")
		var t := 0.0
		for ziel: float in [2.5, 6.0, 7.6, 9.5, 14.0, 22.0, 34.0, 50.0, 54.0]:
			_bis(f, ziel - t)
			t = ziel
			await _foto("a_%04.1f" % ziel, false)
	else:
		for nr: int in ([1, 2, 3, 4] if was == "saturn2" else [1, 3]):
			var f := _flug(7, "saturn", {"abschnitt": nr, "proben": 8 if nr > 1 else 0})
			var t := 0.0
			for ziel: float in [[4.0, 9.0, 15.0, 30.0], [6.0, 14.0, 24.0, 28.0, 36.0], [6.0, 12.0, 20.0, 30.0], [8.0, 30.0, 40.0]][nr - 1]:
				_bis(f, ziel - t)
				t = ziel
				await _foto("b%d_%04.1f" % [nr, ziel], false)
			if nr == 3 and was == "saturn2":
				while f.welt._ende_riese <= 0.0 and t < 160.0:
					_bis(f, 0.1)
					t += 0.1
				_bis(f, 0.6)
				await _foto("b3_knall", false)
			if nr == 4:
				while not f.welt.im_abspann and t < 160.0:
					_bis(f, 0.1)
					t += 0.1
				for i in 3:
					_bis(f, 2.0)
					await _foto("b4_ende%d" % i, false)
				_bis(f, 4.0)
				await _foto("b4_ergebnis", false)
			if nr == 2:
				Einstellungen.stereo = true
				_haupt.stereo.anwenden()
				await _foto("b2", true)
				Einstellungen.stereo = false
				_haupt.stereo.anwenden()
	Einstellungen.cockpit = false


func _flugfotos() -> void:
	# Looping ueber den Saturnringen, aussen und im Cockpit
	for cockpit: bool in [false, true]:
		Einstellungen.cockpit = cockpit
		var l := _flug(5, "saturn", {"abschnitt": 1})
		l.welt.automatik = false
		l.welt.vorspann_ueberspringen()
		for i in 60 * 11:
			l.automatik = true
			l.welt.eingabe = Vector2(0, 1) if i > 300 else Vector2.ZERO
			l._process(1.0 / 60.0)
			if i > 300 and i % 60 == 0:
				await _foto("looping_%s_%d" % ["innen" if cockpit else "aussen", i / 60], false)
	Einstellungen.cockpit = false
	for ansicht in 2:
		Einstellungen.cockpit = ansicht == 1
		Einstellungen.stereo = false
		var f := _flug(7)
		var t := 0.0
		for ziel: float in ([1.0, 2.4, 4.2, 7.0, 13.0, 16.5, 29.0, 40.0, 55.0] if ansicht == 0 else [7.0, 13.0, 16.5, 29.0, 47.0]):
			while t < ziel:
				f._process(1.0 / 60.0)
				t += 1.0 / 60.0
			if ziel == 40.0:
				f.welt.impuls_ausloesen()
				for i in 12:
					f._process(1.0 / 60.0)
			await _foto("flug%d_%04.1f" % [ansicht, ziel], false)
		Einstellungen.stereo = true
		_haupt.stereo.anwenden()
		await _foto("flug%d" % ansicht, true)
		Einstellungen.stereo = false
		_haupt.stereo.anwenden()
	Einstellungen.cockpit = false


func _fotos() -> void:
	print("Bildschirmfotos nach %s" % _ordner)
	_haupt.ergebnisse["leistung"] = [["2D  1280 x 720", 60.0, 59.0, 18.0, 3.0, 8.0], ["3D  2 mal 1280 x 720 direkt", 41.0, 33.0, 40.0, 5.0, 12.0], ["3D  2 mal 960 x 540", 22.0, 17.0, 71.0, 5.0, 9.0]]
	# Der Test liefert acht Zeilen, die muessen alle auf die Ergebnisseite passen.
	while _haupt.ergebnisse["leistung"].size() < 8:
		_haupt.ergebnisse["leistung"].append(["3D  2 mal 1280 x 720 direkt", 41.0, 33.0, 40.0, 5.0, 12.0])
	for stereo: bool in [false, true]:
		Einstellungen.stereo = stereo
		Einstellungen.tiefe = 4
		_haupt.stereo.anwenden()
		_haupt.menue_wahl = 0
		_haupt.menue()
		await _foto("hauptmenue", stereo)
		for n: String in SEITEN:
			_haupt.oeffnen(load("res://seiten/%s.gd" % n).new())
			await _foto(n, stereo)
			if n == "info" or n == "ergebnis":
				_haupt.seite.aktion("rechts")
				await _foto(n + "_2", stereo)
		var u: Seite = load("res://seiten/update.gd").new()
		u.quelle = "http://127.0.0.1:9/" # Kein echter Zugriff, die Zustaende setzt die Pruefung selbst.
		u.meine_version = "0.1.22"
		_haupt.oeffnen(u)
		u._abbrechen()
		u._neueste.text = "0.1.23   (62 MB)"
		u._setzen("laedt", "Lade Version 0.1.23 …   38 von 62 MB", "Bitte diese Seite offen lassen.")
		u._balken.size.x = 1040.0
		await _foto("update_laedt", stereo)
		u._bereit("0.1.23")
		await _foto("update_bereit", stereo)
		var f := _flug(7)
		for i in 60 * 20:
			f._process(1.0 / 60.0)
		f._pause_an()
		await _foto("pause", stereo)
		f.aktion("zurueck")
		f._ergebnis_zeigen()
		await _foto("ergebnis_runde", stereo)
	Einstellungen.stereo = false


func _foto(n: String, stereo: bool) -> void:
	RenderingServer.render_loop_enabled = true
	await _bilder(5)
	await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	b.save_jpg("%s/%s_%s_%d.jpg" % [_ordner, n, "3d" if stereo else "2d", b.get_width()], 0.9)
	RenderingServer.render_loop_enabled = false

extends Node
## Automatische Pruefung am PC: Rechenwerte der 3D-Kameras, Tastenlogik und
## Bildschirmfotos aller Seiten in 2D und 3D.
## Aufruf: godot res://werkzeuge/pruefung.tscn -- ZIELORDNER TEIL
## frei[:ORT,ORT] fliegt den freien Flug ab: Warp, Sinkflug, Landung, Start, zurueck. freifotos:ORT,ORT[:blick] macht Bilder davon.
## TEIL: grundlagen, runde, missionen, reisen, seiten sind die allgemeinen Pruefungen. mission:NAME, laie:NAME, funde:NAME, fotos:NAME[:blick] pruefen eine Mission.

const SEITEN := ["diagnose", "info", "tasten", "sensoren", "brille", "testbild", "ergebnis", "teilen", "optionen", "quellen", "einweisung", "karte", "hangar"]

var _fehler := 0
var _ordner := "user://"
var _haupt: Haupt


## Mond, Julianischer Tag, Rektaszension und Deklination vom Planeten aus (PyEphem)
const MONDPROBE: Array[Array] = [
	["Mond", 2461408.00000, 218.821, -20.585], ["Phobos", 2461407.99479, 335.251, -34.705], ["Deimos", 2461407.99479, 181.676, 25.711], ["Io", 2461407.97349, 22.386, 11.118], ["Europa", 2461407.97349, 348.981, -3.899],
	["Ganymed", 2461407.97349, 58.866, 22.735], ["Kallisto", 2461407.97349, 73.309, 24.498], ["Enceladus", 2461407.94563, 342.345, -3.400], ["Rhea", 2461407.94563, 281.420, 3.440], ["Titan", 2461407.94563, 332.607, -2.738],
	["Miranda", 2461407.89225, 4.130, -53.697], ["Ariel", 2461407.89225, 139.030, -60.199], ["Umbriel", 2461407.89225, 4.142, -47.491], ["Titania", 2461407.89225, 17.718, -61.909], ["Oberon", 2461407.89225, 353.202, -20.437],
	["Mond", 2461619.92000, 132.004, 18.006], ["Phobos", 2461619.90970, 156.916, 35.707], ["Deimos", 2461619.90970, 124.041, 35.005], ["Io", 2461619.88348, 308.654, -19.933], ["Europa", 2461619.88348, 227.199, -19.712],
	["Ganymed", 2461619.88348, 285.319, -24.627], ["Kallisto", 2461619.88348, 327.058, -13.705], ["Enceladus", 2461619.86757, 222.153, 6.452], ["Rhea", 2461619.86757, 249.493, 5.867], ["Titan", 2461619.86757, 81.645, -4.534],
	["Miranda", 2461619.80529, 351.990, -29.301], ["Ariel", 2461619.80529, 157.387, -34.053], ["Umbriel", 2461619.80529, 105.981, -72.791], ["Titania", 2461619.80529, 169.736, 8.891], ["Oberon", 2461619.80529, 307.863, 67.153],
	["Mond", 2463000.10000, 320.401, -9.942], ["Phobos", 2463000.09680, 85.206, 24.671], ["Deimos", 2463000.09680, 223.064, 1.399], ["Io", 2463000.07440, 359.307, 0.591], ["Europa", 2463000.07440, 110.597, 23.384],
	["Ganymed", 2463000.07440, 249.889, -24.523], ["Kallisto", 2463000.07440, 214.194, -15.487], ["Enceladus", 2463000.04220, 318.324, -0.879], ["Rhea", 2463000.04220, 75.915, -5.583], ["Titan", 2463000.04220, 275.296, 3.326],
	["Miranda", 2462999.98444, 169.142, 6.192], ["Ariel", 2462999.98444, 348.274, -3.102], ["Umbriel", 2462999.98444, 135.114, -62.929], ["Titania", 2462999.98444, 353.347, -20.471], ["Oberon", 2462999.98444, 135.997, -62.688],
]
## 15. Januar 2027, 8:20 Uhr Weltzeit: Europa und Afrika am Tag, der Mond halb voll. So sehen alle Bilder immer gleich aus.
const KOMETENPROBE := [["halley", 2461420.84722, 34.9631, 125.27, -16.55], ["halley", 2473976.5, 1.2771, 43.30, 5.17], ["encke", 2461420.84722, 0.7134, 62.93, 11.35],
	["encke", 2473976.5, 3.9554, 334.78, 0.15], ["tschuri", 2461420.84722, 4.0379, 277.47, -3.39], ["tschuri", 2473976.5, 3.5329, 190.50, 1.68]]
const PROBEZEIT := 1800001200.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		_ordner = a[0]
	Sonnensystem.probezeit = PROBEZEIT
	_haupt = load("res://haupt.tscn").instantiate()
	add_child(_haupt)
	await _bilder(3)
	# Ohne Zeichnen laeuft die Logik auf Rechnern ohne Grafikkarte viel schneller.
	RenderingServer.render_loop_enabled = false
	var was: PackedStringArray = (a[1] if a.size() > 1 else "").split(":")
	match was[0]:
		"mission": await _mission(was[1])
		"laie": await _laie(was[1], int(was[2]) if was.size() > 2 else 0, int(was[3]) if was.size() > 3 else 0)
		"funde": await _entdeckungen(was[1])
		"fotos": await _missionsfotos(was[1], was.size() > 2 and was[2] == "blick", int(was[-1]))
		"saturn1", "saturn2", "saturn3innen": await _saturnfotos(was[0])
		"flug": await _flugfotos()
		"frei": _frei(PackedStringArray(was[1].split(",")) if was.size() > 1 else PackedStringArray(Erkundung.ZIELE))
		"freifotos": await _freifotos(PackedStringArray(was[1].split(",")), was.size() > 2 and was[2] == "blick")
		"tempo": _tempo()
		"texte": _textlaengen()
		"fernwarp": await _fernwarp(was.size() > 1)
		"tempofotos": await _tempofotos(was[1])
		"fernflug": await _fernflug(was[1].split(","), was.size() > 2)
		"sterne": await _sterne(PackedStringArray(was[1].split(",")) if was.size() > 1 else PackedStringArray(Sterne.STERNE.keys()))
		"sternfotos": await _sternfotos(was[1].split(","))
		"rundreise": await _rundreise()
		"galaxie": await _galaxie()
		"sternflug": await _sternflug(was[1].split(","), was.size() > 2)
		"galaxiefotos": await _galaxiefotos()
		"ansichten": await _ansichten(was[1].split(","))
		"pfeile": await _pfeile(was[1].split(","), was.size() > 2)
		"zielbilder": await _zielbilder(int(was[1]), int(was[2]))
		"zielliste": await _zielliste(was[1].split(","), was.size() > 2)
		"brille": await _brille()
		"motorton": _motorton()
		"bremsen": _bremsen()
		"drehung": await _drehung(PackedStringArray(was[1].split(",")) if was.size() > 1 else PackedStringArray())
		"mondstand": _mondstand()
		"finsternis": await _finsternis(was.size() > 1)
		"erdnacht": await _erdnacht()
		"kometen": await _kometen(was.size() > 1)
		"sonnennah": await _sonnennah(was.size() > 1)
		"tageszeit": await _tageszeiten(was[1].split(",") if was.size() > 1 else PackedStringArray())
		"umlauf": await _umlaufkarte(was[1].split(",") if was.size() > 1 else PackedStringArray())
		"zeitlauf": await _zeitlauf(PackedStringArray(was[1].split(",")) if was.size() > 1 else PackedStringArray())
		"rechenzeit": await _rechenzeit(was[1])
		"warpfotos": await _warpfotos(was[1].split(","), was.size() > 2 and was[2] == "blick")
		"schilderfotos": await _schilderfotos(was[1].split(","))
		"ruckeln": await _ruckeln(was[1])
		"grundlagen": await _grundlagen()
		"runde":
			await _runde()
			_textlaengen()
			_spielstand()
		"missionen": await _karriere()
		"reisen":
			_frei(["mars", "jupiter"])
			_tempo()
			_motorton()
			_bremsen()
			await _drehung(PackedStringArray(["erde"]))
			await _zeitlauf(PackedStringArray())
			_mondstand()
			await _finsternis(false)
			await _kometen(false)
			await _umlaufkarte(PackedStringArray())
			await _sonnennah(false)
			await _fernflug(PackedStringArray(["mars", "erde", "1", "mond", "venus", "0.6"]), false)
			await _fernwarp(false)
			await _sterne(PackedStringArray(["proxima", "capella"]))
			await _galaxie()
			await _sternflug(PackedStringArray(["erde", "proxima"]), false)
		"seiten": await _fotos()
		_: _soll(false, "Unbekannter Teil: %s" % was[0])
	print("PRUEFUNG: %s" % ("BESTANDEN" if _fehler == 0 else "%d FEHLER" % _fehler))
	get_tree().quit(0 if _fehler == 0 else 1)


func _grundlagen() -> void:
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
	await _brille()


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
	_soll(_haupt.menue_wahl == 5, "Menue laeuft oben herum")
	_haupt.diagnose_wahl = 3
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
	_haupt.optionen_wahl = _haupt.OPTIONEN.LISTE.map(func(x: Array) -> String: return x[0]).find("update")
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
	# Leichte und schwere Strecken wechseln sich alle 20 s ab, wie im Mars-Canyon des Nutzers.
	s = Schaerfe.new(_haupt.stereo)
	for i in 480:
		var ms := 24.0 if _haupt.stereo.stufe >= 3 and i % 40 >= 20 else 16.6
		for k in int(1000.0 / ms):
			s.bild(ms / 1000.0, ms)
	_soll(s.verlauf.length() <= 9, "Kein staendiges Hin und Her in 8 Minuten (%s)" % s.verlauf)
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
	while _haupt.seite._liste[_haupt.seite._wahl][0] != "steuerung":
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
		print("          Kurs %d: %d s, Ringe %d, Asteroiden %d, Kristalle %d, Stoesse %d, Schild %.2f, Rechenzeit %.2f ms je Bild" % [
			keim, roundi(w.flugzeit), w.strecke.treffer, w.asteroiden, w.kristalle, w.zusammenstoesse, w.schild, (Time.get_ticks_usec() - start) / 1000.0 / t])
		_soll(f._ergebnis != null and w.strecke.treffer >= 14, "Runde laeuft bis zum Ergebnis")
		# Nur mit dem Laser, der von allein feuert. Wie viele Brocken im Weg liegen, haengt vom Kurs ab.
		_soll(w.asteroiden >= 1, "Der Laser trifft Asteroiden (%d)" % w.asteroiden)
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


## Spielstand, mit dem Abschnitt nr allein beginnen kann.
func _ab(id: String, nr: int) -> Dictionary:
	if nr == 0:
		return {}
	var n: int = {"mond": 5, "mars": 5, "jupiter": 3, "saturn": 8, "merkur": 4, "venus": 4, "enceladus": 5, "uranus": 7, "neptun": 24, "pluto": 6}.get(id, 0)
	return {"abschnitt": nr, "asteroiden": 12, "zaehler": n if nr > 1 else 0}


## Der Autopilot fliegt eine Mission in allen Schwierigkeiten ganz durch, dazu Fortsetzen und Scheitern.
func _mission(id: String) -> void:
	print("Mission %s" % id)
	for grad in 3:
		Einstellungen.schwierigkeit = grad
		Spielstand.profile = [Spielstand._LEER.duplicate(true)]
		Spielstand.schiff_waehlen(Schiffe.LISTE[grad * 2]) # Pionier, Libelle, Falke
		var f := _flug([7, 22, 99][grad], id)
		var t := 0
		var ab := -1
		var start := Time.get_ticks_usec()
		var gesehen := {}
		var tief := 999.0
		var stoesse := 0
		while t < 60 * 900 and f._ergebnis == null:
			f._process(1.0 / 60.0)
			t += 1
			if t % 700 == 0:
				f._ok_kurz()
			var w: Missionsflug = f.welt
			if w.abschnitt != ab:
				ab = w.abschnitt
				print("          %4d s  Abschnitt %d  Stoesse %d  Schild %.2f" % [t / 60, ab + 1, w.zusammenstoesse, w.schild])
			if f._sprecher.text != "":
				gesehen[f._nachricht.text] = true
			if t % 30 == 0:
				var breit: float = f._auftrag.get_theme_font("font").get_string_size(w.auftrag(), HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
				if breit > 960.0:
					_soll(false, "Auftrag zu breit (%d): %s" % [breit, w.auftrag()])
			if w.zusammenstoesse > stoesse:
				stoesse = w.zusammenstoesse
				if stoesse in [4, 8]:
					print("          Stoss %d bei %d s: ort %s, vorn %s, ziel %s, Hindernisse %s" % [stoesse, t / 60, w.ort, -w.lage.z, w.zielort(), w.hindernisse.filter(func(h: Flugwelt.Hindernis) -> bool: return h.da and h.ort.distance_to(w.ort) < h.radius + 8.0).map(func(h: Flugwelt.Hindernis) -> Vector3: return h.ort)])
			if w.gelaende != null and not w.im_abspann:
				tief = minf(tief, w.ort.y - w.gelaende.hoehe(w.ort.x, w.ort.z))
		var w: Missionsflug = f.welt
		print("          %s, %s: %d s, Ringe %d/%d, Zaehler %d, Asteroiden %d, Kristalle %d, Stoesse %d, Rest %.1f, Funk %d, Entdeckt %s, Grund %s, tiefster Flug %.1f, Rechenzeit %.2f ms je Bild" % [
			Einstellungen.SCHWIERIGKEITEN[grad], w.schiff["id"], roundi(w.flugzeit), w.ringe_getroffen, w.ringe_gesamt, w.zaehler, w.asteroiden, w.kristalle,
			w.zusammenstoesse, w.restzeit, gesehen.size(), w.entdeckungen, w.grund, tief, (Time.get_ticks_usec() - start) / 1000.0 / t])
		_soll(f._ergebnis != null and w.fertig, "Mission laeuft bis zum Ende (%s)" % Einstellungen.SCHWIERIGKEITEN[grad])
		await _bilder(1)
	Einstellungen.schwierigkeit = 1
	Spielstand.profile = [Spielstand._LEER.duplicate(true)]
	var letzter := Karriere.abschnitte(id).size() - 1
	# Fortsetzen: Jeder Abschnitt muss auch einzeln starten.
	for nr in range(1, letzter + 1):
		var f := _flug(5, id, _ab(id, nr))
		for i in 500:
			f._process(1.0 / 60.0)
		_soll(f.welt.abschnitt >= nr and f.welt.asteroiden >= 12 and not f.welt.gescheitert, "Fortsetzen ab Abschnitt %d" % (nr + 1))
		await _bilder(1)
	# Scheitern: Schild so lange leeren, bis keine Reparatur mehr uebrig ist.
	var f := _flug(5, id, _ab(id, letzter - 1))
	for i in 30:
		f._process(1.0 / 60.0)
	for i in 40:
		f.welt._zusammenstoss(9.0)
	f._process(1.0 / 60.0)
	_soll(f._gescheitert and f._ergebnis != null, "Schild leer ohne Reparatur: gescheitert")
	f.aktion("ok")
	_soll(f._ergebnis == null and f.welt.abschnitt == letzter - 1 and f.welt.asteroiden == 12 and not f.welt.gescheitert, "OK versucht es ab demselben Abschnitt")
	_haupt.menue()
	await _bilder(2)


## Jeder Abschnitt mit einem ungeuebten Spieler: reagiert langsam, zielt grob, nutzt nie Boost
## und fliegt immer wieder einige Sekunden irgendwohin.
## nur_nr und nur_keim: einen einzelnen Fall mit Verlauf ansehen.
func _laie(id: String, nur_nr := 0, nur_keim := 0) -> void:
	print("Ungeuebter Spieler, Mission %s" % id)
	Spielstand.profile = [Spielstand._LEER.duplicate(true)]
	for nr in Karriere.abschnitte(id).size():
		if nur_nr > 0 and nr != nur_nr - 1:
			continue
		var dauer := []
		var gescheitert := 0
		for keim: int in ([nur_keim] if nur_keim > 0 else [3, 8, 15, 21, 40, 77]):
			var f := _flug(keim, id, _ab(id, nr))
			var w: Missionsflug = f.welt
			w.automatik = false
			w.vorspann_ueberspringen()
			var z := RandomNumberGenerator.new()
			z.seed = keim
			seed(keim)
			var t := 0
			var bis := 0.0
			var abgelenkt := false
			var taste := Vector2.ZERO
			while t < 60 * 300 and w.abschnitt == nr and f._ergebnis == null:
				if t / 60.0 >= bis:
					abgelenkt = not abgelenkt and z.randf() < 0.16
					bis = t / 60.0 + (z.randf_range(2.0, 5.0) if abgelenkt else 0.55)
					taste = Vector2.ZERO
					if abgelenkt:
						taste = [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][z.randi() % 5]
					elif w.wunschort() != null:
						var r: Vector3 = w.lage.inverse() * (w.wunschort() - w.ort)
						var q := Vector2(atan2(r.x, -r.z), atan2(r.y, Vector2(r.x, r.z).length()))
						if q.length() > 0.22:
							taste = Vector2(signf(q.x), 0) if absf(q.x) > absf(q.y) else Vector2(0, signf(q.y))
				f.automatik = true # So bleibt die Eingabe, wie sie hier gesetzt wird.
				w.eingabe = taste
				f._process(1.0 / 60.0)
				t += 1
				if nur_keim > 0 and t % 180 == 0:
					var zo: Variant = w.zielort()
					print("   %3d s  ort %s  vorn %s  ziel %s  weit %s  taste %s  schuss %s" % [t / 60, Vector3i(w.ort), (-w.lage.z).snappedf(0.01), null if zo == null else Vector3i(zo), 0 if zo == null else roundi(w.ort.distance_to(zo)), taste, w.ziel.size()])
			gescheitert += 1 if w.gescheitert else 0
			dauer.append("%d s%s" % [t / 60, " gescheitert: " + w.grund if w.gescheitert else ""])
			if t >= 60 * 300:
				gescheitert += 100
				dauer[-1] += " HAENGT FEST"
			if w.ringe_gesamt > 0:
				dauer[-1] += " (%d/%d Ringe, %d Stoesse)" % [w.ringe_getroffen, w.ringe_gesamt, w.zusammenstoesse]
			else:
				dauer[-1] += " (%d Stoesse)" % w.zusammenstoesse
			await _bilder(1)
		_soll(gescheitert <= 1, "Abschnitt %d: %s" % [nr + 1, ", ".join(PackedStringArray(dauer))])
	_haupt.menue()


## Wohin der Autopilot fliegen muss, um das naechste Versteck zu finden. null = normal weiter.
func _versteck(w: Missionsflug) -> Variant:
	if w is Saturnflug:
		var s: Saturnflug = w
		if s._sonde.visible and s.entdeckungen.is_empty():
			return s._sonde.position
		if s.abschnitt == Saturnflug.DAPHNIS and not "Streifflug an Daphnis" in s.entdeckungen and s._daphnis.position.z < s.ort.z and s.ort.distance_to(s._daphnis.position) < 420.0:
			return s._daphnis.position + Vector3(0, Saturnflug.DAPHNIS_RADIUS + 9.0, 0)
	elif w is Mondflug:
		var m: Mondflug = w
		if m._lander_da and not "Altes Landegerät" in m.entdeckungen and m.ort.distance_to(m._lander.position) < 700.0:
			return m._lander.position + Vector3.UP * 16.0
		if m.abschnitt == Mondflug.DROHNE and m.entdeckungen.size() < 2 and m._dauer < 40.0:
			var p := m.ort + m._kurs_jetzt() * Vector3(0, 0, -45.0)
			return Vector3(p.x, m.gelaende.hoehe(p.x, p.z) + 7.0, p.z)
	elif w is Marsflug:
		var m: Marsflug = w
		if m._rover.visible and not "Verschollener Rover" in m.entdeckungen and m.ort.distance_to(m._rover.position) < 260.0:
			return m._rover.position + Vector3.UP * 14.0
		if m._bogen_da:
			var r := m._bogen.basis.orthonormalized().inverse() * (m.ort - m._bogen.position)
			if r.z > 0.0 and r.length() < 170.0: # Erst davor ausrichten, dann hindurch.
				return m._bogen.position + m._bogen.basis.orthonormalized() * Vector3(0, 24, 45.0 if r.z > 75.0 else -40.0)
	elif w is Guertelflug:
		var g: Guertelflug = w
		if g._sonde.visible and not "Vergessene Raumsonde" in g.entdeckungen and g.ort.distance_to(g._sonde.position) < 330.0 and g._sonde.position.z < g.ort.z:
			return g._sonde.position
		for e in g._erz:
			if g.abschnitt == Guertelflug.KURS and e.leben > 0.0 and e.ort.z < g.ort.z - 20.0 and e.ort.distance_to(g.ort) < 240.0:
				return e.ort
	elif w is Jupiterflug:
		var j: Jupiterflug = w
		if j._mond.visible and not "Unbekannter Kleinmond" in j.entdeckungen and j.ort.distance_to(j._mond.position) < 420.0 and j._mond.position.z < j.ort.z:
			return j._mond.position + Vector3(0, 60.0, 0)
		if j._ballon.visible and not "Uralter Wetterballon" in j.entdeckungen:
			return j._ballon.position + Vector3(0, 6, 0)
	return w.versteck()


## Beide Verstecke anfliegen wie ein Spieler, danach die Mission mit echtem Ergebnis beenden.
func _entdeckungen(id: String) -> void:
	print("Entdeckungen, Mission %s" % id)
	Spielstand.profile = [Spielstand._LEER.duplicate(true)]
	var f := _flug(7, id, _ab(id, 1) if id == "saturn" else {})
	var w: Missionsflug = f.welt
	var t := 0
	var funde := 0
	while t < 60 * 700 and f._ergebnis == null:
		w.umweg = _versteck(w)
		if w.im_abspann:
			f.automatik = false
		elif not f.automatik:
			f.automatik = true
		f._process(1.0 / 60.0)
		t += 1
		if w.entdeckungen.size() > funde:
			funde = w.entdeckungen.size()
			print("          %3d s  %s, Stoesse %d" % [t / 60, w.entdeckungen[-1], w.zusammenstoesse])
	_soll(w.entdeckungen.size() == 2, "Beide Verstecke sind im Flug erreichbar")
	_soll(w.fertig and Karriere.geschafft(id), "Die geschaffte Mission steht im Spielstand")
	_soll(Spielstand.daten()["entdeckungen"].size() == 2 and Spielstand.zwischenstand(id).is_empty(), "Entdeckungen gemerkt, Zwischenstand geleert")
	await _bilder(2)
	await _foto("ergebnis_" + id, false)
	f.aktion("zurueck")
	_soll(_haupt.seite.get_script().resource_path.ends_with("karte.gd"), "Danach geht es zur Karte")


## Bilder aus jedem Abschnitt einer Mission.
## nur_nr = 0 heisst alle Abschnitte. Einzeln laesst sich das gut auf mehrere Aufrufe verteilen.
func _missionsfotos(id: String, innen: bool, nur_nr := 0) -> void:
	Einstellungen.ansicht = int(innen)
	Spielstand.profile = [Spielstand._LEER.duplicate(true)]
	if innen:
		Spielstand.daten()["schiff"] = {"mond": "albatros", "mars": "falke", "guertel": "bueffel", "jupiter": "libelle", "merkur": "bueffel", "venus": "albatros", "enceladus": "libelle", "uranus": "falke", "neptun": "libelle", "pluto": "falke"}.get(id, "pionier")
	for nr in Karriere.abschnitte(id).size():
		if nur_nr > 0 and nr != nur_nr - 1:
			continue
		var f := _flug(7, id, _ab(id, nr))
		var t := 0.0
		for ziel: float in ([1.5, 4.5, 7.0, 13.0, 24.0, 34.0] if nr == 0 else [3.0, 8.0, 14.0, 22.0, 32.0]):
			if f.welt.abschnitt != nr or f._ergebnis != null:
				break
			_bis(f, ziel - t)
			t = ziel
			await _foto("%d_%04.1f" % [nr + 1, ziel], false)
			if ziel == 14.0 and not innen:
				Einstellungen.stereo = true
				_haupt.stereo.anwenden()
				await _foto("%d" % (nr + 1), true)
				Einstellungen.stereo = false
				_haupt.stereo.anwenden()
		if innen:
			continue
		# Weiter bis zum Schluss des Abschnitts, die Filmszenen alle zwei Sekunden festhalten.
		var naechstes := 0.0
		while f.welt.abschnitt == nr and f._ergebnis == null and t < 200.0:
			_bis(f, 0.1)
			t += 0.1
			if f.welt.im_abspann and t >= naechstes:
				naechstes = t + 1.6
				await _foto("%d_ende_%05.1f" % [nr + 1, t], false)
	Einstellungen.ansicht = 0


## Kein Text einer Mission darf laenger als zwei Zeilen sein, sonst fehlt am Bildschirm das Ende.
func _textlaengen() -> void:
	var suche := RegEx.create_from_string("\"([^\"]{12,})\"")
	var zu_lang := PackedStringArray()
	for datei in DirAccess.get_files_at("res://skripte/flug"):
		if datei.ends_with(".gd"):
			for zeile in FileAccess.get_file_as_string("res://skripte/flug/" + datei).split("\n"):
				for m in suche.search_all(zeile):
					var s := m.get_string(1)
					if " " in s and not "Vector3(" in s and ThemeDB.fallback_font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, 1340, 44).y > ThemeDB.fallback_font.get_height(44) * 2.1:
						zu_lang.append(s)
	_soll(zu_lang.is_empty(), "Funktexte passen in zwei Zeilen %s" % " / ".join(zu_lang))


## Freischalten der Missionen, Schiff und Farbe waehlen. Alles nur mit der Fernbedienung bedient.
func _karriere() -> void:
	print("Missionen und Hangar")
	var vorher: Array = Spielstand.profile.duplicate(true)
	Spielstand.profile = [Spielstand._LEER.duplicate(true)]
	_soll(Karriere.offen("orbit") and Karriere.offen("mond") and not Karriere.offen("mars") and not Karriere.offen("saturn") and Karriere.naechste() == "mond", "Am Anfang ist der Mond offen")
	Spielstand.zwischenstand_setzen("saturn", {"abschnitt": 1})
	_soll(Karriere.offen("saturn"), "Ein angefangener Saturn bleibt offen")
	Spielstand.abschliessen("saturn", [])
	_soll(Karriere.offen("saturn") and not Karriere.offen("jupiter"), "Ein geschaffter Saturn bleibt offen, Jupiter noch nicht")
	Spielstand.abschliessen("mond", [])
	_soll(Karriere.offen("mars") and Karriere.offen("venus") and not Karriere.offen("merkur") and Karriere.naechste() == "venus" and Karriere.nachfolger("mond") == (["venus", "mars"] as Array[String]), "Mond geschafft oeffnet Venus und Mars")
	Spielstand.abschliessen("neptun", [])
	_soll(not Karriere.offen("pluto") and Karriere.fehlt("pluto") == PackedStringArray(["Merkur"]), "Pluto braucht Neptun und Merkur")
	_haupt.karte_wahl = ""
	_haupt.karte()
	_soll(Karriere.LISTE[_haupt.seite._wahl] == "venus", "Karte zeigt auf die naechste Mission")
	for i in 20:
		_haupt.seite.aktion("rechts")
	_haupt.seite.aktion("ok")
	_soll(_haupt.karte_wahl == "pluto" and _haupt.seite.get_script().resource_path.ends_with("karte.gd"), "Gesperrtes laesst sich nicht oeffnen")
	while _haupt.karte_wahl != "mond":
		_haupt.seite.aktion("links")
	_haupt.seite.aktion("ok")
	_soll(_haupt.seite.get_script().resource_path.ends_with("einweisung.gd") and _haupt.seite.mission == "mond", "OK oeffnet die Einweisung")
	_haupt.seite.aktion("zurueck")
	var h: Seite = load("res://seiten/hangar.gd").new()
	_haupt.oeffnen(h)
	h.aktion("rechts")
	_soll(Spielstand.schiff() == "albatros", "Rechts waehlt das naechste Schiff, es gilt sofort")
	h.aktion("runter")
	h.aktion("runter")
	_soll(Spielstand.lack("albatros") == 2 and Spielstand.lack("pionier") == 0, "Runter wechselt die Farbe, nur bei diesem Schiff")
	h.aktion("links")
	h.aktion("links")
	_soll(Spielstand.schiff() == "renndrohne" and h._netz.get_child_count() == 4, "Alle sechs Schiffe sind von Anfang an da, die Racedrohne mit vier Rotoren")
	h.aktion("ok")
	_soll(_haupt.seite.get_script().resource_path.ends_with("hauptmenue.gd"), "OK fuehrt ins Hauptmenue")
	# Jedes Schiff fliegt eine Orbit-Runde.
	for id in Schiffe.LISTE:
		Spielstand.lackieren(id, 2)
		Spielstand.schiff_waehlen(id)
		var f := _flug(21)
		var t := 0
		while t < 60 * 240 and f._ergebnis == null:
			f._process(1.0 / 60.0)
			t += 1
		_soll(f._ergebnis != null and f.welt.strecke.treffer >= 13, "%s: %d s, %d von 18 Ringen, %d Stoesse, Schild %.2f" % [id, t / 60, f.welt.strecke.treffer, f.welt.zusammenstoesse, f.welt.schild])
		await _bilder(1)
	Spielstand.profile = vorher
	Spielstand.sichern()
	_haupt.menue()


func _spielstand() -> void:
	print("Spielstand")
	var vorher: Array = Spielstand.profile.duplicate(true)
	Spielstand.profile = [Spielstand._LEER.duplicate(true)]
	Spielstand.zwischenstand_setzen("saturn", {"abschnitt": 2, "zaehler": 7})
	_soll(Spielstand.abschliessen("probe", ["A", "A"]) and not Spielstand.abschliessen("probe", ["A"]), "Das erste Mal wird erkannt")
	Spielstand.profile = []
	Spielstand._ready()
	_soll(Spielstand.mission("probe")["mal"] == 2 and Spielstand.zwischenstand("saturn").get("zaehler") == 7 and Spielstand.daten()["entdeckungen"] == ["A"], "Nach dem Neuladen ist alles noch da")
	# So sah der Stand bis 0.1.51 aus.
	Spielstand.profile = [{"guthaben": 1200, "missionen": {"mond": {"punkte": 5000, "medaille": 2, "mal": 3}}, "entdeckungen": ["B"], "sicherung": {"mars": {"abschnitt": 1, "punkte": 50, "bester_combo": 3}},
		"schiff": "falke", "schiffe": {"falke": {"ausbau": {"tempo": 2}, "lack": 4, "lacke": [0, 4]}}}]
	Spielstand.sichern()
	Spielstand.profile = []
	Spielstand._ready()
	var d: Dictionary = Spielstand.daten()
	_soll(Spielstand.schiff() == "falke" and Spielstand.lack("falke") == 4 and Spielstand.mission("mond") == {"mal": 3} and not d.has("guthaben") and not d.has("schiffe"), "Ein alter Spielstand bleibt ohne Punkte und Credits erhalten")
	var f := _flug(5, "mars", Spielstand.zwischenstand("mars"))
	_soll((f.welt as Missionsflug).abschnitt == 1, "Ein alter Zwischenstand laesst sich fortsetzen")
	_haupt.menue()
	Spielstand.profile = vorher
	Spielstand.sichern()


func _bis(f: Seite, sekunden: float) -> void:
	for i in roundi(sekunden * 60.0):
		f._process(1.0 / 60.0)


func _saturnfotos(was: String) -> void:
	Einstellungen.ansicht = int(was.ends_with("innen"))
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
			var f := _flug(7, "saturn", {"abschnitt": nr, "zaehler": 8 if nr > 1 else 0})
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
	Einstellungen.ansicht = 0


func _flugfotos() -> void:
	# Looping ueber den Saturnringen, aussen und mit freiem Blick
	for innen: bool in [false, true]:
		Einstellungen.ansicht = int(innen)
		var l := _flug(5, "saturn", {"abschnitt": 1})
		l.welt.automatik = false
		l.welt.vorspann_ueberspringen()
		for i in 60 * 11:
			l.automatik = true
			l.welt.eingabe = Vector2(0, 1) if i > 300 else Vector2.ZERO
			l._process(1.0 / 60.0)
			if i > 300 and i % 60 == 0:
				await _foto("looping_%s_%d" % ["innen" if innen else "aussen", i / 60], false)
	Einstellungen.ansicht = 0
	for ansicht in 2:
		Einstellungen.ansicht = ansicht
		Einstellungen.stereo = false
		var f := _flug(7)
		var t := 0.0
		for ziel: float in ([1.0, 2.4, 4.2, 7.0, 13.0, 16.5, 29.0, 40.0, 55.0] if ansicht == 0 else [7.0, 13.0, 16.5, 29.0, 47.0]):
			while t < ziel:
				f._process(1.0 / 60.0)
				t += 1.0 / 60.0
			await _foto("flug%d_%04.1f" % [ansicht, ziel], false)
		Einstellungen.stereo = true
		_haupt.stereo.anwenden()
		await _foto("flug%d" % ansicht, true)
		Einstellungen.stereo = false
		_haupt.stereo.anwenden()
	Einstellungen.ansicht = 0


func _fotos() -> void:
	print("Bildschirmfotos nach %s" % _ordner)
	_haupt.ergebnisse["leistung"] = [["2D  1280 x 720", 60.0, 59.0, 18.0, 3.0, 8.0], ["3D  2 mal 1280 x 720 direkt", 41.0, 33.0, 40.0, 5.0, 12.0], ["3D  2 mal 960 x 540", 22.0, 17.0, 71.0, 5.0, 9.0]]
	# Der Test liefert acht Zeilen, die muessen alle auf die Ergebnisseite passen.
	while _haupt.ergebnisse["leistung"].size() < 10:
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
			if n == "hangar": # Eins nach links: die Racedrohne
				_haupt.seite.aktion("links")
				await _foto("hangar_drohne", stereo)
				_haupt.seite.aktion("rechts")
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


# ---------------------------------------------------------------- Freier Flug

func _frei_neu(ort: String) -> Seite:
	return _flug(7, "frei", {"ort": ort})


## Waehlt mit denselben Tasten wie der Spieler: OK, Links oder Rechts bis zum Eintrag, OK.
func _frei_waehlen(f: Seite, anfang: String) -> bool:
	if anfang == "warp:aussen":
		f._erkunden.sternliste = true
	elif Milchstrasse.ist(f._erkunden.system.stern) and anfang == "warp:" + Milchstrasse.naechster(f._erkunden.system.stern):
		# Auf der Karte der Milchstrasse ist der naechste Stern schon vorgewaehlt.
		f._erkunden.galaxiekarte = true
		f._auswahl_an()
		if f._galaxie == null or "warp:" + f._galaxie.ziel != anfang:
			return false
		f._ok_kurz()
		return true
	if f._erkunden.sternliste or f._erkunden.anvisiert() != "":
		f._auswahl_an() # OK wuerde hier sofort zum anvisierten Planeten fliegen.
	else:
		f._ok_kurz()
	if f._auswahl == null:
		return false
	if f._karte != null: # In der Sternkarte fuehrt das Steuerkreuz hin, wie bei einem Spieler.
		var weg := _kartenweg(f, f._auswahl_nr, f._erkunden.wahl().find_custom(func(x: Array) -> bool: return x[0] == anfang))
		for n: String in weg[0]:
			f.aktion(n)
		if weg[1]:
			f._ok_kurz()
		else:
			f.aktion("zurueck")
		return weg[1]
	for i in 24:
		if (f._erkunden.wahl()[f._auswahl_nr][0] as String).begins_with(anfang):
			f._ok_kurz()
			return true
		f.aktion("rechts")
	f.aktion("zurueck")
	return false


## Kuerzester Weg mit dem Steuerkreuz: [Tasten, gefunden]
func _kartenweg(f: Seite, von: int, nach: int) -> Array:
	var wege := {von: []}
	var offen := [von]
	while not offen.is_empty():
		var i: int = offen.pop_front()
		if i == nach:
			return [wege[i], true]
		for n in ["links", "rechts", "hoch", "runter"]:
			var j: int = f._karte.nachbar(i, n)
			if not wege.has(j):
				wege[j] = (wege[i] as Array) + [n]
				offen.append(j)
	return [[], false]


func _frei_bis(f: Seite, bedingung: Callable, hoechstens: float) -> float:
	var t := 0.0
	while t < hoechstens and not bedingung.call():
		f._process(1.0 / 60.0)
		t += 1.0 / 60.0
	return t


func _frei(orte: PackedStringArray) -> void:
	print("Freier Flug")
	Einstellungen.schwierigkeit = 1
	for i in orte.size():
		var id := orte[i]
		var f := _frei_neu(orte[i - 1] if orte.size() > 1 else ("erde" if id != "erde" else "mars"))
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 1.0)
		_soll(_frei_waehlen(f, "warp:" + id), "%s: Warp laesst sich waehlen" % id)
		_soll(f._erkunden.wahl().is_empty(), "%s: waehrend des Warps keine Auswahl" % id)
		var soll_dauer := w.warpdauer(w.platz, id)
		var t := _frei_bis(f, func() -> bool: return w.platz == id and w.phase == Erkundung.FLUG, 20.0)
		_soll(w.platz == id and t < 15.2 and absf(t - soll_dauer) < 1.8 and w.himmel.visible, "%s: Ankunft nach %.1f s (soll %.1f)" % [id, t, soll_dauer])
		for k in w.koerper.size():
			var name_: String = w.koerper[k]["name"]
			# Von Hand hinfliegen: Dicht davor bleibt das Schiff stehen. Hinab geht es erst mit OK.
			# Ist der Weg versperrt, erst um den Koerper davor herum.
			for n in 3:
				var hin: Vector3 = (w.koerper[k]["ort"] as Vector3) - w.ort
				var davor := w._im_weg(w.ort, hin.normalized(), hin.length(), k, 1.35)
				if davor < 0:
					break
				w.ort = (w.koerper[davor]["ort"] as Vector3) + hin.normalized() * (float(w.koerper[davor]["radius"]) * 1.4 + 300.0)
			w.umweg = w.koerper[k]["ort"]
			w.gas_fest = 6
			t = _frei_bis(f, func() -> bool:
				w.umweg = w.koerper[k]["ort"] # Monde wandern.
				return w._ueber(w.koerper[k], w.ort) < w._eintritt(w.koerper[k]) + 12.0 and w._davor() == k, 120.0)
			_frei_bis(f, func() -> bool:
				w.umweg = w.koerper[k]["ort"]
				return false, 4.0)
			_soll(w.ebene < 0 and w._wechsel < 0.0 and w.tempo < 15.0, "%s: haelt davor an (%s) und taucht nicht von allein ein" % [name_, w.tempo_jetzt()])
			var tat: String = "" if w.ok_tat().is_empty() else w.ok_tat()[0]
			Eingabe.controller = true
			if k == 0:
				var texte: Array = f._hud.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text != "").map(func(l: Label) -> String: return l.text)
				_soll(texte.size() <= 5 and texte.all(func(x: String) -> bool: return not ":" in x and x.length() < 42), "  Anzeige ohne Hilfetexte: %s" % " | ".join(PackedStringArray(texte)))
			f._ok_kurz()
			Eingabe.controller = false
			_soll(tat == "hinab:%d" % k and w._wechsel >= 0.0 and f._auswahl == null, "%s: OK taucht ein (%s)" % [name_, tat])
			w.umweg = null
			_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 5.0)
			_soll(w.ebene == 0 and w.unter == k, "%s: hingeflogen in %.0f s" % [name_, t])
			w.umweg = null
			if w.ebene < 0:
				continue
			var weich_erst := w.boden_weich
			if weich_erst and (w.koerper[k]["ebenen"] as Array).size() == 1:
				_soll(not w.wahl().any(func(x: Array) -> bool: return x[0] == "landen"), "%s: Landen wird nicht angeboten" % name_)
				_frei_bis(f, func() -> bool: return false, 6.0)
			else:
				if weich_erst:
					_frei_waehlen(f, "tiefer")
					_frei_bis(f, func() -> bool: return w.ebene == 1 and w._wechsel < 0.0, 6.0)
				var versuche := 0
				while w.phase == Erkundung.FLUG and versuche < 6:
					versuche += 1
					_frei_bis(f, func() -> bool: return false, 1.5)
					_frei_waehlen(f, "landen")
				t = _frei_bis(f, func() -> bool: return w.phase == Erkundung.GELANDET, 20.0)
				var h := w.ort.y - w.gelaende.hoehe(w.ort.x, w.ort.z)
				_soll(w.phase == Erkundung.GELANDET and h < 6.0 and h > 0.5 and w.lage.y.y > 0.8, "%s: gelandet nach %.1f s, Versuch %d (Hoehe %.1f, Neigung %.0f Grad)" % [name_, t, versuche, h, rad_to_deg(acos(clampf(w.lage.y.y, -1, 1)))])
				_frei_bis(f, func() -> bool: return false, 2.0)
				_frei_waehlen(f, "abheben")
				_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 8.0)
				_frei_bis(f, func() -> bool: return false, 3.0)
				_soll(w.phase == Erkundung.FLUG and w.ort.y > w.gelaende.hoehe(w.ort.x, w.ort.z) + 4.0, "%s: abgehoben" % name_)
			# Nach oben fliegen, bis der Weltraum kommt. Aus der Tiefe der Venus in zwei Schritten.
			w.umweg = w.ort + Vector3(0, 5000, -1500)
			w.gas_fest = 6
			t = _frei_bis(f, func() -> bool:
				w.umweg = w.ort + Vector3(0, 900, 0) - w.lage.z * 700.0
				return w.ebene < 0 and w._wechsel < 0.0, 90.0)
			_soll(w.ebene < 0 and w._ueber(w.koerper[k], w.ort) > 0.0, "%s: zurueck im Weltraum nach %.0f s" % [name_, t])
			w.umweg = null
			_frei_bis(f, func() -> bool: return false, 2.0)
			_soll(w.ebene < 0, "%s: bleibt danach oben" % name_)
		_haupt.menue()


## Der Gas-Stick allein bestimmt das Tempo, dazu Temporegler, Menuetaste, Anzeige, Dauer des Warps und der direkte Warp auf ein Ziel.
func _tempo() -> void:
	print("Tempo und Warpdauer")
	for x: Array in [[0.0, "0 km/s"], [0.153, "0,15 km/s"], [3.44, "3,4 km/s"], [873.0, "870 km/s"], [45678.0, "46.000 km/s"], [2.34e6, "2,3 Mio. km/s"], [4.56e10, "46 Mrd. km/s"], [0.25 * Sterne.LJ_KM, "0,25 Lichtjahre/s"],
		[-1.0 * Sterne.LJ_KM, "\u22121,0 Lichtjahre/s"], [10.0 * Sterne.LJ_KM, "10 Lichtjahre/s"], [5870.0 * Sterne.LJ_KM, "5.900 Lichtjahre/s"], [999600.0, "1,0 Mio. km/s"], [9.96, "10 km/s"]]:
		_soll(Erkundung.tempo_worte(x[0]) == x[1], "Anzeige %s" % Erkundung.tempo_worte(x[0]))
	var f := _frei_neu("mars")
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 4.0)
	_soll(w.tempo == 0.0 and w.tempo_jetzt() == "0 km/s", "Am Anfang steht das Schiff: %s" % w.tempo_jetzt())
	# Stick: je weiter, desto schneller, Mitte = Halt, zurueck = rueckwaerts
	w.automatik = false
	f.automatik = false
	Eingabe.controller = true
	Eingabe.stick_lenkt = true
	var ort := w.ort
	var stick := func(y: float, sekunden: float) -> void:
		for i in roundi(sekunden * 60.0):
			Eingabe.links = Vector2(0, y if Einstellungen.stick_mode in [2, 4] else 0.0)
			Eingabe.rechts = Vector2(0, 0.0 if Einstellungen.stick_mode in [2, 4] else y)
			f._steuern(1.0 / 60.0)
			w._lenken(1.0 / 60.0)
			w._werte_nachfuehren(1.0 / 60.0)
			w.ort = ort
	var davor := 0.0
	for y: float in [0.2, 0.4, 0.6, 0.8, 1.0]:
		stick.call(y, 2.0)
		_soll(w.tempo_echt > davor * 1.2 and w.tempo > 0.0, "Stick %.1f vor: %s" % [y, w.tempo_jetzt()])
		davor = w.tempo_echt
	stick.call(0.0, 3.5)
	_soll(w.tempo == 0.0 and w.tempo_jetzt() == "0 km/s", "Stick los: %s" % w.tempo_jetzt())
	davor = 0.0
	for y: float in [-0.4, -0.7, -1.0]:
		stick.call(y, 2.0)
		_soll(w.tempo_echt < davor * 1.2 and w.tempo < 0.0, "Stick %.1f zurueck: %s" % [y, w.tempo_jetzt()])
		davor = w.tempo_echt
	stick.call(1.0, 1.0)
	w.anhalten()
	stick.call(1.0, 1.0)
	_soll(w.tempo == 0.0, "Nach einem Warp wirkt ein noch gedrueckter Stick nicht")
	stick.call(0.0, 0.1)
	stick.call(0.5, 1.0)
	_soll(w.tempo > 0.0, "Nach dem Loslassen wirkt er wieder")
	stick.call(0.0, 1.0)
	# Zwischen den Sternen: genau 10 Lichtjahre je Sekunde vor, 1 zurueck
	w._fern_beginnen()
	w._p = PackedFloat64Array([400.0 * Sterne.LJ_KM, 0.0, 0.0])
	for x: Array in [[1.0, 10.0, "10 Lichtjahre/s"], [-1.0, -1.0, "\u22121,0 Lichtjahre/s"]]:
		for i in 240:
			w._wo_draussen()
			w._stern_an = ""
			w._anvisiert = ""
			w._unbekannt = ""
			stick.call(x[0], 1.0 / 60.0)
			w._fern_schritt(1.0 / 60.0)
		_soll(absf(w.tempo_echt / Sterne.LJ_KM - x[1]) < 0.01 and w.tempo_jetzt() == x[2], "Zwischen den Sternen, Stick %.0f: %s" % [x[0], w.tempo_jetzt()])
	stick.call(0.0, 0.1)
	# Menuetaste, OK und B
	_haupt.menue()
	f = _frei_neu("mars")
	w = f._erkunden
	_frei_bis(f, func() -> bool: return false, 1.0)
	w.lage = Erkundung._blick((w.ort - w._hauptkoerper()).normalized())
	w._anvisiert = ""
	w._stern_an = ""
	# RB: Sternkarte, Milchstrasse, wieder Sternkarte. Menuetaste: nur, was in diesem System liegt.
	var rb := func() -> void:
		for an: bool in [true, false]:
			Eingabe._android_taste(an, 103, "", 0, 0, "", 0)
	var folge := PackedStringArray()
	for i in 3:
		rb.call()
		folge.append("Sterne" if f._karte != null else ("Milchstrasse" if f._galaxie != null else "nichts"))
	_soll(", ".join(folge) == "Sterne, Milchstrasse, Sterne" and f._liste == null, "RB wechselt die Karten: %s" % ", ".join(folge))
	f.aktion("zurueck")
	_soll(f._auswahl == null and w.phase == Erkundung.FLUG, "B schliesst die Karte")
	f._auswahl_an()
	var fremd := w.wahl().filter(func(x: Array) -> bool: return not x[0] == "pause" and not (x[0] as String).begins_with("hinab:") and Sterne.stern_von((x[0] as String).trim_prefix("warp:")) != "sonne")
	_soll(f._liste != null and fremd.is_empty(), "Im Menue steht nur das Sonnensystem %s" % [fremd])
	rb.call()
	_soll(f._liste == null and f._karte != null, "RB fuehrt auch vom Menue zur Sternkarte")
	f.aktion("zurueck")
	f._ok_kurz()
	_soll(f._auswahl == null and w.phase == Erkundung.FLUG or w.phase == Erkundung.WENDE, "Mit dem Controller oeffnet OK keine Auswahl")
	Eingabe._android_taste(true, 97, "", 0, 0, "", 0)
	Eingabe._android_taste(false, 97, "", 0, 0, "", 0)
	_soll(f._pause == null, "B oeffnet kein Menue")
	for i in 2:
		Eingabe._android_taste(true, 108, "", 0, 0, "", 0)
		Eingabe._android_taste(false, 108, "", 0, 0, "", 0)
		_soll((f._auswahl != null) == (i == 0) and f._pause == null, "Menuetaste %s die Auswahl" % ["oeffnet", "schliesst"][i])
	f._auswahl_an()
	_soll(w.wahl().any(func(x: Array) -> bool: return x[0] == "pause"), "Pause steht in der Auswahl")
	f._auswahl_nr = w.wahl().find_custom(func(x: Array) -> bool: return x[0] == "pause")
	f._auswahl_nehmen()
	_soll(f._pause != null, "und oeffnet sich von dort")
	Eingabe.controller = false
	Eingabe.stick_lenkt = false
	Eingabe.links = Vector2.ZERO
	Eingabe.rechts = Vector2.ZERO
	_haupt.menue()
	# Ohne Controller: OK halten oeffnet den Temporegler.
	f = _frei_neu("mars")
	w = f._erkunden
	_frei_bis(f, func() -> bool: return false, 1.0)
	Eingabe.ok_lang.emit(true)
	Eingabe.ok_lang.emit(false)
	_soll(f._regler != null, "OK halten oeffnet den Temporegler")
	for i in 12:
		f.aktion("hoch")
	_soll(w.gas_fest == 10 and w.tempo_text() == "Vorwärts  100 %", "ganz hinauf: %s" % w.tempo_text())
	_frei_bis(f, func() -> bool: return false, 1.0)
	_soll(w.tempo_echt > 0.0, "und das Schiff fliegt: %s" % w.tempo_jetzt())
	for i in 25:
		f.aktion("runter")
	_soll(w.gas_fest == -10 and w.tempo_text() == "Rückwärts  100 %", "ganz hinunter: %s" % w.tempo_text())
	f._ok_kurz()
	_soll(f._regler == null and f._auswahl == null and w.phase == Erkundung.FLUG, "OK schliesst nur den Regler")
	var kurz := INF
	var lang := 0.0
	for a: String in Erkundung.ZIELE:
		for b: String in Erkundung.ZIELE:
			if a != b:
				kurz = minf(kurz, w.warpdauer(a, b))
				lang = maxf(lang, w.warpdauer(a, b))
	_soll(kurz >= 5.0 and lang <= 15.0, "Warp dauert je nach Ziel %.1f bis %.1f s" % [kurz, lang])
	_haupt.menue()
	for x: Array in [["erde", "mond"], ["mond", "erde"], ["saturn", "enceladus"], ["erde", "mars"], ["pluto", "neptun"]]:
		f = _frei_neu(x[0])
		w = f._erkunden
		_frei_bis(f, func() -> bool: return false, 0.5)
		var nr := w._koerper_nr(x[1])
		var hin: Vector3 = (w.koerper[nr]["ort"] - w.ort).normalized() if nr >= 0 else w.wegweiser.richtungen[x[1]]
		for i in 60: # Ein Mond kann gerade hinter seinem Planeten stehen oder so nah am Schiff, dass OK gleich hinabfliegt.
			if nr < 0 or w._im_weg(w.ort, hin, 1e9, nr) < 0 and w._ueber(w.koerper[nr], w.ort) > 900.0:
				break
			w._uhr += 0.05
			_frei_bis(f, func() -> bool: return false, 0.02)
			hin = (w.koerper[nr]["ort"] - w.ort).normalized()
		if w._im_weg(w.ort, hin, 1e9, nr) >= 0:
			w.ort = (w.koerper[0]["ort"] as Vector3) + hin * (float(w.koerper[0]["radius"]) + 300.0)
			hin = (w.koerper[nr]["ort"] - w.ort).normalized() if nr >= 0 else hin
		_frei_zeigen(f, hin)
		# Schraeg im Raum: Vor dem Warp darf sich das Bild nicht gerade drehen.
		w.lage = w.lage * Basis(Vector3.BACK, 1.0) * Basis(Vector3.UP, 0.05)
		w._kamera_lage = w.lage
		w._ziel_suchen()
		var quer := w.lage.x
		var ziel := w.anvisiert()
		w.gas_fest = 5
		f._ok_kurz()
		_soll(ziel == x[1] and w.ziel_id == x[1] and w.phase == Erkundung.WENDE and f._auswahl == null, "%s: %s anvisiert (%s), OK startet sofort" % [x[0], x[1], ziel])
		# Ein kurzer Sprung geht zum Platz vor dem Ziel, nicht auf seine Mitte. Dahin darf sich die Nase drehen.
		var schwenk := rad_to_deg(hin.angle_to(w._hin))
		var gekippt := 0.0
		var t := 0.0
		while w.phase in [Erkundung.WENDE, Erkundung.SPRUNG] and t < 9.0:
			f._process(1.0 / 60.0)
			t += 1.0 / 60.0
			gekippt = maxf(gekippt, rad_to_deg(w.lage.x.angle_to(quer)))
		_soll(gekippt < 8.0 + schwenk, "%s: Schiff bleibt schraeg wie es war (%.0f Grad anders, Nase schwenkt %.0f)" % [x[1], gekippt, schwenk])
		t += _frei_bis(f, func() -> bool: return w.platz == x[1] and w.phase == Erkundung.FLUG, 20.0)
		_frei_bis(f, func() -> bool: return false, 0.5)
		_soll(w.platz == x[1] and t <= 15.2 and w.lage.is_finite() and w.tempo == 0.0 and w.gas_fest == 0, "%s: angekommen nach %.1f s, %s" % [x[1], t, w.tempo_jetzt()])
		_haupt.menue()


## Mitten zwischen den Planeten warpen, auch zurueck zu dem Planeten, der noch gross zu sehen ist. Danach rueckwaerts hinaus,
## wieder zurueck, rueckwaerts in den Sinkflug und wieder hinauf.
func _fernwarp(bilder: bool) -> void:
	print("Warp aus dem Fernflug, Rueckwaertsflug")
	for x: Array in [["mars", "mars", 0.5], ["mars", "mars", 25.0], ["erde", "mond", 1.0], ["saturn", "enceladus", 1.0], ["mars", "neptun", 20.0], ["mond", "erde", 3.0], ["enceladus", "saturn", 1.0], ["guertel", "guertel", 1.0]]:
		var f := _frei_neu(x[0])
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 0.3)
		w.automatik = false
		w.gas_fest = 10
		var weg := (w.ort - w._hauptkoerper()).normalized()
		w.lage = Erkundung._blick(weg)
		w._gier = Erkundung._gier_aus(w.lage)
		w._nick = asin(clampf(-w.lage.z.y, -1.0, 1.0))
		_frei_bis(f, func() -> bool: return w.fern, 60.0)
		_soll(w.fern, "%s verlassen" % x[0])
		_frei_bis(f, func() -> bool: return false, x[2])
		var da := w.wahl().map(func(z: Array) -> String: return z[0])
		_soll("warp:" + x[1] in da and not "hinab:0" in da, "Auswahl unterwegs passt")
		w.waehlen("warp:" + x[1])
		var t := 0.0
		var i := 0
		while w.phase != Erkundung.FLUG and t < 20.0:
			f._process(1.0 / 60.0)
			t += 1.0 / 60.0
			if bilder and t > i * 0.7:
				await _foto("fw_%s_%s_%d_%02d" % [x[0], x[1], int(x[2]), i], false)
				i += 1
		var richtig: Dictionary = w._ankunftslage(x[1], w._koerper_lesen(x[1]))
		_soll(w.platz == x[1] and not w.fern and w.ort.distance_to(richtig["ort"]) < 5.0 and w.himmel.transform == Transform3D.IDENTITY and w.himmel.sonne_hier() == w.himmel.sonne and t < 16.0,
			"%s -> %s nach %.0f s Fernflug: angekommen in %.1f s" % [x[0], x[1], x[2], t])
		_haupt.menue()
	var f := _frei_neu("mars")
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 0.5)
	w.automatik = false
	w.gas_fest = -10
	w.lage = Erkundung._blick(w._hauptkoerper() - w.ort)
	w._gier = Erkundung._gier_aus(w.lage)
	w._nick = asin(clampf(-w.lage.z.y, -1.0, 1.0))
	var vorher := w.entfernung("mars")
	var t := _frei_bis(f, func() -> bool: return w.fern, 60.0)
	_frei_bis(f, func() -> bool: return false, 10.0)
	var weit := w.entfernung("mars")
	_soll(w.fern and weit > vorher * 2.0, "rueckwaerts hinaus nach %.0f s, dann %s, %s" % [t, w.anzeige(), w.tempo_jetzt()])
	if bilder:
		await _foto("rueck_fern", false)
	w.gas_fest = 10
	t = _frei_bis(f, func() -> bool: return not w.fern, 60.0)
	_soll(not w.fern and w.platz == "mars", "vorwaerts zurueck nach %.0f s, %s" % [t, w.anzeige()])
	w.lage = Erkundung._blick(w.ort - w._hauptkoerper())
	w._gier = Erkundung._gier_aus(w.lage)
	w._nick = asin(clampf(-w.lage.z.y, -1.0, 1.0))
	w.gas_fest = -10
	_frei_bis(f, func() -> bool: return false, 25.0)
	_soll(w.ebene < 0 and w._wechsel < 0.0 and w._ueber(w.koerper[0], w.ort) < 400.0, "rueckwaerts bis dicht vor den Planeten, dort haelt das Schiff (%s)" % w.anzeige()[0])
	w.waehlen("hinab:0")
	t = _frei_bis(f, func() -> bool: return w.ebene >= 0 and w._wechsel < 0.0, 20.0)
	_soll(w.ebene >= 0, "hinab nach %.0f s" % t)
	var tief := INF
	for i in 1200:
		f._process(1.0 / 60.0)
		if w.ebene >= 0:
			tief = minf(tief, w.ort.y - w.gelaende.hoehe(w.ort.x, w.ort.z))
	_soll(tief > 1.0 and w.ebene >= 0, "20 s rueckwaerts ueber den Boden, tiefster Punkt %.0f m darueber, jetzt %s" % [tief, w.anzeige()[0]])
	if bilder:
		await _foto("rueck_boden", false)
	w._nick = -0.6
	w.lage = Basis.from_euler(Vector3(-0.6, w._gier, 0.0))
	t = _frei_bis(f, func() -> bool: return w.ebene < 0 and w._wechsel < 0.0, 60.0)
	_soll(w.ebene < 0, "rueckwaerts hinauf in den Weltraum nach %.0f s" % t)
	var h := w._ueber(w.koerper[0], w.ort)
	_frei_bis(f, func() -> bool: return false, 5.0)
	_soll(w.ebene < 0 and (w.fern or w._ueber(w.koerper[0], w.ort) > h), "danach geht es rueckwaerts weiter weg vom Planeten")
	_haupt.menue()


## Staub bei verschiedenem Tempo, je sechs Bilder kurz hintereinander, dazu der Temporegler.
func _tempofotos(ort: String) -> void:
	var f := _frei_neu(ort)
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 9.0)
	w.automatik = false
	for x: int in [-10, 0, 3, 7, 10]:
		w.ort = w._ankunftslage(ort, w.koerper)["ort"]
		w.gas_fest = x
		w.gas = x / 10.0
		if x < 10:
			f._regler_an()
		_frei_bis(f, func() -> bool: return false, 1.0)
		for i in 6:
			f._process(1.0 / 30.0)
			await _foto("staub_%s_%d_%d" % [ort, x, i], false)
		f._regler_aus()
	_haupt.menue()


## Ohne Warp von einem Planeten zum anderen: VON,NACH,LT[,VON,NACH,LT ...]. Zaehlt die Entfernung immer herunter, springt nichts im Bild?
func _fernflug(x: PackedStringArray, bilder: bool) -> void:
	print("Fernflug ohne Warp")
	for n in range(0, x.size() - 2, 3):
		var von := x[n]
		var nach := x[n + 1]
		var lt := x[n + 2].to_float()
		var f := _frei_neu(von)
		var w: Erkundung = f._erkunden
		f.automatik = true
		_frei_bis(f, func() -> bool: return false, 0.5)
		w.automatik = false
		w.gas_fest = roundi(lt * 10.0)
		# Ist der Weg versperrt, erst um den Planeten herum.
		var nr := w._koerper_nr(nach)
		var hin: Vector3 = w._richtung_zu(nach) if nr < 0 else (w.koerper[nr]["ort"] - w.ort).normalized()
		if w._im_weg(w.ort, hin, 1e9, nr) >= 0:
			var dort: Vector3 = w._hauptkoerper() + hin * (float(w._haupt()["radius"]) + 500.0)
			if w.fern: # bei einem Stern
				w._ruecken((dort - w.wo()) * w._massstab())
				hin = w._nach(w._sternort(nach)).normalized()
			else:
				w.ort = dort
		# Etwas daneben zielen wie ein Mensch, aber nicht so, dass ein anderer Planet naeher an der Nase steht.
		for daneben: float in [0.04, -0.04, 0.01, 0.0]:
			w.lage = Erkundung._blick(hin) * Basis(Vector3.UP, daneben)
			w._anvisiert = ""
			w._ziel_suchen()
			if w._anvisiert == w._schild_von(nach):
				break
		w._kamera_lage = w.lage
		w._nick = asin(clampf(-w.lage.z.y, -1.0, 1.0))
		w._gier = Erkundung._gier_aus(w.lage)
		var t := 0.0
		var alt := INF
		var hoch := 0
		var sprung := 0.0
		var stern := Vector3.ZERO
		var davor := Vector3.ZERO
		var verloren := 0
		var texte := {}
		var bild := 0
		var teuer := 0.0
		var stationen := [1.5, 4.0, 7.0, 12.0, 20.0, 30.0, 45.0, 60.0, 90.0]
		while t < 900.0 and not (w.platz == nach and (not w.fern or w.am_stern)) and (nr < 0 or w._wechsel < 0.0):
			var uhr := Time.get_ticks_usec()
			f._process(1.0 / 60.0)
			teuer = maxf(teuer, (Time.get_ticks_usec() - uhr) / 1000.0)
			t += 1.0 / 60.0
			var d := w.entfernung(nach)
			if d > alt + 0.5 and w._anvisiert != "":
				hoch += 1
			alt = d
			texte[w.anzeige()[0]] = true
			if w.fern and w._anvisiert != w._schild_von(nach):
				verloren += 1
			# Zielrichtung im Schiff: Darf nie springen, auch nicht beim Wechsel des Himmels.
			var s: Vector3 = w.lage.inverse() * w.himmel.sonne_hier()
			if stern != Vector3.ZERO:
				# Nah an der Sonne vorbei wandert sie schnell, aber gleichmaessig. Ein Sprung ist nur, was davon abweicht.
				sprung = maxf(sprung, rad_to_deg(s.angle_to(stern + davor)))
				davor = s - stern
			stern = s
			if bilder and bild < stationen.size() and t >= stationen[bild]:
				bild += 1
				await _foto("fern_%s_%s_%d" % [von, nach, bild], false)
		var da := (w.platz == nach or nr >= 0 and w._wechsel >= 0.0) and (not w.fern or w.am_stern)
		if bilder:
			for i in 3:
				_frei_bis(f, func() -> bool: return false, 0.8 + i * 1.2)
				await _foto("fern_%s_%s_9%d" % [von, nach, i], false)
		_soll(da, "%s -> %s mit Gas %.1f: angekommen nach %.0f s, %d verschiedene Zahlen" % [von, nach, lt, t, texte.size()])
		_soll(hoch == 0 and verloren < 5, "Entfernung sinkt immer (%d-mal gestiegen, Ziel %d Bilder verloren)" % [hoch, verloren])
		_soll(sprung < 1.0 and w.lage.is_finite() and w.ort.is_finite(), "Himmel springt nicht: hoechstens %.2f Grad je Bild, teuerstes Bild %.0f ms" % [sprung, teuer])
		if Sterne.ist_stern(nach):
			_haupt.menue()
			continue
		_frei_bis(f, func() -> bool: return false, 20.0)
		_soll(w.ebene < 0 and w._wechsel < 0.0 and w.tempo_echt < 200.0, "haelt vor dem Ziel an: %s, %s" % [w.anzeige()[0], w.tempo_jetzt()])
		_haupt.menue()


## Ausgedachte Sterne: Sind sie jedes Mal gleich, vernuenftig verteilt und erreichbar? Dazu die Karte der Milchstrasse.
func _galaxie() -> void:
	print("Ganze Milchstrasse")
	var z := RandomNumberGenerator.new()
	z.seed = 4
	var arten := {}
	var rezepte := {}
	var zahl := 0
	var schlecht := PackedStringArray()
	for i in 1500:
		var w := z.randf() * TAU
		var id := Milchstrasse.stern_bei(Vector2(cos(w), sin(w)) * sqrt(z.randf()) * Milchstrasse.RAND)
		var s := Milchstrasse.zeile(id)
		var pl := Milchstrasse.planeten(id, s)
		arten[s[9]] = arten.get(s[9], 0) + 1
		zahl += pl.size()
		if not Milchstrasse.gueltig(id) or s != Milchstrasse.zeile(id) or pl.size() != Milchstrasse.anzahl(id, s[9]) or (s[0] as String).length() > 11:
			schlecht.append(id)
		var ae := 0.0
		for p: String in pl:
			var q: Array = pl[p]
			rezepte[q[8]] = rezepte.get(q[8], 0) + 1
			if q[2] <= ae or q[2] < float(s[6]) * 0.00465 * 3.0 or not is_finite(q[3]) or q[3] <= 0.0 or q[4] < 1000.0:
				schlecht.append(p)
			ae = q[2]
	_soll(schlecht.is_empty(), "1500 Sterne sind in Ordnung %s" % ", ".join(schlecht.slice(0, 5)))
	_soll(arten.size() == Milchstrasse.ARTEN.size() and rezepte.size() == Milchstrasse.WELTEN.size(), "Arten %s, Planeten %d: %s" % [arten, zahl, rezepte])
	_soll(Milchstrasse.in_bild(Vector3.ZERO).distance_to(Vector3(0, Milchstrasse.SONNE, 0)) < 1.0 and Milchstrasse.in_bild(Sterne.platz("sgra")).length() < 250.0, "Sonne und Mitte liegen richtig")
	_soll(Milchstrasse.arm(Vector2(0, Milchstrasse.SONNE))[0] == "Orionarm" and Milchstrasse.gegend(Vector2.ZERO).begins_with("Mitte"), "Die Sonne liegt im Orionarm")
	var o := Milchstrasse.in_himmel(Vector3(300, -20, 7))
	_soll(Milchstrasse.in_bild(o).distance_to(Vector3(300, -20, 7)) < 0.1, "Hin und zurueck gerechnet")
	for s: String in ["g_12_-300_0", "g_-200_100_0"]:
		var hin := Milchstrasse.drehung(Sterne.platz(s)) * Milchstrasse.KERN
		_soll(rad_to_deg(hin.angle_to(Sterne.platz("sgra") - Sterne.platz(s))) < 4.0, "%s: Die Mitte der Milchstrasse steht am Himmel richtig (%.1f Grad)" % [s, rad_to_deg(hin.angle_to(Sterne.platz("sgra") - Sterne.platz(s)))])
	_soll(Sterne.ort("g_9999_0_0").is_empty() and Sterne.ort("g_a_b_c").is_empty() and Sterne.ort("g_1_2_3_p99").is_empty(), "Unmoegliche Kennungen bleiben unbekannt")
	var f := _frei_neu("erde")
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 0.5)
	_soll(_frei_waehlen(f, "milchstrasse") and f._galaxie != null, "Karte der Milchstrasse geht auf")
	_soll(f._galaxie.ziel.begins_with("g_") or f._galaxie.ziel != "sonne", "zeigt zuerst auf %s" % f._galaxie.ziel)
	for i in 70:
		f.aktion(["hoch", "links"][i % 2])
	var ziel: String = f._galaxie.ziel
	_soll(Milchstrasse.ist(ziel), "Fadenkreuz auf %s: %s" % [ziel, " / ".join(PackedStringArray(f._galaxie._text))])
	f._ok_kurz()
	_soll(f._auswahl == null and w.phase == Erkundung.WENDE and w.ziel_id == ziel, "OK startet den Warp")
	var t := _frei_bis(f, func() -> bool: return w.platz == ziel and w.phase == Erkundung.FLUG, 20.0)
	_soll(w.platz == ziel and t < 16.0 and w.tempo_echt == 0.0, "Ankunft nach %.1f s, dort: %s" % [t, w.wahl().map(func(x: Array) -> String: return x[1])])
	# Von Stern zu Stern huepfen, bis genug Planeten besucht sind
	var besucht := 0
	for i in 12:
		if besucht >= 5:
			break
		_frei_waehlen(f, "warp:" + Milchstrasse.naechster(w.system.stern))
		_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 20.0)
		if w.system.ziele.is_empty():
			continue
		var id: String = w.system.ziele[i % w.system.ziele.size()]
		_frei_waehlen(f, "warp:" + id)
		_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 20.0)
		_frei_waehlen(f, "hinab:0")
		_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 15.0)
		_soll(w.platz == id and w.ebene == 0 and w.gelaende.visible, "%s (%s): am Boden" % [Sterne.ort(id)["name"], Sterne.ort(id)["art"]])
		_frei_waehlen(f, "hinauf")
		_frei_bis(f, func() -> bool: return w.ebene < 0 and w._wechsel < 0.0, 15.0)
		besucht += 1
		await get_tree().process_frame
	_frei_waehlen(f, "warp:aussen")
	t = _frei_bis(f, func() -> bool: return w.platz == "aussen" and w.phase == Erkundung.FLUG, 20.0)
	_frei_bis(f, func() -> bool: return false, 0.5)
	_soll(w.platz == "aussen" and w.anvisiert() == "sonne", "Blick von aussen nach %.1f s, %s" % [t, w.anzeige()])
	_haupt.menue()


## Mit eigenem Antrieb von einem Stern zum anderen: VON,NACH ...
func _sternflug(x: PackedStringArray, bilder: bool) -> void:
	print("Von Stern zu Stern ohne Warp")
	for n in range(0, x.size() - 1, 2):
		var f := _frei_neu(x[n])
		var w: Erkundung = f._erkunden
		var nach := x[n + 1]
		_frei_bis(f, func() -> bool: return false, 0.5)
		w.automatik = false
		w.gas_fest = 10
		if not w.fern:
			w.ort = w._hauptkoerper() + w._sternrichtung(nach) * (float(w._haupt()["radius"]) + 700.0)
		w.lage = Erkundung._blick(w._sternrichtung(nach)) * Basis(Vector3.UP, 0.02)
		w._kamera_lage = w.lage
		var t := 0.0
		var bild := 0
		var schnell := 0.0
		var alt := INF
		var hoch := 0
		var sprung := 0.0
		var vor := Vector3.ZERO
		while t < 200.0 and not (w.system.stern == nach and (w.am_stern or w.wo().distance_to(w._hauptkoerper()) < 9000.0)):
			f._process(1.0 / 60.0)
			t += 1.0 / 60.0
			schnell = maxf(schnell, w.tempo_echt / Sterne.LJ_KM)
			var d := w._lj_bis(nach) if w.system.stern != nach else w.entfernung(nach) / Sterne.LJ_KM
			hoch += 1 if d > alt * 1.001 + 0.004 else 0
			alt = d
			var ziel: Vector3 = w.lage.inverse() * (w._sternrichtung(nach) if w.system.stern != nach else w._nach(w._sternort(nach)).normalized())
			if vor != Vector3.ZERO:
				sprung = maxf(sprung, rad_to_deg(vor.angle_to(ziel)))
			vor = ziel
			if bilder and t > bild * 1.5:
				bild += 1
				await _foto("sf_%s_%s_%02d" % [x[n], nach, bild], false)
		_soll(w.system.stern == nach, "%s -> %s nach %.0f s, hoechstens %.1f Lichtjahre/s, %s %s" % [x[n], nach, t, schnell, w.anzeige(), w.tempo_jetzt()])
		_soll(hoch == 0 and sprung < 3.0 and w.lage.is_finite(), "Entfernung sinkt (%d-mal gestiegen), Ziel springt nicht (%.2f Grad)" % [hoch, sprung])
		_frei_bis(f, func() -> bool: return false, 10.0)
		if bilder:
			await _foto("sf_%s_%s_99" % [x[n], nach], false)
		# Liegt ein Planet genau im Weg, haelt das Schiff vor ihm an.
		_soll(w.system.stern == nach and w.tempo_echt < 200.0 and w.ort.is_finite(), "am Ziel: %s, %s" % [w.anzeige(), w.tempo_jetzt()])
		_haupt.menue()


## Zeigen die Pfeile am Bildrand in jeder Lage zu allem, was nicht im Bild ist, ohne sich zu verdecken?
func _pfeile(orte: PackedStringArray, bilder: bool) -> void:
	print("Pfeile am Bildrand")
	for id in orte:
		var f := _frei_neu(id)
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 8.0)
		var pf := w.wegweiser.pfeile
		var falsch := PackedStringArray()
		var eng := 0
		var viele := 0
		for ansicht in 2:
			Einstellungen.ansicht = ansicht
			for i in 12:
				_frei_zeigen(f, Vector3(sin(i * 2.4), sin(i * 1.7) * 0.6, cos(i * 2.4)).normalized())
				_frei_bis(f, func() -> bool: return false, 1.5)
				var blick: Basis = _haupt.stereo.global_basis
				var da := 0
				var kaesten: Array[Rect2] = []
				for z in w._pfeil_ziele:
					var name_: String = w.koerper[z[1]]["name"] if z[0] == "k" else Erkundung.orts_werte(z[1])["name"]
					var hin: Vector3 = ((w.koerper[z[1]]["ort"] as Vector3) - w.wo()).normalized() if z[0] == "k" else w._richtung_zu(z[1])
					var v: Vector3 = blick.inverse() * hin
					var s: Array = pf._stand.get(name_, [Vector2.ZERO, 0.0])
					var mitten := v.z < -0.05 and absf(v.x / v.z) < 1.6 * 0.4663 and -v.y / v.z < 0.9 * 0.4663 and -v.y / v.z > -0.9 * 0.4663
					if mitten and s[1] > 0.0:
						falsch.append("%s ist im Bild und hat einen Pfeil" % name_)
					elif s[1] > 0.0:
						da += 1
						if (s[0] as Vector2).dot(Vector2(v.x, v.y)) < -0.3 * Vector2(v.x, v.y).length():
							falsch.append("%s: Pfeil am falschen Rand %s %s" % [name_, s[0], v])
					elif v.z > 0.1:
						falsch.append("%s liegt hinten und hat keinen Pfeil" % name_)
				for k in Randpfeile.ANZAHL:
					if pf._pfeile.get_instance_color(k).a > 0.0:
						var o: Vector3 = blick.inverse() * (pf.basis * pf._namen.get_instance_transform(k).origin) / Randpfeile.WEIT / Randpfeile.TAN
						kaesten.append(Rect2(o.x - 0.05, o.y - 0.022, 0.10, 0.044))
						if absf(o.x) > 1.75 or absf(o.y) > 0.97:
							falsch.append("Name ausserhalb: %s" % o)
				for a in kaesten.size():
					for b in a:
						if kaesten[a].intersects(kaesten[b]):
							eng += 1
							print("  eng: Ansicht %d, Blick %d: %s %s" % [ansicht, i, kaesten[a].get_center(), kaesten[b].get_center()])
				viele = maxi(viele, da)
				if bilder and i in [1, 4]:
					await _foto("pf_%s_%d_%d" % [id, ansicht, i], false)
		Einstellungen.ansicht = 0
		_soll(falsch.is_empty() and eng == 0 and viele >= 3, "%s: bis zu %d Pfeile, %d verdeckt %s" % [id, viele, eng, falsch.slice(0, 4)])
		f._knopf("y")
		_frei_bis(f, func() -> bool: return false, 0.1)
		_soll(not Einstellungen.pfeile and not pf.visible and Einstellungen.ansicht == 0, "Y blendet die Pfeile aus")
		f._knopf("y")
		_frei_bis(f, func() -> bool: return false, 0.1)
		_soll(Einstellungen.pfeile and pf.visible, "Y blendet sie wieder ein")
		_haupt.menue()


## Nimmt die Bilder fuer die Zielliste auf (werkzeuge/zielbilder.sh). teil: jedes wievielte Bild dieser Lauf macht.
func _zielbilder(teil: int, von: int) -> void:
	Einstellungen.ansicht = 1
	var alle := Zielbild.alle()
	var boden := {}
	for id: String in Erkundung.ORTE:
		for i in (Erkundung.ORTE[id]["koerper"] as Array).size():
			var ebenen: Array = Erkundung.ORTE[id]["koerper"][i][3]
			for e in ebenen.size():
				if not boden.has(ebenen[e]):
					boden[ebenen[e]] = [id, i, e]
	for nr in range(teil, alle.size(), von):
		var n := alle[nr]
		print("ZIELBILD %d %s" % [nr, n])
		var ort := n
		if n.begins_with("boden_"):
			ort = boden[n.trim_prefix("boden_")][0]
		elif n.begins_with("art_") or n.begins_with("welt_"):
			ort = _beispiel(n)
		elif n in ["milchstrasse", "schiff"]:
			ort = "erde"
		if n == "milchstrasse":
			continue # Das ist ein Ausschnitt aus der Karte (zielbilder_packen.py).
		var f := _frei_neu(ort)
		var w: Erkundung = f._erkunden
		if n == "schiff":
			Einstellungen.ansicht = 0
		_frei_bis(f, func() -> bool: return false, 7.0)
		if Sonnensystem.KOMETEN.has(ort): # mit Schweif
			_frei_waehlen(f, "sonnennaehe")
			_frei_bis(f, func() -> bool: return w._wechsel < 0.0 and w._seit_ankunft > 1.0, 8.0)
		if n.begins_with("boden_"):
			var b: Array = boden[n.trim_prefix("boden_")]
			_frei_waehlen(f, "hinab:%d" % b[1])
			_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 20.0)
			if b[2] > 0:
				_frei_waehlen(f, "tiefer")
				_frei_bis(f, func() -> bool: return w.ebene == b[2] and w._wechsel < 0.0, 20.0)
			_soll(w.ebene == b[2], n)
			_frei_bis(f, func() -> bool: return false, 1.5)
		elif not n in ["schiff", "enceladus"] and Sterne.wunder(ort) == "":
			# Von der Sonnenseite, ein wenig schraeg, damit die Kugel rund wirkt
			var k: Vector3 = w.koerper[0]["ort"]
			var her := (w.himmel.sonne * 0.9 + w.himmel.sonne.cross(Vector3.UP).normalized() * 0.75 + Vector3.UP * (0.30 if ort != "saturn" else 0.42)).normalized()
			if Sonnensystem.KOMETEN.has(ort):
				her = (w.himmel.sonne.cross(Vector3.UP).normalized() + w.himmel.sonne * 0.55 + Vector3.UP * 0.25).normalized()
			if Sterne.ist_stern(ort):
				her = -(k - w.ort).normalized()
			var gross: float = w.koerper[0]["radius"] if not Sterne.ist_stern(ort) else Sterne.himmel("s_" + ort)["radius"]
			w.ort = k + her * (gross / sin(deg_to_rad(11.5 if ort == "saturn" else 20.0)))
			if Sonnensystem.KOMETEN.has(ort):
				w.ort = k + her * 1500.0
				k += w.himmel.sonne * -330.0
				her = (w.ort - k).normalized()
			w.lage = Erkundung._blick(-her)
			w._kamera_lage = w.lage
		else:
			if ort == "sgra":
				w.ort = w.ort.lerp(w.koerper[0]["ort"], 0.42)
			w.lage = Erkundung._blick(((w.koerper[0]["ort"] as Vector3) - w.ort).normalized()) if n != "schiff" else w.lage
			w._kamera_lage = w.lage
		w._darstellen(0.0)
		w.wegweiser.visible = false
		w._kreuz.visible = false
		f._hud.visible = false
		_haupt.stereo.stufe = 4
		_haupt.stereo.ui_neu(3)
		RenderingServer.render_loop_enabled = true
		await _bilder(5)
		await RenderingServer.frame_post_draw
		var bild := get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		_zielbild_sichern(bild, n)
		Einstellungen.ansicht = 1
		_haupt.menue()
	Einstellungen.ansicht = 0


func _zielbild_sichern(b: Image, n: String) -> void:
	b.convert(Image.FORMAT_RGB8)
	b.resize(768, 432, Image.INTERPOLATE_LANCZOS)
	b.save_png("%s/%s.png" % [_ordner, n])


## Ein ausgedachter Stern dieser Art oder ein Planet dieser Sorte
func _beispiel(n: String) -> String:
	var z := RandomNumberGenerator.new()
	z.seed = 11
	while true:
		var s := Milchstrasse.stern_bei(Vector2(z.randf_range(-40000, 40000), z.randf_range(-40000, 40000)))
		if n == "art_" + str(Milchstrasse.zeile(s)[9]):
			return s
		if n.begins_with("welt_"):
			for p: String in Sterne.planeten(s):
				if n == "welt_" + str(Sterne.planeten(s)[p][8]):
					return p
	return ""


## Hat jedes Ziel Bild und Angaben, passen die Texte, und fliegt das Schiff erst nach OK los?
func _zielliste(orte: PackedStringArray, bilder: bool) -> void:
	print("Zielliste")
	var fehlt := PackedStringArray()
	for n in Zielbild.alle():
		if not ResourceLoader.exists(Zielbild.pfad(n)):
			fehlt.append(n)
	_soll(fehlt.is_empty() and Vector2((load("res://grafik/ziele.webp") as Texture2D).get_size()) == Vector2(Zielbild.SPALTEN, ceili(Zielbild.alle().size() / float(Zielbild.SPALTEN))) * Zielbild.KLEIN, "%d Bilder, es fehlen: %s" % [Zielbild.alle().size(), fehlt])
	var schrift := ThemeDB.fallback_font
	for z: String in orte:
		Eingabe.controller = z.ends_with("!") # Mit Controller steht statt der Sternkarten die Pause im Menue.
		var ort := z.trim_suffix("!").get_slice("+", 0)
		var f := _frei_neu(ort)
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 7.0)
		if z.contains("+"): # Vom Boden aus
			_frei_waehlen(f, "hinab:0")
			_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 20.0)
		f._auswahl_an()
		var l: Zielliste = f._liste
		var schlecht := PackedStringArray()
		var schiffe := 0
		for i in l.eintraege.size():
			f._auswahl_nr = i
			f._auswahl_zeichnen()
			var e := l.eintraege[i]
			schiffe += 1 if e["bild"] == "schiff" else 0
			var zeilen := 0.0
			for a in Zielliste.angaben_plaetze(schrift, e["angaben"]):
				zeilen = maxf(zeilen, a[2].y)
			for x: Array in [["Angaben", zeilen, 80.0], ["Kachel", schrift.get_string_size(e["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, (e["platz"] as Rect2).size.x - 24.0], ["art", schrift.get_string_size(e["art"], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x, 850.0],
				["name", schrift.get_string_size(e["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x, 850.0], ["text", schrift.get_multiline_string_size(e["text"], HORIZONTAL_ALIGNMENT_LEFT, 850, 30).y, 130.0],
				["Unterkante", (e["platz"] as Rect2).end.y, 990.0], ["Hoehe", 50.0, (e["platz"] as Rect2).size.y]]:
				if x[1] > x[2]:
					schlecht.append("%s: %s zu lang (%d)" % [e["name"], x[0], x[1]])
			if bilder and i in [0, 1, 2, l.eintraege.size() - 3]:
				for k in 60:
					if l.bild.nachsehen() or l.bild.fertig():
						break
					OS.delay_msec(10)
				_anzeige_neu(f)
				await _foto("zl_%s_%02d" % [z.replace("+", "_").replace("!", "_c"), i], false)
		# Mit dem Steuerkreuz kommt man von jeder Kachel zu jeder anderen, hoch und runter wechseln immer die Reihe.
		var erreicht := {0: 0}
		var offen := [0]
		while not offen.is_empty():
			var i: int = offen.pop_front()
			for n in Eingabe.RICHTUNGEN:
				var k := l.nachbar(i, n)
				if not erreicht.has(k):
					erreicht[k] = erreicht[i] + 1
					offen.append(k)
		if erreicht.size() != l.eintraege.size() or erreicht.values().max() > 6:
			schlecht.append("Wege: %s" % erreicht)
		_soll(schlecht.is_empty() and schiffe <= 2 and w.phase == Erkundung.FLUG, "%s: %d Eintraege, %d ohne eigenes Bild %s" % [z, l.eintraege.size(), schiffe, schlecht])
		f.aktion("zurueck")
		_soll(f._auswahl == null and f._liste == null and w.phase == Erkundung.FLUG, "Zurueck schliesst die Liste, das Schiff bleibt")
		if bilder and not z.contains("+"):
			for karte: String in ["sterne", "milchstrasse"]:
				w.waehlen(karte)
				f._auswahl_an()
				if karte == "milchstrasse":
					for k in 14:
						f.aktion("hoch")
				for k in 60:
					f._process(0.0)
					OS.delay_msec(5)
				if f._auswahl != null:
					_anzeige_neu(f)
					await _foto("zl_%s_%s" % [z.replace("!", "_c"), karte], false)
				f._auswahl_aus()
		Eingabe.controller = false
		_haupt.menue()


func _anzeige_neu(f: Seite) -> void:
	f._streifen_melden()
	_haupt.stereo.ui_neu(3)


## Wie lange der Spielteil im freien Flug je Bild rechnet, ohne das Zeichnen. Zum Vergleich zweier Fassungen auf demselben Rechner.
func _rechenzeit(ort: String) -> void:
	var f := _frei_neu(ort)
	_frei_bis(f, func() -> bool: return false, 8.0)
	f._erkunden.gas_fest = 4
	for an: bool in [true, false]:
		Einstellungen.pfeile = an
		var zeiten: Array[float] = []
		for i in 1500:
			f._erkunden.eingabe = Vector2(sin(i * 0.01), cos(i * 0.013))
			var von := Time.get_ticks_usec()
			f._process(1.0 / 60.0)
			zeiten.append((Time.get_ticks_usec() - von) / 1000.0)
		zeiten.sort()
		print("RECHENZEIT %s, Pfeile %s: ueblich %.3f ms, langsamstes Hundertstel %.3f ms" % [ort, "an" if an else "aus", zeiten[750], zeiten[1485]])
	Einstellungen.pfeile = true
	_haupt.menue()


## Umsehen mit der Brille: Stimmen Richtung und Mitte? Mit erfundenen Werten, denn eine Brille gibt es hier nicht.
func _brille() -> void:
	print("Umsehen mit der Brille")
	var angemeldet := [1]
	var kopf := func(gier: float, nick: float, roll: float, nr: int) -> void:
		var q := Basis.from_euler(Vector3(deg_to_rad(nick), deg_to_rad(gier), deg_to_rad(roll))).get_rotation_quaternion()
		Geraet.probe_brille = PackedFloat32Array([Brille.VERBUNDEN, nr, q.w, q.x, q.y, q.z, angemeldet[0]])
	var f := _frei_neu("erde")
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 2.0)
	var nr := [0]
	# Kopf halten: Die Werte kommen laufend neu, sonst gilt die Brille als weg.
	var halten := func(gier: float, nick: float, roll: float) -> Basis:
		for i in 12:
			nr[0] += 1
			kopf.call(gier, nick, roll, nr[0])
			OS.delay_msec(60)
			f._process(1.0 / 60.0)
		return w.lage.inverse() * (_haupt.stereo.global_basis as Basis)
	Einstellungen.ansicht = 1
	var ohne: Basis = halten.call(140.0, 0.0, 0.0)
	_soll(ohne.is_equal_approx(w.lage.inverse() * _haupt.stereo.global_basis) and (-ohne.z).z < -0.99, "Ausgeschaltet bleibt der Blick vorn")
	Einstellungen.umsehen = true
	Brille.abgleichen()
	var b: Basis = halten.call(140.0, 0.0, 0.0)
	_soll((-b.z).z < -0.99, "Wohin der Kopf am Anfang schaut, ist vorn (%s)" % -b.z)
	b = halten.call(140.0 + 50.0, 0.0, 0.0)
	_soll((-b.z).x < -0.7 and absf((-b.z).y) < 0.1, "Kopf nach links: Blick nach links (%s)" % -b.z)
	await _foto("brille_links", false)
	b = halten.call(140.0, 40.0, 0.0)
	_soll((-b.z).y > 0.55 and absf((-b.z).x) < 0.1, "Kopf hoch: Blick nach oben (%s)" % -b.z)
	b = halten.call(140.0, 0.0, 25.0)
	_soll(b.x.y > 0.35 and (-b.z).z < -0.99, "Kopf geneigt: Bild geneigt (%s)" % b.x)
	halten.call(140.0 + 80.0, 20.0, 15.0)
	Eingabe.letzte_taste = 97
	f.aktion("zurueck")
	b = halten.call(140.0 + 80.0, 20.0, 15.0)
	_soll(f._pause == null and b.is_equal_approx(Basis.IDENTITY), "B stellt ganz geradeaus: links/rechts, oben/unten, Neigung (%s)" % -b.z)
	b = halten.call(140.0 + 110.0, 20.0, 15.0)
	_soll((-b.z).x < -0.4, "Danach folgt der Blick dem Kopf weiter (%s)" % -b.z)
	f._knopf("x")
	b = halten.call(140.0 + 110.0, 20.0, 15.0)
	_soll(not Einstellungen.umsehen and b.is_equal_approx(Basis.IDENTITY), "X schaltet das Umsehen aus, der Blick geht nach vorn (%s)" % -b.z)
	await _foto("brille_aus", false)
	f._knopf("x")
	b = halten.call(140.0 + 110.0, 20.0, 15.0)
	_soll(Einstellungen.umsehen and b.is_equal_approx(Basis.IDENTITY), "X schaltet es ein, dabei ist vorn, wohin der Kopf gerade schaut")
	b = halten.call(140.0 + 70.0, 20.0, 15.0)
	_soll((-b.z).x > 0.5, "Nach dem Einschalten folgt der Blick dem Kopf (%s)" % -b.z)
	Eingabe.letzte_taste = 4
	for i in 30: # Keine neuen Werte mehr: Brille abgezogen
		OS.delay_msec(50)
		f._process(1.0 / 60.0)
	b = w.lage.inverse() * _haupt.stereo.global_basis
	_soll((-b.z).z < -0.99, "Brille weg: Blick wieder vorn (%s)" % -b.z)
	OS.delay_msec(1500)
	b = halten.call(140.0 + 70.0, 20.0, 15.0)
	_soll((-b.z).x > 0.5, "Langer Haenger: vorn bleibt, wo es war (%s)" % -b.z)
	angemeldet[0] = 2
	b = halten.call(20.0, -10.0, 0.0)
	_soll(b.is_equal_approx(Basis.IDENTITY), "Brille neu angemeldet: vorn ist neu gestellt (%s)" % -b.z)
	_frei_waehlen(f, "warp:mars")
	_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG and w.platz == "mars", 30.0)
	b = halten.call(20.0 - 60.0, -10.0, 0.0)
	_soll(w.platz == "mars" and (-b.z).x > 0.8, "Nach dem Warp folgt der Blick weiter dem Kopf (%s)" % -b.z)
	Geraet.probe_brille[0] = 5
	_frei_bis(f, func() -> bool: return false, 3.5)
	_soll(f._nachricht.text == "Umsehen: gestört", "Ausfall der Brille steht kurz da (%s)" % f._nachricht.text)
	await _foto("brille_gestoert", false)
	b = halten.call(20.0 - 60.0, -10.0, 0.0)
	_frei_bis(f, func() -> bool: return false, 2.5)
	_soll(f._brille_gemeldet == false, "Danach ist die Brille wieder da")
	_haupt.optionen()
	await get_tree().process_frame
	for i in Brille.STATUS.size():
		Geraet.probe_brille = PackedFloat32Array([i, 0, 1, 0, 0, 0, 1])
		_haupt.seite._zeichnen()
		await get_tree().process_frame
		var lang: Array = _haupt.seite._werte.filter(func(l: Label) -> bool: return l.get_line_count() > 1).map(func(l: Label) -> String: return l.text)
		_soll(lang.is_empty(), "Einstellungen einzeilig bei: %s %s" % [Brille.STATUS[i], lang])
	await _foto("brille_optionen", false)
	_haupt.seite._controller_auf()
	await _foto("brille_steuerung", false)
	Einstellungen.umsehen = false
	Einstellungen.ansicht = 0
	Geraet.probe_brille = PackedFloat32Array()
	_haupt.menue()


func _ansichten(schiffe: PackedStringArray) -> void:
	for s in schiffe:
		Spielstand.daten()["schiff"] = s
		var f := _frei_neu("erde")
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 1.0)
		for i in 2:
			_soll(Einstellungen.ansicht == i and w._schiff.visible == (i == 0), "%s: %s" % [s, Einstellungen.ANSICHTEN[i]])
			await _foto("an_%s_%d" % [s, i], false)
			f._knopf("lb")
			_frei_bis(f, func() -> bool: return false, 0.1)
		_soll(Einstellungen.ansicht == 0, "wieder von vorn")
		var hin: Vector3 = w.himmel.sonne
		for x: Array in [["links", 1.0], ["rechts", -1.0], ["hinten", PI]]:
			_frei_zeigen(f, hin.rotated(w.lage.y.normalized(), -x[1]))
			await _foto("an_%s_%s" % [s, x[0]], false)
		if s == schiffe[0]:
			Einstellungen.stereo = true
			_haupt.stereo.anwenden()
			_frei_bis(f, func() -> bool: return false, 0.2)
			await _foto("an_%s_3d" % s, true)
			Einstellungen.stereo = false
			_haupt.stereo.anwenden()
			Einstellungen.ansicht = 1
			_frei_waehlen(f, "warp:mond")
			_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 20.0)
			_frei_waehlen(f, "hinab:0")
			_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 15.0)
			_frei_waehlen(f, "landen")
			_frei_bis(f, func() -> bool: return w.phase == Erkundung.GELANDET, 20.0)
			_frei_bis(f, func() -> bool: return false, 2.0)
			_soll(not w._schiff.visible, "Freier Blick auch am Boden")
			await _foto("an_%s_gelandet" % s, false)
		Einstellungen.ansicht = 0
		_haupt.menue()
	Spielstand.daten()["schiff"] = "pionier"


## Langsam auf die Sonne zu und wieder weg: Sie muss die ganze Zeit zu sehen sein, mit Fotos bei diesen Abstaenden (Mio. km)
func _sonnennah(fotos: bool) -> void:
	print("Anflug auf die Sonne")
	var f := _frei_neu("erde")
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 0.3)
	w._fern_beginnen()
	for weg: Array in [[0.55, 0.30, 1.0], [-0.80, 0.15, 1.0]]:
		for mio: float in [60.0, 40.0, 30.0, 26.0, 24.0, 23.0, 22.0, 21.0, 20.0, 19.0, 18.0, 16.0, 12.0, 8.0, 12.0, 18.0, 20.0, 21.0, 22.0, 24.0, 30.0, 40.0]:
			var r := Vector3(weg[0], weg[2], weg[1]).normalized() * mio * 1e6
			w._p = PackedFloat64Array([r.x, r.y, r.z])
			_frei_bis(f, func() -> bool: return false, 0.1)
			_frei_zeigen(f, w._nach(w._sternort("sonne")).normalized())
			_frei_bis(f, func() -> bool: return false, 0.1)
			_soll(w._koerper_an and w.platz == "sonne" or w.himmel.sonnenfleck.visible, "Die Sonne ist zu sehen")
			print("  %.0f Mio. km: %s Kugel %s Fleck %s w %.4f kern %.4f" % [mio, w.platz, w._koerper_an, w.himmel.sonnenfleck.visible, w._scheinbar(), w.wegweiser.sonne_w])
			if fotos:
				await _foto("sonne_%02d_%d" % [_nr, mio], false)
				_nr += 1
		_nr = 50
	_haupt.menue()
	# Dasselbe bei anderen Sternen, beim Schwarzen Loch und bei den Nebeln. w: halber Winkel, unter dem sie erscheinen
	for s: String in ["sgra", "proxima", "rigel", "orion", "ring"]:
		f = _frei_neu(s)
		w = f._erkunden
		_frei_bis(f, func() -> bool: return false, 0.3)
		w._fern_beginnen()
		var gut := true
		_nr = 0
		for winkel: float in [0.2, 0.1, 0.05, 0.035, 0.03, 0.025, 0.021, 0.019, 0.015, 0.01, 0.005, 0.002, 0.001, 0.005, 0.019, 0.021, 0.05]:
			var r := Vector3(0.55, 1.0, 0.3).normalized() * w._radius_km(s) / winkel
			w._p = PackedFloat64Array([r.x, r.y, r.z])
			_frei_bis(f, func() -> bool: return false, 0.05)
			_frei_zeigen(f, w._nach(w._sternort(s)).normalized())
			var da := w._koerper_an and w.platz == s or w.himmel.sonnenfleck.visible and w.system.stern == s
			gut = gut and da
			if not da:
				print("  %s fehlt bei %s (Winkel %.3f)" % [s, w.anzeige(), winkel])
			if fotos and _nr < 13:
				await _foto("%s_%02d" % [s, _nr], false)
			_nr += 1
		_soll(gut, "%s ist aus jeder Entfernung zu sehen" % s)
		_haupt.menue()


var _nr := 0


## Bildschirm "Umlaufbahnen". fotos: Orte, von denen es Bilder geben soll ("jupiter", "sonne", "erde+" = zweiter Druck auf die Taste)
## Auf den Boden nr des Koerpers i hinab
func _hinunter(f: Seite, i := 0, tiefe := 0) -> void:
	var w: Erkundung = f._erkunden
	w._hinab(i, 0)
	_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 8.0)
	if tiefe > 0:
		w._hinab(i, tiefe)
		_frei_bis(f, func() -> bool: return w.ebene == tiefe and w._wechsel < 0.0, 8.0)


## fotos: ORT[.KOERPER[.TIEFE]][@WINKEL;WINKEL...], ohne Winkel ein ganzer Tag
func _tageszeiten(fotos: PackedStringArray) -> void:
	print("Tageszeiten")
	for o in fotos:
		var t := o.get_slice("@", 0).split(".")
		var f := _frei_neu(t[0])
		_frei_bis(f, func() -> bool: return false, 0.3)
		_hinunter(f, int(t[1]) if t.size() > 1 else 0, int(t[2]) if t.size() > 2 else 0)
		var w: Erkundung = f._erkunden
		var winkel := o.get_slice("@", 1).split(";") if o.contains("@") else PackedStringArray(["-30", "-9", "-3", "2", "8", "8+", "25", "90", "165+", "174", "180", "187"])
		for x in winkel:
			if x in ["auf", "unter", "landen", "liste"]: # So, wie man es im Spiel macht
				Eingabe.controller = true
				if x == "landen":
					w._landung_beginnen()
					_frei_bis(f, func() -> bool: return w.phase == Erkundung.GELANDET, 20.0)
					continue
				if x == "liste":
					f._auswahl_an()
					_frei_bis(f, func() -> bool: return false, 0.2)
				else:
					w.waehlen("sonnenaufgang" if x == "auf" else "sonnenuntergang")
					_frei_bis(f, func() -> bool: return w._wechsel < 0.0, 4.0)
					_frei_bis(f, func() -> bool: return false, 6.0)
				await _foto("tag_%s_%s%d" % [o.get_slice("@", 0).replace(".", "-"), x, _nr], false)
				_nr += 1
				f._auswahl_aus()
				Eingabe.controller = false
				continue
			var g := deg_to_rad(float(x))
			w._stand = g
			var hin := w.tageszeit.richtung(clampf(g, 0.0, PI))
			w._versetzen(w.ort, atan2(-hin.x, -hin.z) + (0.16 if not x.ends_with("+") else 2.6), -0.10)
			_frei_bis(f, func() -> bool: return false, 0.05)
			await _foto("tag_%s_%02d" % [o.get_slice("@", 0).replace(".", "-"), _nr], false)
			_nr += 1
		_haupt.menue()
	_nr = 0
	if not fotos.is_empty():
		return
	# Jeder Boden im Sonnensystem hat einen Tag, und die Sonne steht unten so hoch, wie man es von oben gesehen hat.
	var lang := PackedStringArray()
	for o: String in Erkundung.ORTE:
		var liste: Array = Erkundung.ORTE[o]["koerper"]
		if o == "sonne" or (liste[0][3] as Array).is_empty():
			continue
		var f := _frei_neu(o)
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 0.1)
		for i in liste.size():
			if (liste[i][3] as Array).is_empty() or i > 0 and o in ["erde"]:
				continue
			for seite: float in [0.35, 2.4]: # einmal auf der hellen, einmal auf der dunklen Seite
				var k := w.koerper[i]
				var s := w.himmel.sonne
				var ab := s.rotated(s.cross(Vector3(0.3, 1.0, 0.2)).normalized(), seite)
				w._versetzen((k["ort"] as Vector3) + ab * (float(k["radius"]) + 200.0), 0.0, 0.0)
				_hinunter(f, i)
				var gut := w.ebene == 0 and w.tageszeit != null
				if gut:
					gut = (w.tageszeit.sonne.y > 0.3) == (seite < 1.0) and (w.tageszeit.sonne.y < 0.0) == (seite > 1.0) and (w._sonnentag() != 0.0)
					if seite < 1.0:
						lang.append("%s %.1f" % [k["name"], w._sonnentag()])
				if not gut:
					_soll(false, "%s, %s: unten %s" % [o, k["name"], w.tageszeit.worte() if w.tageszeit != null else "nicht angekommen"])
				w._hinauf()
				_frei_bis(f, func() -> bool: return w._wechsel < 0.0, 3.0)
				# Nach kurzer Zeit kommt man fast dort wieder heraus, wo man hineingeflogen ist.
				if w._ab.angle_to(ab) > 0.25 and not Sonnensystem.KOMETEN.has(o):
					_soll(false, "%s, %s: kommt %.0f Grad daneben heraus" % [o, k["name"], rad_to_deg(w._ab.angle_to(ab))])
		_haupt.menue()
	_soll(lang.size() >= 30, "%d Boeden, Stunden je Tag: %s" % [lang.size(), ", ".join(lang)])
	# Uhr und Sonne laufen zusammen, auf dem Mond ab 2x so schnell wie auf der Erde.
	for o: String in ["erde", "mond"]:
		var f := _frei_neu(o)
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 0.2)
		_hinunter(f)
		w._stand = 1.0
		for stufe: int in [1, 6]:
			w.zeitstufe = stufe
			_frei_bis(f, func() -> bool: return false, 2.0)
			var vorher := [w._stand, w._uhr]
			_frei_bis(f, func() -> bool: return false, 2.0)
			var grad: float = rad_to_deg(w._stand - vorher[0]) / 2.0
			var soll := 0.6 * Erkundung.ZEITSTUFEN[stufe] * (24.0 / 708.7 if o == "mond" and stufe == 1 else 1.0)
			_soll(absf(grad / soll - 1.0) < 0.05 and absf((w._uhr - vorher[1]) * 24.0 / absf(w._sonnentag()) * 180.0 / grad - 1.0) < 0.05, "%s bei %dx: die Sonne wandert %.2f Grad je Sekunde" % [o, Erkundung.ZEITSTUFEN[stufe], grad])
		# Sonnenaufgang und Sonnenuntergang im Menue, im Flug und gelandet
		for gelandet: bool in [false, true]:
			if gelandet:
				w._landung_beginnen()
				_frei_bis(f, func() -> bool: return w.phase == Erkundung.GELANDET, 20.0)
				_soll(w.phase == Erkundung.GELANDET and w.zeit_frei(), "%s: gelandet, die Zeit laesst sich stellen" % o)
			for auf: bool in [true, false]:
				var n := "sonnenaufgang" if auf else "sonnenuntergang"
				_soll(w.wahl().any(func(x: Array) -> bool: return x[0] == n), "%s: %s steht im Menue" % [o, n])
				var uhr := w._uhr
				w.waehlen(n)
				_frei_bis(f, func() -> bool: return w._wechsel < 0.0, 4.0)
				var start := w.tageszeit.sonne.y
				_frei_bis(f, func() -> bool: return false, 14.0)
				var ende := w.tageszeit.sonne.y
				var b := _haupt.stereo.global_basis
				var vorn := Vector3(-b.z.x, 0, -b.z.z).normalized().dot(Vector3(w.tageszeit.sonne.x, 0, w.tageszeit.sonne.z).normalized())
				_soll((start < 0.0 and ende > 0.05 if auf else start > 0.0 and ende < 0.0) and vorn > 0.8 and w._uhr > uhr, "%s %s: Sonne von %.2f nach %.2f, im Blick (%.2f), %s" % [o, n, start, ende, vorn, w.zeit_worte()])
		_haupt.menue()
	# Das Licht wird in jedem Bild neu gestellt, das muss schnell gehen.
	var fm := _frei_neu("mars")
	_frei_bis(fm, func() -> bool: return false, 0.2)
	_hinunter(fm)
	var t0 := Time.get_ticks_usec()
	for i in 1000:
		fm._erkunden.tageszeit.stellen(i * 0.006, 200.0)
	var ms := (Time.get_ticks_usec() - t0) / 1e6
	_soll(ms < 0.3, "Licht stellen kostet %.3f ms je Bild" % ms)
	_haupt.menue()
	# Wo ein Planet seinem Stern immer dieselbe Seite zeigt, bleibt die Sonne stehen.
	var f := _frei_neu("barnard_d")
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 0.2)
	_hinunter(f)
	var stand := w._stand
	w.zeitstufe = 11
	_frei_bis(f, func() -> bool: return false, 2.0)
	_soll(w._sonnentag() == 0.0 and w._stand == stand and not w.wahl().any(func(x: Array) -> bool: return x[0] == "sonnenaufgang"), "Barnard d: die Sonne steht still")
	_haupt.menue()


func _umlaufkarte(fotos: PackedStringArray) -> void:
	print("Umlaufbahnen")
	for o in fotos:
		Eingabe.controller = o.ends_with("!") # mit Controller, von oben, naeher heran und in 3D
		Einstellungen.stereo = Eingabe.controller
		_haupt.stereo.anwenden()
		var f := _frei_neu(o.trim_suffix("!").trim_suffix("+"))
		_frei_bis(f, func() -> bool: return false, 0.5)
		f._knopf("ansicht")
		if o.contains("+"):
			f._knopf("ansicht")
		if f._umlauf == null:
			print("  FEHLER %s: geht nicht auf" % o)
			continue
		_frei_bis(f, func() -> bool: return false, 2.0)
		if Eingabe.controller:
			f._umlauf.hoehe = deg_to_rad(62.0)
			f._umlauf.zoom = 2.5
			f._umlauf._blicken()
			_frei_bis(f, func() -> bool: return false, 0.1)
		await _foto("umlauf_" + o.replace("+", "_2").replace("!", "_c"), Einstellungen.stereo)
		_haupt.menue()
	Eingabe.controller = false
	if not fotos.is_empty():
		return
	# Nur wo etwas kreist, geht der Bildschirm auf. Beim Planeten kommen erst seine Monde, dann alle Planeten.
	for p: Array in [["erde", "monde stern"], ["enceladus", "monde stern"], ["merkur", "stern"], ["sonne", "stern"], ["halley", "stern"], ["barnard", "stern"], ["sgra", "stern"], ["orion", ""], ["aussen", ""]]:
		var f := _frei_neu(p[0])
		_frei_bis(f, func() -> bool: return false, 0.3)
		var folge := PackedStringArray()
		for i in 4:
			f._knopf("ansicht")
			if f._umlauf == null:
				break
			folge.append(f._umlauf.ansicht)
			_soll(not _haupt.stereo.szene_an, "%s: das Weltall ruht solange" % p[0]) if i == 0 else null
			_frei_bis(f, func() -> bool: return false, 0.2)
		_soll(" ".join(folge) == p[1] and f._auswahl == null and _haupt.stereo.szene_an, "%s: %s" % [p[0], folge])
		_haupt.menue()
	var f := _frei_neu("jupiter")
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 0.3)
	f._knopf("ansicht")
	var u: Umlaufkarte = f._umlauf
	# Nach genau einem Umlauf steht jeder Mond wieder am selben Platz, auf halbem Weg gegenueber.
	for z in u.ziele:
		var v := u._echt(z, u.tag)
		_soll(v.angle_to(u._echt(z, u.tag + z["tage"])) < 0.02 and v.angle_to(u._echt(z, u.tag + z["tage"] * 0.5)) > 3.10 and absf(v.length() - z["abstand"]) < 0.01, "%s kreist richtig" % z["name"])
	var uhr := w._uhr
	var stand := u.tag
	u.stufe = 9 # 1 Tag je Sekunde
	_frei_bis(f, func() -> bool: return false, 1.0)
	_soll(absf(u.tag - stand - 1.0) < 0.03 and w._uhr - uhr < 0.01, "1 Sekunde = 1 Tag (%.2f), die Uhr des Flugs laeuft normal weiter" % (u.tag - stand))
	for n: String in ["hoch", "hoch", "hoch", "hoch", "hoch", "hoch", "hoch", "hoch"]:
		f.aktion(n)
	_soll(u.stufe == u.hoechste, "schneller als %s geht es nicht" % Umlaufkarte.STUFENNAMEN[u.hoechste])
	for i in 30:
		f.aktion("runter")
	_soll(u.stufe == 0, "langsamer als Echtzeit auch nicht")
	while u.ziele[u.gewaehlt]["name"] != "Europa":
		f.aktion("rechts")
	f._ok_kurz()
	_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 15.0)
	_soll(w.ebene == 0 and w.koerper[w.unter]["name"] == "Europa" and _haupt.stereo.szene_an, "OK auf Europa fliegt dort hinab")
	_haupt.menue()
	f = _frei_neu("sonne")
	w = f._erkunden
	_frei_bis(f, func() -> bool: return false, 0.3)
	f._knopf("ansicht")
	u = f._umlauf
	for z in u.ziele:
		var l: PackedVector3Array = z["linie"]
		var v := u._in_karte(u._echt(z, u.tag + z["tage"] * 0.37))
		var nah := INF
		for i in l.size():
			nah = minf(nah, Geometry3D.get_closest_point_to_segment(v, l[i], l[(i + 1) % l.size()]).distance_to(v))
		_soll(nah < 0.006, "%s bleibt auf seiner Bahn (%.4f)" % [z["name"], nah])
	u.stufe = 15
	var t0 := Time.get_ticks_usec()
	for i in 200:
		u.bewegen(1.0 / 60.0)
	print("  Rechenzeit je Bild: %.2f ms" % ((Time.get_ticks_usec() - t0) / 200000.0))
	while u.ziele[u.gewaehlt]["id"] != "saturn":
		f.aktion("rechts")
	f._ok_kurz()
	_soll(w.phase == Erkundung.WENDE and w.ziel_id == "saturn", "OK auf Saturn startet den Warp")
	_haupt.menue()
	# Bei der Sonne muessen die Planeten sichtbar wandern.
	f = _frei_neu("sonne")
	w = f._erkunden
	_frei_bis(f, func() -> bool: return false, 0.5)
	var vorher := w.system.richtung("sonne", "erde")
	for i in 20:
		w.zeit_schalten(1)
	_frei_bis(f, func() -> bool: return false, 10.0)
	var grad := rad_to_deg(vorher.angle_to(w.system.richtung("sonne", "erde")))
	_soll(grad > 25.0 and grad < 50.0, "Die Erde wandert in 10 Sekunden bei 100x um %.0f Grad" % grad)
	_haupt.menue()


func _galaxiefotos() -> void:
	var f := _frei_neu("aussen")
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 9.0)
	await _foto("gal_1", false)
	_frei_zeigen(f, w._richtung_zu("sonne"))
	w._abstand_halten("aussen", 0.0, 45000.0 * Sterne.LJ_KM)
	_frei_bis(f, func() -> bool: return false, 0.3)
	await _foto("gal_2", false)
	# Von der Seite
	var weit := w._strecke(w._p, w._sternort("aussen"))
	var v := Sonnensystem.sterne() * (Milchstrasse.in_himmel(Vector3(20000, 75000, 5000)) - Sterne.mitte("aussen")) * 1.0
	w._p = PackedFloat64Array([v.x * Sterne.LJ_KM, v.y * Sterne.LJ_KM, v.z * Sterne.LJ_KM])
	_frei_zeigen(f, w._nach(w._sternort("aussen")).normalized())
	await _foto("gal_3", false)
	v = Sonnensystem.sterne() * (Milchstrasse.in_himmel(Vector3(9000, 26000, 1500)) - Sterne.mitte("aussen"))
	w._p = PackedFloat64Array([v.x * Sterne.LJ_KM, v.y * Sterne.LJ_KM, v.z * Sterne.LJ_KM])
	_frei_zeigen(f, w._nach(w._sternort("aussen")).normalized())
	await _foto("gal_4", false)
	print("  weit %.0f" % (weit / Sterne.LJ_KM))
	_haupt.menue()
	f = _frei_neu("erde")
	w = f._erkunden
	_frei_bis(f, func() -> bool: return false, 1.0)
	_frei_waehlen(f, "milchstrasse")
	await _foto("gal_5", false)
	for i in 60:
		f.aktion(["hoch", "links", "hoch"][i % 3])
	_frei_bis(f, func() -> bool: return false, 0.2)
	await _foto("gal_6", false)
	var ziel: String = f._galaxie.ziel
	f._ok_kurz()
	_frei_bis(f, func() -> bool: return w.platz == ziel and w.phase == Erkundung.FLUG, 20.0)
	_frei_bis(f, func() -> bool: return false, 4.0)
	await _foto("gal_7", false)
	for i in 8:
		if w.system.ziele.size() >= 3:
			break
		_frei_waehlen(f, "warp:" + Milchstrasse.naechster(w.system.stern))
		_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 20.0)
	for i in 3:
		_frei_waehlen(f, "warp:" + w.system.ziele[i])
		_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 20.0)
		_frei_bis(f, func() -> bool: return false, 5.0)
		await _foto("gal_8%d" % i, false)
	_frei_waehlen(f, "hinab:0")
	_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 15.0)
	_frei_bis(f, func() -> bool: return false, 2.0)
	await _foto("gal_9", false)
	_haupt.menue()


## In einem einzigen Flug zu allen Orten und auf jeden Boden: Bleibt der Speicher klein, stimmt danach noch alles?
func _rundreise() -> void:
	print("Rundreise")
	var f := _frei_neu("erde")
	var w: Erkundung = f._erkunden
	for id: String in Erkundung.ZIELE.filter(func(x: String) -> bool: return x != "erde") + ["erde", "saturn"]:
		_frei_waehlen(f, "warp:" + id)
		_frei_bis(f, func() -> bool: return w.platz == id and w.phase == Erkundung.FLUG, 20.0)
		var gut: bool = w.platz == id and w.himmel.visible and w.himmel.transform.is_equal_approx(Transform3D.IDENTITY) and w.felder.position == Vector3.ZERO and w.get_children().filter(func(k: Node) -> bool: return k is Himmel and k.visible).size() == 1
		for k in w.koerper.size():
			_frei_waehlen(f, "hinab:%d" % k)
			_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 15.0)
			gut = gut and w.ebene == 0 and w.gelaende.visible
			await get_tree().process_frame
			_frei_waehlen(f, "hinauf")
			_frei_bis(f, func() -> bool: return w.ebene < 0 and w._wechsel < 0.0, 15.0)
			gut = gut and w.ebene < 0 and w.gelaende == null
		await get_tree().process_frame
		_soll(gut, "%s: hin, hinab und hinauf   Speicher %.0f MB, Grafik %.0f MB" % [id, OS.get_static_memory_usage() / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6])
	_haupt.menue()


## In einem Flug zu den Sternen und auf jeden ihrer Planeten, zuletzt nach Hause.
func _sterne(liste: PackedStringArray) -> void:
	print("Andere Sterne")
	# Stimmen die Richtungen? Die hellen Nachbarn muessen dort stehen, wo der Sternenhimmel aus der NASA-Karte sie zeigt.
	var p: PackedVector3Array = (load("res://netze/sterne.res") as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for s: String in ["sirius", "wega", "beteigeuze", "alphacen", "arktur"]:
		var best := 9.0
		for i in range(0, 400, 4):
			best = minf(best, p[i].angle_to(Sterne.platz(s)))
		_soll(best < 0.01, "%s steht richtig am Himmel (%.2f Grad daneben)" % [s, rad_to_deg(best)])
	for id: String in Sterne.PLANETEN.keys() + Sterne.alle() + Sterne.BEGLEITER.keys():
		if Sterne.ort(id).get("fakt", "") == "" or not Sterne.ort(id)["name"] in Wegweiser.alle_namen():
			_soll(false, "%s: Angaben fehlen" % id)
	var f := _frei_neu("erde")
	var w: Erkundung = f._erkunden
	_frei_bis(f, func() -> bool: return false, 1.0)
	f._auswahl_an()
	var nr := w.wahl().find_custom(func(x: Array) -> bool: return x[0] == "sterne")
	f._auswahl_nr = nr
	f._auswahl_nehmen()
	_soll(f._auswahl != null and w.sternliste and f._auswahl_name.text.contains("Proxima") and w.wahl().size() == 32 and f._karte != null, "Sternkarte: %d Ziele, zuerst %s" % [w.wahl().size(), f._auswahl_name.text])
	f.aktion("zurueck")
	_soll(f._auswahl == null and f._karte == null and not w.sternliste, "Zurueck schliesst die Karte")
	# Von jedem Ort aus muss das Steuerkreuz zu jedem Ziel fuehren, und die Punkte duerfen nicht aufeinander liegen.
	for s: String in ["sonne"] + Sterne.alle():
		var namen: Array[String] = []
		namen.assign((["sonne"] + Sterne.alle()).filter(func(x: String) -> bool: return x != s))
		f._karte = Sternkarte.new()
		add_child(f._karte)
		f._karte.fuellen(namen, s)
		var laengster := 0
		var eng := INF
		var draussen := 0
		for i in namen.size():
			var weg := _kartenweg(f, 0, i)
			laengster = maxi(laengster, weg[0].size() if weg[1] else 999)
			var p_: Vector2 = f._karte.ziele[i][2]
			draussen += 0 if Rect2(90, 100, 1740, 630).has_point(p_) else 1
			for j in i:
				eng = minf(eng, p_.distance_to(f._karte.ziele[j][2]))
		if laengster > 14 or eng < 22.0 or draussen > 0 or s in ["sonne", "sgra"]:
			_soll(laengster <= 14 and eng >= 22.0 and draussen == 0, "Karte ab %s: hoechstens %d Tasten, engster Abstand %.0f, %d draussen, %d Namen" % [s, laengster, eng, draussen, f._karte._namen.size()])
		f._karte.free()
		f._karte = null
	var einer := func() -> bool: return w.get_children().filter(func(k: Node) -> bool: return k is Himmel and k.visible).size() == 1 and w.lage.is_finite() and w.ort.is_finite()
	for s in liste:
		w.sternliste = true
		var gut := _frei_waehlen(f, "warp:" + s)
		w.sternliste = false
		var zahlen := PackedStringArray()
		var steht := [0.0, 0.0] # laengster Stillstand der Anzeige ab dem Sprung
		var t := _frei_bis(f, func() -> bool:
			if w.phase in [Erkundung.SPRUNG, Erkundung.REISE, Erkundung.ANKUNFT]:
				var z: String = w.anzeige()[0]
				steht[0] = steht[0] + 1.0 / 60.0 if not zahlen.is_empty() and zahlen[-1] == z else 0.0
				steht[1] = maxf(steht[1], steht[0])
				if steht[0] == 0.0:
					zahlen.append(z)
			return w.platz == s and w.phase == Erkundung.FLUG, 20.0)
		_soll(zahlen.size() > 60 and steht[1] < 0.8, "%s: Entfernung zaehlt herunter, %d Werte von %s bis %s, laengster Halt %.1f s" % [s, zahlen.size(), zahlen[0], zahlen[-1], steht[1]])
		_frei_bis(f, func() -> bool: return false, 0.5)
		_soll(gut and w.platz == s and w.am_stern and w.system.stern == s and t > 9.5 and t < 16.6 and einer.call(), "%s: %s, Ankunft nach %.1f s" % [s, w._warp_weit, t])
		await get_tree().process_frame
		# Geradewegs hinein: Das Schiff muss vorher anhalten.
		w.automatik = false
		w.gas_fest = 10
		for i in 1800:
			w.lage = Erkundung._blick(w._hauptkoerper() - w.wo())
			w._nick = asin(clampf(-w.lage.z.y, -1.0, 1.0))
			w._gier = Erkundung._gier_aus(w.lage)
			f._process(1.0 / 60.0)
		var nah := w.wo().distance_to(w._hauptkoerper()) / float(w._haupt()["radius"])
		if Sterne.wunder(s) == "nebel":
			_soll(nah < 0.5 and w.platz == s, "%s: Flug bis in die Mitte (%.2f Radien)" % [s, nah])
			w.lage = Erkundung._blick(Vector3(0.3, 0.1, -1).normalized()) # und auf der anderen Seite wieder hinaus
			w._nick = asin(clampf(-w.lage.z.y, -1.0, 1.0))
			w._gier = Erkundung._gier_aus(w.lage)
			_frei_bis(f, func() -> bool: return false, 25.0)
			_soll(w.platz == s and einer.call() and w.wo().distance_to(w._hauptkoerper()) > 1500.0, "%s: und wieder hinaus" % s)
		else:
			_soll(nah > 1.3 and nah < 1.5 and w.platz == s, "%s: haelt Abstand (%.2f Radien)" % [s, nah])
		w.automatik = true
		w.gas_fest = 0
		for id: String in w.system.ziele:
			gut = _frei_waehlen(f, "warp:" + id)
			t = _frei_bis(f, func() -> bool: return w.platz == id and w.phase == Erkundung.FLUG, 20.0)
			var schritte := ["gewaehlt %s, Ort %s, ein Himmel %s" % [gut, w.platz, einer.call()]]
			gut = gut and w.platz == id and einer.call()
			await get_tree().process_frame
			var was := ""
			if not Sterne.ist_stern(id):
				_frei_waehlen(f, "hinab:0")
				_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 15.0)
				gut = gut and w.ebene == 0 and w.gelaende.visible
				schritte.append("unten %s" % gut)
				if w.fester_boden():
					for i in 6:
						if w.phase == Erkundung.FLUG:
							_frei_bis(f, func() -> bool: return false, 1.5)
							_frei_waehlen(f, "landen")
					_frei_bis(f, func() -> bool: return w.phase == Erkundung.GELANDET, 20.0)
					was = ", gelandet"
					gut = gut and w.phase == Erkundung.GELANDET
					schritte.append("gelandet %s" % gut)
					_frei_waehlen(f, "abheben")
					_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 8.0)
				_frei_waehlen(f, "hinauf")
				_frei_bis(f, func() -> bool: return w.ebene < 0 and w._wechsel < 0.0, 15.0)
				gut = gut and w.ebene < 0 and w.gelaende == null
			else:
				gut = gut and w.am_stern
			if not gut:
				was += ", %s, Ebene %d, Gelaende %s" % ["; ".join(schritte), w.ebene, w.gelaende]
			_soll(gut and t < 15.2, "  %s nach %.1f s%s" % [id, t, was])
		print("  Speicher %.0f MB, Grafik %.0f MB, %d Himmel, %d Boeden" % [OS.get_static_memory_usage() / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, w._himmel_lager.size(), w._boden_lager.size()])
	_frei_waehlen(f, "warp:erde")
	_frei_bis(f, func() -> bool: return w.platz == "erde" and w.phase == Erkundung.FLUG, 20.0)
	_soll(w.platz == "erde" and w.system.stern == "sonne" and not w.fern and einer.call(), "nach Hause zur Erde")
	_haupt.menue()


## Bilder von Sternen und ihren Planeten: im Weltraum, am Boden, gelandet.
func _sternfotos(orte: PackedStringArray) -> void:
	for id in orte:
		var f := _frei_neu(id)
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 9.0)
		await _foto("%s_1" % id, false)
		if Sterne.ist_stern(id):
			w.sternliste = true
			f._auswahl_an()
			_frei_bis(f, func() -> bool: return false, 0.2)
			_soll(f._auswahl != null, "Sternliste offen")
			await _foto("%s_0" % id, false)
			f._auswahl_aus()
			if Sterne.wunder(id) != "": # Mittendrin oder dicht davor, dazu in 3D
				w._abstand_halten(id, 0.0, w._radius_km(id) * (0.32 if Sterne.wunder(id) == "nebel" else 1.4))
				_frei_zeigen(f, w._richtung_zu(id))
				await _foto("%s_3" % id, false)
				Einstellungen.stereo = true
				_haupt.stereo.anwenden()
				_frei_bis(f, func() -> bool: return false, 0.2)
				await _foto("%s_4" % id, true)
				w.sternliste = true
				f._auswahl_an()
				_frei_bis(f, func() -> bool: return false, 0.2)
				await _foto("%s_5" % id, true)
				f._auswahl_aus()
				Einstellungen.stereo = false
				_haupt.stereo.anwenden()
			if w.system.ziele.size() > 0:
				_frei_zeigen(f, w._richtung_zu(w.system.ziele[0] if w.system.ziele[0] != id else w.system.stern))
				await _foto("%s_2" % id, false)
			continue
		_frei_zeigen(f, w._richtung_zu(w.system.stern))
		await _foto("%s_2" % id, false)
		_frei_waehlen(f, "hinab:0")
		_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 15.0)
		_frei_bis(f, func() -> bool: return false, 2.5)
		await _foto("%s_3" % id, false)
		for i in 6:
			if w.phase == Erkundung.FLUG and w.fester_boden():
				_frei_waehlen(f, "landen")
				_frei_bis(f, func() -> bool: return false, 1.5)
		if w.fester_boden():
			_frei_bis(f, func() -> bool: return w.phase == Erkundung.GELANDET, 20.0)
			_frei_bis(f, func() -> bool: return false, 2.5)
			await _foto("%s_4" % id, false)
		_haupt.menue()


## Dreht die Nase auf ein Ziel, wie es ein Spieler tut.
func _frei_zeigen(f: Seite, hin: Vector3) -> void:
	var w: Erkundung = f._erkunden
	w.lage = Erkundung._blick(hin)
	w._kamera_lage = w.lage
	_frei_bis(f, func() -> bool: return false, 0.3)


## Orte paarweise: von, nach. Bilder vom Anvisieren, OK druecken und vom ganzen Warp.
func _warpfotos(orte: PackedStringArray, innen: bool) -> void:
	Einstellungen.ansicht = int(innen)
	for i in range(0, orte.size() - 1, 2):
		var f := _frei_neu(orte[i])
		var w: Erkundung = f._erkunden
		var nach := orte[i + 1]
		var n := "%s_%s" % [orte[i], nach]
		_frei_bis(f, func() -> bool: return false, 9.0) # Bis die Begruessung vorbei ist.
		var nr := w._koerper_nr(nach)
		_frei_zeigen(f, (w.koerper[nr]["ort"] - w.ort) if nr >= 0 else w._richtung_zu(nach))
		await _foto("%s_00" % n, false)
		var direkt: bool = w.anvisiert() == nach
		if direkt:
			f._ok_kurz()
		else:
			_frei_waehlen(f, "warp:" + nach)
		print("  %s anvisiert: %s" % [n, direkt])
		var t := 0.0
		var letzte := -1
		var nummer := 1
		while w.phase != Erkundung.FLUG and t < 20.0:
			f._process(1.0 / 60.0)
			t += 1.0 / 60.0
			var takt: float = {Erkundung.WENDE: 0.8, Erkundung.SPRUNG: 0.18, Erkundung.REISE: 1.6, Erkundung.ANKUNFT: 0.3}.get(w.phase, 0.6)
			var jetzt := w.phase * 100 + int(w._t / takt)
			if jetzt != letzte:
				letzte = jetzt
				await _foto("%s_%02d_p%d_%.1f" % [n, nummer, w.phase, t], false)
				nummer += 1
		_frei_bis(f, func() -> bool: return false, 1.0)
		await _foto("%s_99" % n, false)
		_haupt.menue()
	Einstellungen.ansicht = 0


## Von jedem Ort aus der Blick zur Sonne und zum Erdabbild: Sind die Namen lesbar und nicht uebereinander?
func _schilderfotos(orte: PackedStringArray) -> void:
	for id in orte:
		var f := _frei_neu(id)
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 9.0)
		await _foto("%s_schild_a" % id, false)
		f._regler_an()
		f._process(1.0 / 60.0)
		await _foto("%s_schild_regler" % id, false)
		f._regler_aus()
		# Freie Sicht: etwas weg vom Planeten, auf die Sonnenseite.
		w.ort = (w.koerper[0]["ort"] as Vector3) + w.himmel.sonne * (float(w.koerper[0]["radius"]) * 1.6 + 300.0)
		for x: Array in [["b", w.himmel.sonne], ["c", Basis(Vector3.UP, 0.9) * w.himmel.sonne], ["d", Basis(Vector3.UP, -0.9) * w.himmel.sonne]]:
			_frei_zeigen(f, x[1])
			await _foto("%s_schild_%s" % [id, x[0]], false)
		Einstellungen.stereo = true
		_haupt.stereo.anwenden()
		await _foto("%s_schild_d" % id, true)
		Einstellungen.stereo = false
		_haupt.stereo.anwenden()
		_haupt.menue()


## Fliegt mit echtem Zeichnen hinab, wieder hinauf und per Warp weiter. Misst, wie lange jedes Bild braucht und wie sehr die Kamera
## gegenueber dem Schiff zittert. Ganz schwarze Bilder zaehlen nicht mit, dort sieht man keinen Haenger.
func _ruckeln(ort: String) -> void:
	print("Ruckeln beim Uebergang: %s" % ort)
	Einstellungen.qualitaet = 1
	var f := _frei_neu(ort)
	var w: Erkundung = f._erkunden
	RenderingServer.render_loop_enabled = true
	await _bilder(10)
	w.umweg = w.koerper[0]["ort"]
	_frei_bis(f, func() -> bool: return w._ueber(w.koerper[0], w.ort) < w._eintritt(w.koerper[0]) + 90.0, 240.0)
	for teil: Array in [["hinab", 4.5], ["hinauf", 4.5], ["warp:", 17.0]]:
		var zeiten: Array[float] = []
		var hell: Array[float] = []
		var spiel := 0.0
		var zittern := 0.0
		var alt := Vector3.INF
		var schneller := 0.0
		if teil[0] != "hinab":
			w.umweg = null
			_frei_waehlen(f, teil[0])
		var t := 0.0
		var vorher := Time.get_ticks_usec()
		while t < teil[1]:
			await get_tree().process_frame
			var jetzt := Time.get_ticks_usec()
			var ms := (jetzt - vorher) / 1000.0
			vorher = jetzt
			f._process(1.0 / 60.0)
			spiel = maxf(spiel, (Time.get_ticks_usec() - jetzt) / 1000.0)
			t += 1.0 / 60.0
			zeiten.append(ms)
			if _haupt.stereo._schleier < 0.97:
				hell.append(ms)
				# Lage des Schiffs im Bild. Schnelles Hin und Her ist Zittern.
				var k: Transform3D = _haupt.stereo.global_transform
				var bild := k.affine_inverse() * w.ort
				if alt != Vector3.INF:
					var s := (bild - alt).length() * 60.0
					zittern += absf(s - schneller) / 60.0
					schneller = s
				alt = bild
			else:
				alt = Vector3.INF
		var ruhig := zeiten.duplicate()
		ruhig.sort()
		var mitte: float = ruhig[ruhig.size() / 2]
		hell.sort()
		print("  %-7s Bild ueblich %.0f ms, laengste sichtbar %s ms, laengstes schwarz oder sichtbar %.0f ms, Spielteil hoechstens %.0f ms, Zittern %.2f" % [teil[0], mitte,
			"/".join(PackedStringArray(hell.slice(-4).map(func(x: float) -> String: return "%.0f" % x))), ruhig[-1], spiel, zittern])
	RenderingServer.render_loop_enabled = false
	_haupt.menue()


func _freifotos(orte: PackedStringArray, innen: bool) -> void:
	Einstellungen.ansicht = int(innen)
	for id in orte:
		var f := _frei_neu("mars" if id == "erde" else "erde")
		var w: Erkundung = f._erkunden
		var weiter := func(s: float) -> void: _frei_bis(f, func() -> bool: return false, s)
		weiter.call(1.0)
		f._ok_kurz()
		if id == orte[0]:
			weiter.call(0.05)
			await _foto("%s_00_auswahl" % id, false)
		f.aktion("zurueck")
		_frei_waehlen(f, "warp:" + id)
		if id == orte[0]:
			for x: Array in [[1.5, "wende"], [0.35, "sprung1"], [0.2, "sprung2"], [0.25, "sprung3"], [2.0, "reise"]]:
				weiter.call(x[0])
				await _foto("%s_01_%s" % [id, x[1]], false)
		_frei_bis(f, func() -> bool: return w.phase == Erkundung.ANKUNFT, 15.0)
		weiter.call(0.25)
		await _foto("%s_02_ankunft" % id, false)
		_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 15.0)
		weiter.call(3.0)
		await _foto("%s_03_orbit" % id, false)
		if id == orte[0]:
			Einstellungen.stereo = true
			_haupt.stereo.anwenden()
			await _foto("%s_03_orbit" % id, true)
			Einstellungen.stereo = false
			_haupt.stereo.anwenden()
		for k in w.koerper.size():
			var name_: String = w.koerper[k]["name"]
			w.umweg = w.koerper[k]["ort"]
			_frei_bis(f, func() -> bool: return w._ueber(w.koerper[k], w.ort) < w._eintritt(w.koerper[k]) * 1.5 or w.ebene >= 0, 240.0)
			await _foto("%s_%d_nah_%s" % [id, 4 + k, name_], false)
			_frei_bis(f, func() -> bool: return w._wechsel >= 0.0, 60.0)
			w.umweg = null # Sonst steuert der Autopilot unten weiter zum alten Punkt.
			_frei_bis(f, func() -> bool: return w.ebene >= 0 and w._wechsel < 0.0, 5.0)
			for e in (w.koerper[k]["ebenen"] as Array).size():
				if e > 0:
					_frei_waehlen(f, "tiefer")
					_frei_bis(f, func() -> bool: return w.ebene == e and w._wechsel < 0.0, 6.0)
				weiter.call(5.0)
				await _foto("%s_%d_unten%d_%s" % [id, 4 + k, e, name_], false)
			if w.fester_boden():
				for v in 5:
					if w.phase == Erkundung.FLUG:
						_frei_waehlen(f, "landen")
						weiter.call(1.5)
				_frei_bis(f, func() -> bool: return w.phase == Erkundung.GELANDET, 20.0)
				weiter.call(2.5)
				await _foto("%s_%d_zgelandet_%s" % [id, 4 + k, name_], false)
			_frei_waehlen(f, "abheben")
			_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 8.0)
			_frei_waehlen(f, "hinauf")
			_frei_bis(f, func() -> bool: return w.ebene < 0 and w._wechsel < 0.0, 8.0)
			if w.ebene >= 0:
				_frei_waehlen(f, "hinauf")
				_frei_bis(f, func() -> bool: return w.ebene < 0 and w._wechsel < 0.0, 8.0)
			weiter.call(1.0)
			if k == 0:
				await _foto("%s_%d_zurueck_%s" % [id, 4 + k, name_], false)
		_haupt.menue()
	Einstellungen.ansicht = 0


## Der Motor darf bei der Ankunft nicht abreissen, auch nicht beim Huepfer zwischen Saturn und Enceladus. Dazu: Bei der
## Racedrohne wirken Gas-Stick und LB wie bei jedem anderen Schiff.
func _motorton() -> void:
	print("Motorton und Racedrohne")
	var davor: String = Spielstand.schiff()
	Spielstand.daten()["schiff"] = "renndrohne"
	for x: Array in [["erde", "mars"], ["saturn", "enceladus"]]:
		var f := _frei_neu(x[0])
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 2.0)
		w.waehlen("warp:%s" % x[1])
		var sprung := 0.0
		var laut := 0.0
		var alt := Klang._schub_ist
		for i in 60 * 30:
			f._process(1.0 / 60.0)
			Klang._process(1.0 / 60.0)
			sprung = maxf(sprung, alt - Klang._schub_ist)
			alt = Klang._schub_ist
			laut = maxf(laut, alt)
			if w.phase == Erkundung.FLUG and w._seit_ankunft > 2.0 and w.platz == x[1]:
				break
		_soll(w.platz == x[1] and laut > 2.3 and alt < 0.5 and sprung < 0.05, "%s: Der Ton laeuft weich aus (%.1f bis %.2f, groesster Schritt %.3f je Bild)" % [x[1], laut, alt, sprung])
		_haupt.menue()
	var f := _frei_neu("mars")
	var w: Erkundung = f._erkunden
	w.automatik = false
	f.automatik = false
	Eingabe.controller = true
	Eingabe.stick_lenkt = true
	_frei_bis(f, func() -> bool: return false, 3.0)
	var o := w.ort
	_frei_bis(f, func() -> bool: return false, 2.0)
	_soll(w.ort.distance_to(o) < 0.01, "Sticks los: Die Drohne steht")
	Eingabe.links = Vector2(0, 1)
	Eingabe.rechts = Vector2(0, 1) if not Einstellungen.stick_mode in [2, 4] else Vector2.ZERO
	var vorn := -w.lage.z
	_frei_bis(f, func() -> bool: return false, 1.0)
	_soll((w.ort - o).normalized().dot(vorn) > 0.99, "Gas-Stick vor: Die Drohne fliegt nach vorn")
	Eingabe.links = Vector2.ZERO
	Eingabe.rechts = Vector2.ZERO
	var a := Einstellungen.ansicht
	f._knopf("lb")
	_soll(Einstellungen.ansicht != a, "LB wechselt die Ansicht")
	f._knopf("lb")
	Eingabe.controller = false
	Eingabe.stick_lenkt = false
	_haupt.menue()
	Spielstand.daten()["schiff"] = davor


## Stick ploetzlich los: Das Schiff soll weich ausrollen, so lange, wie die Drohne zurueckkippt. Gemessen wird der wirkliche Weg je Bild.
func _bremsen() -> void:
	print("Bremsen")
	var davor: String = Spielstand.schiff()
	Spielstand.daten()["schiff"] = "renndrohne"
	for wo_: String in ["nah am Planeten", "zwischen den Planeten", "ueber dem Boden"]:
		for vor: float in [1.0, -1.0]:
			var f := _frei_neu("mars")
			var w: Erkundung = f._erkunden
			w.automatik = false
			f.automatik = false
			_frei_bis(f, func() -> bool: return false, 3.0)
			if wo_ == "ueber dem Boden":
				w.waehlen("hinab:0")
				_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 15.0)
				w.lage = Basis.IDENTITY
			elif wo_ == "zwischen den Planeten":
				w.lage = Erkundung._blick((w.ort - w._hauptkoerper()).normalized() * vor)
				w._fern_beginnen()
			Eingabe.controller = true
			Eingabe.stick_lenkt = true
			var stick := func(y: float) -> void:
				Eingabe.links = Vector2(0, y) if Einstellungen.stick_mode in [2, 4] else Vector2.ZERO
				Eingabe.rechts = Vector2(0, y) if not Einstellungen.stick_mode in [2, 4] else Vector2.ZERO
			stick.call(vor * 0.7)
			_frei_bis(f, func() -> bool: return false, 1.5)
			stick.call(0.0)
			var v0 := absf(w.tempo_echt)
			var alt := v0
			var ruck := 0.0
			var zehntel := -1.0
			var steht := -1.0
			for i in 300:
				f._process(1.0 / 60.0)
				var v := absf(w.tempo_echt)
				ruck = maxf(ruck, (alt - v) / v0)
				alt = v
				if zehntel < 0.0 and v < 0.1 * v0:
					zehntel = (i + 1) / 60.0
				if steht < 0.0 and v == 0.0:
					steht = (i + 1) / 60.0
			_soll(zehntel > 0.8 and zehntel < 1.6 and steht > 0.0 and steht < 3.5 and ruck < 0.035,
				"%s, %s: auf ein Zehntel nach %.2f s, steht nach %.2f s, groesster Ruck %.1f %% je Bild" % [wo_, "vor" if vor > 0.0 else "zurueck", zehntel, steht, ruck * 100.0])
			Eingabe.controller = false
			Eingabe.stick_lenkt = false
			_haupt.menue()
	Spielstand.daten()["schiff"] = davor


## Planeten drehen sich im richtigen Verhaeltnis, Monde stehen still. orte: dort wird gemessen, ob sich das Bild wirklich nach Osten bewegt.
func _drehung(orte: PackedStringArray) -> void:
	print("Drehung")
	var h := Himmel.new("erde")
	var n := 0
	for k in h.find_children("*", "MeshInstance3D", true, false):
		var u: Variant = ((k as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("umlauf")
		if u != null and u != 0.0:
			n += 1
			_soll(absf(1.0 / u - 600.0) < 0.5, "Die Erde dreht sich einmal in %.1f Minuten" % (1.0 / u / 60.0))
	_soll(n == 1, "An der Erde dreht sich nur die Erde, der Mond steht")
	h.free()
	# Tag und Nacht: Die Sonne steht hoechstens so weit noerdlich oder suedlich wie in echt, und nach einem halben Tag ist es dunkel.
	for z: Array in [["mars", 25.2], ["merkur", 1.0], ["venus", 3.0], ["jupiter", 3.5], ["saturn", 26.8], ["uranus", 97.8], ["neptun", 28.4]]:
		h = Himmel.new(z[0])
		var breite := rad_to_deg(asin(Himmel.achse(z[0], Sonnensystem.new().lage(z[0], h.sonne) * Sonnensystem.sterne()).dot(h.sonne)))
		_soll(absf(breite) <= z[1], "%s: Die Sonne steht ueber %.0f Grad Breite" % [z[0], breite])
		h.free()
	h = Himmel.new("erde")
	var sys := Sonnensystem.new(0.0)
	var ab := sys.tag
	for d: Array in [[2461120.1, 0.0], [2461212.8, 23.4], [2461396.3, -23.4], [0.0, INF]]:
		sys.stellen(d[0] if d[0] > 0.0 else ab)
		h.festmachen(sys.lage("erde", h.sonne) * Sonnensystem.sterne())
		var b := h._erdball.basis
		var breite := rad_to_deg(asin(b.y.dot(h.sonne)))
		_soll(absf(breite) < 23.6 and (d[1] == INF or absf(breite - d[1]) < 1.0) and b.is_equal_approx(b.orthonormalized()) and b.determinant() > 0.9, "Erde, Tag %.0f: Die Sonne steht ueber %.1f Grad Breite" % [sys.tag, breite])
		for o: Array in [["Berlin", 52.5, 13.4], ["Kairo", 30.0, 31.2], ["Sydney", -33.9, 151.2], ["Quito", 0.0, -78.5]]:
			var hell := 0
			for i in 96:
				var lg := deg_to_rad(float(o[2]) + 360.0 * i / 96.0)
				var br := deg_to_rad(o[1])
				if (b * Vector3(-sin(lg) * cos(br), sin(br), -cos(lg) * cos(br))).dot(h.sonne) > 0.0:
					hell += 1
			_soll(hell > 28 and hell < 68, "  %s: %.1f Stunden Tag" % [o[0], hell / 4.0])
	h.free()
	for z: Array in [["merkur", 1, 1759.0], ["venus", -1, 1167.0], ["mond", 0, 0.0], ["mars", 1, 10.3], ["guertel", 1, 3.8], ["jupiter", 1, 4.1], ["saturn", 1, 4.4], ["uranus", 1, 7.2], ["neptun", 1, 6.7], ["pluto", 1, 63.9],
			["io_boden", 1, 4.1], ["charon_boden", 1, 63.9], ["mond_boden", 1, 10.0], ["enceladus_boden", 1, 4.4], ["x_trappist_e", 0, 0.0], ["x_pollux_b", 1, 4.2]]:
		h = Himmel.new(z[0])
		var gefunden: Array[float] = []
		for k in h.find_children("*", "MeshInstance3D", true, false):
			var u: Variant = ((k as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("umlauf")
			if u != null and u != 0.0:
				gefunden.append(u)
		_soll(gefunden.size() == absi(z[1]) and (gefunden.is_empty() or (signf(gefunden[0]) == z[1] and absf(absf(1.0 / gefunden[0] / 60.0) - z[2]) < 0.6)),
			"%s: %s" % [z[0], "dreht sich nicht" if gefunden.is_empty() else "einmal in %.1f Minuten" % (1.0 / gefunden[0] / 60.0)])
		h.free()
	for id in ["merkur", "venus", "erde", "mars", "guertel", "jupiter", "saturn", "uranus", "neptun", "pluto", "trappist_e", "pollux_b"]:
		var s := ""
		for a in Zielbild.angaben(id):
			if a[0] == "Drehung im Spiel":
				s = a[1]
		_soll(s.contains("beschleunigt") or s.contains("erfunden") or s.contains("dieselbe Seite"), "%s: Drehung im Spiel: %s" % [id, s])
	for id in orte:
		var f := _frei_neu(id)
		var w: Erkundung = f._erkunden
		w.automatik = false
		f.automatik = false
		_frei_bis(f, func() -> bool: return false, 2.0)
		var stand := 0.0
		for s: float in [0.0, 5.0, 30.0, 150.0, 300.0]:
			w.himmel.drehen((s - stand) * Himmel.ZEITRAFFER / 3600.0, 1e6)
			w._uhr += (s - stand) * Himmel.ZEITRAFFER / 86400.0
			stand = s
			_frei_bis(f, func() -> bool: return false, 0.05)
			await _foto("dreh_%s_%03d" % [id, int(s)], false)
		_haupt.menue()


func _kreuz(f: Seite, code: int) -> void:
	for unten: bool in [true, false]:
		Geraet.taste.emit(unten, code, "T", 0, 0, "Test", 0x01000010)
	_frei_bis(f, func() -> bool: return false, 2.0)


## Stehen die Monde wirklich dort, wo sie hingehoeren? Vergleichswerte aus PyEphem (Bretagnon, Chapront, Lieske, TASS), siehe PROJEKT.md.
func _mondstand() -> void:
	print("Mondstand und Finsternisse")
	for z: Array in MONDPROBE:
		var v := Mondbahn.erdmond(z[1]).normalized() if z[0] == "Mond" else Mondbahn.lage(z[0], z[1])[1]
		var w := rad_to_deg(v.angle_to(Mondbahn._punkt(deg_to_rad(z[2]), deg_to_rad(z[3]))))
		_soll(w < (0.02 if z[0] == "Mond" else 6.0), "%s, Tag %.2f: %.3f Grad daneben" % [z[0], z[1], w])
	for z: Array in [["2026-06-21T12:00:00", 0.0], ["2027-01-02T00:00:00", 180.0], ["2027-01-15T08:20:00", 55.0]]:
		var tag := Time.get_unix_time_from_datetime_string(z[0]) / 86400.0 + 2440587.5
		var l := rad_to_deg(Himmel.sonnenlaenge(tag))
		_soll(absf(wrapf(l - float(z[1]), -180.0, 180.0)) < 4.3, "%s Weltzeit: Mittag ist auf %.1f Grad Laenge" % [z[0], l])
	# Zeitpunkte nach den Listen der NASA (F. Espenak)
	for z: Array in [["2027-01-02T00:00:00", true, "2027-02-06T16:00:00"], ["2027-02-08T00:00:00", true, "2027-08-02T10:07:00"], ["2027-08-04T00:00:00", true, "2028-01-26T15:08:00"], ["2027-01-02T00:00:00", false, "2028-12-31T16:52:00"], ["2029-01-02T00:00:00", false, "2029-06-26T03:22:00"]]:
		var ab := Time.get_unix_time_from_datetime_string(z[0]) / 86400.0 + 2440587.5
		var soll := Time.get_unix_time_from_datetime_string(z[2]) / 86400.0 + 2440587.5
		var ist := Erkundung.naechste_finsternis(ab, z[1])
		_soll(absf(ist - soll) * 1440.0 < 8.0, "%s am %s, %.0f Minuten daneben" % ["Sonnenfinsternis" if z[1] else "Mondfinsternis", Erkundung.datum(ist), (ist - soll) * 1440.0])
	# 2. August 2027: Der Kernschatten zieht ueber Luxor (25,5 Nord, 33,2 Ost), groesste Finsternis um 10:07 Uhr.
	var h := Himmel.new("erde")
	var sys := Sonnensystem.new()
	var t := Time.get_unix_time_from_datetime_string("2027-08-02T10:07:00") / 86400.0 + 2440587.5
	sys.stellen(t)
	var sicht := sys.lage("erde", h.sonne) * Sonnensystem.sterne()
	h.festmachen(sicht)
	h.uhr_stellen(t)
	h.mond_stellen(0, Himmel.mondort("erde", 0, t, sicht), t, sicht)
	var neben: Vector3 = Himmel.erdschatten(t, sicht, h.sonne)[0]
	var n := h._erdball.basis.transposed() * (neben + h.sonne * sqrt(1.0 - neben.length_squared()))
	var breite := rad_to_deg(asin(n.y))
	var laenge := rad_to_deg(wrapf(atan2(-n.x, -n.z) - TAU * float((h._erdball.material_override as ShaderMaterial).get_shader_parameter("drehung")), -PI, PI))
	_soll(h.schattenzahl() == 1 and absf(breite - 25.5) < 1.5 and absf(laenge - 33.2) < 2.5, "Kernschatten am 2. August 2027 ueber %.1f Nord, %.1f Ost" % [breite, laenge])
	h.free()
	# Ankunft zu jeder Zeit: Der Mond ist von vorn beleuchtet, die Erde im Bild, und nirgends steht etwas im Weg.
	for ort: String in ["mond", "enceladus", "jupiter", "uranus", "neptun", "mars", "pluto"]:
		var w := Erkundung.new(7, {"ort": ort})
		var nah := INF
		var licht := INF
		var schief := 0.0
		for i in 120:
			w._uhr = 2461400.0 + i * 1.2345
			w._tag = w._uhr
			var liste := w._koerper_lesen(ort)
			var l := w._ankunftslage(ort, liste)
			for k in liste:
				nah = minf(nah, w._ueber(k, l["ort"]) - (float(k["radius"]) if k.has("mond") else 0.0))
			var s: Vector3 = Himmel.werte(Erkundung.ORTE[ort]["himmel"]).get("sonne", Himmel.SONNE_SATURN if ort == "enceladus" else Himmel.SONNE_ERDE)
			licht = minf(licht, ((l["ort"] as Vector3) - (liste[0]["ort"] as Vector3)).normalized().dot(s.normalized()))
			if ort == "mond":
				var b := Basis.from_euler(Vector3(l["nick"], l["gier"], 0))
				for k in liste:
					var zu := b.transposed() * ((k["ort"] as Vector3) - (l["ort"] as Vector3))
					schief = maxf(schief, rad_to_deg(absf(atan2(zu.x, -zu.z))) - rad_to_deg(asin(float(k["radius"]) / zu.length())))
		_soll(nah > 60.0 and licht > -0.40 and schief < 36.0, "%s: Platz %.0f m, Licht von vorn mindestens %.2f, am weitesten am Rand %.0f Grad" % [ort, nah, licht, schief])
		w.free()


## Uhr auf die naechste Finsternis stellen, wie es der Spieler im Menue tut. bilder: dabei fotografieren
func _finsternis(bilder: bool) -> void:
	print("Finsternisse im freien Flug")
	Geraet.probe_sticks = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0])
	Eingabe.controller = true
	var f := _frei_neu("erde")
	var w: Erkundung = f._erkunden
	f.automatik = false
	w.automatik = false
	_frei_bis(f, func() -> bool: return false, 1.0)
	for z: Array in [["sonnenfinsternis", "6. Feb. 2027", "erde"], ["sonnenfinsternis", "2. Aug. 2027", "erde"], ["mondfinsternis", "31. Dez. 2028", "mond"]]:
		var da := w.wahl().filter(func(x: Array) -> bool: return x[0] == z[0])
		_soll(da.size() == 1 and (da[0][2] as String).contains(z[1]), "Im Menue: %s" % [da[0][2] if da.size() == 1 else "fehlt"])
		f._auswahl_an()
		f._auswahl_nr = w.wahl().find_custom(func(x: Array) -> bool: return x[0] == z[0])
		if bilder:
			f._auswahl_zeichnen()
			await _foto("menue_%s" % z[0].left(5), false)
		f._ok_kurz()
		_frei_bis(f, func() -> bool: return w._wechsel < 0.0 and w._uhr > Sonnensystem.jetzt() + 5.0, 10.0)
		_soll(w.platz == z[2] and w.phase == Erkundung.FLUG and w.zeitstufe == Erkundung.NORMAL and Erkundung.datum(w._uhr).begins_with(z[1]), "%s: %s, %s" % [z[0], w.platz, Erkundung.datum(w._uhr)])
		for i in 3:
			_frei_bis(f, func() -> bool: return false, 16.0 if z[2] == "erde" else 22.0)
			print("  %s  Schatten %d  verfinstert %s" % [Erkundung.datum(w._uhr), w.himmel.schattenzahl(), w.himmel.verfinstert(0)])
			if bilder:
				await _foto("finster_%s_%d_%d" % [z[0].left(5), int(w._uhr), i], false)
			if i == 1:
				_soll(w.himmel.schattenzahl() == 1 if z[2] == "erde" else w.himmel.verfinstert(0), "Schatten liegt richtig")
	# Zurueck zur echten Zeit: Die Uhr springt, alles steht wieder wie jetzt.
	_kreuz(f, 20)
	_soll(w.zeitstufe == 0 and absf(w._uhr - Sonnensystem.jetzt()) < 0.001 and absf(w.system.tag - w._uhr) < 0.01, "Echtzeit: wieder %s" % Erkundung.datum(w._uhr))
	_haupt.menue()
	if bilder:
		for x: Array in [["jupiter", 200], ["uranus", 1], ["neptun", 1], ["mars", 1], ["pluto", 1], ["erde", 1], ["mond", 1]]:
			f = _frei_neu(x[0])
			w = f._erkunden
			f.automatik = false
			w.automatik = false
			_frei_bis(f, func() -> bool: return false, 1.0)
			for i in x[1]: # vorspulen, bis ein Mondschatten vorn auf dem Planeten liegt
				if i > 0 and w.himmel._schatten.any(func(k: MeshInstance3D) -> bool: return k.visible and ((k.material_override as ShaderMaterial).get_shader_parameter("neben") as Vector3).length() < 0.6):
					break
				w._uhr += 0.04 if i > 0 else 0.0
				_frei_bis(f, func() -> bool: return false, 0.03)
			if x[1] > 1: # von der Sonnenseite und ohne Schiff
				var k := w.koerper[0]
				w.ort = (k["ort"] as Vector3) + w.himmel.sonne.rotated(Vector3.UP, 0.35) * 4300.0
				w.lage = Erkundung._blick(((k["ort"] as Vector3) - w.ort).normalized())
				w._kamera_lage = w.lage
				Einstellungen.ansicht = 1
			_frei_bis(f, func() -> bool: return false, 0.5)
			await _foto("ort_%s" % x[0], false)
			Einstellungen.ansicht = 0
			_haupt.menue()
	Geraet.probe_sticks = PackedFloat32Array()
	Eingabe.controller = false


## Kometen: Bahn, Sonnennaehe, Schweif immer von der Sonne weg, Landung und Anblick von anderen Planeten aus
func _kometen(bilder: bool) -> void:
	# Aus PyEphem mit denselben Bahnen, zurueckgerechnet auf das Netz von 2000: [Komet, Tag, Abstand zur Sonne, Laenge, Breite]
	for x: Array in KOMETENPROBE:
		var s := Sonnensystem.new(0.0)
		s.stellen(x[1])
		var p: PackedFloat64Array = s.orte[x[0]]
		var l := fposmod(rad_to_deg(atan2(p[1], p[0])), 360.0)
		var b := rad_to_deg(asin(p[2] / Sonnensystem.AE / s.sonnenweite(x[0])))
		_soll(absf(s.sonnenweite(x[0]) / float(x[2]) - 1.0) < 0.004 and absf(wrapf(l - float(x[3]), -180.0, 180.0)) < 0.5 and absf(b - float(x[4])) < 0.3, "%s am Tag %.1f: %.3f AE, Laenge %.1f, Breite %.1f" % [x[0], x[1], s.sonnenweite(x[0]), l, b])
	Einstellungen.ansicht = 1
	for id: String in Sonnensystem.KOMETEN:
		var f := _frei_neu(id)
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 1.0)
		if bilder:
			await _foto("komet_%s_heute" % id, false)
		_soll(w.himmel._schweife[0].visible == (id == "encke"), "%s: heute %s Schweif (%.2f AE)" % [id, "mit" if id == "encke" else "ohne", w.system.sonnenweite(id)])
		_soll(w.wahl().any(func(y: Array) -> bool: return y[0] == "sonnennaehe"), "%s: Sonnennaehe steht zur Wahl" % id)
		_frei_waehlen(f, "sonnennaehe")
		_frei_bis(f, func() -> bool: return w._wechsel < 0.0 and w._seit_ankunft > 0.5, 6.0)
		_soll(absf(w.system.sonnenweite(id) - float(Sonnensystem.KOMETEN[id][0])) < 0.01 and w.himmel._schweife[0].visible, "%s: %s in Sonnennaehe, %.3f AE" % [id, Erkundung.datum(w._uhr), w.system.sonnenweite(id)])
		var m := w.himmel._schweife[1].material_override as ShaderMaterial
		_soll((m.get_shader_parameter("achse") as Vector3).dot(w.himmel.sonne) < -0.999, "%s: Schweif zeigt von der Sonne weg" % id)
		if bilder:
			await _foto("komet_%s" % id, false)
			var k: Vector3 = w.koerper[0]["ort"]
			w.ort = k + (w.himmel.sonne.cross(Vector3.UP).normalized() * 3.0 - w.himmel.sonne * 1.6 + Vector3.UP).normalized() * 3000.0
			w.lage = Erkundung._blick((k - w.himmel.sonne * 1300.0 - w.ort).normalized())
			w._kamera_lage = w.lage
			_frei_bis(f, func() -> bool: return false, 0.2)
			await _foto("komet_%s_weit" % id, false)
		_frei_waehlen(f, "hinab:0")
		_frei_bis(f, func() -> bool: return w.ebene == 0 and w._wechsel < 0.0, 20.0)
		_soll(w.ebene == 0 and w._funde.size() == 16, "%s: unten, Staub schiesst aus dem Boden" % id)
		if bilder:
			_frei_bis(f, func() -> bool: return false, 2.0)
			await _foto("komet_%s_boden" % id, false)
		_haupt.menue()
	# Halley im Juni und Juli 2061 am Himmel der Erde, Encke heute
	for x: Array in [["erde", "halley", 2474033.5 + 4.0], ["venus", "encke", 0.0], ["erde", "encke", 0.0]]:
		var f := _frei_neu(x[0])
		var w: Erkundung = f._erkunden
		_frei_bis(f, func() -> bool: return false, 0.5)
		if x[2] > 0.0:
			w._uhr = x[2]
			w._tag = x[2]
			w._planeten_stellen(0.0)
		var hin: Vector3 = w.wegweiser.richtungen[x[1]]
		w.ort = (w.koerper[0]["ort"] as Vector3) + hin * (float(w.koerper[0]["radius"]) + 900.0)
		w.lage = Erkundung._blick(hin)
		w._kamera_lage = w.lage
		_frei_bis(f, func() -> bool: return false, 0.3)
		_soll(w.wegweiser._kometen.has(x[1]) and w.wegweiser._kometen[x[1]][0].visible, "%s: %s steht mit Schweif am Himmel" % [x[0], x[1]])
		if bilder:
			await _foto("himmel_%s_%s" % [x[0], x[1]], false)
		_haupt.menue()
	Einstellungen.ansicht = 0


## Bilder der Erde: Tag, Wolkenzug und Nachtseite mit Polarlicht, Staedten und Blitzen
func _erdnacht() -> void:
	Einstellungen.ansicht = 1
	var f := _frei_neu("erde")
	var w: Erkundung = f._erkunden
	w.automatik = false
	f.automatik = false
	_frei_bis(f, func() -> bool: return false, 1.0)
	var k: Vector3 = w.koerper[0]["ort"]
	var norden: Vector3 = w.himmel._erdball.basis.y
	var s := w.himmel.sonne
	var bilder := {"tag": [s, 3600.0, 0.0], "tag_spaeter": [s, 3600.0, 3.0], "nacht": [-s, 3600.0, 0.35], "norden": [(norden * 1.3 - s).normalized(), 3200.0, 0.0], "norden_nah": [(norden * 1.0 - s * 0.55).normalized(), 2250.0, 0.0], "blitze": [(-s).normalized(), 3600.0, 0.0]}
	for n: String in bilder:
		w._uhr += bilder[n][2]
		w.ort = k + (bilder[n][0] as Vector3) * float(bilder[n][1])
		w.lage = Erkundung._blick((k + (norden * 900.0 if n == "norden_nah" else Vector3.ZERO) - w.ort).normalized())
		w._kamera_lage = w.lage
		_frei_bis(f, func() -> bool: return false, 0.3)
		await _foto("erde_" + n, false)
	_haupt.menue()
	Einstellungen.ansicht = 0


## Steuerkreuz des Controllers stellt die Zeit: Monde kreisen, Planeten drehen sich und ziehen um die Sonne. orte: dort Bilder machen.
func _zeitlauf(orte: PackedStringArray) -> void:
	print("Zeit im freien Flug")
	Geraet.probe_sticks = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0])
	Eingabe.controller = true
	for art: String in Himmel.MONDE:
		var ort: String = {"erde": "erde"}.get(art, art)
		var halt: Dictionary
		var w := Erkundung.new(7, {"ort": ort})
		halt = w._ankunftslage(ort, w._koerper_lesen(ort))
		var liste := w._koerper_lesen(ort)
		var haupt := liste[0]
		var nah := INF
		var gut := true
		var sicht := w._sicht(ort)
		for k in liste.slice(1):
			var innen := INF
			for i in 360:
				var p := Himmel.mondort(art, k["mond"], w._uhr + i / 360.0 * float(Himmel.MONDE[art][k["mond"]][3]) / 24.0, sicht)
				nah = minf(nah, p.distance_to(halt["ort"]) - 3.0 * float(k["radius"]) - 190.0)
				innen = minf(innen, p.distance_to(haupt["ort"]) - float(haupt["radius"]) * (2.35 if art == "saturn" else 1.0) - float(k["radius"]))
			gut = gut and innen > 50.0
			for j in liste.slice(1):
				var ich: Array = Himmel.MONDE[art][k["mond"]]
				var er: Array = Himmel.MONDE[art][j["mond"]]
				if j != k and ich[1] < er[1]:
					gut = gut and ich[3] < er[3] and ich[1] + ich[0] + 50.0 < er[1] - er[0]
		_soll(gut and nah > 0.0, "%s: Monde stossen nirgends an, Platz bei der Ankunft %.0f m" % [art, nah])
		w.free()
	var f := _frei_neu("saturn")
	var w: Erkundung = f._erkunden
	f.automatik = false
	w.automatik = false
	_frei_bis(f, func() -> bool: return false, 1.0)
	_soll(w.zeitstufe == Erkundung.NORMAL and f._zeit.text.begins_with("Zeit:  1x     15. Jan. 2027, "), "Beginnt mit %s" % f._zeit.text)
	var lage := w.lage
	_kreuz(f, 20)
	_soll(w.zeitstufe == 0 and f._zeit.text.begins_with("Zeit:  Echtzeit     15. Jan. 2027, ") and absf(w._uhr - Sonnensystem.jetzt()) < 0.001, "Runter: %s" % f._zeit.text)
	_kreuz(f, 20)
	_soll(w.zeitstufe == 0, "Langsamer als Echtzeit geht nicht")
	var namen := PackedStringArray()
	for i in 12:
		_kreuz(f, 19)
		namen.append(f._zeit.text.trim_prefix("Zeit:  ").get_slice("     ", 0))
	_soll(" ".join(namen) == "1x 2x 3x 5x 7x 10x 20x 30x 50x 70x 100x 100x", "Hoch: %s" % " ".join(namen))
	_soll(w.lage.is_equal_approx(lage) and w.ort.is_equal_approx(w._ankunftslage("saturn", w.koerper)["ort"]), "Das Steuerkreuz lenkt dabei nicht")
	_kreuz(f, 21)
	_soll(w.zeitstufe == Erkundung.NORMAL, "Links: wieder normal")
	_kreuz(f, 19)
	_kreuz(f, 19)
	_kreuz(f, 22)
	_soll(w.zeitstufe == Erkundung.NORMAL, "Rechts: wieder normal")
	# 100x = 4 Stunden je Sekunde: Enceladus braucht 32,9 / 4 Sekunden fuer eine Runde.
	for i in 10:
		_kreuz(f, 19)
	for m: Array in [["Enceladus", 32.9], ["Rhea", 108.4], ["Titan", 382.7]]:
		var nr := w._koerper_nr((m[0] as String).to_lower())
		var mitte := w._hauptkoerper()
		var vor: Vector3 = w.koerper[nr]["ort"] - mitte
		_frei_bis(f, func() -> bool: return false, 2.0)
		var nach: Vector3 = w.koerper[nr]["ort"] - mitte
		_soll(absf(vor.signed_angle_to(nach, Vector3.UP) - TAU * 8.0 / float(m[1])) < 0.02 and w.himmel.knoten_bei(w.koerper[nr]["ort"]) != null, "%s wandert in 2 s um %.1f Grad" % [m[0], rad_to_deg(vor.signed_angle_to(nach, Vector3.UP))])
	# Tage vergehen: Die Planeten ziehen weiter.
	var tag := w.system.tag
	var merkur := w.system.richtung("sonne", "merkur")
	_frei_bis(f, func() -> bool: return false, 30.0)
	_soll(absf(w.system.tag - tag - 5.0) < 0.1 and rad_to_deg(merkur.angle_to(w.system.richtung("sonne", "merkur"))) > 12.0, "In 30 s vergehen %.1f Tage, der Merkur rueckt %.0f Grad weiter" % [w.system.tag - tag, rad_to_deg(merkur.angle_to(w.system.richtung("sonne", "merkur")))])
	var schlecht := 0
	for id: String in w.wegweiser.richtungen:
		if id != "sonne" and (w.wegweiser.richtungen[id] as Vector3).angle_to((w._dreh * w.system.richtung("saturn", id)).normalized()) > 0.01:
			schlecht += 1
	_soll(schlecht == 0, "Die Namen stehen an den neuen Stellen")
	# Warp stellt die Zeit zurueck, das Ziel fliegt nicht weg.
	w.waehlen("warp:enceladus")
	_soll(w.zeitstufe == Erkundung.NORMAL, "Vor dem Warp laeuft die Zeit wieder normal")
	_frei_bis(f, func() -> bool: return w.phase == Erkundung.FLUG, 20.0)
	_frei_bis(f, func() -> bool: return false, 1.0)
	_soll(w.platz == "enceladus" and w._mit == 0, "Beim Enceladus angekommen")
	var weg := w.ort - (w.koerper[0]["ort"] as Vector3)
	for i in 10:
		_kreuz(f, 19)
	_frei_bis(f, func() -> bool: return false, 7.0)
	_soll((w.ort - (w.koerper[0]["ort"] as Vector3)).distance_to(weg) < 5.0, "Das Schiff kreist mit dem Enceladus mit (%.1f m daneben)" % (w.ort - (w.koerper[0]["ort"] as Vector3)).distance_to(weg))
	w.waehlen("hinab:0")
	_frei_bis(f, func() -> bool: return w.ebene >= 0 and w._wechsel < 0.0, 20.0)
	_soll(w.zeitstufe == Erkundung.NORMAL, "Nach dem Hinabfliegen laeuft die Zeit normal")
	_kreuz(f, 19)
	_frei_bis(f, func() -> bool: return false, 0.3)
	_soll(w.zeitstufe == Erkundung.NORMAL + 1 and f._zeit.text.begins_with("Zeit:  2x"), "Auch ueber dem Boden laesst sich die Zeit stellen: %s" % f._zeit.text)
	w.waehlen("hinauf")
	_frei_bis(f, func() -> bool: return w.ebene < 0 and w._wechsel < 0.0, 20.0)
	_soll(w._ueber(w.koerper[0], w.ort) > 0.0 and w._mit == 0, "Wieder oben beim Enceladus")
	_haupt.menue()
	# Danach fliegen: Die Sticks stellen die Zeit nicht.
	f = _frei_neu("saturn")
	w = f._erkunden
	f.automatik = false
	w.automatik = false
	_frei_bis(f, func() -> bool: return false, 1.0)
	_kreuz(f, 19)
	var ort_ := w.ort
	var verstellt := PackedStringArray()
	for x: Array in [["links vor", 0, -1.0, 1], ["links zurueck", 0, 1.0, 1], ["links seitlich", 1.0, 0, 0], ["links seitlich", -1.0, 0, 0]]:
		for da: bool in [true, false]:
			Geraet.probe_sticks = PackedFloat32Array([x[1] if da else 0.0, x[2] if da else 0.0, 0.0, 0.0, 0.0, 0.0, 1.0])
			for i in 3:
				Eingabe._sticks_lesen()
				Eingabe._stick_naechste = minf(Eingabe._stick_naechste, 0.0) # als waere die Wartezeit um
				_frei_bis(f, func() -> bool: return false, 0.2)
				if w.zeitstufe != Erkundung.NORMAL + 1:
					verstellt.append(x[0])
	_soll(verstellt.is_empty() and w.ort != ort_, "Fliegen mit dem Stick verstellt die Zeit nicht %s" % [verstellt])
	_haupt.menue()
	# Zwischen den Planeten und bei fremden Sternen
	for id: String in ["mars", "trappist", "trappist_e", "aussen"]:
		f = _frei_neu(id)
		w = f._erkunden
		f.automatik = false
		w.automatik = false
		_frei_bis(f, func() -> bool: return false, 0.5)
		if id == "mars":
			w.ort = w._hauptkoerper() + (w.ort - w._hauptkoerper()).normalized() * 5700.0
			_frei_bis(f, func() -> bool: return false, 0.5)
		var wo := w.wo()
		var fern := w.fern
		for i in 10:
			_kreuz(f, 19)
		_frei_bis(f, func() -> bool: return false, 5.0)
		_soll(w.zeitstufe == 11 and w.fern == fern and w.wo().distance_to(wo) < maxf(3.0, wo.length() * 1e-3), "%s: Schiff bleibt beim Planeten (%.1f m)" % [id, w.wo().distance_to(wo)])
		_haupt.menue()
	# Die Fernbedienung lenkt weiter mit dem Steuerkreuz.
	f = _frei_neu("mars")
	w = f._erkunden
	f.automatik = false
	w.automatik = false
	_frei_bis(f, func() -> bool: return false, 0.5)
	lage = w.lage
	Geraet.taste.emit(true, 22, "T", 0, 0, "Test", 0x301)
	Eingabe.stick_lenkt = false
	_frei_bis(f, func() -> bool: return false, 1.0)
	Geraet.taste.emit(false, 22, "T", 0, 0, "Test", 0x301)
	_soll(w.zeitstufe == Erkundung.NORMAL and w.lage.z.angle_to(lage.z) > 0.1, "Fernbedienung: Steuerkreuz lenkt")
	_haupt.menue()
	for id in orte:
		f = _frei_neu(id)
		w = f._erkunden
		f.automatik = false
		w.automatik = false
		_frei_bis(f, func() -> bool: return false, 2.0)
		await _foto("zeit_%s_0" % id, false)
		for i in 9:
			_kreuz(f, 19)
		for i in 5:
			_frei_bis(f, func() -> bool: return false, 1.5)
			await _foto("zeit_%s_%d" % [id, i + 1], false)
		_haupt.menue()
	Geraet.probe_sticks = PackedFloat32Array()
	Eingabe.controller = false
	Eingabe.kreuz_am_controller = false

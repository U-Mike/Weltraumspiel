extends Node
## Automatische Pruefung am PC: Rechenwerte der 3D-Kameras, Tastenlogik und
## Bildschirmfotos aller Seiten in 2D und 3D.
## Aufruf: godot res://werkzeuge/pruefung.tscn -- ZIELORDNER

const SEITEN := ["info", "tasten", "sensoren", "brille", "testbild", "testflug", "ergebnis", "teilen"]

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
	_soll(_haupt.menue_wahl == 10, "Menue laeuft oben herum")
	_haupt.menue_wahl = 2
	taste.call(23, true)
	taste.call(23, false)
	_soll(_haupt.seite.get_script().resource_path.ends_with("tasten.gd"), "OK oeffnet Tasten-Test")
	for c: int in [19, 20, 21, 22, 23, 4, 82]:
		taste.call(c, true)
		taste.call(c, false)
	_soll(_haupt.seite.get_script().resource_path.ends_with("tasten.gd"), "Zurueck kurz bleibt im Tasten-Test")
	taste.call(4, true)
	await get_tree().create_timer(2.4).timeout
	_soll(_haupt.seite.get_script().resource_path.ends_with("menue.gd"), "Zurueck 2 s verlaesst Tasten-Test")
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


func _fotos() -> void:
	print("Bildschirmfotos nach %s" % _ordner)
	_haupt.ergebnisse["leistung"] = [["2D  1280 x 720", 60.0, 59.0, 18.0], ["3D  2 mal 1280 x 720 geglättet", 41.0, 33.0, 40.0], ["3D  2 mal 1920 x 1080", 22.0, 17.0, 71.0]]
	for stereo: bool in [false, true]:
		Einstellungen.stereo = stereo
		Einstellungen.tiefe = 4
		_haupt.stereo.anwenden()
		_haupt.menue_wahl = 6
		_haupt.menue()
		await _foto("menue", stereo)
		for n: String in SEITEN:
			_haupt.oeffnen(load("res://seiten/%s.gd" % n).new())
			if n == "testflug":
				await get_tree().create_timer(1.5).timeout
			await _foto(n, stereo)
			if n == "info" or n == "ergebnis":
				_haupt.seite.aktion("rechts")
				await _foto(n + "_2", stereo)


func _foto(n: String, stereo: bool) -> void:
	RenderingServer.render_loop_enabled = true
	await _bilder(5)
	await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	b.save_jpg("%s/%s_%s_%d.jpg" % [_ordner, n, "3d" if stereo else "2d", b.get_width()], 0.9)
	RenderingServer.render_loop_enabled = false

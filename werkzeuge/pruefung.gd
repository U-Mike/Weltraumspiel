extends Node
## Automatische Pruefung am PC: Rechenwerte der 3D-Kameras, Tastenlogik und
## Bildschirmfotos aller Seiten in 2D und 3D.
## Aufruf: godot res://werkzeuge/pruefung.tscn -- ZIELORDNER

const SEITEN := ["diagnose", "info", "tasten", "sensoren", "brille", "testbild", "ergebnis", "teilen", "optionen", "quellen"]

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
	_himmelsrichtungen()
	_neigen()
	await _streifen()
	_schaerfe()
	await _runde()
	if a.size() > 1:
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
	_soll(_haupt.menue_wahl == 6, "Menue laeuft oben herum")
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


func _flug(keim: int) -> Seite:
	var f: Seite = load("res://seiten/flug.gd").new()
	f.automatik = true
	f.fester_kurs = keim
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


func _flugfotos() -> void:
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

extends Seite
## Flug im Erdorbit: Anzeige, Pause, Ergebnis.

## Hoechstens so lange bleibt das Bild am Anfang schwarz.
const LADEN_MAX := 2.5
const OPTIONEN := preload("res://seiten/optionen.gd")

var welt: Flugwelt
## Fuer die automatische Pruefung: fliegt von allein.
var automatik := false
var fester_kurs := 0
var _schaerfe: Schaerfe
var _messung := Messung.new()
var _hud := Control.new()
var _punkte: Label
var _combo: Label
var _ring: Label
var _rate: Label
var _impuls: Label
var _nachricht: Label
var _balken := {}
var _balkenteile: Array[Control] = []
var _pause: Control
var _pause_zeilen: Array[Label] = []
var _pause_wahl := 0
var _optionen: Control
var _ergebnis: Control
var _frei := false
var _hud_zeit := 0.0
var _hud_stand := ""
var _nachricht_rest := 0.0
var _schlange: Array[Array] = []
## Vorbereitung hinter schwarzem Bild: gezaehlte Bilder, Dauer in s, Schrift zum Vorzeichnen.
var _laedt := true
var _lade_bilder := 0
var _lade_zeit := 0.0
var _lade_schrift: Control
var _haenger := PackedStringArray()
var _flug_stufe := ""


func start() -> void:
	add_child(_hud)
	_bauen()
	Eingabe.ok_kurz.connect(_ok_kurz)
	Einstellungen.geaendert.connect(_einstellungen)
	haupt.stereo.msaa = Viewport.MSAA_2X
	haupt.stereo.ui_klein = true
	_starten()


func ende() -> void:
	Eingabe.ok_kurz.disconnect(_ok_kurz)
	Einstellungen.geaendert.disconnect(_einstellungen)
	_protokoll()
	Klang.triebwerk(0.0)
	Klang.musik(false)
	welt.queue_free()
	haupt.stereo.msaa = Viewport.MSAA_DISABLED
	haupt.stereo.ui_klein = false
	haupt.stereo.stimmung(0.0, 0.0)


func _starten() -> void:
	if welt != null:
		_protokoll()
		welt.queue_free()
	welt = Flugwelt.new(fester_kurs)
	welt.automatik = automatik
	welt.kopf = haupt.stereo
	welt.meldung.connect(_melden)
	haupt.stereo.add_sibling(welt)
	haupt.stereo.szene_an = true
	_flug_stufe = _stufe_name()
	_laden_beginnen()
	_schaerfe = Schaerfe.new(haupt.stereo, haupt.ergebnisse.get(_flug_stufe, []))
	_messung.leeren()
	_frei = false
	_schlange = [["ERDORBIT", 3.0, AKZENT], ["Flieg durch die %d Ringe" % Flugwelt.RINGE, 3.2, TEXT],
		["Steuerkreuz lenkt.   Der Laser feuert von allein." if Einstellungen.autofeuer else "Steuerkreuz lenkt.   OK schießt.", 4.0, TEXT],
		["OK halten: Boost" + ("      OK kurz: Impulswelle" if Einstellungen.autofeuer else ""), 4.0, TEXT]]
	_nachricht_rest = 0.0
	_nachricht.text = ""
	_hud_stand = ""
	Klang.musik(true)


func _stufe_name() -> String:
	# Mit der Versionsnummer, denn eine neue Fassung kann schneller oder langsamer sein.
	return "schaerfe_%s_%s" % ["3d" if Einstellungen.stereo else "2d", Geraet.geraet().get("version", "")]


func _laden_beginnen() -> void:
	_laedt = true
	_lade_bilder = 0
	_lade_zeit = 0.0
	_haenger.clear()
	haupt.stereo.schleier(1.0)
	haupt.stereo.ui_streifen = []
	# Auch Buchstaben kosten beim ersten Zeichnen Zeit. Darum alle Groessen des Flugs jetzt einmal zeigen.
	_lade_schrift = Control.new()
	add_child(_lade_schrift)
	for gr: int in [34, 36, 46, 52, 54, 58, 64]:
		var l := text("ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜabcdefghijklmnopqrstuvwxyzäöüß0123456789 .,:!/-›", Vector2(20, 20 + gr * 12 % 900), gr, TEXT, 1880)
		l.reparent(_lade_schrift, false)
	haupt.stereo.ui_neu(4)


## Zeichnet hinter dem schwarzen Bild alles einmal und sucht die passende Aufloesung.
func _laden(delta: float) -> void:
	_lade_bilder += 1
	_lade_zeit += delta
	welt.schritt(0.0)
	# Beide Arten von Streifen einmal zeichnen, sonst uebersetzt der Grafikchip die zweite erst im sichtbaren Bild.
	haupt.stereo.ui_streifen = [Vector2(0.045, 0.185)]
	if _lade_bilder <= Flugwelt.AUFWAERMEN + 2:
		_messung.leeren()
		return
	if _lade_schrift != null:
		_lade_schrift.queue_free()
		_lade_schrift = null
		haupt.stereo.ui_neu(2)
	_messung.bild()
	if _lade_zeit < LADEN_MAX:
		if _messung.anzahl() < 16:
			return
		if _schaerfe.vorab(_messung.ruhiger_schnitt()):
			_messung.leeren()
			_lade_bilder = Flugwelt.AUFWAERMEN # Zwei Bilder zum Einschwingen.
			return
	_laedt = false
	_messung.leeren()
	_schaerfe.neu_messen()
	haupt.stereo.schleier(0.0)
	Klang.triebwerk(1.0)


## Sagt der Ausgabe, wo die Anzeige gerade etwas zeigt.
func _streifen_melden() -> void:
	var s: Array[Vector2] = []
	if _ergebnis == null:
		s.append(Vector2(0.045, 0.185))
		if _nachricht.text != "":
			s.append(Vector2(0.220, 0.330))
		if not Einstellungen.cockpit:
			s.append(Vector2(0.905, 0.970))
	haupt.stereo.ui_streifen = s


## Merkt sich jeden sichtbaren Haenger mit Zeitpunkt fuer den Diagnosebericht.
func _haenger_merken() -> void:
	if _messung.letztes() > 45.0 and _haenger.size() < 12:
		_haenger.append("%.1f s: %d ms (Stufe %d)" % [welt.zeit, roundi(_messung.letztes()), haupt.stereo.stufe])


func _bauen() -> void:
	_punkte = _schild("", Vector2(90, 60), 54, TEXT, 700)
	_combo = _schild("", Vector2(90, 128), 46, WARNUNG, 700)
	_ring = _schild("", Vector2(1130, 60), 54, TEXT, 700)
	_ring.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rate = _schild("", Vector2(1130, 128), 34, BLASS, 700)
	_rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_nachricht = _schild("", Vector2(260, 250), 58, TEXT, 1400)
	_nachricht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 3:
		var n: String = ["Schild", "Boost", "Impuls"][i]
		var x := 90.0 + i * 600.0
		_balkenteile.append(_schild(n, Vector2(x, 988), 36, TEXT, 200))
		var hinten := ColorRect.new()
		hinten.color = Color(0.1, 0.16, 0.24, 0.75)
		hinten.position = Vector2(x + 140, 1002)
		hinten.size = Vector2(380, 28)
		_hud.add_child(hinten)
		_balkenteile.append(hinten)
		var b := ColorRect.new()
		b.position = hinten.position + Vector2(4, 4)
		b.size = Vector2(372, 20)
		_hud.add_child(b)
		_balken[n] = b
		_balkenteile.append(b)


func _schild(t: String, wo: Vector2, gr: int, f: Color, breite: float) -> Label:
	var l := text(t, wo, gr, f, breite)
	l.reparent(_hud, false)
	return l


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if _pause != null:
		return
	if _laedt:
		_laden(delta)
		return
	welt.eingabe = Eingabe.richtung() * Vector2(1, -1 if Einstellungen.hoch_umkehren else 1) if not automatik else welt.eingabe
	if not automatik:
		welt.boost_wunsch = Eingabe.dauer("ok") >= Eingabe.LANG
	welt.schritt(delta)
	_messung.bild()
	_haenger_merken()
	# Im Vorspann bleibt die Aufloesung stehen, ein Wechsel waere dort als Haenger zu sehen.
	if not welt.im_vorspann:
		_schaerfe.bild(delta)
	_streifen_melden()
	haupt.stereo.stimmung(
		clampf((welt.tempo - Flugwelt.TEMPO * 1.2) / Flugwelt.TEMPO_BOOST, 0.0, 0.6) if Einstellungen.randabdunklung else 0.0,
		pow(clampf(-haupt.stereo.global_basis.z.dot(Himmel.SONNE.normalized()), 0.0, 1.0), 14.0) * 0.30)
	_nachrichten(delta)
	if not _frei and _ergebnis == null and welt.strecke.fertig():
		_ergebnis_zeigen()
	_hud_zeit += delta
	if _hud_zeit >= 0.15:
		_hud_zeit = 0.0
		_hud_zeichnen()


func _nachrichten(delta: float) -> void:
	_nachricht_rest -= delta
	if _nachricht_rest > 0.0:
		return
	var neu := ""
	if not _schlange.is_empty():
		var n: Array = _schlange.pop_front()
		neu = n[0]
		_nachricht_rest = n[1]
		_nachricht.add_theme_color_override("font_color", n[2])
	if neu != _nachricht.text:
		_nachricht.text = neu
		haupt.stereo.ui_neu(2)


func _melden(t: String, art: String) -> void:
	_schlange.push_front([t, 1.8, {"gut": GUT, "warnung": WARNUNG, "schlecht": SCHLECHT}.get(art, TEXT)])
	_nachricht_rest = 0.0


## Die Oberflaeche kostet beim Neuzeichnen Zeit, darum nur bei sichtbarer Aenderung.
func _hud_zeichnen() -> void:
	var v := welt.vervielfacher()
	var werte := [snappedf(welt.schild, 0.02), snappedf(welt.boost, 0.04), snappedf(welt.impuls, 0.05)]
	var rate := ""
	if Einstellungen.bildrate_zeigen:
		var a := haupt.stereo.aufloesung()
		_messung.kuerzen()
		rate = "%d Bilder/s   %d x %d" % [roundi(_messung.schnitt() / 2.0) * 2, a.x, a.y]
	var stand := "%s|%s|%d|%d|%d|%s" % [werte, welt.im_vorspann, welt.punkte, v, welt.strecke.naechster, rate]
	if stand == _hud_stand:
		return
	_hud_stand = stand
	_punkte.text = _tausend(welt.punkte)
	_combo.text = "x%d" % v if v > 1 else ""
	_ring.text = "Freier Flug" if _frei else "Ring  %d / %d" % [mini(welt.strecke.naechster + 1, Flugwelt.RINGE), Flugwelt.RINGE]
	_rate.text = rate
	for l: Control in [_punkte, _combo, _ring, _rate]:
		l.visible = not welt.im_vorspann
	# Im Cockpit stehen diese Werte auf den Schirmen im Pult.
	for b in _balkenteile:
		b.visible = not Einstellungen.cockpit and not welt.im_vorspann
	var i := 0
	for n: String in _balken:
		var b: ColorRect = _balken[n]
		b.size.x = 372.0 * werte[i]
		b.color = [SCHLECHT if welt.schild < 0.3 else GUT, WARNUNG, AKZENT if welt.impuls >= 1.0 else Color(0.2, 0.42, 0.55)][i]
		i += 1
	haupt.stereo.ui_neu(1)


static func _tausend(n: int) -> String:
	var t := str(n)
	return t if t.length() < 4 else t.left(-3) + "." + t.right(3)


func _ok_kurz() -> void:
	if _pause != null or _ergebnis != null:
		return
	if welt.im_vorspann:
		return
	if not Einstellungen.autofeuer:
		welt.schuss_von_hand()
	elif not welt.impuls_ausloesen():
		Klang.effekt("klick", 0.6)


func aktion(n: String) -> void:
	if _optionen != null:
		_optionen.aktion(n)
	elif _pause != null:
		_pause_aktion(n)
	elif _ergebnis != null and _ergebnis.visible:
		if n == "ok":
			Klang.effekt("klick")
			_ergebnis_weg()
			_starten()
		elif n == "runter":
			_ergebnis_weg()
			_frei = true
			_hud_stand = ""
		elif n == "zurueck":
			haupt.menue()
	elif n == "zurueck":
		_pause_an()


# ---------------------------------------------------------------- Pause

func _tafel() -> Control:
	var t := Control.new()
	add_child(t)
	var r := ColorRect.new()
	r.color = Color(0.015, 0.03, 0.065, 0.86)
	r.position = Vector2(380, 130)
	r.size = Vector2(1160, 820)
	t.add_child(r)
	return t


func _auf_tafel(t: Control, inhalt: String, wo: Vector2, gr: int, f: Color, breite := 1000.0) -> Label:
	var l := text(inhalt, wo, gr, f, breite)
	l.reparent(t, false)
	return l


func _pause_an() -> void:
	if _laedt:
		return
	haupt.stereo.ui_streifen = []
	_pause = _tafel()
	_auf_tafel(_pause, "Pause", Vector2(460, 170), 64, AKZENT)
	_pause_zeilen.clear()
	_pause_wahl = 0
	for i in 5:
		_pause_zeilen.append(_auf_tafel(_pause, "", Vector2(460, 300 + i * 92), 52, BLASS))
	_auf_tafel(_pause, "Steuerkreuz: wählen     OK: bestätigen     Zurück: weiter", Vector2(460, 850), 34, BLASS)
	_hud.visible = false
	Klang.triebwerk(0.0)
	_pause_zeichnen()
	print("PAUSE-AN")


func _pause_zeichnen() -> void:
	var e := ["Weiter", "Ansicht:  %s" % ("Cockpit" if Einstellungen.cockpit else "hinter dem Schiff"), "Einstellungen", "Neu starten", "Zum Hauptmenü"]
	for i in e.size():
		_pause_zeilen[i].text = ("›  " if i == _pause_wahl else "    ") + e[i]
		_pause_zeilen[i].add_theme_color_override("font_color", Color.WHITE if i == _pause_wahl else BLASS)
	haupt.stereo.ui_neu()


func _pause_aus() -> void:
	_pause.queue_free()
	_pause = null
	_hud.visible = true
	Eingabe.verwerfen()
	_messung.leeren()
	_schaerfe.uebernehmen()
	Klang.triebwerk(1.0)
	haupt.stereo.ui_neu()


func _pause_aktion(n: String) -> void:
	if n == "zurueck":
		_pause_aus()
		return
	if n == "hoch" or n == "runter":
		_pause_wahl = posmod(_pause_wahl + (1 if n == "runter" else -1), 5)
		Klang.effekt("klick")
	elif n == "ok" or (_pause_wahl == 1 and n != "ok"):
		Klang.effekt("klick", 1.3)
		match _pause_wahl:
			0:
				_pause_aus()
				return
			1:
				Einstellungen.verstellen("cockpit", 1)
				welt.schritt(0.0)
			2:
				_pause.visible = false
				_optionen = OPTIONEN.new()
				_optionen.haupt = haupt
				_optionen.zurueck = _optionen_weg
				add_child(_optionen)
				_optionen.start()
				return
			3:
				_ergebnis_weg()
				_starten()
				_pause_aus()
				return
			4:
				haupt.menue()
				return
	_pause_zeichnen()


func _optionen_weg() -> void:
	_optionen.queue_free()
	_optionen = null
	_pause.visible = true
	_pause_zeichnen()


func _einstellungen() -> void:
	_schaerfe.uebernehmen()
	_hud_stand = ""


# ---------------------------------------------------------------- Ergebnis

func _ergebnis_zeigen() -> void:
	var w := welt
	var bonus := maxi(0, roundi((125.0 - w.flugzeit) * 20.0))
	w.punkte += bonus
	var rekord := int(haupt.ergebnisse.get("rekord", 0))
	var medaille := "GOLD" if w.punkte >= 18000 and w.strecke.treffer >= 16 else ("SILBER" if w.punkte >= 9000 and w.strecke.treffer >= 13 else ("BRONZE" if w.strecke.treffer >= 9 else "geschafft"))
	_hud.visible = false
	_ergebnis = _tafel()
	_auf_tafel(_ergebnis, "Orbit-Runde:  %s" % medaille, Vector2(460, 165), 64, WARNUNG if medaille != "geschafft" else AKZENT)
	var z := [["Ringe", "%d von %d" % [w.strecke.treffer, Flugwelt.RINGE]], ["Asteroiden", str(w.asteroiden)], ["Kristalle", str(w.kristalle)],
		["Bester Combo", "x%d" % w.bester_combo], ["Zeit", "%d s   (Bonus %d)" % [roundi(w.flugzeit), bonus]], ["Punkte", _tausend(w.punkte)]]
	for i in z.size():
		_auf_tafel(_ergebnis, z[i][0], Vector2(460, 285 + i * 72), 46, BLASS, 400)
		_auf_tafel(_ergebnis, z[i][1], Vector2(880, 285 + i * 72), 46, TEXT, 600)
	_auf_tafel(_ergebnis, "Neuer Rekord!" if w.punkte > rekord else "Rekord:  %s" % _tausend(rekord), Vector2(460, 730), 46, GUT if w.punkte > rekord else BLASS)
	_auf_tafel(_ergebnis, "OK: noch einmal     Runter: frei weiterfliegen     Zurück: Menü", Vector2(460, 850), 34, BLASS)
	haupt.ergebnisse["rekord"] = maxi(rekord, w.punkte)
	_schlange.clear()
	_nachricht.text = ""
	Klang.effekt("ring", 1.5)
	Eingabe.verwerfen()
	haupt.stereo.ui_neu()
	print("RUNDE-FERTIG %d" % w.punkte)


func _ergebnis_weg() -> void:
	if _ergebnis != null:
		_ergebnis.queue_free()
		_ergebnis = null
		_hud.visible = true
		haupt.stereo.ui_neu()


## Haelt jeden Flug fuer den Diagnosebericht fest.
func _protokoll() -> void:
	if welt.flugzeit < 5.0:
		return
	if Einstellungen.qualitaet == 0 and welt.flugzeit > 20.0 and not automatik:
		haupt.ergebnisse[_flug_stufe] = _schaerfe.merken()
	var liste: Array = haupt.ergebnisse.get("fluege", [])
	liste.append("%s  %d s, %s, %s, Tiefe %d, Schaerfe %s, Verlauf %s | %.1f Bilder/s, zaeh %.1f | %d Punkte, Ringe %d, Asteroiden %d, Kristalle %d, Zusammenstoesse %d" % [
		Time.get_time_string_from_system(), roundi(welt.flugzeit), "3D" if Einstellungen.stereo else "2D", "Cockpit" if Einstellungen.cockpit else "Aussen",
		Einstellungen.tiefe, Einstellungen.QUALITAETEN[Einstellungen.qualitaet], _schaerfe.verlauf, _messung.schnitt(), _messung.ein_prozent(),
		welt.punkte, welt.strecke.treffer, welt.asteroiden, welt.kristalle, welt.zusammenstoesse] + ("" if _haenger.is_empty() else " | Haenger: " + ", ".join(_haenger)))
	haupt.ergebnisse["fluege"] = liste.slice(-12)

extends Seite
## Ein Flug: Anzeige, Pause, Ergebnis. Was dabei passiert, steht in skripte/flug, eine Datei je Mission.

## Hoechstens so lange bleibt das Bild am Anfang schwarz.
const LADEN_MAX := 2.5
## Alle Schriftgroessen des Flugs samt Pause und Ergebnis. Fehlt hier eine, ruckelt es beim ersten Text in dieser Groesse.
const SCHRIFTEN: Array[int] = [26, 28, 30, 31, 34, 36, 38, 40, 44, 46, 50, 52, 54, 58, 62, 64]
const OPTIONEN := preload("res://seiten/optionen.gd")

const EINWEISUNG := preload("res://seiten/einweisung.gd")
## Wo im Bild oben im freien Flug etwas steht: eine schmale Zeile, als Anteil der Bildhoehe.
const ZEILE := Vector2(0.002, 0.116)

var welt: Flugwelt
## Kennung aus skripte/karriere.gd. "orbit" ist die Uebungsrunde ohne Abschnitte.
var mission := "orbit"
## Zwischenstand, ab dem die Mission weitergeht. Leer = von vorn.
var fortsetzen := {}
## Fuer die automatische Pruefung: fliegt von allein.
var automatik := false
var fester_kurs := 0
var _schaerfe: Schaerfe
var _messung := Messung.new()
var _hud := Control.new()
## Nur im freien Flug: wo man ist und wie schnell
var _wo: Label
var _fahrt: Label
var _zeit: Label
var _zeit_geschaltet := 0
var _ring: Label
var _rate: Label
var _nachricht: Label
var _sprecher: Label
var _zusatz: Label
var _funk_grund: ColorRect
var _auftrag: Label
var _auftrag_grund: ColorRect
var _gross_name: Label
var _gross_grund: ColorRect
var _gross: ColorRect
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
var _brille_stumm := 0.0
var _brille_gemeldet := false
## Wartende Meldungen: [Sprecher, Text, Dauer, Farbe]
var _schlange: Array[Array] = []
var _laufend: Array = []
var _gescheitert := false
## Vorbereitung hinter schwarzem Bild: gezaehlte Bilder, Dauer in s, Schrift zum Vorzeichnen.
var _laedt := true
var _lade_bilder := 0
var _lade_zeit := 0.0
var _lade_schrift: Control
var _haenger := PackedStringArray()
var _flug_stufe := ""
## Freier Flug ("frei"): nur eine kleine Zeile oben, dazu eine Auswahl fuer Warp und Landung.
var _erkunden: Erkundung
var _auswahl: Control
var _auswahl_name: Label
var _auswahl_zeile: Label
var _auswahl_satz: Label
var _liste: Zielliste
var _auswahl_nr := 0
## Statt der einfachen Auswahl liegt die Sternkarte ueber dem ganzen Bild.
var _karte: Sternkarte
## Karte der ganzen Milchstrasse, statt der Sternkarte
var _galaxie: Galaxiekarte
## Umlaufbahnen rund um den Planeten oder Stern, bei dem das Schiff ist
var _umlauf: Umlaufkarte
var _auswahl_lage := ""
## Temporegler im freien Flug. Die Fernbedienung meldet nur eine Taste zur Zeit, darum bleibt er nach "OK halten" offen.
var _regler: Control
var _regler_zahl: Label
var _regler_balken: ColorRect
var _regler_rest := 0.0
## Im Weltraum und am Boden braucht das Bild unterschiedlich lange. Darum merkt sich der Flug fuer beide eine eigene Schaerfe
## und schaltet nur im Dunkeln um: "all" und "boden".
var _schaerfen := {}
var _gegend := "all"


func start() -> void:
	add_child(_hud)
	_bauen()
	Eingabe.ok_kurz.connect(_ok_kurz)
	Eingabe.ok_lang.connect(_ok_lang)
	Eingabe.knopf.connect(_knopf)
	Eingabe.controller_weg.connect(_controller_weg)
	Einstellungen.geaendert.connect(_einstellungen)
	haupt.stereo.msaa = Viewport.MSAA_2X
	haupt.stereo.ui_klein = true
	Eingabe.menuetaste = true
	_starten()


func ende() -> void:
	Eingabe.ok_kurz.disconnect(_ok_kurz)
	Eingabe.ok_lang.disconnect(_ok_lang)
	Eingabe.knopf.disconnect(_knopf)
	Eingabe.controller_weg.disconnect(_controller_weg)
	if _optionen != null:
		_optionen.ende()
	Einstellungen.geaendert.disconnect(_einstellungen)
	_protokoll()
	Eingabe.menuetaste = false
	Klang.triebwerk(0.0)
	Klang.musik("")
	welt.queue_free()
	haupt.stereo.msaa = Viewport.MSAA_DISABLED
	haupt.stereo.ui_klein = false
	haupt.stereo.stimmung(0.0, 0.0)


func _starten() -> void:
	if welt != null:
		_protokoll()
		welt.queue_free()
	welt = Karriere.neu(mission, fester_kurs, fortsetzen)
	welt.automatik = automatik
	_erkunden = welt as Erkundung
	welt.kopf = haupt.stereo
	welt.meldung.connect(_melden)
	welt.funk.connect(_funken)
	if welt is Missionsflug:
		(welt as Missionsflug).zwischenstand.connect(_zwischenstand)
	_schlange.clear()
	haupt.stereo.add_sibling(welt)
	haupt.stereo.szene_an = true
	_flug_stufe = _stufe_name()
	_laden_beginnen()
	_schaerfe = Schaerfe.new(haupt.stereo, haupt.ergebnisse.get(_flug_stufe, []))
	_schaerfen = {"all": _schaerfe}
	_gegend = "all"
	_messung.leeren()
	_frei = false
	var anfang: Array[Array] = []
	for z: Array in [] if _erkunden != null else welt.begruessung():
		anfang.append(_eintrag(z[0], z[1], AKZENT if anfang.is_empty() else TEXT))
	_schlange = anfang + _schlange
	_laufend = []
	_gescheitert = false
	_nachricht_rest = 0.0
	_nachricht.text = ""
	_sprecher.text = ""
	if _funk_grund != null:
		_funk_grund.visible = false
	_hud_stand = ""
	Klang.musik(Erkundung.orts_werte(_erkunden.platz)["musik"] if _erkunden != null else Karriere.DATEN[mission]["musik"])


func _stufe_name() -> String:
	# Mit der Versionsnummer, denn eine neue Fassung kann schneller oder langsamer sein.
	return "schaerfe_%s_%s_%s" % [mission, "3d" if Einstellungen.stereo else "2d", Geraet.geraet().get("version", "")]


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
	for gr in SCHRIFTEN:
		var l := text("ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜabcdefghijklmnopqrstuvwxyzäöüß0123456789 .,:!?/+-()„“–›‹", Vector2(20, 20 + gr * 12 % 900), gr, TEXT, 1880)
		l.reparent(_lade_schrift, false)
	haupt.stereo.ui_neu(4)


## Zeichnet hinter dem schwarzen Bild alles einmal und sucht die passende Aufloesung.
func _laden(delta: float) -> void:
	_lade_bilder += 1
	_lade_zeit += delta
	welt.schritt(0.0)
	# Beide Arten von Streifen einmal zeichnen, sonst uebersetzt der Grafikchip die zweite erst im sichtbaren Bild.
	haupt.stereo.ui_streifen = [ZEILE if _erkunden != null else Vector2(0.045, 0.185)]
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
	Brille.geradeaus()
	_messung.leeren()
	_schaerfe.neu_messen()
	haupt.stereo.schleier(0.0)
	Klang.triebwerk(welt.ton())


## Sagt der Ausgabe, wo die Anzeige gerade etwas zeigt.
func _streifen_melden() -> void:
	var s: Array[Vector2] = []
	if _auswahl != null:
		s.append(Vector2(0.0, 1.0))
	elif _erkunden != null:
		s.append(ZEILE)
		if _regler != null:
			s.append(Vector2(0.890, 0.970))
	elif _ergebnis == null:
		s.append(Vector2(0.045, 0.185))
		if _sprecher.text != "":
			s.append(Vector2(0.200, 0.362))
		elif _nachricht.text != "":
			s.append(Vector2(0.220, 0.330))
		s.append(Vector2(0.905, 0.970))
	haupt.stereo.ui_streifen = s


## Merkt sich jeden sichtbaren Haenger mit Zeitpunkt fuer den Diagnosebericht.
func _haenger_merken() -> void:
	if _messung.letztes() > 45.0 and _haenger.size() < 12:
		_haenger.append("%.1f s: %d ms (Stufe %d)" % [welt.zeit, roundi(_messung.letztes()), haupt.stereo.stufe])


func _bauen() -> void:
	if mission == "frei":
		_bauen_klein()
		return
	_ring = _schild("", Vector2(1130, 60), 54, TEXT, 700)
	_ring.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_zusatz = _schild("", Vector2(1130, 128), 40, WARNUNG, 700)
	_zusatz.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rate = _schild("", Vector2(90, 66), 28, BLASS, 380)
	# Dunkler Streifen hinter dem Auftrag, sonst ist er vor hellem Boden nicht zu lesen.
	_auftrag_grund = ColorRect.new()
	_auftrag_grund.color = Color(0.01, 0.02, 0.05, 0.5)
	_hud.add_child(_auftrag_grund)
	_auftrag = _schild("", Vector2(460, 142), 40, Color(1.0, 0.86, 0.45), 1000)
	_auftrag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gross_name = _schild("", Vector2(610, 56), 36, TEXT, 700)
	_gross_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gross_grund = ColorRect.new()
	_gross_grund.color = Color(0.1, 0.16, 0.24, 0.75)
	_gross_grund.position = Vector2(660, 112)
	_gross_grund.size = Vector2(600, 26)
	_hud.add_child(_gross_grund)
	_gross = ColorRect.new()
	_gross.color = Color(1.0, 0.45, 0.20)
	_gross.position = _gross_grund.position + Vector2(4, 4)
	_hud.add_child(_gross)
	_funk_grund = ColorRect.new()
	_funk_grund.color = Color(0.01, 0.02, 0.05, 0.55)
	_funk_grund.position = Vector2(270, 217)
	_funk_grund.size = Vector2(1380, 172)
	_funk_grund.visible = false
	_hud.add_child(_funk_grund)
	_sprecher = _schild("", Vector2(260, 218), 34, AKZENT, 1400)
	_sprecher.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nachricht = _schild("", Vector2(290, 250), 58, TEXT, 1340)
	_nachricht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 2:
		var n: String = ["Schild", "Boost"][i]
		var x := 90.0 + i * 1200.0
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


## Freier Flug: links Ort und Tempo, rechts Entfernung und Ziel, dazwischen kurze Meldungen. Alles klein, damit viel Weltall zu sehen ist.
func _bauen_klein() -> void:
	_wo = _schild("", Vector2(18, 4), 24, TEXT, 560)
	_fahrt = _schild("", Vector2(18, 34), 21, BLASS, 560)
	_zeit = _schild("", Vector2(18, 61), 19, BLASS, 560)
	_ring = _schild("", Vector2(1342, 4), 24, TEXT, 560)
	_zusatz = _schild("", Vector2(1342, 34), 21, BLASS, 560)
	_nachricht = _schild("", Vector2(560, 56), 24, TEXT, 800) # Unter den Pfeilen am oberen Rand
	_rate = _schild("", Vector2(660, 90), 21, BLASS, 600)
	for l: Label in [_ring, _zusatz]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l: Label in [_nachricht, _rate]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for l: Label in [_wo, _fahrt, _zeit, _ring, _zusatz, _nachricht, _rate]:
		l.add_theme_constant_override("outline_size", 6)
	_sprecher = Label.new() # Im freien Flug funkt niemand.
	_hud.add_child(_sprecher)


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
	if _auswahl != null and _auswahl_lage != _erkunden.lage_kurz():
		_auswahl_aus() # Das Schiff ist inzwischen woanders, zum Beispiel im Sinkflug. Die Liste gilt nicht mehr.
	if _auswahl != null:
		var b: Bildfeld = _liste.bild if _liste != null else (_karte.bild if _karte != null else (_galaxie.bild if _galaxie != null else null))
		if b != null and b.nachsehen():
			haupt.stereo.ui_neu()
	if _regler != null:
		_regler_rest = 3.0 if Eingabe.gehalten("ok") else _regler_rest - delta
		if _regler_rest <= 0.0 or _erkunden.phase != Erkundung.FLUG:
			_regler_aus()
	if not automatik:
		_steuern(delta)
	if _ergebnis == null or mission == "orbit":
		welt.schritt(delta)
	_messung.bild()
	_haenger_merken()
	# Im Vorspann bleibt die Aufloesung stehen, ein Wechsel waere dort als Haenger zu sehen.
	if _erkunden != null and _gegend != ("boden" if _erkunden.ebene >= 0 else "all"):
		_gegend_wechseln()
	# Die Karte der Umlaufbahnen zeichnet kein Weltall. Ihre Bildzeit sagt nichts ueber die passende Aufloesung.
	if _umlauf == null and not welt.im_vorspann and not welt.im_abspann and (_erkunden == null or _erkunden._wechsel < 0.0):
		_schaerfe.bild(delta)
	if _galaxie != null and _galaxie.bewegen(delta):
		haupt.stereo.ui_neu(1)
	if _umlauf != null:
		_umlauf.bewegen(delta)
		haupt.stereo.ui_neu(1)
	_streifen_melden()
	var s := welt.himmel
	var sonne := s.visible and s.sonnenfleck.visible
	# Fuellt ein Stern das halbe Bild, braucht es keine Blendung mehr.
	var blende := 0.30 if _erkunden == null else 0.30 * (1.0 - smoothstep(0.04, 0.16, _erkunden.wegweiser.sonne_w)) * (1.0 if _erkunden.system.stern == "sonne" else 0.4 if Sterne.wunder(_erkunden.system.stern) == "" else 0.0)
	haupt.stereo.stimmung(
		clampf((absf(welt.tempo) - absf(welt.reise) * 1.2) / welt.renn, 0.0, 0.6) if Einstellungen.randabdunklung else 0.0,
		pow(clampf(-haupt.stereo.global_basis.z.dot(s.sonne_hier()), 0.0, 1.0), 14.0) * blende * (1.0 if _erkunden == null else _erkunden.sonne_frei()) if sonne else 0.0)
	_nachrichten(delta)
	_brille_pruefen(delta)
	if not _frei and _ergebnis == null and (welt.fertig or welt.gescheitert):
		_ergebnis_zeigen()
	_hud_zeit += delta
	if _hud_zeit >= 0.15:
		_hud_zeit = 0.0
		_hud_zeichnen()


func _gegend_wechseln() -> void:
	_gegend = "boden" if _erkunden.ebene >= 0 else "all"
	if _schaerfen.has(_gegend):
		_schaerfe = _schaerfen[_gegend]
		_schaerfe.weiter()
	else:
		_schaerfe = Schaerfe.new(haupt.stereo, haupt.ergebnisse.get(_flug_stufe + "_" + _gegend, _schaerfe.merken()))
		_schaerfen[_gegend] = _schaerfe
	_messung.leeren()


func _steuern(delta := 1.0 / 60.0) -> void:
	if _auswahl != null:
		# Waehrend der Auswahl fliegt das Schiff ruhig geradeaus.
		welt.stick = false
		welt.eingabe = Vector2.ZERO
		welt.rollen = 0.0
		welt.schub = 0.0
		welt.boost_wunsch = false
		if _erkunden != null:
			_erkunden.gas_stick = 0.0
			_erkunden.gas_sperre = true
		return
	# Im freien Flug stellt das Steuerkreuz des Controllers die Zeit. Gelenkt wird dort nur mit den Sticks.
	welt.stick = Eingabe.stick_lenkt or _erkunden != null and Eingabe.kreuz_am_controller and _erkunden.phase != Erkundung.GELANDET
	if welt.stick:
		var s := Eingabe.sticks()
		welt.eingabe = Vector2(s.x, s.y)
		welt.rollen = s.z
		welt.schub = s.w
	else:
		welt.eingabe = Eingabe.richtung() * Vector2(1, -1 if Einstellungen.hoch_umkehren else 1)
	if _erkunden != null:
		# Hier bestimmt allein der Gas-Stick das Tempo: Mitte = Halt. LT wirkt wie der Stick ganz vorn.
		if _regler != null and not welt.stick:
			welt.eingabe.y = 0.0
		_erkunden.gas_stick = Eingabe.gas() if Eingabe.controller else 0.0
		if _erkunden.gas_stick != 0.0:
			_erkunden.gas_fest = 0
		welt.schub = 0.0
		var tief := Eingabe.boost_tiefe()
		if tief > absf(_erkunden.gas_stick) and _erkunden.gas_stick >= 0.0:
			_erkunden.gas_stick = tief
		welt.boost_wunsch = false
	else:
		welt.boost_wunsch = Eingabe.boost_gehalten()
	if Eingabe.feuer_gehalten() and _ergebnis == null and not welt.im_abspann:
		welt.schuss_von_hand()


func _nachrichten(delta: float) -> void:
	_nachricht_rest -= delta
	if _nachricht_rest > 0.0:
		return
	_laufend = _schlange.pop_front() if not _schlange.is_empty() else []
	var wer: String = "" if _laufend.is_empty() else _laufend[0]
	var was: String = "" if _laufend.is_empty() else _laufend[1]
	if not _laufend.is_empty():
		_nachricht_rest = _laufend[2]
	if was == _nachricht.text and wer == _sprecher.text:
		return
	_sprecher.text = wer
	_nachricht.text = was
	if was != "" and _erkunden != null:
		_nachricht.add_theme_color_override("font_color", _laufend[3])
	elif _erkunden == null:
		_funk_grund.visible = wer != ""
	if was != "" and _erkunden == null:
		# Funk ist laenger und steht darum kleiner, unter dem Namen des Sprechers.
		_nachricht.add_theme_font_size_override("font_size", 58 if wer == "" else 44)
		_nachricht.position.y = 250 if wer == "" else 260
		_nachricht.add_theme_color_override("font_color", _laufend[3])
		if wer != "":
			Klang.effekt("klick", 1.8)
	haupt.stereo.ui_neu(2)


static func _eintrag(wer: String, was: String, farbe: Color) -> Array:
	return [wer, was, 1.7 + was.length() * (0.058 if wer != "" else 0.045), farbe]


## Kommt laenger nichts von der Brille, steht einmal kurz da, woran es liegt. Sonst wuesste niemand, warum der Blick stehen bleibt.
func _brille_pruefen(delta: float) -> void:
	if not Einstellungen.umsehen:
		return
	if Brille.verbunden():
		if _brille_gemeldet:
			_melden("Brille wieder da", "gut")
		_brille_stumm = 0.0
		_brille_gemeldet = false
		return
	_brille_stumm += delta
	if _brille_stumm > 3.0 and not _brille_gemeldet:
		_brille_gemeldet = true
		_melden("Umsehen: %s" % Brille.status(), "warnung")


## Kurze Meldungen zu einem Ereignis kommen sofort. Ein unterbrochener Funkspruch laeuft danach weiter.
func _melden(t: String, art: String) -> void:
	if _erkunden != null and t == _nachricht.text:
		_nachricht_rest = 1.8 # Steht schon da.
		return
	if not _laufend.is_empty() and _nachricht_rest > 1.2 and _laufend[0] != "":
		_laufend[2] = _nachricht_rest + 0.6
		_schlange.push_front(_laufend)
	_schlange.push_front(["", t, 1.8, {"gut": GUT, "warnung": WARNUNG, "schlecht": SCHLECHT}.get(art, TEXT)])
	_laufend = []
	_nachricht_rest = 0.0


func _funken(wer: String, was: String) -> void:
	# Zu alte Sprueche passen nicht mehr zum Geschehen.
	while _schlange.size() > 3:
		_schlange.pop_front()
	_schlange.append(_eintrag(wer, was, TEXT))


func _zwischenstand(stand: Dictionary) -> void:
	fortsetzen = stand
	if not automatik:
		Spielstand.zwischenstand_setzen(mission, stand)


## Die Oberflaeche kostet beim Neuzeichnen Zeit, darum nur bei sichtbarer Aenderung.
func _hud_zeichnen() -> void:
	var rate := ""
	if Einstellungen.bildrate_zeigen:
		var a := haupt.stereo.aufloesung()
		_messung.kuerzen()
		rate = "%d Bilder/s   %d x %d" % [roundi(_messung.schnitt() / 2.0) * 2, a.x, a.y]
	var rechts := welt.anzeige()
	if _erkunden != null:
		var neu := [_erkunden.ortsname(), _erkunden.tempo_jetzt(), rechts[0], rechts[1], rate, _erkunden.zeit_worte() if Eingabe.controller else ""]
		if str(neu) != _hud_stand:
			_hud_stand = str(neu)
			for i in neu.size():
				([_wo, _fahrt, _ring, _zusatz, _rate, _zeit][i] as Label).text = neu[i]
			haupt.stereo.ui_neu(1)
		return
	var werte := [snappedf(welt.schild, 0.02), snappedf(welt.boost, 0.04)]
	var gross := welt.grosser_balken()
	var auftrag := welt.auftrag()
	var film := welt.im_vorspann or welt.im_abspann
	var stand := "%s|%s|%s|%s|%s|%s" % [werte, film, rechts, rate, gross, auftrag]
	if stand == _hud_stand:
		return
	_hud_stand = stand
	_ring.text = rechts[0]
	_zusatz.text = rechts[1]
	_rate.text = rate
	_auftrag.text = auftrag
	var breit := _auftrag.get_theme_font("font").get_string_size(auftrag, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 44.0
	_auftrag_grund.size = Vector2(breit, 56)
	_auftrag_grund.position = Vector2(960.0 - breit / 2.0, 142)
	_auftrag_grund.visible = auftrag != "" and not film
	for l: Control in [_ring, _zusatz, _rate, _auftrag]:
		l.visible = not film
	for l: Control in [_gross_name, _gross_grund, _gross]:
		l.visible = not film and not gross.is_empty()
	if not gross.is_empty():
		_gross_name.text = gross[0]
		_gross.size = Vector2(592.0 * clampf(gross[1], 0.0, 1.0), 18)
	for b in _balkenteile:
		b.visible = not film
	var i := 0
	for n: String in _balken:
		var b: ColorRect = _balken[n]
		b.size.x = 372.0 * werte[i]
		b.color = [SCHLECHT if welt.schild < 0.3 else GUT, WARNUNG][i]
		i += 1
	haupt.stereo.ui_neu(1)


func _knopf(n: String) -> void:
	if n == "menue" and _pause != null:
		_pause_aus()
		return
	if _pause != null or _ergebnis != null or _laedt or welt.im_vorspann or welt.im_abspann:
		return
	if n == "menue":
		if _erkunden == null:
			_pause_an()
		elif _auswahl != null:
			_auswahl_aus()
		else:
			_auswahl_an()
	elif n == "x":
		Einstellungen.verstellen("umsehen", 1)
		Klang.effekt("klick", 1.2 if Einstellungen.umsehen else 0.9)
		_brille_stumm = 0.0
		_brille_gemeldet = false
		_melden("Umsehen an" if Einstellungen.umsehen else "Umsehen aus", "")
		print("UMSEHEN %s" % ("AN" if Einstellungen.umsehen else "AUS"))
	elif _erkunden != null and n == "rb":
		_sternkarten()
	elif _erkunden != null and n == "y":
		Einstellungen.verstellen("pfeile", 1)
		Klang.effekt("klick", 1.2 if Einstellungen.pfeile else 0.9)
		print("PFEILE %s" % ("AN" if Einstellungen.pfeile else "AUS"))
	elif _erkunden != null and n == "ansicht":
		_umlaufbahnen()
	elif n in ["lb", "y", "ansicht"]:
		Einstellungen.verstellen("ansicht", 1)


func _controller_weg() -> void:
	_regler_aus()
	_auswahl_aus()
	if _pause == null and _ergebnis == null and not automatik:
		_pause_an()


func _ok_kurz() -> void:
	if _pause != null or _ergebnis != null or _laedt:
		return
	if _erkunden != null:
		if _regler != null:
			Klang.effekt("klick", 1.6)
			_regler_aus()
		elif _auswahl == null and not _erkunden.ok_tat().is_empty() and (Eingabe.controller or _erkunden.anvisiert() != ""):
			# OK tut gleich das Naheliegende: Warp zum anvisierten Ziel, hinab, landen oder abheben.
			Klang.effekt("klick", 1.6)
			_ziel_nehmen(_erkunden.ok_tat()[0])
		elif _auswahl == null:
			# Mit dem Controller oeffnet nur die Menuetaste die Auswahl. Die Fernbedienung hat keine.
			if not Eingabe.controller:
				_auswahl_an()
		else:
			_auswahl_nehmen()
		return
	if welt.im_vorspann:
		if welt.zeit > 1.0:
			haupt.stereo.schleier(0.0)
			welt.vorspann_ueberspringen()
		return
	welt.schuss_von_hand()


func _ok_lang(an: bool) -> void:
	if an and _erkunden != null and _pause == null and not _laedt and _auswahl == null and _regler == null and _erkunden.phase == Erkundung.FLUG and Eingabe.letzte_taste != 96: # Mit dem Controller gibt der Stick Gas.
		_regler_an()


func aktion(n: String) -> void:
	if _laedt:
		return
	if _optionen != null:
		_optionen.aktion(n)
	elif _pause != null:
		_pause_aktion(n)
	elif _ergebnis != null and _ergebnis.visible:
		if n == "ok":
			Klang.effekt("klick")
			_ergebnis_weg()
			if not _gescheitert:
				fortsetzen = {}
			_starten()
		elif n == "runter" and mission == "orbit":
			_ergebnis_weg()
			_frei = true
			_hud_stand = ""
		elif n == "zurueck":
			_verlassen()
	elif _auswahl != null:
		if n == "zurueck":
			_auswahl_aus()
		elif _galaxie != null:
			_galaxie.schritt(n)
			haupt.stereo.ui_neu(1)
		elif _umlauf != null: # Die Sticks drehen hier den Blick.
			if not Eingabe.vom_stick and _umlauf.schritt(n):
				Klang.effekt("klick", 0.7 + 0.05 * _umlauf.stufe if n in ["hoch", "runter"] else 1.0)
		elif n in Eingabe.RICHTUNGEN:
			_auswahl_nr = _karte.nachbar(_auswahl_nr, n) if _karte != null else _liste.nachbar(_auswahl_nr, n)
			Klang.effekt("klick")
			_auswahl_zeichnen()
	elif _erkunden != null and n in Eingabe.RICHTUNGEN and Eingabe.kreuz_am_controller:
		# Mit den Sticks fliegt man nur. Wer das Steuerkreuz haelt, schaltet gemaechlich weiter.
		if not Eingabe.vom_stick and (Eingabe.dauer(n) < 0.1 or Time.get_ticks_msec() - _zeit_geschaltet >= 230):
			_zeit_geschaltet = Time.get_ticks_msec()
			_zeit_schalten(n)
	elif _regler != null and n in ["hoch", "runter", "zurueck"]:
		if n == "zurueck":
			_regler_aus()
		elif not Eingabe.stick_lenkt:
			_regler_rest = 3.0
			if _erkunden.tempo_stufe(1 if n == "hoch" else -1):
				Klang.effekt("klick", 0.8 + 0.09 * absi(_erkunden.gas_fest))
			_regler_zeichnen()
	elif n == "zurueck" and _erkunden != null and Eingabe.letzte_taste == 97: # B am Controller oeffnet im freien Flug kein Menue.
		Brille.geradeaus()
	elif n == "zurueck":
		_pause_an()


# ---------------------------------------------------------------- Freier Flug: Zeit

## Hoch = die Zeit laeuft schneller, Runter = langsamer, Links oder Rechts = wieder normal.
func _zeit_schalten(n: String) -> void:
	if not _erkunden.zeit_frei():
		return
	if n in ["links", "rechts"]:
		_erkunden.zeit_normal()
		Klang.effekt("klick", 1.0)
	elif _erkunden.zeit_schalten(1 if n == "hoch" else -1):
		Klang.effekt("klick", 0.8 + 0.12 * _erkunden.zeitstufe)
	print("ZEIT %d" % _erkunden.zeitstufe)


# ---------------------------------------------------------------- Freier Flug: Tempo

func _regler_an() -> void:
	_regler = Control.new()
	_hud.add_child(_regler)
	_regler_zahl = _auf_tafel(_regler, "", Vector2(660, 966), 30, Color.WHITE, 600)
	_regler_zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hinten := ColorRect.new()
	hinten.color = Color(0.1, 0.16, 0.24, 0.8)
	hinten.position = Vector2(760, 1016)
	hinten.size = Vector2(400, 12)
	_regler.add_child(hinten)
	_regler_balken = ColorRect.new()
	_regler_balken.position = Vector2(960, 1018)
	_regler.add_child(_regler_balken)
	var strich := ColorRect.new()
	strich.color = Color.WHITE
	strich.position = Vector2(958, 1012)
	strich.size = Vector2(4, 20)
	_regler.add_child(strich)
	_regler_rest = 3.0
	Klang.effekt("klick", 1.3)
	_regler_zeichnen()
	print("TEMPO-AN")


func _regler_zeichnen() -> void:
	if _regler == null:
		return
	_regler_zahl.text = _erkunden.tempo_text()
	# Links vom Strich geht es rueckwaerts.
	var bis := 19.8 * _erkunden.gas_fest
	_regler_balken.position.x = 960.0 + minf(0.0, bis)
	_regler_balken.size = Vector2(absf(bis), 8)
	_regler_balken.color = AKZENT if _erkunden.gas_fest >= 0 else WARNUNG
	haupt.stereo.ui_neu()


func _regler_aus() -> void:
	if _regler == null:
		return
	_regler.queue_free()
	_regler = null
	haupt.stereo.ui_neu()
	print("TEMPO %d" % _erkunden.gas_fest)


# ---------------------------------------------------------------- Freier Flug: Warp, Sinkflug, Landung

func _auswahl_an() -> void:
	if _erkunden.wahl().is_empty():
		return # Mitten im Warp oder beim Landen gibt es nichts zu waehlen.
	_regler_aus()
	_auswahl = Control.new()
	_hud.add_child(_auswahl)
	if _erkunden.umlauf != "":
		_umlauf = Umlaufkarte.new()
		_auswahl.add_child(_umlauf)
		_umlauf.fuellen(_erkunden, _erkunden.umlauf)
		haupt.stereo.szene_an = false # Das Weltall dahinter ist ganz verdeckt und muss nicht gezeichnet werden.
		_auswahl_lage = _erkunden.lage_kurz()
		Klang.effekt("klick", 1.3)
		haupt.stereo.ui_neu()
		print("UMLAUF-AN %s %s" % [_erkunden.umlauf, _umlauf._mitte])
		return
	if _erkunden.galaxiekarte:
		_galaxie = Galaxiekarte.new()
		_auswahl.add_child(_galaxie)
		_galaxie.fuellen(_erkunden)
		_auswahl_lage = _erkunden.lage_kurz()
		Klang.effekt("klick", 1.3)
		haupt.stereo.ui_neu()
		print("GALAXIE-AN")
		return
	if not _erkunden.sternliste:
		_liste = Zielliste.new()
		_auswahl.add_child(_liste)
		_liste.fuellen(_erkunden)
	else:
		_karte = Sternkarte.new()
		_auswahl.add_child(_karte)
		_karte.fuellen(_erkunden.wahl_kennungen(), _erkunden.system.stern)
		_auswahl_name = _auf_tafel(_auswahl, "", Vector2(690, 756), 54, Color.WHITE, 1140)
		_auswahl_zeile = _auf_tafel(_auswahl, "", Vector2(690, 826), 34, AKZENT, 1140)
		_auswahl_satz = _auf_tafel(_auswahl, "", Vector2(690, 880), 31, TEXT, 1140)
		_auf_tafel(_auswahl, "OK: Warp dorthin     B: schließen     RB: Karte der Milchstraße" if Eingabe.controller else "Steuerkreuz: Ziel ansehen     OK: Warp dorthin     Zurück: schließen", Vector2(690, 984), 31, BLASS, 1140)
	_auswahl_nr = _erkunden.vorauswahl()
	_auswahl_lage = _erkunden.lage_kurz()
	Klang.effekt("klick", 1.3)
	_auswahl_zeichnen()
	print("AUSWAHL-AN %d" % _auswahl_nr) # Die Nummer braucht der Emulatortest, um zum ersten Eintrag zu blaettern.


## RB: erst die Sternkarte, beim naechsten Druck die Karte der Milchstrasse, dann wieder die Sternkarte.
func _sternkarten() -> void:
	var karte := "milchstrasse" if _karte != null else "sterne"
	_auswahl_aus()
	if _erkunden.wahl().is_empty():
		return # Mitten im Warp oder beim Landen
	_erkunden.waehlen(karte)
	_auswahl_an()


## Taste mit den zwei Quadraten: erst die Monde dieses Planeten, dann die Planeten des Sterns, dann wieder zu.
func _umlaufbahnen() -> void:
	var l := Umlaufkarte.moeglich(_erkunden)
	var nr := l.find(_umlauf.ansicht) + 1 if _umlauf != null else 0
	_auswahl_aus()
	if nr < l.size() and not _erkunden.wahl().is_empty():
		_erkunden.umlauf = l[nr]
		_auswahl_an()


func _auswahl_zeichnen() -> void:
	var w := _erkunden.wahl()
	if w.is_empty():
		_auswahl_aus()
		return
	_auswahl_nr = posmod(_auswahl_nr, w.size())
	if _liste != null:
		_liste.zeigen(_auswahl_nr)
	else:
		_karte.zeigen(_auswahl_nr)
		_auswahl_name.text = (w[_auswahl_nr][1] as String).trim_prefix("Warp:  ")
		_auswahl_zeile.text = w[_auswahl_nr][2]
		_auswahl_satz.text = Erkundung.orts_werte(_karte.ziele[_auswahl_nr][0])["fakt"]
	haupt.stereo.ui_neu()


func _auswahl_nehmen() -> void:
	if _galaxie != null:
		var ziel := "warp:" + _galaxie.ziel
		_auswahl_aus()
		if ziel != "warp:" + _erkunden.system.stern:
			Klang.effekt("klick", 1.6)
			_ziel_nehmen(ziel)
		return
	if _umlauf != null:
		var tat := _umlauf.tat()
		if tat != "":
			_auswahl_aus()
			Klang.effekt("klick", 1.6)
			_ziel_nehmen(tat)
		return
	var w := _erkunden.wahl()
	var nr := _auswahl_nr
	_auswahl_aus()
	if nr < w.size():
		if w[nr][0] == "pause":
			_pause_an()
			return
		if w[nr][0] in ["sterne", "milchstrasse", "umlauf"]: # Eine Karte geht auf
			_erkunden.waehlen(w[nr][0])
			_auswahl_an()
			return
		Klang.effekt("klick", 1.6)
		_ziel_nehmen(w[nr][0])


func _ziel_nehmen(id: String) -> void:
	if not id in ["landen", "abheben"]:
		# Was der Bordcomputer zum alten Ort sagen wollte, passt nicht mehr.
		_schlange.clear()
		_laufend = []
		_nachricht_rest = 0.0
	_erkunden.waehlen(id)


func _auswahl_aus() -> void:
	if _auswahl == null:
		return
	_auswahl.queue_free()
	_auswahl = null
	_karte = null
	_galaxie = null
	if _umlauf != null:
		_umlauf = null
		haupt.stereo.szene_an = true
	_liste = null
	_erkunden.sternliste = false
	_erkunden.galaxiekarte = false
	_erkunden.umlauf = ""
	_erkunden.gas_sperre = true
	# Eine noch gedrueckte Richtung soll nicht gleich lenken.
	Eingabe.verwerfen()
	haupt.stereo.ui_neu()


func _verlassen() -> void:
	if _erkunden != null:
		haupt.menue()
		return
	# Nach einem Erfolg zurueck zur Karte, dort ist vielleicht etwas Neues offen.
	if _ergebnis != null and not _gescheitert:
		if mission != "orbit":
			haupt.karte_wahl = Karriere.naechste()
		haupt.karte()
		return
	var e: Seite = EINWEISUNG.new()
	e.mission = mission
	haupt.oeffnen(e)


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
	if welt.auftrag() != "" and _erkunden == null:
		_auf_tafel(_pause, "Auftrag:  " + welt.auftrag(), Vector2(460, 775), 40, WARNUNG)
	_auf_tafel(_pause, "Steuerkreuz: wählen     OK: bestätigen     Zurück: weiter", Vector2(460, 850), 34, BLASS)
	_hud.visible = false
	Klang.triebwerk(0.0)
	_pause_zeichnen()
	print("PAUSE-AN")


func _pause_zeichnen() -> void:
	var e := ["Weiter", "Ansicht:  %s" % Einstellungen.ANSICHTEN[Einstellungen.ansicht], "Einstellungen", "Warp und Landung" if _erkunden != null else ("Ab hier neu versuchen" if not fortsetzen.is_empty() else "Neu starten"), "Flug verlassen" if mission in ["orbit", "frei"] else "Mission verlassen"]
	for i in e.size():
		_pause_zeilen[i].text = ("›  " if i == _pause_wahl else "    ") + e[i]
		_pause_zeilen[i].add_theme_color_override("font_color", Color.WHITE if i == _pause_wahl else BLASS)
	haupt.stereo.ui_neu()


func _pause_aus() -> void:
	_pause.queue_free()
	_pause = null
	_hud.visible = true
	Eingabe.verwerfen()
	Brille.geradeaus()
	_messung.leeren()
	_schaerfe.uebernehmen()
	if _erkunden == null or _erkunden.phase != Erkundung.GELANDET:
		Klang.triebwerk(welt.ton())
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
				Einstellungen.verstellen("ansicht", 1)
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
				if _erkunden != null:
					_pause_aus()
					_auswahl_an()
					return
				_ergebnis_weg()
				_starten()
				_pause_aus()
				return
			4:
				_verlassen()
				return
	_pause_zeichnen()


func _optionen_weg() -> void:
	_optionen.ende()
	_optionen.queue_free()
	_optionen = null
	_pause.visible = true
	_pause_zeichnen()


func _einstellungen() -> void:
	_schaerfe.uebernehmen()
	_hud_stand = ""


# ---------------------------------------------------------------- Ergebnis

func _ergebnis_zeigen() -> void:
	var e := welt.ergebnis()
	_gescheitert = welt.gescheitert
	_hud.visible = false
	_ergebnis = _tafel()
	haupt.stereo.schleier(0.0)
	haupt.stereo.ui_streifen = []
	_schlange.clear()
	_laufend = []
	_nachricht.text = ""
	_sprecher.text = ""
	Klang.triebwerk(0.0)
	if _gescheitert:
		_auf_tafel(_ergebnis, e["titel"], Vector2(460, 165), 64, SCHLECHT)
		_auf_tafel(_ergebnis, e["grund"], Vector2(460, 320), 50, TEXT)
		_auf_tafel(_ergebnis, "Du kannst es ab hier sofort noch einmal versuchen:", Vector2(460, 460), 44, BLASS)
		_auf_tafel(_ergebnis, Karriere.abschnitte(mission)[(welt as Missionsflug).abschnitt], Vector2(460, 530), 54, WARNUNG)
		_auf_tafel(_ergebnis, "Tipp: Die Schwierigkeit lässt sich vor dem Start der Mission ändern.", Vector2(460, 660), 38, BLASS)
		_auf_tafel(_ergebnis, "OK: noch einmal ab hier     Zurück: Mission verlassen", Vector2(460, 850), 34, BLASS)
		Klang.effekt("warnung", 0.7)
	else:
		var zeilen: Array = e["zeilen"]
		_auf_tafel(_ergebnis, "%s:  geschafft!" % e["titel"], Vector2(460, 165), 62, GUT)
		for i in zeilen.size():
			_auf_tafel(_ergebnis, zeilen[i][0], Vector2(460, 290 + i * 62), 44, BLASS, 560)
			_auf_tafel(_ergebnis, zeilen[i][1], Vector2(1040, 290 + i * 62), 44, TEXT, 480)
		if not automatik and Spielstand.abschliessen(mission, (welt as Missionsflug).entdeckungen if welt is Missionsflug else []):
			var frei := PackedStringArray()
			for n in Karriere.nachfolger(mission):
				frei.append(Karriere.DATEN[n]["ort"])
			if not frei.is_empty():
				_auf_tafel(_ergebnis, "Neue Mission frei:  %s" % " und ".join(frei), Vector2(460, 790), 40, WARNUNG)
			elif mission == Karriere.FOLGE[-1]:
				_auf_tafel(_ergebnis, "Alle Missionen geschafft!", Vector2(460, 790), 40, WARNUNG)
		_auf_tafel(_ergebnis, "OK: noch einmal     Runter: frei weiterfliegen     Zurück: Karte" if mission == "orbit" else "OK: noch einmal von vorn     Zurück: Karte", Vector2(460, 886), 34, BLASS)
		Klang.effekt("bergung", 0.8)
	Eingabe.verwerfen()
	haupt.stereo.ui_neu()
	print("RUNDE-FERTIG")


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
		for g: String in _schaerfen:
			haupt.ergebnisse[_flug_stufe + ("" if g == "all" else "_" + g)] = (_schaerfen[g] as Schaerfe).merken()
	var liste: Array = haupt.ergebnisse.get("fluege", [])
	liste.append("%s  %s  %d s, %s, %s, Tiefe %d, Schaerfe %s, Verlauf %s | %.1f Bilder/s, zaeh %.1f | Ringe %d, Asteroiden %d, Kristalle %d, Zusammenstoesse %d" % [
		Time.get_time_string_from_system(), mission, roundi(welt.flugzeit), "3D" if Einstellungen.stereo else "2D", ["Aussen", "Frei"][Einstellungen.ansicht],
		Einstellungen.tiefe, Einstellungen.QUALITAETEN[Einstellungen.qualitaet], _schaerfe.verlauf, _messung.schnitt(), _messung.ein_prozent(),
		welt.ringe_getroffen, welt.asteroiden, welt.kristalle, welt.zusammenstoesse] + ("" if welt.loopings == 0 else ", Loopings %d" % welt.loopings) + ("" if welt.notiz() == "" else " | " + welt.notiz()) + ("" if _haenger.is_empty() else " | Haenger: " + ", ".join(_haenger)))
	haupt.ergebnisse["fluege"] = liste.slice(-12)

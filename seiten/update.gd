extends Seite
## Sucht auf GitHub nach einer neueren Version, laedt sie und uebergibt sie an Androids Installationsdialog.
## Ins Internet geht es nur, solange diese Seite offen ist. Android selbst nimmt nur APKs mit demselben Signaturschluessel an.

const QUELLE := "https://api.github.com/repos/U-Mike/Weltraumspiel/releases/latest"
const PAKET := "de.weltraumspiel.pilot"
const ORDNER := "user://update"
const DATEI := ORDNER + "/update.apk"
const TEIL := DATEI + ".teil"
const HAPPEN := 2 * 1024 * 1024
## So viele Sekunden ohne neue Daten gelten als abgerissene Verbindung.
const STILLSTAND := 30.0

## Nur die Pruefung am PC setzt hier etwas anderes ein.
var quelle := QUELLE
var meine_version := ""
## "sucht", "aktuell", "gefunden", "laedt", "prueft", "bereit" oder "fehler"
var zustand := ""

var _neu := {}
var _versuch := 1
var _abruf: HTTPRequest
var _geladen := 0
var _still := 0.0
var _takt := 0.0
var _datei: FileAccess
var _pruefsumme: HashingContext
var _neueste: Label
var _status: Label
var _hilfe: Label
var _taste: Label
var _balken_grund: ColorRect
var _balken: ColorRect


## Loescht eine heruntergeladene APK, sobald sie installiert ist, und Reste abgebrochener Downloads.
static func aufraeumen() -> void:
	if FileAccess.file_exists(TEIL):
		DirAccess.remove_absolute(TEIL)
	if FileAccess.file_exists(DATEI) and fertige_version(str(Geraet.geraet().get("version", ""))) == "":
		DirAccess.remove_absolute(DATEI)


## Version der bereits geladenen APK, falls sie brauchbar und neuer als "als" ist, sonst leer.
static func fertige_version(als: String) -> String:
	if not FileAccess.file_exists(DATEI):
		return ""
	var i := Geraet.apk_info(DATEI)
	var v := str(i.get("version", ""))
	return v if i.get("paket", "") == PAKET and neuer(v, als) else ""


## Vergleicht "0.1.9" und "0.1.22" Zahl fuer Zahl.
static func neuer(a: String, b: String) -> bool:
	var x := a.trim_prefix("v").split(".")
	var y := b.trim_prefix("v").split(".")
	for i in maxi(x.size(), y.size()):
		var p := x[i].to_int() if i < x.size() else 0
		var q := y[i].to_int() if i < y.size() else 0
		if p != q:
			return p > q
	return false


func start() -> void:
	if meine_version == "":
		meine_version = str(Geraet.geraet().get("version", ""))
	kopf("Update", "")
	zeile(0, "Installiert", meine_version, TEXT, 190.0)
	_neueste = zeile(1, "Neueste Version", "", TEXT, 190.0)
	_status = text("", Vector2(RAND, 390), 54)
	_balken_grund = ColorRect.new()
	_balken_grund.color = Color(0.12, 0.18, 0.28)
	_balken_grund.position = Vector2(RAND, 490)
	_balken_grund.size = Vector2(BREITE, 34)
	add_child(_balken_grund)
	_balken = ColorRect.new()
	_balken.color = AKZENT
	_balken.position = _balken_grund.position
	_balken.size = Vector2(0, 34)
	add_child(_balken)
	_hilfe = text("", Vector2(RAND, 580), 42, BLASS)
	_taste = text("", Vector2(RAND, 985), 36, BLASS)
	_suchen()


func ende() -> void:
	_abbrechen()


func aktion(n: String) -> void:
	if n == "zurueck":
		var o: Seite = load("res://seiten/optionen.gd").new()
		o.zurueck = haupt.menue
		o.beim_update = true
		haupt.oeffnen(o)
	elif n == "ok":
		Klang.effekt("klick")
		match zustand:
			"gefunden": _laden()
			"bereit": _installieren()
			"fehler", "aktuell": _suchen()


func _setzen(z: String, was: String, hilfe := "", farbe := TEXT) -> void:
	zustand = z
	_status.text = was
	_status.add_theme_color_override("font_color", farbe)
	_hilfe.text = hilfe
	_balken_grund.visible = z in ["laedt", "prueft"]
	_balken.visible = _balken_grund.visible
	_taste.text = {"gefunden": "OK: herunterladen     Zurück: Einstellungen", "bereit": "OK: installieren     Zurück: Einstellungen",
		"laedt": "Zurück: abbrechen", "prueft": "Zurück: abbrechen", "sucht": "Zurück: Einstellungen"}.get(z, "OK: noch einmal suchen     Zurück: Einstellungen")
	haupt.stereo.ui_neu()
	print("UPDATE-%s %s" % [z.to_upper(), was])


func _abbrechen() -> void:
	if _abruf != null:
		_abruf.cancel_request()
		_abruf.queue_free()
		_abruf = null
	_datei = null
	if FileAccess.file_exists(TEIL):
		DirAccess.remove_absolute(TEIL)


func _fehler(was: String, hilfe: String) -> void:
	_abbrechen()
	_setzen("fehler", was, hilfe, WARNUNG)


func _anfrage(fertig: Callable) -> HTTPRequest:
	_abbrechen()
	_abruf = HTTPRequest.new()
	# Ohne eigenen Thread: Sonst wartet ein Abbruch auf das Netz und die App steht so lange still.
	_abruf.request_completed.connect(fertig)
	add_child(_abruf)
	return _abruf


# ---------------------------------------------------------------- Suchen

func _suchen(versuch := 1) -> void:
	_versuch = versuch
	_neueste.text = ""
	_setzen("sucht", "Suche nach einer neuen Version …")
	var h := _anfrage(_gefunden)
	h.timeout = 20.0
	if h.request(quelle, ["Accept: application/vnd.github+json", "User-Agent: Weltraumspiel"]) != OK:
		_gefunden.call_deferred(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())


func _gefunden(ergebnis: int, code: int, _kopfzeilen: PackedStringArray, inhalt: PackedByteArray) -> void:
	if ergebnis != HTTPRequest.RESULT_SUCCESS and _versuch < 3:
		# Kurze Aussetzer im WLAN sind haeufig. Erst nach drei Versuchen gilt es als Fehler.
		print("UPDATE-NOCHMAL Ergebnis %d" % ergebnis)
		var meiner := _versuch
		await get_tree().create_timer(1.5).timeout
		if zustand == "sucht" and _versuch == meiner:
			_suchen(meiner + 1)
		return
	_neu = {}
	if ergebnis == HTTPRequest.RESULT_SUCCESS and code == 200:
		var w: Variant = JSON.parse_string(inhalt.get_string_from_utf8())
		if w is Dictionary and w.get("assets") is Array:
			for a: Variant in w["assets"]:
				if a is Dictionary and str(a.get("name", "")) == "Weltraumspiel.apk":
					_neu = {"version": str(w.get("tag_name", "")).trim_prefix("v"), "adresse": str(a.get("browser_download_url", "")),
						"groesse": int(a.get("size", 0)), "sha256": str(a.get("digest", "")).trim_prefix("sha256:")}
	# Eine schon geladene Version laesst sich auch ohne Internet installieren.
	var da := fertige_version(meine_version)
	if da != "" and (_neu.is_empty() or not neuer(_neu["version"], da)):
		_bereit(da)
	elif _neu.is_empty():
		if ergebnis != HTTPRequest.RESULT_SUCCESS:
			_fehler("Keine Verbindung zum Internet", "Bitte prüfe das WLAN in den Einstellungen des Pocket TV. Zum Spielen brauchst du kein Internet.")
		elif code in [403, 429]:
			_fehler("Zu viele Anfragen", "Der Server macht gerade eine Pause. Bitte versuche es in einer Stunde noch einmal.")
		else:
			_fehler("Der Server antwortet nicht richtig (Code %d)" % code, "Bitte versuche es später noch einmal.")
	else:
		_neueste.text = "%s   (%d MB)" % [_neu["version"], ceili(_neu["groesse"] / 1e6)]
		if neuer(_neu["version"], meine_version):
			_setzen("gefunden", "Eine neue Version ist da.", "Dein Spielstand und deine Einstellungen bleiben erhalten.", GUT)
		else:
			_setzen("aktuell", "Du hast die neueste Version.", "", GUT)


# ---------------------------------------------------------------- Laden und pruefen

func _laden() -> void:
	DirAccess.make_dir_recursive_absolute(ORDNER)
	if FileAccess.file_exists(DATEI):
		DirAccess.remove_absolute(DATEI)
	# Platz fuer den Download und fuer Androids Kopie beim Installieren.
	var frei := DirAccess.open(ORDNER).get_space_left()
	var noetig: int = _neu["groesse"] * 2 + 50000000
	if frei > 0 and frei < noetig:
		_fehler("Zu wenig freier Speicher", "Es fehlen etwa %d MB. Bitte lösche eine App oder Dateien, die du nicht mehr brauchst." % ceili((noetig - frei) / 1e6))
		return
	_geladen = 0
	_still = 0.0
	_setzen("laedt", "Lade Version %s …" % _neu["version"], "Bitte diese Seite offen lassen.")
	var h := _anfrage(_geladen_fertig)
	h.download_file = TEIL
	h.download_chunk_size = 524288
	h.accept_gzip = false
	if h.request(_neu["adresse"], ["User-Agent: Weltraumspiel"]) != OK:
		_geladen_fertig.call_deferred(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())


func _process(delta: float) -> void:
	if zustand == "laedt" and _abruf != null:
		var n := _abruf.get_downloaded_bytes()
		_still = 0.0 if n != _geladen else _still + delta
		_geladen = n
		if _still > STILLSTAND:
			_geladen_fertig(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())
			return
		_takt += delta
		if _takt > 0.25:
			_takt = 0.0
			_status.text = "Lade Version %s …   %d von %d MB" % [_neu["version"], roundi(n / 1e6), ceili(_neu["groesse"] / 1e6)]
			_balken.size.x = BREITE * clampf(float(n) / maxf(_neu["groesse"], 1.0), 0.0, 1.0)
			haupt.stereo.ui_neu()
	elif zustand == "prueft" and _datei != null:
		# In kleinen Happen, damit die App dabei nicht stehen bleibt.
		var stueck := _datei.get_buffer(HAPPEN)
		if not stueck.is_empty():
			_pruefsumme.update(stueck)
		if _datei.get_position() >= _datei.get_length() or stueck.is_empty():
			_geprueft(_pruefsumme.finish().hex_encode())


func _geladen_fertig(ergebnis: int, code: int, _kopfzeilen: PackedStringArray, _inhalt: PackedByteArray) -> void:
	if ergebnis != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fehler("Der Download ist abgebrochen", "Bitte prüfe das WLAN und versuche es noch einmal.")
		return
	_abruf.queue_free()
	_abruf = null
	_balken.size.x = BREITE
	_setzen("prueft", "Prüfe die Datei …")
	_pruefsumme = HashingContext.new()
	_pruefsumme.start(HashingContext.HASH_SHA256)
	_datei = FileAccess.open(TEIL, FileAccess.READ)
	if _datei == null:
		_kaputt()


func _kaputt() -> void:
	_fehler("Die Datei ist beschädigt angekommen", "Sie wurde gelöscht. Bitte lade sie noch einmal.")


func _geprueft(summe: String) -> void:
	var laenge := _datei.get_length()
	_datei = null
	if laenge != _neu["groesse"] or (_neu["sha256"] != "" and summe != _neu["sha256"]):
		_kaputt()
		return
	DirAccess.rename_absolute(TEIL, DATEI)
	var v := fertige_version(meine_version)
	if v == "":
		DirAccess.remove_absolute(DATEI)
		_kaputt()
	else:
		_bereit(v)


# ---------------------------------------------------------------- Installieren

func _bereit(v: String) -> void:
	_neueste.text = v
	var hilfe := "Drücke OK und wähle dann „Installieren“ (zuerst ist oft „Abbrechen“ markiert).\nDas Spiel schließt sich dabei. Danach startest du es neu."
	if not Geraet.apk_info(DATEI).get("erlaubt", true):
		hilfe += "\n\nBeim ersten Mal musst du es erlauben: Android öffnet dafür seine Einstellungen. Schalte dort „Weltraumspiel“ ein und drücke Zurück. Schließt sich das Spiel dabei, öffne es neu und gehe wieder auf „Nach Update suchen“."
	_setzen("bereit", "Version %s ist geladen und geprüft." % v, hilfe, GUT)


func _installieren() -> void:
	var f := Geraet.apk_installieren(DATEI)
	if f != "":
		_fehler("Android kann das Update nicht öffnen", f)


func _notification(was: int) -> void:
	# Zurueck aus Androids Dialog: Vielleicht ist die Erlaubnis jetzt da.
	if was == NOTIFICATION_APPLICATION_RESUMED and zustand == "bereit":
		_bereit(_neueste.text)

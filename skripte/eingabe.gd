extends Node
## Macht aus Android-Tastencodes (oder PC-Tasten) sechs Spielaktionen.
## Aktionen: hoch, runter, links, rechts, ok, zurueck

## Beim Druecken und bei gehaltener Richtung wiederholt (fuer Menues).
signal aktion(name: String)
signal losgelassen(name: String, dauer: float)
signal ok_kurz
signal ok_lang(an: bool)
## Zusatzknoepfe des Controllers: lb, rb, x, y, ansicht
signal knopf(name: String)
## Der Controller ist aus oder ausser Reichweite.
signal controller_weg

const LANG := 0.35
const RICHTUNGEN: Array[String] = ["hoch", "runter", "links", "rechts"]
const ANDROID := {
	19: "hoch", 20: "runter", 21: "links", 22: "rechts",
	23: "ok", 66: "ok", 160: "ok", 96: "ok",
	4: "zurueck", 111: "zurueck", 97: "zurueck", 108: "zurueck",
}
const KNOEPFE := {99: "x", 100: "y", 102: "lb", 103: "rb", 104: "lt", 105: "rt", 109: "ansicht"}
const PC_KNOEPFE := {
	JOY_BUTTON_A: 96, JOY_BUTTON_B: 97, JOY_BUTTON_X: 99, JOY_BUTTON_Y: 100, JOY_BUTTON_LEFT_SHOULDER: 102, JOY_BUTTON_RIGHT_SHOULDER: 103,
	JOY_BUTTON_START: 108, JOY_BUTTON_BACK: 109, JOY_BUTTON_DPAD_UP: 19, JOY_BUTTON_DPAD_DOWN: 20, JOY_BUTTON_DPAD_LEFT: 21, JOY_BUTTON_DPAD_RIGHT: 22,
}
## Innerhalb davon gilt ein Stick als losgelassen.
const TOT := 0.13
const PC := {
	KEY_UP: "hoch", KEY_DOWN: "runter", KEY_LEFT: "links", KEY_RIGHT: "rechts",
	KEY_ENTER: "ok", KEY_KP_ENTER: "ok", KEY_SPACE: "ok", KEY_ESCAPE: "zurueck", KEY_BACKSPACE: "zurueck",
}

var _seit := {}
var _wiederholung := {}
var _ok_lang_an := false
## Aktionen, deren Loslassen nach einem Seitenwechsel nicht mehr zaehlt.
var _verworfen := {}
## Im freien Flug oeffnet die Menuetaste die Auswahl. Sonst wirkt sie wie Zurueck.
var menuetaste := false
## Zuletzt gedrueckte Taste. B am Controller und Zurueck an der Fernbedienung sind sonst nicht zu unterscheiden.
var letzte_taste := 0

## Ein Controller wurde benutzt und ist noch da.
var controller := false
## Sticks: x rechts positiv, y hoch positiv.
var links := Vector2.ZERO
var rechts := Vector2.ZERO
## Abzuege: x links, y rechts, 0 bis 1.
var abzug := Vector2.ZERO
var _abzug_da := false
## Zuletzt wurde mit den Sticks gelenkt, nicht mit dem Steuerkreuz.
var stick_lenkt := false
## Zuletzt kam das Steuerkreuz vom Controller. Im freien Flug stellt es dann die Zeit, auf der Fernbedienung lenkt es.
var kreuz_am_controller := false
## Der linke Stick waehlt in Menues.
var menue_sticks := true
## Waehrend aktion laeuft: Sie kommt vom Stick, nicht vom Steuerkreuz.
var vom_stick := false
var _stick_da := false
var _knoepfe := {}
var _stick_wahl := ""
var _stick_naechste := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Geraet.taste.connect(_android_taste)


func gehalten(name_: String) -> bool:
	return _seit.has(name_) and not _verworfen.has(name_)


func dauer(name_: String) -> float:
	return _jetzt() - float(_seit[name_]) if gehalten(name_) else 0.0


## Lenkrichtung: x rechts positiv, y hoch positiv.
func richtung() -> Vector2:
	return Vector2(
		float(gehalten("rechts")) - float(gehalten("links")),
		float(gehalten("hoch")) - float(gehalten("runter")))


## Nach einem Seitenwechsel: Noch gedrueckte Tasten sollen dort nichts ausloesen.
func verwerfen() -> void:
	for n: String in _seit:
		_verworfen[n] = true
	_stick_naechste = INF # Erst loslassen, dann waehlt der Stick wieder.
	_ok_lang_beenden()


func _jetzt() -> float:
	return Time.get_ticks_msec() / 1000.0


func _android_taste(gedrueckt: bool, code: int, _n: String, _s: int, _w: int, _g: String, quelle: int) -> void:
	# Manche Geraete melden die Taste mit den zwei Quadraten als Zurueck. B hat einen eigenen Code.
	if code == 4 and menuetaste and controller and (quelle & 0x01000000 != 0 or quelle & 0x400 != 0):
		code = 109
	if code >= 96 and code <= 109:
		controller = true
	if gedrueckt:
		letzte_taste = code
		if code >= 19 and code <= 22:
			# So nennt Android Controller: SOURCE_JOYSTICK oder SOURCE_GAMEPAD
			kreuz_am_controller = quelle & 0x01000000 != 0 or quelle & 0x400 != 0
	if code == 82 or code == 108 and menuetaste:
		if gedrueckt and not _knoepfe.has("menue"):
			_knoepfe["menue"] = true
			knopf.emit("menue")
		elif not gedrueckt:
			_knoepfe.erase("menue")
	elif ANDROID.has(code):
		_setzen(ANDROID[code], gedrueckt)
	elif KNOEPFE.has(code):
		var k: String = KNOEPFE[code]
		if not gedrueckt:
			_knoepfe.erase(k)
		elif not _knoepfe.has(k):
			_knoepfe[k] = true
			knopf.emit(k)


func _unhandled_input(event: InputEvent) -> void:
	var e := event as InputEventJoypadButton
	if not Geraet.vorhanden() and e != null and PC_KNOEPFE.has(e.button_index):
		_android_taste(e.pressed, PC_KNOEPFE[e.button_index], "", 0, 0, "", 0x401)


func boost_gehalten() -> bool:
	return dauer("ok") >= LANG or abzug.x > 0.4 or _knoepfe.has("lt")


## Wie tief LT gedrueckt ist, 0 bis 1. Manche Controller melden LT nur als Knopf, dann gibt es nur ganz oder gar nicht.
func boost_tiefe() -> float:
	if abzug.x > 0.06:
		_abzug_da = true
		return clampf((abzug.x - 0.06) / 0.88, 0.01, 1.0)
	return 1.0 if _knoepfe.has("lt") and not _abzug_da else 0.0


## Wie weit der Gas-Stick nach vorn (+) oder hinten (-) gedrueckt ist, gleichmaessig von der Mitte bis zum Anschlag.
func gas() -> float:
	var w := links.y if Einstellungen.stick_mode in [2, 4] else rechts.y
	return signf(w) * clampf((absf(w) - TOT) / (0.96 - TOT), 0.0, 1.0)


func feuer_gehalten() -> bool:
	return abzug.y > 0.4 or _knoepfe.has("rt")


## Alle gerade gedrueckten Knoepfe, fuer die Anzeige.
func knoepfe_unten() -> PackedStringArray:
	var u := PackedStringArray()
	for n: String in _seit:
		u.append({"ok": "A", "zurueck": "B/Menü"}.get(n, n))
	for n: String in _knoepfe:
		if n != "lt" and n != "rt":
			u.append(n.to_upper())
	if abzug.x > 0.4 or _knoepfe.has("lt"):
		u.append("LT")
	if feuer_gehalten():
		u.append("RT")
	return u


## Verteilt die Sticks wie bei Fernsteuerungen. Liefert drehen (rechts +), nicken (Nase hoch +), rollen (rechts +), Gas.
## Mode 1: links Nase und Drehen, rechts Gas und Rollen.   Mode 2: links Gas und Drehen, rechts Nase und Rollen.
## Mode 3: links Nase und Rollen, rechts Gas und Drehen.   Mode 4: links Gas und Rollen, rechts Nase und Drehen.
static func mischen(l: Vector2, r: Vector2, mode: int, ziehen: bool) -> Vector4:
	var gas_links := mode == 2 or mode == 4
	var rollen_links := mode >= 3
	var nase := r.y if gas_links else l.y
	return Vector4(_kurve(r.x if rollen_links else l.x), _kurve(-nase if ziehen else nase),
		_kurve(l.x if rollen_links else r.x), _kurve(l.y if gas_links else r.y))


## Um die Mitte feinfuehlig, am Anschlag volle Wirkung.
static func _kurve(w: float) -> float:
	var a := clampf((absf(w) - TOT) / (0.96 - TOT), 0.0, 1.0)
	return signf(w) * (0.4 * a + 0.6 * a * a * a)


func sticks() -> Vector4:
	return mischen(links, rechts, Einstellungen.stick_mode, Einstellungen.stick_ziehen)


## Was die Sticks tun: links hoch/runter, links seitlich, rechts hoch/runter, rechts seitlich.
func stick_aufgaben() -> PackedStringArray:
	var gas_links := Einstellungen.stick_mode in [2, 4]
	var rollen_links := Einstellungen.stick_mode >= 3
	return PackedStringArray(["Gas" if gas_links else "Nase", "Rollen" if rollen_links else "Drehen",
		"Nase" if gas_links else "Gas", "Drehen" if rollen_links else "Rollen"])


func stick_hilfe() -> String:
	var f := stick_aufgaben()
	return "Linker Stick: %s, %s.   Rechter Stick: %s, %s" % [f[0], f[1], f[2], f[3]]


func _sticks_lesen() -> void:
	var w := Geraet.stickwerte()
	if w.size() < 7:
		return
	links = Vector2(w[0], -w[1])
	rechts = Vector2(w[2], -w[3])
	abzug = Vector2(w[4], w[5])
	var da := w[6] > 0.5
	if da:
		controller = true
	elif _stick_da:
		# Weg. Das Loslassen der Knoepfe kommt nicht mehr an.
		controller = false
		stick_lenkt = false
		_alles_loslassen()
		controller_weg.emit()
	_stick_da = da
	if maxf(links.abs()[links.abs().max_axis_index()], rechts.abs()[rechts.abs().max_axis_index()]) > TOT + 0.05:
		stick_lenkt = true
	_stick_waehlen()


## Der linke Stick wirkt in Menues wie das Steuerkreuz, auch mit Wiederholung.
func _stick_waehlen() -> void:
	var n := ""
	if menue_sticks and links.length() > (0.6 if _stick_wahl == "" else 0.4):
		if absf(links.x) > absf(links.y):
			n = "rechts" if links.x > 0.0 else "links"
		else:
			n = "hoch" if links.y > 0.0 else "runter"
	if n == "":
		_stick_wahl = ""
		_stick_naechste = 0.0
	elif _stick_naechste == INF:
		_stick_wahl = n
	elif n != _stick_wahl:
		_stick_wahl = n
		_stick_naechste = _jetzt() + 0.45
		_stick_aktion(n)
	elif _jetzt() >= _stick_naechste:
		_stick_naechste = _jetzt() + 0.12
		_stick_aktion(n)


func _stick_aktion(n: String) -> void:
	vom_stick = true
	aktion.emit(n)
	vom_stick = false


func _unhandled_key_input(event: InputEvent) -> void:
	# Mit Android-Modul kommen alle Tasten von dort, sonst zaehlte jede doppelt.
	if Geraet.vorhanden():
		return
	var e := event as InputEventKey
	if e != null and not e.echo and PC.has(e.keycode):
		_setzen(PC[e.keycode], e.pressed)


func _setzen(n: String, gedrueckt: bool) -> void:
	if gedrueckt:
		if _seit.has(n):
			return # Android wiederholt gehaltene Tasten, hier zaehlt nur der erste Druck.
		_seit[n] = _jetzt()
		if n in RICHTUNGEN:
			stick_lenkt = false
		_wiederholung[n] = _jetzt() + 0.45
		aktion.emit(n)
	elif _seit.has(n):
		var d := _jetzt() - float(_seit[n])
		var gilt := not _verworfen.has(n)
		_seit.erase(n)
		_verworfen.erase(n)
		if gilt:
			if n == "ok":
				if _ok_lang_an:
					_ok_lang_beenden()
				else:
					ok_kurz.emit()
			losgelassen.emit(n, d)


func _ok_lang_beenden() -> void:
	if _ok_lang_an:
		_ok_lang_an = false
		ok_lang.emit(false)


func _process(_delta: float) -> void:
	_sticks_lesen()
	for n in RICHTUNGEN:
		if gehalten(n) and _jetzt() >= float(_wiederholung[n]):
			_wiederholung[n] = _jetzt() + 0.12
			aktion.emit(n)
	if not _ok_lang_an and dauer("ok") >= LANG:
		_ok_lang_an = true
		ok_lang.emit(true)


func _notification(what: int) -> void:
	# Beim Verlassen der App kommt das Loslassen nicht mehr an.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_alles_loslassen()


func _alles_loslassen() -> void:
	_seit.clear()
	_verworfen.clear()
	_knoepfe.clear()
	_ok_lang_beenden()

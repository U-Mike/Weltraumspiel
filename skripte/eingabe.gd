extends Node
## Macht aus Android-Tastencodes (oder PC-Tasten) sechs Spielaktionen.
## Aktionen: hoch, runter, links, rechts, ok, zurueck

## Beim Druecken und bei gehaltener Richtung wiederholt (fuer Menues).
signal aktion(name: String)
signal losgelassen(name: String, dauer: float)
signal ok_kurz
signal ok_lang(an: bool)

const LANG := 0.35
const RICHTUNGEN: Array[String] = ["hoch", "runter", "links", "rechts"]
const ANDROID := {
	19: "hoch", 20: "runter", 21: "links", 22: "rechts",
	23: "ok", 66: "ok", 160: "ok", 96: "ok",
	4: "zurueck", 111: "zurueck", 97: "zurueck",
}
const PC := {
	KEY_UP: "hoch", KEY_DOWN: "runter", KEY_LEFT: "links", KEY_RIGHT: "rechts",
	KEY_ENTER: "ok", KEY_KP_ENTER: "ok", KEY_SPACE: "ok", KEY_ESCAPE: "zurueck", KEY_BACKSPACE: "zurueck",
}

var _seit := {}
var _wiederholung := {}
var _ok_lang_an := false
## Aktionen, deren Loslassen nach einem Seitenwechsel nicht mehr zaehlt.
var _verworfen := {}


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
	_ok_lang_beenden()


func _jetzt() -> float:
	return Time.get_ticks_msec() / 1000.0


func _android_taste(gedrueckt: bool, code: int, _n: String, _s: int, _w: int, _g: String, _q: int) -> void:
	if ANDROID.has(code):
		_setzen(ANDROID[code], gedrueckt)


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
		_seit.clear()
		_verworfen.clear()
		_ok_lang_beenden()

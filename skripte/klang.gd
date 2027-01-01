extends Node
## Musik und Effekte. Lautstaerken kommen aus den Einstellungen (0 bis 10).

const EFFEKTE: Array[String] = ["laser", "explosion_gross", "explosion_klein", "treffer", "ring", "kristall", "impuls", "schub", "klick", "warnung", "bergung", "signal", "warp", "ankunft", "landung"]
const MUSIK: Array[String] = ["orbit", "saturn", "spannung", "mond", "mars", "jupiter", "glut", "eis", "neptun", "pluto"]

var _klaenge := {}
var _spieler: Array[AudioStreamPlayer] = []
var _nr := 0
var _stuecke := {}
var _musik: AudioStreamPlayer
var _musik_name := ""
var _blende: Tween
var _triebwerk: AudioStreamPlayer
var _motor := "triebwerk"
var _schub := 0.0
## Was gerade wirklich zu hoeren ist. Es gleitet zum Schub hin, sonst risse der Ton ab.
var _schub_ist := 0.0
var _motor_laut := 0.0


func _ready() -> void:
	if not ResourceLoader.exists("res://toene/musik_orbit.ogg"):
		return # Allererster Import, die Klaenge gibt es noch nicht.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in EFFEKTE:
		_klaenge[n] = load("res://toene/%s.ogg" % n)
	for i in 10:
		_spieler.append(_neu())
	_musik = _neu()
	for n in MUSIK:
		_stuecke[n] = load("res://toene/musik_%s.ogg" % n)
		(_stuecke[n] as AudioStreamOggVorbis).loop = true
	_triebwerk = _neu()
	_triebwerk.stream = _schleife(_motor)
	Einstellungen.geaendert.connect(_anpassen)
	_anpassen()


func _schleife(n: String) -> AudioStreamOggVorbis:
	var s: AudioStreamOggVorbis = load("res://toene/%s.ogg" % n)
	s.loop = true
	return s


## Welches Geraeusch der Antrieb macht: "triebwerk" oder "drohne"
func motor(n: String) -> void:
	if n != _motor and _triebwerk != null:
		_motor = n
		_triebwerk.stream = _schleife(n)


func _neu() -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	add_child(s)
	return s


func effekt(n: String, hoehe := 1.0, laut := 0.0) -> void:
	if Einstellungen.effekte <= 0 or _spieler.is_empty():
		return
	var s := _spieler[_nr]
	_nr = (_nr + 1) % _spieler.size()
	s.stream = _klaenge[n]
	s.pitch_scale = hoehe
	s.volume_db = laut + _db(Einstellungen.effekte)
	s.play()


## Spielt ein Stueck, blendet dabei vom vorigen ueber. Leer = Stille.
func musik(n: String) -> void:
	if n == _musik_name or _musik == null:
		return
	_musik_name = n
	if _blende != null:
		_blende.kill()
	_blende = create_tween()
	if _musik.playing and not _musik.stream_paused:
		_blende.tween_property(_musik, "volume_db", -45.0, 0.9)
	if n == "":
		_blende.tween_callback(_musik.stop)
		return
	_blende.tween_callback(func() -> void:
		_musik.stream = _stuecke[n]
		_musik.volume_db = _musik_laut()
		_musik.play()
		_musik.stream_paused = Einstellungen.musik <= 0)


## 0 = aus, 1 = Reiseflug, 2 = Boost
func triebwerk(schub: float) -> void:
	_schub = schub


func _process(delta: float) -> void:
	if _triebwerk == null:
		return
	var an := _schub > 0.0 and Einstellungen.effekte > 0
	_motor_laut = lerpf(_motor_laut, 1.0 if an else 0.0, 1.0 - exp(-delta / 0.16))
	if an:
		_schub_ist = lerpf(_schub_ist, _schub, 1.0 - exp(-delta / (0.12 if _schub > _schub_ist else 0.35)))
	if not an and _motor_laut < 0.01:
		_schub_ist = 0.0
		_triebwerk.stop()
		return
	_triebwerk.pitch_scale = 0.75 + 0.35 * _schub_ist
	_triebwerk.volume_db = _db(Einstellungen.effekte) - (17.0 if _motor == "triebwerk" else 23.0) + 5.0 * _schub_ist + linear_to_db(maxf(_motor_laut, 0.001))
	if not _triebwerk.playing:
		_triebwerk.play()


func _anpassen() -> void:
	_musik.volume_db = _musik_laut()
	_musik.stream_paused = Einstellungen.musik <= 0
	triebwerk(_schub)


func _musik_laut() -> float:
	return _db(Einstellungen.musik) - 5.0


func _db(stufe: int) -> float:
	return linear_to_db(maxf(stufe, 0.01) / 10.0) * 1.3


func _notification(what: int) -> void:
	# Im Hintergrund soll nichts weiterspielen.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)

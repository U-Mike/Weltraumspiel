extends Node
## Musik und Effekte. Lautstaerken kommen aus den Einstellungen (0 bis 10).

const EFFEKTE: Array[String] = ["laser", "explosion_gross", "explosion_klein", "treffer", "ring", "kristall", "impuls", "schub", "klick", "warnung"]

var _klaenge := {}
var _spieler: Array[AudioStreamPlayer] = []
var _nr := 0
var _musik: AudioStreamPlayer
var _triebwerk: AudioStreamPlayer
var _schub := 0.0


func _ready() -> void:
	if not ResourceLoader.exists("res://toene/musik_orbit.ogg"):
		return # Allererster Import, die Klaenge gibt es noch nicht.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in EFFEKTE:
		_klaenge[n] = load("res://toene/%s.ogg" % n)
	for i in 10:
		_spieler.append(_neu())
	_musik = _neu()
	_musik.stream = load("res://toene/musik_orbit.ogg")
	(_musik.stream as AudioStreamOggVorbis).loop = true
	_triebwerk = _neu()
	_triebwerk.stream = load("res://toene/triebwerk.ogg")
	(_triebwerk.stream as AudioStreamOggVorbis).loop = true
	Einstellungen.geaendert.connect(_anpassen)
	_anpassen()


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


func musik(an: bool) -> void:
	if an and not _musik.playing:
		_musik.play()
	elif not an:
		_musik.stop()


## 0 = aus, 1 = Reiseflug, 2 = Boost
func triebwerk(schub: float) -> void:
	_schub = schub
	if schub > 0.0 and Einstellungen.effekte > 0:
		_triebwerk.pitch_scale = 0.75 + 0.35 * schub
		_triebwerk.volume_db = _db(Einstellungen.effekte) - 17.0 + 5.0 * schub
		if not _triebwerk.playing:
			_triebwerk.play()
	else:
		_triebwerk.stop()


func _anpassen() -> void:
	_musik.volume_db = _db(Einstellungen.musik) - 5.0
	_musik.stream_paused = Einstellungen.musik <= 0
	triebwerk(_schub)


func _db(stufe: int) -> float:
	return linear_to_db(maxf(stufe, 0.01) / 10.0) * 1.3


func _notification(what: int) -> void:
	# Im Hintergrund soll nichts weiterspielen.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)

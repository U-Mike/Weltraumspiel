class_name Schaerfe
extends RefCounted
## Waehlt die Aufloesung je Auge. Automatisch: sofort senken, wenn es ruckelt,
## und erst nach laengerer ruhiger Zeit vorsichtig wieder anheben.

## [niedrigste, Start, hoechste] Stufe
const GRENZEN_3D := [0, 2, 4]
const GRENZEN_2D := [1, 4, 6]
const FEST_3D := [2, 1, 2, 4]
const FEST_2D := [4, 2, 4, 6]

var verlauf := ""
var _stereo: Stereo
var _messung := Messung.new()
var _zeit := 0.0
var _ruhig := 0.0
var _warten := 12.0
var _seit_hoch := 999.0
var _gemerkt := -1


## gemerkt: Stufe, mit der der vorige Flug fluessig lief, oder -1.
func _init(stereo: Stereo, gemerkt := -1) -> void:
	_stereo = stereo
	_gemerkt = gemerkt
	uebernehmen()


func uebernehmen() -> void:
	var fest: Array = FEST_3D if Einstellungen.stereo else FEST_2D
	var g: Array = GRENZEN_3D if Einstellungen.stereo else GRENZEN_2D
	var gelernt := Einstellungen.qualitaet == 0 and _gemerkt >= 0
	_setzen(clampi(_gemerkt, g[0], g[2]) if gelernt else fest[Einstellungen.qualitaet])
	_ruhig = 0.0
	_zeit = -1.5


func _setzen(s: int) -> void:
	if _stereo.stufe != s:
		_stereo.stufe = s
	verlauf += str(s)
	if verlauf.length() > 60:
		verlauf = verlauf.right(60)
	_messung.leeren()


## Misst hinter dem schwarzen Startbild und senkt gleich, damit spaeter im Bild nichts umgebaut wird.
## Jeder Wechsel legt neue Bildspeicher an und ist als kurzer Haenger zu sehen.
func vorab(rate: float) -> bool:
	var g: Array = GRENZEN_3D if Einstellungen.stereo else GRENZEN_2D
	if Einstellungen.qualitaet != 0 or rate >= 54.0 or _stereo.stufe <= g[0]:
		return false
	_setzen(_stereo.stufe - 1)
	return true


## Verwirft die laufende Messung und wartet kurz.
func neu_messen() -> void:
	_messung.leeren()
	_zeit = -0.5


## Einmal je Bild rufen.
func bild(delta: float) -> void:
	_messung.bild()
	_zeit += delta
	_seit_hoch += delta
	if _zeit < 0.0:
		_messung.leeren()
	if _zeit < 1.0:
		return
	_zeit = 0.0
	var rate := _messung.ruhiger_schnitt()
	_messung.leeren()
	if Einstellungen.qualitaet != 0:
		return
	var g: Array = GRENZEN_3D if Einstellungen.stereo else GRENZEN_2D
	if rate < 54.0:
		_ruhig = 0.0
		if _stereo.stufe > g[0]:
			# War das Anheben gerade erst, war es zu viel: kuenftig laenger warten.
			if _seit_hoch < 8.0:
				_warten = minf(_warten * 2.5, 200.0)
			_setzen(_stereo.stufe - 1)
			_zeit = -0.5
	elif rate > 58.5:
		_ruhig += 1.0
		if _ruhig >= _warten and _stereo.stufe < g[2]:
			_ruhig = 0.0
			_seit_hoch = 0.0
			_setzen(_stereo.stufe + 1)
			_zeit = -0.5

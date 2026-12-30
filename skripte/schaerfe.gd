class_name Schaerfe
extends RefCounted
## Waehlt die Aufloesung je Auge. Automatisch: sofort senken, wenn es ruckelt,
## und erst nach laengerer ruhiger Zeit vorsichtig wieder anheben.

## [niedrigste, Start, hoechste] Stufe
const GRENZEN_3D := [0, 2, 4]
const GRENZEN_2D := [1, 4, 6]
## So viele ruhige Sekunden, bevor eine schaerfere Stufe versucht wird.
const WARTEN := 12.0
const FEST_3D := [2, 1, 2, 4]
const FEST_2D := [4, 2, 4, 6]

var verlauf := ""
var _stereo: Stereo
var _messung := Messung.new()
var _zeit := 0.0
var _ruhig := 0.0
var _seit_hoch := 999.0
var _gemerkt := -1
## Hoechste Stufe, die noch versucht wird. Sinkt, wenn ein Anheben gleich wieder zurueckgenommen werden musste.
var _decke := 99
var _knapp := 0
var _letzte := 0
var _dauer := {}
## Wie oft jede Stufe schon zu viel war. Danach wird immer seltener wieder angehoben, sonst schaltet es dauernd hin und her.
var _zu_viel := {}


## gemerkt: Ergebnis von merken() aus einem frueheren Flug oder leer.
func _init(stereo: Stereo, gemerkt := []) -> void:
	_stereo = stereo
	if gemerkt.size() == 2:
		_gemerkt = gemerkt[0]
		_decke = gemerkt[1]
	uebernehmen()


func uebernehmen() -> void:
	var fest: Array = FEST_3D if Einstellungen.stereo else FEST_2D
	var g: Array = GRENZEN_3D if Einstellungen.stereo else GRENZEN_2D
	var gelernt := Einstellungen.qualitaet == 0 and _gemerkt >= 0
	_setzen(clampi(_gemerkt, g[0], g[2]) if gelernt else fest[Einstellungen.qualitaet])
	_ruhig = 0.0
	_zeit = -1.5


## [Stufe, die am laengsten lief, hoechste sinnvolle Stufe]. Nicht die letzte: Die kann ein Ausreisser sein.
func merken() -> Array:
	var beste := _stereo.stufe
	for s: int in _dauer:
		if _dauer[s] > _dauer.get(beste, 0.0):
			beste = s
	return [beste, _decke]


## Diese Messung gilt wieder, zum Beispiel nach der Rueckkehr vom Boden in den Weltraum: gleich mit der Stufe von damals.
func weiter() -> void:
	_setzen(_letzte)
	_zeit = -1.0


func _setzen(s: int) -> void:
	_letzte = s
	_knapp = 0
	if _stereo.stufe != s or verlauf == "":
		verlauf += str(s)
	_stereo.stufe = s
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
func bild(delta: float, dauer := 0.0) -> void:
	_messung.bild(dauer)
	_dauer[_stereo.stufe] = _dauer.get(_stereo.stufe, 0.0) + delta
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
		# Eine einzelne knappe Sekunde ist noch kein Grund, denn jeder Wechsel haengt selbst kurz.
		_knapp += 1
		if _stereo.stufe > g[0] and (rate < 45.0 or _knapp >= 3):
			# War das Anheben gerade erst, war es zu viel.
			if _seit_hoch < 10.0:
				_decke = _stereo.stufe - 1
			_zu_viel[_stereo.stufe] = _zu_viel.get(_stereo.stufe, 0) + 1
			_setzen(_stereo.stufe - 1)
			_zeit = -0.5
	elif rate > 58.5:
		_knapp = 0
		_ruhig += 1.0
		if _ruhig >= WARTEN * pow(3.0, mini(_zu_viel.get(_stereo.stufe + 1, 0), 3)) and _stereo.stufe < mini(g[2], _decke):
			_ruhig = 0.0
			_seit_hoch = 0.0
			_setzen(_stereo.stufe + 1)
			_zeit = -0.5

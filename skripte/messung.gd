class_name Messung
extends RefCounted
## Misst echte Bildabstaende statt gemittelter Werte, damit Ruckler sichtbar werden.

var _zeiten := PackedFloat32Array()
var _letzte := 0


func leeren() -> void:
	_zeiten.clear()
	_letzte = 0


## Einmal je Bild rufen. dauer in ms nur fuer die automatische Pruefung.
func bild(dauer := 0.0) -> void:
	if dauer > 0.0:
		_zeiten.append(dauer)
		return
	var t := Time.get_ticks_usec()
	if _letzte > 0:
		_zeiten.append((t - _letzte) / 1000.0)
	_letzte = t


## Behaelt etwa die letzten zwei Sekunden.
func kuerzen() -> void:
	if _zeiten.size() > 120:
		_zeiten = _zeiten.slice(-120)


func anzahl() -> int:
	return _zeiten.size()


func schnitt() -> float:
	var summe := 0.0
	for z in _zeiten:
		summe += z
	return 1000.0 * _zeiten.size() / summe if summe > 0.0 else 0.0


## Bildrate ohne die zwei langsamsten Bilder: Ein einzelner Haenger soll nicht zaehlen.
func ruhiger_schnitt() -> float:
	if _zeiten.size() < 8:
		return schnitt()
	var s := _zeiten.duplicate()
	s.sort()
	var summe := 0.0
	for i in s.size() - 2:
		summe += s[i]
	return 1000.0 * (s.size() - 2) / summe if summe > 0.0 else 0.0


## Dauer des letzten Bilds in ms.
func letztes() -> float:
	return _zeiten[-1] if not _zeiten.is_empty() else 0.0


func schlechtestes() -> float:
	var m := 0.0
	for z in _zeiten:
		m = maxf(m, z)
	return m


## Bildrate, die das langsamste Prozent der Bilder erreicht.
func ein_prozent() -> float:
	if _zeiten.is_empty():
		return 0.0
	var s := _zeiten.duplicate()
	s.sort()
	return 1000.0 / maxf(0.001, s[mini(s.size() - 1, int(s.size() * 0.99))])

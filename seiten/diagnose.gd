extends Seite
## Menue der Diagnose.

const INFO := preload("res://seiten/info.gd")
const TASTEN := preload("res://seiten/tasten.gd")
const SENSOREN := preload("res://seiten/sensoren.gd")
const BRILLE := preload("res://seiten/brille.gd")
const TESTBILD := preload("res://seiten/testbild.gd")
const LEISTUNG := preload("res://seiten/leistung.gd")
const TEILEN := preload("res://seiten/teilen.gd")
const ERGEBNIS := preload("res://seiten/ergebnis.gd")

var _zeilen: Array[Label] = []
var _balken: ColorRect


func start() -> void:
	text("Weltraumspiel – Diagnose", Vector2(RAND, 50), 64, AKZENT)
	text("Steuerkreuz: wählen     OK: öffnen     Zurück: Hauptmenü", Vector2(RAND, 985), 36, BLASS)
	_balken = ColorRect.new()
	_balken.color = Color(0.10, 0.32, 0.48)
	_balken.size = Vector2(BREITE, 70)
	add_child(_balken)
	for i in 10:
		_zeilen.append(text("", Vector2(RAND + 30, 165 + i * 73), 46))
	_zeichnen()


func _eintraege() -> Array[String]:
	return [
		"Bild umschalten:  jetzt %s" % ("3D (zwei Bildhälften)" if Einstellungen.stereo else "2D"),
		"1  Geräte-Infos", "2  Tasten-Test", "3  Sensoren und Neigen", "4  Brille und Bildschirm",
		"5  3D-Testbild", "6  Leistungstest (etwa 1 Minute)",
		"7  Ergebnis-Übersicht", "8  Ergebnisse ans Handy oder an den PC", "Zum Hauptmenü"]


func _zeichnen() -> void:
	var e := _eintraege()
	for i in e.size():
		_zeilen[i].text = e[i]
		_zeilen[i].add_theme_color_override("font_color", Color.WHITE if i == haupt.diagnose_wahl else BLASS)
	_balken.position = Vector2(RAND, 161 + haupt.diagnose_wahl * 73)
	haupt.stereo.ui_neu()


func aktion(n: String) -> void:
	if n == "zurueck":
		haupt.menue()
		return
	elif n == "hoch":
		haupt.diagnose_wahl = posmod(haupt.diagnose_wahl - 1, _zeilen.size())
	elif n == "runter":
		haupt.diagnose_wahl = posmod(haupt.diagnose_wahl + 1, _zeilen.size())
	elif n == "ok":
		_oeffnen()
		return
	_zeichnen()


func _oeffnen() -> void:
	match haupt.diagnose_wahl:
		0:
			Einstellungen.stereo = not Einstellungen.stereo
			Einstellungen.speichern()
			_zeichnen()
		1: haupt.oeffnen(INFO.new())
		2: haupt.oeffnen(TASTEN.new())
		3: haupt.oeffnen(SENSOREN.new())
		4: haupt.oeffnen(BRILLE.new())
		5: haupt.oeffnen(TESTBILD.new())
		6: haupt.oeffnen(LEISTUNG.new())
		7: haupt.oeffnen(ERGEBNIS.new())
		8: haupt.oeffnen(TEILEN.new())
		9: haupt.menue()

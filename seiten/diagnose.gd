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
const QUELLEN := preload("res://seiten/quellen.gd")
## Zeilen, die mit OK einen Wert umschalten
const SCHALTER := {0: "bildrate_zeigen", 1: "schnelle_ausgabe"}

var _zeilen: Array[Label] = []
var _balken: ColorRect


func start() -> void:
	text("Diagnose und Quellen", Vector2(RAND, 50), 64, AKZENT)
	text("Steuerkreuz: wählen     OK: öffnen     Zurück: Einstellungen", Vector2(RAND, 985), 36, BLASS)
	_balken = ColorRect.new()
	_balken.color = Color(0.10, 0.32, 0.48)
	_balken.size = Vector2(BREITE, 70)
	add_child(_balken)
	for i in 11:
		_zeilen.append(text("", Vector2(RAND + 30, 165 + i * 72), 46))
	_zeichnen()


func _eintraege() -> Array[String]:
	return [
		"Bildrate im Flug anzeigen:  %s" % ("ja" if Einstellungen.bildrate_zeigen else "nein"),
		"Schnelle Bildausgabe:  %s" % ("ja" if Einstellungen.schnelle_ausgabe else "nein"),
		"1  Geräte-Infos", "2  Tasten-Test", "3  Sensoren und Neigen", "4  Brille und Bildschirm",
		"5  3D-Testbild", "6  Leistungstest (etwa 1 Minute)",
		"7  Ergebnis-Übersicht", "8  Ergebnisse ans Handy oder an den PC", "Quellen und Lizenzen"]


func _zeichnen() -> void:
	var e := _eintraege()
	for i in e.size():
		_zeilen[i].text = e[i]
		_zeilen[i].add_theme_color_override("font_color", Color.WHITE if i == haupt.diagnose_wahl else BLASS)
	_balken.position = Vector2(RAND, 161 + haupt.diagnose_wahl * 72)
	haupt.stereo.ui_neu()


func aktion(n: String) -> void:
	if n == "zurueck":
		haupt.optionen()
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
		0, 1:
			Einstellungen.verstellen(SCHALTER[haupt.diagnose_wahl], 1)
			_zeichnen()
		2: haupt.oeffnen(INFO.new())
		3: haupt.oeffnen(TASTEN.new())
		4: haupt.oeffnen(SENSOREN.new())
		5: haupt.oeffnen(BRILLE.new())
		6: haupt.oeffnen(TESTBILD.new())
		7: haupt.oeffnen(LEISTUNG.new())
		8: haupt.oeffnen(ERGEBNIS.new())
		9: haupt.oeffnen(TEILEN.new())
		10: haupt.oeffnen(QUELLEN.new())

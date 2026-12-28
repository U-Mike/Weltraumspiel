extends Node
## Dauerhaft gespeicherte Einstellungen.

signal geaendert

const DATEI := "user://einstellungen.cfg"
const TIEFE_MAX := 10

## 3D-Darstellung (Side-by-Side) an oder aus.
var stereo := false
## 3D-Tiefe von 0 (flach) bis 10. Standard 4 ist bewusst schonend.
var tiefe := 4
var augen_tauschen := false


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(DATEI) == OK:
		stereo = bool(cfg.get_value("anzeige", "stereo", stereo))
		tiefe = clampi(int(cfg.get_value("anzeige", "tiefe", tiefe)), 0, TIEFE_MAX)
		augen_tauschen = bool(cfg.get_value("anzeige", "augen_tauschen", augen_tauschen))


func speichern() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("anzeige", "stereo", stereo)
	cfg.set_value("anzeige", "tiefe", tiefe)
	cfg.set_value("anzeige", "augen_tauschen", augen_tauschen)
	var fehler := cfg.save(DATEI)
	if fehler != OK:
		push_warning("Einstellungen nicht gespeichert: %s" % error_string(fehler))
	geaendert.emit()


## Abstand zwischen linkem und rechtem Bild fuer unendlich ferne Punkte,
## als Anteil der Bildbreite. 2 % ist etwa die Grenze, ab der die Augen
## bei einer Brille mit rund 46 Grad Breite auseinander schielen muessten.
func parallaxe() -> float:
	return 0.02 * float(tiefe) / float(TIEFE_MAX)

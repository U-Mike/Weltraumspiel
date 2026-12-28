extends Seite
## Standbild zum Pruefen von Augenzuordnung, Verzerrung und Tiefe.

var _szene: Node3D
var _unten: Label


func start() -> void:
	text("3D-Testbild", Vector2(RAND, 50), 56, AKZENT, 600)
	_unten = text("", Vector2(RAND, 890), 40, TEXT)
	_szene = preload("res://skripte/testbild_szene.gd").new()
	haupt.stereo.add_child(_szene)
	haupt.stereo.global_transform = Transform3D.IDENTITY
	haupt.stereo.bildebene = 12.0
	haupt.stereo.stufe = 5
	haupt.stereo.szene_an = true
	_zeichnen()


func ende() -> void:
	_szene.queue_free()


func aktion(n: String) -> void:
	match n:
		"hoch": Einstellungen.tiefe = mini(Einstellungen.tiefe + 1, Einstellungen.TIEFE_MAX)
		"runter": Einstellungen.tiefe = maxi(Einstellungen.tiefe - 1, 0)
		"links", "rechts": Einstellungen.augen_tauschen = not Einstellungen.augen_tauschen
		"ok": Einstellungen.stereo = not Einstellungen.stereo
		_:
			super(n)
			return
	Einstellungen.speichern()
	_zeichnen()


func _zeichnen() -> void:
	_unten.text = "3D-Tiefe %d von 10  (Hoch / Runter)      Augen: %s  (Links / Rechts)\nBild: %s  (OK umschalten)      Zurück: Menü" % [
		Einstellungen.tiefe, "getauscht" if Einstellungen.augen_tauschen else "normal", "3D" if Einstellungen.stereo else "2D"]
	haupt.stereo.ui_neu()

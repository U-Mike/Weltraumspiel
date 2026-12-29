extends Seite
## Einweisung vor einer Mission, rechts daneben der Planet, um den es geht.

const FLUG := "res://seiten/flug.gd" # Nicht vorab laden, flug.gd laedt schon diese Seite.
## Kennung aus skripte/karriere.gd
var mission := "saturn"

var _zeilen: Array[Label] = []
var _wahl := 0
var _himmel: Himmel
var _zeit := 0.0
var _stand := {}


func start() -> void:
	heim = "karte"
	var d: Dictionary = Karriere.DATEN[mission]
	_himmel = Himmel.new(d["himmel"])
	haupt.stereo.add_sibling(_himmel)
	haupt.stereo.stufe = 3
	haupt.stereo.msaa = Viewport.MSAA_2X
	haupt.stereo.bildebene = 40.0
	haupt.stereo.szene_an = true
	haupt.menue_ort = d["himmel"]
	haupt.karte_wahl = mission
	_stand = Spielstand.zwischenstand(mission)
	var v := GradientTexture2D.new()
	v.gradient = Gradient.new()
	v.gradient.colors = PackedColorArray([Color(0, 0.01, 0.03, 0.86), Color(0, 0.01, 0.03, 0.0)])
	v.gradient.offsets = PackedFloat32Array([0.55, 1.0])
	var g := TextureRect.new()
	g.texture = v
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.size = Vector2(1400, 1080)
	add_child(g)
	text((d["ort"] as String).to_upper(), Vector2(RAND, 60), 40, AKZENT)
	text(d["titel"], Vector2(RAND, 105), 80, Color.WHITE, 1000)
	text(d["text"], Vector2(RAND, 222), 36, TEXT, 940)
	var m := Spielstand.mission(mission)
	var bisher := "Noch nicht geflogen"
	if not m.is_empty():
		bisher = "Bisher:  %s,  %d Punkte" % [Spielstand.MEDAILLEN[m["medaille"]], m["punkte"]]
	if mission == "orbit":
		bisher = "Rekord:  %d Punkte" % int(haupt.ergebnisse.get("rekord", 0))
	text(bisher + "\nSchiff:  %s        Guthaben:  %d Credits" % [Schiffe.DATEN[Spielstand.daten()["schiff"]]["name"], Spielstand.daten()["guthaben"]], Vector2(RAND, 486), 36, WARNUNG, 900)
	for i in 4:
		_zeilen.append(text("", Vector2(RAND, 600 + i * 74), 52, BLASS, 1100))
	if Eingabe.controller:
		text("Im Flug:  %s\nLT: Boost     RT: Laser     RB: Impulswelle     LB: Ansicht     B: Pause" % Eingabe.stick_hilfe(), Vector2(RAND, 890), 34, TEXT, 1700)
	else:
		text("Im Flug:  Steuerkreuz lenkt, %s,  OK halten: Boost\n%sOben in der Mitte steht immer, was zu tun ist." % ["Laser feuert von allein, OK kurz: Impulswelle" if Einstellungen.autofeuer else "OK kurz: Laser", "Hoch lange halten: Looping.   " if Einstellungen.freier_flug else ""], Vector2(RAND, 890), 34, TEXT, 1500)
	text("Steuerkreuz: wählen     OK: bestätigen     Zurück: Karte", Vector2(RAND, 985), 36, BLASS)
	Klang.musik(d["musik"])
	_drehen()
	_zeichnen()


func ende() -> void:
	_himmel.queue_free()
	haupt.stereo.msaa = Viewport.MSAA_DISABLED


func _process(delta: float) -> void:
	_zeit += delta
	_drehen()


func _drehen() -> void:
	# Der Planet steht rechts neben dem Text.
	RenderingServer.global_shader_parameter_set("spielzeit", _zeit)
	if _himmel.art != "saturn":
		haupt.stereo.global_transform = Transform3D(Basis.from_euler(Vector3(-0.10 + sin(_zeit * 0.07) * 0.015, 0.05 + sin(_zeit * 0.05) * 0.03, 0)), Vector3.ZERO)
		return
	var b := Saturnflug.fernblick(_himmel, _zeit * 0.004, 0.92)
	haupt.stereo.global_transform = b * Transform3D(Basis(Vector3.UP, 0.27), Vector3.ZERO)
	_himmel.sterne_folgen(haupt.stereo.global_position)


func _eintraege() -> Array:
	var e := []
	if not _stand.is_empty():
		e.append(["weiter", "Fortsetzen:  %s" % Karriere.abschnitte(mission)[_stand["abschnitt"]]])
	e.append(["start", "Mission starten" if _stand.is_empty() else "Von vorn beginnen"])
	e.append(["schwer", "Schwierigkeit:  %s" % Einstellungen.SCHWIERIGKEITEN[Einstellungen.schwierigkeit]])
	e.append(["zurueck", "Zurück"])
	return e


func _zeichnen() -> void:
	var e := _eintraege()
	for i in _zeilen.size():
		_zeilen[i].text = "" if i >= e.size() else ("›  " if i == _wahl else "    ") + e[i][1]
		_zeilen[i].add_theme_color_override("font_color", Color.WHITE if i == _wahl else BLASS)
	haupt.stereo.ui_neu()


func aktion(n: String) -> void:
	var e := _eintraege()
	if n == "zurueck":
		haupt.karte()
		return
	if n == "hoch" or n == "runter":
		_wahl = posmod(_wahl + (1 if n == "runter" else -1), e.size())
	elif e[_wahl][0] == "schwer":
		Einstellungen.verstellen("schwierigkeit", -1 if n == "links" else 1)
	elif n == "ok":
		Klang.effekt("klick", 1.3)
		if e[_wahl][0] == "zurueck":
			haupt.karte()
			return
		var f: Seite = load(FLUG).new()
		f.mission = mission
		if e[_wahl][0] == "weiter":
			f.fortsetzen = _stand
		else:
			Spielstand.zwischenstand_setzen(mission, {})
		haupt.oeffnen(f)
		return
	Klang.effekt("klick")
	_zeichnen()

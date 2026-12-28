class_name Seite
extends Control
## Grundlage aller Bildschirmseiten: grosse, gut lesbare Schrift.

const TEXT := Color(0.93, 0.96, 1.0)
const BLASS := Color(0.62, 0.72, 0.85)
const AKZENT := Color(0.35, 0.85, 1.0)
const GUT := Color(0.45, 0.95, 0.55)
const WARNUNG := Color(1.0, 0.78, 0.30)
const SCHLECHT := Color(1.0, 0.45, 0.42)
const RAND := 110.0
const BREITE := 1700.0

var haupt: Haupt
## Wohin "Zurueck" fuehrt: "menue" oder "diagnose".
var heim := "diagnose"


func _init() -> void:
	size = Vector2(Stereo.UI_GROESSE)


## Wird beim Oeffnen gerufen.
func start() -> void:
	pass


## Wird vor dem Verlassen gerufen.
func ende() -> void:
	pass


func aktion(n: String) -> void:
	if n == "zurueck":
		haupt.call(heim)


func text(inhalt: String, ort: Vector2, groesse := 44, farbe := TEXT, breite := BREITE) -> Label:
	var l := Label.new()
	# Erst Umbruch, dann Text: Sonst waechst das Feld auf die volle Textlaenge.
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = inhalt
	l.position = ort
	l.size.x = breite
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)
	return l


func kopf(titel: String, hinweis: String) -> void:
	text(titel, Vector2(RAND, 50), 64, AKZENT)
	text(hinweis, Vector2(RAND, 985), 36, BLASS)


## Zeile aus Name und Wert. Liefert das Wert-Feld zum spaeteren Aendern.
func zeile(nr: int, tname: String, wert: String, farbe := TEXT, oben := 165.0, hoehe := 66.0) -> Label:
	var y := oben + nr * hoehe
	text(tname, Vector2(RAND, y), 42, BLASS, 470)
	var w := text(wert, Vector2(RAND + 480, y), 42, farbe, BREITE - 480)
	w.autowrap_mode = TextServer.AUTOWRAP_OFF
	w.clip_text = true
	w.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	w.size.x = BREITE - 480
	return w


func leeren() -> void:
	for k in get_children():
		remove_child(k)
		k.queue_free()


static func ja(w: bool) -> String:
	return "JA" if w else "NEIN"


static func jafarbe(w: bool) -> Color:
	return GUT if w else SCHLECHT

class_name Galaxiekarte
extends Control
## Karte der ganzen Milchstrasse von oben, nach der Karte der NASA. Ein Fadenkreuz faehrt frei darueber. Wo es steht, liegt immer
## ein Stern: in der Naehe der bekannten Orte ein echter, sonst ein ausgedachter (milchstrasse.gd).

const BILD := Rect2(40, 40, 1000, 1000)
const RECHTS := 1110.0
## Echte Orte, die auf dieser Karte weit genug auseinander liegen
const ECHTE: Array[String] = ["sonne", "sgra", "carina", "saeulen", "krebs"]
const FANG := 13.0

## Worauf das Fadenkreuz zeigt
var ziel := ""
var bild := Bildfeld.new(Rect2(RECHTS, 196, 560, 315))
var _punkt := Vector2.ZERO
var _schiff := Vector2.ZERO
var _echte := {}
var _flug: Erkundung
var _rolle := 0.0
var _naechster := ""
var _bild: Texture2D = load("res://grafik/galaxie.jpg")
var _text: Array[String] = []


func fuellen(flug: Erkundung) -> void:
	_flug = flug
	add_child(bild)
	for a: String in Zielbild.ARTEN:
		bild.vorladen("art_" + a)
	for id in ECHTE:
		if id != flug.system.stern:
			_echte[id] = _im_bild(Sterne.platz(id))
	_schiff = _im_bild(Sterne.mitte(flug.system.stern) + flug._draussen) if flug.system.stern != "aussen" else Vector2(-99, -99)
	_punkt = _schiff if flug.system.stern != "aussen" else _echte["sonne"]
	if Milchstrasse.ist(flug.system.stern): # Hier steht schon das Schiff. Der naechste Stern ist so dicht dabei, dass er auf denselben Punkt faellt.
		_naechster = Milchstrasse.naechster(flug.system.stern)
		ziel = _naechster
		_beschreiben()
	else:
		_suchen()


static func _im_bild(v: Vector3) -> Vector2:
	var o := Milchstrasse.in_bild(v)
	return BILD.position + BILD.size * 0.5 * (Vector2.ONE + Vector2(o.x, o.y) / Milchstrasse.HALB)


static func _stelle(p: Vector2) -> Vector2:
	return ((p - BILD.position) / BILD.size * 2.0 - Vector2.ONE) * Milchstrasse.HALB


## Ein Druck auf das Steuerkreuz: ein kleines Stueck. Gehalten faehrt das Fadenkreuz von allein weiter (bewegen).
func schritt(n: String) -> void:
	if Eingabe.dauer(n) > 0.3 or Eingabe.links.length() > 0.2:
		return
	_schieben({"links": Vector2.LEFT, "rechts": Vector2.RIGHT, "hoch": Vector2.UP, "runter": Vector2.DOWN}.get(n, Vector2.ZERO) * 3.0)


## Jedes Bild. true: es hat sich etwas geaendert.
func bewegen(delta: float) -> bool:
	var hin := Vector2.ZERO
	var r := Eingabe.richtung()
	var lang := 0.0
	for n in Eingabe.RICHTUNGEN:
		lang = maxf(lang, Eingabe.dauer(n))
	if Eingabe.controller and Eingabe.links.length() > 0.2:
		hin = Eingabe.links.limit_length() * Vector2(1, -1)
		hin *= hin.length()
		_rolle = minf(_rolle + delta, 1.2)
	elif r != Vector2.ZERO and lang > 0.35:
		hin = r * Vector2(1, -1)
		_rolle = minf(_rolle + delta, 1.2)
	else:
		_rolle = 0.0
		return false
	_schieben(hin * delta * lerpf(50.0, 420.0, _rolle / 1.2))
	return true


func _schieben(weg: Vector2) -> void:
	_punkt += weg
	var m := BILD.get_center()
	_punkt = m + (_punkt - m).limit_length(Milchstrasse.RAND / Milchstrasse.HALB * BILD.size.x * 0.5)
	_suchen()


func _suchen() -> void:
	var neu := Milchstrasse.stern_bei(_stelle(_punkt))
	var best := FANG
	for id: String in _echte:
		var d := _punkt.distance_to(_echte[id])
		if d < best:
			best = d
			neu = id
	if neu != ziel:
		ziel = neu
		_beschreiben()
	queue_redraw()


func _beschreiben() -> void:
	var lj := (Sterne.platz(ziel) - Sterne.mitte(_flug.system.stern) - _flug._draussen).length()
	if Milchstrasse.ist(ziel):
		# Nur das Noetigste ausrechnen: Beim Fahren kommen jede Sekunde Dutzende Sterne vorbei.
		var s := Milchstrasse.zeile(ziel)
		var n := Milchstrasse.anzahl(ziel, s[9])
		_text = [s[0], s[7], "Keine Planeten" if n == 0 else ("Ein Planet" if n == 1 else "%d Planeten" % n), "Der nächste Stern von hier" if ziel == _naechster else Milchstrasse.gegend(_stelle(_punkt)), Sonnensystem.lichtjahre(lj), "Vom Spiel erfunden"]
	else:
		var o := Sterne.ort(ziel)
		_text = [o["name"], o["art"], "Acht Planeten, einer davon ist unsere Erde" if ziel == "sonne" else "", Milchstrasse.gegend(_stelle(_echte[ziel])), Sonnensystem.lichtjahre(lj), "Gibt es wirklich"]
	bild.zeigen(Zielbild.name_fuer(ziel), "Vom Spiel erfunden" if Milchstrasse.ist(ziel) else "")


func _draw() -> void:
	var schrift := get_theme_default_font()
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.004, 0.006, 0.016))
	draw_texture_rect(_bild, BILD, false, Color(0.86, 0.86, 0.86))
	for id: String in _echte:
		var p: Vector2 = _echte[id]
		draw_arc(p, 6.0, 0.0, TAU, 20, Color.WHITE if id != "sonne" else Seite.WARNUNG, 2.5)
		if id in ["sonne", "sgra"]:
			_schild(schrift, p + Vector2(14, 10), "Sonne" if id == "sonne" else "Sagittarius A*", 28, Seite.WARNUNG if id == "sonne" else Color.WHITE)
	if _schiff.x > 0.0:
		draw_arc(_schiff, 11.0, 0.0, TAU, 24, Seite.GUT, 3.0)
		draw_circle(_schiff, 4.0, Seite.GUT)
	var z: Vector2 = _punkt if not _echte.has(ziel) else _echte[ziel]
	if _schiff.x > 0.0 and z.distance_to(_schiff) > 30.0:
		draw_dashed_line(_schiff, z, Color(Seite.AKZENT, 0.75), 2.5, 12.0)
	for k in 4:
		var w := Vector2.RIGHT.rotated(k * PI / 2.0)
		draw_line(z + w * 12.0, z + w * 34.0, Color.BLACK, 7.0)
		draw_line(z + w * 13.0, z + w * 33.0, Seite.AKZENT, 4.0)
	# Rechts steht, was dort ist.
	draw_string(schrift, Vector2(RECHTS, 110), "KARTE DER MILCHSTRASSE", HORIZONTAL_ALIGNMENT_LEFT, 780, 46, Seite.AKZENT)
	draw_multiline_string(schrift, Vector2(RECHTS, 165), "Jeder Punkt ist ein Ziel. Breite: 100.000 Lichtjahre", HORIZONTAL_ALIGNMENT_LEFT, 760, 30, -1, Seite.BLASS)
	var y := 590.0
	draw_string(schrift, Vector2(RECHTS, y), _text[0], HORIZONTAL_ALIGNMENT_LEFT, 780, 66 if _text[0].length() < 16 else 50, Color.WHITE)
	var f := Sterne.farbe(float(Milchstrasse.zeile(ziel)[5])) if Milchstrasse.ist(ziel) else (Sterne.farbe(5772.0) if ziel == "sonne" else Color(0.8, 0.8, 0.9))
	draw_circle(Vector2(RECHTS + 16, y + 44), 14.0, f)
	draw_string(schrift, Vector2(RECHTS + 48, y + 57), _text[1], HORIZONTAL_ALIGNMENT_LEFT, 730, 36, Seite.TEXT)
	draw_string(schrift, Vector2(RECHTS, y + 108), _text[2], HORIZONTAL_ALIGNMENT_LEFT, 780, 34, Seite.TEXT)
	draw_string(schrift, Vector2(RECHTS, y + 170), _text[4], HORIZONTAL_ALIGNMENT_LEFT, 780, 46, Seite.AKZENT)
	draw_string(schrift, Vector2(RECHTS, y + 222), _text[3], HORIZONTAL_ALIGNMENT_LEFT, 780, 36, Seite.TEXT)
	draw_string(schrift, Vector2(RECHTS, y + 270), _text[5], HORIZONTAL_ALIGNMENT_LEFT, 780, 32, Seite.WARNUNG if Milchstrasse.ist(ziel) else Seite.GUT)
	draw_circle(Vector2(RECHTS + 12, 903), 5.0, Seite.GUT)
	draw_arc(Vector2(RECHTS + 12, 903), 12.0, 0.0, TAU, 24, Seite.GUT, 3.0)
	draw_string(schrift, Vector2(RECHTS + 40, 914), "Hier ist dein Schiff" if _schiff.x > 0.0 else "Dein Schiff ist außerhalb der Milchstraße", HORIZONTAL_ALIGNMENT_LEFT, 740, 30, Seite.TEXT)
	draw_string(schrift, Vector2(RECHTS, 985), "Steuerkreuz oder Stick: fahren", HORIZONTAL_ALIGNMENT_LEFT, 780, 32, Seite.BLASS)
	draw_string(schrift, Vector2(RECHTS, 1028), "OK: Warp     B: schließen     RB: Sternkarte" if Eingabe.controller else "OK: Warp     Zurück: schließen", HORIZONTAL_ALIGNMENT_LEFT, 780, 32, Seite.BLASS)


func _schild(schrift: Font, wo: Vector2, t: String, gr: int, f: Color) -> void:
	draw_string_outline(schrift, wo, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 8, Color(0, 0, 0, 0.8))
	draw_string(schrift, wo, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, f)

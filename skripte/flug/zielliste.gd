class_name Zielliste
extends Control
## Alles, was man gerade tun oder anfliegen kann: links die Liste mit kleinen Bildern, rechts das gewaehlte Ziel gross mit seinen Angaben.
## Losgeflogen wird erst mit OK.

const ZEILE := 118.0
const OBEN := 128.0
const SICHTBAR := 7
const LINKS := Rect2(60, OBEN, 640, ZEILE * SICHTBAR)
const RECHTS := 760.0
const BREIT := 1100.0
const BILD := Rect2(RECHTS, 40, BREIT, 618.75)

## Je Eintrag: name, klein (Zeile unter dem Namen), art, bild, hinweis, angaben, text, ok
var eintraege: Array[Dictionary] = []
var gewaehlt := 0
var bild := Bildfeld.new(BILD)
var _sammel: Texture2D = load("res://grafik/ziele.webp")


func fuellen(flug: Erkundung) -> void:
	add_child(bild)
	eintraege.clear()
	for w in flug.wahl():
		eintraege.append(_eintrag(flug, w))


func zeigen(nr: int) -> void:
	gewaehlt = nr
	bild.zeigen(eintraege[nr]["bild"], eintraege[nr]["hinweis"])
	for i: int in [nr + 1, nr - 1]: # Dort geht es meistens weiter.
		bild.vorladen(eintraege[posmod(i, eintraege.size())]["bild"])
	queue_redraw()


static func _eintrag(flug: Erkundung, w: Array) -> Dictionary:
	var t := (w[0] as String).split(":")
	var e := {"name": (w[1] as String).replace(":  ", ": "), "klein": w[2], "art": "", "bild": "schiff", "hinweis": "", "angaben": [] as Array[Array], "text": w[2], "ok": "OK: los"}
	match t[0]:
		"warp":
			var id := t[1]
			var o := Erkundung.orts_werte(id)
			var weit := flug.weite_worte(id)
			var vor := (w[1] as String).get_slice(":", 0)
			e.merge({"name": o["name"], "klein": weit if vor in ["Warp", w[1]] else "%s, %s" % [vor, weit], "art": o["art"], "bild": Zielbild.name_fuer(id), "hinweis": Zielbild.ehrlich(id),
				"angaben": Zielbild.angaben(id), "text": o["fakt"], "ok": "OK: Warp dorthin, etwa %d Sekunden" % roundi(flug.warp_sekunden(id))}, true)
			(e["angaben"] as Array[Array]).push_front(["Entfernung", weit])
		"hinab", "tiefer", "landen":
			var nr := int(t[1]) if t[0] == "hinab" else flug.unter
			var k := flug.koerper[nr]
			var stock := 0 if t[0] == "hinab" else flug.ebene + (1 if t[0] == "tiefer" else 0)
			var boden: String = k["ebenen"][stock]
			e.merge({"art": w[2], "bild": Zielbild.name_fuer(boden if Sterne.PLANETEN.has(boden) or Milchstrasse.ist(boden) else flug.platz, boden), "text": Erkundung.boden_werte(boden)["fakt"],
				"klein": "Landen möglich" if (w[2] as String).ends_with("Landen möglich") else ("Nur Flug über den Wolken" if (w[2] as String).begins_with("Kein") else w[2]), "hinweis": Zielbild.ehrlich(boden)}, true)
			if t[0] == "landen":
				e["klein"] = "Der Platz wird gesucht"
			e["ok"] = "OK: Landen" if t[0] == "landen" else "OK: hinabfliegen"
		"hinauf":
			e.merge({"bild": Zielbild.name_fuer(flug.platz), "text": "Das Schiff steigt auf, bis der Himmel schwarz wird.", "art": w[2], "ok": "OK: aufsteigen"}, true)
		"abheben":
			e.merge({"text": "Das Schiff hebt ab und schwebt dann über dem Boden.", "art": w[2], "ok": "OK: abheben"}, true)
		"milchstrasse":
			e.merge({"bild": "milchstrasse", "art": "Ganz weit weg", "klein": "Hunderttausende Sterne", "text": "Fahre mit dem Fadenkreuz über die ganze Milchstraße und fliege zu jedem Stern, der dir gefällt.", "ok": "OK: Karte öffnen"}, true)
		"sterne":
			e.merge({"bild": "orion", "art": "Echte Sterne und Nebel", "klein": "%d echte Ziele" % Sterne.alle().size(), "text": w[2] + ". Alle gibt es wirklich.", "ok": "OK: Karte öffnen"}, true)
		"pause":
			e.merge({"klein": "Ansicht, Bild und Ton", "text": "Ansicht wechseln, Einstellungen ändern oder den Flug verlassen.", "ok": "OK: öffnen"}, true)
	return e


func _draw() -> void:
	var schrift := get_theme_default_font()
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.006, 0.014, 0.034))
	draw_string(schrift, Vector2(60, 92), "WOHIN?", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Seite.AKZENT)
	draw_string(schrift, Vector2(400, 90), "%d von %d" % [gewaehlt + 1, eintraege.size()], HORIZONTAL_ALIGNMENT_RIGHT, 300, 30, Seite.BLASS)
	var erster := clampi(gewaehlt - SICHTBAR / 2, 0, maxi(eintraege.size() - SICHTBAR, 0))
	for i in range(erster, mini(erster + SICHTBAR, eintraege.size())):
		var e := eintraege[i]
		var y := OBEN + (i - erster) * ZEILE
		var an := i == gewaehlt
		draw_rect(Rect2(60, y, 640, ZEILE - 10.0), Color(0.05, 0.17, 0.27) if an else Color(0.022, 0.045, 0.085))
		draw_texture_rect_region(_sammel, Rect2(66, y + 6, 170, 96), Zielbild.feld(e["bild"]), Color.WHITE if an else Color(0.78, 0.78, 0.78))
		var gross := 38
		while gross > 26 and schrift.get_string_size(e["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x > 440.0:
			gross -= 2
		draw_string(schrift, Vector2(252, y + 48), e["name"], HORIZONTAL_ALIGNMENT_LEFT, 440, gross, Color.WHITE if an else Seite.TEXT)
		draw_string(schrift, Vector2(252, y + 88), e["klein"], HORIZONTAL_ALIGNMENT_LEFT, 440, 27, Seite.WARNUNG if an else Seite.BLASS)
		if an:
			draw_rect(Rect2(60, y, 640, ZEILE - 10.0), Seite.AKZENT, false, 4.0)
	if eintraege.size() > SICHTBAR: # Wo in der Liste man ist
		var h := LINKS.size.y - 10.0
		draw_rect(Rect2(714, OBEN, 8, h), Color(0.05, 0.09, 0.15))
		draw_rect(Rect2(714, OBEN + h * erster / eintraege.size(), 8, h * SICHTBAR / eintraege.size()), Color(Seite.AKZENT, 0.8))
	var g := eintraege[gewaehlt]
	draw_string(schrift, Vector2(RECHTS, 728), g["name"], HORIZONTAL_ALIGNMENT_LEFT, BREIT, 60, Color.WHITE)
	draw_string(schrift, Vector2(RECHTS, 772), g["art"], HORIZONTAL_ALIGNMENT_LEFT, BREIT, 32, Seite.AKZENT)
	var a: Array[Array] = g["angaben"]
	var x := RECHTS
	for z in a:
		var b := maxf(schrift.get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x, schrift.get_string_size(z[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x)
		if x + b > RECHTS + BREIT + 4.0:
			break
		draw_string(schrift, Vector2(x, 818), z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Seite.BLASS)
		draw_string(schrift, Vector2(x, 854), z[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Seite.TEXT)
		x += b + 34.0
	draw_multiline_string(schrift, Vector2(RECHTS, 906 if not a.is_empty() else 830), g["text"], HORIZONTAL_ALIGNMENT_LEFT, BREIT, 32, 2, Seite.TEXT)
	draw_string(schrift, Vector2(60, 1018), "Hoch und Runter: ansehen     Zurück: schließen", HORIZONTAL_ALIGNMENT_LEFT, 690, 28, Seite.BLASS)
	draw_string(schrift, Vector2(RECHTS, 1018), g["ok"], HORIZONTAL_ALIGNMENT_LEFT, BREIT, 36, Seite.WARNUNG)

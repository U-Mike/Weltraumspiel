class_name Zielliste
extends Control
## Alles, was man hier gerade tun oder anfliegen kann, auf einen Blick: links Kacheln mit Bildern, nach Gruppen geordnet, rechts das
## gewaehlte Ziel gross mit seinen Angaben. Losgeflogen wird erst mit OK. Andere Sterne stehen auf eigenen Karten.

const LINKS := Rect2(60, 122, 900, 850)
const LUECKE := 14.0
const KOPF := 44.0
const KNOPF := 62.0
const KACHEL_HOCH := 158.0
const RECHTS := 1010.0
const BREIT := 850.0
const BILD := Rect2(RECHTS, 40, BREIT, 478)

## Je Eintrag: name, gruppe, art, bild, hinweis, angaben, text, ok, platz (Lage der Kachel)
var eintraege: Array[Dictionary] = []
var gewaehlt := 0
## Kacheln nebeneinander. Rund um unsere Sonne gibt es mehr Ziele als anderswo.
var spalten := 3
var bild := Bildfeld.new(BILD)
var _koepfe: Array[Array] = []
var _umlauf := false
var _sammel: Texture2D = load("res://grafik/ziele.webp")


func fuellen(flug: Erkundung) -> void:
	add_child(bild)
	eintraege.clear()
	for w in flug.wahl():
		eintraege.append(_eintrag(flug, w))
	_umlauf = not Umlaufkarte.moeglich(flug).is_empty()
	spalten = 4 if flug.system.stern == "sonne" else 3
	_ordnen({"hier": "Hier", "ziele": "Sonnensystem" if flug.system.stern == "sonne" else Erkundung.orts_werte(flug.system.stern)["name"], "sterne": "Karten"})


## Verteilt die Kacheln: jede Gruppe beginnt eine neue Reihe. Alles passt ohne Blaettern auf eine Seite.
func _ordnen(titel: Dictionary) -> void:
	var gruppen: Array[String] = []
	var reihen := 0
	var knoepfe := 0
	for e in eintraege:
		if e["gruppe"] == "knopf":
			knoepfe += 1
		elif not e["gruppe"] in gruppen:
			gruppen.append(e["gruppe"])
	for g in gruppen:
		reihen += ceili(eintraege.filter(func(e: Dictionary) -> bool: return e["gruppe"] == g).size() / float(spalten))
	var hoch := minf((LINKS.size.y - gruppen.size() * KOPF - minf(knoepfe, 1.0) * KNOPF) / maxf(reihen, 1.0) - LUECKE, KACHEL_HOCH)
	var breit := (LINKS.size.x - LUECKE * (spalten - 1)) / spalten
	var y := LINKS.position.y
	_koepfe.clear()
	for g in gruppen:
		_koepfe.append([titel[g], y + 30.0])
		y += KOPF
		var nr := 0
		for e in eintraege:
			if e["gruppe"] == g:
				e["platz"] = Rect2(LINKS.position.x + (nr % spalten) * (breit + LUECKE), y + nr / spalten * (hoch + LUECKE), breit, hoch)
				nr += 1
		y += ceili(nr / float(spalten)) * (hoch + LUECKE)
	var nr_ := 0
	for e in eintraege: # Alle Knoepfe teilen sich eine Reihe.
		if e["gruppe"] == "knopf":
			var b := (LINKS.size.x - LUECKE * (knoepfe - 1)) / knoepfe
			e["platz"] = Rect2(LINKS.position.x + nr_ * (b + LUECKE), y + 8.0, b, KNOPF - 8.0)
			nr_ += 1


func zeigen(nr: int) -> void:
	gewaehlt = nr
	bild.zeigen(eintraege[nr]["bild"], eintraege[nr]["hinweis"])
	for i: int in [nr + 1, nr - 1]: # Dort geht es meistens weiter.
		bild.vorladen(eintraege[posmod(i, eintraege.size())]["bild"])
	queue_redraw()


## Links und rechts der Reihe nach, hoch und runter zur naechsten Kachel darueber oder darunter. Am Ende geht es von vorn los.
func nachbar(nr: int, richtung: String) -> int:
	if richtung in ["links", "rechts"]:
		return posmod(nr + (1 if richtung == "rechts" else -1), eintraege.size())
	var hier: Rect2 = eintraege[nr]["platz"]
	var hin := 1.0 if richtung == "runter" else -1.0
	var best := nr
	var wert := INF
	for i in eintraege.size():
		var da: Rect2 = eintraege[i]["platz"]
		var weg := (da.position.y - hier.position.y) * hin
		if absf(weg) < 1.0:
			continue
		if weg < 0.0:
			weg += 10000.0
		var w := weg * 10.0 + absf(da.get_center().x - hier.get_center().x)
		if w < wert:
			wert = w
			best = i
	return best


static func _eintrag(flug: Erkundung, w: Array) -> Dictionary:
	var t := (w[0] as String).split(":")
	var e := {"name": (w[1] as String).replace(":  ", ": "), "gruppe": "hier", "art": "", "bild": "schiff", "hinweis": "", "angaben": [] as Array[Array], "text": w[2], "ok": "OK: los"}
	match t[0]:
		"warp":
			var id := t[1]
			var o := Erkundung.orts_werte(id)
			var heim := (w[1] as String).begins_with("Nach Hause")
			e.merge({"name": w[1].replace(":  ", ": ") if heim else o["name"], "gruppe": "ziele", "art": o["art"], "bild": Zielbild.name_fuer(id), "hinweis": Zielbild.ehrlich(id),
				"angaben": Zielbild.angaben(id), "text": o["fakt"], "ok": "OK: Warp dorthin, etwa %d Sekunden" % roundi(flug.warp_sekunden(id))}, true)
			(e["angaben"] as Array[Array]).push_front(["Entfernung", flug.weite_worte(id)])
		"hinab", "tiefer", "landen":
			var nr := int(t[1]) if t[0] == "hinab" else flug.unter
			var k := flug.koerper[nr]
			var stock := 0 if t[0] == "hinab" else flug.ebene + (1 if t[0] == "tiefer" else 0)
			var boden: String = k["ebenen"][stock]
			e.merge({"art": w[2], "bild": Zielbild.name_fuer(boden if Sterne.PLANETEN.has(boden) or Milchstrasse.ist(boden) else flug.platz, boden), "text": Erkundung.boden_werte(boden)["fakt"],
				"hinweis": Zielbild.ehrlich(boden), "ok": "OK: Landen" if t[0] == "landen" else "OK: hinabfliegen"}, true)
		"hinauf":
			e.merge({"name": "Zurück ins All", "bild": Zielbild.name_fuer(flug.platz), "text": "Das Schiff steigt auf, bis der Himmel schwarz wird.", "art": w[2], "ok": "OK: aufsteigen"}, true)
		"abheben":
			e.merge({"text": "Das Schiff hebt ab und schwebt dann über dem Boden.", "art": w[2], "ok": "OK: abheben"}, true)
		"milchstrasse":
			e.merge({"name": "Milchstraße", "gruppe": "sterne", "bild": "milchstrasse", "art": "Hunderttausende Sterne", "text": "Fahre mit dem Fadenkreuz über die ganze Milchstraße und fliege zu jedem Stern, der dir gefällt.", "ok": "OK: Karte öffnen"}, true)
		"umlauf":
			e.merge({"gruppe": "sterne", "bild": "umlauf", "art": w[2], "text": "Sieh zu, wie Monde und Planeten ihre Runden drehen. Die Zeit läuft dort so schnell, wie du willst.", "ok": "OK: ansehen"}, true)
		"sterne":
			e.merge({"gruppe": "sterne", "bild": "orion", "art": "Echte Sterne und Nebel", "text": w[2] + ". Alle gibt es wirklich.", "ok": "OK: Karte öffnen"}, true)
		"sonnenfinsternis", "mondfinsternis":
			e.merge({"gruppe": "knopf", "bild": "erde" if t[0] == "sonnenfinsternis" else "mond", "art": w[2], "text": "Tag, Uhrzeit und Ort sind echt berechnet. Zurück zu jetzt: Steuerkreuz nach unten bis Echtzeit.",
				"ok": "OK: Uhr vorstellen und hinfliegen"}, true)
		"sonnennaehe":
			e.merge({"gruppe": "knopf", "bild": flug.platz, "art": w[2], "text": "Der Tag ist echt berechnet. Zurück zu jetzt: Steuerkreuz nach unten bis Echtzeit.", "ok": "OK: Uhr vorstellen"}, true)
		"sonnenaufgang", "sonnenuntergang":
			e.merge({"gruppe": "knopf", "bild": Zielbild.name_fuer(flug.platz, flug.boden_id()), "art": w[2], "text": "Die Uhr wird vorgestellt, und der Blick geht zur Sonne." + (" Hier unten können Berge sie verdecken, im Flug ist sie frei zu sehen." if flug.phase == Erkundung.GELANDET else ""), "ok": "OK: ansehen"}, true)
		"pause":
			e.merge({"gruppe": "knopf", "text": "Ansicht wechseln, Einstellungen ändern oder den Flug verlassen.", "ok": "OK: öffnen"}, true)
	return e


## Wo die Angaben stehen: [Ueberschrift, Wert, Ort]. Was nicht mehr in die Zeile passt, kommt in die naechste.
static func angaben_plaetze(schrift: Font, a: Array[Array]) -> Array[Array]:
	var l: Array[Array] = []
	var p := Vector2.ZERO
	for z in a:
		var b := maxf(schrift.get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x, schrift.get_string_size(z[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x)
		if p.x + b > BREIT:
			p = Vector2(0.0, p.y + 78.0)
		l.append([z[0], z[1], p])
		p.x += b + 40.0
	return l


func _draw() -> void:
	var schrift := get_theme_default_font()
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.006, 0.014, 0.034))
	draw_string(schrift, Vector2(60, 88), "WOHIN?", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Seite.AKZENT)
	for k in _koepfe:
		draw_string(schrift, Vector2(LINKS.position.x, k[1]), k[0], HORIZONTAL_ALIGNMENT_LEFT, LINKS.size.x, 28, Seite.BLASS)
	for i in eintraege.size():
		_kachel(schrift, eintraege[i], i == gewaehlt)
	var g := eintraege[gewaehlt]
	draw_string(schrift, Vector2(RECHTS, 590), g["name"], HORIZONTAL_ALIGNMENT_LEFT, BREIT, 56, Color.WHITE)
	draw_string(schrift, Vector2(RECHTS, 636), g["art"], HORIZONTAL_ALIGNMENT_LEFT, BREIT, 30, Seite.AKZENT)
	var y := 690.0
	for z in angaben_plaetze(schrift, g["angaben"]):
		var o := Vector2(RECHTS, 690.0) + (z[2] as Vector2)
		draw_string(schrift, o, z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Seite.BLASS)
		draw_string(schrift, o + Vector2(0, 35), z[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Seite.TEXT)
		y = o.y + 88.0
	draw_multiline_string(schrift, Vector2(RECHTS, y), g["text"], HORIZONTAL_ALIGNMENT_LEFT, BREIT, 30, 3, Seite.TEXT)
	draw_string(schrift, Vector2(RECHTS, 1030), g["ok"], HORIZONTAL_ALIGNMENT_LEFT, BREIT, 36, Seite.WARNUNG)
	draw_string(schrift, Vector2(60, 1030), "B: schließen     RB: Sterne" + ("     Zwei Quadrate: Umlaufbahnen" if _umlauf else "") if Eingabe.controller else "Steuerkreuz: ansehen     Zurück: schließen", HORIZONTAL_ALIGNMENT_LEFT, 900, 30, Seite.BLASS)


func _kachel(schrift: Font, e: Dictionary, an: bool) -> void:
	var r: Rect2 = e["platz"]
	var gross := 28
	while gross > 20 and schrift.get_string_size(e["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x > r.size.x - 24.0:
		gross -= 1
	if e["gruppe"] == "knopf":
		draw_rect(r, Color(0.05, 0.17, 0.27) if an else Color(0.022, 0.045, 0.085))
	else:
		# Aus dem kleinen Bild so viel, wie in die Kachel passt: Planeten sitzen mitten ueber dem Namen, bei Landschaften zaehlt der Boden.
		var q := Zielbild.feld(e["bild"])
		var h := minf(q.size.x * r.size.y / r.size.x, q.size.y)
		var oben := q.size.y - h
		if not (e["bild"] as String).begins_with("boden_"):
			oben = clampf(q.size.y * 0.5 - h * (0.5 - 20.0 / r.size.y), 0.0, oben)
		draw_texture_rect_region(_sammel, r, Rect2(q.position + Vector2(0, oben), Vector2(q.size.x, h)), Color.WHITE if an else Color(0.72, 0.72, 0.72))
		draw_rect(Rect2(r.position.x, r.end.y - 40.0, r.size.x, 40.0), Color(0.0, 0.01, 0.03, 0.74))
	draw_string(schrift, Vector2(r.position.x + 12.0, r.end.y - (11.0 if e["gruppe"] != "knopf" else 17.0)), e["name"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, gross, Color.WHITE if an else Seite.TEXT)
	if an:
		draw_rect(r.grow(1.0), Seite.AKZENT, false, 6.0)

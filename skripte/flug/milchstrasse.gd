class_name Milchstrasse
extends RefCounted
## Die ganze Milchstrasse: Lage der Arme nach der Karte der NASA (grafik/galaxie.jpg) und dazu ausgedachte Sterne mit Planeten.
## Aus der Kennung eines Sterns ergibt sich alles andere, darum sieht derselbe Stern jedes Mal gleich aus und braucht keinen Speicher.
## Kennung: g_<Spalte>_<Zeile>_<Nummer>, Planeten haengen _p1, _p2 ... an.

## Die Sonne steht so viele Lichtjahre unter der Mitte (im Bild unten).
const SONNE := 26700.0
## Das Bild reicht so weit nach jeder Seite, die Sterne enden etwas frueher.
const HALB := 60000.0
const RAND := 54000.0
const ZELLE := 125.0
## Aussichtspunkt hoch ueber der Scheibe, im Bild (rechts, unten, hoch) in Lichtjahren von der Mitte
const AUSSICHT := Vector3(-9000.0, 62000.0, 46000.0)
## Ein Lichtjahr im Bild von aussen, in Spielmetern
const MASS := 2600.0 / HALB
const POL := Vector3(-0.8676661, 0.4559838, 0.1980764)
const KERN := Vector3(-0.0548756, -0.4838350, 0.8734371)

## Mittellinien der Arme in Bildpunkten von grafik/galaxie.jpg (1024 Punkte), abgelesen aus der beschrifteten Karte der NASA
const ARME := {
	"Zentaurusarm": [Vector2(410, 600), Vector2(470, 650), Vector2(560, 665), Vector2(650, 635), Vector2(720, 560), Vector2(745, 470), Vector2(725, 370), Vector2(680, 280), Vector2(600, 200), Vector2(500, 165), Vector2(390, 180), Vector2(280, 220), Vector2(190, 290), Vector2(130, 360), Vector2(100, 430)],
	"Perseusarm": [Vector2(600, 420), Vector2(520, 365), Vector2(420, 375), Vector2(340, 430), Vector2(295, 520), Vector2(300, 610), Vector2(345, 700), Vector2(420, 775), Vector2(520, 815), Vector2(640, 820), Vector2(750, 790), Vector2(850, 720), Vector2(920, 630)],
	"Sagittariusarm": [Vector2(365, 520), Vector2(380, 640), Vector2(430, 680), Vector2(500, 695), Vector2(600, 712), Vector2(700, 680), Vector2(790, 610), Vector2(825, 480), Vector2(820, 360), Vector2(790, 260), Vector2(730, 180)],
	"Orionarm": [Vector2(430, 720), Vector2(512, 745), Vector2(600, 770), Vector2(650, 772)],
	"Normaarm": [Vector2(620, 380), Vector2(655, 460), Vector2(630, 540), Vector2(560, 600), Vector2(480, 610)],
	"Äußerer Arm": [Vector2(340, 345), Vector2(240, 410), Vector2(210, 500), Vector2(205, 590), Vector2(240, 690), Vector2(300, 800), Vector2(400, 860), Vector2(450, 900)],
}
## Art: [Name, kuehlster, heissester, kleinster, groesster Radius (Sonnen), Masse (Sonnen), Planeten hoechstens, Satz]
const ARTEN := {
	"rot": ["Roter Zwerg", 2700.0, 3700.0, 0.13, 0.55, 0.3, 5, "Drei von vier Sternen sind Rote Zwerge. Sie leuchten schwach, dafür aber viele Milliarden Jahre lang."],
	"orange": ["Oranger Stern", 4000.0, 5100.0, 0.62, 0.86, 0.75, 6, "Etwas kleiner und kühler als unsere Sonne. Solche Sterne leuchten sehr lange und sehr gleichmäßig."],
	"gelb": ["Gelber Stern", 5300.0, 6000.0, 0.88, 1.2, 1.0, 6, "Fast ein Zwilling unserer Sonne. Solche Sterne werden etwa zehn Milliarden Jahre alt."],
	"weiss": ["Weißer Stern", 6500.0, 9400.0, 1.3, 2.3, 1.7, 4, "Größer und heißer als unsere Sonne. Dafür ist sein Brennstoff viel schneller verbraucht."],
	"blau": ["Blauer Stern", 11000.0, 24000.0, 2.8, 7.0, 6.0, 2, "So heiße Sterne leben nur kurz. Man findet sie dort, wo Sterne entstehen: in den Spiralarmen."],
	"riese": ["Roter Riese", 3400.0, 4600.0, 14.0, 55.0, 1.3, 3, "Ein alter Stern, der sich aufgebläht hat. In fünf Milliarden Jahren wird es unserer Sonne genauso gehen."],
}
const EHRLICH := "Diesen Stern hat das Spiel erfunden. Echte gibt es in der Milchstraße weit über 100 Milliarden."
const EHRLICH_PLANET := "Auch diesen Planeten hat das Spiel erfunden."
## Rezept: [Karten, [kleinster, groesster Radius km], Art, Saetze, Saetze am Boden, Luft oder schwarz]
const WELTEN := {
	"glut": [["fremd_glut"], [5200.0, 9500.0], "Glutheißer Planet", ["Der Stern steht so nah, dass hier das Gestein schmilzt.", "Heißer als in jedem Backofen: Hier fließt Lava statt Wasser."], ["Gut, dass das Schiff eine dicke Hülle hat."], Color(0.62, 0.26, 0.12)],
	"fels": [["fremd_fels", "fremd_wueste"], [2400.0, 6800.0], "Heißer Gesteinsplanet", ["Keine Luft und keine Wolken. Jeder Krater hat hier noch scharfe Kanten.", "Tagsüber glühend heiß, nachts eiskalt: Ohne Luft hält sich keine Wärme."], ["Ohne Luft ist es hier vollkommen still."], Color.BLACK],
	"wueste": [["fremd_wueste"], [3200.0, 7400.0], "Wüstenplanet", ["Dünne Luft, viel Staub und nirgends ein Tropfen Wasser.", "Der Mars sieht so ähnlich aus: rostiger Sand, so weit man blickt."], ["Der Staub hier ist so fein wie Mehl."], Color(0.66, 0.42, 0.30)],
	"meer": [["fremd_meer"], [5000.0, 8800.0], "Milder Planet, vielleicht mit Wasser", ["Der Abstand zum Stern stimmt genau. Hier könnte es flüssiges Wasser geben.", "Nicht zu heiß und nicht zu kalt. Nach solchen Planeten suchen Forscher überall."], ["Ob hier etwas lebt? Zu sehen ist nichts."], Color(0.44, 0.60, 0.84)],
	"mond": [["fremd_fels", "fremd_wueste"], [1800.0, 5200.0], "Kleiner Gesteinsplanet", ["Klein, grau und voller Krater, fast wie unser Mond.", "Zu klein, um Luft festzuhalten. Darum ist der Himmel hier auch am Tag schwarz."], ["Deine Spuren wären hier noch in Millionen Jahren zu sehen."], Color.BLACK],
	"schnee": [["fremd_eis", "fremd_meer"], [3000.0, 7800.0], "Kalter Planet mit dünner Luft", ["So kalt, dass sogar ein Teil der Luft als Schnee am Boden liegt.", "Sein Stern ist von hier nur noch ein kleines helles Licht."], ["Der Schnee hier ist kein Wasser, sondern gefrorene Luft."], Color(0.46, 0.54, 0.68)],
	"eis": [["fremd_eis"], [1500.0, 5600.0], "Eisplanet", ["Weit weg vom Stern bleibt hier alles für immer gefroren.", "Unter so einer Eisdecke könnte ein ganzer Ozean verborgen sein."], ["Das Eis ist hier so hart wie Stein."], Color.BLACK],
	"gas": [["fremd_gas"], [22000.0, 82000.0], "Gasriese ohne Boden", ["Ein Riese ganz ohne festen Boden. Nach unten wird das Gas nur immer dichter.", "Auf so einem Riesen toben Stürme, die größer sind als die ganze Erde."], ["Unter dir liegt nur Gas, das immer dichter wird."], Color(0.60, 0.50, 0.42)],
}
const VORN: Array[String] = ["Ka", "To", "Ve", "Lu", "So", "Ri", "Na", "Do", "Be", "Mi", "Ta", "Ze", "Ol", "Ar", "El", "Ul", "Is", "Or", "Jo", "Fa"]
const INNEN: Array[String] = ["ra", "lo", "ni", "ve", "di", "mo", "ri", "ta", "lu", "so", "be", "na"]
const HINTEN: Array[String] = ["n", "ris", "ra", "x", "don", "mar", "nor", "tis", "lan", "vos", "th", "ril"]


static func ist(id: String) -> bool:
	return id.begins_with("g_")


## Der Stern zu einer Kennung, auch wenn sie einen Planeten meint.
static func sternteil(id: String) -> String:
	var t := id.split("_")
	return "_".join(t.slice(0, 4))


static func gueltig(stern: String) -> bool:
	var t := stern.split("_")
	return t.size() == 4 and t[1].is_valid_int() and t[2].is_valid_int() and t[3].is_valid_int() and int(t[3]) >= 0 and _zelle(int(t[1]), int(t[2])).length() <= RAND + 2.0 * ZELLE


static func _zelle(a: int, b: int) -> Vector2:
	return Vector2(a, b) * ZELLE


## Der Stern, der dieser Stelle am naechsten liegt. stelle: rechts und unten im Bild, in Lichtjahren von der Mitte.
static func stern_bei(stelle: Vector2) -> String:
	var s := stelle.limit_length(RAND)
	return "g_%d_%d_0" % [roundi(s.x / ZELLE), roundi(s.y / ZELLE)]


## Der naechste ausgedachte Stern ein paar Lichtjahre weiter.
static func naechster(stern: String) -> String:
	var t := stern.split("_")
	return "g_%s_%s_%d" % [t[1], t[2], int(t[3]) + 1]


static func _zufall(id: String) -> RandomNumberGenerator:
	var z := RandomNumberGenerator.new()
	z.seed = id.hash() * 7919 + 13
	return z


## Wo ein Stern steht: rechts, unten, hoch, in Lichtjahren von der Mitte
static func stelle(stern: String) -> Vector3:
	var t := stern.split("_")
	var z := _zufall("ort%s_%s" % [t[1], t[2]])
	var wo := _zelle(int(t[1]), int(t[2]))
	var r := wo.length()
	var dick := 300.0 + 1500.0 * exp(-pow(r / 6000.0, 2.0))
	var o := Vector3(wo.x + z.randf_range(-40, 40), wo.y + z.randf_range(-40, 40), clampf(z.randfn(), -2.0, 2.0) * dick)
	# Weiter zum Nachbarn: immer ein paar Lichtjahre, mal hierhin, mal dorthin
	for i in int(t[3]):
		var w := z.randf() * TAU
		o += Vector3(cos(w), sin(w), z.randf_range(-0.5, 0.5)).normalized() * z.randf_range(3.2, 9.0)
	return o


## Aus dem Bild in das Himmelsnetz, in dem alle Sterne stehen (Mitte Sonne).
static func in_himmel(o: Vector3) -> Vector3:
	var norden := (KERN - POL * KERN.dot(POL)).normalized()
	return norden * (SONNE - o.y) + norden.cross(POL) * o.x + POL * o.z


## Und zurueck: aus dem Himmelsnetz in das Bild.
static func in_bild(v: Vector3) -> Vector3:
	var norden := (KERN - POL * KERN.dot(POL)).normalized()
	return Vector3(v.dot(norden.cross(POL)), SONNE - v.dot(norden), v.dot(POL))


## Lage der Scheibe im Himmelsnetz: x rechts, y hoch, z unten im Bild
static func scheibe() -> Basis:
	var norden := (KERN - POL * KERN.dot(POL)).normalized()
	return Basis(norden.cross(POL), POL, -norden)


## So weit ist das Band der Milchstrasse an diesem Ort gegen den Himmel der Erde verdreht.
static func drehung(ort: Vector3) -> Basis:
	var o := in_bild(ort)
	return Basis(POL, atan2(o.x, o.y))


## [Name des Arms, Abstand in Lichtjahren] oder ["", INF]
static func arm(s: Vector2) -> Array:
	var p := s / HALB * 512.0 + Vector2(512, 512)
	var best := ["", INF]
	for n: String in ARME:
		var l: Array = ARME[n]
		for i in l.size() - 1:
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])) * HALB / 512.0
			if d < best[1]:
				best = [n, d]
	return best


static func gegend(s: Vector2) -> String:
	var r := s.length()
	if r < 1500.0:
		return "Mitte der Milchstraße"
	# Der Balken aus alten Sternen liegt schraeg in der Mitte.
	var schraeg := s.rotated(deg_to_rad(49.0))
	if absf(schraeg.x) < 13500.0 and absf(schraeg.y) < 4300.0:
		return "Balken der Milchstraße"
	var a := arm(s)
	if a[1] < 3000.0:
		return a[0]
	return "Rand der Milchstraße" if r > 46000.0 else "Zwischen den Armen"


static func _art(z: RandomNumberGenerator, s: Vector2) -> String:
	var g := gegend(s)
	var w := {"rot": 40.0, "orange": 17.0, "gelb": 14.0, "weiss": 8.0, "blau": 2.0, "riese": 9.0}
	if g.begins_with("Mitte") or g.begins_with("Balken"):
		w = {"rot": 40.0, "orange": 24.0, "gelb": 10.0, "weiss": 2.0, "blau": 0.5, "riese": 20.0}
	elif g.ends_with("arm") or g.ends_with("Arm"):
		w = {"rot": 32.0, "orange": 14.0, "gelb": 13.0, "weiss": 14.0, "blau": 15.0, "riese": 8.0}
	var n := z.randf() * (w.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0) as float)
	for k: String in w:
		n -= w[k]
		if n <= 0.0:
			return k
	return "rot"


static func name_von(stern: String) -> String:
	var z := _zufall("name" + stern)
	var n := VORN[z.randi() % VORN.size()] + INNEN[z.randi() % INNEN.size()]
	if z.randf() < 0.35:
		n += INNEN[z.randi() % INNEN.size()]
	return n + HINTEN[z.randi() % HINTEN.size()]


## Zeile wie in Sterne.STERNE: Name, zwei leere Felder und Entfernung (ungenutzt), Helligkeit, Temperatur, Radius, Art, Satz
static func zeile(stern: String) -> Array:
	var z := _zufall(stern)
	var o := stelle(stern)
	var art := _art(z, Vector2(o.x, o.y))
	var a: Array = ARTEN[art]
	var t := z.randf()
	return [name_von(stern), 0.0, 0.0, 0.0, 99.0, lerpf(a[1], a[2], t), lerpf(a[3], a[4], t if art != "riese" else 1.0 - t), a[0], a[7], art]


## Wie viele Planeten ein Stern hat, ohne sie alle auszurechnen
static func anzahl(stern: String, art: String) -> int:
	var z := _zufall("zahl" + stern)
	return mini(z.randi_range(0, ARTEN[art][6]), z.randi_range(1, 7))


## Zeilen wie in Sterne.PLANETEN
static func planeten(stern: String, s: Array) -> Dictionary:
	var erg := {}
	var z := _zufall("planeten" + stern)
	var masse: float = ARTEN[s[9]][5]
	# Hier ist es so warm wie auf der Erde.
	var mild := float(s[6]) * pow(float(s[5]) / 5772.0, 2.0)
	var ae := maxf(mild * z.randf_range(0.14, 0.42), float(s[6]) * 0.00465 * 5.0)
	for i in anzahl(stern, s[9]):
		var warm := ae / mild
		var liste: Array = ["glut", "fels", "fels", "gas"] if warm < 0.45 else (["wueste", "fels", "wueste", "glut"] if warm < 0.8 else (["meer", "meer", "wueste", "mond"] if warm < 1.5 else (["mond", "wueste", "schnee", "gas"] if warm < 3.0 else ["gas", "gas", "schnee", "eis"])))
		var rezept: String = liste[z.randi() % liste.size()]
		var w: Array = WELTEN[rezept]
		var ton := Vector3(z.randf_range(0.80, 1.16), z.randf_range(0.76, 1.0), z.randf_range(0.70, 1.08))
		if rezept == "gas":
			ton = Vector3(z.randf_range(0.55, 1.15), z.randf_range(0.66, 0.96), z.randf_range(0.5, 1.2))
		elif rezept in ["fels", "mond"]:
			ton *= z.randf_range(0.72, 1.05)
		var luft: Color = w[5]
		if luft != Color.BLACK:
			luft = Color(clampf(luft.r * ton.x, 0, 1), clampf(luft.g * ton.y, 0, 1), clampf(luft.b * ton.z, 0, 1))
		var boden := ton if rezept != "glut" else Vector3(1.35, 0.60, 0.34)
		var klein: float = w[1][0]
		erg["%s_p%d" % [stern, i + 1]] = [stern, "%s %d" % [s[0], i + 1], ae, 365.25 * sqrt(ae * ae * ae / masse), lerpf(klein, w[1][1], z.randf()), w[0][z.randi() % (w[0] as Array).size()], ton, luft, rezept, boden,
			w[2], w[3][z.randi() % (w[3] as Array).size()], w[4][0]]
		ae *= z.randf_range(1.45, 2.3)
	return erg

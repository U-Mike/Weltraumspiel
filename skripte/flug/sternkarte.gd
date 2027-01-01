class_name Sternkarte
extends Control
## Raeumliche Karte der Milchstrasse. In der Mitte steht immer die Sonne, damit die Karte ueberall gleich aussieht. Ein Ring zeigt das Schiff.
## Nach oben im Bild geht es zur Mitte der Milchstrasse.
## Der Abstand zur Mitte ist gestaucht (logarithmisch), sonst waere entweder nur Proxima oder nur das Schwarze Loch zu sehen.
## Die flache Scheibe ist die Ebene der Milchstrasse, ein Strich zeigt, wie hoch ein Stern darueber oder darunter steht.

const MITTE := Vector2(960, 420)
const BREIT := Vector2(850.0, 300.0)
const HOCH := 190.0
const DRAUSSEN := Vector2(1470, 180)
const RINGE: Array[int] = [10, 100, 1000, 10000]
const POL := Milchstrasse.POL
const KERN := Milchstrasse.KERN

## Je Ziel: [Kennung, Name, Punkt im Bild, Fusspunkt auf der Ebene]
var ziele: Array[Array] = []
var gewaehlt := 0
var bild := Bildfeld.new(Rect2(200, 752, 460, 258.75))
var _hier := MITTE
var _namen := {}


## kennungen: Ziele in der Reihenfolge der Auswahl. hier: der Stern, bei dem das Schiff ist. Er gehoert nicht zu den Zielen.
func fuellen(kennungen: Array[String], hier: String) -> void:
	add_child(bild)
	var norden := (KERN - POL * KERN.dot(POL)).normalized()
	var osten := norden.cross(POL)
	for k: String in kennungen + ([hier] as Array[String]):
		var v := Sterne.platz(k)
		var r := _stauchen(v.length()) if k != "sonne" else 0.0
		v = v.normalized()
		var fuss := MITTE + Vector2(v.dot(osten) * BREIT.x, -v.dot(norden) * BREIT.y) * r
		var name_: String = "Sonne (Erde)" if k == "sonne" else Sterne.ort(k)["name"]
		if k == "aussen": # Liegt weit ueber der Scheibe, im Bild waere das mitten im Gedraenge.
			ziele.append([k, name_, DRAUSSEN, DRAUSSEN])
			continue
		ziele.append([k, name_, fuss - Vector2(0, v.dot(POL) * r * HOCH), fuss])
	_auseinander()
	_hier = ziele.pop_back()[2]
	_namen_setzen()


static func _stauchen(lj: float) -> float:
	return pow(clampf(log(maxf(lj, 2.6) / 2.5) / log(27500.0 / 2.5), 0.0, 1.05), 0.72)


## Punkte, die fast aufeinander laegen, ruecken ein wenig auseinander.
func _auseinander() -> void:
	for runde in 12:
		for i in ziele.size():
			var a: Vector2 = ziele[i][2]
			if ziele[i][0] == "sonne":
				ziele[i][2] = MITTE
			elif a.distance_to(MITTE) < 42.0:
				ziele[i][2] = MITTE + (a - MITTE).normalized() * 42.0
			for j in i:
				var d: Vector2 = (ziele[i][2] as Vector2) - (ziele[j][2] as Vector2)
				if d.length() < 34.0:
					var s := (d.normalized() if d.length() > 0.5 else Vector2.RIGHT) * (34.5 - d.length()) * 0.5
					ziele[i][2] += s
					ziele[j][2] -= s


## Sucht fuer jeden Namen einen freien Platz neben seinem Punkt. Wo keiner ist, steht der Name nur, wenn der Stern gewaehlt ist.
func _namen_setzen() -> void:
	var belegt: Array[Rect2] = [Rect2(_hier - Vector2(18, 18), Vector2(36, 36))]
	for lj in RINGE:
		belegt.append(Rect2(_ringschild(lj), Vector2(170, 26)))
	for z in ziele:
		belegt.append(Rect2((z[2] as Vector2) - Vector2(11, 11), Vector2(22, 22)))
	# Erst die Sonne und die fernen Ziele, zuletzt das Gedraenge der Nachbarsterne
	var reihe := range(ziele.size())
	reihe.sort_custom(func(a: int, b: int) -> bool: return _rang(a) > _rang(b))
	for i: int in reihe:
		var g := _breite(ziele[i][1], 28)
		for p: Vector2 in [Vector2(16, -17), Vector2(-16 - g, -17), Vector2(-g / 2.0, 12), Vector2(-g / 2.0, -46), Vector2(12, 6), Vector2(12, -40), Vector2(-12 - g, 6), Vector2(-12 - g, -40)]:
			var r := Rect2((ziele[i][2] as Vector2) + p, Vector2(g, 34))
			if r.position.x < 70.0 or r.end.x > 1850.0 or r.position.y < 70.0 or r.end.y > 735.0 or belegt.any(func(b: Rect2) -> bool: return b.intersects(r)):
				continue
			belegt.append(r)
			_namen[i] = r.position
			break


func _rang(i: int) -> float:
	return INF if ziele[i][0] == "sonne" else (ziele[i][3] as Vector2).distance_to(MITTE) + (1000.0 if Sterne.wunder(ziele[i][0]) != "" else 0.0)


## Wo an einem Ring seine Entfernung steht: rechts unten, dort ist am meisten Platz.
static func _ringschild(lj: int) -> Vector2:
	var w := deg_to_rad(90.0 if lj == 10 else 38.0)
	return MITTE + Vector2(cos(w) * BREIT.x, sin(w) * BREIT.y) * _stauchen(lj) + (Vector2(-70, 4) if lj == 10 else Vector2(10, 2))


func _breite(t: String, gr: int) -> float:
	return get_theme_default_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x


## Das naechste Ziel in dieser Richtung, oder dasselbe, wenn dort nichts mehr ist.
func nachbar(i: int, richtung: String) -> int:
	var hin: Vector2 = {"links": Vector2.LEFT, "rechts": Vector2.RIGHT, "hoch": Vector2.UP, "runter": Vector2.DOWN}[richtung]
	var best := i
	var wert := INF
	for j in ziele.size():
		var d: Vector2 = (ziele[j][2] as Vector2) - (ziele[i][2] as Vector2)
		var vor := d.dot(hin)
		var quer := absf(d.cross(hin))
		if j == i or vor < 3.0 or quer > vor * 2.2:
			continue
		if vor + quer * 1.6 < wert:
			wert = vor + quer * 1.6
			best = j
	return best


func zeigen(i: int) -> void:
	gewaehlt = i
	bild.zeigen(Zielbild.name_fuer(ziele[i][0]), "Echtes Foto" if Sterne.wunder(ziele[i][0]) == "nebel" else "")
	queue_redraw()


func _draw() -> void:
	var schrift := get_theme_default_font()
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.01, 0.02, 0.05))
	draw_string(schrift, Vector2(110, 96), "STERNKARTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Seite.AKZENT)
	for lj in RINGE:
		var r := _stauchen(lj)
		var p := PackedVector2Array()
		for k in 73:
			p.append(MITTE + Vector2(cos(k * TAU / 72.0) * BREIT.x, sin(k * TAU / 72.0) * BREIT.y) * r)
		draw_polyline(p, Color(0.25, 0.45, 0.65, 0.55), 2.0)
		var t := ("%d" % lj if lj < 1000 else Erkundung.punkte_zahl(lj)) + " Lichtjahre"
		draw_string(schrift, _ringschild(lj) + Vector2(0, 20), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.40, 0.58, 0.78))
	for i in ziele.size():
		draw_line(ziele[i][3], ziele[i][2], Color(0.35, 0.5, 0.7, 0.35 if i != gewaehlt else 0.9), 2.0)
	if gewaehlt < ziele.size():
		draw_dashed_line(_hier, ziele[gewaehlt][2], Seite.AKZENT, 3.0, 14.0)
	for i in ziele.size():
		_zeichen(ziele[i][0], ziele[i][2])
		if _namen.has(i) and i != gewaehlt:
			draw_string(schrift, (_namen[i] as Vector2) + Vector2(0, 27), ziele[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.74, 0.82, 0.92))
	draw_arc(_hier, 17.0, 0.0, TAU, 24, Color.WHITE, 3.0)
	draw_circle(_hier, 7.0, Color.WHITE)
	draw_arc(Vector2(1400, 80), 13.0, 0.0, TAU, 24, Color.WHITE, 3.0)
	draw_circle(Vector2(1400, 80), 5.0, Color.WHITE)
	draw_string(schrift, Vector2(1426, 92), "Hier ist dein Schiff", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(0.85, 0.90, 0.97))
	if gewaehlt >= ziele.size():
		return
	var z := ziele[gewaehlt]
	draw_arc(z[2], 22.0, 0.0, TAU, 32, Seite.WARNUNG, 4.0)
	var g := _breite(z[1], 34)
	var o: Vector2 = (z[2] as Vector2) + Vector2(32, -22)
	if o.x + g > 1830.0:
		o.x = z[2].x - 32.0 - g
	draw_rect(Rect2(o - Vector2(8, 2), Vector2(g + 16, 46)), Color(0.02, 0.05, 0.10, 0.92))
	draw_string(schrift, o + Vector2(0, 34), z[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Seite.WARNUNG)


func _zeichen(id: String, wo: Vector2) -> void:
	match Sterne.wunder(id) if id != "sonne" else "":
		"nebel":
			var f: Vector3 = Sterne.himmel("s_" + id)["schein"] * 3.0
			var c := Color(f.x, f.y, f.z)
			draw_circle(wo + Vector2(-5, 2), 12.0, Color(c, 0.45))
			draw_circle(wo + Vector2(5, -3), 10.0, Color(c.lightened(0.25), 0.55))
			draw_circle(wo, 3.0, Color.WHITE)
		"galaxie": # Der Aussichtspunkt: eine kleine Spirale
			draw_circle(wo, 13.0, Color(0.55, 0.65, 1.0, 0.25))
			for k in 2:
				var arm := PackedVector2Array()
				for i in 12:
					arm.append(wo + Vector2.from_angle(k * PI + i * 0.36) * (2.0 + i) * Vector2(1.1, 0.75))
				draw_polyline(arm, Color(0.80, 0.86, 1.0), 2.5, true)
			draw_circle(wo, 3.0, Color(1.0, 0.92, 0.75))
		"loch":
			draw_circle(wo, 13.0, Color(1.0, 0.62, 0.25))
			draw_circle(wo, 8.0, Color.BLACK)
		_:
			var c := Sterne.farbe(5772.0 if id == "sonne" else float(Sterne.STERNE[id][5]))
			draw_circle(wo, 11.0, Color(c, 0.25))
			draw_circle(wo, 6.5, c.lightened(0.3))

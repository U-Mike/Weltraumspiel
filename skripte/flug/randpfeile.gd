class_name Randpfeile
extends Node3D
## Kleine Pfeile am Bildrand: Sie zeigen zu den naechsten Zielen, die gerade nicht im Bild sind.
## Haengt am Wegweiser und damit an der Kamera. Alles liegt in der Bildebene, so weit weg wie die uebrige Anzeige.

const ANZAHL := 6
const WEIT := 12.0
## Tangens des halben Sichtfelds: rechnet halbe Bildhoehen in Meter um.
const TAN := 0.4663
const GROSS := 0.034
const SCHRIFT := 0.56
## Deckkraft: nur ein Hauch, das angewaehlte Ziel etwas kraeftiger
const DECK := 0.42
const DECK_GEWAEHLT := 0.75
## Raender: seitlich, oben (darueber stehen Tempo und Entfernung) und unten
const SEITE := 1.69
const OBEN := 0.76
const UNTEN := -0.92

var _wegweiser: Wegweiser
var _pfeile := MultiMesh.new()
var _namen := MultiMesh.new()
var _breiten := {}
## Name -> [Ort im Bild, Deckkraft]. Damit wandern die Pfeile weich, auch wenn ein Ziel genau hinten vorbeizieht.
var _stand := {}
## Seit dem letzten Verteilen vergangene Zeit und Bilder
var _seit := 0.0
var _bild := 0


func _init(wegweiser: Wegweiser, schildwerte: Dictionary) -> void:
	_wegweiser = wegweiser
	for m: MultiMesh in [_pfeile, _namen]:
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.use_custom_data = true
		m.mesh = QuadMesh.new()
		m.instance_count = ANZAHL
		var k := MultiMeshInstance3D.new()
		k.multimesh = m
		k.material_override = Himmel.material("randpfeil") if m == _pfeile else Himmel.material("schild_vorn", schildwerte)
		k.material_override.render_priority = 60 if m == _pfeile else 61
		k.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
		add_child(k)
	weg()


func weg() -> void:
	visible = false
	_stand.clear()
	_bild = 0


## Dreht die Pfeile in jedem Bild mit der Kamera mit. Neu verteilt werden sie nur in jedem zweiten Bild, denn das kostet viel
## Rechenzeit. Liefert, ob zeigen() dran ist.
func mitdrehen(blick: Basis, delta: float) -> bool:
	basis = blick.orthonormalized()
	_seit += delta
	_bild += 1
	return _bild % 2 == 1


## ziele: [Name, Richtung im Raum, halber Winkel der Scheibe, gewaehlt], die naechsten zuerst.
func zeigen(ziele: Array[Array]) -> void:
	visible = true
	var delta := _seit
	_seit = 0.0
	var zurueck := basis.inverse()
	var liste: Array[Dictionary] = []
	for z in ziele:
		if liste.size() == ANZAHL:
			break
		var v: Vector3 = zurueck * (z[1] as Vector3)
		var hin := Vector2(v.x, v.y)
		hin = hin.normalized() if hin.length() > 1e-4 else Vector2.RIGHT
		# Im Bild ist, wovon noch ein Stueck der Scheibe zu sehen ist.
		var drin := false
		if v.z < -0.05:
			var p := Vector2(v.x, v.y) / -v.z / TAN
			var r := tan(minf(z[2], 1.2)) / TAN * 0.95
			drin = absf(p.x) < 1.72 + r and p.y < 0.95 + r and p.y > -0.95 - r
		var alt: Array = _stand.get(z[0], [])
		var deck: float = move_toward(alt[1] if not alt.is_empty() else 0.0, 0.0 if drin else 1.0, delta * 4.0)
		# Von der Bildmitte aus bis an den Rand
		var mitte := Vector2(0.0, (OBEN + UNTEN) * 0.5)
		var halb := Vector2(SEITE, (OBEN - UNTEN) * 0.5)
		var am_rand := mitte + hin * minf(halb.x / maxf(absf(hin.x), 1e-4), halb.y / maxf(absf(hin.y), 1e-4))
		if not alt.is_empty() and alt[1] > 0.0:
			# Am Rand entlang statt quer durchs Bild
			var a := ((alt[0] as Vector2) - mitte) / halb
			var w := lerp_angle(a.angle(), ((am_rand - mitte) / halb).angle(), 1.0 - exp(-12.0 * delta))
			var u := Vector2.from_angle(w)
			am_rand = mitte + u / maxf(absf(u.x), absf(u.y)) * halb
		_stand[z[0]] = [am_rand, deck]
		if deck > 0.0:
			liste.append({"name": z[0], "ort": am_rand, "hin": hin, "deck": deck, "an": z[3], "oben": am_rand.y > mitte.y, "seite": absf((am_rand.x - mitte.x) / halb.x) >= absf((am_rand.y - mitte.y) / halb.y)})
	for n: String in _stand.keys():
		if not ziele.any(func(z: Array) -> bool: return z[0] == n):
			_stand.erase(n)
	_ausweichen(liste)
	for i in ANZAHL:
		if i >= liste.size():
			_pfeile.set_instance_color(i, Color(0, 0, 0, 0))
			_namen.set_instance_custom_data(i, Color(0, 0, 0, 0))
			_pfeile.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1e-4), Vector3.ZERO))
			continue
		var l := liste[i]
		var f := Wegweiser.GEWAEHLT if l["an"] else Wegweiser.RUHIG
		var deck: float = l["deck"] * (DECK_GEWAEHLT if l["an"] else DECK)
		var o: Vector2 = l["ort"]
		_pfeile.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, (l["hin"] as Vector2).angle()).scaled(Vector3.ONE * GROSS * 2.0 * TAN * WEIT), _raum(o)))
		_pfeile.set_instance_color(i, Color(f, deck))
		_namen.set_instance_transform(i, Transform3D(Basis.IDENTITY, _raum(o + _versatz(l))))
		_namen.set_instance_color(i, f)
		_namen.set_instance_custom_data(i, Color(_wegweiser.nummer(l["name"]), 0.0, SCHRIFT, deck))


static func _raum(p: Vector2) -> Vector3:
	return Vector3(p.x * TAN, p.y * TAN, -1.0) * WEIT


## Halbe Breite des Namens in halben Bildhoehen
func _breite(n: String) -> float:
	if not _breiten.has(n):
		_breiten[n] = minf(ThemeDB.fallback_font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x, 240.0) / 256.0 * 0.256 * SCHRIFT
	return _breiten[n]


## Wo der Name neben seinem Pfeil steht: immer zur Bildmitte hin.
func _versatz(l: Dictionary) -> Vector2:
	if l["seite"]:
		return Vector2(-signf((l["ort"] as Vector2).x) * (GROSS + 0.010 + _breite(l["name"])), 0.0)
	return Vector2(0.0, -0.055 if l["oben"] else 0.055)


## Pfeile und Namen ruecken am Rand auseinander, bis sie sich nicht mehr verdecken.
func _ausweichen(liste: Array[Dictionary]) -> void:
	for l in liste:
		var o: Vector2 = l["ort"]
		if not l["seite"]:
			o.x = clampf(o.x, -SEITE + _breite(l["name"]), SEITE - _breite(l["name"]))
			l["ort"] = o
	for l in liste:
		l["platz"] = _platzbedarf(l)
	for runde in 8:
		var ruhig := true
		for i in liste.size():
			for j in i:
				var a := liste[i]
				var b := liste[j]
				var ma: Vector2 = (a["ort"] as Vector2) + _versatz(a) * 0.5
				var mb: Vector2 = (b["ort"] as Vector2) + _versatz(b) * 0.5
				var ga: Vector2 = a["platz"]
				var gb: Vector2 = b["platz"]
				var x := ga.x + gb.x - absf(ma.x - mb.x)
				var y := ga.y + gb.y - absf(ma.y - mb.y)
				if x <= 0.0 or y <= 0.0:
					continue
				ruhig = false
				if a["seite"] and b["seite"]:
					var s := (1.0 if ma.y > mb.y else -1.0) * y * 0.52
					a["ort"] = Vector2(a["ort"].x, clampf(a["ort"].y + s, UNTEN, OBEN))
					b["ort"] = Vector2(b["ort"].x, clampf(b["ort"].y - s, UNTEN, OBEN))
				elif a["seite"] or b["seite"]: # In der Ecke gibt der Pfeil an der Seite nach.
					var k := a if a["seite"] else b
					var s := (-1.0 if (b if a["seite"] else a)["oben"] else 1.0) * y * 1.02
					k["ort"] = Vector2(k["ort"].x, clampf(k["ort"].y + s, UNTEN, OBEN))
				else:
					var s := (1.0 if ma.x > mb.x else -1.0) * x * 0.52
					a["ort"] = Vector2(clampf(a["ort"].x + s, -SEITE + 0.1, SEITE - 0.1), a["ort"].y)
					b["ort"] = Vector2(clampf(b["ort"].x - s, -SEITE + 0.1, SEITE - 0.1), b["ort"].y)
		if ruhig:
			return


func _platzbedarf(l: Dictionary) -> Vector2:
	return Vector2(GROSS * 0.5 + _breite(l["name"]) + 0.02, 0.031) if l["seite"] else Vector2(maxf(_breite(l["name"]), GROSS) + 0.02, 0.052)

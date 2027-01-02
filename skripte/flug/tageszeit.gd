class_name Tageszeit
extends RefCounted
## Tag und Nacht auf dem Boden, nur im freien Flug: Die Sonne geht auf und unter, Himmel, Schatten und Farben gehen mit.
## winkel ist ihr Stand auf der Bahn: 0 = Aufgang, 90 Grad = am hoechsten, 180 Grad = Untergang, danach Nacht.
## Die Bahnen sind dieselben wie in werkzeuge/gelaende_backen.py, denn die Schatten sind fuer sie vorausgerechnet.

## Landschaft: Aufgang in Grad (0 = vorn, rechts herum), Seite, zu der die Bahn kippt, groesste Hoehe in Grad
const WEGE := {"mond": [-39.56, -1, 62.0], "mars": [156.93, -1, 62.0], "jupiter": [-49.75, -1, 62.0], "merkur": [55.08, 1, 62.0], "enceladus": [-115.38, -1, 62.0],
	"pluto": [-109.31, -1, 62.0], "venusboden": [-22.79, -1, 72.0], "erde": [-37.08, -1, 62.0]}
## Karte: Licht der Sonne und Licht von ueberall, so wie es in gelaende_backen.py steht
const LICHT := {
	"mond": [Vector3(2.09, 2.00, 1.86), Vector3(0.024, 0.030, 0.045)], "mars": [Vector3(1.75, 1.55, 1.30), Vector3(0.34, 0.25, 0.20)],
	"jupiter": [Vector3(1.31, 1.10, 0.88), Vector3(0.32, 0.28, 0.26)], "venus": [Vector3(1.28, 1.13, 0.78), Vector3(0.32, 0.26, 0.18)],
	"neptun": [Vector3(1.00, 1.13, 1.28), Vector3(0.16, 0.25, 0.40)], "merkur": [Vector3(4.05, 3.63, 3.00), Vector3(0.041, 0.052, 0.088)],
	"enceladus": [Vector3(1.18, 1.12, 1.02), Vector3(0.12, 0.17, 0.27)], "pluto": [Vector3(1.16, 1.06, 0.96), Vector3(0.055, 0.078, 0.145)],
	"venusboden": [Vector3(1.15, 0.65, 0.30), Vector3(1.15, 0.65, 0.30)], "erde": [Vector3(1.90, 1.72, 1.45), Vector3(0.26, 0.36, 0.52)],
}
## So viel Rot, Gruen und Blau verliert das Licht in der Luft. Auf dem Mars ist es andersherum: Dort ist die Abendsonne blaeulich.
const LUFT := Vector3(0.030, 0.085, 0.200)
const MARSLUFT := Vector3(0.075, 0.060, 0.045)
## So hell bleibt die Nacht, damit man nicht gegen Berge fliegt
const NACHT := Vector3(0.011, 0.016, 0.030)

var winkel := 0.0
## Richtung zur Sonne
var sonne := Vector3.UP
## 1 = Tag, 0 = Nacht
var hell := 1.0
## Wie stark die Sonne das Schiff trifft
var direkt := 1.0
## Wie sehr sie blendet. Tief am Horizont sieht man ihre Scheibe.
var blendet := 1.0
var himmel: Himmel
var _gelaende: Gelaende
var _aufgang := Vector3.FORWARD
var _oben := Vector3.UP
var _licht := []
var _dom: ShaderMaterial
var _farben := []
var _rot := Color.BLACK
var _luft := LUFT
var _truebe := false
var _sterne: Basis
var _mars := false
## Bei dieser Sonnenhoehe (Sinus) gilt LICHT. Steht sie hoeher, wird es nur noch wenig heller, sonst waere mittags alles weiss.
var _gerechnet := 0.4
## Was nur im Licht zu sehen ist, zum Beispiel Fontaenen: [Material, Staerke]
var _leuchter: Array[Array] = []


func _init(h: Himmel, g: Gelaende, netz: String, bild: String, funde: Array) -> void:
	himmel = h
	_gerechnet = h.sonne.y
	_gelaende = g
	var w: Array = WEGE[netz]
	var a := deg_to_rad(w[0])
	var b := a + float(w[1]) * PI / 2.0
	var t := deg_to_rad(w[2])
	_aufgang = Vector3(sin(a), 0, -cos(a))
	_oben = Vector3(sin(b) * cos(t), sin(t), -cos(b) * cos(t))
	_licht = LICHT[bild]
	_dom = h.mit_tageszeit()
	var o := Himmel.werte(h.art)
	_truebe = o.has("ohne_sonne")
	_sterne = h._fern.basis
	if _dom != null:
		_farben = o["dom"]
		_mars = h.art == "mars_boden"
		if _mars:
			_luft = MARSLUFT
		var f: Color = _farben[0]
		# Abendrot: auf der Erde orange, anderswo eine waermere Spielart der Himmelsfarbe
		_rot = Color(0.50, 0.58, 0.68) if _mars else Color(1.0, 0.50, 0.20) if h.art == "erde_boden" else f.lerp(Color(1.0, 0.46, 0.20), 0.62)
	for x: Array in funde:
		var m := (x[0] as GeometryInstance3D).material_override as ShaderMaterial if x[0] is GeometryInstance3D else null
		if m != null and m.shader.resource_path.ends_with("fontaene.gdshader"):
			var s: Variant = m.get_shader_parameter("staerke")
			_leuchter.append([m, 1.0 if s == null else float(s)])


func _mal(f: Color, v: Vector3) -> Color:
	return Color(f.r * v.x, f.g * v.y, f.b * v.z)


## Richtung zur Sonne bei diesem Winkel
func richtung(w: float) -> Vector3:
	return _aufgang * cos(w) + _oben * sin(w)


## Der Winkel, bei dem die Sonne so hoch steht. hoch: Sinus der Hoehe, morgens: vor oder nach dem Mittag
func winkel_fuer(hoch: float, morgens: bool) -> float:
	var w := asin(clampf(hoch / _oben.y, -1.0, 1.0))
	return w if morgens else PI - w


## Stellt alles auf diesen Winkel. ueber: So hoch ist das Schiff ueber dem Boden, von weiter oben sieht man die Sonne laenger.
func stellen(w: float, ueber: float) -> void:
	winkel = fposmod(w + PI / 2.0, TAU) - PI / 2.0
	sonne = richtung(winkel)
	var e := sonne.y
	var schein := Vector3.ONE
	var ab := Color.WHITE
	var g := _gelaende.material
	var rot := 0.0
	if _dom != null:
		hell = smoothstep(-0.24, 0.22, e)
		var weg := 1.0 / (maxf(e, 0.0) + 0.08) - 1.0 / 0.55
		schein = Vector3(exp(-_luft.x * weg), exp(-_luft.y * weg), exp(-_luft.z * weg)).min(Vector3.ONE * 1.1)
		direkt = smoothstep(-0.02, 0.05, e)
		rot = exp(-pow((e + 0.01) / 0.14, 2.0)) * (0.35 if _truebe else 0.9)
		_dom_malen(e, schein, rot)
		ab = Color(1.0, 1.0, 1.0).lerp(_rot, rot * 0.45)
	else:
		direkt = smoothstep(-0.015, 0.025, e)
		hell = direkt
	var sicht := schein * direkt
	g.set_shader_parameter("bahn", Vector2(cos(winkel), sin(winkel)))
	g.set_shader_parameter("stand", Vector2(_wurzel(winkel), _wurzel(PI - winkel)))
	g.set_shader_parameter("sonnenschein", (_licht[0] as Vector3) * schein * smoothstep(-0.03, 0.02, e) * pow(_gerechnet / maxf(e, _gerechnet), 0.7))
	# Ohne Luft kommt das Licht im Schatten vom Boden ringsum und vom Planeten am Himmel. Nachts bleibt der Planet, je nachdem, wie voll er ist.
	var planet := 0.5 - 0.5 * (himmel._schein[0] as Vector3).normalized().dot(sonne) if _dom == null else 0.0
	var tags := (_licht[1] as Vector3) * Vector3(ab.r, ab.g, ab.b)
	var nachts := NACHT + (himmel._schein[1] as Vector3) * planet * 0.10
	g.set_shader_parameter("umgebung", nachts.max(tags * hell * hell))
	himmel.tag_licht(sonne, sicht, lerpf(0.20 + 0.25 * planet, 1.0, hell) * Vector3(ab.r, ab.g, ab.b))
	# Die Scheibe der Sonne geht dort unter, wo man den Rand des Bodens sieht.
	var k := _gelaende.kruemmung
	var weit := minf(sqrt(maxf(ueber, 1.0) / maxf(k, 1e-6)), _gelaende.sichtweite)
	var tiefer := (maxf(ueber, 1.0) / weit + k * weit) * (1.0 - smoothstep(-0.02, 0.30, e))
	var tief := 1.0 - smoothstep(0.03, 0.42, e) if _dom != null else 0.0
	himmel.sonnenscheibe((sonne + Vector3.DOWN * tiefer).normalized(), schein if _dom != null else Vector3.ONE, 0.0 if _truebe or e < -0.16 else lerpf(1.0, 0.42, tief), 1.0 - tief)
	blendet = direkt * (lerpf(0.8, 0.12, tief) if _dom != null else 0.4)
	if _dom != null:
		_dom.set_shader_parameter("kimm", tiefer)
		g.set_shader_parameter("kimm", tiefer)
	himmel._fern.basis = Basis(_aufgang.cross(_oben).normalized(), winkel) * _sterne
	for x in _leuchter:
		x[0].set_shader_parameter("staerke", float(x[1]) * lerpf(0.12, 1.0, hell))


func _wurzel(w: float) -> float:
	return signf(w) * sqrt(absf(w) / (PI / 2.0))


func _dom_malen(e: float, schein: Vector3, rot: float) -> void:
	var nacht := Color(0.040, 0.052, 0.085)
	var tief := 1.0 - smoothstep(-0.16, 0.10, e)
	# Nach Sonnenuntergang wird der Himmel erst tiefblau und dann schwarz.
	var h := (_farben[0] as Color) * lerpf(hell, hell * 0.72, tief)
	var z := (_farben[1] as Color) * lerpf(hell, hell * 0.80, tief)
	var werte := {
		"horizont": Color(maxf(h.r, nacht.r), maxf(h.g, nacht.g), maxf(h.b, nacht.b)),
		"zenit": Color(maxf(z.r, nacht.r * 0.5), maxf(z.g, nacht.g * 0.5), maxf(z.b, nacht.b * 0.5)),
		"unten": (_farben[2] as Color) * maxf(hell, 0.06),
		"schein": _mal(_farben[3], schein) * (smoothstep(-0.14, 0.06, e) * (0.3 if _truebe else lerpf(0.34, 1.0, smoothstep(0.10, 0.48, e)))),
		"abendrot": _rot * lerpf(0.55, 1.0, smoothstep(-0.14, 0.02, e)),
		"gegenrot": (_rot * 0.62).lerp(h, 0.45),
		"rotkraft": rot,
		"sonnenseite": Vector2(sonne.x, sonne.z).normalized(),
	}
	for m: ShaderMaterial in [_dom, _gelaende.material]:
		for n: String in werte:
			m.set_shader_parameter(n, werte[n])
	_gelaende.material.set_shader_parameter("dunstkraft", lerpf(0.45, 1.0, smoothstep(-0.12, 0.16, e))) # In der Daemmerung stehen die Berge dunkel vor dem Himmel.
	_dom.set_shader_parameter("deckung", 1.0 if _truebe else lerpf(0.12, 1.0, smoothstep(0.0, 0.42, hell)))
	himmel._fern.visible = hell < 0.42 and not _truebe


func worte() -> String:
	var g := rad_to_deg(winkel)
	if absf(g - 90.0) < 25.0:
		return "Mittag"
	if absf(g) <= 6.0:
		return "Sonnenaufgang"
	if absf(g - 180.0) <= 6.0:
		return "Sonnenuntergang"
	if g > 0.0 and g < 180.0:
		return "Vormittag" if g < 90.0 else "Nachmittag"
	if g > -18.0 and g < 0.0:
		return "Morgendämmerung"
	if g > 180.0 and g < 198.0:
		return "Abenddämmerung"
	return "Nacht"

class_name Sonnensystem
extends RefCounted
## Wo die Planeten heute wirklich stehen. Bahnelemente: JPL, "Approximate Positions of the Planets" (gueltig 1800 bis 2050),
## Ceres aus der JPL-Datenbank kleiner Koerper. Laeuft die Zeit im freien Flug schneller, ruecken alle weiter (stellen).
## Alle Orte in Kilometern, Mitte Sonne, x zum Fruehlingspunkt, z senkrecht auf der Erdbahn.

const AE := 149597870.7
## a, e, Neigung, mittlere Laenge, Laenge des Perihels, Laenge des Knotens, dahinter jeweils die Aenderung im Jahrhundert
const BAHNEN := {
	"merkur": [0.38709927, 0.20563593, 7.00497902, 252.25032350, 77.45779628, 48.33076593, 0.00000037, 0.00001906, -0.00594749, 149472.67411175, 0.16047689, -0.12534081],
	"venus": [0.72333566, 0.00677672, 3.39467605, 181.97909950, 131.60246718, 76.67984255, 0.00000390, -0.00004107, -0.00078890, 58517.81538729, 0.00268329, -0.27769418],
	"erde": [1.00000261, 0.01671123, -0.00001531, 100.46457166, 102.93768193, 0.0, 0.00000562, -0.00004392, -0.01294668, 35999.37244981, 0.32327364, 0.0],
	"mars": [1.52371034, 0.09339410, 1.84969142, -4.55343205, -23.94362959, 49.55953891, 0.00001847, 0.00007882, -0.00813131, 19140.30268499, 0.44441088, -0.29257343],
	"guertel": [2.7660431, 0.0785010, 10.58769, 0.0, 153.90562, 80.26859, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	"jupiter": [5.20288700, 0.04838624, 1.30439695, 34.39644051, 14.72847983, 100.47390909, -0.00011607, -0.00013253, -0.00183714, 3034.74612775, 0.21252668, 0.20469106],
	"saturn": [9.53667594, 0.05386179, 2.48599187, 49.95424423, 92.59887831, 113.66242448, -0.00125060, -0.00050991, 0.00193609, 1222.49362201, -0.41897216, -0.28867794],
	"uranus": [19.18916464, 0.04725744, 0.77263783, 313.23810451, 170.95427630, 74.01692503, -0.00196176, -0.00004397, -0.00242939, 428.48202785, 0.40805281, 0.04240589],
	"neptun": [30.06992276, 0.00859048, 1.77004347, -55.12002969, 44.96476227, 131.78422574, 0.00026291, 0.00005105, 0.00035372, 218.45945325, -0.32241464, -0.00508664],
	"pluto": [39.48211675, 0.24882730, 17.14001206, 238.92903833, 224.06891629, 110.30393684, -0.00031596, 0.00005170, 0.00004818, 145.20780515, -0.04062942, -0.01183482],
}
## Mittlere Anomalie von Ceres am Julianischen Tag 2459600,5 und Bewegung in Grad je Tag.
const CERES := [2459600.5, 291.3755993, 0.21424735]
## Kometen: Abstand der Sonnennaehe in AE, Neigung, Knoten, Winkel vom Knoten zum Perihel, Tag der Sonnennaehe, Umlaufzeit in Tagen und wie
## kraeftig ihr Schweif wird (1 = Halley). Encke und 67P: Minor Planet Center, Juli 2026. Halley: NASA JPL fuer 2061, die Umlaufzeit
## reicht von der letzten Sonnennaehe (9. Februar 1986) bis zur naechsten (28. Juli 2061).
const KOMETEN := {
	"halley": [0.59278, 161.96, 59.396, 112.05, 2474033.5, 27562.5, 1.0],
	"encke": [0.338646, 11.3479, 334.0194, 187.2852, 2461446.7289, 1206.35, 0.45],
	"tschuri": [1.212240, 3.8663, 36.2905, 22.2373, 2461871.0117, 2349.70, 0.65],
}
const SCHIEFE := 23.43928
## Diese Monde sind eigene Ziele. Auf der grossen Karte stehen sie dort, wo ihr Planet steht: [Planet, echter Abstand in km].
const MONDE := {"mond": ["erde", 384400.0], "enceladus": ["saturn", 238000.0]}

## Nur fuer Tests: feste Uhrzeit statt der echten (Sekunden seit 1970). 0 = aus
static var probezeit := 0.0

## Julianischer Tag, fuer den gerechnet wird.
var tag := 0.0
## Ort -> Kilometer [x, y, z]. Der Stern steht in der Mitte.
var orte := {}
var stern := "sonne"
## Von weitem als Punkt zu sehen: Ort -> [Name, Farbe, Groesse]
var fern := {}
## Warpziele von innen nach aussen
var ziele: Array[String] = []
## Weiter weg vom Stern geht es ohne Warp nicht (Kilometer).
var rand := 8.0e9
## Andere Sterne: Planet -> [Abstand in km, Umlaufzeit in Tagen, Stand zu Beginn]
var _bahnen := {}


## unix: Sekunden seit 1970. Geht die Uhr des Geraets offensichtlich falsch, gilt der Tag, an dem das Spiel entstand.
func _init(unix := -1.0, stern_ := "sonne") -> void:
	tag = jetzt(unix)
	stern = stern_
	orte[stern] = PackedFloat64Array([0.0, 0.0, 0.0])
	if stern != "sonne":
		_anderer_stern()
		return
	fern = Wegweiser.FERNE
	ziele.assign(Erkundung.ZIELE)
	stellen(tag)


## Dieser Augenblick als Julianischer Tag
static func jetzt(unix := -1.0) -> float:
	if unix < 0.0:
		unix = probezeit if probezeit > 0.0 else Time.get_unix_time_from_system()
	if unix < 1767225600.0 or unix > 2524608000.0: # vor 2026 oder nach 2050
		unix = 1798588800.0
	return unix / 86400.0 + 2440587.5


## Richtung von der Erde zur Sonne im Netz der Sterne (siehe mondbahn.gd), unabhaengig davon, wo die Planeten gerade stehen
static func sonne_von_erde(tag_: float) -> Vector3:
	var p := _kepler("erde", tag_)
	return (sterne().transposed() * Vector3(-p[0], -p[1], -p[2])).normalized()


## Rechnet alle Orte fuer diesen Julianischen Tag neu.
func stellen(neu: float) -> void:
	tag = neu
	if stern != "sonne":
		for id in ziele:
			orte[id] = _kreisbahn(id)
		return
	for n: String in BAHNEN:
		orte[n] = _kepler(n, tag)
	for n: String in KOMETEN:
		orte[n] = _komet(n, tag)
	for m: String in MONDE:
		orte[m] = orte[MONDE[m][0]]


## Kreisbahnen mit echtem Abstand und echter Umlaufzeit. Wo auf ihrer Bahn die Planeten gerade stehen, ist geschaetzt.
func _anderer_stern() -> void:
	var weit_ := 4.0 * Erkundung.LEINE * float(Sterne.zeile(stern)[6]) * Sterne.SONNE_KM / Sterne.GROSS if Sterne.wunder(stern) == "" else 0.0
	if weit_ == 0.0: # Nebel, Schwarzes Loch oder die ganze Milchstrasse
		weit_ = 4.0 * Erkundung.LEINE * float(Sterne.ort(stern)["koerper"][0][2]) / float(Sterne.himmel("s_" + stern)["radius"])
	for tafel: Dictionary in [Sterne.planeten(stern), Sterne.BEGLEITER]:
		for id: String in tafel:
			var p: Array = tafel[id]
			if p[0] != stern:
				continue
			var r: float = float(p[2]) * AE
			_bahnen[id] = [r, float(p[3]), float(hash(id) % 1000) / 1000.0]
			orte[id] = _kreisbahn(id)
			fern[id] = [p[1], Sterne.punktfarbe(id), 1.7 if tafel == Sterne.BEGLEITER else (0.8 if float(p[4]) < 12000.0 else 1.15)]
			ziele.append(id)
			weit_ = maxf(weit_, r * 3.0)
	rand = weit_


func _kreisbahn(id: String) -> PackedFloat64Array:
	return ort_am_tag(id, tag)


## Ort eines fremden Planeten an irgendeinem Tag, in km
func ort_am_tag(id: String, tag_: float) -> PackedFloat64Array:
	var b: Array = _bahnen[id]
	var w := TAU * (fposmod(tag_ / (b[1] as float), 1.0) + (b[2] as float))
	return PackedFloat64Array([b[0] * cos(w), b[0] * sin(w), 0.0])


## Ort eines Planeten oder Kometen unserer Sonne an irgendeinem Tag, in AE
static func ort_am(n: String, tag_: float) -> Vector3:
	var p := _komet(n, tag_) if KOMETEN.has(n) else _kepler(n, tag_)
	return Vector3(p[0] / AE, p[1] / AE, p[2] / AE)


## So viele Tage dauert hier ein Jahr. 0 = unsere Planeten oder ein Stern.
func jahr(id: String) -> float:
	return _bahnen[id][1] if _bahnen.has(id) else 0.0


## Die ganze Bahn als Punkte in AE, in Flugrichtung, gleichmaessig verteilt auch dort, wo ein Komet schnell ist
static func bahnlinie(n: String, tag_: float, zahl: int) -> PackedVector3Array:
	var l := PackedVector3Array()
	var a: float
	var e: float
	var lage_: Array[float] # Winkel vom Knoten zum Perihel, Knoten, Neigung
	if KOMETEN.has(n):
		var k: Array = KOMETEN[n]
		a = pow(float(k[5]) / 365.256898, 2.0 / 3.0)
		e = 1.0 - float(k[0]) / a
		lage_ = [deg_to_rad(k[3]), deg_to_rad(k[2]), deg_to_rad(k[1])]
	else:
		var t := (tag_ - 2451545.0) / 36525.0
		var b: Array = BAHNEN[n]
		a = b[0] + b[6] * t
		e = b[1] + b[7] * t
		lage_ = [deg_to_rad(b[4] + b[10] * t - b[5] - b[11] * t), deg_to_rad(b[5] + b[11] * t), deg_to_rad(b[2] + b[8] * t)]
	for i in zahl:
		var u := TAU * i / zahl
		u -= 0.75 * e * sin(u) # Nahe der Sonne biegt sich die Bahn am staerksten, dort liegen die Punkte dichter.
		var p := _im_raum(a * (cos(u) - e), a * sqrt(1.0 - e * e) * sin(u), lage_[0], lage_[1], lage_[2])
		l.append(Vector3(p[0], p[1], p[2]))
	return l


static func _kepler(n: String, tag_: float) -> PackedFloat64Array:
	var t := (tag_ - 2451545.0) / 36525.0
	var b: Array = BAHNEN[n]
	var a: float = b[0] + b[6] * t
	var e: float = b[1] + b[7] * t
	var i := deg_to_rad(b[2] + b[8] * t)
	var knoten := deg_to_rad(b[5] + b[11] * t)
	var perihel := deg_to_rad(b[4] + b[10] * t)
	var m := deg_to_rad(b[3] + b[9] * t) - perihel
	if n == "guertel":
		m = deg_to_rad(CERES[1] + CERES[2] * (tag_ - CERES[0]))
	m = wrapf(m, -PI, PI)
	var u := m + e * sin(m)
	for k in 8:
		u -= (u - e * sin(u) - m) / (1.0 - e * cos(u))
	var x := a * (cos(u) - e) * AE
	var y := a * sqrt(1.0 - e * e) * sin(u) * AE
	return _im_raum(x, y, perihel - knoten, knoten, i)


## Aus der Ebene der Bahn in den Raum. w = Winkel vom Knoten zum Perihel
static func _im_raum(x: float, y: float, w: float, knoten: float, i: float) -> PackedFloat64Array:
	var x1 := x * cos(w) - y * sin(w)
	var y1 := x * sin(w) + y * cos(w)
	return PackedFloat64Array([x1 * cos(knoten) - y1 * cos(i) * sin(knoten), x1 * sin(knoten) + y1 * cos(i) * cos(knoten), y1 * sin(i)])


static func _komet(n: String, tag_: float) -> PackedFloat64Array:
	var b: Array = KOMETEN[n]
	var a := pow(float(b[5]) / 365.256898, 2.0 / 3.0)
	var e := 1.0 - float(b[0]) / a
	var m := wrapf((tag_ - float(b[4])) / float(b[5]), -0.5, 0.5) * TAU
	var u := m + 0.85 * e * signf(m) # Die Bahn ist sehr langgestreckt, darum der groessere Anfang und mehr Schritte.
	for k in 25:
		u -= (u - e * sin(u) - m) / (1.0 - e * cos(u))
	return _im_raum(a * (cos(u) - e) * AE, a * sqrt(1.0 - e * e) * sin(u) * AE, deg_to_rad(b[3]), deg_to_rad(b[2]), deg_to_rad(b[1]))


## Abstand eines Kometen von der Sonne in AE
func sonnenweite(n: String) -> float:
	return km(n, "sonne") / AE


## Wie kraeftig Eis verdampft: 0 = tief gefroren, weiter draussen als 3 AE, 1 = naeher an der Sonne als die Erde
func aktiv(n: String) -> float:
	return 1.0 - smoothstep(0.9, 3.2, sonnenweite(n)) if KOMETEN.has(n) else 0.0


## Wohin ein Komet gerade fliegt
func flugrichtung(n: String) -> Vector3:
	var p: PackedFloat64Array = orte[n]
	var q := _komet(n, tag + 0.2)
	return Vector3(q[0] - p[0], q[1] - p[1], q[2] - p[2]).normalized()


## Julianischer Tag, an dem er nach diesem Tag das naechste Mal der Sonne am naechsten ist
static func sonnennaehe(n: String, ab: float) -> float:
	var b: Array = KOMETEN[n]
	return float(b[4]) + ceilf((ab - float(b[4])) / float(b[5])) * float(b[5])


## Richtung von a nach b.
func richtung(a: String, b: String) -> Vector3:
	var p: PackedFloat64Array = orte[a]
	var q: PackedFloat64Array = orte.get(b, PackedFloat64Array([0, 0, 0]))
	var x := q[0] - p[0]
	var y := q[1] - p[1]
	var z := q[2] - p[2]
	var l := sqrt(x * x + y * y + z * z)
	return Vector3(x / l, y / l, z / l) if l > 0.0 else Vector3.ZERO


func km(a: String, b: String) -> float:
	for m: String in [a, b]:
		if MONDE.has(m) and MONDE[m][0] in [a, b]:
			return MONDE[m][1]
	var p: PackedFloat64Array = orte[a]
	var q: PackedFloat64Array = orte.get(b, PackedFloat64Array([0, 0, 0]))
	return sqrt(pow(q[0] - p[0], 2) + pow(q[1] - p[1], 2) + pow(q[2] - p[2], 2))


## Entfernung in Worten.
func weit(a: String, b: String) -> String:
	return worte(km(a, b))


static func worte(d: float) -> String:
	if d >= 0.1 * Sterne.LJ_KM:
		return lichtjahre(d / Sterne.LJ_KM)
	if d < 1e6:
		return "%d.000 km" % roundi(d / 1000.0)
	if d < 1e9:
		return "%d Mio. km" % roundi(d / 1e6)
	return "%s Mrd. km" % ("%.1f" % (d / 1e9)).replace(".", ",")


static func lichtjahre(lj: float) -> String:
	if lj >= 1000.0:
		return "%s Lichtjahre" % Erkundung.punkte_zahl(roundi(lj))
	return ("%.1f Lichtjahre" % lj if lj < 100.0 else "%d Lichtjahre" % roundi(lj)).replace(".", ",")


## Dreht das Sonnensystem so in den Raum des Spiels, dass die Sonne von diesem Ort aus genau dort steht, wo sein Himmel sie zeigt.
## Die Bahnebene liegt dabei so waagerecht wie moeglich. Alle Winkel zwischen Sonne, Planeten und Sternen bleiben echt.
func lage(von: String, sonne: Vector3) -> Basis:
	var s := richtung(von, stern)
	if von == "aussen": # Von schraeg oben auf die Scheibe, die Sonne auf der nahen Seite
		return _achsen(sonne.normalized(), Vector3.UP) * _achsen((sterne() * (Sterne.mitte(von) - Sterne.platz(von))).normalized(), sterne() * Milchstrasse.POL).transposed()
	if von == stern: # Beim Stern selbst kommt das Schiff von der Sonne her an.
		s = (sterne() * Sterne.platz(stern)).normalized() if stern != "sonne" else Vector3(0.8, 0.6, 0.0)
	return _achsen(sonne.normalized(), Vector3.UP) * _achsen(s, Vector3(0, 0, 1)).transposed()


static func _achsen(vorn: Vector3, oben: Vector3) -> Basis:
	var o := (oben - vorn * oben.dot(vorn)).normalized()
	return Basis(vorn, o, vorn.cross(o))


## Die Sterne liegen im Himmelsnetz nach Rektaszension und Deklination (y = Himmelspol). Das hier dreht sie auf die Erdbahnebene.
static func sterne() -> Basis:
	var e := deg_to_rad(SCHIEFE)
	return Basis(Vector3(1, 0, 0), Vector3(0, sin(e), cos(e)), Vector3(0, -cos(e), sin(e)))

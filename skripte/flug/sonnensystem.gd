class_name Sonnensystem
extends RefCounted
## Wo die Planeten heute wirklich stehen. Bahnelemente: JPL, "Approximate Positions of the Planets" (gueltig 1800 bis 2050),
## Ceres aus der JPL-Datenbank kleiner Koerper, der Mond aus den groessten Gliedern der Mondbahn.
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
const SCHIEFE := 23.43928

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


## unix: Sekunden seit 1970. Geht die Uhr des Geraets offensichtlich falsch, gilt der Tag, an dem das Spiel entstand.
func _init(unix := Time.get_unix_time_from_system(), stern_ := "sonne") -> void:
	if unix < 1767225600.0 or unix > 2524608000.0: # vor 2026 oder nach 2050
		unix = 1798588800.0
	tag = unix / 86400.0 + 2440587.5
	stern = stern_
	orte[stern] = PackedFloat64Array([0.0, 0.0, 0.0])
	if stern != "sonne":
		_anderer_stern()
		return
	fern = Wegweiser.FERNE
	ziele.assign(Erkundung.ZIELE)
	for n: String in BAHNEN:
		orte[n] = _kepler(n)
	orte["mond"] = _dazu(orte["erde"], _mond())
	orte["enceladus"] = orte["saturn"]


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
			var w := TAU * (fposmod(tag / float(p[3]), 1.0) + float(hash(id) % 1000) / 1000.0)
			orte[id] = PackedFloat64Array([r * cos(w), r * sin(w), 0.0])
			fern[id] = [p[1], Sterne.punktfarbe(id), 1.7 if tafel == Sterne.BEGLEITER else (0.8 if float(p[4]) < 12000.0 else 1.15)]
			ziele.append(id)
			weit_ = maxf(weit_, r * 3.0)
	rand = weit_


static func _dazu(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	return PackedFloat64Array([a[0] + b[0], a[1] + b[1], a[2] + b[2]])


func _kepler(n: String) -> PackedFloat64Array:
	var t := (tag - 2451545.0) / 36525.0
	var b: Array = BAHNEN[n]
	var a: float = b[0] + b[6] * t
	var e: float = b[1] + b[7] * t
	var i := deg_to_rad(b[2] + b[8] * t)
	var knoten := deg_to_rad(b[5] + b[11] * t)
	var perihel := deg_to_rad(b[4] + b[10] * t)
	var m := deg_to_rad(b[3] + b[9] * t) - perihel
	if n == "guertel":
		m = deg_to_rad(CERES[1] + CERES[2] * (tag - CERES[0]))
	m = wrapf(m, -PI, PI)
	var u := m + e * sin(m)
	for k in 8:
		u -= (u - e * sin(u) - m) / (1.0 - e * cos(u))
	var x := a * (cos(u) - e) * AE
	var y := a * sqrt(1.0 - e * e) * sin(u) * AE
	var w := perihel - knoten
	var x1 := x * cos(w) - y * sin(w)
	var y1 := x * sin(w) + y * cos(w)
	return PackedFloat64Array([x1 * cos(knoten) - y1 * cos(i) * sin(knoten), x1 * sin(knoten) + y1 * cos(i) * cos(knoten), y1 * sin(i)])


## Vom Erdmittelpunkt aus, auf rund ein halbes Grad genau.
func _mond() -> PackedFloat64Array:
	var d := tag - 2451545.0
	var l := 218.316 + 13.176396 * d
	var m := deg_to_rad(134.963 + 13.064993 * d)
	var f := deg_to_rad(93.272 + 13.229350 * d)
	var s := deg_to_rad(357.529 + 0.98560028 * d)
	var e := deg_to_rad(297.850 + 12.190749 * d)
	var lon := deg_to_rad(l + 6.289 * sin(m) + 1.274 * sin(2.0 * e - m) + 0.658 * sin(2.0 * e) + 0.214 * sin(2.0 * m) - 0.186 * sin(s))
	var lat := deg_to_rad(5.128 * sin(f) + 0.281 * sin(m + f) + 0.278 * sin(m - f))
	var r := 385001.0 - 20905.0 * cos(m) - 3699.0 * cos(2.0 * e - m) - 2956.0 * cos(2.0 * e)
	return PackedFloat64Array([r * cos(lat) * cos(lon), r * cos(lat) * sin(lon), r * sin(lat)])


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
	if "enceladus" in [a, b] and "saturn" in [a, b]:
		return 238000.0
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

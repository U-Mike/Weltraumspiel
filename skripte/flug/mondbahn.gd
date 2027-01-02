class_name Mondbahn
extends RefCounted
## Wo die Monde wirklich stehen und wie die Planeten wirklich liegen.
## Drehachsen und Drehungen: Bericht der IAU-Arbeitsgruppe, Zahlen aus der NASA-Datei pck00010.tpc. Die Monde zeigen ihrem Planeten immer
## dieselbe Seite (Laengengrad 0), darum verraet ihre Drehung auch, wo sie auf ihrer Bahn stehen.
## Der Erdmond kreist nicht so gleichmaessig. Fuer ihn gilt die Reihe nach Meeus, Astronomical Algorithms, Kapitel 47, auf die groessten Glieder gekuerzt.
## Richtungen liegen wie im Sternennetz: y = Himmelspol, x = Fruehlingspunkt. Sonnensystem.sterne() dreht sie auf die Erdbahn.

const J2000 := 2451545.0
## Rektaszension und Deklination der Achse. Von dort aus gesehen drehen sich alle gegen den Uhrzeiger, nur die Venus nicht (himmel.gd, STUNDEN).
const ACHSEN := {"merkur": [281.01, 61.41], "venus": [272.76, 67.16], "mars": [317.68, 52.89], "jupiter": [268.06, 64.50], "saturn": [40.58, 83.54], "uranus": [77.31, 15.18], "neptun": [299.36, 43.46], "pluto": [132.99, -6.16]}
## Mond: [Rektaszension, Deklination der Bahnachse, Laenge am 1.1.2000, Grad je Tag]
const MONDE := {
	"Phobos": [317.67, 52.88, 35.06, 1128.844585], "Deimos": [316.65, 53.52, 79.41, 285.161897],
	"Io": [268.05, 64.50, 200.39, 203.4889538], "Europa": [268.08, 64.51, 36.022, 101.3747235], "Ganymed": [268.20, 64.57, 44.064, 50.3176081], "Kallisto": [268.72, 64.83, 259.51, 21.5710715],
	"Enceladus": [40.66, 83.52, 6.32, 262.7318996], "Titan": [39.48, 83.43, 186.5855, 22.5769768], "Rhea": [40.38, 83.55, 235.16, 79.6900478],
	"Miranda": [257.43, -15.08, 30.70, -254.6906892], "Ariel": [257.43, -15.10, 156.22, -142.8356681], "Umbriel": [257.43, -15.10, 108.05, -86.8688923],
	"Titania": [257.43, -15.10, 77.74, -41.3514316], "Oberon": [257.43, -15.10, 6.77, -26.7394932],
	"Triton": [299.36, 41.17, 296.53, -61.2572637], "Charon": [132.993, -6.163, 122.695, 56.3625225],
}
## Erdmond: Vielfache von D, M, M', F, dann Laenge in Millionstel Grad und Entfernung in Metern
const LAENGE: Array[Array] = [
	[0, 0, 1, 0, 6288774, -20905355], [2, 0, -1, 0, 1274027, -3699111], [2, 0, 0, 0, 658314, -2955968], [0, 0, 2, 0, 213618, -569925], [0, 1, 0, 0, -185116, 48888],
	[0, 0, 0, 2, -114332, -3149], [2, 0, -2, 0, 58793, 246158], [2, -1, -1, 0, 57066, -152138], [2, 0, 1, 0, 53322, -170733], [2, -1, 0, 0, 45758, -204586],
	[0, 1, -1, 0, -40923, -129620], [1, 0, 0, 0, -34720, 108743], [0, 1, 1, 0, -30383, 104755], [2, 0, 0, -2, 15327, 10321], [0, 0, 1, 2, -12528, 0],
	[0, 0, 1, -2, 10980, 79661], [4, 0, -1, 0, 10675, -34782], [0, 0, 3, 0, 10034, -23210], [4, 0, -2, 0, 8548, -21636], [2, 1, -1, 0, -7888, 24208],
	[2, 1, 0, 0, -6766, 30824], [1, 0, -1, 0, -5163, -8379], [1, 1, 0, 0, 4987, -16675], [2, -1, 1, 0, 4036, -12831], [2, 0, 2, 0, 3994, -10445],
]
## Dasselbe fuer die Breite
const BREITE: Array[Array] = [
	[0, 0, 0, 1, 5128122], [0, 0, 1, 1, 280602], [0, 0, 1, -1, 277693], [2, 0, 0, -1, 173237], [2, 0, -1, 1, 55413], [2, 0, -1, -1, 46271], [2, 0, 0, 1, 32573],
	[0, 0, 2, 1, 17198], [2, 0, 1, -1, 9266], [0, 0, 2, -1, 8822], [2, -1, 0, -1, 8216], [2, 0, -2, -1, 4324], [2, 0, 1, 1, 4200], [2, 1, 0, -1, -3359], [2, -1, -1, 1, 2463], [2, -1, 0, 1, 2211],
]
const ERDRADIUS := 6378.1


static func _punkt(ra: float, de: float) -> Vector3:
	return Vector3(cos(de) * cos(ra), sin(de), -cos(de) * sin(ra))


## Richtung der Drehachse eines Planeten
static func pol(planet: String) -> Vector3:
	return _punkt(deg_to_rad(ACHSEN[planet][0]), deg_to_rad(ACHSEN[planet][1])) if ACHSEN.has(planet) else Vector3.UP


## Achse, um die der Mond kreist (rechte Hand), und seine Richtung vom Planeten aus
static func lage(name_: String, tag: float) -> Array[Vector3]:
	var m: Array = MONDE[name_]
	var d := tag - J2000
	var ra: float = m[0]
	var de: float = m[1]
	var w: float = m[2] + fmod(float(m[3]) * d, 360.0)
	if name_ == "Triton": # Seine Bahnachse taumelt in 688 Jahren einmal herum.
		var n := deg_to_rad(177.85 + 52.316 * d / 36525.0)
		ra += -32.35 * sin(n) - 6.28 * sin(2.0 * n) - 2.08 * sin(3.0 * n)
		de += 22.55 * cos(n) + 2.10 * cos(2.0 * n) + 0.55 * cos(3.0 * n)
		w += 22.25 * sin(n) + 6.73 * sin(2.0 * n) + 2.05 * sin(3.0 * n)
	elif name_ == "Phobos": # Er wird immer schneller.
		w += 6.6443009930565219e-9 * d * d
		ra += 1.79 * sin(deg_to_rad(169.51 - 0.4357640 * d))
		de += -1.08 * cos(deg_to_rad(169.51 - 0.4357640 * d))
		w += -1.42 * sin(deg_to_rad(169.51 - 0.4357640 * d))
	elif name_ == "Deimos":
		var n := deg_to_rad(53.47 - 0.0181510 * d)
		ra += 2.98 * sin(n)
		de += -1.78 * cos(n)
		w += -2.58 * sin(n)
	var a := _punkt(deg_to_rad(ra), deg_to_rad(de))
	var knoten := _punkt(deg_to_rad(ra + 90.0), 0.0)
	# Laengengrad 0 zeigt zum Planeten, der Mond steht also genau gegenueber.
	return [a * signf(m[3]), -knoten.rotated(a, deg_to_rad(w))]


## Der Erdmond von der Erdmitte aus, in Erdradien
static func erdmond(tag: float) -> Vector3:
	var t := (tag + 70.0 / 86400.0 - J2000) / 36525.0
	var l := 218.3164477 + 481267.88123421 * t
	var d := deg_to_rad(fmod(297.8501921 + 445267.1114034 * t - 0.0018819 * t * t, 360.0))
	var m := deg_to_rad(fmod(357.5291092 + 35999.0502909 * t, 360.0))
	var ms := deg_to_rad(fmod(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t, 360.0))
	var f := deg_to_rad(fmod(93.2720950 + 483202.0175233 * t - 0.0036539 * t * t, 360.0))
	var e := 1.0 - 0.002516 * t
	var laenge := 3958.0 * sin(deg_to_rad(119.75 + 131.849 * t)) + 1962.0 * sin(deg_to_rad(l) - f)
	var weit := 385000560.0
	for g in LAENGE:
		var w: float = g[0] * d + g[1] * m + g[2] * ms + g[3] * f
		var k := e if g[1] != 0 else 1.0
		laenge += k * float(g[4]) * sin(w)
		weit += k * float(g[5]) * cos(w)
	var breite := -2235.0 * sin(deg_to_rad(l)) + 382.0 * sin(deg_to_rad(313.45 + 481266.484 * t))
	for g in BREITE:
		breite += (e if g[1] != 0 else 1.0) * float(g[4]) * sin(g[0] * d + g[1] * m + g[2] * ms + g[3] * f)
	# Der Fruehlingspunkt wandert. Alles hier zaehlt von seinem Ort im Jahr 2000.
	var lg := deg_to_rad(l + laenge * 1e-6 - 1.396971 * t)
	var br := deg_to_rad(breite * 1e-6)
	var bahn := Vector3(cos(br) * cos(lg), cos(br) * sin(lg), sin(br))
	return Sonnensystem.sterne().transposed() * bahn * (weit / 1000.0 / ERDRADIUS)


## Rektaszension des Laengengrads 0, also wie weit sich die Erde gedreht hat (Bogenmass)
static func greenwich(tag: float) -> float:
	var d := tag - J2000
	return TAU * fposmod(0.7790572732640 + 0.00273781191135448 * d + fmod(d, 1.0), 1.0)

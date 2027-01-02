class_name Himmel
extends Node3D
## Alles in weiter Ferne: Sterne, Milchstrasse, Sonne, Planet und Monde. Folgt dem Schiff.

const SONNE_ERDE := Vector3(-0.80, 0.46, -0.12)
const ERDE := Vector3(0.30, -0.46, -0.84)
const MOND := Vector3(-0.33, 0.17, -0.93)
const ERDE_WEIT := 3200.0
## Die Sonne steckt auch in saturnlicht.jpg. Nach einer Aenderung muss werkzeuge/saturn_backen.py neu laufen. Dieses Bild wird unverdichtet
## geladen (compress/mode 0), sonst hat der sanfte Verlauf Streifen. Der Saturn liegt genau in der Ringebene (Hoehe 0).
const SONNE_SATURN := Vector3(0.85, 0.42, 0.02)
const SATURN := Vector3(-0.62, 0.0, -0.785)
const SATURN_WEIT := 3260.0
const SATURN_RADIUS := 1455.0

## So viele Stunden dauert in Wirklichkeit eine Drehung unter der Sonne, unter 0 = andersherum. Uranus dreht sich um seine gekippte Achse.
## Monde stehen in MONDE: Sie zeigen ihrem Planeten immer dieselbe Seite.
const STUNDEN := {"merkur": 4222.6, "venus": -2802.0, "erde": 24.0, "mars": 24.66, "ceres": 9.07, "jupiter": 9.93, "saturn": 10.66, "uranus": 17.24, "neptun": 16.11, "pluto": 153.3, "halley": 52.8, "encke": 11.1, "tschuri": 12.4}
## So viel schneller laufen die Drehungen im Spiel: die Erde einmal in 10 Minuten.
const ZEITRAFFER := 144.0
## Auf diesem Laengengrad ist in den Missionen zu Beginn Mittag. So liegen Europa und Afrika vorn im Licht. Im freien Flug gilt die echte Uhrzeit (uhr_stellen).
const MITTAG := -20.0
## So weit ziehen die Wolken am Tag nach Osten, in Umdrehungen: knapp 13 Grad, das entspricht dem Westwind in unseren Breiten.
const WOLKENZUG := 0.035
## Breite und Laenge der Gegenden mit den meisten Gewittern (Satellitenmessungen der NASA, LIS/OTD)
const GEWITTER: Array[Vector2] = [Vector2(0, 22), Vector2(-2, 28), Vector2(8, 8), Vector2(-4, -62), Vector2(-9, -54), Vector2(7, -74), Vector2(9.8, -71.6), Vector2(27, -81), Vector2(21, -79), Vector2(-30, -60),
	Vector2(3, 102), Vector2(-6, 107), Vector2(0, 114), Vector2(-13, 132), Vector2(24, 89), Vector2(33, 73), Vector2(-27, 29), Vector2(19, -100), Vector2(30, -92), Vector2(12, 123), Vector2(24, 112), Vector2(45, 11)]
static var _schweifnetz: ArrayMesh
## Oefter als so oft in der Sekunde dreht sich im Bild nichts, sonst flimmerte es nur noch.
const DREHUNGEN := 0.75
## Im freien Flug kreisen die Monde: [Radius, Abstand von der Mitte des Planeten, Name, Stunden fuer einen Umlauf, echter Abstand in
## Planetenradien, echter Radius in Planetenradien]. Wo sie stehen, rechnet mondbahn.gd fuer jeden Zeitpunkt echt aus. Die Abstaende im Spiel
## sind bis auf den des Phobos viel kleiner als in echt, und kleine Monde sind groesser, damit man sie sieht.
const MONDE := {
	"erde": [[280.0, 3800.0, "Mond", 655.7, 60.3, 0.2725]],
	"mars": [[34.0, 3264.0, "Phobos", 7.65, 2.77, 0.0032], [30.0, 4300.0, "Deimos", 30.3, 6.92, 0.0018]],
	"jupiter": [[84.0, 2500.0, "Io", 42.5, 6.03, 0.0261], [72.0, 3200.0, "Europa", 85.2, 9.60, 0.0223], [118.0, 4050.0, "Ganymed", 171.7, 15.31, 0.0377], [108.0, 4950.0, "Kallisto", 400.5, 26.93, 0.0345]],
	"saturn": [[150.0, 3900.0, "Enceladus", 32.9, 4.09, 0.0043], [66.0, 5000.0, "Titan", 382.7, 20.98, 0.0442], [90.0, 4450.0, "Rhea", 108.4, 9.05, 0.0131]],
	"uranus": [[34.0, 2560.0, "Miranda", 33.9, 5.12, 0.0093], [48.0, 2860.0, "Ariel", 60.5, 7.53, 0.0228], [48.0, 3220.0, "Umbriel", 99.5, 10.49, 0.0231], [66.0, 3900.0, "Titania", 208.9, 17.20, 0.0311], [64.0, 4650.0, "Oberon", 323.1, 23.01, 0.0300]],
	"neptun": [[92.0, 4300.0, "Triton", 141.0, 14.41, 0.0550]],
	"pluto": [[300.0, 4200.0, "Charon", 153.3, 16.49, 0.5101]],
}

## Blick aus der Umlaufbahn. karte, radius, hin (Richtung), sonne, dreh (Laengengrad vorn), dunst, dazu Monde als
## [Karte, Radius, Richtung, Entfernung]. schein, stein_a und stein_b faerben Schiff und Brocken.
const ORTE := {
	"mond": {"karte": "mond", "radius": 1180.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.75, 0.35, 0.10), "dreh": 170.0, "hell": 0.80, "weich": 0.02,
		"schein": Vector3(0.10, 0.10, 0.11), "stein_a": Vector3(0.44, 0.43, 0.42), "stein_b": Vector3(0.36, 0.36, 0.37)},
	"mars": {"karte": "mars", "radius": 1180.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.55, 0.62, 0.30), "kippen": 20.0, "dunst": Color(0.75, 0.45, 0.30), "hell": 1.02,
		"schein": Vector3(0.26, 0.15, 0.09), "stein_a": Vector3(0.52, 0.32, 0.22), "stein_b": Vector3(0.42, 0.29, 0.22), "monde": [["oberflaeche", 34.0, Vector3(-0.25, 0.22, -0.94), 2600.0]], "monde_frei": [["deimos", 30.0]]},
	"guertel": {"sonne": Vector3(-0.62, 0.34, -0.52), "kern": 0.032, "schein": Vector3(0.07, 0.07, 0.08), "stein_a": Vector3(0.52, 0.44, 0.36), "stein_b": Vector3(0.36, 0.36, 0.39),
		"monde": [["merkur", 230.0, Vector3(0.50, -0.20, -0.84), 3000.0, "ceres"]]},
	"jupiter": {"karte": "jupiter", "radius": 1650.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.72, 0.30, 0.42), "dreh": 25.0, "dunst": Color(0.55, 0.42, 0.32), "hell": 0.92, "flach": 0.935, "kern": 0.022,
		"schein": Vector3(0.30, 0.23, 0.17), "stein_a": Vector3(0.50, 0.44, 0.38), "stein_b": Vector3(0.42, 0.40, 0.40),
		"monde": [["io", 120.0, Vector3(-0.34, 0.20, -0.92), 2300.0], ["europa", 62.0, Vector3(-0.62, 0.05, -0.78), 2500.0], ["ganymed", 46.0, Vector3(-0.10, 0.42, -0.90), 2900.0]], "monde_frei": [["kallisto", 108.0]]},
	"merkur": {"karte": "merkur", "radius": 1180.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.78, 0.30, -0.35), "dreh": 60.0, "kippen": 33.0, "hell": 1.35, "weich": 0.02, "kern": 0.17,
		"schein": Vector3(0.12, 0.10, 0.08), "stein_a": Vector3(0.46, 0.42, 0.37), "stein_b": Vector3(0.36, 0.34, 0.32)},
	"venus": {"karte": "venus", "radius": 1180.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.82, 0.30, 0.20), "kippen": 16.0, "dunst": Color(1.0, 0.85, 0.55), "hell": 0.80, "kern": 0.12,
		"schein": Vector3(0.36, 0.30, 0.20), "stein_a": Vector3(0.50, 0.42, 0.30), "stein_b": Vector3(0.40, 0.36, 0.30)},
	"uranus": {"karte": "uranus", "radius": 1180.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.66, 0.30, 0.52), "dunst": Color(0.5, 0.85, 0.95), "hell": 0.78, "kern": 0.014, "kippen": 97.0, "ringe_fein": true,
		"monde_frei": [["miranda", 34.0], ["ariel", 48.0], ["umbriel", 48.0], ["titania", 66.0], ["oberon", 64.0]],
		"schein": Vector3(0.14, 0.24, 0.27), "stein_a": Vector3(0.42, 0.46, 0.50), "stein_b": Vector3(0.36, 0.38, 0.42)},
	"neptun": {"karte": "neptun", "radius": 1180.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.70, 0.45, 0.40), "dunst": Color(0.35, 0.55, 1.0), "hell": 0.80, "kern": 0.010, "monde_frei": [["triton", 92.0]],
		"schein": Vector3(0.08, 0.13, 0.32), "stein_a": Vector3(0.42, 0.46, 0.56), "stein_b": Vector3(0.36, 0.38, 0.46)},
	"pluto": {"karte": "pluto", "radius": 1180.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.62, 0.45, 0.45), "dreh": -8.0, "dunst": Color(0.25, 0.42, 0.75), "hell": 0.95, "weich": 0.04, "kern": 0.008,
		"schein": Vector3(0.10, 0.09, 0.09), "stein_a": Vector3(0.56, 0.50, 0.46), "stein_b": Vector3(0.42, 0.40, 0.42), "monde": [["merkur", 210.0, Vector3(-0.42, 0.24, -0.87), 3000.0]]},
	# Karrierekarte: nur Sterne, die Planeten stellt die Seite selbst auf.
	"karte": {"sonne": Vector3(-0.72, 0.38, 0.58), "schein": Vector3(0.08, 0.09, 0.12), "stein_a": Vector3(0.52, 0.44, 0.36), "stein_b": Vector3(0.36, 0.36, 0.39)},
	# --- Unten auf der Oberflaeche. sonne muss zu werkzeuge/gelaende_backen.py passen.
	# Kometen: komet = Farbe des Kerns. Schweif, Dunst und Sonne stellt komet_stellen().
	"halley": {"komet": Vector3(0.20, 0.18, 0.17), "radius": 210.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.72, 0.34, 0.46), "schein": Vector3(0.06, 0.06, 0.07), "stein_a": Vector3(0.30, 0.29, 0.28), "stein_b": Vector3(0.25, 0.25, 0.26)},
	"encke": {"komet": Vector3(0.20, 0.19, 0.19), "radius": 200.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.78, 0.26, 0.42), "schein": Vector3(0.06, 0.06, 0.07), "stein_a": Vector3(0.30, 0.29, 0.28), "stein_b": Vector3(0.25, 0.25, 0.26)},
	"tschuri": {"komet": Vector3(0.24, 0.22, 0.20), "radius": 205.0, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(-0.66, 0.42, 0.50), "schein": Vector3(0.06, 0.06, 0.07), "stein_a": Vector3(0.30, 0.29, 0.28), "stein_b": Vector3(0.25, 0.25, 0.26)},
	"komet_boden": {"sonne": Vector3(-0.62, 0.36, -0.45), "kern": 0.045, "schein": Vector3(0.05, 0.05, 0.06), "stein_a": Vector3(0.26, 0.25, 0.24), "stein_b": Vector3(0.21, 0.21, 0.22)},
	"mond_boden": {"sonne": Vector3(-0.62, 0.36, -0.45), "erde": Vector3(0.36, 0.30, -0.88), "schein": Vector3(0.10, 0.10, 0.11), "stein_a": Vector3(0.46, 0.45, 0.43), "stein_b": Vector3(0.38, 0.38, 0.39)},
	"mars_boden": {"sonne": Vector3(0.55, 0.62, 0.45), "dom": [Color(0.86, 0.62, 0.43), Color(0.50, 0.36, 0.30), Color(0.84, 0.60, 0.41), Color(1.0, 0.92, 0.85)],
		"schein": Vector3(0.36, 0.24, 0.16), "stein_a": Vector3(0.52, 0.27, 0.16), "stein_b": Vector3(0.42, 0.24, 0.16)},
	"jupiter_wolken": {"sonne": Vector3(-0.70, 0.42, -0.30), "dom": [Color(0.86, 0.66, 0.50), Color(0.26, 0.24, 0.34), Color(0.80, 0.60, 0.45), Color(1.0, 0.80, 0.55)],
		"schein": Vector3(0.40, 0.29, 0.21), "stein_a": Vector3(0.50, 0.44, 0.38), "stein_b": Vector3(0.42, 0.38, 0.36)},
	"merkur_boden": {"sonne": Vector3(0.86, 0.34, -0.38), "kern": 0.17, "gross": 1.35, "schein": Vector3(0.12, 0.10, 0.09), "stein_a": Vector3(0.46, 0.42, 0.37), "stein_b": Vector3(0.36, 0.34, 0.32)},
	"venus_wolken": {"sonne": Vector3(-0.70, 0.42, -0.30), "dom": [Color(0.93, 0.80, 0.50), Color(0.62, 0.52, 0.34), Color(0.86, 0.72, 0.42), Color(1.0, 0.90, 0.62)],
		"schein": Vector3(0.44, 0.36, 0.22), "stein_a": Vector3(0.50, 0.42, 0.30), "stein_b": Vector3(0.40, 0.36, 0.30)},
	"venus_boden": {"sonne": Vector3(-0.45, 0.80, -0.40), "ohne_sonne": true, "dom": [Color(0.62, 0.32, 0.12), Color(0.36, 0.17, 0.07), Color(0.50, 0.24, 0.09), Color(0.30, 0.17, 0.07)],
		"schein": Vector3(0.52, 0.28, 0.12), "stein_a": Vector3(0.30, 0.20, 0.15), "stein_b": Vector3(0.22, 0.17, 0.14)},
	"enceladus_boden": {"sonne": Vector3(-0.60, 0.40, 0.52), "saturn": Vector3(0.36, 0.23, -0.90), "schein": Vector3(0.16, 0.19, 0.24), "stein_a": Vector3(0.78, 0.88, 1.0), "stein_b": Vector3(0.95, 0.97, 1.0)},
	"neptun_wolken": {"sonne": Vector3(-0.70, 0.42, -0.30), "kern": 0.010, "dom": [Color(0.22, 0.42, 0.80), Color(0.025, 0.05, 0.20), Color(0.12, 0.26, 0.62), Color(0.55, 0.72, 0.95)],
		"schein": Vector3(0.12, 0.22, 0.46), "stein_a": Vector3(0.42, 0.46, 0.56), "stein_b": Vector3(0.36, 0.38, 0.46)},
	"erde_boden": {"sonne": Vector3(-0.62, 0.42, -0.45), "kern": 0.05, "dom": [Color(0.66, 0.80, 0.92), Color(0.15, 0.35, 0.72), Color(0.60, 0.74, 0.86), Color(1.0, 0.90, 0.72)],
		"schein": Vector3(0.36, 0.42, 0.50), "stein_a": Vector3(0.42, 0.38, 0.33), "stein_b": Vector3(0.36, 0.36, 0.34)},
	"io_boden": {"karte": "jupiter", "radius": 1000.0, "hin": Vector3(0.40, 0.24, -0.90), "dreh": 25.0, "dunst": Color(0.55, 0.42, 0.32), "hell": 0.92, "flach": 0.935, "sonne": Vector3(-0.45, 0.80, -0.40), "kern": 0.022,
		"schein": Vector3(0.30, 0.25, 0.14), "stein_a": Vector3(0.55, 0.48, 0.26), "stein_b": Vector3(0.40, 0.34, 0.22)},
	"europa_boden": {"karte": "jupiter", "radius": 640.0, "hin": Vector3(0.34, 0.24, -0.90), "dreh": 120.0, "dunst": Color(0.55, 0.42, 0.32), "hell": 0.92, "flach": 0.935, "sonne": Vector3(-0.60, 0.40, 0.52), "kern": 0.022,
		"schein": Vector3(0.20, 0.19, 0.18), "stein_a": Vector3(0.78, 0.76, 0.72), "stein_b": Vector3(0.90, 0.86, 0.80)},
	"ganymed_boden": {"karte": "jupiter", "radius": 420.0, "hin": Vector3(0.30, 0.22, -0.90), "dreh": 210.0, "dunst": Color(0.55, 0.42, 0.32), "hell": 0.92, "flach": 0.935, "sonne": Vector3(-0.62, 0.36, -0.45), "kern": 0.022,
		"schein": Vector3(0.14, 0.12, 0.10), "stein_a": Vector3(0.46, 0.42, 0.38), "stein_b": Vector3(0.38, 0.36, 0.34)},
	"rhea_boden": {"sonne": Vector3(-0.62, 0.36, -0.45), "saturn": Vector3(0.30, 0.17, -0.90), "schein": Vector3(0.14, 0.15, 0.17), "stein_a": Vector3(0.70, 0.72, 0.75), "stein_b": Vector3(0.60, 0.62, 0.66)},
	"titan_boden": {"sonne": Vector3(-0.62, 0.36, -0.45), "ohne_sonne": true, "dom": [Color(0.80, 0.50, 0.18), Color(0.52, 0.30, 0.10), Color(0.70, 0.42, 0.15), Color(0.55, 0.34, 0.12)],
		"schein": Vector3(0.44, 0.28, 0.12), "stein_a": Vector3(0.40, 0.28, 0.17), "stein_b": Vector3(0.32, 0.23, 0.15)},
	"phobos_boden": {"karte": "mars", "radius": 1250.0, "hin": Vector3(0.42, 0.20, -0.90), "dunst": Color(0.75, 0.45, 0.30), "hell": 1.02, "sonne": Vector3(-0.62, 0.36, -0.45),
		"schein": Vector3(0.24, 0.14, 0.09), "stein_a": Vector3(0.34, 0.29, 0.26), "stein_b": Vector3(0.28, 0.25, 0.23)},
	"ceres_boden": {"sonne": Vector3(0.86, 0.34, -0.38), "kern": 0.032, "schein": Vector3(0.07, 0.07, 0.08), "stein_a": Vector3(0.34, 0.33, 0.33), "stein_b": Vector3(0.28, 0.28, 0.30)},
	"charon_boden": {"karte": "pluto", "radius": 420.0, "hin": Vector3(0.36, 0.26, -0.88), "dreh": -8.0, "dunst": Color(0.25, 0.42, 0.75), "hell": 0.95, "weich": 0.04, "sonne": Vector3(-0.62, 0.36, -0.45), "kern": 0.008,
		"schein": Vector3(0.10, 0.10, 0.13), "stein_a": Vector3(0.44, 0.40, 0.40), "stein_b": Vector3(0.36, 0.34, 0.36)},
	"deimos_boden": {"karte": "mars", "radius": 470.0, "hin": Vector3(0.38, 0.15, -0.90), "dunst": Color(0.75, 0.45, 0.30), "hell": 1.02, "sonne": Vector3(-0.62, 0.36, -0.45),
		"schein": Vector3(0.16, 0.11, 0.08), "stein_a": Vector3(0.44, 0.37, 0.31), "stein_b": Vector3(0.36, 0.31, 0.27)},
	"kallisto_boden": {"karte": "jupiter", "radius": 260.0, "hin": Vector3(0.30, 0.11, -0.90), "dreh": 300.0, "dunst": Color(0.55, 0.42, 0.32), "hell": 0.92, "flach": 0.935, "kern": 0.022, "sonne": Vector3(-0.62, 0.36, -0.45),
		"schein": Vector3(0.11, 0.09, 0.08), "stein_a": Vector3(0.36, 0.32, 0.28), "stein_b": Vector3(0.28, 0.25, 0.22)},
	"miranda_boden": {"karte": "uranus", "radius": 620.0, "hin": Vector3(0.36, 0.15, -0.90), "dunst": Color(0.5, 0.85, 0.95), "hell": 0.78, "kern": 0.014, "kippen": 97.0, "sonne": Vector3(-0.60, 0.40, 0.52),
		"schein": Vector3(0.12, 0.17, 0.18), "stein_a": Vector3(0.58, 0.60, 0.62), "stein_b": Vector3(0.48, 0.50, 0.52)},
	"ariel_boden": {"karte": "uranus", "radius": 427.0, "hin": Vector3(0.34, 0.15, -0.90), "dunst": Color(0.5, 0.85, 0.95), "hell": 0.78, "kern": 0.014, "kippen": 97.0, "sonne": Vector3(-0.60, 0.40, 0.52),
		"schein": Vector3(0.11, 0.15, 0.16), "stein_a": Vector3(0.64, 0.64, 0.63), "stein_b": Vector3(0.52, 0.52, 0.52)},
	"umbriel_boden": {"karte": "uranus", "radius": 306.0, "hin": Vector3(0.32, 0.11, -0.90), "dunst": Color(0.5, 0.85, 0.95), "hell": 0.78, "kern": 0.014, "kippen": 97.0, "sonne": Vector3(-0.62, 0.36, -0.45),
		"schein": Vector3(0.08, 0.10, 0.11), "stein_a": Vector3(0.30, 0.30, 0.31), "stein_b": Vector3(0.24, 0.24, 0.25)},
	"titania_boden": {"karte": "uranus", "radius": 186.0, "hin": Vector3(0.30, 0.11, -0.90), "dunst": Color(0.5, 0.85, 0.95), "hell": 0.78, "kern": 0.014, "kippen": 97.0, "sonne": Vector3(-0.62, 0.36, -0.45),
		"schein": Vector3(0.08, 0.10, 0.11), "stein_a": Vector3(0.48, 0.45, 0.43), "stein_b": Vector3(0.38, 0.36, 0.35)},
	"oberon_boden": {"karte": "uranus", "radius": 139.0, "hin": Vector3(0.28, 0.11, -0.90), "dunst": Color(0.5, 0.85, 0.95), "hell": 0.78, "kern": 0.014, "kippen": 97.0, "sonne": Vector3(0.86, 0.34, -0.38),
		"schein": Vector3(0.08, 0.10, 0.11), "stein_a": Vector3(0.44, 0.40, 0.38), "stein_b": Vector3(0.35, 0.32, 0.31)},
	"triton_boden": {"karte": "neptun", "radius": 222.0, "hin": Vector3(0.30, 0.11, -0.90), "dunst": Color(0.35, 0.55, 1.0), "hell": 0.80, "kern": 0.010, "sonne": Vector3(-0.60, 0.40, 0.52),
		"schein": Vector3(0.10, 0.12, 0.20), "stein_a": Vector3(0.72, 0.64, 0.60), "stein_b": Vector3(0.60, 0.54, 0.52)},
	"saturn_wolken": {"sonne": Vector3(-0.70, 0.42, -0.30), "dom": [Color(0.92, 0.82, 0.58), Color(0.42, 0.38, 0.34), Color(0.84, 0.74, 0.50), Color(1.0, 0.90, 0.66)],
		"schein": Vector3(0.42, 0.36, 0.25), "stein_a": Vector3(0.78, 0.88, 1.0), "stein_b": Vector3(1.0, 0.95, 0.88)},
	"uranus_wolken": {"sonne": Vector3(-0.70, 0.42, -0.30), "kern": 0.014, "dom": [Color(0.56, 0.86, 0.90), Color(0.10, 0.28, 0.38), Color(0.46, 0.76, 0.82), Color(0.80, 0.95, 0.95)],
		"schein": Vector3(0.22, 0.36, 0.40), "stein_a": Vector3(0.42, 0.46, 0.50), "stein_b": Vector3(0.36, 0.38, 0.42)},
	"pluto_boden": {"sonne": Vector3(-0.62, 0.36, 0.42), "kern": 0.008, "monde": [["merkur", 330.0, Vector3(0.40, 0.26, -0.88), 3000.0]], "schein": Vector3(0.10, 0.10, 0.13), "stein_a": Vector3(0.56, 0.50, 0.46), "stein_b": Vector3(0.42, 0.40, 0.42)},
}

var art := "erde"
var sonne := Vector3.UP
var _ebene: Node3D
var _planet: Node3D
## Richtung zum Planeten, sein Licht, zwei Steinfarben
var _schein := []
## Die Sonne als Lichtfleck, bei Eruptionen wird sie groesser.
var sonnenfleck: MeshInstance3D
var _sonne_fern := Vector3.ZERO
var _fern := Node3D.new()
var _ringe: ShaderMaterial
## Freier Flug: Planeten und Monde stehen still im Raum, das Schiff kann zu ihnen hinfliegen.
var fest := false
var _milch: ShaderMaterial
## So gross wird die Sonne gemalt, 1 = wie an der Erde.
var sonnenmass := 1.0
## Leuchtet dieser Himmel selbst, weil hier ein Stern steht? Dazu der Schein um einen Begleitstern.
var _glut: ShaderMaterial
var _korona: MeshInstance3D
var _nebelsterne: ShaderMaterial
## Schwarzes Loch: seine Scheibe und die Sterne dahinter
var _loch: ShaderMaterial
## In der Mitte steht kein Stern, der leuchtet.
var _dunkel := false
var _stern: ShaderMaterial
## Zu jedem Mond seine Knoten und der Radius, mit dem er gebaut ist
var _monde: Array[Array] = []
## Komet: leuchtender Dunst um den Kern, Staubschweif und Gasschweif
var _koma: MeshInstance3D
var _schweife: Array[MeshInstance3D] = []
## So gross steht die Sonne gerade am Himmel eines Kometen, siehe kern()
static var _kometensonne := {}
var _erdball: MeshInstance3D
## Polarlichter und Blitze, nur im freien Flug
var _lichter: Node3D
## Luftsaum und feine Ringe des Planeten, sie neigen sich mit ihm.
var _saum: MeshInstance3D
var _reife: Array[MeshInstance3D] = []
## Schatten der Monde auf ihrem Planeten, in der Reihenfolge von MONDE
var _schatten: Array[MeshInstance3D] = []
## Was sich dreht: [Material, Umdrehungen je Stunde, Stand]. null = noch nicht gesucht.
var _dreher: Variant = null


func _init(wo := "erde") -> void:
	art = wo
	var o := werte(wo)
	sonne = (o.get("sonne", SONNE_SATURN if wo == "saturn" else SONNE_ERDE) as Vector3).normalized()
	if o.has("dom"):
		var f: Array = o["dom"]
		_koerper(_kugel(8200.0, 48, 32), "dom", {"horizont": f[0], "zenit": f[1], "unten": f[2], "schein": f[3]}, Vector3.ZERO, self).material_override.render_priority = 20
	else:
		_sterne()
	var schein := _koerper(QuadMesh.new(), "schein", {"farbe": o.get("licht", Color(1.0, 0.84, 0.62))}, sonne * 6500.0, self)
	schein.visible = not o.has("ohne_sonne") # Unter dicken Wolken sieht man sie nicht.
	sonnenfleck = schein
	_sonne_malen(kern(wo))
	schein.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	if wo == "saturn":
		_saturn()
	elif o.is_empty():
		_erde()
	else:
		_ort(o)
	leuchten()


func _sterne() -> void:
	_fern.rotation_degrees = Vector3(35, 60, 20)
	_fern.scale = Vector3.ONE * 1.2 # Knapp vor der Sichtgrenze (9000), sonst verdeckt die Milchstrasse ferne Ringe.
	add_child(_fern)
	var k := _koerper(load("res://netze/milchstrasse.res"), "milchstrasse", {"bild": load("res://grafik/milchstrasse.jpg")}, Vector3.ZERO, _fern)
	k.material_override.render_priority = 20
	_milch = k.material_override
	var stern: String = werte(art).get("system", "sonne")
	# Mitten in der Milchstrasse gibt es kein Band am Himmel, dort stehen ringsum Sterne. Von aussen gibt es auch keins.
	k.visible = not werte(art).get("wunder", "") in ["loch", "galaxie"]
	var weit := Milchstrasse.ist(stern)
	if weit:
		k.basis = Milchstrasse.drehung(Sterne.platz(stern)) # Anderswo steht die Mitte der Milchstrasse in einer anderen Richtung.
	k = _koerper(load("res://netze/sterne.res" if stern == "sonne" else "res://netze/sterne_%s.res" % Sterne.sternbild(stern)), "sterne" if werte(art).get("wunder", "") != "loch" else "sterne_loch", {}, Vector3.ZERO, _fern)
	if werte(art).get("wunder", "") == "loch":
		k.material_override.set_shader_parameter("groesse", 0.010)
	if weit:
		k.basis = Milchstrasse.drehung(Sterne.platz(stern))
	k.material_override.render_priority = -20
	_stern = k.material_override


## Planet nach der Tabelle ORTE. Das Netz zeigt mit -Z zum Betrachter, dort ist die Mitte der Karte.
func _ort(o: Dictionary) -> void:
	var hin: Vector3 = (o.get("hin", Vector3.DOWN) as Vector3).normalized()
	_dunkel = o.get("dunkel", false)
	if o.has("wunder"):
		_wunder(o, hin * ERDE_WEIT)
	elif o.has("stern"):
		_planet = _koerper(_kugel(o["radius"], 80, 40), "stern", {"korn": load("res://grafik/sternkorn.jpg"), "farbe": Sterne.farbe(o["stern"])}, hin * ERDE_WEIT, self)
		_planet.material_override.render_priority = 5
		_glut = _planet.material_override
		if not o.has("ohne_sonne"):
			_korona = _koerper(QuadMesh.new(), "schein", {"farbe": Sterne.farbe(o["stern"]), "kern": 0.20}, _planet.position, self)
			_korona.scale = Vector3.ONE * float(o["radius"]) * 5.0
			_korona.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	if o.has("karte"):
		_planet = _kugelbild(o["karte"], o["radius"], hin * ERDE_WEIT, o.get("dreh", 0.0), o)
		_planet.material_override.set_shader_parameter("umlauf", umlauf(stunden(o)))
		_planet.basis = _planet.basis * Basis(Vector3.BACK, deg_to_rad(o.get("kippen", 8.0)))
		_planet.scale = Vector3(1, o.get("flach", 1.0), 1)
		if o.get("ringe_fein", false):
			for nah: bool in [false, true]:
				var ring := _koerper(_scheibe(1.20, 2.35, nah), "kartenring", {"ringe": _feine_ringe()}, Vector3.ZERO, _planet)
				_reife.append(ring)
				ring.scale = Vector3.ONE * (o["radius"] as float)
				ring.basis = _planet.basis.inverse() * Basis.from_euler(Vector3(0.32, 0.0, 1.38)).scaled(ring.scale)
		if o.has("dunst"):
			var luft := _koerper(_kugel(o["radius"] * 1.035, 80, 40), "luft", {"schaerfe": 3.6, "farbe": o["dunst"]}, _planet.position, self)
			luft.scale = Vector3(1, o.get("flach", 1.0), 1)
			luft.material_override.render_priority = -5
			_saum = luft
	if o.has("komet"):
		_planet = _koerper(load("res://netze/komet.res"), "riese", {"oberflaeche": load("res://grafik/oberflaeche.png"), "farbe": o["komet"], "muster": 2.2}, hin * ERDE_WEIT, self)
		_planet.material_override.render_priority = 5
		_planet.scale = Vector3.ONE * float(o["radius"])
		_planet.custom_aabb = AABB(-Vector3.ONE * 1.2, Vector3.ONE * 2.4)
		_koma = _koerper(QuadMesh.new(), "schein", {"farbe": Color(0.62, 0.74, 0.72), "kern": -0.1, "strahlen": 0.0}, _planet.position, self)
		_koma.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
		for gas: bool in [false, true]:
			var s := schweif(gas)
			s.position = _planet.position
			_schweife.append(s)
			add_child(s)
	if o.has("erde"):
		_planet = _koerper(_kugel(300.0, 48, 24), "erde", erdwerte(), (o["erde"] as Vector3).normalized() * ERDE_WEIT, self)
		_planet.basis = erdlage(_erdachse(sonne, _planet.position), sonne)
		_planet.material_override.render_priority = 5
		_koerper(_kugel(318.0, 48, 24), "luft", {"schaerfe": 3.0}, _planet.position, self).material_override.render_priority = -5
	if o.has("saturn"):
		_planet = _kugelbild("karte_saturn", 560.0, (o["saturn"] as Vector3).normalized() * ERDE_WEIT, 0.0, {"hell": 1.05, "weich": 0.12, "stunden": STUNDEN["saturn"]})
		_planet.basis = Basis.from_euler(Vector3(0.30, 0.0, -0.34))
		for nah: bool in [false, true]:
			var ring := _koerper(_scheibe(1.20, 2.35, nah), "kartenring", {"ringe": load("res://grafik/saturnringe.png")}, Vector3.ZERO, _planet)
			ring.scale = Vector3.ONE * 560.0
	for m: Array in o.get("monde", []):
		_monde.append([m[1], _kugelbild(m[0], m[1], (m[2] as Vector3).normalized() * m[3], 0.0, {"hell": 0.95, "weich": 0.05, "stunden": STUNDEN[m[4]] if m.size() > 4 else 0.0})])
	for m: Array in o.get("monde_frei", []): # In den Missionen gab es sie nie, dort bleiben sie unsichtbar.
		_monde.append([m[1], _kugelbild(m[0], m[1], Vector3(0.0, 1.0, 1.0) * 3000.0, 0.0, {"hell": 0.95, "weich": 0.05})])
		_monde[-1][1].visible = false
	_schein = [hin, o["schein"], o["stein_a"], o["stein_b"]]


func _wunder(o: Dictionary, wo: Vector3) -> void:
	if o["wunder"] == "loch":
		_planet = _koerper(QuadMesh.new(), "loch", {"bahnen": load("res://grafik/lichtbahnen.res"), "gas": load("res://grafik/gasscheibe.jpg")}, wo, self)
		_planet.basis = Basis.from_euler(Vector3(0.05, 0.0, 0.16)).scaled(Vector3.ONE * Sterne.LOCH_GROSS)
		_planet.custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
		_planet.material_override.render_priority = 6
		_loch = _planet.material_override
		return
	if o["wunder"] == "galaxie":
		_galaxie(wo)
		return
	var n: String = o["bild"]
	_planet = _koerper(load("res://netze/nebel_%s.res" % n), "nebel", {"bild": load(bilddatei("nebel_" + n))}, wo, self)
	_planet.basis = Basis.looking_at(-wo.normalized(), Vector3.UP, true)
	_planet.material_override.render_priority = 6
	# Eigene Sterne im Nebel, damit man beim Hindurchfliegen sieht, wie man vorankommt. Ihre Orte sind erfunden.
	var r := RandomNumberGenerator.new()
	r.seed = hash(n)
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	var gr := PackedVector2Array()
	var f := PackedColorArray()
	var idx := PackedInt32Array()
	for i in 220:
		var v := Vector3(r.randfn(), r.randfn(), r.randfn() * 0.8) * float(o["radius"]) * 0.42
		var c := Color(0.74, 0.84, 1.0).lerp(Color(1.0, 0.82, 0.62), r.randf())
		c.a = 0.25 + 0.7 * pow(r.randf(), 3.0)
		for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			p.append(v)
			uv.append(e)
			gr.append(Vector2(0.8 + 2.2 * (c.a - 0.25), 0))
			f.append(c)
		idx.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = gr
	a[Mesh.ARRAY_COLOR] = f
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_nebelsterne = _koerper(m, "sterne", {}, wo, self).material_override
	_nebelsterne.render_priority = 7


## Die ganze Milchstrasse: drei duenne Schichten mit der Karte der NASA, dazwischen Tausende Lichtpunkte im Raum und in der Mitte
## der Bauch aus alten Sternen. Lage und Drehung stellt festmachen() ein.
func _galaxie(wo: Vector3) -> void:
	_planet = _koerper(_galaxiennetz(), "galaxie", {"bild": load("res://grafik/galaxie.jpg")}, wo, self)
	_planet.material_override.render_priority = 6
	var k := _koerper(load("res://netze/galaxie_sterne.res"), "sterne", {"groesse": 0.0030, "hell": 0.75}, Vector3.ZERO, _planet)
	k.scale = Vector3.ONE * Milchstrasse.HALB * Milchstrasse.MASS
	k.material_override.render_priority = 7
	k = _koerper(QuadMesh.new(), "galaxiekern", {}, Vector3.ZERO, _planet)
	k.scale = Vector3.ONE * 900.0
	k.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	k.material_override.render_priority = 8


static func _galaxiennetz() -> ArrayMesh:
	var gross := Milchstrasse.HALB * Milchstrasse.MASS
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	var f := PackedColorArray()
	var idx := PackedInt32Array()
	for schicht: float in [-1.0, 0.0, 1.0]:
		var start := p.size()
		for i in 25:
			for j in 65:
				var a := TAU * j / 64.0
				var q := i / 24.0
				q *= 0.98
				var hoch := schicht * gross * (0.006 + 0.035 * exp(-pow(q / 0.13, 2.0)))
				p.append(Vector3(cos(a) * q * gross, hoch, sin(a) * q * gross))
				uv.append(Vector2(cos(a), sin(a)) * q * 0.5 + Vector2(0.5, 0.5))
				f.append(Color(0.50 if schicht == 0.0 else 0.22, 0, 0))
				if i < 24 and j < 64:
					var n := start + i * 65 + j
					idx.append_array([n, n + 65, n + 1, n + 1, n + 65, n + 66])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = f
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Manche Bilder brauchen Deckkraft und sind darum kein jpg.
static func bilddatei(n: String) -> String:
	return "res://grafik/%s.%s" % [n, "webp" if n in ["nebel_carina", "nebel_saeulen"] else "jpg"]


## Die Ringe des Uranus: wenige schmale, dunkle Linien, die aeusserste am kraeftigsten.
static func _feine_ringe() -> ImageTexture:
	var b := Image.create_empty(512, 1, false, Image.FORMAT_RGBA8)
	b.fill(Color(0.45, 0.50, 0.55, 0.0))
	for r: Array in [[1.64, 0.25], [1.66, 0.25], [1.70, 0.30], [1.75, 0.35], [1.79, 0.35], [1.86, 0.30], [1.89, 0.32], [1.95, 0.35], [2.005, 0.75], [2.012, 0.75]]:
		var x := roundi((r[0] - 1.20) / 1.15 * 512.0)
		for i in 2:
			b.set_pixel(x + i, 0, Color(0.50, 0.55, 0.60, r[1]))
	return ImageTexture.create_from_image(b)


func _kugelbild(karte: String, r: float, wo: Vector3, dreh: float, o: Dictionary) -> MeshInstance3D:
	var fein := 80 if r > 600.0 else 56
	var bild: Texture2D = load("res://grafik/%s.%s" % [karte, "png" if karte == "oberflaeche" else "jpg"])
	var k := _koerper(_kugel(r, fein, fein / 2), "planet", {"karte": bild, "dunst": o.get("dunst", Color.BLACK), "ton": o.get("ton", Vector3.ONE), "hell": o.get("hell", 1.5), "weich": o.get("weich", 0.10),
		"stauchung": Vector3(1, o.get("flach", 1.0), 1), "umlauf": umlauf(o.get("stunden", 0.0))}, wo, self)
	k.basis = Basis.looking_at(-wo) * Basis(Vector3.UP, deg_to_rad(dreh))
	k.material_override.render_priority = 5
	return k


## So lange dauert hier eine Drehung, 0 = dreht sich nicht.
static func stunden(o: Dictionary) -> float:
	return o.get("stunden", STUNDEN.get(o.get("karte", ""), 0.0))


## Umdrehungen je Sekunde im Spiel
static func umlauf(h: float) -> float:
	return ZEITRAFFER / (h * 3600.0) if h != 0.0 else 0.0


## Lage der Erde zu ihrer Achse und der Sonne. Zu Beginn ist auf dem Laengengrad MITTAG gerade Mittag.
static func erdlage(achse_: Vector3, zur_sonne: Vector3) -> Basis:
	var mittag := (zur_sonne - achse_ * zur_sonne.dot(achse_)).normalized()
	var null_ := mittag.rotated(achse_, deg_to_rad(-MITTAG)) # Dort liegt der Laengengrad 0, im Netz ist das -Z.
	return Basis(achse_.cross(-null_), achse_, -null_)


## Fuer Missionen: Fruehling, Tag und Nacht sind ueberall gleich lang. Die Achse steht 23,4 Grad schraeg, der Norden neigt sich zum Betrachter.
static func _erdachse(zur_sonne: Vector3, wo: Vector3) -> Vector3:
	var gerade := (Vector3.UP - zur_sonne * zur_sonne.y).normalized()
	var a := gerade.rotated(zur_sonne, deg_to_rad(Sonnensystem.SCHIEFE))
	var b := gerade.rotated(zur_sonne, deg_to_rad(-Sonnensystem.SCHIEFE))
	return a if a.dot(-wo) > b.dot(-wo) else b


static func erdwerte() -> Dictionary:
	return {"karte": load("res://grafik/erde_orbit.webp"), "wolken": load("res://grafik/wolken.webp"), "umlauf": umlauf(STUNDEN["erde"])}


func _erde() -> void:
	var r := 1650.0
	var erde := _koerper(_kugel(r, 80, 40), "erde", erdwerte(), ERDE.normalized() * ERDE_WEIT, self)
	erde.material_override.render_priority = 5
	erde.basis = erdlage(_erdachse(sonne, erde.position), sonne)
	_erdball = erde
	var luft := _koerper(_kugel(r * 1.045, 80, 40), "luft", {"schaerfe": 3.3}, erde.position, self)
	luft.material_override.render_priority = -5
	var mond := _koerper(_kugel(115.0, 56, 28), "mond", {"bild": load("res://grafik/mond.jpg")}, MOND.normalized() * 3000.0, self)
	mond.basis = Basis(Vector3.UP, deg_to_rad(200.0))
	mond.material_override.render_priority = 5
	_monde.append([115.0, mond])
	_schein = [ERDE, Vector3(0.11, 0.17, 0.27), Vector3(0.50, 0.43, 0.37), Vector3(0.40, 0.42, 0.46)]


func _saturn() -> void:
	_ebene = Node3D.new()
	_ebene.position = SATURN.normalized() * SATURN_WEIT
	add_child(_ebene)
	var netz := _kugel(SATURN_RADIUS, 72, 36)
	var k := _koerper(netz, "saturn", {"karte": load("res://grafik/saturn.jpg"), "tag": load("res://grafik/saturnlicht.jpg"), "umlauf": umlauf(STUNDEN["saturn"])}, Vector3.ZERO, _ebene)
	k.scale = Vector3(1.0, 0.902, 1.0)
	k.material_override.render_priority = 5
	for nah: bool in [false, true]:
		var werte := {"ringe": load("res://grafik/saturnringe.png")}
		if nah:
			werte["korn"] = load("res://grafik/oberflaeche.png")
		k = _koerper(_scheibe(1.20, 2.35, nah), "saturnringe" if nah else "saturnringe_fern", werte, Vector3.ZERO, _ebene)
		k.scale = Vector3.ONE * SATURN_RADIUS
		k.extra_cull_margin = 10.0
		_ringe = k.material_override
		_ringe.render_priority = -10
	# Enceladus, gross genug, um seine Eiskruste zu sehen, der dunstige Titan und Rhea. Die gibt es nur im freien Flug.
	k = _koerper(_kugel(150.0, 56, 28), "mond", {"bild": load("res://grafik/enceladus.jpg"), "hell": 1.05}, Vector3(0.36, 0.20, -0.91).normalized() * 3000.0, self)
	k.basis = Basis(Vector3(0.3, 0, 1).normalized(), 0.4) * Basis(Vector3.UP, 0.6)
	k.material_override.render_priority = 5
	_monde.append([150.0, k])
	var dunst := GradientTexture2D.new()
	dunst.gradient = Gradient.new()
	dunst.gradient.colors = PackedColorArray([Color(0.62, 0.40, 0.16), Color(0.72, 0.47, 0.18), Color(0.58, 0.36, 0.13)])
	dunst.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	dunst.fill_to = Vector2(0, 1)
	k = _koerper(_kugel(62.0, 48, 24), "mond", {"bild": dunst}, Vector3(0.60, 0.42, -0.68).normalized() * 3400.0, self)
	k.material_override.render_priority = 5
	var luft := _koerper(_kugel(68.0, 24, 12), "luft", {"schaerfe": 2.4, "farbe": Color(1.0, 0.62, 0.25)}, k.position, self)
	luft.material_override.render_priority = -5
	_monde.append([66.0, k, luft])
	k = _koerper(_kugel(90.0, 56, 28), "mond", {"bild": load("res://grafik/rhea.jpg"), "hell": 1.05}, Vector3(0.0, 1.0, 1.0) * 3000.0, self)
	k.material_override.render_priority = 5
	k.visible = false
	_monde.append([90.0, k])
	_schein = [SATURN, Vector3(0.36, 0.31, 0.24), Vector3(0.78, 0.88, 1.0), Vector3(1.0, 0.95, 0.88)]


# ---------------------------------------------------------------- Zeit im freien Flug

## Mitte des Planeten, um den die Monde kreisen.
static func mitte(wo: String) -> Vector3:
	if wo == "saturn":
		return SATURN.normalized() * SATURN_WEIT
	return (ERDE if wo == "erde" else werte(wo)["hin"] as Vector3).normalized() * ERDE_WEIT


## Zu dieser Seite des Himmels zeigt die Drehachse eines Planeten. sicht dreht das Sternennetz in den Raum des Spiels, siehe festmachen.
## Beim Saturn liegen die Ringe im Spiel immer waagerecht, denn ihr Schatten ist fest in sein Bild gerechnet.
static func achse(wo: String, sicht: Basis) -> Vector3:
	if wo == "saturn":
		return Vector3.UP
	return (sicht * (Mondbahn.pol(wo) if Mondbahn.ACHSEN.has(wo) else Vector3.UP)).normalized()


## Achse, um die Mond nr kreist. Der Erdmond bleibt nahe der Erdbahn, Triton laeuft verkehrt herum und schraeg, alle anderen kreisen ueber dem Aequator.
static func mondachse(wo: String, nr: int, tag: float, sicht: Basis) -> Vector3:
	if wo == "saturn":
		return Vector3.UP
	if wo == "erde":
		return (sicht * Sonnensystem.sterne().transposed() * Vector3(0, 0, 1)).normalized()
	return (sicht * Mondbahn.lage(MONDE[wo][nr][2], tag)[0]).normalized()


## Richtung vom Planeten zu Mond nr an diesem Julianischen Tag
static func mondrichtung(wo: String, nr: int, tag: float, sicht: Basis) -> Vector3:
	if wo == "erde":
		return (sicht * Mondbahn.erdmond(tag)).normalized()
	var l := Mondbahn.lage(MONDE[wo][nr][2], tag)
	if wo != "saturn":
		return (sicht * l[1]).normalized()
	# Die Ringe liegen anders als in echt. Der Winkel zwischen Mond und Sonne stimmt trotzdem.
	var s := SONNE_SATURN.normalized()
	var echt := sicht.transposed() * s
	var w := (echt - l[0] * echt.dot(l[0])).signed_angle_to(l[1], l[0])
	return Vector3(s.x, 0.0, s.z).normalized().rotated(Vector3.UP, w)


## Wo Mond nr an diesem Julianischen Tag steht
static func mondort(wo: String, nr: int, tag: float, sicht: Basis) -> Vector3:
	return mitte(wo) + mondrichtung(wo, nr, tag, sicht) * float(MONDE[wo][nr][1])


## Der Mond zeigt dem Planeten immer dieselbe Seite, die Mitte seiner Karte.
func mond_stellen(nr: int, wo: Vector3, tag: float, sicht: Basis) -> void:
	var b := Basis.looking_at(mitte(art) - wo, mondachse(art, nr, tag, sicht)).scaled(Vector3.ONE * float(MONDE[art][nr][0]) / float(_monde[nr][0]))
	for k: Node3D in _monde[nr].slice(1):
		k.transform = Transform3D(b, wo)
	if art == "erde": # Auch aus der Naehe sollen die Krater zu sehen sein.
		_monde[nr][1].material_override.set_shader_parameter("hell", 1.0)
	_finster(nr, wo, tag, sicht)


# ---------------------------------------------------------------- Finsternisse

## Wie weit der Erdmond neben der Linie von der Sonne zur Erde steht, in Erdradien und im Raum des Spiels. Dahinter, ob er vor der Erde
## steht (1, zur Sonne hin) oder hinter ihr (-1). Gerechnet mit den echten Abstaenden, so passen alle Finsternisse auf die Minute.
static func erdschatten(tag: float, sicht: Basis, sonne_: Vector3) -> Array:
	var m := Mondbahn.erdmond(tag)
	var s := Sonnensystem.sonne_von_erde(tag)
	var vor := m.dot(s)
	var neben := sicht * (m - s * vor)
	return [neben - sonne_ * neben.dot(sonne_), signf(vor)]


## Mond nr wirft seinen Schatten auf den Planeten oder taucht selbst in dessen Schatten.
func _finster(nr: int, wo: Vector3, tag: float, sicht: Basis) -> void:
	var m: Array = MONDE[art][nr]
	var r_mond: float = m[5]
	var neben: Vector3
	var vorn: bool
	var echt: Vector3
	var wurf: float # so gross ist der Schatten auf dem Planeten, in Planetenradien
	if art == "erde":
		var e := erdschatten(tag, sicht, sonne)
		neben = e[0]
		echt = neben
		vorn = e[1] > 0.0
		wurf = 0.545
	else:
		# Der Schatten faellt dorthin, wo er im Bild hingehoert, mit den Abstaenden des Spiels. In den Schatten des Planeten tauchen die
		# Monde dagegen nur so lange wie in echt, sonst waeren sie sehr oft dunkel.
		var zu := wo - mitte(art)
		var r := _radius()
		vorn = zu.dot(sonne) > 0.0
		neben = (zu - sonne * zu.dot(sonne)) / r
		echt = zu.normalized() * float(m[4])
		echt -= sonne * echt.dot(sonne)
		wurf = float(m[0]) / r * (1.0 if art != "mars" else 0.7)
	var da := vorn and neben.length() < 1.0 + wurf
	if da or nr < _schatten.size():
		while _schatten.size() <= nr:
			_schatten.append(_schattenfleck())
		_schatten[nr].visible = da
		if da:
			var mat := _schatten[nr].material_override as ShaderMaterial
			mat.set_shader_parameter("neben", neben)
			mat.set_shader_parameter("gross", wurf)
			# Beim Erdmond ist nur ein winziger Fleck ganz dunkel, ringsum verdeckt er die Sonne zum Teil. Phobos und Deimos sind zu klein dafuer.
			mat.set_shader_parameter("kern", 0.0 if art == "erde" else 0.62)
			mat.set_shader_parameter("punkt", 0.045 if art == "erde" else 0.0)
			mat.set_shader_parameter("kraft", 0.85 if art == "erde" else (0.45 if art == "mars" else 0.94))
	# Die Sonne ist kein Punkt: Am Mond misst der Kernschatten der Erde 0,72 Erdradien, der Halbschatten 1,28.
	var innen := (0.72 if art == "erde" else 0.985) / r_mond
	var aussen := 1.28 / r_mond if art == "erde" else 1.015 / r_mond + 0.2
	var drin := not vorn and echt.length() / r_mond < aussen + 1.0
	for k: Node3D in _monde[nr].slice(1, 2):
		var mat := (k as MeshInstance3D).material_override as ShaderMaterial
		mat.set_shader_parameter("finster", Vector4(echt.x, echt.y, echt.z, 0.0) / r_mond + Vector4(0, 0, 0, innen if drin else 0.0))
		mat.set_shader_parameter("finster_aussen", aussen)
		# Im Kernschatten der Erde leuchtet der Mond kupferrot, weil ihre Luft rotes Licht hineinlenkt.
		mat.set_shader_parameter("finster_licht", Vector3(0.20, 0.065, 0.030) if art == "erde" else Vector3(0.015, 0.014, 0.013))
	if (_monde[nr] as Array).size() > 2: # Titans Luft
		_monde[nr][2].visible = not (drin and echt.length() / r_mond < innen)


## Steht der Mond gerade ganz im Schatten seines Planeten?
func verfinstert(nr: int) -> bool:
	var f: Variant = ((_monde[nr][1] as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("finster") if nr < _monde.size() else null
	return f != null and f.w > 0.0 and Vector3(f.x, f.y, f.z).length() < f.w


## Anzahl der Mondschatten, die gerade auf dem Planeten liegen
func schattenzahl() -> int:
	return _schatten.filter(func(k: MeshInstance3D) -> bool: return k.visible).size()


func _radius() -> float:
	return 1650.0 if art == "erde" else (SATURN_RADIUS if art == "saturn" else float(werte(art)["radius"]))


## Eine runde Scheibe, die der Shader auf die Kugel legt. So kostet der Schatten nur dort Zeit, wo er ist.
func _schattenfleck() -> MeshInstance3D:
	var p := PackedVector3Array([Vector3.ZERO])
	var idx := PackedInt32Array()
	for ring in 7:
		for i in 32:
			p.append(Vector3(cos(TAU * i / 32.0), sin(TAU * i / 32.0), 0.0) * (ring + 1) / 7.0)
			var hier := 1 + ring * 32 + i
			var da := 1 + ring * 32 + (i + 1) % 32
			if ring == 0:
				idx.append_array([0, hier, da])
			else:
				idx.append_array([hier - 32, hier, da, hier - 32, da, da - 32])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_INDEX] = idx
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var k := _koerper(netz, "mondschatten", {}, mitte(art), self)
	k.material_override.render_priority = -6 # vor dem Luftsaum
	k.custom_aabb = AABB(-Vector3.ONE * 1.1, Vector3.ONE * 2.2)
	var b := _planet.basis.orthonormalized() if _planet != null else Basis.IDENTITY
	var platt := 0.902 if art == "saturn" else float(werte(art).get("flach", 1.0))
	k.basis = (b * Basis.from_scale(Vector3(1.0, platt, 1.0)) * b.transposed()).scaled(Vector3.ONE * _radius())
	return k


# ---------------------------------------------------------------- Drehung

## Ein Band aus 24 Stuecken, das der Shader zum Schweif biegt
static func schweif(gas: bool) -> MeshInstance3D:
	if _schweifnetz == null:
		var p := PackedVector3Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		for i in 25:
			for x in 3:
				p.append(Vector3(x - 1.0, i / 24.0, 0.0))
				uv.append(Vector2(x - 1.0, i / 24.0))
				if i < 24 and x < 2:
					var n := i * 3 + x
					idx.append_array([n, n + 1, n + 3, n + 1, n + 4, n + 3])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = idx
		_schweifnetz = ArrayMesh.new()
		_schweifnetz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var k := MeshInstance3D.new()
	k.mesh = _schweifnetz
	k.material_override = material("schweif", {"streifen": 0.5 if gas else 0.15})
	k.material_override.render_priority = -4
	k.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	return k


## ae: Abstand zur Sonne. aktiv: wie kraeftig das Eis gerade verdampft. flug: wohin der Komet fliegt, im Raum des Spiels
func komet_stellen(ae: float, aktiv: float, kraft: float, flug: Vector3) -> void:
	_kometensonne[art] = clampf(0.075 * pow(ae, -0.8), 0.007, 0.2)
	if _sonne_fern == Vector3.ZERO:
		_sonne_malen(kern(art))
	var w := aktiv * (0.55 + 0.45 * kraft)
	_koma.visible = w > 0.0
	_koma.scale = Vector3.ONE * lerpf(700.0, 2600.0, w)
	_koma.material_override.set_shader_parameter("hinter", 230.0 / _koma.scale.x)
	_koma.material_override.set_shader_parameter("staerke", 0.75 * sqrt(w))
	var quer := flug - sonne * flug.dot(sonne)
	for i in 2:
		_schweife[i].visible = w > 0.0
		var m := _schweife[i].material_override as ShaderMaterial
		m.set_shader_parameter("achse", -sonne)
		m.set_shader_parameter("anfang", 110.0)
		m.set_shader_parameter("biegung", quer * (-0.15 if i == 0 else -0.03))
		m.set_shader_parameter("lang", (5200.0 if i == 0 else 6600.0) * (0.3 + 0.7 * w))
		m.set_shader_parameter("vorn", 330.0 if i == 0 else 130.0)
		m.set_shader_parameter("hinten", 1250.0 if i == 0 else 380.0)
		m.set_shader_parameter("farbe", ([Vector3(0.50, 0.46, 0.38), Vector3(0.14, 0.30, 0.56)][i] as Vector3) * sqrt(w))


## Stellt die Erde auf die echte Uhrzeit: Ueber welchem Laengengrad steht die Sonne?
func uhr_stellen(tag: float) -> void:
	if _erdball == null:
		return
	var m := _erdball.material_override as ShaderMaterial
	var dreh := fposmod((MITTAG - rad_to_deg(sonnenlaenge(tag))) / 360.0, 1.0)
	m.set_shader_parameter("umlauf", 0.0)
	m.set_shader_parameter("drehung", dreh)
	m.set_shader_parameter("zug", fposmod((tag - Mondbahn.J2000) * WOLKENZUG, 1.0))
	if _lichter == null:
		_lichter = _nachtlichter()
		_erdball.add_child(_lichter)
	_lichter.rotation.y = dreh * TAU # Anders als die Karte dreht sich hier der Knoten.


## Was nachts von selbst leuchtet: Polarlichter um die beiden Magnetpole und Blitze dort, wo es wirklich oft gewittert.
static func _nachtlichter() -> Node3D:
	var k := Node3D.new()
	var licht := _koerper(_polarring(), "polarlicht", {}, Vector3.ZERO, k)
	licht.material_override.render_priority = -4
	licht.custom_aabb = AABB(Vector3.ONE * -1800.0, Vector3.ONE * 3600.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	mm.mesh = q
	mm.instance_count = GEWITTER.size() * 3
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in mm.instance_count:
		var g: Vector2 = GEWITTER[i / 3] + Vector2(r.randfn(), r.randfn()) * 4.0
		var n := erdpunkt(g.x, g.y)
		var b := Basis(n.cross(Vector3.UP).normalized(), n, n.cross(Vector3.UP).normalized().cross(n)).scaled(Vector3.ONE * 20.0)
		mm.set_instance_transform(i, Transform3D(b, n * 1650.0 * 1.005))
		mm.set_instance_custom_data(i, Color(r.randf_range(2.5, 11.0), r.randf(), 0, 0))
	var blitze := MultiMeshInstance3D.new()
	blitze.multimesh = mm
	blitze.material_override = material("blitze")
	blitze.material_override.render_priority = -4
	k.add_child(blitze)
	return k


## Breite und Laenge in Grad -> Richtung im Netz der Erde
static func erdpunkt(breite: float, laenge: float) -> Vector3:
	var b := deg_to_rad(breite)
	var l := deg_to_rad(laenge)
	return Vector3(-sin(l) * cos(b), sin(b), -cos(l) * cos(b))


static func _polarring() -> ArrayMesh:
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	var art_ := PackedVector2Array()
	var idx := PackedInt32Array()
	for pol: Vector3 in [erdpunkt(80.7, -72.7), erdpunkt(-80.7, 107.3)]:
		var quer := pol.cross(Vector3.RIGHT).normalized()
		for vorhang: int in [0, 1, 2]: # ein breiter Schimmer, darueber zwei Vorhaenge nebeneinander
			var reihen := 4 if vorhang == 0 else 3
			var start := p.size()
			for i in 321:
				var a := TAU * i / 320.0
				var mitte_ := 19.5 + 0.9 * sin(a * 2.0 + 1.0) + 0.35 * sin(a * 7.0) + (0.0 if vorhang == 0 else 0.22 * sin(a * 23.0 + 2.0) + (0.5 if vorhang == 1 else -0.8 + 0.5 * sin(a * 5.0)))
				for j in reihen + 1:
					var v := j / float(reihen)
					var w := deg_to_rad(mitte_ + (lerpf(-4.2, 4.2, v) if vorhang == 0 else 0.0))
					var n := pol * cos(w) + (quer * cos(a) + pol.cross(quer) * sin(a)) * sin(w)
					p.append(n * 1650.0 * (1.005 if vorhang == 0 else 1.005 + 0.055 * v))
					uv.append(Vector2(i / 320.0, v))
					art_.append(Vector2(minf(vorhang, 1.0), vorhang))
					if i < 320 and j < reihen:
						var e := start + i * (reihen + 1) + j
						idx.append_array([e, e + 1, e + reihen + 1, e + 1, e + reihen + 2, e + reihen + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = art_
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Laengengrad (Bogenmass, Osten positiv), auf dem gerade wahrer Mittag ist
static func sonnenlaenge(tag: float) -> float:
	var s := Sonnensystem.sonne_von_erde(tag)
	return wrapf(atan2(-s.z, s.x) - Mondbahn.greenwich(tag), -PI, PI)


## Dreht alles weiter, was sich hier dreht. Ab jetzt laeuft es nicht mehr mit spielzeit.
func drehen(stunden_: float, delta: float) -> void:
	if _dreher == null:
		_dreher = []
		for k: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
			var m := k.material_override as ShaderMaterial
			var u: Variant = m.get_shader_parameter("umlauf") if m != null else null
			if u != null and u != 0.0 and k != _erdball: # Die Erde geht nach der Uhr.
				_dreher.append([m, float(u) * 3600.0 / ZEITRAFFER, 0.0])
				m.set_shader_parameter("umlauf", 0.0)
	if _koma != null: # Der Kern ist keine Kugel, hier dreht sich der ganze Knoten.
		_planet.rotate(Vector3(0.35, 0.90, 0.25).normalized(), TAU * clampf(stunden_ / float(STUNDEN[art]), -DREHUNGEN * delta, DREHUNGEN * delta))
	for d: Array in _dreher:
		d[2] = fposmod(d[2] + clampf(d[1] * stunden_, -DREHUNGEN * delta, DREHUNGEN * delta), 1.0)
		d[0].set_shader_parameter("drehung", d[2])


## Stellt das Licht fuer Schiff und Brocken auf diesen Ort ein. Noetig nach dem Wechsel zwischen zwei Himmeln.
func leuchten() -> void:
	RenderingServer.global_shader_parameter_set("sonne", sonne)
	RenderingServer.global_shader_parameter_set("erdschein", (_schein[0] as Vector3).normalized())
	RenderingServer.global_shader_parameter_set("scheinfarbe", _schein[1])
	RenderingServer.global_shader_parameter_set("stein_a", _schein[2])
	RenderingServer.global_shader_parameter_set("stein_b", _schein[3])
	RenderingServer.global_shader_parameter_set("sonnenlicht", _sonnenlicht())


func _sonnenlicht() -> Vector3:
	var l: Color = werte(art).get("licht", Color.BLACK)
	return Vector3(1.45, 1.36, 1.24) if l == Color.BLACK else (Vector3.ONE * 0.4 + Vector3(l.r, l.g, l.b) * 0.6) * 1.45


## Fuer den Boden im freien Flug: Hier wird es Tag und Nacht (tageszeit.gd). Welten mit Luft bekommen dafuer Sterne hinter ihren
## Himmel, zurueck kommt sein Material. null: keine Luft, der Himmel ist immer schwarz.
func mit_tageszeit() -> ShaderMaterial:
	if not werte(art).has("dom"):
		return null
	for k in get_children():
		if k is MeshInstance3D and ((k as MeshInstance3D).material_override as ShaderMaterial).shader.resource_path.ends_with("dom.gdshader"):
			_sterne()
			_fern.visible = false
			var m := material("tagdom")
			m.render_priority = -18 # Nach den Sternen, aber vor der Sonne
			(k as MeshInstance3D).material_override = m
			return m
	return null


## Stellt Schiff, Brocken und Landschaft ins Licht dieser Tageszeit.
func tag_licht(richtung: Vector3, staerke: Vector3, rest: Vector3) -> void:
	sonne = richtung
	RenderingServer.global_shader_parameter_set("sonne", sonne)
	RenderingServer.global_shader_parameter_set("sonnenlicht", _sonnenlicht() * staerke)
	RenderingServer.global_shader_parameter_set("scheinfarbe", (_schein[1] as Vector3) * rest)


func sonnenscheibe(richtung: Vector3, farbe: Vector3, staerke: float, strahlen: float) -> void:
	sonnenfleck.visible = staerke > 0.0
	sonnenfleck.position = richtung * 6500.0
	var l: Color = werte(art).get("licht", Color(1.0, 0.84, 0.62))
	var m := sonnenfleck.material_override as ShaderMaterial
	m.set_shader_parameter("farbe", Color(l.r * farbe.x, l.g * farbe.y, l.b * farbe.z))
	m.set_shader_parameter("staerke", staerke)
	m.set_shader_parameter("strahlen", strahlen)
	m.set_shader_parameter("weiss", 0.25 + 0.55 * strahlen)


## Fuer den freien Flug. Sterne und Sonne bleiben an ihrem Platz, auch wenn dieser Knoten verkleinert wird (siehe ziehen).
func festmachen(sterne: Basis) -> void:
	if not fest:
		for m in _monde: # Manche Monde gibt es nur hier.
			m[1].visible = true
	fest = true
	_fern.top_level = true
	_fern.transform = Transform3D(sterne.scaled(Vector3.ONE * 1.2), Vector3.ZERO)
	sonnenfleck.top_level = true
	if _erdball != null: # Die Erdachse zeigt immer zum Himmelspol. So stimmen Tag, Nacht und Jahreszeit.
		_erdball.basis = erdlage(sterne.y, sonne)
	if Mondbahn.ACHSEN.has(art) and _planet != null:
		_neigen(sterne)
	if werte(art).get("wunder", "") == "galaxie":
		_planet.basis = sterne * Milchstrasse.scheibe()


## Legt den Planeten so schraeg hin, wie er wirklich liegt. Zu Beginn zeigt die Mitte seiner Karte zum Schiff.
func _neigen(sterne: Basis) -> void:
	var a := achse(art, sterne)
	var vorn := -mitte(art)
	vorn -= a * vorn.dot(a)
	var b := Basis.looking_at(vorn.normalized(), a) * Basis(Vector3.UP, deg_to_rad(float(werte(art).get("dreh", 0.0))))
	var platt := Basis.from_scale(Vector3(1.0, float(werte(art).get("flach", 1.0)), 1.0))
	_planet.basis = b * platt
	if _saum != null:
		_saum.basis = b * platt
	for ring in _reife:
		ring.basis = Basis.from_scale(Vector3.ONE * float(werte(art)["radius"]))


## Die Werte eines Himmels, auch fuer die Planeten anderer Sterne.
static func werte(wo: String) -> Dictionary:
	return ORTE[wo] if ORTE.has(wo) else Sterne.himmel(wo)


## Radius der Sonnenscheibe in Bruchteilen des Scheins, der von der Erde aus 0.2 (Tangens) gross ist.
static func kern(wo: String) -> float:
	if _kometensonne.has(wo):
		return _kometensonne[wo]
	return werte(wo).get("kern", 0.075 if wo in ["erde", "mond", "mond_boden"] else 0.03)


## Zwischen den Planeten steht die Sonne anderswo als am Ort selbst. ZERO = wieder wie am Ort.
func sonne_setzen(richtung: Vector3, gross := 0.0) -> void:
	_sonne_fern = richtung
	_sonne_malen(gross if gross > 0.0 else kern(art))
	RenderingServer.global_shader_parameter_set("sonne", sonne_hier())


## Ganz nah am Stern waechst der ganze Schein mit, sonst passte die Scheibe nicht hinein.
func _sonne_malen(k: float) -> void:
	var mehr := maxf(k / 0.4, 1.0)
	(sonnenfleck.material_override as ShaderMaterial).set_shader_parameter("kern", k / mehr)
	sonnenmass = float(werte(art).get("gross", 1.0)) * mehr
	sonnenfleck.scale = Vector3.ONE * 2600.0 * sonnenmass


## Von weitem ist ein Stern nur weiss und hell, erst nah sieht man seine Koerner. w: halber Winkel, unter dem er erscheint.
func stern_nah(w: float) -> void:
	if _nebelsterne != null: # Die Sterne in einem Nebel sind immer gleich gross. Von weitem waere er sonst ein weisser Klumpen.
		_nebelsterne.set_shader_parameter("groesse", 0.0055 * clampf(w / 0.25, 0.15, 1.0))
		_nebelsterne.set_shader_parameter("hell", clampf(w / 0.20, 0.03, 1.0))
	if _glut != null:
		_glut.set_shader_parameter("weiss", 1.0 - smoothstep(0.03, 0.14, w))
		if _korona == null:
			# Die helle Scheibe des Scheins soll nicht hinter der Kugel hervorschauen.
			var m := sonnenfleck.material_override as ShaderMaterial
			m.set_shader_parameter("staerke", 1.0 + 1.6 * smoothstep(0.03, 0.2, w))
			m.set_shader_parameter("kern", float(m.get_shader_parameter("kern")) * lerpf(1.0, 0.72, smoothstep(0.02, 0.12, w)))
	if _korona != null:
		_korona.scale = Vector3.ONE * float(werte(art)["radius"]) * 5.0 / maxf(cos(w), 0.3)


func sonne_hier() -> Vector3:
	return _sonne_fern if _sonne_fern != Vector3.ZERO else sonne


## Warp: achse = Flugrichtung, lang und weg = Laenge und Weg der Sterne, hell = Sterne, milch = Milchstrasse.
func warp(achse: Vector3, lang: float, weg: float, hell: float, milch: float) -> void:
	if _stern == null:
		return
	_stern.set_shader_parameter("achse", achse)
	_stern.set_shader_parameter("lang", lang)
	_stern.set_shader_parameter("weg", weg)
	_stern.set_shader_parameter("hell", hell)
	_milch.set_shader_parameter("staerke", milch)


## Zeigt alles so, wie man es vom Punkt aus sieht, obwohl das Schiff bei ort steht. klein verkleinert dabei die ganze Welt
## um die Kamera herum. Das aendert nichts am Bild, holt aber sehr ferne Planeten vor die Sichtgrenze.
func ziehen(ort: Vector3, aus: Vector3, klein: float) -> void:
	transform = Transform3D(Basis.from_scale(Vector3.ONE * klein), ort - aus * klein)


## Planeten und Monde an- oder ausschalten, nur einer darf bleiben. Sterne und Sonne sind extra.
func koerper_zeigen(an: bool, ausser: Node3D = null) -> void:
	for k in get_children():
		if k != _fern and k != sonnenfleck:
			(k as Node3D).visible = an or k == ausser


func ferne_zeigen(sterne: bool, sonne_: bool) -> void:
	_fern.visible = sterne
	sonnenfleck.visible = sonne_ and not _dunkel


## Der Knoten, der an dieser Stelle steht.
func knoten_bei(wo: Vector3) -> Node3D:
	for k in get_children():
		if k != _fern and k != sonnenfleck and (k as Node3D).position.distance_to(wo) < 1.0:
			return k
	return null


## Die Ferne folgt fast ganz, darum kommt der Planet beim Fliegen langsam naeher.
func folgen(ort: Vector3) -> void:
	if fest:
		sonnenfleck.position = ort + sonne_hier() * 6500.0 # Nur die Sonne bleibt unerreichbar fern.
		return
	if art.contains("_"):
		position = ort # Vom Boden aus rueckt nichts am Himmel naeher.
		return
	if _ebene == null:
		position = ort - (ort / 9.0).limit_length(700.0)
		return
	# Seitlich folgt alles, aber die Ringebene bleibt auf Hoehe 0. So kann das Schiff hindurchtauchen.
	position = Vector3(ort.x, ort.y, ort.z) - (Vector3(ort.x, 0, ort.z) / 40.0).limit_length(260.0)
	_ebene.position.y = -position.y


## Die Sterne haengen an der Kamera, auch wenn sie weit weg vom Schiff steht.
func sterne_folgen(kamera: Vector3) -> void:
	if not _fern.is_inside_tree():
		return # Unter dem Tageshimmel gibt es keine Sterne.
	_fern.global_position = kamera
	if _loch != null:
		var zu := _planet.global_position - kamera
		var weit := zu.length() / _planet.global_basis.x.length()
		_stern.set_shader_parameter("loch", Vector4(zu.x, zu.y, zu.z, 0.0) / zu.length() + Vector4(0, 0, 0, 2.0 / maxf(weit, 3.0)))
		_loch.set_shader_parameter("zeit", fmod(Time.get_ticks_msec() / 1000.0 * 0.12, TAU))


## Mitte des Planeten im Raum.
func planet() -> Vector3:
	if _planet != null:
		return _planet.global_position
	return _ebene.global_position if _ebene != null else global_position + ERDE.normalized() * ERDE_WEIT


## Luecke in der Ringscheibe: Mitte und halbe Groesse. Halbe Breite unter 0 = keine.
func spalt(mitte: Vector3, breite: float, laenge: float) -> void:
	_ringe.set_shader_parameter("spalt", Vector4(mitte.x, breite, mitte.z, laenge))


## Flacher Kreisring in Einheiten des Planetenradius. Dort, wo das Schiff fliegen kann, ist er fein unterteilt,
## damit der Shader ein Loch hineinschneiden kann. Der ferne Teil besteht nur aus Feldern von innen nach aussen.
static func _scheibe(innen: float, aussen: float, nah: bool) -> ArrayMesh:
	const FEIN := 0.30 # halbe Breite des feinen Teils im Winkel
	var schiff := atan2(-SATURN.z, -SATURN.x)
	var winkel := []
	for i in (31 if nah else 121):
		winkel.append(schiff - FEIN + FEIN * 2.0 * i / 30.0 if nah else schiff + FEIN + (TAU - FEIN * 2.0) * i / 120.0)
	var bahnen := [innen * 0.999, 1.92]
	for i in range(1, 14):
		bahnen.append(lerpf(1.92, aussen * 1.001, i / 13.0))
	var p := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in winkel.size() - 1:
		var stufen: Array = bahnen if nah else [bahnen[0], bahnen[-1]]
		for j in stufen.size() - 1:
			var n := p.size()
			for w: float in [winkel[i], winkel[i + 1]]:
				for r: float in [stufen[j], stufen[j + 1]]:
					p.append(Vector3(cos(w), 0, sin(w)) * r)
			idx.append_array([n, n + 1, n + 3, n, n + 3, n + 2])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _kugel(r: float, seiten: int, ringe: int) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seiten
	s.rings = ringe
	return s


static func material(shader: String, werte := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/%s.gdshader" % shader)
	for n: String in werte:
		m.set_shader_parameter(n, werte[n])
	return m


static func _koerper(netz: Mesh, shader: String, werte: Dictionary, ort: Vector3, eltern: Node3D) -> MeshInstance3D:
	var k := MeshInstance3D.new()
	k.mesh = netz
	k.material_override = material(shader, werte)
	k.position = ort
	eltern.add_child(k)
	return k

class_name Schiffe
## Die fuenf Schiffe, ihre Verbesserungen und Lackierungen.
##
## Grundwerte sind Faktoren, 1.0 entspricht dem Pionier. laser ist der Schaden je Schuss, welle die Weite der Impulswelle.

const LISTE: Array[String] = ["pionier", "albatros", "libelle", "bueffel", "falke"]

const DATEN := {
	"pionier": {"name": "Pionier", "art": "Allrounder", "netz": "schiff", "cockpit": "cockpit", "preis": 0, "ab": 0,
		"text": "Zuverlässiger Raumgleiter der Akademie. Kann alles ein bisschen und verzeiht Fehler.",
		"tempo": 1.0, "wendig": 1.0, "schild": 1.0, "laser": 1.0, "boost": 1.0,
		"rohr": Vector3(2.15, -0.33, -1.2), "flammen": [Vector3(1.18, -0.02, 2.95)], "flamme": 1.0, "glut": Color(0.30, 0.62, 1.0)},
	"albatros": {"name": "Albatros", "art": "Langstreckenkreuzer", "netz": "albatros", "cockpit": "cockpit_albatros", "preis": 1500, "ab": 1,
		"text": "Echte Raumfahrttechnik mit Kugeltanks und Sonnensegeln. Sein Boost hält fast doppelt so lange.",
		"tempo": 0.95, "wendig": 0.92, "schild": 1.15, "laser": 1.0, "boost": 1.8,
		"rohr": Vector3(1.05, -0.62, -2.6), "flammen": [Vector3(0, 0.05, 3.1)], "flamme": 1.5, "glut": Color(0.45, 0.65, 1.0)},
	"libelle": {"name": "Libelle", "art": "Forschungsschiff", "netz": "libelle", "cockpit": "cockpit_libelle", "preis": 3000, "ab": 2,
		"text": "Das wendigste Schiff der Flotte, mit freier Sicht nach allen Seiten. Der Schild ist dünn.",
		"tempo": 1.05, "wendig": 1.32, "schild": 0.80, "laser": 0.9, "boost": 1.1,
		"rohr": Vector3(0.55, -0.52, -2.4), "flammen": [Vector3(0.62, -0.42, 2.1)], "flamme": 0.75, "glut": Color(0.30, 1.0, 0.85)},
	"bueffel": {"name": "Büffel", "art": "Schwerer Frachter", "netz": "bueffel", "cockpit": "cockpit_bueffel", "preis": 4000, "ab": 3,
		"text": "Dicke Haut und ein Bergbaulaser, der Brocken spaltet. Dafür träge in der Kurve.",
		"tempo": 0.88, "wendig": 0.80, "schild": 1.7, "laser": 1.7, "boost": 0.9,
		"rohr": Vector3(1.35, -0.72, -2.9), "flammen": [Vector3(1.05, -0.40, 3.2), Vector3(1.05, 0.50, 3.2)], "flamme": 0.85, "glut": Color(1.0, 0.55, 0.20)},
	"falke": {"name": "Falke", "art": "Jäger", "netz": "falke", "cockpit": "cockpit_falke", "preis": 6000, "ab": 4,
		"text": "Das schnellste Schiff im Sonnensystem. Für Piloten, die ihre Kurven kennen.",
		"tempo": 1.28, "wendig": 1.12, "schild": 0.85, "laser": 1.3, "boost": 1.2,
		"rohr": Vector3(3.6, -0.10, -1.9), "flammen": [Vector3(0.98, -0.02, 3.05)], "flamme": 1.0, "glut": Color(0.60, 0.42, 1.0)},
}

## Verbesserung: [Name, Wirkung je Stufe]. Preise und noetige Missionen je Stufe stehen darunter.
const AUSBAU := {"tempo": ["Triebwerk", 0.06], "wendig": ["Steuerdüsen", 0.08], "schild": ["Schild", 0.20], "laser": ["Laser", 0.25]}
const PREISE: Array[int] = [400, 900, 1800]
const AUSBAU_AB: Array[int] = [0, 2, 4]

## Lack: [Name, Hauptfarbe, Zierfarbe, Preis]
const LACKE := [
	["Akademie", Color(0.66, 0.69, 0.74), Color(0.90, 0.30, 0.04), 0],
	["Tiefsee", Color(0.05, 0.16, 0.34), Color(0.10, 0.72, 0.85), 300],
	["Rubin", Color(0.46, 0.03, 0.04), Color(0.92, 0.80, 0.55), 300],
	["Urwald", Color(0.07, 0.22, 0.11), Color(0.85, 0.72, 0.08), 300],
	["Nachtflug", Color(0.045, 0.05, 0.065), Color(0.70, 0.08, 0.60), 500],
	["Polarlicht", Color(0.62, 0.70, 0.78), Color(0.05, 0.75, 0.42), 500],
	["Gold", Color(0.72, 0.42, 0.08), Color(0.06, 0.06, 0.08), 1500],
]


static func lackwerte(nr: Variant) -> Dictionary:
	var l: Array = LACKE[clampi(int(nr), 0, LACKE.size() - 1)]
	return {"haupt": Vector3(l[1].r, l[1].g, l[1].b), "zier": Vector3(l[2].r, l[2].g, l[2].b)}


## Schiff des Spielers mit Ausbau. Liefert die Werte, mit denen der Flug rechnet.
static func werte(id: String) -> Dictionary:
	var w: Dictionary = (DATEN[id] as Dictionary).duplicate()
	var s := Spielstand.schiff(id)
	for a: String in AUSBAU:
		w[a] = w[a] * (1.0 + AUSBAU[a][1] * int(s["ausbau"].get(a, 0)))
	w["lack"] = s["lack"]
	w["id"] = id
	return w

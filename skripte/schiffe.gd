class_name Schiffe
## Alle Schiffe und Lackierungen. Jedes ist von Anfang an da.
##
## Grundwerte sind Faktoren, 1.0 entspricht dem Pionier. laser ist der Schaden je Schuss, welle die Weite der Impulswelle.

const LISTE: Array[String] = ["pionier", "albatros", "libelle", "bueffel", "falke", "renndrohne"]

const DATEN := {
	"pionier": {"name": "Pionier", "art": "Allrounder", "netz": "schiff",
		"text": "Zuverlässiger Raumgleiter der Akademie. Kann alles ein bisschen und verzeiht Fehler.",
		"tempo": 1.0, "wendig": 1.0, "schild": 1.0, "laser": 1.0, "boost": 1.0,
		"rohr": Vector3(2.15, -0.33, -1.2), "flammen": [Vector3(1.18, -0.02, 2.95)], "flamme": 1.0, "glut": Color(0.30, 0.62, 1.0)},
	"albatros": {"name": "Albatros", "art": "Langstreckenkreuzer", "netz": "albatros",
		"text": "Echte Raumfahrttechnik mit Kugeltanks und Sonnensegeln. Sein Boost hält fast doppelt so lange.",
		"tempo": 0.95, "wendig": 0.92, "schild": 1.15, "laser": 1.0, "boost": 1.8,
		"rohr": Vector3(1.05, -0.62, -2.6), "flammen": [Vector3(0, 0.05, 3.1)], "flamme": 1.5, "glut": Color(0.45, 0.65, 1.0)},
	"libelle": {"name": "Libelle", "art": "Forschungsschiff", "netz": "libelle",
		"text": "Das wendigste Schiff der Flotte, mit freier Sicht nach allen Seiten. Der Schild ist dünn.",
		"tempo": 1.05, "wendig": 1.32, "schild": 0.80, "laser": 0.9, "boost": 1.1,
		"rohr": Vector3(0.55, -0.52, -2.4), "flammen": [Vector3(0.62, -0.42, 2.1)], "flamme": 0.75, "glut": Color(0.30, 1.0, 0.85)},
	"bueffel": {"name": "Büffel", "art": "Schwerer Frachter", "netz": "bueffel",
		"text": "Dicke Haut und ein Bergbaulaser, der Brocken spaltet. Dafür träge in der Kurve.",
		"tempo": 0.88, "wendig": 0.80, "schild": 1.7, "laser": 1.7, "boost": 0.9,
		"rohr": Vector3(1.35, -0.72, -2.9), "flammen": [Vector3(1.05, -0.40, 3.2), Vector3(1.05, 0.50, 3.2)], "flamme": 0.85, "glut": Color(1.0, 0.55, 0.20)},
	"falke": {"name": "Falke", "art": "Jäger", "netz": "falke",
		"text": "Das schnellste Schiff im Sonnensystem. Für Piloten, die ihre Kurven kennen.",
		"tempo": 1.28, "wendig": 1.12, "schild": 0.85, "laser": 1.3, "boost": 1.2,
		"rohr": Vector3(3.6, -0.10, -1.9), "flammen": [Vector3(0.98, -0.02, 3.05)], "flamme": 1.0, "glut": Color(0.60, 0.42, 1.0)},
	"renndrohne": {"name": "Kolibri", "art": "Racedrohne", "netz": "renndrohne",
		"text": "Eine Renndrohne mit vier Rotoren. Winzig, wendig und sehr schnell. In echt bräuchte sie Luft, im Weltall fliegt sie nur hier im Spiel.",
		"tempo": 1.30, "wendig": 1.55, "schild": 0.70, "laser": 0.9, "boost": 1.0,
		"rohr": Vector3(0.34, -0.10, -1.5), "flammen": [], "flamme": 1.0, "glut": Color(1.0, 0.35, 0.10), "ton": "drohne"},
}

## Werte, die der Hangar als Balken zeigt: [Name, leerer Balken, voller Balken]
const BALKEN := {"tempo": ["Tempo", 0.6, 1.35], "wendig": ["Wendigkeit", 0.5, 1.6], "schild": ["Schild", 0.3, 1.75], "laser": ["Laser", 0.5, 1.75]}
## Mitten der Rotoren der Racedrohne und ihr Halbmesser, wie in werkzeuge/netze_erzeugen.py
const ROTOREN: Array[Vector3] = [Vector3(1.75, 0.50, -1.55), Vector3(-1.75, 0.50, -1.55), Vector3(1.75, 0.50, 1.55), Vector3(-1.75, 0.50, 1.55)]
const ROTOR_WEIT := 1.30

## Lack: [Name, Hauptfarbe, Zierfarbe]
const LACKE := [
	["Akademie", Color(0.66, 0.69, 0.74), Color(0.90, 0.30, 0.04)],
	["Tiefsee", Color(0.05, 0.16, 0.34), Color(0.10, 0.72, 0.85)],
	["Rubin", Color(0.46, 0.03, 0.04), Color(0.92, 0.80, 0.55)],
	["Urwald", Color(0.07, 0.22, 0.11), Color(0.85, 0.72, 0.08)],
	["Nachtflug", Color(0.045, 0.05, 0.065), Color(0.70, 0.08, 0.60)],
	["Polarlicht", Color(0.62, 0.70, 0.78), Color(0.05, 0.75, 0.42)],
	["Gold", Color(0.72, 0.42, 0.08), Color(0.06, 0.06, 0.08)],
]


static func lackwerte(nr: Variant) -> Dictionary:
	var l: Array = LACKE[clampi(int(nr), 0, LACKE.size() - 1)]
	return {"haupt": Vector3(l[1].r, l[1].g, l[1].b), "zier": Vector3(l[2].r, l[2].g, l[2].b)}


## Die Werte, mit denen der Flug rechnet.
static func werte(id: String) -> Dictionary:
	var w: Dictionary = (DATEN[id] as Dictionary).duplicate()
	w["lack"] = Spielstand.lack(id)
	w["id"] = id
	return w


## Setzt der Racedrohne ihre vier Rotoren auf. Andere Schiffe haben keine.
static func rotoren(id: String, rumpf: Node3D) -> Array[MeshInstance3D]:
	var l: Array[MeshInstance3D] = []
	if id != "renndrohne":
		return l
	var m := Himmel.material("rotor")
	for i in ROTOREN.size():
		var r := MeshInstance3D.new()
		r.mesh = QuadMesh.new()
		r.material_override = m
		# Die Scheibe liegt flach. Schraeg gegenueberliegende Rotoren drehen gleich herum.
		r.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3.ONE * ROTOR_WEIT * 2.0) * Basis.from_scale(Vector3(1.0 if i in [0, 3] else -1.0, 1, 1)), ROTOREN[i])
		rumpf.add_child(r)
		l.append(r)
	return l

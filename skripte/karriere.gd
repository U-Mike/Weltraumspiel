class_name Karriere
## Alle Orte der Karrierekarte: Reihenfolge, Texte und wie eine Mission gestartet wird.
##
## karte: wie der Planet auf der Karte aussieht [Bild, Radius, Farbe des Luftsaums, Drehung].
## nach: diese Mission muss vorher geschafft sein. bald: kommt erst mit einem spaeteren Update.

## Von der Sonne nach aussen, so steht es auch auf der Karte.
const LISTE: Array[String] = ["merkur", "venus", "orbit", "mond", "mars", "guertel", "jupiter", "saturn", "enceladus", "uranus", "neptun", "pluto"]
## In dieser Reihenfolge schaltet sich die Karriere frei.
const FOLGE: Array[String] = ["orbit", "mond", "mars", "guertel", "jupiter", "saturn"]

const DATEN := {
	"merkur": {"ort": "Merkur", "titel": "Im Schatten der Sonne", "bald": true, "karte": ["merkur", 2.0, Color.BLACK, 60.0]},
	"venus": {"ort": "Venus", "titel": "Über den gelben Wolken", "bald": true, "karte": ["venus", 3.0, Color(1.0, 0.85, 0.55), 0.0]},
	"orbit": {"ort": "Erde", "titel": "Flugschule im Orbit", "himmel": "erde", "musik": "orbit", "karte": ["karte_erde", 3.2, Color(0.35, 0.60, 1.0), 0.0],
		"text": "Eine Übungsrunde zum Warmfliegen: Aus der Station hinaus und durch 18 Ringe rund um die Erde. Hier kannst du jedes Schiff in Ruhe ausprobieren."},
	"mond": {"ort": "Mond", "titel": "Stille Signale", "himmel": "mond", "musik": "mond", "karte": ["mond", 1.4, Color.BLACK, 170.0],
		"text": "Ein Mondbeben hat fünf Messstationen verstummen lassen. Fliege tief durch Krater und Täler, wecke die Stationen und fange eine ausgerissene Drohne ein. Zwei Dinge stehen auf keiner Karte."},
	"mars": {"ort": "Mars", "titel": "Im Tal der Mariner", "himmel": "mars", "musik": "mars", "karte": ["mars", 2.4, Color(0.75, 0.45, 0.30), 0.0], "nach": "mond",
		"text": "Hinein in den größten Canyon des Sonnensystems. Miss den Wind in den Staubteufeln, weich dem Steinschlag aus und entkomm dem Sturm, der hinter dir aufzieht. Halte Ausschau nach einem alten Bekannten."},
	"guertel": {"ort": "Asteroidengürtel", "titel": "Schild für Ceres", "himmel": "guertel", "musik": "saturn", "karte": ["merkur", 0.9, Color.BLACK, 0.0], "nach": "mars",
		"text": "Die Bergbaustation Ceres zieht um, mitten durch den Gürtel. Schieß alles ab, was ihr zu nahe kommt. Und dann ist da noch ein Brocken, für den kein Laser reicht."},
	"jupiter": {"ort": "Jupiter", "titel": "Tauchgang im Riesen", "himmel": "jupiter", "musik": "jupiter", "karte": ["jupiter", 7.5, Color(0.55, 0.42, 0.32), 25.0], "nach": "guertel",
		"text": "Eine Sonde ist in den Wolken des größten Planeten verschollen. Vorbei am Vulkanmond Io, hinab ins Wolkenmeer: Folge den Funksignalen, meide die Blitze und bring sie zurück ans Licht."},
	"saturn": {"ort": "Saturn", "titel": "Eis der Ringe", "himmel": "saturn", "musik": "saturn", "karte": ["karte_saturn", 6.2, Color(0.30, 0.26, 0.18), 0.0], "nach": "jupiter",
		"text": "Tauche in die Ringe ab und birg acht Eisproben für die Station Huygens. Flieg durch die Lücke des kleinen Monds Daphnis. Und halte die Augen offen: Zwei Dinge stehen auf keiner Karte."},
	"enceladus": {"ort": "Enceladus", "titel": "Fontänen aus Eis", "bald": true, "karte": ["enceladus", 1.2, Color.BLACK, 0.0]},
	"uranus": {"ort": "Uranus", "titel": "Der gekippte Planet", "bald": true, "karte": ["uranus", 4.4, Color(0.5, 0.85, 0.95), 0.0]},
	"neptun": {"ort": "Neptun", "titel": "Sturm am Rand", "bald": true, "karte": ["neptun", 4.3, Color(0.35, 0.55, 1.0), 0.0]},
	"pluto": {"ort": "Pluto", "titel": "Das ferne Herz", "bald": true, "karte": ["pluto", 1.3, Color(0.25, 0.42, 0.75), -8.0]},
}


static func neu(id: String, keim: int, stand: Dictionary) -> Flugwelt:
	match id:
		"mond": return Mondflug.new(keim, stand)
		"mars": return Marsflug.new(keim, stand)
		"guertel": return Guertelflug.new(keim, stand)
		"jupiter": return Jupiterflug.new(keim, stand)
		"saturn": return Saturnflug.new(keim, stand)
	return Orbitflug.new(keim)


static func abschnitte(id: String) -> Array[String]:
	return {"mond": Mondflug.ABSCHNITTE, "mars": Marsflug.ABSCHNITTE, "guertel": Guertelflug.ABSCHNITTE, "jupiter": Jupiterflug.ABSCHNITTE, "saturn": Saturnflug.ABSCHNITTE}.get(id, [] as Array[String])


static func geschafft(id: String) -> bool:
	return not Spielstand.mission(id).is_empty()


## Offen ist, was keinen Vorgaenger hat, dessen Vorgaenger geschafft ist oder was schon einmal geflogen wurde.
static func offen(id: String) -> bool:
	var d: Dictionary = DATEN[id]
	if d.get("bald", false):
		return false
	return not d.has("nach") or geschafft(d["nach"]) or geschafft(id) or not Spielstand.zwischenstand(id).is_empty()


## Wohin die Karte beim Oeffnen zeigt: auf die erste offene Mission, die noch fehlt.
static func naechste() -> String:
	for id in FOLGE:
		if id != "orbit" and offen(id) and not geschafft(id):
			return id
	return FOLGE[-1]


## Was diese Mission freischaltet, fuer die Ergebnistafel.
static func nachfolger(id: String) -> String:
	for n in FOLGE:
		if DATEN[n].get("nach", "") == id:
			return n
	return ""

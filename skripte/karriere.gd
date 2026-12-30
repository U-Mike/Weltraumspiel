class_name Karriere
## Alle Orte der Karrierekarte: Reihenfolge, Texte und wie eine Mission gestartet wird.
##
## karte: wie der Planet auf der Karte aussieht [Bild, Radius, Farbe des Luftsaums, Drehung].
## nach: diese Missionen muessen vorher geschafft sein. bald: kommt erst mit einem spaeteren Update.

## Von der Sonne nach aussen, so steht es auch auf der Karte.
const LISTE: Array[String] = ["merkur", "venus", "orbit", "mond", "mars", "guertel", "jupiter", "saturn", "enceladus", "uranus", "neptun", "pluto"]
## In dieser Reihenfolge schaltet sich die Karriere frei.
const FOLGE: Array[String] = ["orbit", "mond", "venus", "merkur", "mars", "guertel", "jupiter", "saturn", "enceladus", "uranus", "neptun", "pluto"]

const DATEN := {
	"merkur": {"ort": "Merkur", "titel": "Im Schatten der Sonne", "himmel": "merkur", "musik": "glut", "karte": ["merkur", 2.0, Color.BLACK, 60.0], "nach": ["venus"],
		"text": "So nah war noch keiner an der Sonne. Lies vier Messsonden in der glühenden Ebene aus. Und wenn der Alarm kommt, dann rette dich in den Schatten der großen Klippe, bevor die Eruption dich trifft."},
	"venus": {"ort": "Venus", "titel": "Über den gelben Wolken", "himmel": "venus", "musik": "glut", "karte": ["venus", 3.0, Color(1.0, 0.85, 0.55), 0.0], "nach": ["mond"],
		"text": "Hoch über den gelben Wolken schwebt die Stadt Aphrodite. Ihr geht das Helium aus, sie sinkt! Bring ihr neue Tanks. Danach geht es hinab unter die Wolken, zu Lava und Vulkanen."},
	"orbit": {"ort": "Erde", "titel": "Flugschule im Orbit", "himmel": "erde", "musik": "orbit", "karte": ["karte_erde", 3.2, Color(0.35, 0.60, 1.0), 0.0],
		"text": "Eine Übungsrunde zum Warmfliegen: Aus der Station hinaus und durch 18 Ringe rund um die Erde. Hier kannst du jedes Schiff in Ruhe ausprobieren."},
	"mond": {"ort": "Mond", "titel": "Stille Signale", "himmel": "mond", "musik": "mond", "karte": ["mond", 1.4, Color.BLACK, 170.0],
		"text": "Ein Mondbeben hat fünf Messstationen verstummen lassen. Fliege tief durch Krater und Täler, wecke die Stationen und fange eine ausgerissene Drohne ein. Zwei Dinge stehen auf keiner Karte."},
	"mars": {"ort": "Mars", "titel": "Im Tal der Mariner", "himmel": "mars", "musik": "mars", "karte": ["mars", 2.4, Color(0.75, 0.45, 0.30), 0.0], "nach": ["mond"],
		"text": "Hinein in den größten Canyon des Sonnensystems. Miss den Wind in den Staubteufeln, weich dem Steinschlag aus und entkomm dem Sturm, der hinter dir aufzieht."},
	"guertel": {"ort": "Asteroidengürtel", "titel": "Schild für Ceres", "himmel": "guertel", "musik": "saturn", "karte": ["merkur", 0.9, Color.BLACK, 0.0], "nach": ["mars"],
		"text": "Die Bergbaustation Ceres zieht um, mitten durch den Gürtel. Schieß alles ab, was ihr zu nahe kommt. Und dann ist da noch ein Brocken, für den kein Laser reicht."},
	"jupiter": {"ort": "Jupiter", "titel": "Tauchgang im Riesen", "himmel": "jupiter", "musik": "jupiter", "karte": ["jupiter", 7.5, Color(0.55, 0.42, 0.32), 25.0], "nach": ["guertel"],
		"text": "Eine Sonde ist in den Wolken des größten Planeten verschollen. Vorbei am Vulkanmond Io, hinab ins Wolkenmeer: Folge den Funksignalen, meide die Blitze und bring sie zurück ans Licht."},
	"saturn": {"ort": "Saturn", "titel": "Eis der Ringe", "himmel": "saturn", "musik": "saturn", "karte": ["karte_saturn", 6.2, Color(0.30, 0.26, 0.18), 0.0], "nach": ["jupiter"],
		"text": "Tauche in die Ringe ab und birg acht Eisproben für die Station Huygens. Flieg durch die Lücke des kleinen Monds Daphnis. Und halte die Augen offen: Zwei Dinge stehen auf keiner Karte."},
	"enceladus": {"ort": "Enceladus", "titel": "Fontänen aus Eis", "himmel": "saturn", "musik": "eis", "karte": ["enceladus", 1.2, Color.BLACK, 0.0], "nach": ["saturn"],
		"text": "Aus den Spalten des kleinen Eismonds schießen Fontänen ins All. Flieg mitten hindurch, tauche in einen Tunnel unter das Eis und sei schneller als das Wasser, das hinter dir aufsteigt."},
	"uranus": {"ort": "Uranus", "titel": "Der gekippte Planet", "himmel": "uranus", "musik": "eis", "karte": ["uranus", 4.4, Color(0.5, 0.85, 0.95), 0.0], "nach": ["enceladus"],
		"text": "Der Uranus liegt auf der Seite, und seit einem Magnetsturm schweigt sein Funknetz. Trag einen Energiefunken von Relais zu Relais, bevor er erlischt, und finde im Polarlicht das richtige Tor."},
	"neptun": {"ort": "Neptun", "titel": "Sturm am Rand", "himmel": "neptun", "musik": "neptun", "karte": ["neptun", 4.3, Color(0.35, 0.55, 1.0), 0.0], "nach": ["uranus"],
		"text": "Der stürmischste Ort des Sonnensystems. Sammle Diamanten, die vom Himmel regnen, reite auf einem Sturm, größer als die Erde, und hole die Wetterstation aus seinem Auge."},
	"pluto": {"ort": "Pluto", "titel": "Das ferne Herz", "himmel": "pluto", "musik": "pluto", "karte": ["pluto", 1.3, Color(0.25, 0.42, 0.75), -8.0], "nach": ["neptun", "merkur"],
		"text": "Die letzte Reise. Stelle sechs Leuchtfeuer auf das Herz des Pluto, damit nie wieder jemand hier draußen verloren geht. Doch aus der Dunkelheit kommt ein Komet."},
}


static func neu(id: String, keim: int, stand: Dictionary) -> Flugwelt:
	match id:
		"frei": return Erkundung.new(keim, stand)
		"mond": return Mondflug.new(keim, stand)
		"mars": return Marsflug.new(keim, stand)
		"guertel": return Guertelflug.new(keim, stand)
		"jupiter": return Jupiterflug.new(keim, stand)
		"saturn": return Saturnflug.new(keim, stand)
		"merkur": return Merkurflug.new(keim, stand)
		"venus": return Venusflug.new(keim, stand)
		"enceladus": return Enceladusflug.new(keim, stand)
		"uranus": return Uranusflug.new(keim, stand)
		"neptun": return Neptunflug.new(keim, stand)
		"pluto": return Plutoflug.new(keim, stand)
	return Orbitflug.new(keim)


static func abschnitte(id: String) -> Array[String]:
	return {"mond": Mondflug.ABSCHNITTE, "mars": Marsflug.ABSCHNITTE, "guertel": Guertelflug.ABSCHNITTE, "jupiter": Jupiterflug.ABSCHNITTE, "saturn": Saturnflug.ABSCHNITTE,
		"merkur": Merkurflug.ABSCHNITTE, "venus": Venusflug.ABSCHNITTE, "enceladus": Enceladusflug.ABSCHNITTE, "uranus": Uranusflug.ABSCHNITTE, "neptun": Neptunflug.ABSCHNITTE, "pluto": Plutoflug.ABSCHNITTE}.get(id, [] as Array[String])


static func geschafft(id: String) -> bool:
	return not Spielstand.mission(id).is_empty()


## Offen ist, was keinen Vorgaenger hat, dessen Vorgaenger geschafft ist oder was schon einmal geflogen wurde.
static func offen(id: String) -> bool:
	var d: Dictionary = DATEN[id]
	if d.get("bald", false):
		return false
	return fehlt(id).is_empty() or geschafft(id) or not Spielstand.zwischenstand(id).is_empty()


## Orte, deren Mission noch zu schaffen ist, bevor es hier losgeht.
static func fehlt(id: String) -> PackedStringArray:
	var orte := PackedStringArray()
	for v: String in DATEN[id].get("nach", []):
		if not geschafft(v):
			orte.append(DATEN[v]["ort"])
	return orte


## Wohin die Karte beim Oeffnen zeigt: auf die erste offene Mission, die noch fehlt.
static func naechste() -> String:
	for id in FOLGE:
		if id != "orbit" and offen(id) and not geschafft(id):
			return id
	return FOLGE[-1]


## Was diese Mission gerade freigeschaltet hat, fuer die Ergebnistafel.
static func nachfolger(id: String) -> Array[String]:
	var liste: Array[String] = []
	for n in FOLGE:
		if id in DATEN[n].get("nach", []) and offen(n):
			liste.append(n)
	return liste

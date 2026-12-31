extends Seite
## Quellen und Lizenzen, Kurzfassung von CREDITS.md.


func start() -> void:
	heim = "menue"
	kopf("Quellen und Lizenzen", "Zurück: Hauptmenü")
	var z := [
		["Erde, Wolken, Nacht", "NASA Earth Observatory, Blue Marble (R. Stöckli), Black Marble 2012 (mit NOAA)"],
		["Mond", "NASA Scientific Visualization Studio, CGI Moon Kit (LRO)"],
		["Sterne, Milchstraße", "NASA/Goddard SVS (Gaia DR2: ESA/Gaia/DPAC).  Von außen: NASA/JPL-Caltech/R. Hurt (SSC)"],
		["Merkur", "MESSENGER: NASA/JHUAPL/Carnegie Institution of Washington"],
		["Venus, Mars", "Mariner 10: NASA/JPL-Caltech.  Viking: NASA/JPL-Caltech/USGS"],
		["Jupiter, Saturn, Ringe", "Cassini: NASA/JPL/Space Science Institute"],
		["Io, Europa, Ganymed", "Galileo: NASA/JPL/University of Arizona, NASA/JPL-Caltech/SETI Institute, NASA/JPL"],
		["Enceladus", "Cassini: NASA/JPL-Caltech/Space Science Institute"],
		["Uranus, Neptun", "Voyager 2: NASA Scientific Visualization Studio"],
		["Pluto", "New Horizons: NASA/JHUAPL/SwRI"],
		["Andere Sterne", "HYG-Datenbank v4.1, D. Nash, CC BY-SA 4.0.  Open Exoplanet Catalogue, MIT"],
		["Nebel (Hubble)", "NASA, ESA, Hubble Heritage, Robberto, Hester, Loll, O'Dell, Meixner, McCullough"],
		["Nebel (Webb)", "NASA, ESA, CSA, STScI; Bild: J. DePasquale, A. Koekemoer, A. Pagan"],
		["Technik, Schrift", "Godot Engine, MIT-Lizenz, © Godot-Mitwirkende.  Open Sans, SIL Open Font License"],
		["Schiffe, Musik, Klänge", "eigenes Werk, aus Formeln erzeugt.  Cockpits: gerechnet mit Blender"],
	]
	for i in z.size():
		text(z[i][0], Vector2(RAND, 152 + i * 48), 33, BLASS, 460)
		text(z[i][1], Vector2(RAND + 470, 154 + i * 48), 30, TEXT, 1290)
	text("Die NASA unterstützt oder empfiehlt dieses Spiel nicht. Vollständige Liste: CREDITS.md im Projekt auf GitHub.", Vector2(RAND, 885), 30, BLASS)

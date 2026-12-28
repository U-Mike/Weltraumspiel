extends Seite
## Quellen und Lizenzen, Kurzfassung von CREDITS.md.


func start() -> void:
	heim = "menue"
	kopf("Quellen und Lizenzen", "Zurück: Hauptmenü")
	var z := [
		["Erde", "NASA Earth Observatory, Blue Marble Next Generation (R. Stöckli)"],
		["Wolken", "NASA Blue Marble (NASA Goddard Space Flight Center, Reto Stöckli)"],
		["Nachtlichter", "NASA Black Marble 2012 (NASA Earth Observatory / NOAA NGDC)"],
		["Mond", "NASA CGI Moon Kit (NASA Scientific Visualization Studio, LRO)"],
		["Sterne, Milchstraße", "NASA/Goddard SVS, Deep Star Maps 2020. Gaia DR2: ESA/Gaia/DPAC"],
		["Saturn, Ringe", "Cassini, PIA06193 und PIA11142: NASA/JPL/Space Science Institute"],
		["Enceladus", "Cassini: NASA/JPL-Caltech/Space Science Institute"],
		["Technik", "Godot Engine, MIT-Lizenz, © Godot-Mitwirkende"],
		["Schrift", "Open Sans, SIL Open Font License"],
		["Schiff, Station, Felsen", "eigenes Werk, aus Formeln erzeugt"],
		["Musik und Klänge", "eigenes Werk, aus Formeln erzeugt"],
	]
	for i in z.size():
		text(z[i][0], Vector2(RAND, 165 + i * 64), 36, BLASS, 460)
		text(z[i][1], Vector2(RAND + 470, 165 + i * 64), 34, TEXT, 1260)
	text("Die NASA unterstützt oder empfiehlt dieses Spiel nicht. Vollständige Liste: CREDITS.md im Projekt auf GitHub.", Vector2(RAND, 885), 30, BLASS)

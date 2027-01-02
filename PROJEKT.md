# Projektstand Weltraumspiel

Für neue Sitzungen: zuerst diese Datei lesen. Mit dem Nutzer Deutsch sprechen und einfach erklären (kein Programmierer).
**Der Nutzer kann keine Fotos machen.** Ergebnisse kommen als Text: Menüpunkt 9 der App zeigt eine Adresse im WLAN,
dort lässt sich der Bericht kopieren (`seiten/teilen.gd`, `skripte/bericht.gd`). Nie um Fotos bitten.
Nach jeder Phase: testbare APK, kurze Testanleitung, dann auf Rückmeldung warten.

## Stand

| Phase | Inhalt | Stand |
|---|---|---|
| 1 | Diagnose-App | fertig, Bericht vom Gerät liegt vor (28.12.2026) |
| 2 | Flugprototyp: Schiff, Erde und Mond, Asteroiden, 3D, Tasten | fertig. Nutzer am 28.12.2026: läuft flüssig, Fliegen macht Spaß, Lenkung gut, 3D-Tiefe angenehm, Neige-Anzeige stimmt |
| 3 | Eine fertige Saturn-Mission | fertig, vom Nutzer abgenommen (29.12.2026: „Mission passt“) |
| 4.1 | Karriere-Karte, Hangar (seit 0.1.55 sechs Schiffe, alle frei, kein Ausbau, keine Punkte), Missionen Mond, Mars, Asteroidengürtel, Jupiter | gebaut, wartet auf den Test des Nutzers |
| 4.2 | Missionen Merkur, Venus, Enceladus, Uranus, Neptun, Pluto | gebaut, wartet auf den Test des Nutzers |
| 5.1 | **Freier Flug zwischen den Planeten. Laut Nutzer (30.12.2026) soll das die Hauptnutzung des Spiels sein** | gebaut, wartet auf den Test des Nutzers |
| 5.2 | Rennen, Erfolge (die tägliche Herausforderung will der Nutzer **nicht**) | offen |
| 6 | Kopfbewegung der Brille („Umsehen“) | gebaut mit 0.1.55, am Gerät bestätigt. Ausfall nach einem Warp, neuer Leser mit 0.1.60, am Gerät bestätigt |
| 7 | Feinschliff, Leistung, Fehler | offen |

## Gerät (aus dem Diagnosebericht des Nutzers)

- Meldet sich als Homatics „XR Theater G“ (SEI Robotics), Android 12, API 31. Vom Nutzer RayNeo Pocket TV genannt.
- Amlogic S905Y4, 4x Cortex-A35 mit 2 GHz, **nur 32 Bit** (armeabi-v7a), 3 GB RAM, Mali-G31, OpenGL ES 3.2, ASTC, Multiview.
- App-Bild immer 1920x1080, auch im 3D-Betrieb der Brille. Auf 3D muss also im Menü umgeschaltet werden.
- Viture Pro 2 wird per USB gesehen (Hersteller 0x35CA, Produkt 0x1301), USB-Host vorhanden.
- Tasten: Steuerkreuz 19 bis 22, OK 23, Zurück 4. Es kam höchstens **eine Taste gleichzeitig** an, kein schräges Lenken.
- Sensoren: `lsm6dsr` Beschleunigung und Drehrate, nur als „uncalibrated“ (Typ 35 und 16). **Beide liefern Daten** (Bericht 0.1.18),
  Neigen ist für Phase 6 also möglich. Hoch/runter und Kippen kommt aus der Schwerkraft, links/rechts aus der Drehrate
  (`skripte/neigung.gd`). Alle Richtungen hat der Nutzer am Gerät bestätigt (0.1.19). Air-Mouse: Zeiger `uinput-gsensor`.
- Bildrate der alten Testszene in 3D: 2x960x540 51, 2x1280x720 42, 2x1920x1080 30 Bilder/s. Kantenglättung 2x kostete nichts.
  Rund 15 ms je Bild fielen unabhängig von der Auflösung an (viele Dreiecke, zwei Vollbild-Durchgänge).

## Technik

- Godot 4.8, Compatibility-Renderer (OpenGL ES 3), GDScript.
- `skripte/stereo.gd`: zwei parallele Kameras mit verschobenem Frustum. Jedes Auge wird immer 16:9 gerendert und erst von
  `shader/ausgabe.gdshader` in seine Bildhälfte eingepasst, zusammen mit der Oberfläche in einem Durchgang.
  Tiefe wird als Parallaxe der Ferne in Anteilen der Bildbreite eingestellt (höchstens 2 %, Standard 0,8 %).
- `skripte/eingabe.gd`: sechs Aktionen (hoch, runter, links, rechts, ok, zurueck), OK kurz/lang ab 0,35 s.
  Auf Android kommen die Tasten aus dem eigenen Modul, am PC von der Tastatur.
- `android_modul/`: Java-Modul „Geraet“ (Gerätedaten, rohe Tasten, Sensoren, USB, Bildschirme). `werkzeuge/android_vorbereiten.sh`
  setzt es in Godots Bauvorlage ein. Der Ordner `android/` entsteht dabei und gehört nicht ins Repository.
- `seiten/`: Bildschirmseiten. `hauptmenue`, `flug` (Anzeige, Pause, Ergebnis), `optionen`, `quellen`, Rest Diagnose.
- `skripte/flug/flugwelt.gd`: Schiff, Kamera, Laser. Läuft nur über `schritt(delta)`, Pause heißt: nicht rufen.
  `felder.gd` Asteroiden, Bruchstücke, Kristalle; `strecke.gd` Ringe; `effekte.gd` Laser und Splitter; `himmel.gd` Ferne.
  `flugwelt.gd` ist nur das Grundgerüst, die Schauplätze sind `orbit.gd` und `saturn.gd` (überschreiben `_schauplatz`, `_ablauf` und weitere).
- **Saturn-Mission** (`skripte/flug/saturn.gd`): Abstieg durch Ringe, acht Eisproben, Slalom an Daphnis in der Keeler-Lücke, Eisriese mit
  sechs Schwachstellen und Zeitgrenze (`eisriese.gd`), Heimflug. Dazu zufällige Ereignisse und zwei versteckte Entdeckungen. Nach jedem
  Abschnitt wird gesichert (`stand()`), bei leerem Schild oder abgelaufener Zeit geht es ab dem letzten Abschnitt weiter.
- `skripte/spielstand.gd`: geschaffte Missionen, Entdeckungen, Zwischenstände, Schiff und Farbe. Alte Spielstände mit Guthaben und Medaillen werden beim Laden umgestellt. Mehrere Profile sind im Aufbau schon vorgesehen.
- Saturn: Licht und Ringschatten stecken fertig in `grafik/saturnlicht.jpg`, die Wolken ohne Licht in `grafik/saturn.jpg` (`werkzeuge/saturn_backen.py`). Ändert sich dort die Lage von
  Sonne oder Planet, müssen die Konstanten in `himmel.gd` mitgeändert werden. Die Ringebene liegt immer auf Höhe 0.
- `skripte/schaerfe.gd`: automatische Auflösung. `skripte/klang.gd`: Musik und Effekte.
- Licht: kein Godot-Licht, alles „unshaded“ mit eigener Rechnung in `shader/licht.gdshaderinc` (spart Leistung).
- Lenken: Achsen ohne Taste gleiten sanft zum nächsten Ring (Lenkhilfe), weil das Gerät nur eine Taste auf einmal meldet.

Erfahrungen mit Godot 4.8 Compatibility:
- MultiMesh mit `use_custom_data`, aber ohne `use_colors`: `COLOR` ist im Shader schwarz. Immer beide einschalten.
- `depth_draw_never` schiebt ein Material in den Durchsichtig-Durchgang. Der Himmel muss Tiefe schreiben, sonst verdeckt er Lichter.
- `VIEWPORT_SIZE` im Vertex-Shader nicht benutzen, die Sterne verschwanden damit.

Leistung am Gerät (Bericht 0.1.18, Flug in 3D nur 27 Bilder/s, selbst bei 2x640x360). Daraus gelernt:
- Der Umweg des Endbilds über Godots Zwischenbild kostet rund 10 ms. Darum jetzt „Schnelle Bildausgabe“ (`Stereo.direkt`).
  Dabei steht das Bild sonst kopf, das gleicht `shader/ausgabe.gdshader` aus.
- Rechnen je Bildpunkt ist teuer. Licht daher je Eckpunkt. Die Erdkarte `erde_orbit.webp` enthält die Tagseite mit Wolken, in der Deckkraft die Stadtlichter
  (`werkzeuge/erde_backen.py`).
- Shader rechnen mit Bildschirmwerten, nicht mit Lichtmengen (Godot Compatibility). Formeln aus den Python-Werkzeugen vorher mit `wie_am_schirm` umrechnen.
- Große Asteroiden sind einzelne Knoten, damit Godot alles außerhalb des Blicks weglässt. Leere Mengen werden ausgeblendet.
- Das Endbild besteht aus Streifen, die Oberfläche wird nur dort gemischt, wo sie etwas zeigt (`Stereo.ui_streifen`).
- Ein Wechsel der Auflösung ist als kurzer Hänger zu sehen. Darum misst der Flug vorab hinter schwarzem Bild und merkt sich
  die passende Stufe. Hänger über 45 ms stehen mit Zeitpunkt im Bericht.
- Am PC (Software-Grafik) sank die Zeit je Bild von 316 auf 114 ms, die Dreiecke je Auge von 87.500 auf 28.800.
- **Am Gerät gemessen (Bericht 0.1.19):** Flug in 3D 60 statt 27 Bilder/s. 2x960x540 schafft 60, 2x1280x720 nur 40.
  Dort kosten Himmel und Erde am meisten (mindestens 8 ms), das Schiff rund 6 ms, die schnelle Ausgabe spart 3 ms.

Weitere Idee: Multiview (beide Augen in einem Durchgang, über `XRInterfaceExtension`).

Grafik neu erzeugen: NASA-Karten laden (Adressen in CREDITS.md), `himmel_erzeugen.py QUELLE ROH`, `erde_backen.py ROH grafik/erde_orbit.webp`, `netze_erzeugen.py ROH`,
dann `godot --headless -s res://werkzeuge/netze_bauen.gd -- ROH`. Klänge: `toene_erzeugen.py toene`,
Musik der Missionen: `musik_erzeugen.py toene [NAME …]`. Saturn: `saturn_backen.py QUELLE ZIEL` (braucht scipy).

## Prüfen und bauen

- Am PC: `godot --headless --import`, dann `godot res://werkzeuge/pruefung.tscn -- ZIELORDNER TEIL`.
  TEIL: `grundlagen`, `runde`, `missionen`, `reisen`, `seiten` (diese fünf laufen vor jedem Bau gleichzeitig), `brille`, `pfeile:ORT,…`, `rechenzeit:ORT`, `texte`,
  oder (NAME = ein Ort aus `Karriere.LISTE` außer orbit): `mission:NAME` Autopilot in allen drei
  Schwierigkeiten samt Fortsetzen und Scheitern, `laie:NAME[:ABSCHNITT[:KEIM]]` ungeübter Spieler, `funde:NAME` Verstecke und Spielstand,
  `fotos:NAME[:blick][:ABSCHNITT]` Bilder, `flug` Fotos aus dem Erdorbit, `frei[:ORT,ORT]` freier Flug durch alle Orte, `freifotos:ORT,ORT[:blick]` Bilder davon. Mehrere Läufe dürfen gleichzeitig laufen, höchstens vier.
- Einzelbilder ohne Spielablauf: `godot res://werkzeuge/schau.tscn -- ZIELORDNER BEFEHL` (Aufruf steht in der Datei).
- GitHub Actions (`.github/workflows/apk.yml`) baut bei jedem Push, prüft die APK, bedient sie im Android-TV-Emulator
  (Android 11) und legt sie als Release ab. Version ist `0.1.<Baunummer>`, der Versionscode ist die Baunummer.
- Emulatorfotos ansehen: Im Protokoll des Emulator-Jobs steht zwischen `BILD-ANFANG` und `BILD-ENDE` eine Übersicht als
  Base64-JPEG. Die Bildraten dort sagen nichts über das echte Gerät (reine Software-Grafik).
- Signatur: Secret `SIGNATURSCHLUESSEL` (ein Base64-Block aus Passwort und P12-Datei, siehe `werkzeuge/schluessel_bereitlegen.sh`), Alias `weltraumspiel`. Der Nutzer hat
  eine Sicherungskopie. Fingerabdruck (SHA-256) des Zertifikats, beginnt mit `8C:F9:62:BF`. Ohne das Secret gibt es kein Release.
  Seit 28.12.2026 ist das Secret hinterlegt und geprüft. Releases kann nur der automatische Bau anlegen, nicht die Sitzung selbst.
- Der Nutzer installiert mit der App „Downloader“ über den festen Link
  `https://github.com/U-Mike/Weltraumspiel/releases/latest/download/Weltraumspiel.apk`. Diesen Link nach jeder Phase nennen.
- Ab 0.1.27 geht es auch in der App: Einstellungen → „Nach Update suchen“ (`seiten/update.gd`). Fragt nur auf Knopfdruck die
  GitHub-API nach dem neuesten Release, lädt `Weltraumspiel.apk` (Name nicht ändern), prüft Größe und SHA-256 und öffnet Androids
  Installationsdialog (`UpdateProvider`, Recht `REQUEST_INSTALL_PACKAGES`). In der Flugpause fehlt die Zeile absichtlich.
  Der Download läuft ohne eigenen Thread, sonst friert Abbrechen die App ein. Der Emulatortest spielt das mit einer veralteten APK durch.
  Android beendet das Spiel, sobald sich die Erlaubnis zum Installieren ändert. Das ist normal, die geladene Datei bleibt erhalten.
  Geprüft im Emulator (Android 11), **noch nicht am Gerät**.
- Der Paketname `de.weltraumspiel.pilot` und der Schlüssel dürfen sich nie ändern, sonst gehen Updates nicht mehr.

## Rückmeldung zu 0.1.21 (Gerät, 28.12.2026) und was daraus wurde

- Nutzer: „Es war nicht immer klar, was zu tun ist.“ Er flog 356 s und kam nicht über die Eisproben (Abschnitt 2) hinaus.
- Ursachen: Fliehende Proben trieben mit 25 m/s davon (Schiff: 40), keine Entfernungsangabe, und man konnte steil aus der Ringebene
  hinausfliegen. Ein simulierter ungeübter Spieler (`pruefung.tscn -- ORDNER laie:saturn`) hing in 0.1.21 immer an Probe 3 fest.
- Jetzt: ständiger Auftrag oben in der Mitte (`auftrag()`), grüne Raute am Ziel (`zielmarke()`), verpasste Proben tauchen wieder vor dem
  Schiff auf, Höhengrenze (`hoehe_max()`), und wer 2 s nichts drückt, wird sanft zum Ziel gedreht. Ringe weit hinter dem Schiff gelten als verfehlt.
- Leistung am Gerät mit 0.1.21: Saturn in 3D 2x640x360 60, 2x960x540 42, 2x1280x720 29 Bilder/s. Himmel und Saturn kosten bei 720p über 17 ms.
  Die Annahme, der Mehraufwand entstehe nur am PC, war falsch. Jetzt: Milchstraße nur, wo sie hell ist (`milchstrasse_bauen.gd`),
  Ringscheibe geteilt (`ringe.gdshaderinc`, nah mit Loch unter dem Schiff, fern ohne Körnung), Zwischenwerte mit halber Genauigkeit.
- Für Leistungsvergleiche am PC die Bilder unkomprimiert importieren (`compress/mode=0`), sonst zählt vor allem das Entpacken in Software.
  So gemessen sank der Anteil von Himmel und Saturn von 37 auf 21 ms je Bild, das ganze Bild von 80 auf 62 ms.

## Xbox-Controller (Wunsch des Nutzers vom 29.12.2026, „mit den Sticks in Mode 4“)

- Mode 4 wie bei Fernsteuerungen: links Gas und Rollen, rechts Nase und Drehen. Mode 1 bis 3 wählbar. Ziehen hebt die Nase (umkehrbar).
- Mit Sticks bleibt die Fluglage stehen (kein Aufrichten, einschaltbar). Mitte des Gas-Sticks = normales Tempo 40, voll 60, zurück 16.
- LT Boost, RT Laser, LB/Y Ansicht (RB ist in Missionen seit 0.1.61 frei), A wie OK, B und Menü Pause. Geht der Controller aus, hält das Spiel an.
- Die Fernbedienung gilt weiter. Wer zuletzt gelenkt hat (Sticks oder Steuerkreuz), steuert (`Eingabe.stick_lenkt`).
- Das Java-Modul liest die Achsen selbst (`sticksLesen`): bekannte Controller haben den rechten Stick auf Z/RZ, unbekannte auf RX/RY.
- Seite „Xbox-Controller“ in den Einstellungen zeigt Sticks und Knöpfe live. Name und Achsenbereiche stehen danach im Diagnosebericht.
- Der Emulatortest bildet einen Controller nach (`werkzeuge/controller_nachbilden.py`).
- **Am Gerät bestätigt (0.1.32, 29.12.2026):** Der Nutzer meldet: Controller wird erkannt, beide Sticks stimmen, Belegung ist Mode 4
  wie erwartet, die Sticks reagieren angenehm.
- Der Nutzer hat zurzeit kein WLAN am Gerät, der Diagnosebericht lässt sich dort nicht verschicken. Werte nur als kurzen Text erfragen.

## Phase 4: Aufbau

- `skripte/karriere.gd`: Liste aller Orte mit Titel, Text, Musik und Freischaltung („nach“). Neue Mission: dort eintragen, Klasse anlegen, `neu()` ergänzen.
- `skripte/flug/mission.gd` (`Missionsflug`) ist die Basis aller Missionen: Abschnitte, Sichern, Scheitern, Wertung, Verstecke, Ringkurse über
  Gelände, Heimflug zur Station, Steigflug. Darauf je Ort eine Datei, von `merkur.gd` bis `pluto.gd`.
- `skripte/flug/gelaende.gd`: Landschaft aus Höhenfeld (`netze/gelaende_*.res`), Kollision mit sanftem Wegdrehen. Licht und Schatten sind
  fest eingebacken (`werkzeuge/gelaende_backen.py ZIEL`, dann `gelaende_bauen.gd`). `sonne` in `himmel.gd` muss dazu passen.
- `himmel.gd`, Tabelle `ORTE`: Planet, Sonne, Dunst und Monde je Ort. Karten macht `werkzeuge/planeten_backen.py`, Vorschaubilder `karten_backen.py`.
- `skripte/schiffe.gd`: Werte, Preise, Ausbau und Lacke der fünf Schiffe. Käufe stehen im `Spielstand`.
- `seiten/karte.gd` und `seiten/hangar.gd`. Das Hauptmenü hat weiter acht Einträge, der Emulatortest zählt die Tastendrücke.
- Der Leistungstest misst zusätzlich im Mars-Canyon und in den Jupiter-Wolken. So übersetzt der Emulator auch deren Shader.
- Geprüft am PC: jede Mission in drei Schwierigkeiten mit Autopilot, jeder Abschnitt mit sechs ungeübten Testspielern, alle Verstecke,
  Kauf und Freischaltung, Fotos in 2D, 3D und Cockpit.
- 0.1.35 ist der erste Stand zum Testen für den Nutzer (29.12.2026), im Emulator bestanden. Danach nur geändert: Der Leistungstest deckt die
  ersten Bilder schwarz ab (noch nicht gebaut).
- Neue Bilder in `grafik/` immer mit `compress/mode=2` und `mipmaps/generate=true` importieren, sonst flimmern sie und kosten Bildrate.
- **Nicht geprüft:** Bildrate, Schwierigkeit und Klang der neuen Missionen am echten Gerät.

## Phase 4.2: die sechs neuen Missionen

- Reihenfolge der Freischaltung: Mond → Venus → Merkur und Mond → Mars → Gürtel → Jupiter → Saturn → Enceladus → Uranus → Neptun. Pluto braucht
  Neptun **und** Merkur. `nach` in `karriere.gd` ist darum eine Liste.
- Merkur: vier Messsonden, bei Eruptionen in den Schatten. Venus: Ballonstadt, Heliumtanks, unter den Wolken Lava und Proben.
  Enceladus: Fontänen, Eistunnel (`tunnel.gd`), Flucht vor dem Wasser. Uranus: Energiefunke zwischen Relais, Farbtore im Polarlicht.
  Neptun: Böen, Diamantregen, Ritt um den Sturm (`shader/sturm.gdshaderinc`), Auge des Sturms. Pluto: Lichter in Herzform, Komet, Trümmer, Finale.
- Gemeinsame Helfer stehen in `mission.gd`: Schauplatz im Dunkeln wechseln (`_wechseln`, `_zweites_gelaende`), Blitze, Hindrehen, Heimflug.
- `wunschort()` in `flugwelt.gd` sagt Autopilot und Testspieler, wohin sie fliegen sollen, falls das vom Ziel abweicht.
- Ein von einer Meldung unterbrochener Funkspruch läuft nur für die Restzeit weiter (vorher begann er immer wieder von vorn).
- Geprüft am PC: alle zwölf Missionen mit Autopilot in drei Schwierigkeiten samt Fortsetzen und Scheitern, alle Verstecke, jeder neue Abschnitt mit
  sechs ungeübten Testspielern, Fotos in 2D, 3D und Cockpit. Zeit je Bild am PC mit unkomprimierten Bildern: 66 bis 98 ms, Saturn 79, Mars 92.
- Mit komprimierten Bildern täuscht die Messung am PC: Der Eistunnel schien doppelt so teuer wie Saturn, in Wahrheit ist er günstiger.
- 0.1.37 ist der Stand zum Testen für den Nutzer (29.12.2026), im Emulator bestanden. Dort laufen Mond, Erdorbit und der Leistungstest
  (mit Eistunnel und Neptun-Sturm), nicht die ganzen neuen Missionen. Fragen dazu sind gestellt, Antwort steht aus.
- **Nicht geprüft:** Bildrate, Schwierigkeit und Klang am echten Gerät. Die Musik hat bisher niemand angehört.

## Bericht vom Gerät zu 0.1.37 (30.12.2026)

- Mond und Mars geschafft, beide in 2D mit 60 Bildern/s. 3D-Tiefe steht beim Nutzer auf 10 (höchster Wert).
- Leistungstest in 3D 2x1280x720: Saturn 39 (0.1.21: 29), Mars 43, Jupiter 45, Eistunnel 44, Neptun-Sturm 39, Erdorbit 60. Saturn 2x960x540: 51.
- Hänger von 50 bis 60 ms im Flug und rund 110 ms bei der Ergebnistafel. Vermutete Ursache: Sechs Schriftgrößen fehlten beim Vorzeichnen, jetzt
  stehen alle in `SCHRIFTEN` (`seiten/flug.gd`). Neue Größe im Flug → dort eintragen.
- Die automatische Schärfe pendelte (Mars 4543454545454). Jetzt wächst die Wartezeit nach jedem Fehlversuch: 12, 36, 108, 324 s.
- Im Eistunnel brauchte das Zeichnen 12,6 statt 5 ms Prozessorzeit, Ursache unklar. Entlastet durch Sichtweite (`Tunnel.SICHT`) und ein gemeinsames
  Material. Der Bericht trennt jetzt „Zeichnen“ und „Spiel“ (Skript) und zeigt den Stand der Karriere. Beim nächsten Bericht vergleichen.

## Phase 5.1: Freier Flug (Wünsche des Nutzers vom 30.12.2026)

- Von Planet zu Planet mit **Warpgeschwindigkeit auf Knopfdruck, „so wie die Enterprise in der Serie“**.
- Landen nur dort, wo es in Wirklichkeit möglich wäre (fester Boden). Dicht über Oberflächen und Wolken fliegen: ja.
- **Keine Aufgaben, reines Erkunden.**
- **Rückmeldung zu 0.1.39 (30.12.2026):** „Das Raumschiff ruckelt beim Übergang zwischen Weltraum und Boden.“ „Ich möchte im Weltraum die Planeten an
  ihren echten Positionen sehen. Sie sollen beschriftet sein, um sie zu finden. Wenn ich auf einen Planeten zufliege und dann Warp drücke, soll das echte
  Bild zum Warpbild werden. Je nach echter Entfernung soll der Warp länger oder kürzer dauern. Längstens jedoch 15 Sekunden.“
- **Wunsch vom 30.12.2026:** „Das Raumschiff soll in der Geschwindigkeit von 0 bis 100000 km/h geregelt werden können.“
- **Stand:** Die ersten beiden Wünsche kamen mit 0.1.44 (0.1.40 bis 0.1.43 scheiterten nur am Testablauf und wurden nie veröffentlicht).
- **Rückmeldung zu 0.1.44 (vom Gerät, mit Controller):** „Der Übergang passt so. Die neue Höchstgeschwindigkeit 1 Million km/h. Auch ohne Warp soll man Planeten
  erreichen können und die Entfernung wird langsam runter gezählt. Der Boost mit der linken Schultertaste soll stufenlos regelbar sein, je nachdem, wie stark ich
  diese Taste drücke. Bei maximalem Durchdrücken dieser Taste soll 10 Millionen km/h erreicht werden. Diese kleinen Teilchen, welche im Weltraum rumfliegen, bilden
  auf dem Bildschirm ein komisches Muster, wenn man schneller fliegt. Das sieht nicht gut aus. Die aktuelle Geschwindigkeit soll immer oben links angezeigt werden,
  auch wenn ich den Boost benutze. Und die aktuelle Entfernung zum jeweiligen Planeten, welcher anvisiert ist, soll kontinuierlich runter gezählt werden. Auch
  rückwärts fliegen soll möglich sein.“
- **Neuer Wunsch:** „wäre es möglich, die komplette Milchstraße zu bereisen?“ Vorgeschlagen in drei Schritten: 1. etwa 20 bis 30 bekannte Nachbarsterne, einige mit
  Planeten, 2. Sternkarte, Nebel und das Schwarze Loch, 3. die ganze Milchstraße mit erzeugten Sternen und Blick von außen. Antwort: „brich den bau ab und beginne gleich“.
  Der Bau 45 (0.1.45) wurde darum abgebrochen, seine Neuerungen kommen mit der nächsten Version. Erfundenes wird im Spiel als erfunden gekennzeichnet.
- **Schritt 1 der Milchstraße (0.1.47 vom 31.12.2026, vom Nutzer bestätigt):** die Sonne, 24 andere Sterne (4 bis 863 Lichtjahre), 5 Begleitsterne und
  26 Planeten. Auf den Planeten mit festem Boden kann man landen, auf Sternen nicht. Schritt 2 und 3 erst nach der Rückmeldung.
- **Rückmeldung zu 0.1.47:** „passt, aber während des Warp auch die Entfernung runter zählen. die entfernung kann sinnvoll gerundet werden. beginn mit schritt 2“.
  Schritt 1 ist damit abgenommen.
- **Schritt 2 der Milchstraße (0.1.48 vom 31.12.2026, vom Nutzer bestätigt):** Sternkarte, sechs Nebel (Orion, Ring, Krebs, Helix, Säulen der Schöpfung, Carina),
  das Schwarze Loch Sagittarius A* mit dem Stern S2, Entfernung zählt im Warp gerundet herunter.
- **Rückmeldung zu 0.1.48:** „passt, beginn mit schritt 3“. Schritt 3: die ganze Milchstraße mit erzeugten Sternen und Blick von außen.
- **Neuer Wunsch zur Steuerung (31.12.2026, wörtlich):** „und die fluggeschwindigkeit wird ja mit dem linken stick geregelt. sie soll je weiter ich den Stick nach vorn Schiebe
  schneller werden. In neutral Position soll die Geschwindigkeit null sein. Und wenn ich ihn zurückziehe soll das Raumschiff rückwärts fliegen maximale Fluggeschwindigkeit nach vorn
  zehn Lichtjahre pro Sekunde. Maximale Fluggeschwindigkeit nach hinten ein Lichtjahr pro Sekunde, je weiter ich den Stick in die jeweilige Richtung schiebe das so schneller soll das
  Raumschiff fliegen. Die aktuelle Fluggeschwindigkeit soll synchron oben links angezeigt werden natürlich gerundet mit der entsprechenden Anzeige ob Kilometer pro Sekunde oder
  Lichtjahre pro Sekunde. wähle ich ein neues Ziel aus mit okay soll sich der Bildschirm nicht vorher gerade drehen, sondern so wie das Raumschiff steht in Richtung des neuen Ziels mit
  Lichtgeschwindigkeit hinfliegen. Ist man am Ziel angekommen solche Geschwindigkeit automatisch bei null sein um nicht noch weiter auf das Ziel zuzuschicken. Es soll nicht automatisch
  in den Planeten eintauchen, um auf der Oberfläche zu fliegen, sondern erst bei einer Bestätigung mit okay soll das passieren. Das Menü soll sich auch erst öffnen beim Drücken der
  Menütaste vom Xbox Controller. Das ist die Taste mit den drei Strichen.“
- **Neuer Wunsch zur Ansicht (31.12.2026, wörtlich):** „auch das cockpit soll echt aussehen und eine 3. ansicht mit dem freien Blick ohne Raumschiff oder Cockpit“
- **Schritt 3 der Milchstraße, neue Steuerung, neue Cockpits und dritte Ansicht:** gebaut mit 0.1.49.
- **Rückmeldung zu 0.1.49 (wörtlich):** „im Cockpit sind die Linien manchmal stufenförmig gezeichnet. das Warpgeräusch welches bei ankunft am Ziel angespielt wird, kommt manchmal auch
  wenn ich normal an einem Planeten ankomme. das ist falsch. das menü zum Aussuchen was das nächste Ziel sein soll, muss schöner werden. eine art liste der ziele mit Bildern davon. beim
  draufgehen sollen Bilder und Informationen angezeigt werden. erst dann entscheidet man ob man dort hin will. im all sollen am rand des bildschirms kleine Pfeile zu den nächsten Planeten
  oder Zielen angezeigt werden um eine bessere orientierung zu haben.“
  Gebaut mit 0.1.51 (0.1.50 hatte vor Nebeln und Himmel noch Stufen am Cockpitrand: falsche Zeichenreihenfolge): glatte Linien im Cockpit (verkleinerte Zwischenstufen der Cockpitbilder, weiche Kanten auf den Bildschirmen), Ankunftston nur noch nach dem Warp,
  Zielliste mit Bildern und Angaben (`zielliste.gd`, `bildfeld.gd`, `zielbild.gd`; auch auf Sternkarte und Karte der Milchstraße), Pfeile am Bildrand zu den nächsten sechs Zielen
  (`randpfeile.gd`). Dabei gefunden und behoben: verwischte Streifen auf Venus, Neptun und Mars. Offen: echte Rundum-Karten für Mars und Ganymed gäbe es bei der NASA als
  Globus-Schnittbogen (PIA02992, PIA03781), dort sind aber Gitter und Namen aufgedruckt.
- **Rückmeldung zu 0.1.51 (wörtlich):** „ich brauche keine Cockpits mehr. Die Pfeile und die Beschriftung der nächstgelegenen Ziele am Rand des Bildschirms muss dezenter aussehen und soll mit
  der Y Taste des Xbox Controllers ein-und ausschaltbar sein. es soll kein Punkte System mehr geben. Alle Raumschiffe sollen zur Verfügung stehen. Zusätzlich soll es eine Racedrohne geben. die
  ganzen Hilfe Texte während des freien Fluges sollen verschwinden. generell alle Texte, welche angezeigt werden während des freien Fluges in kleinerer Schrift damit so viel wie möglich Weltall
  zu sehen ist. die Anzeige in Millionen Kilometer kann gerundet werden. räume die App ein bisschen auf und optimiere sie. Konnte man sich nun frei umsehen mithilfe der Brille?“
  Gebaut mit 0.1.55 (0.1.53 war fast gleich, hatte aber zwei Textüberlappungen in den Einstellungen):
  - Cockpits samt Bildern, Netzen, Shadern und Werkzeugen gelöscht. Keine Punkte, Medaillen, Credits und Ausbauten mehr. Das Ergebnis einer Mission nennt nur noch, was geschah.
  - Alle sechs Schiffe und alle Farben frei, neu die Racedrohne `renndrohne` („Kolibri“, erfunden, das steht im Hangar). Rotoren: `Schiffe.ROTOREN`, `shader/rotor.gdshader`, Klang `toene/drohne.ogg`.
  - Freier Flug: keine Hilfetexte, kein Bordcomputer. Eine kleine Zeile oben (`seiten/flug.gd`, `_bauen_klein`), Namen der Planeten in 0,72-facher Größe, Mio. km ohne Komma.
  - Pfeile klein und blass (`randpfeile.gd`), Y schaltet sie aus und ein, auch in den Einstellungen. Die Kamera dreht sie in jedem Bild mit, verteilt werden sie in jedem zweiten.
  - Hauptmenü mit sechs Einträgen. Update, Controller, Diagnose und Quellen stehen unter Einstellungen.
  - Umsehen mit der Brille: siehe Abschnitt VITURE.
- **Rückmeldung zum Umsehen (01.01.2027, wörtlich):** „Das umsehen mit der Brille funktioniert. Allerdings muss ich die Erlaubnis erteilen. Danach kann ich mich für kurze Zeit umsehen. Aber ich muss
  die Erlaubnis wieder neu erteilen. Das ein und Ausschalten dieser Funktion auf die X Taste legen. Mit der B Taste wird momentan die Ansicht vertikal zurückgesetzt, dies soll auch horizontal geschehen.
  D.h. ich will die Standard geradeaus. Ansicht mit dem Blick auf das Fadenkreuz mit der BT Taste zurücksetzen.“
- **Rückmeldung zu 0.1.59 (01.01.2027, wörtlich):** „die Beschriftung und die Pfeile kleiner und ganz an den Rand des Bildschirms. Das Fadenkreuz in der Mitte nur als Kreuz mit einem Punkt in der Mitte.
  Ich habe den Zugriff auf die Brille erlaubt, allerdings konnte ich nirgends "immer"anklicken. So funktioniert es auch eine Weile, und nachdem ich mit Warp zu einem neuen Planeten geflogen bin,
  funktionierte es plötzlich nicht mehr, und es ließ sich auch nicht mehr mit der Taste aktivieren.“
  Gebaut mit 0.1.60:
  - Texte oben kleiner und in den Ecken, Pfeile und ihre Namen kleiner und direkt am Bildrand (`randpfeile.gd`), Namen bei den Planeten 0,58-fach. In 3D liegen die Pfeile genau in der Bildebene.
  - Fadenkreuz: nur vier Striche und ein Punkt (`shader/marke.gdshader`, Art 0).
  - Brille: siehe Abschnitt VITURE.
- **Rückmeldung zu 0.1.60 (01.01.2027, wörtlich):** „jetzt funktioniert es. Das Menü muss übersichtlicher werden, und die Auswahl von Sternen und SternenKarten muss separat erfolgen. Zum Beispiel mit dem
  Drücken der rechten Schultertaste, die momentan diese Waffe auslöst, wo gleich mehrere Asteroiden kaputtgehen kann, damit belegt werden. Diese Waffe wurde eh nie gebraucht.“
  Gebaut mit 0.1.61 (das Umsehen mit der Brille ist damit am Gerät bestätigt, auch nach dem Warp):
  - Zielmenü (`zielliste.gd`): Kacheln mit Bild und Name, alles auf einer Seite ohne Blättern. Gruppen „Hier“ und „Sonnensystem“ (oder der Name des Sterns), darunter „Pause und Einstellungen“.
  - Andere Sterne stehen dort nicht mehr. **RB** öffnet die Sternkarte, noch einmal RB die Karte der Milchstraße, dann wieder die Sternkarte (`_sternkarten` in `flug.gd`).
    „Milchstraße von außen“ liegt jetzt oben rechts auf der Sternkarte. Bei einem erfundenen Stern ist auf der Karte der Milchstraße der nächste Stern schon vorgewählt.
  - Die Fernbedienung hat kein RB, dort stehen beide Karten als eigene Gruppe „Andere Sterne“ im Zielmenü.
  - Impulswelle ganz entfernt, auch in den Missionen. OK kurz schießt dort jetzt immer den Laser. Nur die Druckwelle beim Neuanfang eines Abschnitts gibt es noch.
- **Rückmeldung zu 0.1.61 (01.01.2027, wörtlich):** „der ton der drohne bei Ankunft am ziel endet zu abrupt. mode 4 bei der drohne soll am linken stick nur nach oben und unten fliegen, sowie in echt.
  aber nur bei der drohne. gebe ich kein gas fällt sie nach unten, als gebe es schwerkraft. sie soll sich fliegen wie eine echte Racedrohne hier auf der Erde im Acromodus. mit dem Schalter LB soll die
  künstliche Schwerkraft ausgeschaltet werden können und dir Drohne Schwebt bei Gas auf 0, also der stick ist ganz unten.“
  Gebaut mit 0.1.62: Acro-Modus mit künstlicher Schwerkraft (Schub nur nach oben, LB schaltet die Schwerkraft), dazu der weiche Motorton.
  **Ton:** Das Motorgeräusch sprang am Ziel von Warp-Drehzahl auf Leerlauf. Jetzt läuft es während der Ankunft aus, und `klang.gd` gleitet bei jeder Änderung, auch beim Ein- und Ausschalten.
- **Rückmeldung zu 0.1.62 (01.01.2027, wörtlich):** „die neue steuerung der drohne funktioniert schlecht da man keinen bezug zum boden hat. deshalb entfernen wir die neue steuerungsart wieder“
  Mit 0.1.63 wieder entfernt: Acro-Modus, Schwerkraft, LB dafür und `acro.gd`. Die Drohne fliegt wie jedes andere Schiff, LB wechselt die Ansicht. Der weiche Motorton bleibt. **Nicht von allein wieder einbauen.**
  Der alte Stand steht in Commit d2e5122. Prüfung: `motorton`, läuft auch in der Cloud unter `reisen`.
- **Rückmeldung zu 0.1.63 (02.01.2027, wörtlich):** „das passt wieder. fliege ich ohne warp auf einen planeten zu und gehe ruckartig vom gas kippt die drohne langsam zurück. der planet bleibt aber ruckartig stehen.
  es sollte aber auch weich zum stehen kommen, damit es realistisch wirkt.“
  Gebaut mit 0.1.64: Gemessen waren 90 % des Tempos nach 0,23 s weg. Jetzt folgt das Tempo dem Gas träge (`schwung` in `erkundung.gd`): ein Zehntel nach knapp 1 s, Stillstand nach etwa 2,6 s,
  passend zum Zurückkippen der Drohne. Gilt für alle Schiffe, vor und zurück, im All und über dem Boden. Nach einem Warp steht das Schiff wie bisher sofort. Prüfung: `bremsen`, auch in der Cloud.
- **Wunsch (02.01.2027, wörtlich):** „drehen sich die planeten?“ Auf den Vorschlag, die Drehung beschleunigt zu zeigen (Erde einmal in etwa 10 Minuten, die anderen im Verhältnis, im Info-Text
  als beschleunigt genannt): „ja, bau die sichtbare drehung ein“
  Gebaut mit 0.1.65: Tabelle `STUNDEN` (echte Tageslängen) und `ZEITRAFFER` 144 in `himmel.gd`. Die Shader verschieben nur die Karte (`gedreht` in `licht.gdshaderinc`), Licht, Luftsaum und Ringe
  stehen still. Venus läuft andersherum. Monde drehen sich nicht, sie zeigen ihrem Planeten immer dieselbe Seite und stehen im Spiel still. Planeten anderer Sterne: unter 60 Tagen Umlauf gebunden,
  sonst erfunden (`Sterne.stunden`). In der Zielliste steht „Drehung im Spiel: 10 Minuten, beschleunigt“ oder „erfunden“. Prüfung: `drehung`, auch in der Cloud, mit Orten macht sie Bilder.
- **Rückmeldung zu 0.1.65 (wörtlich):** „passt so“ (Drehung der Planeten und ihr Tempo, weiches Bremsen).
- **Wunsch nach 0.1.65 (wörtlich):** „Gesteuert wird der mit den Sticks. Und momentan kann man ja mit dem Tastenkreuz auch die Drohne steuern. Ich möchte aber, dass das Tastenkreuz eine andere Funktion bekommt.
  Nämlich, wenn man nach oben drückt, soll die Zeit schneller laufen. Und wenn man nach unten drückt, soll sie wieder langsamer laufen.“ „Und zwar soll das dafür dienen, dass man zum Beispiel, wenn man den Saturn
  vor sich hat mit seinen 3 Monden, dass man die Zeit so schnell laufen lassen kann, dass man sieht, wie sich die Monde um den Saturn drehen. Natürlich wird auch dann die Drehung des Saturns schneller. Ich weiß gar
  nicht, in welchem Verhältnis man das machen soll, so dass man halt deutlich sieht, wie sich die Planeten oder die Monde gegenseitig zueinander bewegen. Es soll aber nicht langsamer als in Echtzeit gehen, sondern
  das Echtzeit ist die Minimalgeschwindigkeit. Wäre das so umsetzbar oder hast du da noch Vorschläge?“ Auf den Vorschlag (Stufen Echtzeit, Tempo wie in 0.1.65, 1, 3, 6 Stunden und 1 Tag je Sekunde, Links/Rechts = normal, Start mit dem Tempo von 0.1.65, Rhea dazu): „ja, bau es so“
  Gebaut mit 0.1.66: `ZEITSTUFEN` und `_zeit_schritt` in `erkundung.gd`, Tabelle `MONDE` (Radius, Abstand, Startwinkel, echte Umlaufzeit) in `himmel.gd`. Oben links steht klein die Stufe, aber nur mit Controller.
  Das Spiel erkennt an der Quelle der Taste, ob das Steuerkreuz vom Controller kommt (`Eingabe.kreuz_am_controller`). Mit der Fernbedienung lenkt es weiter, in Missionen auch am Controller.
  Die Uhr läuft nur im Weltraum und im Flug. Vor Warp und Sinkflug springt sie auf normal, und die Monde warten so lange. Mehr als 0,75 Umdrehungen je Sekunde zeigt das Bild nicht (`DREHUNGEN`), sonst flimmert es.
  Wer bei einem Mond steht, kreist mit ihm (`_mit`). Saust im Zeitraffer ein Mond vorbei, schiebt er das Schiff nicht weg. Planeten rücken über `Sonnensystem.stellen(tag)` weiter, das Schiff bleibt bei seinem Planeten,
  die Sonne bleibt im Bild stehen und die Sterne wandern. Monde stehen näher als in echt (außer Phobos) und kleine sind größer, Reihenfolge und Umlaufzeiten stimmen. Jeder Flug beginnt wieder mit dem heutigen Tag.
  Bei normaler Zeit warten die Planeten, solange man fliegt, sonst stiege die Entfernung zwischendurch. Wer mit Gas auf einen Mond zeigt, zieht weich mit ihm mit (`_mit_anteil`), sonst liefe er vor der Nase weg.
  Rhea ist neu (Boden: Mondlandschaft in hellem Ton). Prüfung: `zeitlauf`, auch in der Cloud, mit Orten macht sie Bilder.
- **Rückmeldung zu 0.1.66 (wörtlich):** „Stimmt die Position der Erde zur Sonne, weil es den Anschein hat, dass immer die gleiche Seite zur Sonne zeigt, anstatt Tag und Nacht auf der Erde zu erzeugen.
  Der Stick zum vorwärts rückwärts fliegen verändert jetzt aber auch die Zeit. Das soll natürlich nicht passieren.“
  Gebaut mit 0.1.67: Die Erdachse war frei nach Aussehen gekippt, die Sonne stand über 55 Grad Nord, darum hatte die Nordhalbkugel fast immer Tag. Jetzt zeigt die Achse zum Himmelspol (`erdlage`, `festmachen` in
  `himmel.gd`), Tageslängen und Jahreszeiten stimmen zum Datum im Spiel. Die Uhrzeit ist nicht echt (`MITTAG`). Mars, Merkur und Venus sind ebenfalls richtig geneigt.
  Der linke Stick meldet auch `aktion` wie in Menüs. `Eingabe.vom_stick` unterscheidet das vom Steuerkreuz. Prüfungen: `drehung`, `zeitlauf`.
- **Wunsch (wörtlich):** „die Anzeige für die zeit soll 1x 2x 3x 5x 7x 10x 20x bis 100x sein“
  Gebaut mit 0.1.67: Stufen Echtzeit, 1x, 2x, 3x, 5x, 7x, 10x, 20x, 30x, 50x, 70x, 100x. 1x ist das normale Spieltempo (1 s = 2,4 Minuten), nicht die Echtzeit, sonst sähe man auch bei 100x keinen Mond kreisen.
  Echtzeit bleibt darunter als langsamste Stufe (früherer Wunsch). 100x = 4 Stunden je Sekunde. Steuerkreuz halten schaltet weiter.
- **Wunsch nach 0.1.67 (wörtlich):** „was ist alles noch nicht realistisch, was man eventuell umsetzen könnte?“ Auf die Liste: „1-6“, also alle sechs:
  1 echte Uhrzeit der Erde und echte Mondstellung, 2 Finsternisse und Mondschatten, 3 fehlende Monde (Kallisto, Deimos, Triton, Uranusmonde), 4 Sonnenauf- und -untergang am Boden,
  5 ziehende Wolken, Polarlichter und Blitze auf der Erde, 6 Kometen wie Halley auf echter Bahn. Angekündigte Reihenfolge: erst 1 bis 3, dann 5 und 6, dann 4, je eine Version.
  Gebaut mit 0.1.68 (Punkte 1 bis 3): `skripte/flug/mondbahn.gd` rechnet den Erdmond (Meeus, auf 0,01 Grad mit PyEphem geprüft) und alle anderen Monde aus den IAU-Drehwerten. `himmel.gd` legt die Planeten auf ihre echte Achse,
  dreht die Erde nach der Weltzeit (`uhr_stellen`) und wirft Mondschatten (`shader/mondschatten.gdshader`, eine Scheibe auf der Kugel, kostet nur dort Rechenzeit). Ausnahme Saturn: Die Ringe bleiben waagerecht, weil ihr Schatten ins Bild gebacken ist;
  der Winkel Mond zu Sonne stimmt trotzdem. Erde und Mond: Finsternisse mit echten Abständen, also nur an den echten Tagen (Test: 6.2.2027, 2.8.2027 über Ägypten, 31.12.2028). Bei den anderen Planeten fällt der Schatten so, wie es die
  verkleinerten Abstände im Bild zeigen, also öfter als in echt. Weil man auf Finsternisse sonst Monate warten müsste, gibt es bei Erde und Mond zwei Knöpfe in der Liste. Die Zeitzeile zeigt jetzt Datum und Uhrzeit; „Echtzeit“ stellt die Uhr auf jetzt.
  Uhr (`_uhr`) und Planetentag (`_tag`) laufen getrennt, weil die Planeten beim Fliegen mit normaler Zeit warten. Neue Monde mit Landung: Deimos, Kallisto, Miranda, Ariel, Umbriel, Titania, Oberon, Triton. Tests laufen mit fester Uhrzeit (`PROBEZEIT`).
  **Rückmeldung zu 0.1.68 (wörtlich):** „passt, bau 0.1.69“
  Gebaut für 0.1.69 (Punkte 5 und 6): Die Erde hat jetzt zwei Karten (`werkzeuge/erde_backen.py`: Land mit Stadtlichtern und getrennt die Wolken), die Wolken ziehen knapp 13 Grad am Tag nach Osten. Nachts leuchten Polarlichter um die
  echten Magnetpole (`polarlicht.gdshader`) und Blitze dort, wo es oft gewittert (`blitze.gdshader`). Die Sonne blendet nicht mehr durch einen Planeten hindurch (`sonne_frei`). Kometen Encke, Tschuri (67P) und Halley sind eigene Ziele mit Landung:
  Bahnen in `sonnensystem.gd` (`KOMETEN`, mit PyEphem verglichen). Ein Schweif (`schweif.gdshader`) entsteht erst näher als 3,2 AE an der Sonne und zeigt immer von ihr weg, auch von anderen Planeten aus. Anfang 2027 hat ihn nur Encke (Sonnennähe 10.2.2027),
  Tschuri ist bis April 2028 zu weit weg und Halley bis 2061. Darum gibt es bei jedem Kometen den Knopf „Nächste Sonnennähe“. Gefrorene Kometen haben am Himmel keinen Namen, außer man zielt auf sie. Erfunden: die genaue Form der Kerne, die Landschaft,
  Länge und Helligkeit der Schweife (für die Nähe stark verkleinert). Die Zielliste hat im Sonnensystem jetzt vier statt drei Spalten.
- **Wunsch nach 0.1.68 (wörtlich):** „schön wäre es, wenn es bei den Planeten oder Sternen, welche von anderen Körpern umkreist werden, bei Ankunft an diesem Planeten oder Stern eine taste gäbe, wo man einen Bildschirm aufrufen kann, um perfekt zu sehen, wie die Planeten oder Körper um das jeweilige Objekt kreisen“
- **Meldung nach 0.1.68 (wörtlich):** „Mir ist aufgefallen, dass die Planeten unseres Sonnensystems gar nicht um die Sonne kreisen, auch auch nicht bei hundertfacher Geschwindigkeit“
- **Meldung nach 0.1.68 (wörtlich):** „und die Sonne verschwindet bei 21 Millionen km plötzlich aus dem Bild“
- **Meldung nach 0.1.68 (wörtlich):** „auch das schwarze Loch Sagittarius A verschwindet einfach aus dem Bild bei ungefähr 3.668.000 km“
  Gebaut für 0.1.70: Bildschirm „Umlaufbahnen“ (`umlaufkarte.gd`) auf der Taste mit den zwei Quadraten (Android-Code 109, manche Geräte melden sie als Zurück vom Controller). Erster Druck: Monde des Planeten, zweiter: Planeten des Sterns, dritter: zu. Mit der Fernbedienung: Menü, Kachel „Umlaufbahnen“.
  Der Bildschirm hat eine eigene Zeit (Echtzeit bis 20 Jahre je Sekunde), die Uhr im Flug bleibt davon unberührt. Orte und Umlaufzeiten echt, bei der Sonne Abstände gestaucht (Hochzahl 0,36), Kugeln vergrößert. Kleine Karten in `grafik/kugeln.webp` (`werkzeuge/kugeln_backen.py`). Solange er offen ist, ruht das 3D-Bild.
  Die Planeten kreisten schon vorher, aber bei 100x nur 4 Stunden je Sekunde. Bei der Sonne läuft die Zeit ab 2x jetzt 24-mal schneller (`BEI_DER_SONNE`): bei 100x 4 Tage je Sekunde.
  Ursache der verschwundenen Sonne: Den Lichtschein eines Sterns schaltete nur der Warp ein (`ferne_zeigen`). Wer selbst hinflog oder dort startete, sah ab 21 Mio. km nichts mehr. Schwarzes Loch und Nebel haben keinen Schein und bleiben jetzt sichtbar, bis sie ein Punkt sind. Prüfungen: `umlauf`, `sonnennah`, beide im CI-Teil `reisen`.
- **Rückmeldung zu 0.1.70 (wörtlich):** „passt, bau den Sonnenauf- und -untergang am Boden“
  Gebaut für 0.1.71: Auf jedem Boden im freien Flug wandert die Sonne (`tageszeit.gd`). Unten ist die Tageszeit, die man von oben gesehen hat: helle Seite Tag, dunkle Seite Nacht. Steuerkreuz hoch und runter stellt die Zeit jetzt auch am Boden und gelandet, ab 2x dauert ein Tag überall höchstens so lange wie auf der Erde. Im Menü gibt es dort „Sonnenaufgang“ und „Sonnenuntergang“.
  Echt: Tageslängen aller Planeten und Monde, bläulicher Sonnenuntergang auf dem Mars, schwarzer Himmel ohne Luft, stillstehende Sonne bei Planeten, die ihrem Stern immer dieselbe Seite zeigen, die wechselnde Phase des Planeten am Himmel. Vereinfacht: Die Sonne zieht in jeder Landschaft auf einer festen Bahn bis 62 Grad hoch, Breitengrad und Jahreszeit zählen nicht. Die Nacht ist etwas aufgehellt.
  Technik: `grund_*.jpg` ist die Farbe ohne Licht, `licht_*.png` sagt für jede Stelle, ab welchem Sonnenwinkel sie im Licht liegt (`gelaende_backen.py`, Bahnen in `WEGE`, müssen mit `tageszeit.gd` übereinstimmen). So wandern echte Schlagschatten mit, ohne dass der Grafikchip sie rechnen muss. Die Missionen benutzen weiter die alten Karten `gelaende_*.jpg`. Prüfung: Teil `tageszeit`, mit `tageszeit:erde@-5;3;auf;landen` macht er Fotos.
- **Meldung während des Baus (wörtlich):** „wenn ich den Mond in der Liste auswählen und dann mit Warp hinfliege gibt es gar keine Erde“
  Ursache: Der Mond hatte einen eigenen Himmel, die Erde war dort nur eine winzige Kugel in echter Größe. Mit 0.1.66 stehen Erde und Mond im selben Raum wie Saturn und Enceladus (`Sonnensystem.MONDE`).
  Nach dem Warp steht die Erde groß schräg hinter dem Mond. Der Himmel `mond` gehört nur noch zur Mission.
- Der Chat davor wurde versehentlich gelöscht. Wünsche des Nutzers darum immer sofort hier eintragen.

Andere Sterne:
- `skripte/flug/sterne.gd`: Tabellen `STERNE`, `BEGLEITER`, `PLANETEN`, `REZEPTE` (Landschaft und Himmel je Bodenart). Daraus entstehen beim ersten Zugriff dieselben
  Angaben wie in `Erkundung.ORTE`/`BODEN`, `Himmel.ORTE`, `Gelaende.WERTE`. Nachschlagen immer über `orts_werte`, `boden_werte`, `Himmel.werte`, `Gelaende.werte_fuer`.
- Jeder Stern ist ein eigenes `Sonnensystem` (`Sonnensystem.new(zeit, stern)`, Stern in der Mitte, Kreisbahnen). `Erkundung.system` wechselt nur beim Warp zu einem anderen
  Stern oder wenn man selbst hinfliegt. Danach räumt `_aufraeumen` Himmel und Böden des alten Sterns weg.
- Bei einem Stern bleibt der Fernflug immer an (`am_stern`), das Schiff hält 1,35 Radien Abstand. Von weitem ist der Hauptstern nur der Sonnenfleck (`_fern_wo`, `_sonnenkern`).
- Warp zu Sternen: 10 bis 15 s, je nach Lichtjahren (`sternwarpdauer`). Name eines Sterns erscheint nur, wenn die Nase auf ihn zeigt (4 Grad, `_stern_suchen`).
- Auswahl: Der Emulatortest zählt die Einträge des Zielmenüs (`nimm`) und die Wege auf der Sternkarte ab. Ändert sich dort etwas, beides am PC nachspielen.
- Jeder Stern hat seinen eigenen, richtig gerechneten Sternenhimmel: `sternhimmel_rechnen.py` (braucht `hygdata_v41.csv`), dann `netze_bauen.gd`. Neue Sterne: Tabelle ergänzen,
  beide Werkzeuge und `schilder_malen.tscn` laufen lassen (höchstens 120 Namen im Bild).
- Echt sind Ort, Entfernung, Helligkeit, Farbe, Bahnabstand und Umlaufzeit. Geschätzt ist, wo ein Planet auf seiner Bahn gerade steht, ebenso die Radien der Planeten
  ohne gemessene Größe. Erfunden sind Aussehen und Landschaft, das sagt der Bordcomputer bei jedem Sinkflug.
- Planeten eines Systems stehen von dort oft nur 1 bis 3 Grad auseinander (TRAPPIST-1). Angesteuert wird immer der Name, der an der Nase leuchtet. Die Prüfung muss darum
  wirklich auf ihr Ziel zeigen. Im Orbit gilt die Sonnenrichtung der Planetenmitte, im Fernflug die des Schiffs, `_fern_bild` blendet dazwischen über.
- **Nebel und Schwarzes Loch:** Tabelle `WUNDER` in `sterne.gd`, verhalten sich wie Sterne (`Sterne.wunder(id)` = „nebel“, „loch“ oder leer). Fotos, räumliche Netze, Lichtbahnen:
  `nebel_backen.py FOTOORDNER grafik ZIEL`, dann `netze_bauen.gd`. Die Tiefe der Nebel ist geschätzt, das sagt der Bordcomputer. Durch Nebel kann man hindurchfliegen, `shader/nebel.gdshader`
  blendet nahe und schräg gesehene Schleier aus. `shader/loch.gdshader` liest den Lichtweg aus `lichtbahnen.res` (1/r über Winkel und Stoßparameter), `sterne_loch.gdshader` verschiebt die Sterne dahinter.
  Tempo dort in Lichtjahren je Sekunde oder als Vielfaches des Lichttempos, mit km/h käme man nie voran. Der Sternhimmel an fernen Orten ist teils erfunden (der Katalog reicht nicht so weit).
- **Sternkarte** (`sternkarte.gd`): Sonne immer in der Mitte, Abstand logarithmisch, Steuerkreuz springt zum nächsten Ziel in dieser Richtung (`nachbar`). Gezeichnet wird nur bei Änderung.
- **Entfernung im Warp:** `_warp_rest`, gerundet mit `_rund` auf höchstens drei Ziffern. Warpdauer zu Sternen reicht jetzt bis 26.700 Lichtjahre = 15 s.
- **Unsichtbarer Boden (behoben in 0.1.48, Fehler war älter):** War ein Boden erst im letzten Bild vor der Ankunft fertig geladen, blendete `_bauen_schritt` ihn gleich wieder aus. Zu prüfen, indem man
  `_abholen` testweise sofort zurückkehren lässt. Der gebrauchte Boden wird jetzt außerdem zuerst gebaut.
- Prüfung: `sterne[:STERN,…]` (alle Sterne und Planeten samt Landung, Speicher, Sternkarte, Zählen im Warp), `sternfotos:ORT,…`, `fernflug` geht auch zu Sternen, `texte`.

Ganze Milchstraße und Ansichten:
- `skripte/flug/milchstrasse.gd`: Zu jeder Stelle der Karte entsteht aus festen Zufallszahlen immer derselbe Stern (`g_<a>_<b>_<k>`) mit denselben Planeten (`…_p<n>`). Nichts wird gespeichert.
  Alles darin ist erfunden, das steht auf der Karte und in der Auswahl der Ziele. Koordinaten der Karte: Lichtjahre von der Mitte, rechts und unten, Sonne bei (0, 26.700).
- `skripte/flug/galaxiekarte.gd`: Karte mit Fadenkreuz, rastet auf fünf echten Orten ein. `aussen` ist ein eigener „Stern“ über der Scheibe (`AUSSICHT`), gezeichnet von `shader/galaxie.gdshader`,
  `galaxiekern.gdshader` und 3600 Lichtpunkten (`galaxie_backen.py`, danach `netze_bauen.gd`).
- Namen ausgedachter Sterne stehen nicht in `schilder.png`. `wegweiser.gd` schreibt sie im Flug in 20 Felder (Nummern ab 200), das älteste wird überschrieben.
- **Ansichten:** `Einstellungen.ansicht` 0 hinter dem Schiff, 1 freier Blick ohne Schiff. LB wechselt. Die Cockpits sind auf Wunsch seit 0.1.55 weg (zuletzt im Stand 40ecbc8).
- Prüfung: `galaxie`, `sternflug:VON,NACH[:b]`, `galaxiefotos`, `ansichten:SCHIFF,…`.

Aufbau (`skripte/flug/erkundung.gd`, Klasse `Erkundung`, in `Karriere.neu()` unter dem Namen `frei`):

- Hauptmenü, erster Eintrag. Zeigt die Nase auf einen beschrifteten Planeten (`anvisiert()`, höchstens 6,5 Grad daneben), startet OK kurz **sofort** den Warp dorthin.
  Sonst öffnet OK kurz (mit der Fernbedienung, am Controller die Menütaste) die Auswahl unten im Bild: Links/Rechts wählt, OK führt aus, Zurück schließt. Stehen mehrere Planeten
  dichter als 2,5 Grad beieinander, fragt immer die Auswahl. Kein Schaden, keine Punkte, kein Zielrahmen. Alle 12 Orte offen, der letzte wird gespeichert (`frei_ort`).
- **Tempo** (`gas_stick`, `gas`, `tempo_echt` in km/s): Der Gas-Stick bestimmt es allein, Mitte = 0, vorn bis 10, hinten bis 1 Lichtjahr/s (`GAS_VOR`, `GAS_ZURUECK`).
  Weil 1 Lichtjahr/s jeden Planeten in einem Bild überspringen würde, ist die Höchstgeschwindigkeit nahe an Körpern kleiner (`_hoechst_nah`, `_hoechst_fern`, wächst mit dem Abstand),
  der Stick teilt sie im Quadrat ein. Nur beim Blick von außen geht es schneller als 10 Lichtjahre/s, sonst käme man dort nie voran. LT wirkt wie Vollgas.
  Mit der Fernbedienung: OK halten öffnet den Regler (−10 bis 10, `gas_fest`). Nach Warp, Karte und Auswahl wirkt ein noch gedrückter Stick erst nach dem Loslassen (`gas_sperre`).
- **Menütaste** (drei Striche, Android-Code 108, bei Fernbedienungen 82) öffnet im freien Flug die Auswahl, `Eingabe.menuetaste`. Mit dem Controller tut A nur, was oben in der Mitte steht
  (`ok_tat`), B öffnet kein Menü, die Pause steht in der Auswahl. Ohne Controller bleibt es beim alten Weg: OK öffnet die Auswahl.
- **Kein Geradedrehen, kein Eintauchen von allein:** `_kurs_auf` dreht auf dem kürzesten Weg und behält die Schräglage. Vor Planeten hält das Schiff an, hinab geht es erst mit OK.
- **Fernflug ohne Warp** (`fern`, Abschnitt „Fernflug“ in `erkundung.gd`): Ab 5600 Einheiten vom Planeten rechnet das Schiff in echten Kilometern (`_p`).
  Wer auf einen Namen zeigt, fliegt genau dorthin. Der Himmel wechselt unbemerkt, wenn der neue Planet noch ein Punkt ist (`_fern_umsteigen`). `entfernung()` gilt überall.
  Man kann auch von Stern zu Stern fliegen (`_stern_vorladen`, `_stern_wechseln`), Erde bis Proxima dauert rund 24 s.
- **Staub:** zieht höchstens mit 70 Einheiten/s vorbei. Schneller kam jedes Korn mehrmals je Sekunde an derselben Stelle wieder, daher das Muster.
- Prüfungen dazu: `fernflug:VON,NACH,LT[:b]`, `fernwarp[:b]`, `tempofotos:ORT`, `tempo`.
- `ORTE` = Stück Weltraum mit Körpern, die stillstehen (`Himmel.festmachen`) und zu denen man wirklich hinfliegt. Nah genug am Körper blendet das Bild in die
  Landschaft über (`BODEN`), über Höhe 400 wieder hinaus. Unter den Venuswolken liegt eine zweite Ebene.
- **Echte Planetenorte:** `sonnensystem.gd` rechnet aus Bahnelementen (JPL) und der Uhr des Geräts, wo die Planeten, Ceres, Pluto und der Mond heute stehen
  (mit der Bibliothek ephem verglichen: Winkel höchstens 0,11 Grad daneben, Mond 0,56). Geht die Uhr falsch (vor 2026 oder nach 2050), gilt der 30.12.2026.
  Der Himmel wird so gedreht, dass die Sonne dort steht, wo sie im gemalten Schauplatz scheint. Darum stimmen die Winkel zwischen Sonne, Planeten und Sternen,
  die nahen Monde (außer der Erde vom Mond aus) stehen aber weiter an schönen statt an echten Plätzen. `wegweiser.gd` zeichnet Punkte und Namen
  (`grafik/schilder.png`, gemalt von `werkzeuge/schilder_malen.gd`).
- **Warp:** Dauer = 5 s + 10 s × Wurzel(Entfernung / 66 AE), also 5 bis höchstens 15 s einschließlich Wende und Ankunft (`warpdauer`). Kein Schnitt, kein Schwarzbild:
  WENDE (dreht zum Ziel, notfalls im Bogen um den Planeten herum), SPRUNG (echte Sterne werden zu Strichen, `Himmel.warp`), REISE (`shader/warp.gdshader`), dabei
  wechselt unbemerkt der Himmel (`_umsteigen`), ANKUNFT (aus dem Punkt wird der Planet). Saturn und Enceladus teilen sich einen Himmel: HUEPFER.
  Danach LANDUNG, GELANDET (Steuerkreuz dreht den Blick), START.
- **Ruckeln beim Übergang (0.1.39):** Ursachen waren das eingebaute Zittern der Missionen, Laden und Aufbauen im sichtbaren Bild und der Wechsel der Schärfe. Jetzt
  bleiben Himmel, Böden, Brocken und Funde im Speicher (`_himmel_lager`, `_boden_lager`, `_felder_lager`), der Zielort lädt während des Warps, gewartet wird nur im
  Schwarzbild, und Weltraum und Boden haben je eine eigene Schärfe. Alle Orte und Böden zusammen: 135 MB Grafikspeicher.
- Landen nur auf festem Boden: Merkur, Venus, Erde, Mond, Mars, Phobos, Ceres, Io, Europa, Ganymed, Enceladus, Titan, Pluto, Charon. Nicht auf Jupiter, Saturn, Uranus, Neptun.
  Der Landeplatz wird selbst gesucht: eben, in der Sonne, nicht im Wasser.
- Eigene Landschaft hat nur die Erde. Io, Europa, Ganymed, Titan, Phobos, Ceres und Charon benutzen die Höhen anderer Welten mit eigener Farbe (`ton` in `Gelaende.WERTE`).
- Geprüft am PC: Warp zu allen 12 Orten, Hinflug, Landung, Start und Rückkehr bei allen 18 Körpern (`frei`), alle Orte in einem Flug samt Speicher (`rundreise`),
  Tempo, Warpdauer und Anvisieren (`tempo`), Bilder (`freifotos:ORT[:blick]`, `warpfotos:VON,NACH[:blick]`, `schilderfotos:ORT`), Hänger (`ruckeln:ORT`).
  Gemessen vorher → jetzt: Zittern 2,5 → 0,02; Rechenzeit im schlimmsten Bild (Venus) 249 → 1 ms.
  **Nicht geprüft:** Bildrate und Ladezeit am Gerät, OK-Halten für den Regler am Gerät (der Emulator kann nicht halten), Klang (niemand hat ihn gehört).

## Voller 3D-Flug (Wunsch des Nutzers vom 29.12.2026, nach 0.1.28)

- Der Nutzer hat bestätigt: Das Update in der App funktioniert am Gerät (0.1.27 → 0.1.28). Die übrigen Fragen zu Phase 3 sind noch offen.
- `Flugwelt._drehen_frei`: Drehung immer um die Schiffsachsen. Hoch oder Runter lange halten = Looping (rund 5 s, 200 Punkte).
  Beim Loslassen richtet sich das Schiff von allein auf. Abschaltbar („Loopings und Rückenflug“), dann `_drehen_begrenzt` wie bisher.
- `_gier` ist im freien Flug abgeleitet und gilt kopfüber unverändert weiter, damit nichts hinter dem Schiff aufgestellt wird.
- Der blaue Richtungspfeil zeigte bis 0.1.28 verkehrt herum (Spitze zur Bildmitte). Das trug vermutlich zu „unklar, was zu tun ist“ bei.
- Eisriese: 25 s mehr Zeit (schwer 20 s), weil der ungeübte Testspieler durch Loopings Zeit verliert.

## Geprüft und nicht geprüft (Phase 3, Saturn)

- Geprüft am PC: ganze Mission mit Autopilot in allen drei Schwierigkeiten (knapp 4 Minuten ohne Umwege), jeder Abschnitt mit dem
  ungeübten Spieler, Fortsetzen, Scheitern, Spielstand, beide Verstecke erreichbar, Fotos in 2D, 3D und Cockpit.
- Der Emulator-Test bedient Einweisung, Mission, Pause, Erdorbit und Diagnose nur mit Tasten.
- Prüfläufe, die gleichzeitig starten, stören sich beim „Bericht im WLAN“ (Port 8080). Mit rund 15 s Abstand starten.
- **Nicht geprüft:** Bildrate der neuen Fassung, ob die Führung jetzt reicht, Schwierigkeit und Klang am echten Gerät.
- Reserve, falls es ruckelt: Projekteinstellung `use_nearest_mipmap_filter` (halber Aufwand je Textur, evtl. sichtbare Kanten in den Ringen).

## VITURE: Umsehen mit der Brille (seit 0.1.55)

- Bis 0.1.51 konnte man sich **nicht** umsehen. Jetzt: Einstellungen → „Umsehen mit der Brille“, ab Werk aus. Android fragt einmal um Erlaubnis.
- Ohne das SDK des Herstellers (nur auf Anfrage, darf wohl nicht in ein öffentliches Repository). Das Datenformat stammt aus dem offenen Projekt viture-v2 (MIT, Holger Bartnick).
- `BrillenLeser.java`: liest die Lage über USB in einem eigenen Faden. `skripte/brille.gd`: macht daraus die Drehung der Kamera. Ohne neue Werte geht der Blick weich nach vorn.
- Am Gerät bestätigt (01.01.2027): Das Umsehen funktioniert. Android hat die Erlaubnis aber immer wieder neu verlangt.
- **Erlaubnis (seit 0.1.59):** Android vergisst sie, sobald sich die Brille neu am USB anmeldet. Warum sie das tut, ist nicht bekannt, der Bericht zählt es jetzt („n-mal neu angemeldet“).
  `BrilleActivity` (leer, unsichtbar) ist im Manifest für die Brille angemeldet (`res/xml/brille.xml`), darum könnte Androids Frage ein Kästchen „immer“ haben. **Am Gerät des Nutzers gibt es das Kästchen nicht** (Rückmeldung zu 0.1.59).
- **Tasten (seit 0.1.59):** X schaltet das Umsehen ein und aus (freier Flug und Missionen). B stellt im freien Flug ganz geradeaus, also links/rechts, oben/unten und die Neigung.
- Von allein stellt sich vorn nur neu, wenn sich die Brille neu anmeldet (`Brille._anmeldung`), nicht nach einem Hänger.
- **Ausfall nach dem Warp (0.1.59):** Ursache am Gerät nicht bewiesen. Im Spiel selbst lag es nicht, nach einem Warp folgt der Blick in der Prüfung weiter dem Kopf. Zwei Schwächen des alten Lesers
  passen zur Beschreibung und sind seit 0.1.60 behoben: Meldete sich die Brille schneller neu an, als das Spiel nachsah, wurde nie wieder nach der Erlaubnis gefragt. Und ein gesperrter
  Anschluss blieb gesperrt. Jetzt warten zwölf Leseaufträge gleichzeitig im System, der Faden hat Vorrang, bei Stille wird die Brille neu gestartet, der Anschluss gelöst und neu geöffnet, ohne Ende.
- Kommt 3 s lang nichts, steht einmal kurz „Umsehen: keine Brille / Erlaubnis fehlt / verbindet / gestört“ im Bild, danach „Brille wieder da“. Das genügt als Rückmeldung des Nutzers.
- Der Bericht zeigt den Stand der Verbindung und den Verlauf mit Zeiten (Diagnose, „Ergebnisse ans Handy oder an den PC“).
- `werkzeuge/brille_nachgestellt`: prüft `BrillenLeser.java` am PC gegen eine nachgestellte Brille mit allen diesen Störungen.
- Am Gerät des Nutzers ist die Brille am USB zu sehen (0x35CA:0x1301), genau dieses Modell (VITURE Pro 2) wurde im fremden Projekt vermessen.
- **Am Gerät bestätigt (0.1.60):** „jetzt funktioniert es“, auch nach dem Warp. Darum am `BrillenLeser` nichts ohne Not ändern.

## Zugänge der Bauumgebung

In der Umgebung „Default“ freigegeben: `dl.google.com`, `science.nasa.gov`, `assets.science.nasa.gov`, `svs.gsfc.nasa.gov`, `viture.com`, `static.viture.dev`.
`viture.com` leitet auf `www.viture.com` um, diese Adresse fehlt noch und wird erst für Phase 6 gebraucht.

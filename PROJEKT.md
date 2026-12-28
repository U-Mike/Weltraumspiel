# Projektstand Weltraumspiel

Für neue Sitzungen: zuerst diese Datei lesen. Mit dem Nutzer Deutsch sprechen und einfach erklären (kein Programmierer).
**Der Nutzer kann keine Fotos machen.** Ergebnisse kommen als Text: Menüpunkt 9 der App zeigt eine Adresse im WLAN,
dort lässt sich der Bericht kopieren (`seiten/teilen.gd`, `skripte/bericht.gd`). Nie um Fotos bitten.
Nach jeder Phase: testbare APK, kurze Testanleitung, dann auf Rückmeldung warten.

## Stand

| Phase | Inhalt | Stand |
|---|---|---|
| 1 | Diagnose-App | Version 0.1.14 veröffentlicht, **wartet auf den Test am Gerät** |
| 2 | Flugprototyp: Schiff, Erde und Mond, Asteroiden, 3D, Tasten | offen |
| 3 | Eine fertige Saturn-Mission | offen |
| 4 | Alle Planeten, Schiffe, Karriere, Upgrades | offen |
| 5 | Rennen, freier Flug, Erfolge, tägliche Herausforderung | offen |
| 6 | Neigen und Kopfbewegung, nur falls Phase 1 sie bestätigt | offen |
| 7 | Feinschliff, Leistung, Fehler | offen |

## Gerät

RayNeo Pocket TV mit Viture Pro 2. Alles Weitere ist noch **unbekannt**, bis der Bericht der Diagnose da ist.
Es gibt mindestens zwei Modelle, „Pocket TV“ und „Pocket TV Pro“, mit unterschiedlicher Technik.

Vom Nutzer getestet: Im 3D-Modus der Brille (L1 lange drücken) sieht jedes Auge eine Bildhälfte.

Offene Fragen an die Diagnose:
- Modell, Android-Version, CPU-Typ (32/64 Bit), Grafikchip, Multiview
- Bildmodus im 3D-Betrieb: 1920x1080 oder 3840x1080? Schaltet die App von allein um?
- Tastencodes; kommen zwei Richtungen gleichzeitig an (diagonal lenken)?
- Liefern die Bewegungssensoren Daten an Apps, oder kommt nur die Air-Mouse als Zeiger an?
- Wird die Brille per USB gesehen (Voraussetzung für das VITURE SDK)?
- Bildrate je Auflösung

## Technik

- Godot 4.8, Compatibility-Renderer (OpenGL ES 3), GDScript.
- `skripte/stereo.gd`: zwei parallele Kameras mit verschobenem Frustum. Jedes Auge wird immer 16:9 gerendert und erst von
  `shader/ausgabe.gdshader` in seine Bildhälfte eingepasst, zusammen mit der Oberfläche in einem Durchgang.
  Tiefe wird als Parallaxe der Ferne in Anteilen der Bildbreite eingestellt (höchstens 2 %, Standard 0,8 %).
- `skripte/eingabe.gd`: sechs Aktionen (hoch, runter, links, rechts, ok, zurueck), OK kurz/lang ab 0,35 s.
  Auf Android kommen die Tasten aus dem eigenen Modul, am PC von der Tastatur.
- `android_modul/`: Java-Modul „Geraet“ (Gerätedaten, rohe Tasten, Sensoren, USB, Bildschirme). `werkzeuge/android_vorbereiten.sh`
  setzt es in Godots Bauvorlage ein. Der Ordner `android/` entsteht dabei und gehört nicht ins Repository.
- `seiten/`: Bildschirmseiten der Diagnose, Grundlage ist `skripte/seite.gd`.
- `skripte/flugszene.gd`: Testszene. Das Asteroidenfeld wird im Shader um das Schiff herum gespiegelt und kostet keine CPU-Zeit.

Idee für später: Falls der Grafikchip Multiview kann, beide Augen in einem Durchgang rendern (spart viel CPU-Zeit).

## Prüfen und bauen

- Am PC: `godot --headless --import`, dann `godot res://werkzeuge/pruefung.tscn -- ZIELORDNER`
  (prüft Kameras und Tastenlogik, macht Fotos aller Seiten).
- GitHub Actions (`.github/workflows/apk.yml`) baut bei jedem Push, prüft die APK, bedient sie im Android-TV-Emulator
  (Android 11) und legt sie als Release ab. Version ist `0.1.<Baunummer>`, der Versionscode ist die Baunummer.
- Emulatorfotos ansehen: Im Protokoll des Emulator-Jobs steht zwischen `BILD-ANFANG` und `BILD-ENDE` eine Übersicht als
  Base64-JPEG. Die Bildraten dort sagen nichts über das echte Gerät (reine Software-Grafik).
- Signatur: Secret `SIGNATURSCHLUESSEL` (ein Base64-Block aus Passwort und P12-Datei, siehe `werkzeuge/schluessel_bereitlegen.sh`), Alias `weltraumspiel`. Der Nutzer hat
  eine Sicherungskopie. Fingerabdruck (SHA-256) des Zertifikats, beginnt mit `8C:F9:62:BF`. Ohne das Secret gibt es kein Release.
  Seit 28.12.2026 ist das Secret hinterlegt und geprüft. Releases kann nur der automatische Bau anlegen, nicht die Sitzung selbst.
- Der Nutzer installiert mit der App „Downloader“ über den festen Link
  `https://github.com/U-Mike/Weltraumspiel/releases/latest/download/Weltraumspiel.apk`. Diesen Link nach jeder Phase nennen.
- Der Paketname `de.weltraumspiel.pilot` und der Schlüssel dürfen sich nie ändern, sonst gehen Updates nicht mehr.

## Geprüft und nicht geprüft (Phase 1)

- Geprüft am PC: Kamera-Rechenwerte (parallel, Bildebene, Tiefenrichtung, runde Kreise), OK kurz/lang, Diagonale, alle Seiten
  bei 1920x1080 und 3840x1080.
- Geprüft im Android-TV-Emulator (Android 11, 32 Bit x86): Installation, TV-Startsymbol, Bedienung nur mit Tasten, alle Seiten,
  Beenden ohne Absturz.
- **Nicht geprüft:** alles am echten Gerät, die ARM-Fassungen im Lauf, die Brille, der räumliche Eindruck, die Bildrate.

## VITURE SDK für Kopfbewegung (Recherche für Phase 6)

Quelle: Suchergebnisse zu viture.com/developer. Die Seiten selbst waren gesperrt, vor Phase 6 im Original nachlesen.

- Android wird unterstützt, laut Herstellerseite für armeabi-v7a und arm64-v8a. Viture Pro 2 steht dort mit 3DOF.
- Android verlangt: Brille über `UsbManager` suchen, Berechtigung vom Nutzer holen, geöffnete Verbindung ans SDK übergeben.
  Voraussetzung ist also, dass die Diagnose die Brille unter „USB-Geräte“ zeigt.
- Lizenz: Download nur nach Anfrage beim Hersteller und Zustimmung zu einer Vereinbarung. Laut einem fremden Projekt darf das
  SDK nicht weitergegeben werden. Dieses Repository ist öffentlich, das SDK dürfte dann nicht hinein.
  Vereinbarung vor Phase 6 lesen, auch ob eine öffentliche APK das SDK enthalten darf.

## Zugänge der Bauumgebung

In der Umgebung „Default“ freigegeben: `dl.google.com`, `science.nasa.gov`, `viture.com`, `static.viture.dev`.
`viture.com` leitet auf `www.viture.com` um, diese Adresse fehlt noch und wird erst für Phase 6 gebraucht.

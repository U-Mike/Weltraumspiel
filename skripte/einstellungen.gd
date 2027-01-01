extends Node
## Dauerhaft gespeicherte Einstellungen.

signal geaendert

const DATEI := "user://einstellungen.cfg"
const TIEFE_MAX := 10
const SCHWIERIGKEITEN: Array[String] = ["leicht", "mittel", "schwer"]
const QUALITAETEN: Array[String] = ["automatisch", "niedrig", "mittel", "hoch"]

## 3D-Darstellung (Side-by-Side) an oder aus.
var stereo := false
## 3D-Tiefe von 0 (flach) bis 10. Standard 4 ist bewusst schonend.
var tiefe := 4
var augen_tauschen := false
## 0 = automatisch, sonst feste Schaerfe.
var qualitaet := 0
var bildrate_zeigen := false
## Endbild ohne Umweg auf den Schirm. Abschaltbar, falls ein Geraet damit Fehler zeigt.
var schnelle_ausgabe := true
## 1 bis 10, Standard 5.
var empfindlichkeit := 5
## Wie im Flugzeug: Taste runter = Nase hoch.
var hoch_umkehren := false
var autofeuer := true
## Stick-Belegung wie bei Fernsteuerungen, Mode 1 bis 4.
var stick_mode := 4
## Stick zu sich ziehen hebt die Nase, wie im Flugzeug.
var stick_ziehen := true
## Mit den Sticks bleibt die Lage stehen, bis der Pilot sie aendert. An: richtet sich wie mit Tasten von allein auf.
var stick_aufrichten := false
## Voller 3D-Flug mit Loopings. Aus: Der Horizont bleibt immer waagerecht.
var freier_flug := true
## Zieht das Schiff sanft zum naechsten Ring, solange nicht gelenkt wird.
var lenkhilfe := true
## 0 leicht, 1 mittel, 2 schwer
var schwierigkeit := 1
## 0 = hinter dem Schiff, 1 = freier Blick ohne Schiff
const ANSICHTEN: Array[String] = ["hinter dem Schiff", "freier Blick"]
var ansicht := 0
## Pfeile am Bildrand zu den naechsten Zielen im freien Flug
var pfeile := true
## Der Blick folgt dem Kopf, wenn eine VITURE-Brille per USB angeschlossen ist (brille.gd).
var umsehen := false
## Kuenstliche Schwerkraft fuer die Racedrohne im freien Flug (acro.gd)
var schwerkraft := true
var ruhige_kamera := false
var randabdunklung := true
var musik := 6
var effekte := 7

## Name im Skript -> Bereich in der Datei
const _FELDER := {
	"stereo": "anzeige", "tiefe": "anzeige", "augen_tauschen": "anzeige", "qualitaet": "anzeige", "bildrate_zeigen": "anzeige", "schnelle_ausgabe": "anzeige",
	"empfindlichkeit": "steuerung", "hoch_umkehren": "steuerung", "autofeuer": "steuerung", "freier_flug": "steuerung", "stick_mode": "steuerung", "stick_ziehen": "steuerung", "stick_aufrichten": "steuerung", "lenkhilfe": "steuerung", "schwerkraft": "steuerung", "schwierigkeit": "spiel",
	"ansicht": "blick", "pfeile": "blick", "umsehen": "blick", "ruhige_kamera": "komfort", "randabdunklung": "komfort", "musik": "ton", "effekte": "ton",
}
const _GRENZEN := {"stick_mode": [1, 4], "schwierigkeit": [0, 2], "ansicht": [0, 1], "tiefe": [0, TIEFE_MAX], "qualitaet": [0, 3], "empfindlichkeit": [1, 10], "musik": [0, 10], "effekte": [0, 10]}


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(DATEI) == OK:
		ansicht = 1 if cfg.get_value("komfort", "ansicht", 0) is int and cfg.get_value("komfort", "ansicht", 0) > 0 else 0 # Bis 0.1.51: 1 = Cockpit, 2 = freier Blick
		for n: String in _FELDER:
			var w: Variant = cfg.get_value(_FELDER[n], n, get(n))
			if typeof(w) == typeof(get(n)):
				set(n, clampi(w, _GRENZEN[n][0], _GRENZEN[n][1]) if _GRENZEN.has(n) else w)


## Aendert einen Wert um einen Schritt. Ja/Nein-Werte schalten um.
func verstellen(n: String, schritt: int) -> void:
	if get(n) is bool:
		set(n, not get(n))
		if n == "umsehen":
			Brille.abgleichen()
	elif n == "schwierigkeit":
		schwierigkeit = posmod(schwierigkeit + schritt, SCHWIERIGKEITEN.size())
	elif n == "ansicht":
		ansicht = posmod(ansicht + schritt, ANSICHTEN.size())
	elif n == "stick_mode":
		stick_mode = posmod(stick_mode - 1 + schritt, 4) + 1
	elif n == "qualitaet":
		qualitaet = posmod(qualitaet + schritt, QUALITAETEN.size())
	else:
		set(n, clampi(get(n) + schritt, _GRENZEN[n][0], _GRENZEN[n][1]))
	speichern()


func speichern() -> void:
	var cfg := ConfigFile.new()
	for n: String in _FELDER:
		cfg.set_value(_FELDER[n], n, get(n))
	var fehler := cfg.save(DATEI)
	if fehler != OK:
		push_warning("Einstellungen nicht gespeichert: %s" % error_string(fehler))
	geaendert.emit()


## Abstand zwischen linkem und rechtem Bild fuer unendlich ferne Punkte,
## als Anteil der Bildbreite. 2 % ist etwa die Grenze, ab der die Augen
## bei einer Brille mit rund 46 Grad Breite auseinander schielen muessten.
func parallaxe() -> float:
	return 0.02 * float(tiefe) / float(TIEFE_MAX)

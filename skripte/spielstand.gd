extends Node
## Dauerhafter Fortschritt: Guthaben, Medaillen, Entdeckungen und die Stelle, an der eine Mission weitergeht.
## Gespeichert wird bei jeder Aenderung. Der Aufbau kennt schon mehrere Profile, die Auswahl folgt mit der Karriere.

const DATEI := "user://spielstand.txt"
const MEDAILLEN: Array[String] = ["geschafft", "BRONZE", "SILBER", "GOLD"]
const _LEER := {"guthaben": 0, "missionen": {}, "entdeckungen": [], "sicherung": {}}

var profil := 0
var profile: Array = [_LEER.duplicate(true)]


func _ready() -> void:
	for d: String in [DATEI, DATEI + ".alt"]:
		if not FileAccess.file_exists(d):
			continue
		var w: Variant = str_to_var(FileAccess.get_file_as_string(d))
		if w is Dictionary and w.get("profile") is Array and not w["profile"].is_empty():
			profile = w["profile"]
			for p: Dictionary in profile:
				p.merge(_LEER.duplicate(true))
			profil = clampi(int(w.get("profil", 0)), 0, profile.size() - 1)
			return


func daten() -> Dictionary:
	return profile[profil]


## Erst die neue Datei fertig schreiben, dann tauschen: Ein Stromausfall kostet so hoechstens den letzten Schritt.
func sichern() -> void:
	var d := FileAccess.open(DATEI + ".neu", FileAccess.WRITE)
	if d == null:
		push_warning("Spielstand nicht gespeichert")
		return
	d.store_string(var_to_str({"profil": profil, "profile": profile}))
	d.close()
	var ordner := DirAccess.open("user://")
	if ordner.file_exists(DATEI):
		ordner.rename(DATEI, DATEI + ".alt")
	ordner.rename(DATEI + ".neu", DATEI)


func mission(name_: String) -> Dictionary:
	return daten()["missionen"].get(name_, {})


## Traegt ein Ergebnis ein. Liefert, was sich verbessert hat: neuer Rekord, Belohnung samt Bonus.
func abschliessen(name_: String, punkte: int, medaille: int, lohn: int, gefunden: Array) -> Dictionary:
	var m: Dictionary = mission(name_)
	var erstes_mal := m.is_empty()
	var aus := {"rekord": punkte > int(m.get("punkte", 0)), "alt": int(m.get("punkte", 0)), "lohn": lohn + (500 if erstes_mal else 0), "erstes_mal": erstes_mal}
	daten()["missionen"][name_] = {"punkte": maxi(punkte, aus["alt"]), "medaille": maxi(medaille, int(m.get("medaille", 0))), "mal": int(m.get("mal", 0)) + 1}
	daten()["guthaben"] += aus["lohn"]
	for e: String in gefunden:
		if not e in daten()["entdeckungen"]:
			daten()["entdeckungen"].append(e)
	daten()["sicherung"].erase(name_)
	sichern()
	return aus


func zwischenstand(name_: String) -> Dictionary:
	return daten()["sicherung"].get(name_, {})


func zwischenstand_setzen(name_: String, stand: Dictionary) -> void:
	if stand.is_empty():
		daten()["sicherung"].erase(name_)
	else:
		daten()["sicherung"][name_] = stand.duplicate(true)
	sichern()

extends Node
## Dauerhafter Fortschritt: geschaffte Missionen, Entdeckungen, gewaehltes Schiff und die Stelle, an der eine Mission weitergeht.
## Gespeichert wird bei jeder Aenderung. Der Aufbau kennt schon mehrere Profile, die Auswahl folgt mit der Karriere.

const DATEI := "user://spielstand.txt"
const _LEER := {"missionen": {}, "entdeckungen": [], "sicherung": {}, "schiff": "pionier", "lacke": {}}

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
				_auffrischen(p)
			profil = clampi(int(w.get("profil", 0)), 0, profile.size() - 1)
			return


## Bis 0.1.51 gab es Punkte, Medaillen, Credits und gekaufte Schiffe. Davon bleiben nur die Lackierungen.
func _auffrischen(p: Dictionary) -> void:
	p.merge(_LEER.duplicate(true))
	for id: String in p.get("schiffe", {}):
		p["lacke"][id] = int(p["schiffe"][id].get("lack", 0))
	p.erase("schiffe")
	p.erase("guthaben")
	for m: Dictionary in p["missionen"].values():
		m.erase("punkte")
		m.erase("medaille")
	if not p["schiff"] in Schiffe.LISTE:
		p["schiff"] = "pionier"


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


## Merkt sich eine geschaffte Mission. Liefert, ob es das erste Mal war.
func abschliessen(name_: String, gefunden: Array) -> bool:
	var m := mission(name_)
	daten()["missionen"][name_] = {"mal": int(m.get("mal", 0)) + 1}
	for e: String in gefunden:
		if not e in daten()["entdeckungen"]:
			daten()["entdeckungen"].append(e)
	daten()["sicherung"].erase(name_)
	sichern()
	return m.is_empty()


func zwischenstand(name_: String) -> Dictionary:
	return daten()["sicherung"].get(name_, {})


func zwischenstand_setzen(name_: String, stand: Dictionary) -> void:
	if stand.is_empty():
		daten()["sicherung"].erase(name_)
	else:
		daten()["sicherung"][name_] = stand.duplicate(true)
	sichern()


# ---------------------------------------------------------------- Schiffe

func schiff() -> String:
	return daten()["schiff"]


func schiff_waehlen(id: String) -> void:
	daten()["schiff"] = id
	sichern()


func lack(id: String) -> int:
	return daten()["lacke"].get(id, 0)


func lackieren(id: String, nr: int) -> void:
	daten()["lacke"][id] = nr
	sichern()

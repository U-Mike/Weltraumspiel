class_name Orbitflug
extends Flugwelt
## Uebungsrunde im Erdorbit: aus der Station hinaus und durch 18 Ringe.

const RINGE := 18
const METEORE_BEI := [5, 10, 14]

var _station: MeshInstance3D


func _schauplatz() -> void:
	_station = _netz("station", {"oberflaeche": load("res://grafik/oberflaeche.png"), "streulicht": 0.05}, self)
	strecke = Strecke.new()
	add_child(strecke)
	strecke.zufallskurs(Vector3(0, -4, -150), RINGE, _keim)
	_kurs_verbinden()


func vorspann_ueberspringen() -> void:
	super()
	if ort.z > -90.0:
		ort = Vector3(0, 0, -90)


func _ablauf(_delta: float) -> void:
	_station.visible = ort.length() < 900.0
	_station.rotation.z = zeit * 0.03
	fertig = strecke.fertig()


func _ring(nr: int, wo: Vector3) -> void:
	super(nr, wo)
	if nr in METEORE_BEI:
		_meteore()


func begruessung() -> Array:
	return [["", "ERDORBIT"], ["", "Flieg durch die %d Ringe" % RINGE],
		["", Eingabe.stick_hilfe()], ["", "LT: Boost   RT: Laser   RB: Impulswelle   LB: Ansicht"]] if Eingabe.controller else [["", "ERDORBIT"], ["", "Flieg durch die %d Ringe" % RINGE],
		["", "Steuerkreuz lenkt.   Der Laser feuert von allein." if Einstellungen.autofeuer else "Steuerkreuz lenkt.   OK schießt."],
		["", "OK halten: Boost" + ("      OK kurz: Impulswelle" if Einstellungen.autofeuer else "")]] + ([["", "Hoch oder Runter lange halten: Looping"]] if Einstellungen.freier_flug else [])


func auftrag() -> String:
	return "" if strecke.fertig() else "Flieg durch den hellen Ring"


func anzeige() -> Array[String]:
	return ["Freier Flug" if strecke.fertig() else "Ring  %d / %d" % [strecke.naechster + 1, RINGE], ""]


func ergebnis() -> Dictionary:
	var bonus := maxi(0, roundi((125.0 - flugzeit) * 20.0))
	punkte += bonus
	var m := 3 if punkte >= 18000 and strecke.treffer >= 16 else (2 if punkte >= 9000 and strecke.treffer >= 13 else (1 if strecke.treffer >= 9 else 0))
	return {"titel": "Orbit-Runde", "medaille": m, "rekord_name": "rekord",
		"zeilen": [["Ringe", "%d von %d" % [strecke.treffer, RINGE]], ["Asteroiden", str(asteroiden)], ["Kristalle", str(kristalle)],
			["Bester Combo", "x%d" % bester_combo], ["Zeit", "%d s   (Bonus %d)" % [roundi(flugzeit), bonus]]]}


## Kamerafahrt am Anfang: Das Schiff verlaesst die Station, dann schwenkt der Blick zur Erde.
func _vorspann(ende: Transform3D) -> Transform3D:
	var platz := Vector3(-22, 9, -66)
	var schau := Transform3D(Basis.looking_at((ort + Vector3(0, 0, -6) - platz).normalized()), platz)
	var a := smoothstep(2.6, 6.0, zeit)
	return Transform3D(Basis(schau.basis.get_rotation_quaternion().slerp(ende.basis.get_rotation_quaternion(), a)), schau.origin.lerp(ende.origin, a))

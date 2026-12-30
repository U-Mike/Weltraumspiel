class_name Bericht
extends RefCounted
## Alle Diagnosewerte als einfacher Text, zum Kopieren am Handy oder PC.


static func text(haupt: Haupt) -> String:
	var z := PackedStringArray()
	var e := haupt.ergebnisse
	var g := Geraet.geraet()
	z.append("WELTRAUMSPIEL DIAGNOSE %s" % g.get("version", "?"))
	_abschnitt(z, "GERAET", g)
	_abschnitt(z, "GRAFIK", Geraet.grafikchip())
	z.append("\n[BILDSCHIRM]")
	var bild := haupt.get_window().size
	z.append("App-Bild: %d x %d, Ausgabe %s, Tiefe %d, Augen %s" % [bild.x, bild.y, "3D" if Einstellungen.stereo else "2D",
		Einstellungen.tiefe, "getauscht" if Einstellungen.augen_tauschen else "normal"])
	for a: Dictionary in Geraet.anzeigen().get("anzeigen", []):
		z.append(JSON.stringify(a))
	z.append("Protokoll:")
	z.append_array(PackedStringArray(haupt.protokoll))
	z.append("\n[BRILLE UND USB]")
	var v := Geraet.viture()
	z.append("VITURE: %s" % (v if v != "" else "nicht erkannt"))
	_liste(z, Geraet.usb().get("geraete", []))
	z.append("\n[EINGABEGERAETE]")
	_liste(z, Geraet.eingabegeraete().get("geraete", []))
	z.append("\n[TASTEN] gleichzeitig hoechstens %d" % int(e.get("tasten_gleichzeitig", 0)))
	var tasten: Dictionary = e.get("tasten", {})
	for code: int in tasten:
		var t: Dictionary = tasten[code]
		z.append("%s Code %d, Scancode %d, laengster Druck %.1f s, Wiederholungen %d, %s" % [
			t["name"], code, t["scan"], t["lang"], int(t.get("wiederholung", 0)), t["geraet"]])
	if tasten.is_empty():
		z.append("nicht getestet")
	if e.has("controller"):
		var c: Dictionary = e["controller"]
		z.append("\n[CONTROLLER] %s, Mode %d" % [c["name"], Einstellungen.stick_mode])
		for i in 6:
			z.append("%s: %.2f bis %.2f" % [["links x", "links y", "rechts x", "rechts y", "LT", "RT"][i], c["min"][i], c["max"][i]])
	z.append("\n[SENSOREN]")
	_liste(z, Geraet.sensoren().get("sensoren", []))
	if e.has("sensor_min"):
		var namen := ["Beschleunigung", "Drehrate", "Schwerkraft"]
		for i in 3:
			var teile := PackedStringArray()
			for k in 3:
				teile.append("%s %.2f bis %.2f" % ["xyz"[k], e["sensor_min"][i * 3 + k], e["sensor_max"][i * 3 + k]])
			z.append("%s: %s" % [namen[i], ", ".join(teile) if e["sensor_daten"][i] else "keine Daten"])
	else:
		z.append("Sensorseite nicht geoeffnet")
	z.append("Air-Mouse: %s" % e.get("zeiger", "nichts empfangen"))
	z.append("\n[LEISTUNG]")
	for w: Array in e.get("leistung", []):
		z.append("%s: %.1f Bilder/s, zaeh %.1f, max %.0f ms" % w.slice(0, 4) + (", Zeichnen %.1f ms" % w[4] if w.size() > 4 else "") + (", Spiel %.1f ms" % w[6] if w.size() > 6 else ""))
	if not e.has("leistung"):
		z.append("nicht getestet")
	z.append("\n[KARRIERE] Guthaben %d, Schiff %s, Schwierigkeit %d" % [Spielstand.daten()["guthaben"], Spielstand.daten()["schiff"], Einstellungen.schwierigkeit])
	for id in Karriere.LISTE:
		var m := Spielstand.mission(id)
		var s := Spielstand.zwischenstand(id)
		if not m.is_empty() or not s.is_empty():
			z.append("%s: Medaille %d, %d Punkte, %d mal geschafft%s" % [id, int(m.get("medaille", 0)), int(m.get("punkte", 0)), int(m.get("mal", 0)), "" if s.is_empty() else ", offen ab Abschnitt %d" % (int(s.get("abschnitt", 0)) + 1)])
	z.append("\n[FLUEGE] Rekord %d" % int(e.get("rekord", 0)))
	for f: String in e.get("fluege", []):
		z.append(f)
	z.append("Waermestufe: %d" % Geraet.waermestufe())
	return "\n".join(z)


static func _abschnitt(z: PackedStringArray, titel: String, werte: Dictionary) -> void:
	z.append("\n[%s]" % titel)
	for k: String in werte:
		var w: Variant = werte[k]
		if w is float and w == floorf(w):
			w = int(w)
		z.append("%s: %s" % [k, w])


static func _liste(z: PackedStringArray, liste: Array) -> void:
	if liste.is_empty():
		z.append("keine")
	for x: Dictionary in liste:
		z.append(JSON.stringify(x))

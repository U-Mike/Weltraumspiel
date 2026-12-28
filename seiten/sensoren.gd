extends Seite
## Prueft, ob Apps die Bewegungssensoren lesen koennen oder nur den Mauszeiger bekommen.

const FELD := Vector2(1480, 640)
const FELD_RADIUS := 230.0
## So weit muss man zeigen, um den Rand des Felds zu erreichen.
const FELD_WINKEL := deg_to_rad(25.0)

var _werte: Array[Label] = []
var _urteil: Label
var _zeiger_wert: Label
var _punkt: ColorRect
var _neigung := Neigung.new()
var _zeit := 0.0
var _letzte := PackedFloat32Array()
var _zeiger_anzahl := 0


func start() -> void:
	kopf("Sensoren und Neigen", "Nach oben, unten, links, rechts zeigen und kippen.     OK: Mitte setzen     Zurück: Menü")
	var liste: Array = Geraet.sensoren().get("sensoren", [])
	var namen := PackedStringArray()
	for s: Dictionary in liste:
		namen.append(str(s.get("name", "?")))
	haupt.ergebnisse["sensoren_namen"] = namen
	zeile(0, "Gemeldete Sensoren", "%d" % namen.size(), jafarbe(namen.size() > 0))
	text(", ".join(namen) if namen.size() > 0 else "keine", Vector2(RAND, 230), 32, BLASS, 1700).max_lines_visible = 2
	_werte.append(zeile(0, "Beschleunigung", "-", TEXT, 350))
	_werte.append(zeile(1, "Drehrate", "-", TEXT, 350))
	_werte.append(zeile(2, "Schwerkraft", "-", TEXT, 350))
	_zeiger_wert = zeile(3, "Air-Mouse / Zeiger", "noch nichts empfangen", BLASS, 350)
	_urteil = text("", Vector2(RAND, 700), 48, TEXT, 1050)
	for i in 2:
		var r := ColorRect.new()
		r.color = Color(0.25, 0.45, 0.6, 0.7)
		r.size = Vector2(FELD_RADIUS * 2, 4) if i == 0 else Vector2(4, FELD_RADIUS * 2)
		r.position = FELD - r.size / 2.0 + Vector2(0, 80)
		add_child(r)
	_punkt = ColorRect.new()
	_punkt.size = Vector2(110, 26)
	_punkt.pivot_offset = _punkt.size / 2.0
	_punkt.color = AKZENT
	add_child(_punkt)
	_letzte = Geraet.sensorwerte()
	Geraet.sensoren_starten()
	Geraet.zeiger.connect(_zeiger)
	_auswerten(1.0)


func ende() -> void:
	Geraet.sensoren_stoppen()
	Geraet.zeiger.disconnect(_zeiger)


func aktion(n: String) -> void:
	if n == "ok":
		_neigung.mitte_setzen()
	else:
		super(n)


func _process(delta: float) -> void:
	var w := Geraet.sensorwerte()
	_grenzen(w)
	_neigung.schritt(w, delta)
	var z := _neigung.zeigen / FELD_WINKEL
	var ziel := Vector2(clampf(z.x, -1, 1), clampf(-z.y, -1, 1)) * FELD_RADIUS
	_punkt.rotation = _neigung.kippen
	_punkt.position = FELD + Vector2(0, 80) + ziel - _punkt.size / 2.0
	haupt.stereo.ui_neu()
	_zeit += delta
	if _zeit >= 0.5:
		_auswerten(_zeit)
		_zeit = 0.0


## Merkt sich die kleinsten und groessten Werte, damit der Bericht zeigt, ob sich beim Neigen etwas tat.
func _grenzen(w: PackedFloat32Array) -> void:
	var e := haupt.ergebnisse
	var daten := [w[9] > 0.0, w[10] > 0.0, w[11] > 0.0]
	if not e.has("sensor_min") or e["sensor_daten"] != daten:
		e["sensor_min"] = w.slice(0, 9)
		e["sensor_max"] = w.slice(0, 9)
		e["sensor_daten"] = daten
	for i in 9:
		e["sensor_min"][i] = minf(e["sensor_min"][i], w[i])
		e["sensor_max"][i] = maxf(e["sensor_max"][i], w[i])


func _auswerten(dauer: float) -> void:
	var w := Geraet.sensorwerte()
	var raten := [0.0, 0.0, 0.0]
	for i in 3:
		raten[i] = maxf(0.0, (w[9 + i] - _letzte[9 + i]) / dauer)
		var lebt: bool = w[9 + i] > 0.0
		_werte[i].text = "x %6.2f   y %6.2f   z %6.2f     %d / s" % [w[i * 3], w[i * 3 + 1], w[i * 3 + 2], roundi(raten[i])] if lebt else "keine Daten"
		_werte[i].add_theme_color_override("font_color", GUT if lebt else SCHLECHT)
	_letzte = w
	haupt.ergebnisse["beschleunigung"] = w[9] > 0.0
	haupt.ergebnisse["drehrate"] = w[10] > 0.0
	if w[9] > 0.0 or w[11] > 0.0:
		_urteil.text = "Sensoren liefern Daten.\nFolgt der Balken deiner Bewegung?"
		_urteil.add_theme_color_override("font_color", GUT)
	elif w[10] > 0.0:
		_urteil.text = "Nur die Drehrate kommt an.\nÄndert sie sich beim Drehen?"
		_urteil.add_theme_color_override("font_color", GUT)
	elif _zeiger_anzahl > 0:
		_urteil.text = "Nur die Air-Mouse kommt an, keine Sensorwerte."
		_urteil.add_theme_color_override("font_color", WARNUNG)
	else:
		_urteil.text = "Bisher keine Bewegungsdaten.\nBitte auch die Air-Mouse einschalten."
		_urteil.add_theme_color_override("font_color", WARNUNG)
	haupt.stereo.ui_neu()


func _zeiger(art: String, x: float, y: float, _w: int, quelle: int, gname: String) -> void:
	_zeiger_anzahl += 1
	haupt.ergebnisse["zeiger"] = gname
	_zeiger_wert.text = "%s  x %d  y %d  0x%X  %s" % [art, int(x), int(y), quelle, gname]
	_zeiger_wert.add_theme_color_override("font_color", GUT)

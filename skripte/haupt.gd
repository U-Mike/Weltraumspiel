class_name Haupt
extends Node
## Startet die App, verwaltet Seiten und die 3D-Ausgabe.

const MENUE := preload("res://seiten/hauptmenue.gd")
const UPDATE := preload("res://seiten/update.gd")
const DIAGNOSE := preload("res://seiten/diagnose.gd")
const KARTE := preload("res://seiten/karte.gd")
const OPTIONEN := preload("res://seiten/optionen.gd")

var stereo: Stereo
var seite: Seite
## Ergebnisse der Tests, fuer die Uebersicht.
var ergebnisse := {}
## Protokoll der Bildschirmwechsel mit Uhrzeit.
var protokoll: Array[String] = []
var menue_wahl := 0
## Welcher Planet im Hauptmenue zu sehen ist: der zuletzt besuchte.
var menue_ort := "erde"
var diagnose_wahl := 0
## Auf welcher Zeile die Einstellungen zuletzt standen.
var optionen_wahl := 0
## Zuletzt gewaehlter Ort auf der Karrierekarte.
var karte_wahl := ""

const ERGEBNIS_DATEI := "user://ergebnisse.txt"
var _war_doppelbreit := false


func _ready() -> void:
	_ergebnisse_laden()
	UPDATE.aufraeumen()
	stereo = Stereo.new()
	add_child(stereo)
	Brille.abgleichen()
	Eingabe.aktion.connect(func(n: String) -> void: seite.aktion(n))
	Geraet.anzeige_geaendert.connect(_anzeige_geaendert)
	get_window().size_changed.connect(_fenster_geaendert)
	protokollieren("Start, Bild %s" % _fenstertext())
	_fenster_geaendert()
	menue()
	await RenderingServer.frame_post_draw
	print("APP-BEREIT")


func menue() -> void:
	oeffnen(MENUE.new())


func karte() -> void:
	oeffnen(KARTE.new())


func optionen() -> void:
	oeffnen(OPTIONEN.new())


func diagnose() -> void:
	oeffnen(DIAGNOSE.new())


func oeffnen(neu: Seite) -> void:
	if seite != null:
		seite.ende()
		seite.set_process(false) # queue_free wirkt erst am Ende des Bildes.
		ergebnisse_sichern()
		seite.queue_free()
	Eingabe.verwerfen()
	seite = neu
	seite.haupt = self
	stereo.szene_an = false
	stereo.augen_erzwingen = 0
	stereo.global_transform = Transform3D.IDENTITY
	stereo.stimmung(0.0, 0.0)
	stereo.schleier(0.0)
	stereo.ui_streifen = []
	stereo.ui_wurzel.add_child(seite)
	seite.start()
	stereo.ui_neu()
	_seite_melden(neu)


## Meldung im Android-Protokoll, sobald die Seite wirklich zu sehen ist (fuer den Emulatortest).
func _seite_melden(s: Seite) -> void:
	for i in 8:
		await RenderingServer.frame_post_draw
	if is_instance_valid(s) and s == seite:
		print("SEITE-SICHTBAR %s" % s.get_script().resource_path.get_file().get_basename())


## Ergebnisse ueberstehen so auch einen Neustart der App.
func ergebnisse_sichern() -> void:
	var d := FileAccess.open(ERGEBNIS_DATEI, FileAccess.WRITE)
	if d != null:
		d.store_string(var_to_str(ergebnisse))


func _ergebnisse_laden() -> void:
	if FileAccess.file_exists(ERGEBNIS_DATEI):
		var w: Variant = str_to_var(FileAccess.get_file_as_string(ERGEBNIS_DATEI))
		if w is Dictionary:
			ergebnisse = w


func protokollieren(t: String) -> void:
	protokoll.append("%s  %s" % [Time.get_time_string_from_system(), t])
	if protokoll.size() > 30:
		protokoll.pop_front()


func _fenstertext() -> String:
	var g := get_window().size
	return "%d x %d" % [g.x, g.y]


func _anzeige_geaendert(art: String, id: int) -> void:
	var modus := "-"
	for a: Dictionary in Geraet.anzeigen().get("anzeigen", []):
		if int(a.get("id", -1)) == id:
			modus = str(a.get("modus", "-"))
	var eintrag := "Bildschirm %d %s: %s" % [id, art.replace("geaendert", "geändert"), modus]
	# Android meldet oft mehrfach dasselbe, das wuerde das Protokoll fluten.
	if protokoll.is_empty() or not protokoll[-1].ends_with(eintrag):
		protokollieren(eintrag)


## Schaltet beim Wechsel auf das doppelt breite 3D-Format von allein um.
## Meldet das Geraet weiter 1920x1080, bleibt es beim Umschalten im Menue.
func _fenster_geaendert() -> void:
	var g := get_window().size
	if g.y <= 0:
		return
	var doppelbreit := float(g.x) / float(g.y) > 3.0
	if doppelbreit != _war_doppelbreit:
		_war_doppelbreit = doppelbreit
		Einstellungen.stereo = doppelbreit
		Einstellungen.speichern()
		protokollieren("Bild jetzt %s, 3D %s" % [_fenstertext(), "an" if doppelbreit else "aus"])
	stereo.ui_neu()

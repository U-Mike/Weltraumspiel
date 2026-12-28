class_name Stereo
extends Node3D
## Zwei parallele Kameras mit verschobenem Frustum (nicht nach innen gedreht).
##
## Jedes Auge wird immer in 16:9 gerendert und erst bei der Ausgabe in seine
## Bildhaelfte eingepasst. Dadurch stimmt das Bild bei 1920x1080 (Haelften
## gestaucht, die Brille zieht sie wieder auseinander) und bei 3840x1080.
##
## Dieser Knoten selbst ist der Kopf: Position und Drehung setzt die Szene.

## Aufloesungen je Auge, von sparsam bis scharf.
const STUFEN: Array[Vector2i] = [
	Vector2i(640, 360), Vector2i(800, 450), Vector2i(960, 540), Vector2i(1120, 630),
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
const UI_GROESSE := Vector2i(1920, 1080)
## Sichtlayer, die nur ein Auge sieht (fuer das Testbild).
const LAYER_NUR_LINKS := 1 << 18
const LAYER_NUR_RECHTS := 1 << 19

## Senkrechtes Sichtfeld in Grad.
var sichtfeld := 50.0:
	set(w):
		sichtfeld = w
		_kameras_stellen()
## Entfernung, in der Objekte genau in der Bildebene liegen.
var bildebene := 12.0:
	set(w):
		bildebene = w
		_kameras_stellen()
var nah := 0.2
var fern := 6000.0
var stufe := 4:
	set(w):
		stufe = clampi(w, 0, STUFEN.size() - 1)
		_groesse_setzen()
var msaa := Viewport.MSAA_DISABLED:
	set(w):
		msaa = w
		for v in _augen:
			v.msaa_3d = w
## Erzwingt fuer den Leistungstest eine Augenzahl. 0 = nach Einstellung.
var augen_erzwingen := 0:
	set(w):
		augen_erzwingen = w
		anwenden()
var szene_an := false:
	set(w):
		szene_an = w
		anwenden()

var ui_wurzel: Control
var _augen: Array[SubViewport] = []
var _kameras: Array[Camera3D] = []
var _ui: SubViewport
var _ausgabe: ColorRect
var _material: ShaderMaterial
var _ui_bilder := 3


func _ready() -> void:
	process_priority = 100 # Erst bewegt sich die Szene, dann folgen die Augen.
	for i in 2:
		var v := SubViewport.new()
		v.name = "AugeLinks" if i == 0 else "AugeRechts"
		v.size = STUFEN[stufe]
		v.positional_shadow_atlas_size = 0
		v.gui_disable_input = true
		add_child(v)
		var k := Camera3D.new()
		k.projection = Camera3D.PROJECTION_FRUSTUM
		k.keep_aspect = Camera3D.KEEP_HEIGHT
		k.cull_mask = 0xFFFFF & ~(LAYER_NUR_RECHTS if i == 0 else LAYER_NUR_LINKS)
		v.add_child(k)
		k.make_current()
		_augen.append(v)
		_kameras.append(k)

	_ui = SubViewport.new()
	_ui.size = UI_GROESSE
	_ui.transparent_bg = true
	_ui.disable_3d = true
	_ui.gui_disable_input = true
	add_child(_ui)
	ui_wurzel = Control.new()
	ui_wurzel.size = Vector2(UI_GROESSE)
	_ui.add_child(ui_wurzel)

	_material = ShaderMaterial.new()
	_material.shader = load("res://shader/ausgabe.gdshader")
	_material.set_shader_parameter("auge_links", _augen[0].get_texture())
	_material.set_shader_parameter("auge_rechts", _augen[1].get_texture())
	_material.set_shader_parameter("oberflaeche", _ui.get_texture())
	var ebene := CanvasLayer.new()
	add_child(ebene)
	_ausgabe = ColorRect.new()
	_ausgabe.material = _material
	_ausgabe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ausgabe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(_ausgabe)

	get_viewport().disable_3d = true
	Einstellungen.geaendert.connect(anwenden)
	anwenden()


## Uebernimmt die Einstellungen. Nach jeder Aenderung aufrufen.
func anwenden() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("stereo", Einstellungen.stereo)
	_material.set_shader_parameter("tauschen", Einstellungen.augen_tauschen)
	_material.set_shader_parameter("szene", szene_an)
	# Oberflaeche leicht hinter der Bildebene: entspannter als davor.
	_material.set_shader_parameter("ui_tiefe", Einstellungen.parallaxe() * 0.25)
	var zwei := zwei_augen()
	_augen[0].render_target_update_mode = SubViewport.UPDATE_ALWAYS if szene_an else SubViewport.UPDATE_DISABLED
	_augen[1].render_target_update_mode = SubViewport.UPDATE_ALWAYS if szene_an and zwei else SubViewport.UPDATE_DISABLED
	# Wird nur ein Auge gerendert, zeigen beide Haelften dasselbe Bild.
	_material.set_shader_parameter("auge_rechts", _augen[1 if zwei else 0].get_texture())
	_kameras_stellen()
	ui_neu()


func zwei_augen() -> bool:
	return augen_erzwingen == 2 or (augen_erzwingen == 0 and Einstellungen.stereo)


## Augenabstand in Szeneneinheiten, passend zur gewuenschten Parallaxe.
func augenabstand() -> float:
	return Einstellungen.parallaxe() * 2.0 * bildebene * tan(deg_to_rad(sichtfeld) / 2.0) * 16.0 / 9.0


func kamera(auge: int) -> Camera3D:
	return _kameras[auge]


func aufloesung() -> Vector2i:
	return STUFEN[stufe]


## Muss nach jeder Aenderung der Oberflaeche gerufen werden. Sie wird nur dann
## neu gezeichnet, das spart Leistung.
func ui_neu() -> void:
	_ui_bilder = 3


func _kameras_stellen() -> void:
	if _kameras.is_empty():
		return
	var abstand := augenabstand() if zwei_augen() else 0.0
	for i in 2:
		var seite := -0.5 if i == 0 else 0.5
		var x := seite * abstand
		var hoehe := 2.0 * nah * tan(deg_to_rad(sichtfeld) / 2.0)
		_kameras[i].set_frustum(hoehe, Vector2(-x * nah / bildebene, 0.0), nah, fern)
		_kameras[i].global_transform = global_transform.translated_local(Vector3(x, 0.0, 0.0))


func _groesse_setzen() -> void:
	for v in _augen:
		v.size = STUFEN[stufe]


func _process(_delta: float) -> void:
	if szene_an:
		_kameras_stellen()
	if _ui_bilder > 0:
		_ui_bilder -= 1
		_ui.render_target_update_mode = SubViewport.UPDATE_ONCE

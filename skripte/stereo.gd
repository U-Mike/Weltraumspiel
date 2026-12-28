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
var nah := 0.5
var fern := 9000.0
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
var _stimmung := Vector2.ZERO
var _schleier := 0.0
## Streifen, aus denen das Endbild besteht, und ihre Materialien je Haelfte und Art.
var _streifen: Array[ColorRect] = []
var _ebene: CanvasLayer
var _materialien := {}
var _ui_bilder := 3
## Im Flug wird die Oberflaeche sparsamer gezeichnet (1280 x 720).
var ui_klein := false:
	set(w):
		ui_klein = w
		_ui.size = UI_GROESSE * 2 / 3 if w else UI_GROESSE
		_ui.size_2d_override = UI_GROESSE if w else Vector2i.ZERO
		_ui.size_2d_override_stretch = w
		ui_neu()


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

	_ebene = CanvasLayer.new()
	add_child(_ebene)
	get_viewport().size_changed.connect(_ausgabe_bauen)
	direkt = Einstellungen.schnelle_ausgabe

	get_viewport().disable_3d = true
	Einstellungen.geaendert.connect(anwenden)
	anwenden()


## Uebernimmt die Einstellungen. Nach jeder Aenderung aufrufen.
func anwenden() -> void:
	if _ebene == null:
		return
	var zwei := zwei_augen()
	_augen[0].render_target_update_mode = SubViewport.UPDATE_ALWAYS if szene_an else SubViewport.UPDATE_DISABLED
	_augen[1].render_target_update_mode = SubViewport.UPDATE_ALWAYS if szene_an and zwei else SubViewport.UPDATE_DISABLED
	_ausgabe_bauen()
	_kameras_stellen()
	ui_neu()


func zwei_augen() -> bool:
	return augen_erzwingen == 2 or (augen_erzwingen == 0 and Einstellungen.stereo)


## Augenabstand in Szeneneinheiten, passend zur gewuenschten Parallaxe.
func augenabstand() -> float:
	return Einstellungen.parallaxe() * 2.0 * bildebene * tan(deg_to_rad(sichtfeld) / 2.0) * 16.0 / 9.0


## Zeichnet das Endbild ohne Umweg direkt auf den Schirm (nur Android). Spart am Geraet rund 10 ms je Bild.
var direkt := false:
	set(w):
		if w == direkt or not OS.has_feature("android"):
			return
		direkt = w
		RenderingServer.viewport_set_render_direct_to_screen(get_viewport().get_viewport_rid(), w)
		_ausgabe_bauen()

## Waagerechte Streifen (oben, unten als Anteil der Bildhoehe), in denen die Oberflaeche etwas zeigt.
## Leer = ueberall. Alles andere wird ohne Oberflaeche und damit billiger gezeichnet.
var ui_streifen: Array[Vector2] = []:
	set(w):
		if w != ui_streifen:
			ui_streifen = w
			_ausgabe_bauen()


func _material_fuer(haelfte: int, ui: bool) -> ShaderMaterial:
	var name_ := "%d%s%s" % [haelfte, szene_an, ui]
	if not _materialien.has(name_):
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		var kopf := ("#define MIT_SZENE\n" if szene_an else "") + ("#define MIT_UI\n" if ui else "")
		m.shader.code = (load("res://shader/ausgabe.gdshader") as Shader).code.replace("render_mode", kopf + "render_mode")
		m.set_shader_parameter("oberflaeche", _ui.get_texture())
		_materialien[name_] = m
	return _materialien[name_]


func _ausgabe_bauen() -> void:
	if _ebene == null:
		return
	var gr := get_viewport().get_visible_rect().size
	var haelften := 2 if Einstellungen.stereo else 1
	# Streifen mit und ohne Oberflaeche im Wechsel von oben nach unten: [oben, unten, mit]
	var reihen := []
	var y := 0.0
	for b in ui_streifen:
		reihen.append([y, b.x, false])
		reihen.append([b.x, b.y, true])
		y = b.y
	reihen.append([y, 1.0, ui_streifen.is_empty()])
	var nr := 0
	for h in haelften:
		var auge := 1 - h if Einstellungen.augen_tauschen else h
		for z: Array in reihen:
			if _streifen.size() <= nr:
				var neu := ColorRect.new()
				neu.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_ebene.add_child(neu)
				_streifen.append(neu)
			var m := _material_fuer(h, z[2])
			# Wird nur ein Auge gerendert, zeigen beide Haelften dasselbe Bild.
			m.set_shader_parameter("szene", _augen[auge if zwei_augen() else 0].get_texture())
			m.set_shader_parameter("schirm", Vector2.ONE / gr)
			m.set_shader_parameter("teil", Vector2(haelften, h))
			# Oberflaeche leicht hinter der Bildebene: entspannter als davor.
			m.set_shader_parameter("versatz", (0.5 - auge) * Einstellungen.parallaxe() * 0.25 if haelften == 2 else 0.0)
			m.set_shader_parameter("stimmung", _stimmung)
			m.set_shader_parameter("schleier", _schleier)
			m.set_shader_parameter("kopfueber", direkt)
			var k := _streifen[nr]
			nr += 1
			k.visible = true
			k.material = m
			# Bei direkter Ausgabe entfaellt Godots abschliessendes Umdrehen, also andersherum stapeln.
			var oben := roundf((1.0 - (z[1] as float) if direkt else z[0]) * gr.y)
			var unten := roundf((1.0 - (z[0] as float) if direkt else z[1]) * gr.y)
			k.position = Vector2(h * gr.x / haelften, oben)
			k.size = Vector2(gr.x / haelften, unten - oben)
	for i in range(nr, _streifen.size()):
		_streifen[i].visible = false


func messen(an: bool) -> void:
	for v in _augen:
		RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), an)


## Zeit fuer beide Augen in ms: x = Prozessor, y = Grafikchip (0, wenn das Geraet es nicht meldet).
func zeichenzeit() -> Vector2:
	var z := Vector2.ZERO
	for i in (2 if zwei_augen() else 1):
		var r := _augen[i].get_viewport_rid()
		z += Vector2(RenderingServer.viewport_get_measured_render_time_cpu(r), RenderingServer.viewport_get_measured_render_time_gpu(r))
	return z


func kamera(auge: int) -> Camera3D:
	return _kameras[auge]


func aufloesung() -> Vector2i:
	return STUFEN[stufe]


## Muss nach jeder Aenderung der Oberflaeche gerufen werden. Sie wird nur dann
## neu gezeichnet, das spart Leistung.
func ui_neu(bilder := 3) -> void:
	_ui_bilder = maxi(_ui_bilder, bilder)


## Randabdunklung und Sonnenblendung, je 0 bis 1.
func stimmung(rand: float, blendung: float) -> void:
	var neu := Vector2(snappedf(rand, 0.01), snappedf(blendung, 0.005))
	if neu != _stimmung:
		_stimmung = neu
		for m: ShaderMaterial in _materialien.values():
			m.set_shader_parameter("stimmung", neu)


## 1 = Bild ganz schwarz, 0 = normal.
func schleier(w: float) -> void:
	_schleier = w
	for m: ShaderMaterial in _materialien.values():
		m.set_shader_parameter("schleier", w)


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

class_name Bildfeld
extends Control
## Grosses Bild eines Ziels. Es wird im Hintergrund geladen, damit das Blaettern nicht stockt. Bis dahin steht dort das kleine.

const BEHALTEN := 8

var hinweis := ""
var _name := ""
var _lager := {}
var _bestellt := {}
var _sammel: Texture2D = load("res://grafik/ziele.webp")


func _init(ort: Rect2) -> void:
	position = ort.position
	size = ort.size


func zeigen(name_: String, hinweis_ := "") -> void:
	hinweis = hinweis_
	_name = name_
	vorladen(name_)
	nachsehen()
	queue_redraw()


func vorladen(name_: String) -> void:
	if not _lager.has(name_) and not _bestellt.has(name_):
		_bestellt[name_] = true
		ResourceLoader.load_threaded_request(Zielbild.pfad(name_))


## true: Das gezeigte Bild ist gerade fertig geworden.
func nachsehen() -> bool:
	var neu := false
	for n: String in _bestellt.keys():
		var s := ResourceLoader.load_threaded_get_status(Zielbild.pfad(n))
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_bestellt.erase(n)
		if s != ResourceLoader.THREAD_LOAD_LOADED:
			continue
		_lager[n] = ResourceLoader.load_threaded_get(Zielbild.pfad(n))
		neu = neu or n == _name
	for n: String in _lager.keys():
		if _lager.size() > BEHALTEN and n != _name:
			_lager.erase(n)
	if neu:
		queue_redraw()
	return neu


func fertig() -> bool:
	return _lager.has(_name)


func _exit_tree() -> void:
	# Was noch unterwegs ist, muss abgeholt werden, sonst bleibt es im Speicher.
	for n: String in _bestellt:
		ResourceLoader.load_threaded_get(Zielbild.pfad(n))
	_bestellt.clear()


func _draw() -> void:
	if _name == "":
		return
	var r := Rect2(Vector2.ZERO, size)
	if _lager.has(_name):
		draw_texture_rect(_lager[_name], r, false)
	else:
		draw_texture_rect_region(_sammel, r, Zielbild.feld(_name))
	draw_rect(r, Color(Seite.AKZENT, 0.55), false, 3.0)
	if hinweis != "":
		var schrift := get_theme_default_font()
		var gr := 28 if size.x > 700.0 else 22
		var b := schrift.get_string_size(hinweis, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
		draw_rect(Rect2(size.x - b - 34, size.y - gr - 24, b + 32, gr + 22), Color(0, 0, 0, 0.62))
		draw_string(schrift, Vector2(size.x - b - 18, size.y - 18), hinweis, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, Seite.WARNUNG if hinweis.contains("rfunden") or hinweis.contains("gemalt") else Seite.GUT)

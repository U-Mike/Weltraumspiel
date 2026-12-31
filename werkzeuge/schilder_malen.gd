extends Node
## Malt die Namen aller Himmelskoerper in ein Bild (grafik/schilder.png), weisse Schrift mit dunklem Rand.
## Aufruf: godot res://werkzeuge/schilder_malen.tscn
func _ready() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(1024, 1536)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var namen := Wegweiser.alle_namen()
	assert(namen.size() <= 120)
	for i in namen.size():
		var l := Label.new()
		l.text = namen[i]
		var gross := 38
		while l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x > 240.0:
			gross -= 1
		l.add_theme_font_size_override("font_size", gross)
		l.add_theme_constant_override("outline_size", 9)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(i % 4 * 256, i / 4 * 51)
		l.size = Vector2(256, 51)
		v.add_child(l)
		print("%d %s %d" % [i, l.text, gross])
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var b := v.get_texture().get_image()
	b.save_png("res://grafik/schilder.png")
	get_tree().quit()

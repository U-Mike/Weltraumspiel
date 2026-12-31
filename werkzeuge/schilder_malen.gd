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
		v.add_child(Wegweiser.schrift(namen[i], i))
		print("%d %s" % [i, namen[i]])
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var b := v.get_texture().get_image()
	b.save_png("res://grafik/schilder.png")
	get_tree().quit()

extends Node
## Schnelle Einzelbilder ohne Spielablauf, um Grafik zu beurteilen.
## Aufruf: godot res://werkzeuge/schau.tscn -- ZIELORDNER BEFEHL ...
## himmel:NAME | boden:HIMMEL:GELAENDE:x:hoehe:z:gier:nick | netz:NAME:entfernung:gier:nick[:lack]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var kam := Camera3D.new()
	kam.fov = 50.0
	kam.near = 0.3
	kam.far = 9500.0
	add_child(kam)
	kam.make_current()
	for b in a.slice(1):
		var t := b.split(":")
		var welt := Node3D.new()
		add_child(welt)
		var h := Himmel.new(t[1] if t[0] != "netz" else "mond")
		welt.add_child(h)
		var blick := Transform3D()
		if t[0] == "himmel":
			if t[1] == "saturn":
				blick = Saturnflug.fernblick(h, 0.0)
		elif t[0] == "boden":
			var g := Gelaende.new(t[2], load("res://skripte/flug/gelaende.gd").get("WERTE").get(t[2], {}))
			welt.add_child(g)
			var o := Vector3(float(t[3]), 0, float(t[5]))
			o.y = g.hoehe(o.x, o.z) + float(t[4])
			blick = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(t[7])), deg_to_rad(float(t[6])), 0)), o)
			g.folgen(o)
			h.folgen(o)
		else:
			var k := MeshInstance3D.new()
			k.mesh = load("res://netze/%s.res" % t[1])
			var w := {"oberflaeche": load("res://grafik/oberflaeche.png"), "streulicht": 0.10}
			if t.size() > 5:
				w.merge(load("res://skripte/schiffe.gd").lackwerte(t[5]))
			k.material_override = Himmel.material("netz", w)
			welt.add_child(k)
			var r := Basis.from_euler(Vector3(deg_to_rad(float(t[4])), deg_to_rad(float(t[3])), 0))
			blick = Transform3D(r, r * Vector3(0, 0, float(t[2])))
			h.visible = false
			RenderingServer.global_shader_parameter_set("sonne", Vector3(-0.6, 0.7, 0.4).normalized())
		kam.global_transform = blick
		h.sterne_folgen(blick.origin)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[0].path_join(b.replace(":", "_") + ".jpg"), 0.92)
		welt.queue_free()
		await get_tree().process_frame
	get_tree().quit()

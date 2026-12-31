extends SceneTree
## Wandelt die Rohdaten aus netze_erzeugen.py in Godot-Netze um.
## Aufruf: godot --headless -s res://werkzeuge/netze_bauen.gd -- ROHORDNER


func _init() -> void:
	var quelle: String = OS.get_cmdline_user_args()[0]
	for n in DirAccess.get_files_at(quelle):
		if not n.ends_with(".bin") or n.begins_with("sterne") or n.begins_with("cockpit"):
			continue
		var d := FileAccess.open(quelle.path_join(n), FileAccess.READ)
		var np := d.get_32()
		var ni := d.get_32()
		var w := d.get_buffer(np * 48).to_float32_array()
		var idx := d.get_buffer(ni * 4).to_int32_array()
		var p := PackedVector3Array()
		var nr := PackedVector3Array()
		var uv := PackedVector2Array()
		var f := PackedColorArray()
		for i in np:
			var o := i * 12
			p.append(Vector3(w[o], w[o + 1], w[o + 2]))
			nr.append(Vector3(w[o + 3], w[o + 4], w[o + 5]))
			uv.append(Vector2(w[o + 6], w[o + 7]))
			f.append(Color(w[o + 8], w[o + 9], w[o + 10], w[o + 11]))
		# Godot zaehlt Vorderseiten im Uhrzeigersinn.
		for i in range(0, ni, 3):
			var t := idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = nr
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_COLOR] = f
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var ziel := "res://netze/%s.res" % n.get_basename()
		print(ziel, " ", error_string(ResourceSaver.save(m, ziel, ResourceSaver.FLAG_COMPRESS)), " ", m.get_aabb().size)
	if FileAccess.file_exists(quelle.path_join("lichtbahnen.f32")):
		var b := Image.create_from_data(256, 192, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes(quelle.path_join("lichtbahnen.f32")))
		b.convert(Image.FORMAT_RH) # Halbe Genauigkeit kann auch der schwache Grafikchip weich ablesen.
		print("Lichtbahnen ", error_string(ResourceSaver.save(ImageTexture.create_from_image(b), "res://grafik/lichtbahnen.res", ResourceSaver.FLAG_COMPRESS)))
	for n in DirAccess.get_files_at(quelle):
		if n.begins_with("sterne") and n.ends_with(".bin"):
			_sterne(quelle.path_join(n))
	if FileAccess.file_exists(quelle.path_join("galaxie.punkte")):
		_sterne(quelle.path_join("galaxie.punkte"), 1.0, 6000, "galaxie_sterne")
	for n in DirAccess.get_files_at(quelle):
		if n.begins_with("cockpit") and n.ends_with(".bin"):
			_relief(quelle.path_join(n))
	quit()


## Relief aus cockpit_rechnen.py: Ort und Bildstelle, je drei Ecken ein Dreieck
func _relief(datei: String) -> void:
	var w := FileAccess.get_file_as_bytes(datei).to_float32_array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, w.size(), 5):
		st.set_uv(Vector2(w[i + 3], w[i + 4]))
		st.add_vertex(Vector3(w[i], w[i + 1], w[i + 2]))
	st.index()
	var ziel := "res://netze/%s.res" % datei.get_file().get_basename()
	print(ziel, " ", error_string(ResourceSaver.save(st.commit(), ziel, ResourceSaver.FLAG_COMPRESS)))


## Sterne aus himmel_erzeugen.py und sternhimmel_rechnen.py: Richtung, Groessenklasse, Farbe.
func _sterne(datei: String, weit := 7000.0, hoechstens := 1800, name_ := "") -> void:
	var w := FileAccess.get_file_as_bytes(datei).to_float32_array()
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	var gr := PackedVector2Array()
	var f := PackedColorArray()
	var idx := PackedInt32Array()
	for i in mini(w.size() / 7, hoechstens):
		var hell := pow(10.0, -0.4 * w[i * 7 + 3])
		for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			p.append(Vector3(w[i * 7], w[i * 7 + 1], w[i * 7 + 2]) * weit)
			uv.append(e)
			gr.append(Vector2(minf(1.0 + 1.9 * hell, 5.0), 0))
			f.append(Color(w[i * 7 + 4], w[i * 7 + 5], w[i * 7 + 6], clampf(0.22 + hell, 0.0, 1.0)))
		var n := i * 4
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = gr
	a[Mesh.ARRAY_COLOR] = f
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var ziel := "res://netze/%s.res" % (name_ if name_ != "" else datei.get_file().get_basename())
	print(ziel, " ", error_string(ResourceSaver.save(m, ziel, ResourceSaver.FLAG_COMPRESS)))

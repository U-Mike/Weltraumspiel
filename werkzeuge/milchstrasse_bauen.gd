extends SceneTree
## Baut netze/milchstrasse.res: nur der Teil der Himmelskugel, auf dem die Karte sichtbar hell ist.
## Der schwarze Rest des Himmels kostet so keine Rechenzeit. Zum Rand hin blendet COLOR.r weich aus.
## Aufruf: godot --headless -s res://werkzeuge/milchstrasse_bauen.gd

const AB := 14.0
const VOLL := 34.0


func _init() -> void:
	var bild := Image.load_from_file(ProjectSettings.globalize_path("res://grafik/milchstrasse.jpg"))
	bild.resize(64, 32, Image.INTERPOLATE_LANCZOS)
	var kugel := SphereMesh.new()
	kugel.radius = 7400.0
	kugel.height = 14800.0
	kugel.radial_segments = 64
	kugel.rings = 31
	var a := kugel.get_mesh_arrays()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var hell := PackedFloat32Array()
	for q in uv:
		# Dieselbe Umrechnung wie in milchstrasse.gdshader.
		var c := bild.get_pixel(posmod(int((0.75 - q.x) * 64.0), 64), clampi(int(q.y * 32.0), 0, 31))
		hell.append(smoothstep(AB, VOLL, maxf(c.r, maxf(c.g, c.b)) * 255.0))
	var neu := {}
	var p := PackedVector3Array()
	var u := PackedVector2Array()
	var f := PackedColorArray()
	var idx := PackedInt32Array()
	var alt: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, alt.size(), 3):
		if hell[alt[i]] + hell[alt[i + 1]] + hell[alt[i + 2]] <= 0.0:
			continue
		for j in 3:
			var e := alt[i + j]
			if not neu.has(e):
				neu[e] = p.size()
				p.append(a[Mesh.ARRAY_VERTEX][e])
				u.append(uv[e])
				f.append(Color(hell[e], 0, 0))
			idx.append(neu[e])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = p
	b[Mesh.ARRAY_TEX_UV] = u
	b[Mesh.ARRAY_COLOR] = f
	b[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	ResourceSaver.save(m, "res://netze/milchstrasse.res", ResourceSaver.FLAG_COMPRESS)
	print("Milchstrasse: %d von %d Dreiecken" % [idx.size() / 3, alt.size() / 3])
	quit()

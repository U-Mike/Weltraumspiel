extends SceneTree
## Baut aus den Hoehen von gelaende_backen.py die Netze: je Feld von 320 m drei Feinheiten.
## Aufruf: godot --headless -s res://werkzeuge/gelaende_bauen.gd -- ROHORDNER
## Eintrag Feld * 3 + Feinheit in der MeshLibrary, die Hoehen haengen als Metadaten daran.

const FELD := 32 # Punkte je Feld, alle 10 m
const SCHUERZE := 14.0


func _init() -> void:
	var quelle: String = OS.get_cmdline_user_args()[0]
	for n in DirAccess.get_files_at(quelle):
		if n.ends_with(".gel"):
			_bauen(quelle.path_join(n), n.get_basename())
	quit()


func _bauen(datei: String, name_: String) -> void:
	var d := FileAccess.open(datei, FileAccess.READ)
	var nx := d.get_32()
	var nz := d.get_32()
	var h := d.get_buffer(nx * nz * 4).to_float32_array()
	var bib := MeshLibrary.new()
	bib.set_meta("breite", nx)
	bib.set_meta("laenge", nz)
	bib.set_meta("hoehen", h)
	for fz in nz / FELD:
		for fx in nx / FELD:
			for fein in 3:
				var nr := (fz * (nx / FELD) + fx) * 3 + fein
				bib.create_item(nr)
				bib.set_item_mesh(nr, _netz(h, nx, nz, fx * FELD, fz * FELD, 1 << fein))
	var ziel := "res://netze/gelaende_%s.res" % name_
	print(ziel, " ", error_string(ResourceSaver.save(bib, ziel, ResourceSaver.FLAG_COMPRESS)))


## Rand mit herabhaengender Schuerze, damit zwischen verschieden feinen Feldern keine Luecken klaffen.
func _netz(h: PackedFloat32Array, nx: int, nz: int, x0: int, z0: int, schritt: int) -> ArrayMesh:
	var n := FELD / schritt
	var p := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in range(-1, n + 2):
		for i in range(-1, n + 2):
			var ci := clampi(i, 0, n)
			var cj := clampi(j, 0, n)
			var y := h[posmod(z0 + cj * schritt, nz) * nx + posmod(x0 + ci * schritt, nx)]
			if ci != i or cj != j:
				y -= SCHUERZE
			p.append(Vector3(ci * schritt * 10.0, y, cj * schritt * 10.0))
	var w := n + 3
	for j in w - 1:
		for i in w - 1:
			var a := j * w + i
			# Diagonale so legen, dass Grate weniger zackig aussehen.
			if absf(p[a].y - p[a + w + 1].y) < absf(p[a + 1].y - p[a + w].y):
				idx.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w])
			else:
				idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var f := []
	f.resize(Mesh.ARRAY_MAX)
	f[Mesh.ARRAY_VERTEX] = p
	f[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)
	return m

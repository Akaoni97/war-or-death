extends SceneTree
## Converte i modelli generati (.bin) in mesh Godot (.res). Le armi (a_*) vanno in operatori/armi/, con i loro punti nel meta "punti".
func _init() -> void:
	var src := OS.get_cmdline_user_args()[0]
	for f in DirAccess.get_files_at(src):
		if not f.ends_with(".bin"): continue
		var b := FileAccess.get_file_as_bytes(src + "/" + f)
		var n := b.decode_s32(0); var m := b.decode_s32(4)
		var arma := f.begins_with("a_")   # arma del roster (armi.py): niente ossa, in coda i punti di polsi, bocca, caricatore...
		var k := 22 if b.size() > 8 + n * 56 + m * 4 else 14   # 22: modello con le ossa
		var fine := 8 + n * k * 4; var d := b.slice(8, fine).to_float32_array()
		var riposo := Transform3D.IDENTITY   # l'arma sta nel suo sistema: per la grana della superficie serve dov'era addosso al soldato
		if arma: var q := b.slice(b.size() - 48).to_float32_array(); riposo = Transform3D(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), Vector3(q[6], q[7], q[8]), Vector3(q[9], q[10], q[11]))
		var pos := PackedFloat32Array(); var nor := PackedByteArray(); var morto := f.begins_with("zombie_"); var bo := PackedInt32Array(); var we := PackedFloat32Array()
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var u2 := PackedVector2Array()
		v.resize(n); nn.resize(n); c.resize(n); u.resize(n); u2.resize(n)
		for i in n:
			var o := i * k
			v[i] = Vector3(d[o], d[o+1], d[o+2]); nn[i] = Vector3(d[o+3], d[o+4], d[o+5])
			c[i] = Color(d[o+6], d[o+7], d[o+8], d[o+9]); u[i] = Vector2(d[o+10], d[o+11]); u2[i] = Vector2(d[o+12], d[o+13])
			if k == 22:
				var r := riposo * v[i]; pos.append_array([r.x, r.y, r.z]); if morto: for j in 4: nor.append(int(roundf(d[o+3+j] * 127.0)) & 255 if j < 3 else 0)
				for j in 4: bo.append(int(d[o+14+j])); we.append(d[o+18+j])
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2
		a[Mesh.ARRAY_INDEX] = b.slice(fine, fine + m * 4).to_int32_array()
		# versioni leggere automatiche: Godot le usa da sole quando il modello e piccolo sullo schermo
		var im := ImporterMesh.new(); var fl := 0
		if k == 22: a[Mesh.ARRAY_BONES] = bo; a[Mesh.ARRAY_WEIGHTS] = we; a[Mesh.ARRAY_CUSTOM0] = pos; fl = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT; if morto: a[Mesh.ARRAY_CUSTOM1] = nor; fl |= Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT   # CUSTOM0 = posizione a riposo: la mimetica resta ferma sulla stoffa mentre il corpo si muove
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", fl); im.generate_lods(60.0, 25.0, [])
		var mesh := im.get_mesh(); var lods := PackedInt32Array()
		for q in im.get_surface_lod_count(0): lods.append(im.get_surface_lod_indices(0, q).size() / 3)
		if k == 22:
			var g := b.slice(fine + m * 4).to_float32_array(); var gi := PackedVector3Array()
			for i in g.size() / 3: gi.append(Vector3(g[i*3], g[i*3+1], g[i*3+2]))
			mesh.set_meta("punti" if arma else "giunti", gi)
		ResourceSaver.save(mesh, ("res://operatori/armi/" if arma else "res://mappe/modelli/" if f.begins_with("p_") or f.begins_with("r_") or f.begins_with("d_") else "res://operatori/modelli/") + f.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
		print(f, " tri ", m / 3, " versioni leggere ", lods)
	quit()

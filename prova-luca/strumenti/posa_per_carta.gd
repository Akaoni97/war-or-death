extends SceneTree
## Esporta un operatore in corsa per l'illustrazione della carta Scatto (serve uno schermo, anche finto).
## godot --path . -s strumenti/posa_per_carta.gd -- uscita.bin
func _initialize() -> void:
	var p := Pedina.new(); root.add_child(p); await process_frame
	p.setup(Unit.new(0, 0, Unit.Role.ASSAULT, Vector2i.ZERO), StandardMaterial3D.new(), Color.BLUE); p.set_process(false)
	p._yaw = 0.0; p._yaw_meta = 0.0; p._corre = true; p._corsa = 1.0; p._fase = 0.12; p._passo(0.0); await process_frame
	var mi := p.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.skin != null or m.skeleton != NodePath(""))
	var m: MeshInstance3D = mi.filter(func(x: MeshInstance3D) -> bool: return x.mesh is ArrayMesh)[0]
	var ripo := m.mesh.surface_get_arrays(0); var ora := m.bake_mesh_from_current_skeleton_pose().surface_get_arrays(0)
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); var v: PackedVector3Array = ora[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = ripo[Mesh.ARRAY_INDEX]
	f.store_32(v.size()); f.store_32(idx.size()); f.store_buffer(v.to_byte_array()); f.store_buffer((ripo[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array()); f.store_buffer((ripo[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
	f.store_buffer((ripo[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array()); f.store_buffer((ripo[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).to_byte_array()); f.store_buffer(idx.to_byte_array())
	print("vertici ", v.size(), " triangoli ", idx.size() / 3); quit()

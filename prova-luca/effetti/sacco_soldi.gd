class_name SaccoSoldi
## Un sacco di soldi della Banca: tela, collo legato, il segno del dollaro e qualche mazzetta che spunta. Alto 0,42. Lo usano il caveau, chi lo porta in spalla, il sacco a terra e il magazzino del Comando.

static var _pronto: ArrayMesh


static func nuovo(misura := 1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = modello(); n.scale = Vector3.ONE * misura; return n


static func modello() -> ArrayMesh:
	if _pronto != null: return _pronto
	_pronto = ArrayMesh.new(); var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var giro := 20; var profilo := [[0.0, 0.0], [0.13, 0.0], [0.185, 0.035], [0.205, 0.10], [0.195, 0.17], [0.155, 0.235], [0.095, 0.285], [0.050, 0.305], [0.046, 0.320], [0.075, 0.350], [0.095, 0.385], [0.060, 0.372], [0.0, 0.350]]
	for i in profilo.size(): for j in giro + 1:
		var a := TAU * j / giro; var h: float = profilo[i][1]; var pieghe := 1.0 + (0.16 * sin(a * 7.0) * smoothstep(0.20, 0.36, h) + 0.045 * sin(a * 3.0 + h * 9.0)); var r: float = profilo[i][0] * pieghe
		var tela := Color(0.50, 0.385, 0.235).lerp(Color(0.33, 0.245, 0.145), clampf(0.5 + 0.5 * sin(a * 5.0 + h * 21.0), 0, 1) * 0.6); if h > 0.295 and h < 0.33: tela = Color(0.20, 0.13, 0.07)
		s.set_color(tela); s.set_smooth_group(0); s.add_vertex(Vector3(cos(a) * r, h, sin(a) * r * 0.86))
	for i in profilo.size() - 1: for j in giro:
		var k := i * (giro + 1) + j; for q in [k, k + 1, k + giro + 1, k + 1, k + giro + 2, k + giro + 1]: s.add_index(q)
	s.generate_normals(); s.commit(_pronto)
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.95; m.metallic_specular = 0.15; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _pronto.surface_set_material(0, m)
	# il segno, davanti e dietro
	var t := TextMesh.new(); t.text = "$"; t.font = Stile.TITOLI; t.font_size = 34; t.pixel_size = 0.0060; t.depth = 0.035
	var verde := StandardMaterial3D.new(); verde.albedo_color = Color(0.10, 0.27, 0.13); verde.roughness = 0.9
	var d := SurfaceTool.new(); d.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in 2: d.append_from(t, 0, Transform3D(Basis(Vector3.UP, PI * f) * Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.125, 0.166 * (1 - 2 * f))))
	d.commit(_pronto); _pronto.surface_set_material(1, verde)
	# le mazzette
	var b := SurfaceTool.new(); b.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [[Vector3(-0.02, 0.385, 0.01), 0.5, 0.3], [Vector3(0.035, 0.380, -0.02), -0.6, -0.35], [Vector3(0.0, 0.372, 0.04), 1.7, 0.5]]:
		var c := BoxMesh.new(); c.size = Vector3(0.050, 0.085, 0.018); b.append_from(c, 0, Transform3D(Basis(Vector3.UP, x[1]) * Basis(Vector3.BACK, x[2]), x[0]))
	b.commit(_pronto); var soldi := StandardMaterial3D.new(); soldi.albedo_color = Color(0.42, 0.62, 0.38); soldi.roughness = 0.8; _pronto.surface_set_material(2, soldi)
	return _pronto

class_name OggettiComando
## Le cose che si riportano a casa, da mettere sugli scaffali del Comando: un modello per ogni carta che si trova in Estrazione.
## Forme nostre, fatte di pochi pezzi: [forma, dove, misure, colore, giro]. Quella che manca e una cassetta con sopra la figura della sua carta.

const OLIVA := Color(0.20, 0.24, 0.12)
const NERO := Color(0.07, 0.075, 0.08)
const FERRO := Color(0.34, 0.36, 0.38)
const OTTONE := Color(0.66, 0.46, 0.15)
const SABBIA := Color(0.42, 0.35, 0.22)

const PEZZI := {
	Carte.Id.GRANATA: [["palla", Vector3(-0.09, 0.095, 0), Vector3(0.15, 0.19, 0.15), OLIVA], ["tubo", Vector3(-0.09, 0.20, 0), Vector3(0.06, 0.05, 0.06), FERRO], ["cubo", Vector3(-0.045, 0.165, 0), Vector3(0.018, 0.13, 0.035), FERRO, Vector3(0, 0, 18)],
		["palla", Vector3(0.10, 0.095, 0.03), Vector3(0.15, 0.19, 0.15), OLIVA], ["tubo", Vector3(0.10, 0.20, 0.03), Vector3(0.06, 0.05, 0.06), FERRO], ["cubo", Vector3(0.145, 0.165, 0.03), Vector3(0.018, 0.13, 0.035), FERRO, Vector3(0, 0, 18)]],
	Carte.Id.PERFORANTE: [["cubo", Vector3(0, 0.10, 0), Vector3(0.30, 0.20, 0.17), OLIVA], ["cubo", Vector3(0, 0.21, 0), Vector3(0.31, 0.025, 0.18), Color(0.15, 0.18, 0.09)], ["cubo", Vector3(0, 0.11, 0.087), Vector3(0.30, 0.05, 0.004), Color(0.62, 0.42, 0.06)],
		["punta", Vector3(-0.08, 0.27, 0), Vector3(0.045, 0.12, 0.045), OTTONE], ["punta", Vector3(0, 0.27, 0), Vector3(0.045, 0.12, 0.045), OTTONE], ["punta", Vector3(0.08, 0.27, 0), Vector3(0.045, 0.12, 0.045), OTTONE]],
	Carte.Id.MIRA: [["tubo", Vector3(0, 0.15, 0), Vector3(0.075, 0.30, 0.075), NERO, Vector3(0, 0, 90)], ["tubo", Vector3(0.17, 0.15, 0), Vector3(0.115, 0.09, 0.115), NERO, Vector3(0, 0, 90)], ["tubo", Vector3(-0.16, 0.15, 0), Vector3(0.10, 0.07, 0.10), NERO, Vector3(0, 0, 90)],
		["tubo", Vector3(0, 0.21, 0), Vector3(0.05, 0.05, 0.05), FERRO], ["cubo", Vector3(0, 0.055, 0), Vector3(0.18, 0.11, 0.06), FERRO], ["tubo", Vector3(0.217, 0.15, 0), Vector3(0.09, 0.008, 0.09), Color(0.20, 0.45, 0.70), Vector3(0, 0, 90)]],
	Carte.Id.GIUBBOTTO: [["cubo", Vector3(0, 0.19, 0), Vector3(0.32, 0.30, 0.11), Color(0.10, 0.15, 0.24)], ["cubo", Vector3(-0.11, 0.38, 0), Vector3(0.08, 0.11, 0.10), Color(0.08, 0.12, 0.19)], ["cubo", Vector3(0.11, 0.38, 0), Vector3(0.08, 0.11, 0.10), Color(0.08, 0.12, 0.19)],
		["cubo", Vector3(-0.09, 0.13, 0.07), Vector3(0.11, 0.13, 0.04), Color(0.13, 0.19, 0.29)], ["cubo", Vector3(0.09, 0.13, 0.07), Vector3(0.11, 0.13, 0.04), Color(0.13, 0.19, 0.29)], ["cubo", Vector3(0, 0.28, 0.06), Vector3(0.26, 0.035, 0.012), SABBIA]],
	Carte.Id.PIASTRA: [["cubo", Vector3(0, 0.15, 0.02), Vector3(0.24, 0.30, 0.035), FERRO, Vector3(-12, 0, 0)], ["cubo", Vector3(0, 0.15, 0.042), Vector3(0.17, 0.22, 0.012), Color(0.24, 0.26, 0.28), Vector3(-12, 0, 0)], ["cubo", Vector3(0, 0.17, 0.052), Vector3(0.12, 0.03, 0.006), Color(0.60, 0.42, 0.07), Vector3(-12, 0, 0)]],
	Carte.Id.DRONE: [["cubo", Vector3(0, 0.10, 0), Vector3(0.15, 0.07, 0.19), NERO], ["palla", Vector3(0, 0.055, 0.08), Vector3(0.06, 0.06, 0.06), Color(0.12, 0.35, 0.55)], ["cubo", Vector3(0, 0.115, 0), Vector3(0.36, 0.02, 0.025), FERRO, Vector3(0, 45, 0)], ["cubo", Vector3(0, 0.115, 0), Vector3(0.36, 0.02, 0.025), FERRO, Vector3(0, -45, 0)],
		["tubo", Vector3(0.13, 0.145, 0.13), Vector3(0.17, 0.008, 0.17), NERO], ["tubo", Vector3(-0.13, 0.145, 0.13), Vector3(0.17, 0.008, 0.17), NERO], ["tubo", Vector3(0.13, 0.145, -0.13), Vector3(0.17, 0.008, 0.17), NERO], ["tubo", Vector3(-0.13, 0.145, -0.13), Vector3(0.17, 0.008, 0.17), NERO],
		["cubo", Vector3(0, 0.02, 0), Vector3(0.18, 0.04, 0.02), FERRO], ["cubo", Vector3(0, 0.14, -0.05), Vector3(0.03, 0.012, 0.03), Color(0.9, 0.12, 0.06)]]}
const CASSETTA := [["cubo", Vector3(0, 0.14, 0), Vector3(0.30, 0.28, 0.22), OLIVA], ["cubo", Vector3(0, 0.285, 0), Vector3(0.315, 0.02, 0.235), Color(0.14, 0.17, 0.08)]]
const GIA := {Carte.Id.KIT: ["p_pronto_soccorso_m", 0.80], Carte.Id.CHIRURGICO: ["p_pronto_soccorso_m", 0.95]}   # queste un modello ce l'hanno

static var _fatti := {}
static var _mat: StandardMaterial3D


static func nuovo(id: int, uber: Material) -> Node3D:
	var n := MeshInstance3D.new()
	if GIA.has(id): n.mesh = load("res://mappe/modelli/%s.res" % GIA[id][0]); n.material_override = uber; n.scale = Vector3.ONE * GIA[id][1]; return n
	n.mesh = _pezzo(id); n.material_override = _materiale()
	if not PEZZI.has(id) and CartaVista.ASPETTO.has(id):
		var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.21, 0.21); f.mesh = q; var m := StandardMaterial3D.new(); m.albedo_texture = load("res://carte/immagini/%s.jpg" % CartaVista.ASPETTO[id][0]); m.uv1_scale = Vector3(1, 0.708, 1); m.uv1_offset = Vector3(0, 0.12, 0); m.roughness = 0.9
		f.material_override = m; f.position = Vector3(0, 0.14, 0.113); n.add_child(f)
	return n


static func _materiale() -> StandardMaterial3D:
	if _mat == null: _mat = StandardMaterial3D.new(); _mat.vertex_color_use_as_albedo = true; _mat.vertex_color_is_srgb = true; _mat.roughness = 0.62; _mat.metallic_specular = 0.35
	return _mat


static func _pezzo(id: int) -> Mesh:
	var chiave := id if PEZZI.has(id) else -1
	if _fatti.has(chiave): return _fatti[chiave]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in PEZZI.get(id, CASSETTA):
		var m := _forma(p[0]); var a := m.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var g: Vector3 = p[4] if p.size() > 4 else Vector3.ZERO
		var b := Basis.from_euler(g * PI / 180.0); st.set_color(p[3])
		for i: int in a[Mesh.ARRAY_INDEX]: st.set_normal((b * (n[i] / (p[2] as Vector3))).normalized()); st.add_vertex(b * (v[i] * (p[2] as Vector3)) + p[1])
	_fatti[chiave] = st.commit(); return _fatti[chiave]


## Forme grandi uno: le misure le danno i pezzi.
static func _forma(quale: String) -> PrimitiveMesh:
	match quale:
		"palla": var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 16; s.rings = 8; return s
		"tubo", "punta": var c := CylinderMesh.new(); c.bottom_radius = 0.5; c.top_radius = 0.5 if quale == "tubo" else 0.08; c.height = 1.0; c.radial_segments = 16; c.rings = 0; return c
	return BoxMesh.new()

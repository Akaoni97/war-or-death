class_name Caselle
## Come si vedono le caselle dove un soldato puo camminare: stile, colore e forza li sceglie chi gioca (Impostazioni).
## Il disegno sta in mappe/caselle.gdshaderinc. Tutto al minimo = la Base di sempre, che resta quella di partenza.

const STILI := ["Base", "Contorno", "Angoli", "Punti", "Velo", "Tratteggio"]
## Niente rosso, arancio o verde acceso: sul pavimento vogliono gia dire bersaglio, gadget e cura.
const COLORI := [
	["Blu", Color(0.05, 0.42, 1.0)],
	["Ghiaccio", Color(0.22, 0.58, 0.84)],
	["Bianco", Color(0.62, 0.64, 0.62)],
	["Sabbia", Color(0.68, 0.44, 0.17)],
	["Salvia", Color(0.20, 0.44, 0.17)],
	["Viola", Color(0.40, 0.14, 0.88)],
]
const FORZE := [["Leggera", 0.6], ["Normale", 1.0], ["Forte", 1.45]]

static var stile := 0
static var colore := 0
static var forza := 1


## Le tre scelte di Impostazioni. Le mappe gia aperte cambiano subito.
static func scegli(s: int, c: int, f: int, albero: SceneTree) -> void:
	stile = s; colore = c; forza = f
	for m: Node in albero.get_nodes_in_group("caselle"): _metti(m.get_meta("caselle_mat"))


## Una volta per mappa: si ricorda i suoi pavimenti.
static func vesti(mappa: Node) -> void:
	var trovati: Array[ShaderMaterial] = []
	for g: GeometryInstance3D in mappa.find_children("*", "GeometryInstance3D", true, false):
		var prova: Array[Material] = [g.material_override]
		if g is MeshInstance3D and g.mesh != null:
			for i in g.mesh.get_surface_count(): prova.append(g.get_active_material(i))
		for m in prova: if m is ShaderMaterial and m not in trovati and m.get_shader_parameter("cells") != null: trovati.append(m)
	mappa.set_meta("caselle_mat", trovati); mappa.add_to_group("caselle"); _metti(trovati)


## Dove sta il soldato scelto.
static func qui(mappa: Node, c: Vector2i) -> void: for m: ShaderMaterial in mappa.get_meta("caselle_mat", []): m.set_shader_parameter("casella_qui", Vector2(c))


static func _metti(materiali: Array) -> void: for m: ShaderMaterial in materiali: dipingi(m, stile, colore, forza)


static func dipingi(m: ShaderMaterial, s: int, c: int, f: int) -> void:
	m.set_shader_parameter("casella_stile", -1 if s == 0 and c == 0 and f == 1 else s)
	var t: Color = COLORI[c][1]; m.set_shader_parameter("casella_tinta", Vector3(t.r, t.g, t.b)); m.set_shader_parameter("casella_forza", FORZE[f][1])

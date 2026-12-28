class_name MappaCampagna
extends MappaCostruita
## La base delle mappe della CAMPAGNA ZOMBIE fatte apposta (oggi MappaCasa e MappaStrada): tutte in piano, la pianta a lettere, muri a pezzi, ingressi e uscita scritti nella mappa.
## Chi la estende da: pianta(), muri_(), cose_(), INGRESSI, USCITA, lampade().

enum Z {ERBA, STRADA, METRO, PIAZZALE, LEGNO, GARAGE, SENTIERO, PIASTRELLE, MARCIAPIEDE}    # le zone di campagna.gdshader
const LETTERE := {"e": Z.ERBA, "s": Z.STRADA, "c": Z.PIAZZALE, "l": Z.LEGNO, "g": Z.GARAGE, "v": Z.SENTIERO, "p": Z.PIASTRELLE, "m": Z.MARCIAPIEDE}
const CEMENTO := 13; const VERNICE := 12
enum V {ACCIAIO, GIALLO, OLIVA, BIANCO, ROSSO, ACQUA, BLU, NERO, STRISCE}
const CALDA := Color(1.0, 0.70, 0.42); const FREDDA := Color(0.72, 0.86, 1.0); const ROSSA := Color(1.0, 0.22, 0.12); const VERDE := Color(0.32, 1.0, 0.58)

var ingressi_ := [[], [], [], []]           # da dove entrano i morti: sinistra, destra, alto, basso
var uscita_: Array[Vector2i] = []
var corsia := Vector2(5, 11)                # la strada: dalla riga alla riga


func pianta() -> Array[String]: return []
func muri_() -> void: pass
func cose_() -> Array: return []
func lampade() -> Array: return []
func _shader() -> Shader: return load("res://mappe/campagna.gdshader")
func tavola(pulita: Board) -> TavolaZombie: return TavolaZombie.nuova(pulita, finestre)


func _init() -> void: stipiti = Color(0.17, 0.18, 0.19); lastra = 4; base = TERRA; spessore = 0.16


## Su cosa si cammina, per il suono dei passi. suolo: la pianta della mappa.
static func passi(suolo: Array[String], p: Vector3) -> String:
	var s: String = suolo[clampi(floori(p.z), 0, suolo.size() - 1)][clampi(floori(p.x), 0, suolo[0].length() - 1)]
	return {"e": "erba", "s": "asfalto", "l": "legno", "v": "ghiaia"}.get(s, "cemento")


func _zona(c: Vector2i) -> int:
	var p := pianta(); return LETTERE[p[clampi(c.y, 0, p.size() - 1)][clampi(c.x, 0, p[0].length() - 1)]]


func _layout() -> void:
	walls.clear(); doors.clear(); finestre.clear(); fessure.clear(); muri.clear(); board.suolo = TERRA; board.quote.clear()
	for y in dimensione.y: for x in dimensione.x: board.quote[Vector2i(x, y)] = TERRA
	muri_()


func _props() -> Array:
	var out := _posa(cose_()); var fissi: Dictionary = Bottino.FISSI.get(nome, {})
	for c: Vector2i in fissi: if fissi[c] == Bottino.MILITARE: board.add_crate(c, "basso")   # il modello e CassaMilitare
	return out


# --- vista

## I modelli nati per la campagna, con la finitura che gli altri hanno in Mappa.FINITURE: la lavatrice ha la lamiera degli elettrodomestici.
const FINITURE_SUE := {"p_lavatrice_m": 13}
func put(mesh_: String, pos: Vector3, rot: float, mat: Material, s := 1.0) -> MeshInstance3D:
	var n := super(mesh_, pos, rot, mat, s); if FINITURE_SUE.has(mesh_) and mat.has_meta("be027"): n.set_instance_shader_parameter("officina", float(FINITURE_SUE[mesh_]))
	return n


func _arch(w: bool) -> ShaderMaterial:
	var m := super(w); var l := lampade(); while l.size() < 10: l.append([Vector3(-50, G + 1, -50), Color.BLACK, 0.0, 1.0])
	m.set_shader_parameter("specchi", l.slice(0, 10).map(func(s: Array) -> Vector4: return Vector4(s[0].x, s[0].y, s[0].z, s[2] * 0.45))); m.set_shader_parameter("specchi_tinta", l.slice(0, 10).map(func(s: Array) -> Vector3: return Vector3(s[1].r, s[1].g, s[1].b)))
	m.set_shader_parameter("corsia", corsia); return m


func _altezza(p: Vector2) -> float:
	var z := _zona(Vector2i(p)); return G - 0.01 + (minf(_rumore.get_noise_2d(p.x * 14.0, p.y * 14.0), 0.0) * 0.05 if z in [Z.ERBA, Z.SENTIERO] else 0.0)


func _vernice(centro: Vector3, g: Vector3, quale: int, tipo := VERNICE) -> void: _tinta = quale; _blocco(centro, g, tipo); _tinta = 0


func _costruzioni() -> void:
	for w in muri: _parete(w)
	for k in _pezzi: _nodo(_pezzi[k])
	_pezzi.clear()


func _parete(w: Array) -> void:
	var a: Vector2i = w[0]; var z: Vector2i = w[1]; var stile: String = w[2]; var come: String = w[3]
	var p := (Vector3(a.x, 0, a.y) + Vector3(z.x, 0, z.y)) / 2 + Vector3(0.5, G, 0.5); var l := Vector3(0, 0, 1) if a.y == z.y else Vector3(1, 0, 0); var s := Vector3(1, 0, 1) - l; var h := WALL_H
	if come == "porta":
		if stile == "siepe": return
		for k in [-1, 1]: if not _porta_accanto(w, a, k): _blocco(p + l * 0.46 * k + Vector3(0, h / 2, 0), l * 0.09 + s * 0.20 + Vector3(0, h + 0.03, 0), T.PALI)
		return
	match stile:
		"casa", "interno":
			rivestimenti[a + z + Vector2i.ONE] = "cemento"; if come != "muro": return
			_blocco(p + Vector3(0, h / 2, 0), l + s * (0.17 if stile == "casa" else 0.12) + Vector3(0, h, 0), T.MATTONI if stile == "casa" else T.INTONACO); _blocco(p + Vector3(0, h + 0.02, 0), l * 1.04 + s * 0.22 + Vector3(0, 0.05, 0), CEMENTO)
		"negozio":
			rivestimenti[a + z + Vector2i.ONE] = "cemento"; if come != "muro": return
			_vernice(p + Vector3(0, 0.22, 0), l + s * 0.17 + Vector3(0, 0.44, 0), V.BLU, CEMENTO); _blocco(p + Vector3(0, 0.68, 0), l + s * 0.15 + Vector3(0, 0.48, 0), CEMENTO); _blocco(p + Vector3(0, h + 0.02, 0), l * 1.04 + s * 0.22 + Vector3(0, 0.05, 0), T.INTONACO)
		"siepe":   # la staccionata del giardino
			rivestimenti[a + z + Vector2i.ONE] = "legno"
			for i in 5: _blocco(p + l * (-0.4 + 0.2 * i) + Vector3(0, 0.36, 0), l * 0.15 + s * 0.05 + Vector3(0, 0.72 + 0.04 * (i % 2), 0), T.GRIGIO)
			for y in [0.18, 0.54]: _blocco(p + s * 0.05 + Vector3(0, y, 0), l + s * 0.05 + Vector3(0, 0.08, 0), T.PALI)


func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.011, 0.016)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.44, 0.55, 0.74); e.ambient_light_energy = 0.62
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.38; e.glow_enabled = true; e.glow_intensity = 0.7; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.68, 0.80, 1.0); s.light_energy = 1.05; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; add_child(s)
	for d in lampade(): _omni(d[0], d[1], d[2] * 1.4, d[3] * 1.12)

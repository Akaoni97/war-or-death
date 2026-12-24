class_name MappaUffici
extends Mappa
## Uffici 24x16 (tavole di Nicholas, 24/12/2026): otto stanze fatte di moduli da 4x4 caselle, un piano solo.
## PIANTA GRIGIA: muri, porte e ripari sono quelli del gioco, la grafica no. Le sagome lisce ("g_") lasciano il posto ai modelli quando la pianta va bene.
##
##   ingresso blu | ufficio   archivio | open space       | server
##   ingresso blu | corridoio          | open space       | ingresso rosso
##   ingresso blu | atrio e reception  | corridoio        | ingresso rosso
##   scale        | atrio e reception  | sala riunioni    | ingresso rosso
##
## Bilanciamento: girata di 180 gradi la pianta e uguale (_specchio). Cambiano gli oggetti, non quanto riparano ne se si rompono.

## Stanze: [nome, rettangolo, tinta del pavimento, dove si scrive il nome]
const STANZE := [
	["INGRESSO BLU", Rect2i(0, 0, 4, 12), 0, Vector2(0.5, 6.0)], ["UFFICIO", Rect2i(4, 0, 4, 4), 2, Vector2(6.0, 2.5)], ["ARCHIVIO", Rect2i(8, 0, 4, 4), 5, Vector2(10.0, 1.5)], ["CORRIDOIO", Rect2i(4, 4, 8, 4), 1, Vector2(9.6, 5.5)], ["ATRIO", Rect2i(4, 8, 8, 8), 4, Vector2(9.0, 10.6)], ["SCALE", Rect2i(0, 12, 4, 4), 1, Vector2(2.3, 13.5)],
	["INGRESSO ROSSO", Rect2i(20, 4, 4, 12), 0, Vector2(23.5, 10.0)], ["SALA RIUNIONI", Rect2i(12, 12, 8, 4), 2, Vector2(14.0, 14.5)], ["CORRIDOIO", Rect2i(12, 8, 8, 4), 1, Vector2(14.2, 9.5)], ["OPEN SPACE", Rect2i(12, 0, 8, 8), 3, Vector2(14.6, 5.5)], ["SERVER", Rect2i(20, 0, 4, 4), 5, Vector2(21.7, 2.6)]]
## Sagome ancora senza modello: altezza in caselle, tinta. Alte 1.2 = armadi, 0.7 = banconi e cubicoli, 0.45 = tavoli e macerie, 1.5 = pilastri e scale.
const SAGOME := {
	g_armadio = [1.2, Color(0.34, 0.30, 0.36)], g_bancone = [0.70, Color(0.42, 0.37, 0.24)], g_cubicolo = [0.70, Color(0.28, 0.37, 0.45)], g_tavolo = [0.45, Color(0.42, 0.33, 0.24)],
	g_pilastro = [1.5, Color(0.42, 0.42, 0.42)], g_macerie = [0.40, Color(0.30, 0.29, 0.28)], g_scale = [1.5, Color(0.36, 0.38, 0.36)], g_divano = [0.55, Color(0.25, 0.36, 0.27)]}


func _init() -> void:
	nome = "Uffici"; dimensione = Vector2i(24, 16)
	partenze = [[Vector2i(1, 6), Vector2i(2, 4), Vector2i(2, 9), Vector2i(1, 4), Vector2i(1, 9), Vector2i(2, 2)], []]
	for c: Vector2i in partenze[0]: partenze[1].append(_specchio(c))
	for c in [Vector2i(7, 3), Vector2i(8, 0), Vector2i(11, 4), Vector2i(8, 15), Vector2i(3, 15)]: casse_carte.append_array([c, _specchio(c)])
	pattuglia = [[Vector2i(8, 6), Vector2i(12, 7), Vector2i(17, 9), Vector2i(21, 9)], [Vector2i(15, 9), Vector2i(11, 8), Vector2i(6, 6), Vector2i(2, 6)]]

	# sopra per ufficio e archivio, sotto per scale, atrio e sala riunioni
	giri = [[[Vector2i(4, 1), Vector2i(9, 1), Vector2i(12, 1), Vector2i(18, 3)], [Vector2i(2, 12), Vector2i(4, 13), Vector2i(8, 13), Vector2i(12, 14), Vector2i(17, 13)]], []]
	for k in giri[0]: giri[1].append(k.map(_specchio))


func _specchio(c: Vector2i) -> Vector2i: return dimensione - Vector2i.ONE - c


func _due(a: Vector2i, b: Vector2i, porta := false) -> void: _wall(a, b, porta); _wall(_specchio(a), _specchio(b), porta)


## Bordo verticale a destra della colonna x, o orizzontale sotto la riga y. porte: dove si passa.
func _colonna(x: int, y0: int, y1: int, porte: Array) -> void: for y in range(y0, y1 + 1): _due(Vector2i(x, y), Vector2i(x + 1, y), y in porte)
func _riga(y: int, x0: int, x1: int, porte: Array) -> void: for x in range(x0, x1 + 1): _due(Vector2i(x, y), Vector2i(x, y + 1), x in porte)


func _layout() -> void:
	for x in dimensione.x: _due(Vector2i(x, -1), Vector2i(x, 0))
	for y in dimensione.y: _due(Vector2i(-1, y), Vector2i(0, y))
	_colonna(3, 0, 15, [1, 5, 10, 13])      # ingresso: ufficio, corridoio, atrio; poi scale e atrio
	_riga(11, 0, 3, [1])                    # ingresso e scale
	_colonna(7, 0, 3, [1, 2])               # tramezzo sfondato tra ufficio e archivio
	_riga(3, 4, 11, [5, 10])                # ufficio e archivio sul corridoio
	_riga(7, 4, 11, [6, 10])                # corridoio e atrio
	_colonna(11, 0, 7, [1, 6, 7])           # archivio e corridoio sull'open space


func _props() -> Array:
	# modello, caselle, rotazione, modello e rotazione dall'altra parte
	var l := [
		["p_scrivania_m", [Vector2i(6, 1)], 90, "p_scrivania_m", -90], ["g_armadio", [Vector2i(4, 3)], 0, "g_macerie", 0], ["p_cassa_m", [Vector2i(7, 3)], 5, "p_cassa_m", -6],
		["p_scaffale_m", [Vector2i(8, 0), Vector2i(9, 0)], 0, "p_scaffale_m", 180], ["g_armadio", [Vector2i(9, 2), Vector2i(10, 2)], 0, "g_tavolo", 0],
		["p_sacchi_m", [Vector2i(7, 5)], 90, "p_sacchi_m", 90], ["p_sacchi_m", [Vector2i(7, 6)], 90, "p_sacchi_m", 90], ["p_cassa_m", [Vector2i(11, 4)], 8, "p_cassa_m", -4],
		["g_bancone", [Vector2i(7, 11), Vector2i(7, 12), Vector2i(7, 13)], 0, "g_cubicolo", 0], ["g_pilastro", [Vector2i(5, 9)], 0, "g_cubicolo", 0], ["g_pilastro", [Vector2i(9, 9)], 0, "g_cubicolo", 0], ["g_pilastro", [Vector2i(5, 14)], 0, "g_cubicolo", 0], ["g_pilastro", [Vector2i(10, 13)], 0, "g_cubicolo", 0],
		["g_divano", [Vector2i(10, 11)], 0, "g_cubicolo", 0], ["p_militare_m", [Vector2i(8, 15)], 0, "p_militare_m", 180],
		["g_scale", [Vector2i(0, 14), Vector2i(0, 15)], 0, "g_armadio", 0], ["g_macerie", [Vector2i(1, 15)], 0, "g_armadio", 0], ["p_cassa_m", [Vector2i(3, 15)], 6, "p_cassa_m", 3],
		["p_sacchi_m", [Vector2i(3, 7)], 90, "p_sacchi_m", 90], ["g_macerie", [Vector2i(3, 3)], 0, "g_macerie", 0], ["g_divano", [Vector2i(0, 11)], 0, "g_divano", 0]]
	var out := []
	for p in l:
		for lato in 2:
			var celle: Array = p[1] if lato == 0 else p[1].map(_specchio); var n: String = p[0] if lato == 0 else p[3]; var centro := Vector3.ZERO; var o := {celle = celle, nome = n, colpi = 0}
			for q: Vector2i in celle:
				board.add_crate(q); centro += at(q)
				if Ripari.PEZZO.has(n): board.rompibili[q] = o
			out.append([n, centro / celle.size(), p[2] if lato == 0 else p[4], celle])
	return out


func put(mesh: String, pos: Vector3, rot: float, mat: Material, s := 1.0) -> MeshInstance3D:
	if not SAGOME.has(mesh): return super(mesh, pos, rot, mat, s)
	var lunghe := Vector2.ONE
	for p in _tutti: if p[0] == mesh and p[1] == pos: lunghe = Vector2(absi(p[3][0].x - p[3][-1].x) + 1, absi(p[3][0].y - p[3][-1].y) + 1)
	var largo := 0.55 if mesh == "g_pilastro" else 0.9; var n := MeshInstance3D.new(); n.mesh = PiedeDiPorco._scatola(Vector3(lunghe.x - 1 + largo, SAGOME[mesh][0], lunghe.y - 1 + largo), SAGOME[mesh][1]); n.material_override = mat; n.position = pos + Vector3(0, SAGOME[mesh][0] / 2, 0); add_child(n); return n


var _tutti := []

func build_view() -> void:
	_tutti = _props(); super()
	# il pavimento di Mappa va a quadri da 6: qui resta l'ultima fascia, da 4
	for cx in 4: var pm := PlaneMesh.new(); pm.size = Vector2(6, 4); var f := MeshInstance3D.new(); f.mesh = pm; f.material_override = floor_mat; f.position = Vector3(cx * 6 + 3, 0, 14); add_child(f)
	for s in STANZE:
		var r: Rect2i = s[1]; var in_piedi := r.size.y > r.size.x + 4; var l := Label3D.new(); l.text = s[0]; l.font_size = 64; l.pixel_size = 0.0048; l.modulate = Color(0.75, 0.78, 0.80, 0.75); l.outline_size = 8; l.position = Vector3(s[3].x, 0.02, s[3].y); l.rotation_degrees = Vector3(-90, 90 if in_piedi else 0, 0); add_child(l)


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	for s in STANZE: for x in s[1].size.x: for y in s[1].size.y: var c := Vector2i(s[1].position) + Vector2i(x, y); img.set_pixel(c.x, c.y, Color8(s[2], marks.get(c, 0), 0, 255))
	return img


## Le porte larghe due caselle non hanno lo stipite in mezzo.
func _senza_stipite(d: Array, s: int) -> bool: var v := Vector2i(0, s) if d[0].y == d[1].y else Vector2i(s, 0); return doors.has([d[0] + v, d[1] + v]) or doors.has([d[1] + v, d[0] + v])


func _arch(w: bool) -> ShaderMaterial: var m := super(w); m.shader = preload("res://mappe/uffici.gdshader"); return m


## Luce piana, per giudicare la pianta. Quella vera arriva con la grafica.
func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.012, 0.014, 0.018); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.72, 0.78, 0.90); e.ambient_light_energy = 0.42; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.0
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.95, 0.96, 1.0); s.light_energy = 0.75; s.light_specular = 0.2; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; add_child(s)

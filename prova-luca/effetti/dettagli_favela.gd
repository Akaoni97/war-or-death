class_name DettagliFavela
extends DettagliSupermercato
## La favela vissuta: porte e finestre su ogni facciata, insegne, murales, fili della luce, bandierine, panni stesi, antenne, ferri che spuntano dai tetti, campetto.
## Due oggetti in tutto: i disegni piatti e i pezzi in rilievo. Solo immagini, niente che brilli a terra. Texture: strumenti/favela_texture.py.

const TEX_FAVELA := preload("res://effetti/texture/favela.png")
const NUOVI_FAVELA := {bar = Rect2(0, 4, 2, 0.5), mercato = Rect2(0, 4.5, 2, 0.5), barbiere = Rect2(2, 4, 2, 0.5), officina = Rect2(2, 4.5, 2, 0.5), paz = Rect2(0, 5, 2, 1), rua = Rect2(2, 5, 2, 1), morro = Rect2(0, 6, 2, 1), dieci = Rect2(2, 6, 1, 1), manifesti = Rect2(3, 6, 1, 1), erba = Rect2(0, 7, 1, 1), terra = Rect2(1, 7, 1, 1), rifiuti = Rect2(2, 7, 1, 1), cerchio = Rect2(3, 7, 1, 1)}

## Sulle facciate: [disegno, casella dell'edificio, lato, misura, altezza]. Dove c'e un disegno niente finestra. Se la stessa facciata va specchiata: ultimo = disegno dall'altra parte.
const FACCIATE := [["mercato", Vector2i(12, 3), Vector2i(0, 1), Vector2(1.5, 0.36), 0.96, "officina"], ["bar", Vector2i(6, 3), Vector2i(0, 1), Vector2(1.5, 0.36), 0.96, "barbiere"], ["dieci", Vector2i(18, 2), Vector2i(-1, 0), Vector2(0.92, 0.92), 0.56, "dieci"],
	["paz", Vector2i(21, 3), Vector2i(0, 1), Vector2(1.0, 0.60), 0.60, "rua"], ["morro", Vector2i(10, 6), Vector2i(0, -1), Vector2(1.0, 0.56), 0.58, "paz"], ["manifesti", Vector2i(8, 3), Vector2i(1, 0), Vector2(0.62, 0.62), 0.60, "manifesti"], ["rua", Vector2i(5, 3), Vector2i(-1, 0), Vector2(0.95, 0.52), 0.58, "morro"], ["manifesti", Vector2i(14, 2), Vector2i(1, 0), Vector2(0.62, 0.62), 0.60, "manifesti"]]
## Sui muri di cinta: [disegno, punto, normale, misura]
const CINTA := [["rua", Vector3(0, 0.46, 3.2), Vector3.RIGHT, Vector2(1.5, 0.75)], ["dieci", Vector3(0, 0.46, 8.0), Vector3.RIGHT, Vector2(0.84, 0.84)], ["morro", Vector3(0, 0.46, 12.6), Vector3.RIGHT, Vector2(1.5, 0.75)], ["paz", Vector3(9.6, 0.46, 0), Vector3.BACK, Vector2(1.5, 0.75)], ["manifesti", Vector3(16.4, 0.46, 0), Vector3.BACK, Vector2(0.8, 0.8)], ["morro", Vector3(3.0, 0.46, 0), Vector3.BACK, Vector2(1.5, 0.75)]]
const PALI := [Vector2(4.06, 4.10), Vector2(9.0, 4.02), Vector2(15.04, 4.96), Vector2(17.96, 4.94)]
const COLORI := [Color(0.72, 0.16, 0.10), Color(0.10, 0.34, 0.56), Color(0.12, 0.42, 0.24), Color(0.82, 0.58, 0.14), Color(0.62, 0.60, 0.54), Color(0.66, 0.28, 0.42)]

var _caso := RandomNumberGenerator.new()
var _m: MappaFavela


func prepara(m: Mappa) -> void:
	_caso.seed = 2014; _m = m
	_a_terra(); _alle_pareti()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _p; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _uv; a[Mesh.ARRAY_TEX_UV2] = _r; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_INDEX] = _i
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mesh = am; cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_FAVELA); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = mat
	_vissuto(m)


## Texture alta il doppio di quella del magazzino: come il supermercato.
func _quadro(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto: float, ruvido: float) -> void:
	if not NUOVI_FAVELA.has(cosa): super(cosa, centro, x, giu, n, misura, visto, ruvido); return
	var q: Rect2 = NUOVI_FAVELA[cosa]; var k := _p.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _punto(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y, n, q.position + a * q.size, visto, ruvido)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


func _gira(p: Vector3) -> Vector3: return Vector3(24 - p.x, p.y, 16 - p.z)
func _resta(p: Vector3) -> Vector3: return p
func _strada(p: Vector2) -> bool: return _m.board.is_walkable(Vector2i(p)) and _m.board.quota(Vector2i(p)) == 0


func _a_terra() -> void:
	for lato in 2:   # il campetto: due righe e il cerchio
		var c := Vector2(1.5, 8.0) if lato == 0 else Vector2(22.5, 8.0); _piano(["cerchio", c, Vector2(1.9, 1.9), 0, 0.75]); _piano(["riga", c, Vector2(2.9, 0.07), 0, 0.7])
		for z in [-3.5, 3.5]: _piano(["riga", c + Vector2(0, z), Vector2(2.9, 0.07), 0, 0.7])
	for i in 70:
		var p := Vector2(_caso.randf_range(0.6, 23.4), _caso.randf_range(0.5, 15.5)); if not _strada(p): continue
		var cosa: String = ["erba", "erba", "terra", "rifiuti", "bolla", "cartone"][_caso.randi() % 6]; var k: float = {erba = 1.1, terra = 1.5, rifiuti = 0.8, bolla = 0.3, cartone = 0.55}[cosa]
		if cosa in ["erba", "terra"]: p = p.clamp(p.floor() + Vector2(0.3, 0.3), p.ceil() - Vector2(0.3, 0.3))
		_piano([cosa, p, Vector2(k, k) * _caso.randf_range(0.6, 0.95), _caso.randf_range(0, 360), 0.9])


func _alle_pareti() -> void:
	for f in FACCIATE: for lato in 2:
		var c: Vector2i = f[1] if lato == 0 else _m._specchio(f[1]); var d: Vector2i = f[2] if lato == 0 else -f[2]; var n := Vector3(d.x, 0, d.y); var q := Mappa.at(c)
		if f[0] in ["mercato", "bar"]: _quadro(f[0] if lato == 0 else f[5], Vector3(q.x, 0.98, q.z) + n * 0.552, Vector3.UP.cross(n), Vector3.DOWN, n, Vector2(1.42, 0.31), 1.0, 0.7); continue   # sul pannello fatto in _facciate
		_quadro(f[0] if lato == 0 else f[5], Vector3(q.x, f[4], q.z) + n * 0.506, Vector3.UP.cross(n), Vector3.DOWN, n, f[3], 1.0, 0.7)
	for f in CINTA: for lato in 2: var n: Vector3 = f[2] if lato == 0 else -f[2]; _quadro(f[0], (f[1] if lato == 0 else _gira(f[1])) + n * FUORI, Vector3.UP.cross(n), Vector3.DOWN, n, f[3], 1.0, 0.7)


# --- in rilievo

func _vissuto(m: Mappa) -> void:
	_facciate(); _tetti(); _fili(); _roba()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _vp; a[Mesh.ARRAY_NORMAL] = _vn; a[Mesh.ARRAY_TEX_UV] = _vuv; a[Mesh.ARRAY_TEX_UV2] = _vuv2; a[Mesh.ARRAY_COLOR] = _vc; a[Mesh.ARRAY_INDEX] = _vi
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var nodo := MeshInstance3D.new(); nodo.name = "DettagliVissuti"; nodo.mesh = am; if not m.mats.is_empty(): nodo.material_override = m.mats[0]
	add_child(nodo)


## Una scatola appoggiata a una parete: l lungo il muro, h in altezza, s quanto sporge.
func _su_parete(c: Vector3, n: Vector3, lungo: float, y: float, g: Vector3, tinta: Color, ruvido := 0.8, metallo := 0.0, usura := 0.6, tipo := 0) -> void:
	var l := n.cross(Vector3.UP).abs(); _scatola(c + l * lungo + Vector3(0, y, 0) + n * g.z / 2, l * g.x + Vector3(0, g.y, 0) + n.abs() * g.z, 0, tinta, ruvido, metallo, usura, tipo)


## Trave da un punto all'altro.
func _asse(a: Vector3, b: Vector3, largo: float, alto: float, tinta: Color, ruvido := 0.8, metallo := 0.0, tipo := 0) -> void:
	var k := _vp.size(); var z := (b - a).normalized(); var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).cross(z).normalized(); var base := Basis(x, z.cross(x), z); var prima := _vp.size()
	_scatola(Vector3.ZERO, Vector3(largo, alto, a.distance_to(b)), 0, tinta, ruvido, metallo, 0.5, tipo)
	for i in range(prima, _vp.size()): _vp[i] = (a + b) / 2 + base * _vp[i]; _vn[i] = base * _vn[i]
	assert(k == prima)


func _filo(a: Vector3, b: Vector3, pancia: float, tinta := Color(0.03, 0.03, 0.035), grosso := 0.014) -> void:
	var prima := a
	for i in range(1, 9): var t := i / 8.0; var p := a.lerp(b, t) - Vector3(0, pancia * 4.0 * t * (1.0 - t), 0); _asse(prima, p, grosso, grosso, tinta); prima = p


func _facciate() -> void:
	var b := _m.board; var telaio := Color(0.58, 0.55, 0.49); var buio := Color(0.035, 0.04, 0.05); var occupate := {}
	for f in FACCIATE: occupate[[f[1], f[2]]] = f[0]; occupate[[_m._specchio(f[1]), -f[2]]] = f[5]
	for c: Vector2i in b.quote:
		if b.ponti.has(c) or b.quota(c) % 2 == 1 or _m.tinta(c) == 8: continue
		for d in Board.DIRS:
			var sotto := b.quota(c + d) if not b.ponti.has(c + d) else 0
			if b.quota(c) - sotto < 2 or not b.in_bounds(c + d): continue
			var n := Vector3(d.x, 0, d.y); var base := Vector3(c.x + 0.5, sotto * Quota.MEZZO, c.y + 0.5) + n * 0.5; var col: Color = COLORI[_caso.randi() % COLORI.size()]; var cosa: String = occupate.get([c, d], "")
			if cosa in ["mercato", "bar", "officina", "barbiere"]:   # negozio: serranda, insegna e tendone
				_su_parete(base, n, 0, 0.40, Vector3(0.84, 0.76, 0.02), Color(0.34, 0.36, 0.36), 0.5, 0.5, 0.9); for k in 9: _su_parete(base, n, 0, 0.06 + k * 0.083, Vector3(0.84, 0.012, 0.035), Color(0.24, 0.25, 0.26), 0.5, 0.5, 0.7)
				_su_parete(base, n, 0, 0.98, Vector3(1.46, 0.33, 0.045), telaio.darkened(0.5)); continue
			if cosa != "" or [c, d] in [[Vector2i(5, 3), Vector2i(0, 1)], [Vector2i(21, 3), Vector2i(0, 1)], [_m._specchio(Vector2i(5, 3)), Vector2i(0, -1)]] or b.ponti.has(c + d): continue
			var caso := _caso.randf(); var piede := b.is_crate(c + d)
			if caso < 0.30 and not piede:   # porta
				_su_parete(base, n, 0, 0.42, Vector3(0.50, 0.84, 0.022), telaio); _su_parete(base, n, 0, 0.40, Vector3(0.42, 0.78, 0.034), col.darkened(0.25), 0.7)
				for k in 2: _su_parete(base, n, 0, 0.22 + 0.36 * k, Vector3(0.28, 0.26, 0.042), col.darkened(0.42), 0.7)
				_su_parete(base, n, 0.15, 0.40, Vector3(0.03, 0.03, 0.065), Color(0.55, 0.45, 0.2), 0.3, 0.8); _su_parete(base, n, 0, 0.02, Vector3(0.56, 0.04, 0.12), Color(0.40, 0.38, 0.35), 0.95)
			elif caso < 0.80:   # finestra, con le ante o con l'inferriata
				var y := 0.66; _su_parete(base, n, 0, y, Vector3(0.44, 0.42, 0.020), telaio); var accesa := _caso.randf() < 0.3; _su_parete(base, n, 0, y, Vector3(0.36, 0.34, 0.026), Color(0.95, 0.60, 0.26) if accesa else buio, 0.3, 0.0, 0.1, 5 if accesa else 0)
				_su_parete(base, n, 0, y, Vector3(0.022, 0.34, 0.034), telaio); _su_parete(base, n, 0, y - 0.23, Vector3(0.52, 0.035, 0.08), Color(0.42, 0.40, 0.37), 0.9)
				if caso < 0.58: for s in [-1, 1]: _su_parete(base, n, s * 0.31, y, Vector3(0.17, 0.40, 0.035), col, 0.75); for k in 5: _su_parete(base, n, s * 0.31, y - 0.14 + k * 0.07, Vector3(0.13, 0.012, 0.045), col.darkened(0.4), 0.75)
				else: for k in 5: _su_parete(base, n, -0.14 + k * 0.07, y, Vector3(0.012, 0.36, 0.055), Color(0.12, 0.12, 0.13), 0.5, 0.6)
				if _caso.randf() < 0.35: for k in 4: _su_parete(base, n, -0.15 + k * 0.10, y - 0.17, Vector3(0.075, 0.075, 0.075), Color(0.46, 0.20, 0.11), 0.9); _su_parete(base, n, -0.15 + k * 0.10, y - 0.10, Vector3(0.09, 0.08, 0.085), Color(0.16, 0.34, 0.13).lightened(_caso.randf() * 0.1), 0.95)
			elif caso < 0.90:   # condizionatore
				_su_parete(base, n, 0.1, 0.78, Vector3(0.36, 0.24, 0.17), Color(0.62, 0.61, 0.57), 0.6, 0.1, 0.9); for k in 5: _su_parete(base, n, 0.06, 0.71 + k * 0.035, Vector3(0.20, 0.012, 0.178), Color(0.22, 0.22, 0.23), 0.7); _su_parete(base, n, 0.32, 0.45, Vector3(0.025, 0.55, 0.025), Color(0.52, 0.50, 0.46))
			else:   # contatori della luce
				_su_parete(base, n, -0.1, 0.56, Vector3(0.20, 0.28, 0.07), Color(0.36, 0.38, 0.38), 0.5, 0.4); _su_parete(base, n, 0.14, 0.52, Vector3(0.18, 0.24, 0.06), Color(0.40, 0.40, 0.37), 0.5, 0.4); for k in 3: _su_parete(base, n, -0.14 + k * 0.05, 0.92, Vector3(0.014, 0.46, 0.016), Color(0.05, 0.05, 0.06))


## Cosa c'e in cima: pilastrini coi ferri, antenne, parabole, tettoie sopra le casse.
func _tetti() -> void:
	var cem := Color(0.46, 0.44, 0.40); var rug := Color(0.36, 0.17, 0.08); var h := 2 * Quota.MEZZO
	for lato in 2: _tetto_di(_gira if lato == 1 else _resta, cem, rug, h, lato)


func _tetto_di(g: Callable, cem: Color, rug: Color, h: float, lato: int) -> void:
	for p in [Vector2(4.98, 1.10), Vector2(8.90, 1.10), Vector2(8.90, 3.90), Vector2(11.10, 3.90), Vector2(18.10, 1.10)]:
		var o: Vector3 = g.call(Vector3(p.x, h, p.y)); _scatola(o + Vector3(0, 0.15, 0), Vector3(0.15, 0.30, 0.15), 0, cem, 0.95, 0.0, 0.7)
		for k in 4: var q := o + Vector3(-0.045 + 0.09 * (k % 2), 0.28, -0.045 + 0.09 * (k / 2)); _asse(q, q + Vector3(_caso.randfn(0, 0.03), _caso.randf_range(0.16, 0.34), _caso.randfn(0, 0.03)), 0.012, 0.012, rug, 0.8, 0.4)
	for p in [Vector3(21.86, h, 1.12), Vector3(14.90, 2 * h, 1.10)]:   # antenne a pettine
		var o: Vector3 = g.call(p); _asse(o, o + Vector3(0, 0.85, 0), 0.022, 0.022, Color(0.5, 0.5, 0.5), 0.4, 0.7); _asse(o + Vector3(-0.22, 0.78, 0), o + Vector3(0.22, 0.78, 0), 0.014, 0.014, Color(0.55, 0.55, 0.55), 0.4, 0.7); for k in 5: _asse(o + Vector3(-0.2 + 0.1 * k, 0.78, -0.16 + 0.02 * k), o + Vector3(-0.2 + 0.1 * k, 0.78, 0.16 - 0.02 * k), 0.010, 0.010, Color(0.55, 0.55, 0.55), 0.4, 0.7)
	for p in [Vector3(18.16, h, 3.86), Vector3(11.10, h, 1.16)]: var o: Vector3 = g.call(p); _asse(o, o + Vector3(0, 0.30, 0), 0.03, 0.03, Color(0.3, 0.3, 0.3)); _parabola(o + Vector3(0, 0.36, 0), Vector3(-0.5, 0.55, 0.65).normalized(), 0.20)
	# tettoia di lamiera sopra la cassa, dove non sta nessuno
	var t: Vector3 = g.call(Vector3(5.5, h, 1.5)); for x in [-0.45, 0.45]: for z in [-0.45, 0.45]: _asse(t + Vector3(x, 0, z), t + Vector3(x, 1.08 + 0.10 * signf(z), z), 0.035, 0.035, Color(0.34, 0.22, 0.12))
	for k in 7: _asse(t + Vector3(-0.48 + 0.16 * k, 1.03, -0.56), t + Vector3(-0.48 + 0.16 * k, 1.21, 0.56), 0.155, 0.018, [Color(0.44, 0.45, 0.45), Color(0.38, 0.17, 0.08), Color(0.24, 0.36, 0.42)][(k * 2 + lato) % 3], 0.5, 0.4)


func _parabola(c: Vector3, n: Vector3, r: float) -> void:
	var x := Vector3.UP.cross(n).normalized(); var y := n.cross(x); var k := _vp.size(); var grigio := Color(0.60, 0.59, 0.55)
	_vertice(c - n * 0.06, n, grigio); for i in 17: var a := TAU * i / 16.0; _vertice(c + (x * cos(a) + y * sin(a)) * r, (n - (x * cos(a) + y * sin(a)) * 0.5).normalized(), grigio)
	for i in 16: _vi.append_array([k, k + 1 + i, k + 2 + i, k, k + 2 + i, k + 1 + i])
	_asse(c - n * 0.05, c + n * 0.17, 0.012, 0.012, Color(0.2, 0.2, 0.2)); _scatola(c + n * 0.17, Vector3(0.04, 0.04, 0.04), 0, Color(0.12, 0.12, 0.13), 0.5, 0.2, 0.2)


func _vertice(p: Vector3, n: Vector3, c: Color) -> void: _vp.append(p); _vn.append(n); _vuv.append(Vector2(0.55, 0.1)); _vuv2.append(Vector2(0, 0.6)); _vc.append(Color(c, 0.92))


## Pali storti con la matassa di fili, bandierine della festa da un tetto all'altro, panni stesi.
func _fili() -> void:
	var legno := Color(0.28, 0.20, 0.14)
	for lato in 2:
		var cime := []
		for p in PALI:
			var o := Vector3(p.x, 0, p.y); if lato == 1: o = _gira(o)
			var su := o + Vector3(_caso.randfn(0, 0.06), 2.75, _caso.randfn(0, 0.06)); _asse(o, su, 0.085, 0.085, legno, 0.95); _asse(su + Vector3(-0.28, -0.14, 0), su + Vector3(0.28, -0.14, 0), 0.05, 0.05, legno.darkened(0.2), 0.95)
			for k in 3: _scatola(su + Vector3(-0.22 + 0.22 * k, -0.08, 0), Vector3(0.035, 0.07, 0.035), 0, Color(0.55, 0.56, 0.52), 0.3, 0.0, 0.2)
			_scatola(su + Vector3(0.0, -0.55, 0.09), Vector3(0.17, 0.26, 0.14), 0, Color(0.33, 0.35, 0.35), 0.5, 0.4, 0.7); cime.append(su)
			for k in 5: var g := _caso.randf() * TAU; _filo(su + Vector3(0, -0.2, 0), su + Vector3(cos(g) * 0.12, -0.75 - 0.05 * k, sin(g) * 0.12), 0.0, Color(0.03, 0.03, 0.035), 0.016)
		for q in [[0, 1], [2, 3]]: for k in 2: _filo(cime[q[0]] + Vector3(-0.22 + 0.44 * k, -0.05, 0), cime[q[1]] + Vector3(-0.22 + 0.44 * k, -0.05, 0), 0.16 + 0.08 * k, Color(0.03, 0.03, 0.035), 0.009)   # pochi e sottili: non devono coprire i soldati
		var g := func(p: Vector3) -> Vector3: return p if lato == 0 else _gira(p)
		for f in [[Vector3(8.9, 1.95, 3.9), Vector3(10.1, 2.05, 6.1)], [Vector3(12.9, 2.0, 3.9), Vector3(14.6, 2.1, 6.1)], [Vector3(18.0, 1.9, 3.9), Vector3(17.0, 1.6, 6.0)], [Vector3(6.9, 1.9, 3.9), Vector3(6.0, 1.5, 6.0)]]:   # bandierine
			var a: Vector3 = g.call(f[0]); var z: Vector3 = g.call(f[1]); _filo(a, z, 0.22, Color(0.5, 0.48, 0.42), 0.008); var v := (z - a).normalized()
			for k in range(1, 12): var t := k / 12.0; var p := a.lerp(z, t) - Vector3(0, 0.22 * 4 * t * (1 - t), 0); _bandierina(p, v, COLORI[(k + lato) % COLORI.size()])
		for f in [[Vector3(22.0, 1.02, 13.6), Vector3(23.9, 1.02, 13.2)], [Vector3(8.06, 1.55, 8.75), Vector3(9.0, 1.75, 8.75)]]:   # panni
			var a: Vector3 = g.call(f[0]); var z: Vector3 = g.call(f[1]); _filo(a, z, 0.05, Color(0.45, 0.45, 0.42), 0.008); var v := (z - a).normalized(); var l := a.distance_to(z); var x := 0.12
			while x < l - 0.25: var w := _caso.randf_range(0.17, 0.27); var alto := _caso.randf_range(0.22, 0.38); var p := a + v * (x + w / 2) - Vector3(0, 0.03 + alto / 2, 0); _asse(p - v * w / 2, p + v * w / 2, 0.012, alto, COLORI[_caso.randi() % COLORI.size()].lightened(0.12), 0.95); x += w + 0.05
	for p in MappaFavela.LAMPADINE + MappaFavela.CASE + [MappaFavela.TORRETTA]:   # lampadine nude appese al filo
		_filo(p + Vector3(-0.42, 0.35, 0.05), p + Vector3(0.42, 0.35, -0.05), 0.08, Color(0.03, 0.03, 0.035), 0.009); _asse(p + Vector3(0, 0.27, 0), p + Vector3(0, 0.05, 0), 0.010, 0.010, Color(0.03, 0.03, 0.035)); _scatola(p + Vector3(0, 0.06, 0), Vector3(0.035, 0.05, 0.035), 0, Color(0.1, 0.1, 0.1), 0.5, 0.3, 0.2); _scatola(p, Vector3(0.05, 0.07, 0.05), 20, Color(1.0, 0.78, 0.46), 0.3, 0.0, 0.0, 5)


func _bandierina(p: Vector3, v: Vector3, c: Color) -> void:
	var k := _vp.size(); var n := v.cross(Vector3.UP).normalized()
	for q in [p - v * 0.055, p + v * 0.055, p - Vector3(0, 0.13, 0)]: _vertice(q, n, c)
	_vi.append_array([k, k + 1, k + 2, k, k + 2, k + 1])


func _palla(c: Vector3, r: float) -> void:
	var k := _vp.size()
	for y in 7: for x in 13: var a := PI * y / 6.0; var g := TAU * x / 12.0; var n := Vector3(sin(a) * cos(g), cos(a), sin(a) * sin(g)); _vertice(c + n * r, n, Color(0.62, 0.60, 0.55) if (x / 2 + y) % 3 else Color(0.06, 0.06, 0.07))
	for y in 6: for x in 12: var i := k + y * 13 + x; _vi.append_array([i, i + 1, i + 13, i + 1, i + 14, i + 13])


## A terra e contro i muri: canaletta, porte del campetto, scale a pioli, casse di bottiglie, vasi, tubi.
func _roba() -> void:
	for lato in 2:
		var g := func(p: Vector3) -> Vector3: return p if lato == 0 else _gira(p)
		_scatola(g.call(Vector3(8.14, 0.006, 8.0)), Vector3(0.16, 0.010, 3.9), 0, Color(0.05, 0.06, 0.05), 0.12, 0.0, 0.0); for k in 6: _scatola(g.call(Vector3(8.14, 0.014, 6.4 + 0.62 * k)), Vector3(0.20, 0.018, 0.05), 0, Color(0.36, 0.34, 0.31), 0.95, 0.0, 0.6)
		_scatola(g.call(Vector3(10.5, 0.006, 3.12)), Vector3(0.8, 0.010, 0.16), 0, Color(0.05, 0.06, 0.05), 0.12, 0.0, 0.0)
		for z in [-0.75, 0.75]: _asse(g.call(Vector3(0.12, 0, 8 + z)), g.call(Vector3(0.12, 0.72, 8 + z)), 0.04, 0.04, Color(0.62, 0.61, 0.57), 0.6, 0.3)
		_asse(g.call(Vector3(0.12, 0.72, 7.25)), g.call(Vector3(0.12, 0.72, 8.75)), 0.04, 0.04, Color(0.62, 0.61, 0.57), 0.6, 0.3)
		for r in [[Vector3(5.42, 0, 4.12), Vector3(5.42, 1.34, 3.94)], [Vector3(21.42, 0, 4.14), Vector3(21.42, 1.34, 3.94)]]:   # scale a pioli contro il muro
			var a: Vector3 = g.call(r[0]); var b: Vector3 = g.call(r[1]); for s in [-0.13, 0.13]: _asse(a + Vector3(s, 0, 0), b + Vector3(s, 0, 0), 0.03, 0.03, Color(0.42, 0.29, 0.16), 0.9)
			for k in 7: var p := a.lerp(b, 0.1 + 0.13 * k); _asse(p - Vector3(0.14, 0, 0), p + Vector3(0.14, 0, 0), 0.022, 0.022, Color(0.46, 0.32, 0.18), 0.9)
		for q in [[Vector3(7.8, 0, 4.16), 6.0, 2], [Vector3(15.18, 0, 1.2), 88.0, 3], [Vector3(17.8, 0, 3.2), 92.0, 2]]:   # cassette di bottiglie
			for k in q[2]: _scatola(g.call(q[0] + Vector3(0, 0.075 + 0.152 * k, 0)), Vector3(0.30, 0.145, 0.22), q[1] + _caso.randf_range(-6, 6), COLORI[(k * 3 + lato) % 3], 0.6, 0.0, 0.6)
			for k in 6: _scatola(g.call(q[0] + Vector3(-0.09 + 0.09 * (k % 3), 0.152 * q[2] + 0.035, -0.05 + 0.10 * (k / 3))), Vector3(0.035, 0.09, 0.035), 45, Color(0.10, 0.22, 0.09) if k % 2 else Color(0.26, 0.13, 0.05), 0.2, 0.0, 0.1)
		for q in [Vector3(6.75, 0, 5.80), Vector3(4.2, 0, 4.18), Vector3(18.3, 0, 4.18), Vector3(9.1, 0, 5.75)]:   # vasi di latta
			var o: Vector3 = g.call(q); _scatola(o + Vector3(0, 0.08, 0), Vector3(0.15, 0.16, 0.15), _caso.randf_range(0, 90), COLORI[_caso.randi() % 4], 0.6, 0.2, 0.8); for k in 7: var a := _caso.randf() * TAU; _asse(o + Vector3(0, 0.15, 0), o + Vector3(cos(a) * 0.12, _caso.randf_range(0.26, 0.42), sin(a) * 0.12), 0.05, 0.012, Color(0.14, 0.32, 0.11).lightened(_caso.randf() * 0.12), 0.9)
		# lamiere e assi appoggiate
		for q in [[Vector3(22.6, 0, 0.35), Vector3(22.6, 0.86, 0.10), 0.6, Color(0.38, 0.17, 0.08)], [Vector3(10.4, 0, 0.9), Vector3(10.4, 0.7, 1.02), 0.5, Color(0.42, 0.43, 0.43)], [Vector3(23.2, 0, 0.32), Vector3(23.2, 0.80, 0.09), 0.4, Color(0.24, 0.36, 0.42)]]: _asse(g.call(q[0]), g.call(q[1]), q[2], 0.02, q[3], 0.55, 0.3)
	_palla(Vector3(2.2, 0.075, 7.2), 0.075)
	for w in _m.walls:   # case sfondate: mattoni caduti ai piedi dei muri
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; if not (_m.board.in_bounds(a) and _m.board.in_bounds(b)) or _caso.randf() > 0.7: continue
		var n := Vector3(b.x - a.x, 0, b.y - a.y); var c := Vector3((a.x + b.x) / 2.0 + 0.5, 0, (a.y + b.y) / 2.0 + 0.5); var l := n.cross(Vector3.UP); var s := 1.0 if _caso.randf() < 0.5 else -1.0; if _m.board.quota(b if s > 0 else a) > 0: s = -s
		for i in _caso.randi_range(2, 5): var g := _caso.randf_range(0.05, 0.11); _scatola(c + n * s * _caso.randf_range(0.12, 0.28) + l * _caso.randf_range(-0.42, 0.42) + Vector3(0, g * 0.3, 0), Vector3(g * 1.6, g * 0.7, g), _caso.randf_range(0, 180), Color(0.48, 0.20, 0.10).darkened(_caso.randf() * 0.3), 0.95, 0.0, 0.6)

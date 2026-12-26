class_name DettagliAvamposto
extends DettagliIncursione
## La fattoria vissuta e fortificata: assi alle finestre, cartelli, manifesti, reti mimetiche, lampadine, attrezzi, paglia, solchi, orme e sangue agli ingressi.
## Solo immagini: niente occupa una casella. Texture: strumenti/avamposto_texture.py. Modelli: strumenti/props_avamposto.py.
## Diviso in quadri da 7x5 caselle: ogni oggetto prende al massimo 8 luci.

const TEX_FATTORIA := preload("res://effetti/texture/avamposto.png")
const NUOVI_AVAMPOSTO := {morto = Rect2(0, 17, 2, 1), ultima = Rect2(2, 17, 2, 1), non_aprite = Rect2(0, 18, 2, 0.5), testa = Rect2(0, 18.5, 2, 0.5), tacche = Rect2(2, 18, 1, 1), graffi = Rect2(3, 18, 1, 1),
	solchi = Rect2(0, 19, 2, 1), paglia0 = Rect2(2, 19, 1, 1), paglia1 = Rect2(3, 19, 1, 1), avviso = Rect2(0, 20, 1, 1), disperso = Rect2(1, 20, 1, 1), orme = Rect2(2, 20, 2, 1)}
const Y := MappaAvamposto.G
const LEGNO_A := Color(0.235, 0.215, 0.19); const LEGNO_B := Color(0.15, 0.135, 0.12); const FERRO_A := Color(0.30, 0.31, 0.32); const NERO_A := Color(0.07, 0.07, 0.075); const RUGGINE_A := Color(0.36, 0.18, 0.10)

## Per terra: cosa, centro, misura, gradi, quanto si vede. L'altezza la da la casella.
const A_TERRA_AVAMPOSTO := [
	["solchi", Vector2(13.0, 18.9), Vector2(2.3, 1.7), 90, 0.9], ["solchi", Vector2(13.0, 16.8), Vector2(2.3, 1.7), 90, 0.9], ["solchi", Vector2(14.0, 15.2), Vector2(2.6, 1.6), 24, 0.8], ["solchi", Vector2(16.6, 15.0), Vector2(3.0, 1.5), 0, 0.8],
	["orme", Vector2(12.4, 18.6), Vector2(1.9, 0.9), 84, 0.9], ["orme", Vector2(12.6, 15.0), Vector2(1.9, 0.9), 70, 0.8], ["orme", Vector2(1.2, 11.6), Vector2(2.0, 0.9), 4, 0.95], ["orme", Vector2(3.4, 12.2), Vector2(2.0, 0.9), -14, 0.9], ["orme", Vector2(5.2, 14.8), Vector2(2.0, 0.9), -30, 0.7],
	["orme", Vector2(19.6, 1.0), Vector2(1.8, 0.9), -86, 0.95], ["orme", Vector2(19.8, 3.2), Vector2(1.8, 0.9), -96, 0.8], ["orme", Vector2(26.8, 7.5), Vector2(1.6, 0.8), 182, 0.9], ["orme", Vector2(26.8, 12.5), Vector2(1.6, 0.8), 178, 0.9], ["orme", Vector2(20.2, 10.4), Vector2(1.9, 0.9), 176, 0.6],
	["sangue", Vector2(2.6, 12.3), Vector2(1.5, 1.1), 200, 0.9], ["sangue", Vector2(12.7, 17.4), Vector2(1.5, 1.1), 100, 0.9], ["sangue", Vector2(20.5, 2.5), Vector2(1.4, 1.0), 260, 0.9], ["sangue", Vector2(25.5, 8.5), Vector2(1.2, 0.9), 10, 0.85], ["sangue", Vector2(1.1, 10.4), Vector2(1.5, 1.1), 40, 0.8], ["sangue", Vector2(14.6, 19.0), Vector2(1.5, 1.1), 310, 0.8],
	["scia", Vector2(18.6, 17.4), Vector2(2.6, 0.9), 6, 0.5],
	["paglia0", Vector2(18.5, 2.9), Vector2(1.8, 1.8), 0, 1.0], ["paglia1", Vector2(20.6, 3.6), Vector2(1.7, 1.7), 60, 0.95], ["paglia0", Vector2(17.2, 4.6), Vector2(1.7, 1.7), 130, 0.95], ["paglia1", Vector2(15.6, 5.3), Vector2(1.6, 1.6), 200, 0.95], ["paglia1", Vector2(18.6, 6.6), Vector2(1.5, 1.5), 20, 0.85], ["paglia0", Vector2(21.2, 4.8), Vector2(1.5, 1.5), 280, 0.95],
	["paglia0", Vector2(15.2, 3.2), Vector2(1.5, 1.5), 80, 1.0], ["paglia1", Vector2(14.6, 2.7), Vector2(1.3, 1.3), 10, 1.0], ["paglia1", Vector2(3.6, 16.4), Vector2(1.5, 1.5), 40, 0.8],
	["olio", Vector2(20.4, 15.5), Vector2(1.7, 1.7), 20, 0.9], ["olio2", Vector2(18.2, 10.9), Vector2(1.2, 1.2), 90, 0.9], ["olio2", Vector2(20.4, 8.4), Vector2(1.3, 1.3), 200, 0.85], ["olio", Vector2(18.4, 9.6), Vector2(1.0, 1.0), 140, 0.8],
	["tappeto", Vector2(12.1, 11.8), Vector2(2.2, 1.1), 4, 0.95], ["tappeto", Vector2(10.2, 8.1), Vector2(2.2, 1.1), -6, 0.95], ["stracci", Vector2(6.6, 13.3), Vector2(0.8, 0.8), 20, 1.0], ["telo", Vector2(3.0, 15.5), Vector2(1.5, 1.2), 12, 0.8], ["cartone", Vector2(16.4, 7.4), Vector2(0.9, 0.9), 24, 1.0],
	["alone", Vector2(11.6, 13.0), Vector2(1.5, 1.5), 0, 0.8], ["alone", Vector2(7.4, 10.8), Vector2(1.5, 1.5), 60, 0.8], ["fogli", Vector2(9.6, 11.6), Vector2(0.8, 0.8), 30, 0.95], ["fogli", Vector2(9.5, 7.2), Vector2(0.7, 0.7), 120, 0.95], ["fogli", Vector2(16.4, 11.4), Vector2(0.7, 0.7), 10, 0.9], ["vetri", Vector2(7.5, 14.4), Vector2(0.9, 0.9), 0, 1.0], ["vetri", Vector2(14.4, 12.5), Vector2(0.9, 0.9), 90, 1.0],
	["bossoli", Vector2(3.5, 16.7), Vector2(0.9, 0.9), 0, 1.0], ["bossoli", Vector2(10.5, 16.6), Vector2(0.9, 0.9), 120, 1.0], ["bossoli", Vector2(3.4, 2.5), Vector2(0.8, 0.8), 60, 1.0], ["bossoli", Vector2(24.6, 16.6), Vector2(0.8, 0.8), 200, 1.0], ["bossoli", Vector2(23.5, 9.5), Vector2(0.8, 0.8), 30, 1.0], ["bossoli", Vector2(7.5, 7.5), Vector2(0.8, 0.8), 300, 1.0], ["bossoli", Vector2(12.4, 6.7), Vector2(0.8, 0.8), 80, 1.0], ["bossoli", Vector2(2.7, 7.5), Vector2(0.8, 0.8), 10, 1.0], ["bossoli", Vector2(15.5, 12.5), Vector2(0.9, 0.9), 250, 1.0], ["bossoli", Vector2(18.5, 16.5), Vector2(0.8, 0.8), 40, 1.0], ["bossoli", Vector2(9.0, 2.6), Vector2(0.8, 0.8), 15, 1.0]]
## Dove stanno le lampade: posto, calda o no, forza, raggio. MappaAvamposto ci accende le luci.
const LUCI := [[Vector3(7.5, 2.62, 11.9), 2.3, 4.6], [Vector3(12.0, 2.62, 11.9), 2.3, 4.6], [Vector3(10.0, 3.85, 7.7), 2.2, 4.8], [Vector3(19.0, 3.0, 4.0), 2.6, 5.2], [Vector3(15.6, 3.7, 3.5), 1.4, 3.4], [Vector3(17.2, 3.05, 8.6), 2.6, 5.6],
	[Vector3(23.4, 1.9, 9.6), 1.6, 3.8], [Vector3(3.6, 2.6, 15.6), 1.8, 4.2], [Vector3(10.4, 2.55, 14.7), 1.7, 4.0], [Vector3(14.0, 3.0, 17.3), 2.4, 5.0], [Vector3(4.2, 2.5, 10.6), 1.5, 4.0], [Vector3(20.0, 2.7, 13.4), 1.8, 4.6]]

var _m: MappaCostruita


func prepara(m: Mappa) -> void:
	_m = m; _caso.seed = 2712; name = "DettagliAvamposto"
	for d in A_TERRA_AVAMPOSTO: _piano(d)
	for i in 20:   # cartacce e fili di paglia dove si vive
		var p := Vector2(_caso.randf_range(6.3, 21.7), _caso.randf_range(6.3, 17.6))
		if not m.board.is_crate(Vector2i(p)) and m.board.quota(Vector2i(p)) % 2 == 0: var k := _caso.randf_range(0.26, 0.5); _piano([["bolla", "paglia1", "pianta"][i % 3], p, Vector2(k, k), _caso.randf_range(0, 360), 0.85])
	_cavi(); _pareti()
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_FATTORIA); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione))
	_finestre_sbarrate(); _lampade(); _reti(); _casa(); _fienile(); _cortile_e_trincea(); _fuori()
	_a_quadri([_p, _n, _uv, _r, _c, _i], mat, "Disegni", false); _a_quadri([_vp, _vn, _vuv, _vuv2, _vc, _vi], m.mats[0], "DettagliVissuti", true)


## Un oggetto per quadro. Prima i vertici restano in fila, quindi basta rinumerare.
func _a_quadri(d: Array, mat: Material, come: String, ombra: bool) -> void:
	var q := {}; var nuovo := PackedInt32Array(); nuovo.resize(d[0].size()); nuovo.fill(-1); var di := PackedInt32Array(); di.resize(d[0].size())
	var pv: PackedVector3Array = d[0]; var nv: PackedVector3Array = d[1]; var u1: PackedVector2Array = d[2]; var u2: PackedVector2Array = d[3]; var cv: PackedColorArray = d[4]; var ix: PackedInt32Array = d[5]
	for t in range(0, ix.size(), 3):
		var c := (pv[ix[t]] + pv[ix[t + 1]] + pv[ix[t + 2]]) / 3.0; var k := clampi(int(c.x / 7), 0, 3) + 4 * clampi(int(c.z / 5), 0, 3)
		if not q.has(k): q[k] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
		var a: Array = q[k]
		for j in 3:
			var v := ix[t + j]
			if nuovo[v] < 0 or di[v] != k: nuovo[v] = a[0].size(); di[v] = k; a[0].append(pv[v]); a[1].append(nv[v]); a[2].append(u1[v]); a[3].append(u2[v]); a[4].append(cv[v])
			a[5].append(nuovo[v])
	for k in q: var n := MeshInstance3D.new(); n.name = "%s%d" % [come, k]; n.mesh = _chiudi(q[k]); n.material_override = mat; n.cast_shadow = SHADOW_CASTING_SETTING_ON if ombra else SHADOW_CASTING_SETTING_OFF; add_child(n)


func _punto(p: Vector3, n: Vector3, uv: Vector2, visto: float, ruvido: float) -> void: _p.append(p); _n.append(n); _uv.append(uv / Vector2(4, 21)); _r.append(Vector2(ruvido, 0)); _c.append(Color(1, 1, 1, visto))


func _quadro(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto: float, ruvido: float) -> void:
	if not NUOVI_AVAMPOSTO.has(cosa):
		var prima := _c.size(); super(cosa, centro, x, giu, n, misura, visto, ruvido)
		if cosa in ["fogli", "bolla", "pianta", "cartone", "telo"]: for i in range(prima, _c.size()): _c[i] = Color(0.40, 0.35, 0.26, visto)   # carta vecchia e infangata
		return
	var q: Rect2 = NUOVI_AVAMPOSTO[cosa]; var k := _p.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _punto(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y, n, q.position + a * q.size, visto, ruvido)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


func _alto(p: Vector2) -> float: return _m.board.quota(Vector2i(p)) * Quota.MEZZO


## Sul terreno mosso il disegno sta un filo piu su, e si taglia alla casella: mai mezzo nel vuoto della trincea o sotto un piano.
func _piano(d: Array) -> void:
	var g := deg_to_rad(d[3]); var x := Vector3(cos(g), 0, -sin(g)); var y := _alto(d[1])
	var meta: Vector2 = d[2] * 0.5; var mis: Vector2 = d[2]
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var v: Vector3 = Vector3(d[1].x, 0, d[1].y) + x * q.x * meta.x * 0.7 + x.cross(Vector3.UP) * q.y * meta.y * 0.7; var c := Vector2i(floori(v.x), floori(v.z))
		if _m.board.in_bounds(c) and _m.board.quota(c) != _m.board.quota(Vector2i(d[1])): mis = mis.min(Vector2(0.95, 0.95) * mis / maxf(mis.x, mis.y)); break
	_quadro(d[0], Vector3(d[1].x, y + 0.012 + 0.0012 * (_p.size() / 4 % 6), d[1].y), x, x.cross(Vector3.UP), Vector3.UP, mis, d[4], 0.35 if d[0].begins_with("olio") else 0.9)


func _asse(a: Vector3, b: Vector3, largo: float, alto: float, tinta: Color, ruvido := 0.85, metallo := 0.0, tipo := 0) -> void:
	var prima := _vp.size(); var z := (b - a).normalized(); var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).cross(z).normalized(); var base := Basis(x, z.cross(x), z)
	_scatola(Vector3.ZERO, Vector3(largo, alto, a.distance_to(b)), 0, tinta, ruvido, metallo, 0.6, tipo)
	for i in range(prima, _vp.size()): _vp[i] = (a + b) / 2 + base * _vp[i]; _vn[i] = base * _vn[i]


func _tinta(c: Color, q := 0.2) -> Color: var k := 1.0 + _caso.randf_range(-q, q); return Color(c.r * k, c.g * k, c.b * k)


## Cavo appeso tra due punti; con le lampadine se n > 0.
func _filo(a: Vector3, b: Vector3, pancia: float, lampadine := 0) -> void:
	var prima := a
	for i in range(1, 11): var t := i / 10.0; var p := a.lerp(b, t) - Vector3(0, 4.0 * t * (1.0 - t) * pancia, 0); _asse(prima, p, 0.014, 0.014, NERO_A, 0.8); prima = p
	for i in lampadine:
		var t := (i + 0.5) / lampadine; var p := a.lerp(b, t) - Vector3(0, 4.0 * t * (1.0 - t) * pancia + 0.03, 0)
		_scatola(p, Vector3(0.026, 0.05, 0.026), 0, NERO_A, 0.6, 0.3, 0.2); _scatola(p - Vector3(0, 0.05, 0), Vector3(0.044, 0.056, 0.044), 45, Color(1.0, 0.70, 0.34), 0.3, 0.0, 0.0, 5)


## Assi inchiodate col disegno sopra. n: da che parte guarda.
func _cartello(cosa: String, c: Vector3, n: Vector3, mis: Vector2, quante := 3) -> void:
	var l := Vector3.UP.cross(n)
	for i in quante:
		var h := mis.y / quante; var o := c + Vector3(0, mis.y * 0.5 - h * (i + 0.5), 0) + l * _caso.randf_range(-0.03, 0.03); var storto := _caso.randf_range(-0.012, 0.012)
		_asse(o - l * mis.x * 0.52 - Vector3(0, storto, 0), o + l * mis.x * 0.52 + Vector3(0, storto, 0), 0.030, h * 0.94, _tinta(LEGNO_A, 0.16), 0.9)
	_quadro(cosa, c + n * 0.022, l, Vector3.DOWN, n, mis * 0.94, 1.0, 0.85)


# --- disegni

func _cavi() -> void:
	for s in [["cavo", 0.08, 0.5, 1.0, [Vector2(17.1, 10.2), Vector2(16.2, 9.7), Vector2(15.4, 10.1), Vector2(14.15, 9.6)]], ["cavo", 0.08, 0.5, 1.0, [Vector2(17.6, 10.0), Vector2(18.4, 8.6), Vector2(18.0, 7.2), Vector2(18.35, 6.1)]],
		["cavo", 0.08, 0.5, 1.0, [Vector2(17.6, 11.0), Vector2(18.3, 12.4), Vector2(18.2, 14.2), Vector2(17.6, 16.2), Vector2(18.6, 17.5), Vector2(21.4, 17.6), Vector2(23.7, 17.5)]]]:
		var k := _p.size(); _striscia([s[0], s[1], s[2], s[3], _morbida(s[4])]); for i in range(k, _p.size()): _p[i].y += Y + 0.012


func _pareti() -> void:
	var u := Vector3.BACK; var c := 0.088   # la faccia dell'intonaco
	for d in [["avviso", Vector3(8.5, Y + 0.56, 14 + c), u, Vector2(0.62, 0.62)], ["disperso", Vector3(10.32, Y + 0.58, 14 + c), u, Vector2(0.50, 0.50)], ["disperso", Vector3(10.72, Y + 0.54, 14 + c), u, Vector2(0.50, 0.50)], ["raffica", Vector3(6.5, Y + 0.5, 14 + c), u, Vector2(0.9, 0.75)], ["avviso", Vector3(14 + c, Y + 0.55, 13.5), Vector3.RIGHT, Vector2(0.60, 0.60)], ["raffica", Vector3(14 + c, Y + 0.5, 10.45), Vector3.RIGHT, Vector2(0.9, 0.75)],
		["tacche", Vector3(7.45, Y + 0.66, 10.012), u, Vector2(0.80, 0.80)], ["quadro0", Vector3(6.6, Y + 0.80, 10.012), u, Vector2(0.40, 0.40)], ["quadro1", Vector3(13.4, Y + 0.76, 10.012), u, Vector2(0.44, 0.44)], ["orologio", Vector3(11.45, Y + 0.84, 10.012), u, Vector2(0.32, 0.32)], ["giorni", Vector3(12.5, Y + 0.84, 10.012), u, Vector2(1.2, 0.30)],
		["piano", Vector3(9.5, 2 * Y + 0.56, 6 + c), u, Vector2(1.10, 0.55)], ["bacheca", Vector3(11.5, 2 * Y + 0.62, 6 + c), u, Vector2(0.52, 0.52)], ["graffi", Vector3(8.98, Y + 0.45, 14 + c + 0.002), u, Vector2(0.42, 0.62)], ["graffi", Vector3(10.98, Y + 0.45, 14 + c + 0.002), u, Vector2(0.42, 0.62)], ["graffi", Vector3(6 - c, Y + 0.46, 12.6), Vector3.LEFT, Vector2(0.5, 0.7)], ["sangue", Vector3(12.4, Y + 0.40, 14 + c), u, Vector2(0.9, 0.62)]]:
		_quadro(d[0], d[1], Vector3.UP.cross(d[2]), Vector3.DOWN, d[2], d[3], 1.0, 0.8)
	_cartello("ultima", Vector3(13.02, Y + 0.60, 14.105), u, Vector2(1.36, 0.68), 4); _cartello("morto", Vector3(7.5, Y + 0.70, 18.155), u, Vector2(1.7, 0.80), 4); _cartello("non_aprite", Vector3(15.0, Y + 0.96, 17.955), u, Vector2(1.7, 0.42), 2)
	_cartello("testa", Vector3(17.0, Y + 1.06, 6.150), u, Vector2(1.76, 0.44), 2); _cartello("non_aprite", Vector3(21.0, Y + 0.95, 6.150), u, Vector2(1.5, 0.375), 2)


# --- in rilievo

## Persiane aperte e assi inchiodate: il vetro in mezzo resta in vista, ci si spara attraverso.
func _finestre_sbarrate() -> void:
	for f in _m.finestre:
		var a: Vector2i = f[0]; var b: Vector2i = f[1]; var dentro := a if MappaAvamposto.CASA.has_point(a) else b; var fuori: Vector2i = b if dentro == a else a; var n := Vector3((fuori - dentro).x, 0, (fuori - dentro).y); var l := Vector3(absf(n.z), 0, absf(n.x))
		var c := (Vector3(a.x + b.x, 0, a.y + b.y)) / 2 + Vector3(0.5, Y, 0.5)
		for k: int in [-1, 1]:
			var acc := Vector2i(int(l.x), int(l.z)) * k
			if [a + acc, b + acc] in _m.doors: continue
			_asse(c + l * 0.52 * k + n * 0.11 + Vector3(0, 0.62, 0), c + l * 0.86 * k + n * 0.13 + Vector3(0, 0.62, 0), 0.03, 0.56, Color(0.13, 0.20, 0.16), 0.8); for i in 5: _asse(c + l * 0.55 * k + n * 0.135 + Vector3(0, 0.40 + 0.11 * i, 0), c + l * 0.83 * k + n * 0.150 + Vector3(0, 0.40 + 0.11 * i, 0), 0.02, 0.05, Color(0.17, 0.25, 0.20), 0.8)
		for q in [[0.47, 0.02], [0.86, -0.035]]: _asse(c - l * 0.62 + n * 0.17 + Vector3(0, q[0] - q[1], 0), c + l * 0.62 + n * 0.17 + Vector3(0, q[0] + q[1], 0), 0.03, 0.10, _tinta(LEGNO_A), 0.9); for k in [-1, 1]: _scatola(c + l * 0.55 * k + n * 0.19 + Vector3(0, q[0], 0), Vector3(0.022, 0.022, 0.022), 0, FERRO_A, 0.4, 0.7, 0.4)
		_asse(c - l * 0.50 + n * 0.12 + Vector3(0, 0.355, 0), c + l * 0.50 + n * 0.12 + Vector3(0, 0.355, 0), 0.14, 0.035, _tinta(LEGNO_B), 0.9)


func _lampade() -> void:
	for d in LUCI:   # il piatto di latta e la lampadina
		var p: Vector3 = d[0] + Vector3(0, 0.12, 0); _tubo(p + Vector3(0, 0.05, 0), p + Vector3(0, 0.13, 0), 0.022, NERO_A); _tubo(p, p + Vector3(0, 0.05, 0), 0.10, Color(0.16, 0.22, 0.18)); _scatola(p + Vector3(0, 0.055, 0), Vector3(0.15, 0.012, 0.15), 22, Color(0.16, 0.22, 0.18), 0.5, 0.4, 0.8); _scatola(p - Vector3(0, 0.03, 0), Vector3(0.060, 0.07, 0.060), 45, Color(1.0, 0.76, 0.42), 0.3, 0.0, 0.0, 5)
	var t := func(i: int) -> Vector3: return LUCI[i][0] + Vector3(0, 0.24, 0)
	_filo(Vector3(6, 3.35, 10.1), t.call(0), 0.06); _filo(t.call(0), t.call(1), 0.22); _filo(t.call(1), Vector3(14, 3.35, 10.1), 0.06)
	# dal colmo del fienile alla casa, sopra il cortile: la luce della sera
	_filo(Vector3(18, Y + 2.15, 6), t.call(5), 0.10, 4); _filo(t.call(5), Vector3(14, 3.45, 9.9), 0.25, 6); _filo(Vector3(22, Y + 2.15, 6), t.call(11), 0.35, 8); _filo(t.call(11), Vector3(16, Y + 2.05, 18), 0.25, 5)
	for i in [6, 7, 8, 10, 11]: var p: Vector3 = t.call(i); var q: Vector3 = {6: Vector3(23.02, 0.6, 9.98), 7: Vector3(3.02, Y, 15.03), 8: Vector3(9.98, Y, 14.16), 10: Vector3(4.02, Y, 10.98), 11: Vector3(20.98, Y, 13.03)}[i]; _asse(q, Vector3(q.x, p.y + 0.10, q.z), 0.07, 0.07, _tinta(LEGNO_B)); _asse(Vector3(q.x, p.y + 0.04, q.z), p, 0.045, 0.045, _tinta(LEGNO_B)); _asse(Vector3(q.x, p.y - 0.25, q.z), Vector3(q.x, p.y + 0.02, q.z).lerp(p, 0.6), 0.035, 0.035, _tinta(LEGNO_B))
	_filo(t.call(9), Vector3(14, Y + 2.05, 18), 0.0); _filo(t.call(2), Vector3(10, 3.95, 6.1), 0.05); _filo(t.call(3), Vector3(19, 4.0, 4.0), 0.0); _filo(t.call(4), Vector3(15.6, 4.05, 4.0), 0.0)


## Reti mimetiche appese: corde e tanti pezzetti di stoffa. Solo lungo i muri e sulle torri, mai sopra chi gioca.
func _reti() -> void:
	for d in [[Vector3(2.2, Y + 1.40, 18.20), Vector3(5.8, Y + 1.34, 18.20), 0.95, Vector3.BACK], [Vector3(1.80, Y + 1.36, 14.1), Vector3(1.80, Y + 1.38, 17.9), 0.90, Vector3.LEFT], [Vector3(24.05, 2 * Y + 0.42, 18.20), Vector3(25.95, 2 * Y + 0.42, 18.20), 1.15, Vector3.BACK], [Vector3(4.10, 3 * Y + 0.40, 2.1), Vector3(4.10, 3 * Y + 0.40, 3.9), 0.90, Vector3.RIGHT], [Vector3(2.1, 3 * Y + 0.40, 4.10), Vector3(3.9, 3 * Y + 0.40, 4.10), 1.20, Vector3.BACK], [Vector3(19.0, Y + 0.80, 16.05), Vector3(22.0, Y + 0.72, 16.05), 0.45, Vector3.BACK]]:
		var a: Vector3 = d[0]; var b: Vector3 = d[1]; var alto: float = d[2]; var n: Vector3 = d[3]; var lungo := a.distance_to(b); var l := (b - a) / lungo
		_filo(a, b, 0.05); var file := int(alto / 0.12)
		for i in int(lungo / 0.13):
			var fino := file - _caso.randi_range(0, 3)
			for j in fino:
				if _caso.randf() < 0.16: continue
				var o := a + l * (0.13 * i + _caso.randf_range(0.0, 0.10)) + Vector3(0, -0.05 - 0.12 * j + _caso.randf_range(-0.03, 0.03), 0) + n * (0.03 + 0.03 * sin(i * 0.9 + j * 0.5) + _caso.randf_range(0, 0.02)); var g := _caso.randf_range(-0.7, 0.7)
				_asse(o - (l * cos(g) + Vector3.UP * sin(g)) * 0.075, o + (l * cos(g) + Vector3.UP * sin(g)) * 0.075, 0.012, _caso.randf_range(0.06, 0.11), _tinta([Color(0.15, 0.19, 0.10), Color(0.23, 0.22, 0.13), Color(0.10, 0.13, 0.08)][_caso.randi() % 3], 0.25), 0.98)


func _casa() -> void:
	var o := Vector3(8.8, Y + 1.15, 10.32)   # la canna della cucina, con le fascette e il cappello
	_tubo(o, Vector3(o.x, 3.95, o.z), 0.062, Color(0.13, 0.13, 0.135), 0.6, 0.5); for y in [2.75, 3.3]: _tubo(Vector3(o.x, y, o.z), Vector3(o.x, y + 0.05, o.z), 0.072, FERRO_A)
	_tubo(Vector3(o.x, 4.02, o.z), Vector3(o.x, 4.05, o.z), 0.13, RUGGINE_A); for k in [-1, 1]: _asse(Vector3(o.x + 0.05 * k, 3.92, o.z), Vector3(o.x + 0.07 * k, 4.03, o.z), 0.012, 0.012, FERRO_A)
	# mensola con barattoli e pentole appese sopra la cucina
	for q in [[6.95, 7.95, Y + 0.98]]:
		_asse(Vector3(q[0] - 0.8, q[2], 10.10), Vector3(q[1], q[2], 10.10), 0.17, 0.03, _tinta(LEGNO_A)); for i in 9: var h := _caso.randf_range(0.07, 0.14); var x: float = q[0] - 0.72 + 0.19 * i; _tubo(Vector3(x, q[2] + 0.015, 10.10), Vector3(x, q[2] + 0.015 + h, 10.10), 0.034, [Color(0.45, 0.10, 0.07), Color(0.50, 0.42, 0.22), FERRO_A, Color(0.14, 0.26, 0.16)][i % 4], 0.4, 0.3)
	for i in 3: var x := 8.1 + 0.16 * i; _tubo(Vector3(x, Y + 0.86, 10.05), Vector3(x, Y + 0.86, 10.08), 0.055 + 0.012 * i, Color(0.36, 0.20, 0.10), 0.35, 0.8); _asse(Vector3(x, Y + 0.90, 10.06), Vector3(x, Y + 1.04, 10.03), 0.014, 0.012, NERO_A)
	# cataste e secchio, tegole cadute e calcinacci ai piedi dei muri
	for i in 14: var r := 0.045; _tubo(Vector3(13.72 + 0.0, Y + 0.05 + 0.088 * (i / 5), 13.18 + 0.093 * (i % 5) + 0.045 * ((i / 5) % 2)), Vector3(13.90, Y + 0.05 + 0.088 * (i / 5), 13.18 + 0.093 * (i % 5) + 0.045 * ((i / 5) % 2)), r, _tinta(LEGNO_B, 0.3), 0.95, 0.0)
	for w in _m.muri:
		if w[2] != "casa": continue
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; var n := Vector3(b.x - a.x, 0, b.y - a.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var c := Vector3(a.x + b.x, 0, a.y + b.y) / 2 + Vector3(0.5, 0, 0.5)
		for lato in [[a, -1.0], [b, 1.0]]:
			if _m.board.quota(lato[0]) % 2 == 1 or w[3] == "porta": continue
			var y := _alto(Vector2(lato[0]) + Vector2(0.5, 0.5)); if y > Y + 0.1 and not w[3] in ["su", "feritoia su", "rotto"]: continue
			for i in _caso.randi_range(1, 5): var g := _caso.randf_range(0.03, 0.10); _scatola(c + n * lato[1] * _caso.randf_range(0.12, 0.26) + l * _caso.randf_range(-0.45, 0.45) + Vector3(0, y + g * 0.28, 0), Vector3(g * 1.6, g * 0.6, g), _caso.randf_range(0, 180), Color(0.42, 0.39, 0.33) if _caso.randf() < 0.5 else Color(0.38, 0.17, 0.10), 0.95, 0.0, 0.7)


func _fienile() -> void:
	var z := 2.12   # attrezzi appesi alla parete di fondo
	for d in [[14.9, 0], [15.3, 1], [17.2, 0], [17.7, 2], [16.3, 3]]:
		var x: float = d[0]; var b := (2 * Y if x < 16 else Y) + 0.18
		if d[1] != 3: _asse(Vector3(x, b, z), Vector3(x + 0.04, b + 1.0, z), 0.026, 0.026, _tinta(LEGNO_A))
		match int(d[1]):
			0: for k in [-1, 0, 1]: _asse(Vector3(x + 0.04 + 0.055 * k, b + 1.02, z), Vector3(x + 0.04 + 0.060 * k, b + 1.24, z), 0.012, 0.012, FERRO_A, 0.4, 0.8)   # forcone
			1: _asse(Vector3(x + 0.04, b + 1.0, z), Vector3(x + 0.04, b + 1.24, z), 0.03, 0.17, Color(0.24, 0.25, 0.26), 0.45, 0.7)   # badile
			2: _asse(Vector3(x + 0.04, b + 0.98, z), Vector3(x - 0.34, b + 0.86, z), 0.014, 0.05, FERRO_A, 0.35, 0.8)   # falce
			3: for i in 12: var g := TAU * i / 12.0; var h := TAU * (i + 1) / 12.0; _asse(Vector3(x + cos(g) * 0.16, b + 0.72 + sin(g) * 0.20, z), Vector3(x + cos(h) * 0.16, b + 0.72 + sin(h) * 0.20, z), 0.034, 0.034, Color(0.46, 0.36, 0.20), 0.95)   # corda
	for i in 90:   # fili di paglia che escono dalle assi del soppalco
		var x := _caso.randf_range(14.0, 16.0); _asse(Vector3(x, 2 * Y, 5.02 if x < 15.0 else 4.04), Vector3(x + _caso.randf_range(-0.1, 0.1), 2 * Y - _caso.randf_range(0.05, 0.22), (5.02 if x < 15.0 else 4.04) + 0.05), 0.010, 0.006, _tinta(Color(0.60, 0.46, 0.20), 0.25), 0.95)
	for i in 5: _asse(Vector3(18.4 + 0.42 * i, Y + 2.38, 2.9), Vector3(18.4 + 0.42 * i + _caso.randf_range(-0.05, 0.05), Y + 2.38, 2.95), 0.02, 0.02, NERO_A)


func _cortile_e_trincea() -> void:
	# pietre attorno al generatore e canna di scarico verso l'alto
	_tubo(Vector3(17.86, Y + 0.72, 10.28), Vector3(17.86, Y + 1.12, 10.28), 0.034, RUGGINE_A, 0.6, 0.5)
	for i in 14: var a := TAU * i / 14.0; _scatola(Vector3(17.5 + cos(a) * 0.62, Y + 0.02, 10.5 + sin(a) * 0.62), Vector3(0.16, 0.07, 0.11), rad_to_deg(-a) + _caso.randf_range(-20, 20), _tinta(Color(0.30, 0.28, 0.25), 0.25), 0.95, 0.0, 0.7)
	# pale e fucili non se ne lasciano: attrezzi da scavo contro le assi
	for p in [Vector3(22.10, 0.62, 9.4), Vector3(24.1, 0.62, 11.86), Vector3(22.12, 0.62, 11.3)]: _asse(p, p + Vector3(-0.02, 0.86, 0.05), 0.026, 0.026, _tinta(LEGNO_A)); _asse(p + Vector3(0, -0.01, 0), p + Vector3(0, 0.20, 0.01), 0.02, 0.15, Color(0.22, 0.22, 0.22), 0.5, 0.6)
	# cassette, latte e bossoli lungo i muri del campo
	for d in [[Vector3(6.2, Y, 17.62), 10], [Vector3(9.25, Y, 17.6), -6], [Vector3(19.2, Y, 17.6), 4], [Vector3(2.4, Y, 8.6), 80], [Vector3(24.25, 2 * Y, 17.7), 8], [Vector3(3.6, 3 * Y, 2.25), 0], [Vector3(16.35, Y, 13.86), 3], [Vector3(24.6, 0.6, 8.25), 12]]:
		var p: Vector3 = d[0]; _scatola(p + Vector3(0, 0.07, 0), Vector3(0.28, 0.14, 0.15), d[1], Color(0.19, 0.22, 0.13), 0.6, 0.3, 0.8); _scatola(p + Vector3(0, 0.148, 0), Vector3(0.29, 0.02, 0.16), d[1], Color(0.14, 0.17, 0.10), 0.6, 0.3, 0.8); _asse(p + Vector3(-0.05, 0.17, 0), p + Vector3(0.05, 0.17, 0), 0.02, 0.014, FERRO_A, 0.4, 0.8)
	for w in _m.muri:   # erba alta ai piedi della palizzata, qualche asse e latta inchiodata
		if w[2] != "mura" or w[3] == "porta": continue
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; var n := Vector3(b.x - a.x, 0, b.y - a.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var c := Vector3(a.x + b.x, 0, a.y + b.y) / 2 + Vector3(0.5, Y - 0.02, 0.5)
		for lato in [[a, -1.0], [b, 1.0]]: if _m.board.quota(lato[0]) == 2: for i in _caso.randi_range(1, 4): _ciuffo(c + n * lato[1] * _caso.randf_range(0.17, 0.30) + l * _caso.randf_range(-0.48, 0.48), _caso.randf_range(0.14, 0.34))
	# due stracci bianchi al vento sulle punte del filo, perche si veda da lontano
	for f in (_m as MappaAvamposto).fili: var c := (Mappa.at(f[0]) + Mappa.at(f[1])) / 2; for s in [-0.3, 0.22]: _asse(c + Vector3(0.02, 0.44, s), c + Vector3(0.05, 0.27, s + 0.02), 0.01, 0.07, _tinta(Color(0.44, 0.40, 0.33)), 0.95)


## Sei fili d'erba secca, visti dai due lati.
func _ciuffo(p: Vector3, h: float) -> void:
	for i in 6:
		var a := _caso.randf() * TAU; var d := Vector3(cos(a), 0, sin(a)); var l := Vector3(-d.z, 0, d.x) * _caso.randf_range(0.010, 0.018); var o := p + d * 0.03; var su := p + d * h * _caso.randf_range(0.2, 0.55) + Vector3(0, h * _caso.randf_range(0.7, 1.1), 0); var t := _tinta(Color(0.20, 0.21, 0.09).lerp(Color(0.38, 0.32, 0.16), _caso.randf()), 0.2); var k := _vp.size()
		for v: Vector3 in [o - l, o + l, su]: _vp.append(v); _vn.append((Vector3.UP + d * 0.5).normalized()); _vuv.append(Vector2(0.95, 0)); _vuv2.append(Vector2(0, 0)); _vc.append(Color(t, 0.92))
		_vi.append_array([k, k + 1, k + 2, k, k + 2, k + 1])


## Il campo morto: erba, sassi, lo steccato a pezzi e tre croci sotto l'albero.
func _fuori() -> void:
	var dentro := Rect2(MappaAvamposto.FORTE).grow(0.25)
	for i in 420:
		var p := Vector2(_caso.randf_range(0.2, 27.8), _caso.randf_range(0.2, 19.8)); if dentro.has_point(p) or absf(p.x - 13.0) < 1.0 and p.y > 17: continue
		_ciuffo(Vector3(p.x, Y - 0.03, p.y), _caso.randf_range(0.10, 0.30)); if i % 5 == 0: var g := _caso.randf_range(0.05, 0.15); _scatola(Vector3(p.x + 0.2, Y + g * 0.15, p.y), Vector3(g * 1.4, g * 0.7, g), _caso.randf_range(0, 180), _tinta(Color(0.27, 0.25, 0.23), 0.25), 0.95, 0.0, 0.7)
	for d in [[Vector3(0.12, Y, 0.3), Vector3(0.12, Y, 6.4)], [Vector3(6.4, Y, 0.10), Vector3(17.0, Y, 0.10)], [Vector3(27.88, Y, 16.2), Vector3(27.88, Y, 19.8)], [Vector3(0.12, Y, 17.2), Vector3(0.12, Y, 19.8)]]:   # lungo il taglio
		var a: Vector3 = d[0]; var b: Vector3 = d[1]; var n := int(a.distance_to(b) / 0.85)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n); var via := _caso.randf_range(-0.08, 0.08); _asse(p, p + Vector3(via, 0.55, via), 0.07, 0.07, _tinta(LEGNO_B))
			if i < n: var q := a.lerp(b, float(i + 1) / n); for y in [0.22, 0.44]: if _caso.randf() < 0.72: _asse(p + Vector3(0, y, 0), q + Vector3(0, y + _caso.randf_range(-0.12, 0.05), 0), 0.03, 0.075, _tinta(LEGNO_A))
	for d in [Vector3(22.22, Y, 19.45), Vector3(22.80, Y, 19.62), Vector3(22.66, Y, 19.18)]:
		var s := _caso.randf_range(-0.05, 0.05); _asse(d, d + Vector3(s, 0.52, 0), 0.05, 0.035, _tinta(LEGNO_A)); _asse(d + Vector3(-0.15, 0.37, 0.01), d + Vector3(0.15 + s, 0.38, 0.01), 0.035, 0.05, _tinta(LEGNO_A))

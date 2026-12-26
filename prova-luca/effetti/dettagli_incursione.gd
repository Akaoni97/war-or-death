class_name DettagliIncursione
extends DettagliUffici
## Il covo dell'Incursione: le due stanze vissute (scritte, mattoni scoperti, tubi, calcinacci, bossoli) e i locali attorno, oltre i muri.
## Solo immagini. Dentro le stanze niente occupa una casella: tutto e piatto o attaccato ai muri. Quello che ingombra sta fuori, dove non si cammina.
## Texture: strumenti/incursione_texture.py. Modelli nuovi: strumenti/props_incursione.py.

const TEX_COVO := preload("res://effetti/texture/incursione.png")
const NUOVI_INCURSIONE := {piano = Rect2(0, 12, 2, 1), assi0 = Rect2(2, 12, 1, 1), assi1 = Rect2(3, 12, 1, 1), tappeto = Rect2(0, 13, 2, 1), telo = Rect2(2, 13, 1, 1), stracci = Rect2(3, 13, 1, 1),
	mattoni0 = Rect2(0, 14, 1, 1), mattoni1 = Rect2(1, 14, 1, 1), raffica = Rect2(2, 14, 1, 1), scia = Rect2(0, 16, 2, 1), griglia = Rect2(2, 16, 1, 1), stanza1 = Rect2(3, 14, 1, 0.5), stanza2 = Rect2(3, 14.5, 1, 0.5), nessuno = Rect2(0, 15, 2, 0.5), giorni = Rect2(0, 15.5, 2, 0.5), bossoli = Rect2(2, 15, 1, 1), sangue = Rect2(3, 15, 1, 1)}

## Dentro, per terra: cosa, centro, misura, gradi, quanto si vede.
const DENTRO := [
	["stanza1", Vector2(2.1, 4.5), Vector2(2.4, 1.2), 90, 0.55], ["stanza2", Vector2(15.9, 4.5), Vector2(2.4, 1.2), -90, 0.6],
	["calcinacci", Vector2(1.3, 0.9), Vector2(2.0, 2.0), 20, 0.9], ["calcinacci", Vector2(7.7, 8.0), Vector2(1.7, 1.7), 200, 0.9], ["calcinacci", Vector2(16.6, 8.0), Vector2(2.0, 2.0), 90, 0.9], ["calcinacci", Vector2(10.2, 1.0), Vector2(1.7, 1.7), 300, 0.9], ["calcinacci", Vector2(7.6, 3.0), Vector2(1.4, 1.4), 120, 0.7], ["calcinacci", Vector2(10.5, 6.0), Vector2(1.4, 1.4), 45, 0.7],
	["alone", Vector2(4.4, 1.4), Vector2(1.7, 1.7), 0, 0.8], ["alone", Vector2(0.9, 6.6), Vector2(1.5, 1.5), 70, 0.8], ["alone", Vector2(13.4, 7.6), Vector2(1.7, 1.7), 190, 0.8], ["olio2", Vector2(17.0, 2.4), Vector2(1.3, 1.3), 50, 0.7], ["olio", Vector2(5.1, 6.6), Vector2(1.1, 1.1), 10, 0.6], ["olio2", Vector2(12.6, 3.4), Vector2(1.2, 1.2), 130, 0.6],
	["griglia", Vector2(7.5, 7.5), Vector2(0.62, 0.62), 0, 1.0], ["griglia", Vector2(10.5, 1.5), Vector2(0.62, 0.62), 0, 1.0], ["telo", Vector2(2.4, 7.6), Vector2(1.5, 1.2), 12, 0.85], ["cartone", Vector2(3.7, 0.65), Vector2(0.9, 0.9), 8, 1.0], ["cartone", Vector2(4.5, 0.75), Vector2(0.85, 0.85), -14, 1.0], ["cartone", Vector2(16.9, 5.9), Vector2(0.9, 0.9), 78, 1.0], ["stracci", Vector2(0.65, 2.6), Vector2(0.8, 0.8), 40, 1.0], ["stracci", Vector2(12.2, 8.4), Vector2(0.8, 0.8), 150, 1.0], ["stracci", Vector2(5.4, 0.6), Vector2(0.6, 0.6), 260, 1.0],
	["tappeto", Vector2(15.6, 1.3), Vector2(2.3, 1.15), -7, 0.95],
	["bossoli", Vector2(6.7, 2.4), Vector2(0.9, 0.9), 0, 1.0], ["bossoli", Vector2(3.5, 5.6), Vector2(0.8, 0.8), 110, 1.0], ["bossoli", Vector2(11.3, 6.5), Vector2(0.9, 0.9), 200, 1.0], ["bossoli", Vector2(14.5, 3.4), Vector2(0.8, 0.8), 290, 1.0], ["bossoli", Vector2(9.7, 3.4), Vector2(0.7, 0.7), 60, 1.0],
	["sangue", Vector2(12.9, 4.9), Vector2(1.5, 1.1), 165, 0.75], ["sangue", Vector2(4.8, 3.2), Vector2(1.2, 0.9), 30, 0.65],
	["scia", Vector2(6.0, 4.5), Vector2(4.6, 1.9), 0, 0.5], ["scia", Vector2(12.0, 4.5), Vector2(4.6, 1.9), 180, 0.5], ["fogli", Vector2(1.0, 4.4), Vector2(0.7, 0.7), 20, 0.95], ["fogli", Vector2(16.4, 3.4), Vector2(0.7, 0.7), 100, 0.95], ["bolla", Vector2(6.2, 7.4), Vector2(0.32, 0.32), 40, 0.95], ["bolla", Vector2(11.6, 1.6), Vector2(0.32, 0.32), 200, 0.95], ["pianta", Vector2(5.9, 4.3), Vector2(0.42, 0.42), -20, 0.95], ["cartella", Vector2(13.6, 6.2), Vector2(0.42, 0.42), 70, 0.95], ["vetri", Vector2(8.3, 0.7), Vector2(0.9, 0.9), 0, 1.0], ["vetri", Vector2(9.7, 8.3), Vector2(0.9, 0.9), 90, 1.0]]
## Fuori, per terra.
const ATTORNO := [
	["tappeto", Vector2(11.2, -1.25), Vector2(2.4, 1.2), 4, 0.95], ["calcinacci", Vector2(-1.4, 6.9), Vector2(2.4, 2.4), 0, 1.0], ["calcinacci", Vector2(19.5, 1.0), Vector2(2.6, 2.6), 60, 1.0], ["calcinacci", Vector2(19.4, 5.4), Vector2(2.4, 2.4), 200, 1.0], ["olio", Vector2(15.0, -1.4), Vector2(1.6, 1.6), 0, 0.9], ["olio2", Vector2(-1.4, 2.8), Vector2(1.4, 1.4), 90, 0.8], ["olio2", Vector2(19.4, 7.6), Vector2(1.5, 1.5), 20, 0.9],
	["fogli", Vector2(5.4, -0.7), Vector2(0.8, 0.8), 30, 1.0], ["fogli", Vector2(7.5, -0.6), Vector2(0.7, 0.7), 140, 1.0], ["cartella", Vector2(6.6, -0.5), Vector2(0.42, 0.42), 60, 1.0], ["stracci", Vector2(1.7, -0.6), Vector2(0.8, 0.8), 0, 1.0], ["stracci", Vector2(13.0, -0.7), Vector2(0.7, 0.7), 80, 1.0], ["bossoli", Vector2(4.8, 9.9), Vector2(0.8, 0.8), 0, 1.0], ["bossoli", Vector2(13.7, 9.9), Vector2(0.8, 0.8), 90, 1.0],
	["calcinacci", Vector2(8.6, 9.9), Vector2(1.3, 1.3), 30, 0.9], ["sangue", Vector2(10.9, 9.9), Vector2(1.5, 0.8), 0, 0.8], ["telo", Vector2(2.2, 10.0), Vector2(1.6, 0.9), 3, 0.9], ["cartone", Vector2(15.8, 9.95), Vector2(0.9, 0.9), 12, 1.0], ["vetri", Vector2(-1.0, 4.9), Vector2(1.0, 1.0), 0, 1.0]]
## Ai muri: cosa, centro sul muro, da che parte guarda, misura.
const MURI_COVO := [
	["piano", Vector3(2.7, 0.52, 0), Vector3.BACK, Vector2(1.36, 0.68)], ["mattoni0", Vector3(5.2, 0.46, 0), Vector3.BACK, Vector2(1.1, 0.88)], ["volt", Vector3(7.75, 0.56, 0), Vector3.BACK, Vector2(0.36, 0.36)], ["raffica", Vector3(6.4, 0.52, 0), Vector3.BACK, Vector2(0.9, 0.75)],
	["nessuno", Vector3(14.35, 0.52, 0), Vector3.BACK, Vector2(2.1, 0.52)], ["mattoni1", Vector3(16.7, 0.46, 0), Vector3.BACK, Vector2(1.1, 0.88)], ["giorni", Vector3(10.6, 0.50, 0), Vector3.BACK, Vector2(1.5, 0.38)],
	["assi0", Vector3(0, 0.54, 1.9), Vector3.RIGHT, Vector2(0.86, 0.62)], ["mattoni1", Vector3(0, 0.44, 6.9), Vector3.RIGHT, Vector2(1.2, 0.86)], ["crepa", Vector3(0, 0.5, 3.1), Vector3.RIGHT, Vector2(0.9, 0.8)],
	["assi1", Vector3(18, 0.54, 7.1), Vector3.LEFT, Vector2(0.86, 0.62)], ["mattoni0", Vector3(18, 0.44, 2.0), Vector3.LEFT, Vector2(1.2, 0.86)], ["crepa", Vector3(18, 0.5, 6.0), Vector3.LEFT, Vector2(0.9, 0.8)],
	["raffica", Vector3(9, 0.50, 2.7), Vector3.LEFT, Vector2(1.0, 0.8)], ["raffica", Vector3(9, 0.50, 6.4), Vector3.RIGHT, Vector2(1.0, 0.8)], ["mattoni0", Vector3(9, 0.44, 7.6), Vector3.LEFT, Vector2(1.0, 0.85)], ["mattoni1", Vector3(9, 0.44, 1.3), Vector3.RIGHT, Vector2(1.0, 0.85)], ["estintore", Vector3(9, 0.52, 3.3), Vector3.LEFT, Vector2(0.34, 0.34)], ["estintore", Vector3(9, 0.52, 5.7), Vector3.RIGHT, Vector2(0.34, 0.34)],
	["mattoni1", Vector3(2.4, 0.46, 9), Vector3.FORWARD, Vector2(1.1, 0.86)], ["assi0", Vector3(7.0, 0.54, 9), Vector3.FORWARD, Vector2(0.86, 0.62)], ["bacheca", Vector3(14.4, 0.54, 9), Vector3.FORWARD, Vector2(0.6, 0.6)], ["mattoni0", Vector3(11.2, 0.46, 9), Vector3.FORWARD, Vector2(1.1, 0.86)],
	# il corridoio davanti: la faccia dei muri che si vede sempre
	["mattoni0", Vector3(3.9, 0.40, 9), Vector3.BACK, Vector2(1.2, 0.80)], ["raffica", Vector3(6.6, 0.48, 9), Vector3.BACK, Vector2(1.0, 0.8)], ["crepa", Vector3(9.0, 0.46, 9), Vector3.BACK, Vector2(1.0, 0.84)], ["nessuno", Vector3(11.4, 0.52, 9), Vector3.BACK, Vector2(1.7, 0.42)], ["mattoni1", Vector3(13.6, 0.42, 9), Vector3.BACK, Vector2(1.2, 0.82)], ["volt", Vector3(16.6, 0.52, 9), Vector3.BACK, Vector2(0.40, 0.40)], ["uscita", Vector3(1.4, 0.60, 9), Vector3.BACK, Vector2(0.7, 0.35)], ["raffica", Vector3(15.2, 0.46, 9), Vector3.BACK, Vector2(0.9, 0.7)],
	# i locali dietro
	["assi0", Vector3(1.0, 0.54, NORD), Vector3.BACK, Vector2(0.9, 0.64)], ["mattoni1", Vector3(3.0, 0.46, NORD), Vector3.BACK, Vector2(1.1, 0.86)], ["bacheca", Vector3(8.3, 0.54, NORD), Vector3.BACK, Vector2(0.6, 0.6)], ["quadro0", Vector3(10.0, 0.60, NORD), Vector3.BACK, Vector2(0.44, 0.44)], ["orologio", Vector3(12.5, 0.66, NORD), Vector3.BACK, Vector2(0.34, 0.34)], ["mattoni0", Vector3(14.4, 0.46, NORD), Vector3.BACK, Vector2(1.1, 0.86)], ["volt", Vector3(17.2, 0.56, NORD), Vector3.BACK, Vector2(0.4, 0.4)],
	["assi1", Vector3(EST, 0.54, 3.2), Vector3.LEFT, Vector2(0.9, 0.64)], ["crepa", Vector3(EST, 0.5, 7.0), Vector3.LEFT, Vector2(1.0, 0.84)], ["scale", Vector3(OVEST, 0.64, 1.4), Vector3.RIGHT, Vector2(0.7, 0.35)], ["mattoni0", Vector3(OVEST, 0.46, 5.6), Vector3.RIGHT, Vector2(1.1, 0.86)]]
const CAVI_COVO := [
	["cavo", 0.08, 0.5, 1.0, [Vector2(15.3, -1.6), Vector2(14.6, -0.9), Vector2(13.2, -1.1), Vector2(12.2, -0.4), Vector2(10.6, -0.5), Vector2(8.9, -0.3)]], ["cavo", 0.07, 0.5, 1.0, [Vector2(0.2, 0.3), Vector2(1.6, 0.35), Vector2(2.9, 0.2), Vector2(4.6, 0.32), Vector2(6.8, 0.2), Vector2(8.7, 0.4), Vector2(8.75, 2.6)]],
	["cavo", 0.07, 0.5, 1.0, [Vector2(17.8, 8.7), Vector2(16.2, 8.65), Vector2(14.6, 8.8), Vector2(12.9, 8.68), Vector2(10.4, 8.8), Vector2(9.25, 8.5), Vector2(9.28, 6.3)]]]
## Muri dei locali attorno: da, a, alti quanto. Quello davanti e basso, cosi la stanza si vede.
const NORD := -2.9; const OVEST := -2.4; const EST := 20.4; const SUD := 10.5
const LOCALI := [[Vector2(OVEST, NORD), Vector2(EST, NORD), 0.92], [Vector2(OVEST, NORD), Vector2(OVEST, SUD), 0.92], [Vector2(EST, NORD), Vector2(EST, SUD), 0.92], [Vector2(OVEST, SUD), Vector2(EST, SUD), 0.16],
	[Vector2(0, NORD), Vector2(0, -1.0), 0.92], [Vector2(4.5, NORD), Vector2(4.5, -0.95), 0.92], [Vector2(9, NORD), Vector2(9, -0.95), 0.92], [Vector2(13.6, NORD), Vector2(13.6, -0.95), 0.92], [Vector2(18, -1.9), Vector2(18, 0), 0.92], [Vector2(OVEST, 4.0), Vector2(-0.95, 4.0), 0.92], [Vector2(18.95, 4.4), Vector2(EST, 4.4), 0.92]]
## Le cose che ingombrano, tutte fuori: modello, posto, gradi.
const ARREDO := [
	["p_branda_m", Vector3(0.62, 0, -1.72), 0], ["p_branda_m", Vector3(1.85, 0, -1.72), 0], ["p_armadietti_m", Vector3(3.75, 0, -2.52), 0], ["p_scatoloni_m", Vector3(3.8, 0, -1.35), 20],
	["p_tavolo_piano_m", Vector3(6.3, 0, -1.55), 0], ["p_rastrelliera_m", Vector3(5.35, 0, -2.66), 0], ["p_schedario_m", Vector3(7.15, 0, -2.45), 0], ["p_militare_m", Vector3(8.3, 0, -2.1), -14], ["p_munizioni_m", Vector3(8.35, 0, -1.05), 90],
	["p_divano_m", Vector3(10.4, 0, -2.4), 0], ["p_stufa_m", Vector3(11.9, 0, -2.2), 0], ["p_scaffale_corto_m", Vector3(13.05, 0, -1.6), -90], ["p_pallet_m", Vector3(9.6, 0, -0.75), 12],
	["p_generatore_m", Vector3(15.2, 0, -2.2), 0], ["p_quadro_elettrico_m", Vector3(16.5, 0, NORD + 0.07), 0], ["p_taniche_m", Vector3(14.2, 0, -1.2), 30], ["p_barile_m", Vector3(17.4, 0, -2.2), 0], ["p_ups_m", Vector3(17.45, 0, -0.62), 90],
	["p_scale_m", Vector3(-1.85, 0, 0.3), 180], ["p_taniche_m", Vector3(-0.6, 0, 3.3), -20], ["p_pallet_m", Vector3(-1.8, 0, 3.2), 5], ["p_macerie_m", Vector3(-1.8, 0, 7.9), 30], ["p_scatoloni_m", Vector3(-1.85, 0, 4.75), 0], ["p_gomme_m", Vector3(-0.75, 0, 8.3), 0], ["p_sacchi_m", Vector3(-1.2, 0, 9.5), 12],
	["p_macerie_m", Vector3(19.7, 0, 0.0), 80], ["p_macerie_m", Vector3(19.2, 0, 1.0), 200], ["p_pilastro_m", Vector3(19.9, 0, -1.6), 0], ["p_cisterna_m", Vector3(19.7, 0, 3.0), 0], ["p_ribaltata_m", Vector3(19.7, 0, 5.3), 40], ["p_barile_m", Vector3(19.8, 0, 8.4), 60], ["p_taniche_m", Vector3(18.8, 0, 7.0), 100], ["p_pallet_m", Vector3(19.4, 0, 9.7), 30]]
## Lampade a gabbia ai muri: posto, da che parte guarda, colore. MappaIncursione ci mette le luci di fuori.
const LAMPADE := [[Vector3(2.4, 0.80, NORD), Vector3.BACK, Color(0.70, 0.86, 1.0)], [Vector3(6.3, 0.80, NORD), Vector3.BACK, Color(1.0, 0.82, 0.58)], [Vector3(15.4, 0.80, NORD), Vector3.BACK, Color(1.0, 0.76, 0.46)], [Vector3(OVEST, 0.80, 2.6), Vector3.RIGHT, Color(0.70, 0.86, 1.0)], [Vector3(OVEST, 0.80, 6.8), Vector3.RIGHT, Color(0.70, 0.86, 1.0)], [Vector3(EST, 0.80, 2.2), Vector3.LEFT, Color(1.0, 0.70, 0.40)], [Vector3(EST, 0.80, 6.8), Vector3.LEFT, Color(1.0, 0.62, 0.34)]]


func prepara(m: Mappa) -> void:
	_caso.seed = 2612
	for d in DENTRO + ATTORNO: _piano(d)
	for i in 26:   # cartacce, poche e lontane dalla porta
		var p := Vector2(_caso.randf_range(0.4, 17.6), _caso.randf_range(0.4, 8.6))
		if absf(p.x - 9.0) > 1.6 and not m.board.is_crate(Vector2i(p)): var k := _caso.randf_range(0.26, 0.34); _piano([["bolla", "bolla", "pianta"][i % 3], p, Vector2(k, k), _caso.randf_range(0, 360), 0.9])
	for s in CAVI_COVO: _striscia([s[0], s[1], s[2], s[3], _morbida(s[4])])
	for d in MURI_COVO: _quadro(d[0], d[1] + d[2] * FUORI, Vector3.UP.cross(d[2]), Vector3.DOWN, d[2], d[3], 1.0, 0.75)
	mesh = _chiudi([_p, _n, _uv, _r, _c, _i]); cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_COVO); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = mat
	_rilievo(m)
	var nodo := MeshInstance3D.new(); nodo.name = "DettagliVissuti"; nodo.mesh = _chiudi([_vp, _vn, _vuv, _vuv2, _vc, _vi]); nodo.cast_shadow = SHADOW_CASTING_SETTING_OFF; nodo.material_override = m.mats[0]; add_child(nodo)
	for a in ARREDO: m.put(a[0], a[1], a[2], m.mats[0])


func _chiudi(d: Array) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	for i in 6: a[[Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX][i]] = d[i]
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return am


## Texture alta quattro volte quella del magazzino.
func _punto(p: Vector3, n: Vector3, uv: Vector2, visto: float, ruvido: float) -> void: _p.append(p); _n.append(n); _uv.append(uv / Vector2(4, 17)); _r.append(Vector2(ruvido, 0)); _c.append(Color(1, 1, 1, visto))


func _quadro(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto: float, ruvido: float) -> void:
	if not NUOVI_INCURSIONE.has(cosa): super(cosa, centro, x, giu, n, misura, visto, ruvido); return
	var q: Rect2 = NUOVI_INCURSIONE[cosa]; var k := _p.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _punto(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y, n, q.position + a * q.size, visto, ruvido)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


# --- in rilievo

## Tubo a otto facce tra due punti.
func _tubo(a: Vector3, b: Vector3, r: float, tinta: Color, ruvido := 0.5, metallo := 0.6, usura := 0.8) -> void:
	pezzi_vissuti += 1
	var asse := (b - a).normalized(); var u := asse.cross(Vector3.UP if absf(asse.y) < 0.9 else Vector3.RIGHT).normalized(); var v := asse.cross(u); var k := _vp.size()
	for i in 9:
		var g := TAU * i / 8.0; var n := u * cos(g) + v * sin(g)
		for p: Vector3 in [a, b]: _vp.append(p + n * r); _vn.append(n); _vuv.append(Vector2(ruvido, metallo)); _vuv2.append(Vector2(0, usura)); _vc.append(Color(tinta, 0.92))
	for i in 8: var q := k + i * 2; _vi.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])


func _rilievo(m: Mappa) -> void:
	var ferro := Color(0.42, 0.45, 0.47); var scuro := Color(0.16, 0.17, 0.18); var calce := Color(0.48, 0.46, 0.43); var mattone := Color(0.42, 0.20, 0.13); var legno := Color(0.38, 0.27, 0.17); var ruggine := Color(0.40, 0.20, 0.11); var verde := Color(0.20, 0.30, 0.24)
	# tubi lungo i muri, con le staffe: dal muro sporgono dieci centimetri
	for d in [[Vector3(0.1, 0.80, 0.11), Vector3(8.9, 0.80, 0.11), 0.030, ferro], [Vector3(0.1, 0.715, 0.10), Vector3(4.2, 0.715, 0.10), 0.018, ruggine], [Vector3(9.1, 0.80, 0.11), Vector3(17.9, 0.80, 0.11), 0.034, ruggine], [Vector3(0.11, 0.80, 0.1), Vector3(0.11, 0.80, 8.9), 0.030, ferro], [Vector3(17.89, 0.80, 0.1), Vector3(17.89, 0.80, 8.9), 0.034, ruggine],
		[Vector3(0.1, 0.78, 8.89), Vector3(8.9, 0.78, 8.89), 0.024, verde], [Vector3(9.1, 0.78, 8.89), Vector3(17.9, 0.78, 8.89), 0.024, ferro], [Vector3(0.0, 0.76, 9.12), Vector3(18.0, 0.76, 9.12), 0.036, ruggine], [Vector3(0.0, 0.66, 9.10), Vector3(18.0, 0.66, 9.10), 0.020, ferro]]:
		var a: Vector3 = d[0]; var b: Vector3 = d[1]; _tubo(a, b, d[2], d[3]); var l := a.distance_to(b); var lungo := (b - a).abs().normalized(); var largo: float = d[2]
		for i in int(l / 1.5): _scatola(a.lerp(b, (i + 0.5) / int(l / 1.5)), lungo * 0.05 + (Vector3.ONE - lungo) * (largo * 2 + 0.022), 0, scuro, 0.5, 0.6, 0.7)
	# calate con la valvola
	for d in [[Vector2(4.2, 0.10), ruggine], [Vector2(0.11, 5.3), ferro], [Vector2(17.89, 3.4), ruggine], [Vector2(15.8, 0.11), ruggine], [Vector2(5.4, 9.12), ruggine], [Vector2(12.6, 9.12), ruggine]]:
		var p: Vector2 = d[0]; _tubo(Vector3(p.x, 0.02, p.y), Vector3(p.x, 0.78, p.y), 0.022, d[1]); _scatola(Vector3(p.x, 0.36, p.y), Vector3(0.075, 0.05, 0.075), 0, scuro, 0.5, 0.6, 0.6); _scatola(Vector3(p.x, 0.41, p.y), Vector3(0.12, 0.016, 0.12), 45, Color(0.52, 0.09, 0.06), 0.5, 0.3, 0.7)
	# cassette elettriche e interruttori, con la canalina che sale
	for d in [[Vector3(7.2, 0.50, 0.095), 0], [Vector3(10.8, 0.50, 8.905), 0], [Vector3(8.905, 0.52, 2.2), 1], [Vector3(9.095, 0.52, 6.8), 1], [Vector3(17.2, 0.48, 9.095), 0]]:
		var g := func(a: float, h: float, s: float) -> Vector3: return Vector3(a, h, s) if d[1] == 0 else Vector3(s, h, a)
		_scatola(d[0], g.call(0.24, 0.32, 0.07), 0, Color(0.36, 0.39, 0.38), 0.5, 0.4, 0.8); _scatola(d[0] + Vector3(0, 0.02, 0), g.call(0.17, 0.20, 0.082), 0, scuro, 0.5, 0.3, 0.5); _scatola(d[0] + Vector3(0, 0.28, 0), g.call(0.05, 0.26, 0.04), 0, ferro, 0.5, 0.5, 0.6)
	# porte murate alla meglio con le assi: da qui non si passa
	for d in [[Vector3(0.085, 0, 4.5), 1, 1], [Vector3(17.915, 0, 4.5), 1, 1], [Vector3(2.0, 0, 9.085), 0, 0], [Vector3(16.0, 0, 9.085), 0, 0]]:
		var g := func(a: float, h: float, s: float) -> Vector3: return Vector3(s, h, a) if d[1] == 1 else Vector3(a, h, s)
		var c: Vector3 = d[0]; _scatola(c + Vector3(0, 0.40, 0), g.call(0.82, 0.80, 0.05), 0, verde if d[2] else Color(0.30, 0.33, 0.35), 0.55, 0.4, 0.9); _scatola(c + g.call(0.30, 0.40, 0.0), g.call(0.05, 0.10, 0.10), 0, ferro, 0.4, 0.7, 0.6)
		for lato in [-1.0, 1.0]: _scatola(c + g.call(0.45 * lato, 0.41, 0.0), g.call(0.07, 0.82, 0.08), 0, scuro, 0.5, 0.5, 0.8)
		for i in 3: _scatola(c + Vector3(0, 0.20 + 0.23 * i, 0), g.call(1.08, 0.10, 0.09), 0, legno.darkened(0.12 * i), 0.9, 0.0, 0.5); for lato in [-1.0, 1.0]: _scatola(c + g.call(0.46 * lato, 0.20 + 0.23 * i, 0.0), g.call(0.022, 0.022, 0.098), 0, scuro, 0.4, 0.7, 0.4)
	# stipiti sulle teste dei muri e lamiera sopra
	for l in LOCALI:
		if l[2] > 0.5: var a: Vector2 = l[0]; var b: Vector2 = l[1]; for i in int(a.distance_to(b) / 1.1): var p: Vector2 = a.lerp(b, _caso.randf()); _scatola(Vector3(p.x, 0.93, p.y), Vector3(0.10, 0.03, 0.08), _caso.randf_range(0, 90), calce, 0.95, 0.0, 0.6)
	# calcinacci ai piedi dei muri, dentro e fuori: bassi, non coprono nessuno
	for w in m.walls:
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; var c := (Mappa.at(a) + Mappa.at(b)) / 2; var n := Vector3(b.x - a.x, 0, b.y - a.y); var l := n.cross(Vector3.UP)
		for lato in [-1.0, 1.0]: for i in _caso.randi_range(1, 5): var g := _caso.randf_range(0.025, 0.080); _scatola(c + n * lato * _caso.randf_range(0.10, 0.24) + l * _caso.randf_range(-0.45, 0.45) + Vector3(0, g * 0.32, 0), Vector3(g * 1.4, g * 0.7, g), _caso.randf_range(0, 180), calce if _caso.randf() < 0.6 else mattone, 0.95, 0.0, 0.7)
	for q in [Vector2(19.4, 1.4), Vector2(-1.4, 7.2), Vector2(19.3, 5.8)]: for i in 40: var g := _caso.randf_range(0.04, 0.13); _scatola(Vector3(q.x + _caso.randfn(0, 0.42), g * 0.28, q.y + _caso.randfn(0, 0.42)), Vector3(g * 1.5, g * 0.65, g), _caso.randf_range(0, 180), mattone if i % 3 else calce, 0.95, 0.0, 0.7)
	# barattoli e bottiglie negli angoli
	for c in [Vector2(0.22, 0.3), Vector2(0.24, 8.7), Vector2(17.76, 0.3), Vector2(17.74, 8.68), Vector2(8.74, 8.7), Vector2(9.26, 0.28), Vector2(12.1, 0.24), Vector2(6.0, 0.22)]:
		for i in _caso.randi_range(2, 4): var p: Vector2 = c + Vector2(_caso.randf_range(-0.06, 0.06), _caso.randf_range(-0.12, 0.12)); var h: float = _caso.randf_range(0.07, 0.14); _tubo(Vector3(p.x, 0, p.y), Vector3(p.x, h, p.y), 0.022, [Color(0.12, 0.26, 0.14), Color(0.50, 0.36, 0.12), Color(0.46, 0.10, 0.07), ferro][_caso.randi() % 4], 0.25, 0.1, 0.3)
	for l in LAMPADE:   # base, gabbia e vetro acceso
		var p: Vector3 = l[0] + l[1] * 0.10; _scatola(p, Vector3(0.14, 0.12, 0.10) if l[1].z != 0 else Vector3(0.10, 0.12, 0.14), 0, scuro, 0.5, 0.6, 0.6); _scatola(p + l[1] * 0.06, Vector3(0.10, 0.08, 0.06) if l[1].z != 0 else Vector3(0.06, 0.08, 0.10), 0, l[2], 0.3, 0.0, 0.0, 5)

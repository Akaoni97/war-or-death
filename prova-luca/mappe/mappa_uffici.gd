class_name MappaUffici
extends Mappa
## Uffici 24x16 (tavole di Nicholas, 24/12/2026): otto stanze fatte di moduli da 4x4 caselle, un piano solo.
## Palazzo di uffici sfondato, di notte. Muri e pavimenti: uffici.gdshader. Mobili: strumenti/props_uffici.py. Cose piccole: DettagliUffici. Luci che cedono e polvere: AmbienteUffici.
##
##   ingresso blu | ufficio   archivio | open space       | server
##   ingresso blu | corridoio          | open space       | ingresso rosso
##   ingresso blu | atrio e reception  | corridoio        | ingresso rosso
##   scale        | atrio e reception  | sala riunioni    | ingresso rosso
##
## Bilanciamento: girata di 180 gradi la pianta e uguale (_specchio). Cambiano gli oggetti, non quanto riparano ne se si rompono.

## Stanze: [nome, rettangolo, tinta del pavimento e delle pareti in uffici.gdshader]
const STANZE := [
	["INGRESSO BLU", Rect2i(0, 0, 4, 12), 0], ["UFFICIO", Rect2i(4, 0, 4, 4), 2], ["ARCHIVIO", Rect2i(8, 0, 4, 4), 5], ["CORRIDOIO", Rect2i(4, 4, 8, 4), 1], ["ATRIO", Rect2i(4, 8, 8, 8), 4], ["SCALE", Rect2i(0, 12, 4, 4), 8],
	["INGRESSO ROSSO", Rect2i(20, 4, 4, 12), 0], ["SALA RIUNIONI", Rect2i(12, 12, 8, 4), 7], ["CORRIDOIO", Rect2i(12, 8, 8, 4), 1], ["OPEN SPACE", Rect2i(12, 0, 8, 8), 3], ["SERVER", Rect2i(20, 0, 4, 4), 6]]
## Muri sfondati: qui niente porta, ma mattoni rotti (DettagliUffici).
const BRECCE := [Rect2i(7, 1, 1, 2), Rect2i(15, 13, 1, 2)]


func _init() -> void:
	nome = "Uffici"; stipiti = Color(0.20, 0.215, 0.235); dimensione = Vector2i(24, 16); lastra = 4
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
		["p_scrivania_m", [Vector2i(6, 1)], 90, "p_scrivania_m", -90], ["p_schedario_m", [Vector2i(4, 3)], 180, "p_libreria_m", 0], ["p_cassa_armi_m", [Vector2i(7, 3)], 5, "p_cassa_armi_m", -6],
		["p_cassa_armi_m", [Vector2i(8, 0)], -4, "p_cassa_armi_m", 7], ["p_schedario_m", [Vector2i(9, 0)], 0, "p_fotocopiatrice_m", 180], ["p_schedario_m", [Vector2i(9, 2)], 0, "p_tavolo_m", 180], ["p_libreria_m", [Vector2i(10, 2)], 0, "p_tavolo_m", 0],
		["p_sacchi_m", [Vector2i(7, 5)], 90, "p_sacchi_m", 90], ["p_ribaltata_m", [Vector2i(7, 6)], 84, "p_ribaltata_m", -97], ["p_cassa_armi_m", [Vector2i(11, 4)], 8, "p_cassa_armi_m", -4],
		["p_banconeA_m", [Vector2i(7, 11)], -90, "p_cubicolo_m", 90], ["p_bancone_m", [Vector2i(7, 12)], 0, "p_cubicolo_m", 90], ["p_banconeA_m", [Vector2i(7, 13)], 0, "p_cubicolo_m", 90],
		["p_pilastro_m", [Vector2i(5, 9)], 0, "p_pilastro_m", 90], ["p_vaso_m", [Vector2i(9, 9)], 0, "p_cubicolo_m", 180], ["p_vaso_m", [Vector2i(5, 14)], 90, "p_cubicolo_m", 0], ["p_pilastro_m", [Vector2i(10, 13)], 180, "p_pilastro_m", 0],
		["p_divano_m", [Vector2i(10, 11)], -90, "p_cubicolo_m", -90], ["p_cassa_armi_m", [Vector2i(8, 15)], -5, "p_cassa_armi_m", 6],
		["p_scale_m", [Vector2i(0, 14), Vector2i(0, 15)], 0, "p_ups_m", 0], ["p_scatoloni_m", [Vector2i(1, 15)], 180, "p_server_m", 0], ["p_cassa_m", [Vector2i(2, 15)], 4, "p_server_m", 0], ["p_cassa_armi_m", [Vector2i(3, 15)], 6, "p_cassa_armi_m", 3],
		["p_sacchi_m", [Vector2i(3, 7)], 90, "p_sacchi_m", 90], ["p_macerie_m", [Vector2i(3, 3)], 0, "p_macerie_m", 130], ["p_distributore_m", [Vector2i(0, 11)], 90, "p_distributore_m", -90]]
	var out := []
	for p in l:
		for lato in 2:
			var celle: Array = p[1] if lato == 0 else p[1].map(_specchio); var n: String = p[0] if lato == 0 else p[3]; var centro := Vector3.ZERO; var o := {celle = celle, nome = n, colpi = 0}
			for q: Vector2i in celle:
				board.add_crate(q, n); centro += at(q)
				if Ripari.PEZZO.has(n): board.rompibili[q] = o
			out.append([n, centro / celle.size(), p[2] if lato == 0 else p[4], celle])
	return out


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	for s in STANZE: for x in s[1].size.x: for y in s[1].size.y: var c := Vector2i(s[1].position) + Vector2i(x, y); img.set_pixel(c.x, c.y, Color8(s[2], marks.get(c, 0), 0, 255))
	return img


## Le porte larghe due caselle non hanno lo stipite in mezzo, le brecce non ne hanno affatto.
func _senza_stipite(d: Array, s: int) -> bool:
	if BRECCE.any(func(r: Rect2i) -> bool: return d[0].y == d[1].y and r.has_point(d[0].min(d[1]))): return true
	var v := Vector2i(0, s) if d[0].y == d[1].y else Vector2i(s, 0); return doors.has([d[0] + v, d[1] + v]) or doors.has([d[1] + v, d[0] + v])


func _arch(w: bool) -> ShaderMaterial: var m := super(w); m.shader = preload("res://mappe/uffici.gdshader"); return Superfici.su(m, self)


## Fuori notte fredda dalle finestre rotte. Dentro ogni zona ha la sua luce, cosi si capisce dove si e anche da lontano. A muoverle e AmbienteUffici.
const NEON := [Vector3(15.4, 2.6, 2.6), Vector3(17.6, 2.6, 5.4), Vector3(6.4, 2.5, 6.0), Vector3(17.6, 2.5, 10.0)]   # open space e corridoi; il primo cede
const ATRIO := [Vector3(6.6, 2.6, 10.4), Vector3(9.8, 2.6, 13.2)]
const SERVER := Vector3(21.9, 1.7, 1.7)
const DISTRIBUTORI := [Vector3(1.05, 0.85, 11.5), Vector3(22.95, 0.85, 4.5)]
const FINESTRE := [[Vector3(13.6, 3.0, -1.2), Vector3(14.3, 0, 2.7)], [Vector3(17.4, 3.0, -1.2), Vector3(17.9, 0, 2.6)], [Vector3(-1.2, 3.0, 9.2), Vector3(2.6, 0, 8.7)], [Vector3(25.2, 3.0, 7.0), Vector3(21.4, 0, 7.4)]]

func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.46, 0.57, 0.82); e.ambient_light_energy = 0.40
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.3; e.glow_enabled = true; e.glow_intensity = 0.45; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.62, 0.74, 1.0); s.light_energy = 0.68; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.shadow_blur = 1.2; add_child(s)
	var neon := Color(0.80, 0.94, 0.90); var caldo := Color(1.0, 0.66, 0.34)
	for p in NEON: _omni(p, neon, 2.5, 5.4)
	_omni(Vector3(13.8, 2.3, 5.8), Color(0.55, 0.78, 1.0), 1.5, 4.2, false, 0.0)   # gli schermi rimasti accesi
	for p in ATRIO: _omni(p, caldo, 3.0, 5.6)
	_omni(Vector3(5.8, 2.1, 1.8), caldo, 2.3, 3.6); _omni(Vector3(9.9, 2.2, 1.7), Color(0.85, 0.95, 0.62), 1.5, 3.6)   # lampada da tavolo in ufficio, neon ingiallito in archivio
	_omni(Vector3(14.0, 2.2, 13.8), Color(1.0, 0.74, 0.46), 2.4, 4.2); _omni(Vector3(18.0, 2.1, 14.0), caldo, 1.7, 3.6)
	_omni(SERVER, Color(0.20, 0.75, 1.0), 2.4, 4.0, false, 0.0); _omni(Vector3(1.8, 1.9, 13.6), Color(0.35, 1.0, 0.55), 1.4, 3.4, false, 0.0)
	for p in DISTRIBUTORI: _omni(p, Color(1.0, 0.50, 0.36), 1.5, 2.8, false, 0.0)
	_omni(Vector3(2.0, 2.4, 5.0), Color(0.70, 0.82, 1.0), 1.3, 4.6, false, 0.0); _omni(Vector3(22.0, 2.4, 11.0), Color(0.70, 0.82, 1.0), 1.3, 4.6, false, 0.0)
	for f in FINESTRE: _spot(f[0], f[1], Color(0.55, 0.72, 1.0), 5.0, 8.0, 24, false)

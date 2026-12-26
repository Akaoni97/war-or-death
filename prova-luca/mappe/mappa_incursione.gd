class_name MappaIncursione
extends Mappa
## Le due stanze dell'Incursione, 18x9: cemento nudo, una cassa e tre ripari per parte, una porta sola nel muro in mezzo.
## Girata di 180 gradi la pianta e uguale (_specchio): cambiare stanza non cambia niente, si vede solo dalla luce (fredda a sinistra, calda a destra).
## Non sta nella scelta delle mappe: la usa solo partita/partita_incursione.gd.

const PORTA := [Vector2i(8, 4), Vector2i(9, 4)]     # le due caselle ai lati della porta


func _init() -> void:
	nome = "Incursione"; stipiti = Color(0.13, 0.135, 0.14); dimensione = Vector2i(18, 9); lastra = 3
	partenze = [[Vector2i(1, 1), Vector2i(1, 3), Vector2i(1, 5), Vector2i(1, 7), Vector2i(0, 0), Vector2i(0, 8)], []]   # gli ultimi due sono di chi resta in panchina: servono solo a preparare la scena
	for c: Vector2i in partenze[0]: partenze[1].append(_specchio(c))
	casse_carte = [Vector2i(5, 8), _specchio(Vector2i(5, 8))]
	pattuglia = [[Vector2i(11, 4), Vector2i(15, 2), Vector2i(15, 6)], [Vector2i(6, 4), Vector2i(2, 6), Vector2i(2, 2)]]


func _specchio(c: Vector2i) -> Vector2i: return dimensione - Vector2i.ONE - c


func _layout() -> void:
	for x in dimensione.x: _wall(Vector2i(x, -1), Vector2i(x, 0)); _wall(Vector2i(x, 8), Vector2i(x, 9))
	for y in dimensione.y: _wall(Vector2i(-1, y), Vector2i(0, y)); _wall(Vector2i(17, y), Vector2i(18, y)); _wall(Vector2i(8, y), Vector2i(9, y), y == PORTA[0].y)


## La tavola con la porta chiusa. Ogni volta nuova.
static func chiudi(b: Board) -> TavolaCarte: var t := TavolaCarte.da(b); t.sbarra([PORTA]); return t


func _props() -> Array:
	var out := []
	for p in [["p_sacchi_m", Vector2i(6, 1), 90], ["p_jersey_m", Vector2i(3, 4), 90], ["p_cassa_m", Vector2i(6, 6), 8], ["p_cassa_armi_m", Vector2i(5, 8), 4]]:
		for lato in 2:
			var c: Vector2i = p[1] if lato == 0 else _specchio(p[1]); board.add_crate(c, p[0])
			if Ripari.PEZZO.has(p[0]): board.rompibili[c] = {celle = [c], nome = p[0], colpi = 0}
			out.append([p[0], at(c), p[2] + 180 * lato])
	return out


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8); img.fill(Color8(0, 0, 0, 255))
	for c: Vector2i in marks: if board.in_bounds(c): img.set_pixel(c.x, c.y, Color8(0, marks[c], 0, 255))
	return img


func _arch(w: bool) -> ShaderMaterial: var m := super(w); m.shader = preload("res://mappe/incursione.gdshader"); return m


## Una lampadina nuda per stanza e un faro da cantiere puntato sulla porta da ogni parte.
func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.009, 0.012)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55, 0.60, 0.74); e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.3; e.glow_enabled = true; e.glow_intensity = 0.4; e.glow_bloom = 0.03; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-56, 34, 0); s.light_color = Color(0.74, 0.80, 0.96); s.light_energy = 0.55; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 50; add_child(s)
	var luci := [Color(0.74, 0.88, 1.0), Color(1.0, 0.72, 0.42)]
	for k in 2:
		var gira := func(p: Vector3) -> Vector3: return p if k == 0 else Vector3(dimensione.x - p.x, p.y, dimensione.y - p.z)
		_omni(gira.call(Vector3(4.0, 2.7, 4.5)), luci[k], 2.7, 6.4)
		_omni(gira.call(Vector3(1.4, 2.2, 1.4)), luci[k], 0.9, 4.0, false, 0.0); _omni(gira.call(Vector3(1.4, 2.2, 7.6)), luci[k], 0.9, 4.0, false, 0.0)
		_spot(gira.call(Vector3(5.6, 3.0, 2.2)), gira.call(Vector3(8.8, 0.3, 4.5)), luci[k].lerp(Color.WHITE, 0.4), 6.0, 7.5, 24, k == 0)

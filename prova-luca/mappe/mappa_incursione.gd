class_name MappaIncursione
extends Mappa
## Le due stanze dell'Incursione, 18x9: cemento nudo, una cassa e tre ripari per parte, una porta sola nel muro in mezzo.
## Girata di 180 gradi la pianta e uguale (_specchio): cambiare stanza non cambia niente, si vede solo dalla luce (fredda a sinistra, calda a destra).
## Arredo e locali attorno: effetti/dettagli_incursione.gd (solo immagini). Atmosfera: effetti/ambiente_incursione.gd.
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


func _arch(w: bool) -> ShaderMaterial: var m := super(w); m.shader = preload("res://mappe/incursione.gdshader"); return Superfici.su(m, self)


func build_view() -> void:
	super(); var d := DettagliIncursione.new(); add_child(d); d.prepara(self); var a := AmbienteIncursione.new(); add_child(a); a.prepara(self)


## Il covo continua oltre i muri: pavimento e pareti dei locali attorno stanno sullo stesso piano delle due stanze.
func _build_base() -> void:
	var da := Vector2(DettagliIncursione.OVEST - 0.1, DettagliIncursione.NORD - 0.1); var a := Vector2(DettagliIncursione.EST + 0.1, DettagliIncursione.SUD + 0.1); var meta := (da + a) / 2; var dim := Vector2(dimensione)
	for s in [[0.5, -0.27, Color(0.035, 0.038, 0.042), 0.35, 0.6, 0.0], [0.16, -0.58, Color(0.30, 0.17, 0.07), 0.45, 0.0, 0.5]]:
		var m := StandardMaterial3D.new(); m.albedo_color = s[2]; m.roughness = s[3]; m.metallic = s[4]; _blocco(Vector3(meta.x, s[1], meta.y), Vector3(a.x - da.x + s[5], s[0], a.y - da.y + s[5]), m)
	var t := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); t.mesh = pm; t.position = Vector3(meta.x, -0.66, meta.y); t.material_override = SfondoTavolo.materiale(dimensione); t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(t)
	var terra := _arch(false); terra.set_shader_parameter("fuori", 1.0); var muro := _arch(true); muro.set_shader_parameter("fuori", 1.0)
	for r: Rect2 in [Rect2(da.x, da.y, a.x - da.x, -da.y), Rect2(da.x, dim.y, a.x - da.x, a.y - dim.y), Rect2(da.x, 0, -da.x, dim.y), Rect2(dim.x, 0, a.x - dim.x, dim.y)]:
		var n := Vector2i((r.size / 3.2).ceil()); var k := r.size / Vector2(n)   # a pezzi: ogni quadro prende poche luci
		for x in n.x: for y in n.y:
			var f := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = k; f.mesh = q; f.material_override = terra; f.position = Vector3(r.position.x + (x + 0.5) * k.x, 0, r.position.y + (y + 0.5) * k.y); add_child(f)
	for l in DettagliIncursione.LOCALI:
		var p: Vector2 = l[0]; var v: Vector2 = l[1] - l[0]; var n := ceili(v.length() / 4.0)
		for i in n: var c := p + v * (i + 0.5) / n; var lungo := v.abs() / n; _blocco(Vector3(c.x, l[2] / 2, c.y), Vector3(maxf(lungo.x, 0.12), l[2], maxf(lungo.y, 0.12)), muro)
	for i in dimensione.x: _lab(str(i + 1), Vector3(i + 0.5, 0.012, dimensione.y + 0.30), 36)
	for i in dimensione.y: _lab(char(65 + i), Vector3(-0.28, 0.012, i + 0.5), 36)


func _blocco(p: Vector3, misura: Vector3, mat: Material) -> void: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = misura; b.mesh = bm; b.position = p; b.material_override = mat; add_child(b)


## Una lampadina nuda per stanza e un faro da cantiere puntato sulla porta da ogni parte.
func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.009, 0.012)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55, 0.60, 0.74); e.ambient_light_energy = 0.34
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.3; e.glow_enabled = true; e.glow_intensity = 0.4; e.glow_bloom = 0.03; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-56, 34, 0); s.light_color = Color(0.74, 0.80, 0.96); s.light_energy = 0.42; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 50; add_child(s)
	var luci := [Color(0.74, 0.88, 1.0), Color(1.0, 0.72, 0.42)]
	for k in 2:
		var gira := func(p: Vector3) -> Vector3: return p if k == 0 else Vector3(dimensione.x - p.x, p.y, dimensione.y - p.z)
		_omni(gira.call(Vector3(4.0, 2.7, 4.5)), luci[k], 3.6, 5.6)
		_omni(gira.call(Vector3(1.4, 2.2, 1.4)), luci[k], 0.9, 4.0, false, 0.0); _omni(gira.call(Vector3(1.4, 2.2, 7.6)), luci[k], 0.9, 4.0, false, 0.0)
		_spot(gira.call(Vector3(5.6, 3.0, 2.2)), gira.call(Vector3(8.8, 0.3, 4.5)), luci[k].lerp(Color.WHITE, 0.4), 6.0, 7.5, 24, k == 0)
	for l in DettagliIncursione.LAMPADE: _omni(l[0] + l[1] * 0.75 + Vector3(0, 0.5, 0), l[2], 1.5, 3.3, false, 0.0)
	_omni(AmbienteIncursione.STUFA + Vector3(0, 1.0, 0.25), Color(1.0, 0.56, 0.26), 1.5, 3.2, false, 0.0)

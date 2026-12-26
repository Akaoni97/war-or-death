class_name DettagliPresidio
extends DettagliAvamposto
## I segni per terra al Presidio: gomme sull'asfalto, orme e sangue dove entrano i morti, olio in officina, carte e bende in farmacia. Solo immagini; disegni e fogli sono quelli dell'Avamposto.

const SEGNI_A_TERRA := [
	# la strada: frenate attorno al blocco, orme dagli ingressi
	["solchi", Vector2(6.2, 11.0), Vector2(3.0, 1.5), 4, 0.75], ["solchi", Vector2(8.0, 12.4), Vector2(2.6, 1.4), -14, 0.7], ["solchi", Vector2(21.4, 12.2), Vector2(3.0, 1.5), 184, 0.75], ["solchi", Vector2(17.4, 11.6), Vector2(2.2, 1.2), 160, 0.6],
	["orme", Vector2(1.6, 11.7), Vector2(2.0, 0.9), 2, 0.95], ["orme", Vector2(3.6, 11.6), Vector2(1.9, 0.9), -5, 0.8], ["orme", Vector2(26.2, 11.8), Vector2(1.9, 0.9), 181, 0.95], ["orme", Vector2(24.2, 11.5), Vector2(1.9, 0.9), 184, 0.8],
	["orme", Vector2(1.4, 7.6), Vector2(1.8, 0.8), 12, 0.8], ["orme", Vector2(5.6, 18.4), Vector2(1.9, 0.9), 84, 0.95], ["orme", Vector2(5.9, 16.4), Vector2(1.9, 0.9), 76, 0.85], ["orme", Vector2(23.8, 1.2), Vector2(1.8, 0.9), -92, 0.95], ["orme", Vector2(9.9, 9.3), Vector2(1.6, 0.8), 92, 0.8], ["orme", Vector2(17.0, 9.4), Vector2(1.6, 0.8), 88, 0.8],
	["sangue", Vector2(9.7, 10.4), Vector2(1.4, 1.1), 30, 0.95], ["sangue", Vector2(16.6, 12.6), Vector2(1.5, 1.1), 210, 0.95], ["sangue", Vector2(13.6, 11.5), Vector2(0.9, 0.8), 120, 0.95], ["sangue", Vector2(24.4, 11.6), Vector2(1.4, 1.0), 80, 0.9], ["sangue", Vector2(2.2, 12.4), Vector2(1.4, 1.0), 300, 0.9], ["sangue", Vector2(6.0, 17.4), Vector2(1.4, 1.0), 10, 0.9],
	["sangue", Vector2(24.2, 3.5), Vector2(1.4, 1.0), 260, 0.95], ["sangue", Vector2(13.4, 18.4), Vector2(1.3, 1.0), 150, 0.95], ["sangue", Vector2(21.6, 16.4), Vector2(1.3, 1.0), 40, 0.95], ["sangue", Vector2(25.4, 17.3), Vector2(1.3, 1.0), 200, 0.9],
	["scia", Vector2(12.4, 14.6), Vector2(2.6, 0.9), 78, 0.75], ["scia", Vector2(19.6, 13.5), Vector2(2.4, 0.8), 20, 0.7], ["scia", Vector2(13.6, 17.8), Vector2(2.0, 0.8), 92, 0.75], ["scia", Vector2(22.5, 15.5), Vector2(2.2, 0.8), 4, 0.8],
	["bossoli", Vector2(13.6, 12.6), Vector2(0.9, 0.9), 0, 1.0], ["bossoli", Vector2(12.6, 6.6), Vector2(0.9, 0.9), 120, 1.0], ["bossoli", Vector2(16.9, 11.0), Vector2(0.9, 0.9), 40, 1.0], ["bossoli", Vector2(11.4, 2.5), Vector2(0.8, 0.8), 60, 1.0], ["bossoli", Vector2(18.2, 2.0), Vector2(0.8, 0.8), 200, 1.0], ["bossoli", Vector2(23.0, 3.4), Vector2(0.8, 0.8), 300, 1.0],
	# officina e benzinaio
	["olio", Vector2(1.6, 4.0), Vector2(1.7, 1.7), 20, 0.95], ["olio2", Vector2(3.6, 4.5), Vector2(1.2, 1.2), 90, 0.9], ["olio2", Vector2(3.4, 8.4), Vector2(1.3, 1.3), 200, 0.9], ["olio", Vector2(5.2, 9.4), Vector2(1.5, 1.5), 60, 0.85], ["olio2", Vector2(1.5, 7.4), Vector2(1.0, 1.0), 10, 0.8], ["olio", Vector2(19.4, 11.4), Vector2(1.3, 1.3), 110, 0.8],
	# la casa e il campo
	["tappeto", Vector2(11.6, 4.5), Vector2(2.2, 1.1), 4, 0.95], ["stracci", Vector2(9.5, 4.2), Vector2(0.8, 0.8), 20, 1.0], ["fogli", Vector2(12.4, 5.4), Vector2(0.8, 0.8), 30, 0.95], ["telo", Vector2(14.6, 4.6), Vector2(1.0, 1.0), 12, 0.95], ["stracci", Vector2(17.3, 6.9), Vector2(0.8, 0.8), 70, 0.95], ["paglia0", Vector2(15.4, 6.6), Vector2(1.7, 1.7), 30, 0.6], ["paglia1", Vector2(18.4, 6.7), Vector2(1.4, 1.4), 130, 0.6],
	# la farmacia: tutto per terra
	["fogli", Vector2(21.4, 17.5), Vector2(0.9, 0.9), 10, 1.0], ["fogli", Vector2(23.5, 15.5), Vector2(0.9, 0.9), 140, 1.0], ["fogli", Vector2(25.5, 16.4), Vector2(0.8, 0.8), 230, 1.0], ["cartone", Vector2(21.4, 15.5), Vector2(0.8, 0.8), 60, 0.95], ["stracci", Vector2(23.4, 17.4), Vector2(0.7, 0.7), 200, 0.9], ["bolla", Vector2(25.4, 15.4), Vector2(0.5, 0.5), 20, 1.0],
	# il cortile
	["cartone", Vector2(4.6, 16.4), Vector2(0.9, 0.9), 15, 0.95], ["telo", Vector2(1.6, 16.4), Vector2(1.1, 1.1), 200, 0.95], ["stracci", Vector2(7.4, 18.4), Vector2(0.8, 0.8), 120, 0.95], ["fogli", Vector2(17.4, 16.5), Vector2(0.8, 0.8), 80, 0.8], ["cartone", Vector2(18.6, 15.6), Vector2(0.8, 0.8), 300, 0.8]]
## Sui muri: cosa, dove, da che parte guarda, misura.
const SUI_MURI := [["avviso", Vector3(9.35, 2.98, 3.0), Vector3.BACK, Vector2(0.30, 0.30)], ["bacheca", Vector3(13.5, 3.05, 3.0), Vector3.BACK, Vector2(0.44, 0.44)]]


func prepara(m: Mappa) -> void:
	_m = m; _caso.seed = 1226; name = "DettagliPresidio"
	for d in SEGNI_A_TERRA: _piano(d)
	for i in 34:   # cartacce portate dal vento
		var p := Vector2(_caso.randf_range(0.4, 27.6), _caso.randf_range(0.4, 19.6)); var c := Vector2i(p)
		if m.board.is_walkable(c) and m.board.quota(c) % 2 == 0 and not (m as MappaPresidio).board.ponti.has(c): var k := _caso.randf_range(0.26, 0.5); _piano([["bolla", "fogli", "pianta"][i % 3], p, Vector2(k, k), _caso.randf_range(0, 360), 0.85])
	for d in SUI_MURI: _quadro(d[0], d[1] + d[2] * 0.012, Vector3.UP.cross(d[2]), Vector3.DOWN, d[2], d[3], 0.95, 0.9)
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_FATTORIA); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione))
	_a_quadri([_p, _n, _uv, _r, _c, _i], mat, "Disegni", false)

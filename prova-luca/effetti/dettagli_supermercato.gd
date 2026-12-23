class_name DettagliSupermercato
extends Dettagli
## Il supermercato vissuto: insegne, bollini delle corsie, volantini, scontrini, latte versato, parcheggi. Tutto piatto in un solo oggetto, come nel Magazzino.
## Solo immagini. Texture: strumenti/supermercato_texture.py (sopra quella del magazzino, sotto i disegni nuovi).

const TEX_SUPER := preload("res://effetti/texture/supermercato.png")
const NUOVI := {insegna = Rect2(0, 4, 4, 1), offerta = Rect2(0, 5, 2, 1), entrata = Rect2(2, 5, 1, 0.5), casse = Rect2(3, 5, 1, 0.5), frutta = Rect2(2, 5.5, 1, 0.5), privato = Rect2(3, 5.5, 1, 0.5),
	c1 = Rect2(0, 6, 1, 1), c2 = Rect2(1, 6, 1, 1), c3 = Rect2(2, 6, 1, 1), c4 = Rect2(3, 6, 1, 1), latte = Rect2(0, 7, 1, 1), volantino = Rect2(1, 7, 1, 1), scontrino = Rect2(2, 7, 1, 1), surgelati = Rect2(3, 7, 1, 0.5), ufficio = Rect2(3, 7.5, 1, 0.5)}

## Cosa, centro (x, z), misura, gradi, quanto si vede.
const TERRA_SUPER := [
	["zebra", Vector2(3.5, 9.0), Vector2(1.9, 0.62), 90, 0.75], ["zebra", Vector2(20.5, 9.0), Vector2(1.9, 0.62), 90, 0.75],
	["c1", Vector2(11.5, 4.5), Vector2(0.95, 0.95), 0, 0.8], ["c2", Vector2(11.4, 7.5), Vector2(0.95, 0.95), 0, 0.8], ["c3", Vector2(12.6, 10.5), Vector2(0.95, 0.95), 0, 0.8], ["c4", Vector2(12.5, 13.5), Vector2(0.95, 0.95), 0, 0.8],
	["offerta", Vector2(8.6, 9.95), Vector2(2.6, 1.3), 0, 0.6], ["offerta", Vector2(15.4, 8.05), Vector2(2.6, 1.3), 0, 0.6], ["freccia", Vector2(4.9, 9.0), Vector2(1.0, 1.0), 0, 0.6], ["freccia", Vector2(19.1, 9.0), Vector2(1.0, 1.0), 180, 0.6],
	["olio2", Vector2(16.6, 4.6), Vector2(1.2, 1.2), 40, 0.55], ["olio2", Vector2(7.6, 13.4), Vector2(1.2, 1.2), 190, 0.55], ["olio", Vector2(1.6, 9.7), Vector2(1.3, 1.3), 40, 0.8], ["olio2", Vector2(22.4, 8.1), Vector2(1.3, 1.3), 110, 0.8], ["olio", Vector2(17.4, 16.4), Vector2(1.1, 1.1), 0, 0.6],
	["latte", Vector2(9.6, 6.5), Vector2(1.3, 1.3), 25, 0.85], ["latte", Vector2(14.3, 12.4), Vector2(1.1, 1.1), 140, 0.85],
	["cartone", Vector2(9.4, 12.6), Vector2(0.85, 0.85), 24, 1.0], ["cartone", Vector2(16.4, 1.6), Vector2(0.85, 0.85), -50, 1.0], ["cartone", Vector2(7.0, 16.6), Vector2(0.9, 0.9), 100, 1.0], ["cartone", Vector2(18.6, 14.6), Vector2(0.8, 0.8), 66, 1.0], ["cartone", Vector2(21.5, 11.2), Vector2(0.8, 0.8), 15, 1.0],
	["volantino", Vector2(4.6, 7.6), Vector2(0.42, 0.42), 30, 1.0], ["volantino", Vector2(5.4, 10.2), Vector2(0.42, 0.42), -65, 1.0], ["volantino", Vector2(2.6, 8.9), Vector2(0.42, 0.42), 110, 1.0], ["volantino", Vector2(12.4, 5.7), Vector2(0.42, 0.42), 200, 1.0], ["volantino", Vector2(10.4, 14.3), Vector2(0.42, 0.42), 12, 1.0],
	["volantino", Vector2(14.6, 4.4), Vector2(0.42, 0.42), 75, 1.0], ["volantino", Vector2(19.4, 7.7), Vector2(0.42, 0.42), -20, 1.0], ["volantino", Vector2(11.7, 12.6), Vector2(0.42, 0.42), 150, 1.0],
	["scontrino", Vector2(6.6, 7.3), Vector2(0.30, 0.30), 10, 1.0], ["scontrino", Vector2(6.1, 12.3), Vector2(0.30, 0.30), 80, 1.0], ["scontrino", Vector2(4.5, 6.4), Vector2(0.30, 0.30), -40, 1.0], ["scontrino", Vector2(8.3, 9.3), Vector2(0.30, 0.30), 130, 1.0],
	["bolla", Vector2(6.6, 1.6), Vector2(0.38, 0.38), 15, 1.0], ["bolla", Vector2(7.7, 0.6), Vector2(0.38, 0.38), -70, 1.0], ["pianta", Vector2(4.8, 1.7), Vector2(0.44, 0.44), 35, 1.0], ["bolla", Vector2(17.4, 15.6), Vector2(0.38, 0.38), 60, 1.0]]
## Cosa, centro sul muro, da che parte guarda, misura. I muri lunghi stanno a x 4 e 20 e a z 0 e 18; gli uffici a z 3 e x 10, il deposito a z 15 e x 14.
const MURI_SUPER := [
	["insegna", Vector3(4, 0.56, 5.98), Vector3.LEFT, Vector2(2.5, 0.62)], ["insegna", Vector3(4, 0.56, 12.0), Vector3.LEFT, Vector2(2.5, 0.62)], ["insegna", Vector3(20, 0.56, 12.0), Vector3.RIGHT, Vector2(2.5, 0.62)], ["insegna", Vector3(11.0, 0.56, 18), Vector3.BACK, Vector2(2.9, 0.72)],
	["entrata", Vector3(4, 0.6, 7.4), Vector3.LEFT, Vector2(0.5, 0.25)], ["uscita", Vector3(4, 0.64, 10.6), Vector3.RIGHT, Vector2(0.8, 0.4)], ["uscita", Vector3(20, 0.64, 7.4), Vector3.LEFT, Vector2(0.8, 0.4)], ["casse", Vector3(4, 0.64, 7.4), Vector3.RIGHT, Vector2(0.8, 0.4)],
	["frutta", Vector3(16.0, 0.62, 0), Vector3.BACK, Vector2(0.9, 0.45)], ["surgelati", Vector3(20, 0.64, 10.7), Vector3.LEFT, Vector2(0.9, 0.45)], ["estintore", Vector3(13.4, 0.56, 0), Vector3.BACK, Vector2(0.44, 0.44)], ["fumare", Vector3(11.0, 0.56, 0), Vector3.BACK, Vector2(0.46, 0.46)],
	["ufficio", Vector3(7.7, 0.62, 3), Vector3.BACK, Vector2(0.8, 0.4)], ["privato", Vector3(5.3, 0.62, 3), Vector3.BACK, Vector2(0.8, 0.4)], ["volt", Vector3(20, 0.54, 4.8), Vector3.LEFT, Vector2(0.46, 0.46)], ["estintore", Vector3(20, 0.54, 13.4), Vector3.LEFT, Vector2(0.44, 0.44)],
	["privato", Vector3(14, 0.62, 15.5), Vector3.LEFT, Vector2(0.7, 0.35)], ["fumare", Vector3(4, 0.56, 12.6), Vector3.RIGHT, Vector2(0.46, 0.46)], ["volt", Vector3(20, 0.54, 5.2), Vector3.RIGHT, Vector2(0.5, 0.5)], ["estintore", Vector3(4, 0.54, 4.9), Vector3.RIGHT, Vector2(0.44, 0.44)]]
const STRISCE_SUPER := [
	["gomme", 0.30, 0.6, 1.0, [Vector2(0.75, 5.8), Vector2(0.8, 8.2), Vector2(1.0, 10.6), Vector2(0.7, 12.9)]], ["gomme", 0.30, 0.6, 1.0, [Vector2(1.45, 5.8), Vector2(1.5, 8.2), Vector2(1.7, 10.6), Vector2(1.4, 12.9)]],
	["gomme", 0.32, 0.6, 1.0, [Vector2(22.1, 11.8), Vector2(22.2, 9.5), Vector2(22.0, 7.2), Vector2(22.1, 5.2)]], ["gomme", 0.32, 0.6, 1.0, [Vector2(22.9, 11.8), Vector2(23.0, 9.5), Vector2(22.8, 7.2), Vector2(22.9, 5.2)]],
	["gomme", 0.13, 0.4, 0.7, [Vector2(4.4, 8.7), Vector2(6.5, 8.8), Vector2(8.6, 9.4), Vector2(10.6, 9.2)]], ["gomme", 0.13, 0.4, 0.7, [Vector2(19.6, 9.3), Vector2(17.5, 9.2), Vector2(15.4, 8.6), Vector2(13.4, 8.8)]],
	["cavo", 0.08, 0.5, 1.0, [Vector2(4.1, 5.3), Vector2(4.6, 5.7), Vector2(4.5, 6.2), Vector2(5.1, 6.4)]], ["cavo", 0.08, 0.5, 1.0, [Vector2(19.9, 12.7), Vector2(19.4, 12.3), Vector2(19.5, 11.8), Vector2(18.9, 11.6)]]]


func prepara(m: Mappa) -> void:
	for s in STRISCE_SUPER: if s[0] == "gomme": _striscia(s)
	for y in [2.5, 6.1, 11.9, 16.2]: for x in [1.5, 22.5]: _piano(["riga", Vector2(x, y), Vector2(2.1, 0.10), 0, 0.75])   # posti auto e baie di scarico
	for d in TERRA_SUPER: _piano(d)
	for s in STRISCE_SUPER: if s[0] == "cavo": _striscia(s)
	for d in MURI_SUPER: _quadro(d[0], d[1] + d[2] * FUORI, Vector3.UP.cross(d[2]), Vector3.DOWN, d[2], d[3], 1.0, 0.6)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _p; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _uv; a[Mesh.ARRAY_TEX_UV2] = _r; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_INDEX] = _i
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mesh = am; cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_SUPER); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = mat


func _piano(d: Array) -> void:
	var g := deg_to_rad(d[3]); var x := Vector3(cos(g), 0, -sin(g)); _quadro(d[0], Vector3(d[1].x, TERRA, d[1].y), x, x.cross(Vector3.UP), Vector3.UP, d[2], d[4], 0.2 if d[0].begins_with("olio") or d[0] == "latte" else 0.85)


## La texture e alta il doppio di quella del magazzino.
func _punto(p: Vector3, n: Vector3, uv: Vector2, visto: float, ruvido: float) -> void: super(p, n, uv * Vector2(1, 0.5), visto, ruvido)


func _quadro(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto: float, ruvido: float) -> void:
	if not NUOVI.has(cosa): super(cosa, centro, x, giu, n, misura, visto, ruvido); return
	var q: Rect2 = NUOVI[cosa]; var k := _p.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _punto(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y, n, q.position + a * q.size, visto, ruvido)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

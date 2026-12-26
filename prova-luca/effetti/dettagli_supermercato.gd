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
	for d in MURI_SUPER: if d[0] != "frutta" or not _stanze(m): _quadro(d[0], d[1] + d[2] * FUORI, Vector3.UP.cross(d[2]), Vector3.DOWN, d[2], d[3], 1.0, 0.6)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _p; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _uv; a[Mesh.ARRAY_TEX_UV2] = _r; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_INDEX] = _i
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mesh = am; cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_SUPER); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = mat
	_vissuto(m)


## Con le quattro stanze della Sopravvivenza (MappaSupermercatoZombie) due corsie non ci sono e gli angoli hanno i loro mobili.
func _stanze(m: Mappa) -> bool: return m is MappaSupermercatoZombie and m.stanze


func _piano(d: Array) -> void:
	var g := deg_to_rad(d[3]); var x := Vector3(cos(g), 0, -sin(g)); _quadro(d[0], Vector3(d[1].x, TERRA, d[1].y), x, x.cross(Vector3.UP), Vector3.UP, d[2], d[4], 0.2 if d[0].begins_with("olio") or d[0] == "latte" else 0.85)


## La texture e alta il doppio di quella del magazzino.
func _punto(p: Vector3, n: Vector3, uv: Vector2, visto: float, ruvido: float) -> void: super(p, n, uv * Vector2(1, 0.5), visto, ruvido)


func _quadro(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto: float, ruvido: float) -> void:
	if not NUOVI.has(cosa): super(cosa, centro, x, giu, n, misura, visto, ruvido); return
	var q: Rect2 = NUOVI[cosa]; var k := _p.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _punto(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y, n, q.position + a * q.size, visto, ruvido)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

## --- Pass standard Magazzino (Kael, 24/12): volume vissuto in un solo mesh, solo immagini.
## Insegne sospese, neon, listelli prezzi consumati, prodotti caduti, casse/frighi rifiniti,
## stanze laterali arredate ai bordi e piazzali leggibili. Nessuna casella, copertura o regola toccata.
var _vp := PackedVector3Array(); var _vn := PackedVector3Array(); var _vuv := PackedVector2Array(); var _vuv2 := PackedVector2Array(); var _vc := PackedColorArray(); var _vi := PackedInt32Array()
var pezzi_vissuti := 0

## Le scatole fatte dal vertice `da` in poi diventano figlie della corsia che sta in quel punto: si muovono e spariscono con lei.
func _attacca(m: Mappa, dove: Vector2, da: int) -> void:
	for n in m.get_children():
		if not (n is MeshInstance3D and n.mesh != null and "p_corsia" in n.mesh.resource_path and Vector2(n.position.x, n.position.z).distance_to(dove) < 0.1): continue
		var via: Transform3D = n.transform.affine_inverse(); var v := PackedVector3Array(); var nn := PackedVector3Array(); var ix := PackedInt32Array()
		for i in range(da, _vp.size()): v.append(via * _vp[i]); nn.append(via.basis * _vn[i])
		for i in range(0, v.size(), 4): ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_TEX_UV] = _vuv.slice(da); a[Mesh.ARRAY_TEX_UV2] = _vuv2.slice(da); a[Mesh.ARRAY_COLOR] = _vc.slice(da); a[Mesh.ARRAY_INDEX] = ix
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var f := MeshInstance3D.new(); f.mesh = am; f.cast_shadow = SHADOW_CASTING_SETTING_OFF
		if not m.mats.is_empty(): f.material_override = m.mats[0]
		n.add_child(f); _vp.resize(da); _vn.resize(da); _vuv.resize(da); _vuv2.resize(da); _vc.resize(da); _vi.resize(da / 4 * 6); return


func _arredi_ai_muri(metallo: Color, blu: Color) -> void:
	# Ufficio e deposito freddo: arredi ai muri, non nuove coperture in mezzo alle caselle.
	for x in [4.45, 5.05, 9.55]:
		_scatola(Vector3(x, 0.62, 0.28), Vector3(0.52, 1.24, 0.38), 0, Color(0.34, 0.38, 0.40), 0.55, 0.55, 0.55)
		for y in [0.35, 0.65, 0.95]: _scatola(Vector3(x, y, 0.485), Vector3(0.42, 0.035, 0.025), 0, metallo, 0.4, 0.7, 0.4)
	for i in 12: _scatola(Vector3(6.20 + (i % 4) * 0.36, 0.17 + (i / 4) * 0.34, 0.34), Vector3(0.32, 0.30, 0.42), 0, Color(0.50, 0.44, 0.34) if i % 3 else Color(0.42, 0.34, 0.24), 0.92, 0.0, 0.6)
	_scatola(Vector3(9.45, 0.28, 2.55), Vector3(0.42, 0.56, 0.42), 18, blu, 0.7, 0.1, 0.5)  # secchio
	for x in [14.45, 15.05, 19.55]:
		_scatola(Vector3(x, 0.72, 17.70), Vector3(0.52, 1.44, 0.38), 0, Color(0.38, 0.48, 0.54), 0.45, 0.6, 0.45)
		for y in [0.42, 0.78, 1.14]: _scatola(Vector3(x, y, 17.49), Vector3(0.42, 0.035, 0.025), 0, Color(0.72, 0.84, 0.88), 0.3, 0.4, 0.25)
	for i in 12: _scatola(Vector3(16.20 + (i % 4) * 0.36, 0.17 + (i / 4) * 0.34, 17.62), Vector3(0.32, 0.30, 0.42), 0, Color(0.44, 0.52, 0.52) if i % 3 else Color(0.50, 0.46, 0.38), 0.85, 0.0, 0.55)


func _vissuto(m: Mappa) -> void:
	var metallo := Color(0.42, 0.45, 0.47); var scuro := Color(0.20, 0.22, 0.23); var carta := Color(0.72, 0.68, 0.58)
	var giallo := Color(0.78, 0.62, 0.22); var rosso := Color(0.48, 0.16, 0.13); var blu := Color(0.16, 0.28, 0.46); var verde := Color(0.18, 0.38, 0.24)
	# Corsie orizzontali: centro x, z del bordo, lunghezza. Poi le due verticali centrali.
	var corsie := [[9.0, 6.0, 4.0], [9.0, 9.0, 4.0], [9.0, 12.0, 4.0], [9.0, 15.0, 4.0], [15.0, 3.0, 4.0], [15.0, 6.0, 4.0], [15.0, 9.0, 4.0], [15.0, 12.0, 4.0]]
	if _stanze(m): corsie = corsie.filter(func(c: Array) -> bool: return c[1] not in [15.0, 3.0])
	for i in corsie.size():
		var c: Array = corsie[i]; var tinta: Color = [rosso, blu, verde, giallo][i % 4]
		for meta: int in 2:   # ogni pezzo da due caselle si porta dietro i suoi: quando la corsia cade vanno giu con lei
			var cx: float = c[0] - 1.0 + meta * 2.0; var da := _vp.size()
			_scatola(Vector3(cx, 1.175, c[1]), Vector3(2.0, 0.030, 0.22), 0, Color(0.34, 0.36, 0.37), 0.55, 0.35, 0.55)  # cappello consumato sopra il rosso/blu plastico
			for lato in [-1.0, 1.0]:
				for j in 4:
					var k := meta * 4 + j; var x: float = cx - 0.75 + j * 0.5
					_scatola(Vector3(x, 0.50, c[1] + lato * 0.205), Vector3(0.44, 0.055, 0.025), 0, carta if k % 3 else giallo, 0.85, 0.0, 0.35)
					_scatola(Vector3(x, 0.88, c[1] + lato * 0.205), Vector3(0.44, 0.055, 0.025), 0, giallo if k % 4 == 0 else carta, 0.85, 0.0, 0.45)
			_attacca(m, Vector2(cx, c[1]), da)
		for fine in [-1.0, 1.0]:
			var x: float = c[0] + fine * (c[2] / 2.0 + 0.03)
			_scatola(Vector3(x, 1.52, c[1]), Vector3(0.06, 0.34, 0.72), 0, tinta, 0.62, 0.15, 0.4)
			_scatola(Vector3(x + fine * 0.04, 1.55, c[1]), Vector3(0.02, 0.07, 0.54), 0, Color(0.88, 0.84, 0.72), 0.5, 0.0, 0.2, 5)
			_scatola(Vector3(x, 1.92, c[1] - 0.30), Vector3(0.025, 0.36, 0.025), 0, metallo, 0.45, 0.7, 0.3)
			_scatola(Vector3(x, 1.92, c[1] + 0.30), Vector3(0.025, 0.36, 0.025), 0, metallo, 0.45, 0.7, 0.3)
		_neon(Vector3(c[0], 2.22, c[1]), c[2] * 0.58, 0)
	for c in [[12.0, 8.0], [12.0, 10.0]]:
		var da := _vp.size()
		_scatola(Vector3(c[0], 1.175, c[1]), Vector3(0.22, 0.030, 2.0), 0, Color(0.34, 0.36, 0.37), 0.55, 0.35, 0.55)
		for lato in [-1.0, 1.0]:
			for k in 4:
				var z: float = c[1] - 0.75 + k * 0.5
				_scatola(Vector3(c[0] + lato * 0.205, 0.68, z), Vector3(0.025, 0.055, 0.44), 0, carta if k % 2 else giallo, 0.85, 0.0, 0.4)
		_attacca(m, Vector2(c[0], c[1]), da); _neon(Vector3(c[0], 2.18, c[1]), 1.5, 90)
	for z in [3.2, 9.0, 14.8]: _neon(Vector3(12, 2.28, z), 3.2, 90)  # navata calda
	# Prodotti caduti e confezioni aperte ai piedi delle corsie: piccoli, spaziati, colori spenti.
	var tinte := [Color(0.52, 0.30, 0.18), Color(0.30, 0.42, 0.34), Color(0.34, 0.38, 0.52), Color(0.62, 0.54, 0.36), Color(0.48, 0.22, 0.20)]
	for i in 72:
		var c: Array = corsie[i % corsie.size()]; var lato := -1.0 if i % 2 == 0 else 1.0
		var x: float = c[0] - 1.75 + fmod(i * 0.731, 3.5); var z: float = c[1] + lato * (0.34 + fmod(i * 0.173, 0.18))
		_scatola(Vector3(x, 0.055, z), Vector3(0.13, 0.11, 0.10), i * 37.0, tinte[i % tinte.size()], 0.78, 0.05, 0.65)
	# Casse a ovest e frigoriferi a est: rulli, divisori, sacchetti, guide prezzi e brina.
	for z in [6.5, 11.5]:
		for k in 9: _scatola(Vector3(5.15 + k * 0.18, 0.78, z), Vector3(0.07, 0.035, 0.42), 0, metallo, 0.35, 0.8, 0.5)
		_scatola(Vector3(6.25, 0.88, z - 0.18), Vector3(0.42, 0.16, 0.05), -8, rosso, 0.65, 0.0, 0.5)
		_scatola(Vector3(6.55, 0.72, z + 0.28), Vector3(0.30, 0.42, 0.24), 12, carta, 0.95, 0.0, 0.35)
		_scatola(Vector3(5.05, 1.18, z), Vector3(0.34, 0.28, 0.42), 0, scuro, 0.6, 0.2, 0.4)
		_scatola(Vector3(5.05, 1.25, z), Vector3(0.24, 0.11, 0.30), 0, Color(0.34, 0.62, 0.48), 0.35, 0.0, 0.15, 5)
	for z in [6.5, 11.5]:
		_scatola(Vector3(18.0, 0.665, z - 0.36), Vector3(1.86, 0.035, 0.07), 0, Color(0.62, 0.76, 0.82), 0.18, 0.25, 0.25)
		_scatola(Vector3(18.0, 0.665, z + 0.36), Vector3(1.86, 0.035, 0.07), 0, Color(0.62, 0.76, 0.82), 0.18, 0.25, 0.25)
		for k in 6: _scatola(Vector3(17.25 + k * 0.30, 0.72, z), Vector3(0.16, 0.025, 0.58), 0, Color(0.82, 0.90, 0.92), 0.22, 0.1, 0.15, 5)
		_scatola(Vector3(18.0, 0.38, z - 0.43), Vector3(1.80, 0.07, 0.03), 0, giallo, 0.8, 0.0, 0.5)
		_scatola(Vector3(18.0, 0.38, z + 0.43), Vector3(1.80, 0.07, 0.03), 0, carta, 0.8, 0.0, 0.5)
	if not _stanze(m): _arredi_ai_muri(metallo, blu)
	# Piazzali: paracolpi, coni, fermaruote e recinti carrelli leggibili sotto i lampioni.
	for lato in [0, 1]:
		var x := 2.72 if lato == 0 else 21.28; var verso := -1.0 if lato == 0 else 1.0
		for z in [2.0, 5.0, 13.0, 16.0]:
			_scatola(Vector3(x, 0.34, z), Vector3(0.16, 0.68, 0.16), 0, giallo, 0.62, 0.35, 0.65)
			_scatola(Vector3(x, 0.52, z), Vector3(0.175, 0.10, 0.175), 0, scuro, 0.7, 0.2, 0.6)
		for z in [3.5, 7.0, 11.0, 14.5]: _scatola(Vector3(x + verso * 1.55, 0.09, z), Vector3(0.14, 0.14, 1.25), 0, Color(0.36, 0.36, 0.34), 0.9, 0.0, 0.7)
		for i in 7:
			var z := 6.15 + i * 0.28 if lato == 0 else 11.85 - i * 0.28
			_scatola(Vector3(x + verso * 0.55, 0.17, z), Vector3(0.19, 0.34, 0.19), i * 23.0, Color(0.54, 0.28, 0.16), 0.78, 0.0, 0.6)
			_scatola(Vector3(x + verso * 0.55, 0.25, z), Vector3(0.20, 0.06, 0.20), i * 23.0, carta, 0.85, 0.0, 0.5)
	# Mezzi sui piazzali: parabrezza, tetto e marcatori li staccano dal nero senza toccare i modelli.
	for v in [[1.5, 4.0], [1.5, 14.0], [22.5, 4.0], [22.5, 14.0]]:
		_scatola(Vector3(v[0], 1.02, v[1] - 0.72), Vector3(0.72, 0.05, 0.30), 0, Color(0.36, 0.50, 0.60), 0.22, 0.35, 0.25)
		_scatola(Vector3(v[0] - 0.38, 1.08, v[1] + 0.25), Vector3(0.045, 0.04, 1.55), 0, Color(0.52, 0.54, 0.52), 0.45, 0.6, 0.4)
		_scatola(Vector3(v[0] + 0.38, 1.08, v[1] + 0.25), Vector3(0.045, 0.04, 1.55), 0, Color(0.52, 0.54, 0.52), 0.45, 0.6, 0.4)
		for dz in [-0.85, 0.85]: _scatola(Vector3(v[0] + (0.48 if v[0] < 12 else -0.48), 0.52, v[1] + dz), Vector3(0.035, 0.09, 0.18), 0, Color(0.82, 0.48, 0.16), 0.45, 0.0, 0.2, 5)
	# Canaline e tubi ai muri lunghi: il soffitto si intuisce senza coprire la partita.
	for x in [4.22, 19.78]:
		_scatola(Vector3(x, 2.02, 9), Vector3(0.13, 0.14, 15.6), 0, Color(0.30, 0.33, 0.34), 0.52, 0.65, 0.55)
		for z in [2.5, 5.5, 8.5, 11.5, 14.5]: _scatola(Vector3(x, 1.86, z), Vector3(0.30, 0.08, 0.10), 0, scuro, 0.6, 0.5, 0.5)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _vp; a[Mesh.ARRAY_NORMAL] = _vn; a[Mesh.ARRAY_TEX_UV] = _vuv; a[Mesh.ARRAY_TEX_UV2] = _vuv2; a[Mesh.ARRAY_COLOR] = _vc; a[Mesh.ARRAY_INDEX] = _vi
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var nodo := MeshInstance3D.new(); nodo.name = "DettagliVissuti"; nodo.mesh = am; nodo.cast_shadow = SHADOW_CASTING_SETTING_OFF
	if not m.mats.is_empty(): nodo.material_override = m.mats[0]
	add_child(nodo)

func _neon(centro: Vector3, lunghezza: float, gradi: float) -> void:
	var lungo := Vector3(lunghezza, 0.055, 0.13) if gradi == 0 else Vector3(0.13, 0.055, lunghezza)
	var tubo := Vector3(lunghezza * 0.94, 0.022, 0.045) if gradi == 0 else Vector3(0.045, 0.022, lunghezza * 0.94)
	_scatola(centro, lungo, 0, Color(0.30, 0.33, 0.34), 0.48, 0.65, 0.45)
	_scatola(centro + Vector3(0, 0.038, 0), tubo, 0, Color(0.58, 0.66, 0.62), 0.42, 0.0, 0.18, 5)
	for fine in [-0.38, 0.38]:
		var p := centro + (Vector3(lunghezza * fine, 0.22, 0) if gradi == 0 else Vector3(0, 0.22, lunghezza * fine))
		_scatola(p, Vector3(0.025, 0.38, 0.025), 0, Color(0.42, 0.45, 0.47), 0.45, 0.7, 0.3)

func _scatola(centro: Vector3, misura: Vector3, gradi: float, tinta: Color, ruvido: float, metallo: float, usura: float, tipo := 0) -> void:
	pezzi_vissuti += 1
	var base := Basis(Vector3.UP, deg_to_rad(gradi)); var k := _vp.size(); var meta := misura * 0.5
	var facce := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f in facce:
		var n: Vector3 = f[0]; var su: Vector3 = f[1]; var destra: Vector3 = f[2]
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var locale: Vector3 = Vector3(n.x * meta.x, n.y * meta.y, n.z * meta.z) + Vector3(destra.x * meta.x, destra.y * meta.y, destra.z * meta.z) * s.x + Vector3(su.x * meta.x, su.y * meta.y, su.z * meta.z) * s.y
			_vp.append(centro + base * locale); _vn.append(base * n); _vuv.append(Vector2(ruvido, metallo)); _vuv2.append(Vector2(tipo, usura)); _vc.append(Color(tinta, 0.92))
		_vi.append_array([k, k + 1, k + 2, k, k + 2, k + 3]); k += 4

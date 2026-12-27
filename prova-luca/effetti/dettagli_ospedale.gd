class_name DettagliOspedale
extends DettagliSupermercato
## L'ospedale vissuto e poi preso a cannonate: cartelli dei reparti, radiografie, porte a battente, lavandini, garze, sangue secco, calcinacci, fari da campo.
## Due oggetti in tutto: i disegni piatti e i pezzi in rilievo. Solo immagini, niente che brilli a terra. Texture: strumenti/ospedale_texture.py.

const TEX_OSPEDALE := preload("res://effetti/texture/ospedale.png")
const NUOVI_OSPEDALE := {insegna = Rect2(0, 4, 4, 1), corsia_a = Rect2(0, 5, 1, 0.5), corsia_b = Rect2(1, 5, 1, 0.5), intensiva = Rect2(2, 5, 1, 0.5), soccorso = Rect2(3, 5, 1, 0.5), operatorie = Rect2(0, 5.5, 1, 0.5), farmacia = Rect2(1, 5.5, 1, 0.5), accettazione = Rect2(2, 5.5, 1, 0.5), scale = Rect2(3, 5.5, 1, 0.5),
	ascensore = Rect2(0, 6, 1, 0.5), guasto = Rect2(1, 6, 1, 0.5), silenzio = Rect2(2, 6, 1, 0.5), raggix = Rect2(3, 6, 1, 0.5), ossigeno = Rect2(0, 6.5, 1, 0.5), obitorio = Rect2(1, 6.5, 1, 0.5), caldaia = Rect2(2, 6.5, 1, 0.5), archivio = Rect2(3, 6.5, 1, 0.5),
	sangue = Rect2(0, 7, 1, 1), strascico = Rect2(1, 7, 2, 1), impronte = Rect2(3, 7, 1, 1), torace = Rect2(0, 8, 1, 1), mano = Rect2(1, 8, 1, 1), vista = Rect2(2, 8, 1, 1), manifesto = Rect2(3, 8, 1, 1), anatomia = Rect2(0, 9, 1, 1), bacheca = Rect2(1, 9, 1, 1), orologio = Rect2(2, 9, 1, 1), fogli = Rect2(3, 9, 1, 1),
	calcinacci = Rect2(0, 10, 2, 2), alone = Rect2(2, 10, 1, 1), vetri = Rect2(3, 10, 1, 1), bende = Rect2(2, 11, 1, 1), cartella = Rect2(3, 11, 1, 1), ambulanze = Rect2(0, 12, 2, 1), crepa = Rect2(2, 12, 1, 1), pozza = Rect2(3, 12, 1, 1)}

## Cosa, centro (x, z), misura, gradi, quanto si vede. Le quote le trova da solo.
const A_TERRA_OSPEDALE := [
	["ambulanze", Vector2(14.25, 9.55), Vector2(2.1, 1.05), 0, 0.85],
	["alone", Vector2(3.4, 2.6), Vector2(1.6, 1.6), 0, 1.0], ["alone", Vector2(20.4, 2.4), Vector2(1.5, 1.5), 90, 1.0], ["alone", Vector2(4.2, 13.6), Vector2(1.7, 1.7), 200, 1.0], ["alone", Vector2(22.2, 13.2), Vector2(1.5, 1.5), 40, 1.0], ["alone", Vector2(6.0, 5.9), Vector2(1.2, 1.2), 0, 1.0], ["alone", Vector2(20.2, 9.0), Vector2(1.4, 1.4), 120, 1.0],
	["calcinacci", Vector2(1.1, 1.5), Vector2(2.2, 2.2), 20, 1.0], ["calcinacci", Vector2(22.7, 14.6), Vector2(2.3, 2.3), 200, 1.0], ["calcinacci", Vector2(12.9, 0.9), Vector2(1.9, 1.9), 90, 1.0], ["calcinacci", Vector2(22.9, 4.3), Vector2(1.8, 1.8), 10, 1.0], ["calcinacci", Vector2(1.2, 13.0), Vector2(2.2, 2.2), 70, 1.0], ["calcinacci", Vector2(1.1, 9.5), Vector2(1.7, 1.7), 140, 1.0],
	["calcinacci", Vector2(10.6, 15.0), Vector2(1.8, 1.8), 250, 1.0], ["calcinacci", Vector2(6.6, 4.6), Vector2(1.5, 1.5), 45, 0.9], ["calcinacci", Vector2(17.4, 11.3), Vector2(1.5, 1.5), 225, 0.9], ["calcinacci", Vector2(20.6, 6.4), Vector2(1.7, 1.7), 0, 0.9], ["calcinacci", Vector2(9.4, 3.5), Vector2(1.1, 1.1), 10, 0.9], ["calcinacci", Vector2(14.8, 12.5), Vector2(1.1, 1.1), 190, 0.9],
	["strascico", Vector2(18.05, 8.7), Vector2(2.3, 0.95), 90, 0.95], ["strascico", Vector2(4.0, 9.55), Vector2(1.9, 0.8), 172, 0.95], ["strascico", Vector2(21.4, 11.9), Vector2(1.7, 0.75), 84, 0.9],
	["sangue", Vector2(18.1, 10.1), Vector2(0.95, 0.95), 10, 0.95], ["sangue", Vector2(10.9, 2.25), Vector2(0.85, 0.85), 40, 0.95], ["sangue", Vector2(13.3, 14.0), Vector2(0.8, 0.8), 160, 0.95], ["sangue", Vector2(5.35, 8.35), Vector2(0.75, 0.75), 230, 0.95], ["sangue", Vector2(2.95, 9.6), Vector2(0.65, 0.65), 90, 0.95], ["sangue", Vector2(21.5, 3.5), Vector2(0.7, 0.7), 300, 0.95],
	["impronte", Vector2(17.9, 6.9), Vector2(1.0, 1.0), 80, 0.95], ["impronte", Vector2(9.8, 2.55), Vector2(0.95, 0.95), 200, 0.95], ["impronte", Vector2(5.7, 9.4), Vector2(0.95, 0.95), -95, 0.95], ["impronte", Vector2(14.4, 13.6), Vector2(0.95, 0.95), 15, 0.95],
	["bende", Vector2(1.5, 2.3), Vector2(0.62, 0.62), 30, 1.0], ["bende", Vector2(3.5, 1.7), Vector2(0.55, 0.55), 190, 1.0], ["bende", Vector2(21.2, 2.5), Vector2(0.6, 0.6), 100, 1.0], ["bende", Vector2(6.2, 6.5), Vector2(0.6, 0.6), 60, 1.0], ["bende", Vector2(17.4, 9.4), Vector2(0.6, 0.6), 250, 1.0], ["bende", Vector2(8.5, 6.55), Vector2(0.6, 0.6), 15, 1.0], ["bende", Vector2(13.6, 9.2), Vector2(0.5, 0.5), 120, 1.0],
	["bende", Vector2(11.4, 1.6), Vector2(0.5, 0.5), 300, 1.0], ["bende", Vector2(12.6, 14.5), Vector2(0.5, 0.5), 80, 1.0], ["bende", Vector2(3.6, 14.3), Vector2(0.6, 0.6), 160, 1.0], ["bende", Vector2(22.4, 9.6), Vector2(0.55, 0.55), 10, 1.0],
	["cartone", Vector2(14.6, 5.4), Vector2(0.85, 0.85), 24, 1.0], ["cartone", Vector2(8.7, 10.7), Vector2(0.85, 0.85), 200, 1.0], ["cartone", Vector2(20.2, 15.4), Vector2(0.8, 0.8), 50, 1.0]]
## Cosa, centro sul muro (la y dal pavimento), da che parte guarda, misura.
const AI_MURI_OSPEDALE := [
	# atrio e corridoio a ovest
	["insegna", Vector3(5, 0.63, 7.0), Vector3.LEFT, Vector2(1.76, 0.44)], ["accettazione", Vector3(5, 0.64, 9.45), Vector3.LEFT, Vector2(0.74, 0.37)], ["orologio", Vector3(5, 0.66, 10.15), Vector3.LEFT, Vector2(0.34, 0.34)], ["corsia_a", Vector3(3.55, 0.64, 5), Vector3.BACK, Vector2(0.80, 0.40)], ["manifesto", Vector3(4.45, 0.60, 5), Vector3.BACK, Vector2(0.48, 0.48)],
	["operatorie", Vector3(5, 0.64, 7.3), Vector3.RIGHT, Vector2(0.80, 0.40)], ["uscita", Vector3(5, 0.66, 9.6), Vector3.RIGHT, Vector2(0.7, 0.35)], ["estintore", Vector3(5, 0.54, 10.5), Vector3.RIGHT, Vector2(0.38, 0.38)], ["bacheca", Vector3(3.5, 0.56, 11), Vector3.FORWARD, Vector2(0.62, 0.62)], ["corsia_b", Vector3(4.5, 0.64, 11), Vector3.FORWARD, Vector2(0.72, 0.36)],
	# corsia A
	["vista", Vector3(6, 0.60, 1.45), Vector3.LEFT, Vector2(0.46, 0.46)], ["manifesto", Vector3(6, 0.60, 2.02), Vector3.LEFT, Vector2(0.46, 0.46)], ["corsia_a", Vector3(6, 0.64, 2.62), Vector3.LEFT, Vector2(0.60, 0.30)], ["estintore", Vector3(6, 0.54, 4.5), Vector3.LEFT, Vector2(0.38, 0.38)], ["silenzio", Vector3(3.5, 0.64, 5), Vector3.FORWARD, Vector2(0.7, 0.35)], ["bacheca", Vector3(4.5, 0.56, 5), Vector3.FORWARD, Vector2(0.6, 0.6)],
	["corsia_a", Vector3(6, 0.64, 2.3), Vector3.RIGHT, Vector2(0.7, 0.35)], ["scale", Vector3(6, 0.64, 4.5), Vector3.RIGHT, Vector2(0.7, 0.35)],
	# sale operatorie a nord
	["operatorie", Vector3(12, 0.64, 0.75), Vector3.LEFT, Vector2(0.80, 0.40)], ["silenzio", Vector3(12, 0.64, 1.58), Vector3.LEFT, Vector2(0.60, 0.30)], ["ossigeno", Vector3(12, 0.64, 0.9), Vector3.RIGHT, Vector2(0.74, 0.37)], ["raggix", Vector3(9.35, 0.64, 0), Vector3.BACK, Vector2(0.64, 0.32)],
	# terapia intensiva
	["manifesto", Vector3(18.5, 0.60, 0), Vector3.BACK, Vector2(0.46, 0.46)], ["ossigeno", Vector3(20.5, 0.70, 0), Vector3.BACK, Vector2(0.62, 0.31)], ["orologio", Vector3(22.45, 0.66, 0), Vector3.BACK, Vector2(0.34, 0.34)], ["silenzio", Vector3(24, 0.64, 0.6), Vector3.LEFT, Vector2(0.6, 0.30)],
	["intensiva", Vector3(18, 0.64, 1.5), Vector3.LEFT, Vector2(0.86, 0.43)], ["uscita", Vector3(18, 0.66, 4.5), Vector3.LEFT, Vector2(0.7, 0.35)], ["bacheca", Vector3(18, 0.56, 1.4), Vector3.RIGHT, Vector2(0.6, 0.6)], ["ossigeno", Vector3(19.5, 0.64, 5), Vector3.FORWARD, Vector2(0.7, 0.35)],
	# pronto soccorso e corridoio a est
	["soccorso", Vector3(20.0, 0.62, 5), Vector3.BACK, Vector2(1.06, 0.53)], ["vista", Vector3(22.45, 0.60, 5), Vector3.BACK, Vector2(0.44, 0.44)], ["anatomia", Vector3(24, 0.60, 8.55), Vector3.LEFT, Vector2(0.50, 0.50)], ["orologio", Vector3(24, 0.68, 7.4), Vector3.LEFT, Vector2(0.34, 0.34)], ["manifesto", Vector3(24, 0.60, 10.5), Vector3.LEFT, Vector2(0.48, 0.48)],
	["soccorso", Vector3(19, 0.63, 9.35), Vector3.LEFT, Vector2(0.88, 0.44)], ["estintore", Vector3(19, 0.54, 8.45), Vector3.LEFT, Vector2(0.38, 0.38)], ["manifesto", Vector3(19, 0.60, 6.5), Vector3.LEFT, Vector2(0.48, 0.48)], ["uscita", Vector3(19, 0.66, 5.6), Vector3.LEFT, Vector2(0.62, 0.31)], ["accettazione", Vector3(19, 0.64, 9.0), Vector3.RIGHT, Vector2(0.74, 0.37)], ["bacheca", Vector3(19, 0.56, 5.9), Vector3.RIGHT, Vector2(0.6, 0.6)],
	# farmacia
	["farmacia", Vector3(20.55, 0.63, 11), Vector3.BACK, Vector2(1.0, 0.50)], ["orologio", Vector3(21.45, 0.66, 11), Vector3.BACK, Vector2(0.34, 0.34)], ["farmacia", Vector3(24, 0.64, 12.4), Vector3.LEFT, Vector2(0.8, 0.40)], ["farmacia", Vector3(18, 0.64, 14.0), Vector3.LEFT, Vector2(0.9, 0.45)], ["estintore", Vector3(18, 0.54, 11.5), Vector3.LEFT, Vector2(0.38, 0.38)], ["uscita", Vector3(18, 0.66, 11.5), Vector3.RIGHT, Vector2(0.7, 0.35)],
	# corsia B
	["corsia_b", Vector3(3.45, 0.64, 11), Vector3.BACK, Vector2(0.80, 0.40)], ["anatomia", Vector3(4.4, 0.60, 11), Vector3.BACK, Vector2(0.48, 0.48)], ["bacheca", Vector3(1.0, 0.56, 11), Vector3.BACK, Vector2(0.6, 0.6)], ["manifesto", Vector3(6, 0.60, 13.4), Vector3.LEFT, Vector2(0.46, 0.46)], ["silenzio", Vector3(6, 0.64, 15.3), Vector3.LEFT, Vector2(0.62, 0.31)], ["estintore", Vector3(6, 0.54, 11.5), Vector3.LEFT, Vector2(0.38, 0.38)], ["corsia_b", Vector3(6, 0.64, 13.6), Vector3.RIGHT, Vector2(0.7, 0.35)],
	# sale operatorie a sud
	["operatorie", Vector3(16, 0.64, 15.1), Vector3.LEFT, Vector2(0.80, 0.40)], ["raggix", Vector3(12, 0.64, 15.5), Vector3.LEFT, Vector2(0.62, 0.31)],
	# crepe
	["crepa", Vector3(5, 0.46, 6.1), Vector3.LEFT, Vector2(0.8, 0.8)], ["crepa", Vector3(18, 0.46, 0.5), Vector3.LEFT, Vector2(0.8, 0.8)], ["crepa", Vector3(12, 0.46, 0.2), Vector3.LEFT, Vector2(0.7, 0.8)], ["crepa", Vector3(24, 0.46, 11.4), Vector3.LEFT, Vector2(0.8, 0.8)], ["crepa", Vector3(6, 0.46, 0.6), Vector3.LEFT, Vector2(0.8, 0.8)]]
const CAVI_OSPEDALE := [
	["cavo", 0.10, 0.5, 1.0, [Vector2(13.0, 4.75), Vector2(12.5, 5.35), Vector2(11.9, 5.25), Vector2(11.5, 5.75), Vector2(11.22, 6.0)]], ["cavo", 0.10, 0.5, 1.0, [Vector2(13.1, 4.9), Vector2(12.4, 5.75), Vector2(11.7, 5.6), Vector2(11.05, 5.3)]],
	["cavo", 0.10, 0.5, 1.0, [Vector2(11.0, 11.25), Vector2(11.5, 10.65), Vector2(12.1, 10.75), Vector2(12.5, 10.25), Vector2(12.78, 10.0)]], ["cavo", 0.08, 0.5, 1.0, [Vector2(20.7, 1.7), Vector2(20.9, 2.3), Vector2(21.6, 2.1), Vector2(22.1, 2.3), Vector2(23.5, 2.45)]], ["cavo", 0.08, 0.5, 1.0, [Vector2(14.3, 0.9), Vector2(14.0, 1.9), Vector2(13.2, 2.2), Vector2(12.5, 2.0)]],
	["gomme", 0.17, 0.5, 0.9, [Vector2(10.9, 9.9), Vector2(11.5, 10.2), Vector2(12.4, 10.2), Vector2(13.6, 10.35)]], ["gomme", 0.17, 0.5, 0.9, [Vector2(11.0, 10.7), Vector2(11.7, 11.05), Vector2(12.6, 11.1), Vector2(13.6, 11.2)]],
	["gomme", 0.06, 0.4, 0.7, [Vector2(5.4, 5.2), Vector2(5.5, 6.6), Vector2(5.7, 8.4), Vector2(5.5, 10.6)]], ["gomme", 0.06, 0.4, 0.7, [Vector2(5.85, 5.2), Vector2(5.95, 6.6), Vector2(6.15, 8.4), Vector2(5.95, 10.6)]]]
## Lavandini con lo specchio: centro sul muro, da che parte guardano.
const LAVANDINI := [[Vector3(11.35, 0, 0), Vector3.BACK], [Vector3(15.3, 0, 0), Vector3.BACK], [Vector3(6, 0, 14.4), Vector3.LEFT], [Vector3(16, 0, 14.25), Vector3.LEFT], [Vector3(19.35, 0, 11), Vector3.BACK]]
## Negativoscopi: due lastre accese.
const LASTRE := [[Vector3(10.35, 0.60, 0), Vector3.BACK], [Vector3(12, 0.60, 14.65), Vector3.LEFT]]
const FARO := Vector3(11.18, 0, 6.12)   # il treppiede vicino alla tenda; l'altro e dall'altra parte

var _caso := RandomNumberGenerator.new()
var _m: MappaOspedale
var _luce := 0.0                  # quanta luce fa il prossimo disegno; -1: si vede sempre


func prepara(m: Mappa) -> void:
	_m = m; _caso.seed = 5050
	for s in CAVI_OSPEDALE: if s[0] == "gomme": _striscia(s)
	for d in A_TERRA_OSPEDALE: _piano(d)
	_sparsi()
	for s in CAVI_OSPEDALE: if s[0] == "cavo": _striscia([s[0], s[1], s[2], s[3], _morbida(s[4])])
	for d in AI_MURI_OSPEDALE: _al_muro(d[0], d[1], d[2], d[3])
	for l in LASTRE:
		var x := Vector3.UP.cross(l[1])
		for i in 2: _luce = 1.5; _quadro(["torace", "mano"][i], _su(l[0], l[1]) + l[1] * (FUORI + 0.042) + x * (i - 0.5) * 0.47, x, Vector3.DOWN, l[1], Vector2(0.44, 0.44), 1.0, 0.4)
	_luce = -1.0   # le stanze del taglio
	for s in [["caldaia", 8.52], ["obitorio", 11.13], ["archivio", 13.77]]: _quadro(s[0], Vector3(s[1], MuraturaOspedale.G + 1.06, m.dimensione.y + 0.085), Vector3.RIGHT, Vector3.DOWN, Vector3.BACK, Vector2(0.52, 0.26), 1.0, 0.6)
	_luce = 0.0; _quadro("guasto", Vector3(6.62, MuraturaOspedale.G + 0.80, 0.995), Vector3.RIGHT, Vector3.DOWN, Vector3.BACK, Vector2(0.56, 0.28), 1.0, 0.6); _quadro("guasto", Vector3(17.38, MuraturaOspedale.G + 0.80, 15.005), Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD, Vector2(0.56, 0.28), 1.0, 0.6)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _p; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _uv; a[Mesh.ARRAY_TEX_UV2] = _r; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_INDEX] = _i
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mesh = am; cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_OSPEDALE); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = mat
	_vissuto(m)


## Quanto e alto il pavimento in un punto.
func _alto(p: Vector2) -> float:
	var c := Vector2i(floori(p.x), floori(p.y)); return _m.muratura.altezza(p) if _m._zona(c) == MappaOspedale.Z.CORTILE else _m.livello(c) * Quota.MEZZO


## Dal pavimento della stanza che guarda.
func _su(p: Vector3, n: Vector3) -> Vector3: return p + Vector3(0, _alto(Vector2(p.x + n.x * 0.4, p.z + n.z * 0.4)), 0)


func _al_muro(cosa: String, p: Vector3, n: Vector3, misura: Vector2) -> void: _quadro(cosa, _su(p, n) + n * FUORI, Vector3.UP.cross(n), Vector3.DOWN, n, misura, 0.55 if cosa == "crepa" else 1.0, 0.6)


func _piano(d: Array) -> void:
	var g := deg_to_rad(d[3]); var x := Vector3(cos(g), 0, -sin(g)); _quadro(d[0], Vector3(d[1].x, _alto(d[1]) + TERRA, d[1].y), x, x.cross(Vector3.UP), Vector3.UP, d[2], d[4], 0.85)


## La texture e alta 13 quarti.
func _punto(p: Vector3, n: Vector3, uv: Vector2, visto: float, ruvido: float) -> void: super(p, n, uv * Vector2(1, 8.0 / 13.0), visto, ruvido); _r[-1] = Vector2(ruvido, _luce)


## Neon: il tubo si vede dall'alto.
func _neon(centro: Vector3, lunghezza: float, gradi: float) -> void:
	var b := Basis(Vector3.UP, 0.0 if gradi == 0 else PI / 2); _blocco(Transform3D(b, centro), Vector3(lunghezza, 0.040, 0.12), FERRO, 0.48, 0.5, 0.7); _blocco(Transform3D(b, centro + Vector3(0, 0.026, 0)), Vector3(lunghezza * 0.94, 0.026, 0.060), Color(0.82, 0.95, 0.86), 0.42, 0.0, 0.1, 5)
	for s in [-0.38, 0.38]: _blocco(Transform3D(b, centro + b * Vector3(lunghezza * s, 0.22, 0)), Vector3(0.012, 0.40, 0.012), FERRO, 0.4, 0.7, 0.3)


func _quadro(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto: float, ruvido: float) -> void:
	if not NUOVI_OSPEDALE.has(cosa): super(cosa, centro, x, giu, n, misura, visto, ruvido); return
	var q: Rect2 = NUOVI_OSPEDALE[cosa]; var k := _p.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _punto(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y, n, q.position + a * q.size, visto, ruvido)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## Come nel magazzino, ma segue il terreno.
func _striscia(s: Array) -> void:
	var da := _p.size(); super(s)
	for i in range(da, _p.size()): _p[i].y += _alto(Vector2(_p[i].x, _p[i].z))


func _morbida(pt: Array) -> Array:
	var c := Curve2D.new(); var out := []
	for i in pt.size(): var t: Vector2 = (pt[mini(i + 1, pt.size() - 1)] - pt[maxi(i - 1, 0)]) / 4.0; c.add_point(pt[i], -t, t)
	var l := c.get_baked_length(); var n := maxi(4, int(l / 0.22))
	for i in n + 1: var d := l * i / n; var p := c.sample_baked(d); var v := (c.sample_baked(minf(d + 0.05, l)) - c.sample_baked(maxf(d - 0.05, 0.0))).normalized(); out.append(p + v.orthogonal() * sin(d * 3.1) * 0.08)
	return out


## Cartelle, fogli, garze e vetri: tanti dove si curava, pochi nei corridoi. Le pozze solo in cortile.
func _sparsi() -> void:
	for g in [[Rect2(0, 0, 6, 5), 9], [Rect2(18, 0, 6, 5), 8], [Rect2(0, 5, 5, 6), 13], [Rect2(19, 5, 5, 6), 12], [Rect2(5, 5, 2, 6), 4], [Rect2(17, 5, 2, 6), 4], [Rect2(18, 11, 6, 5), 10], [Rect2(0, 11, 6, 5), 9], [Rect2(8, 0, 8, 3), 6], [Rect2(8, 13, 8, 3), 6]]:
		for i in g[1]:
			var p := Vector2(_caso.randf_range(g[0].position.x + 0.4, g[0].end.x - 0.4), _caso.randf_range(g[0].position.y + 0.4, g[0].end.y - 0.4)); if _m.board.is_crate(Vector2i(p)): p += Vector2(0.6, 0.6)
			if not _m.board.in_bounds(Vector2i(p)) or _m.board.is_crate(Vector2i(p)): continue
			var cosa: String = ["fogli", "bolla", "bolla", "cartella", "bolla", "bende"][_caso.randi() % 6]; var k: float = {fogli = 0.66, bolla = 0.32, cartella = 0.40, bende = 0.46}[cosa]
			_piano([cosa, p, Vector2(k, k) * _caso.randf_range(0.9, 1.15), _caso.randf_range(0, 360), 0.95])
	for v in _m.muratura.vetri:   # sotto ogni lastra rotta
		if v[1] and _caso.randf() < 0.55: var o: Vector3 = v[0].origin; var n: Vector3 = v[0].basis.z.normalized() * (1.0 if _caso.randf() < 0.5 else -1.0); var p := Vector2(o.x + n.x * 0.42, o.z + n.z * 0.42); if _m.board.in_bounds(Vector2i(floori(p.x), floori(p.y))) and absf(_alto(p) - _alto(Vector2(o.x - n.x * 0.1, o.z - n.z * 0.1))) < 0.1: _piano(["vetri", p, Vector2(0.8, 0.8), _caso.randf_range(0, 360), 1.0])
	for i in 26:
		var p := Vector2(_caso.randf_range(7.5, 16.5), _caso.randf_range(4.4, 11.6)); var c := Vector2i(p); if _m._zona(c) == MappaOspedale.Z.CORTILE and _m.muratura._nel_cratere(p) < -0.75 and not _m.board.is_crate(c): _piano(["pozza", p, Vector2(1, 1) * _caso.randf_range(0.7, 1.4), _caso.randf_range(0, 360), 0.9])


# --- in rilievo

const FERRO := Color(0.42, 0.45, 0.47); const SCURO := Color(0.15, 0.16, 0.17); const BIANCO := Color(0.62, 0.62, 0.58); const CALCE := Color(0.48, 0.46, 0.42); const MATTONE := Color(0.42, 0.20, 0.13); const PORTA := Color(0.36, 0.45, 0.40); const TUBO := Color(0.44, 0.27, 0.17)

func _vissuto(m: Mappa) -> void:
	var cose := Danni.cose_di(m)
	_finestre(); _battenti(); _testate(cose); _lavandini(); _tubi(); _lampade(); _macerie(); _avanzi()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _vp; a[Mesh.ARRAY_NORMAL] = _vn; a[Mesh.ARRAY_TEX_UV] = _vuv; a[Mesh.ARRAY_TEX_UV2] = _vuv2; a[Mesh.ARRAY_COLOR] = _vc; a[Mesh.ARRAY_INDEX] = _vi
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var nodo := MeshInstance3D.new(); nodo.name = "DettagliVissuti"; nodo.mesh = am; nodo.cast_shadow = SHADOW_CASTING_SETTING_OFF; nodo.material_override = m.mats[0]; add_child(nodo)


func _scatola(centro: Vector3, misura: Vector3, gradi: float, tinta: Color, ruvido := 0.6, metallo := 0.0, usura := 0.6, tipo := 0) -> void: _blocco(Transform3D(Basis(Vector3.UP, deg_to_rad(gradi)), centro), misura, tinta, ruvido, metallo, usura, tipo)


## Una scatola girata come si vuole.
func _blocco(t: Transform3D, misura: Vector3, tinta: Color, ruvido := 0.6, metallo := 0.0, usura := 0.6, tipo := 0) -> void:
	pezzi_vissuti += 1; var k := _vp.size(); var h := misura * 0.5
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var n := t.basis * (f[0] as Vector3); var q := Vector2(ruvido, metallo); var w := Vector2(tipo, usura); var c := Color(tinta, 0.92)
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: _vp.append(t * (h * (f[0] + f[2] * s.x + f[1] * s.y))); _vn.append(n); _vuv.append(q); _vuv2.append(w); _vc.append(c)
		_vi.append_array([k, k + 1, k + 2, k, k + 2, k + 3]); k += 4


## Un'asta sottile da un punto a un altro.
func _asta(a: Vector3, b: Vector3, grossa: float, tinta: Color, ruvido := 0.45, metallo := 0.7) -> void:
	var v := b - a; var y := v.normalized(); var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized(); _blocco(Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2), Vector3(grossa, v.length(), grossa), tinta, ruvido, metallo, 0.5)


## Base per le cose appese a un muro: x lungo il muro, y in alto, z verso la stanza.
func _posto(p: Vector3, n: Vector3) -> Transform3D: return Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), _su(p, n) + n * 0.06)


func _pezzo(t: Transform3D, dove: Vector3, misura: Vector3, tinta: Color, ruvido := 0.6, metallo := 0.0, usura := 0.6, tipo := 0) -> void: _blocco(Transform3D(t.basis, t * dove), misura, tinta, ruvido, metallo, usura, tipo)


## Sotto le finestre ancora in piedi un termosifone.
func _finestre() -> void:
	for f in MuraturaOspedale.FINESTRE:
		var vert: bool = f[0]; var linea: int = f[1]; var s: int = f[2]; var n := (Vector3.RIGHT if vert else Vector3.BACK) * (1.0 if linea == 0 else -1.0); var p := Vector3(linea, 0, s + 0.5) if vert else Vector3(s + 0.5, 0, linea)
		if _m.muratura._cima(vert, linea, s + 0.5) < 0.34 or _m.board.is_crate(Vector2i(floori(p.x + n.x * 0.5), floori(p.z + n.z * 0.5))): continue
		var t := _posto(p, n)
		for k in 9: _pezzo(t, Vector3(k * 0.075 - 0.30, 0.165, 0.055), Vector3(0.050, 0.20, 0.055), BIANCO.darkened(0.12), 0.5, 0.2, 0.9)
		_pezzo(t, Vector3(0.36, 0.10, 0.055), Vector3(0.03, 0.03, 0.03), TUBO, 0.5, 0.6); _pezzo(t, Vector3(0.375, 0.05, 0.055), Vector3(0.02, 0.10, 0.02), TUBO, 0.5, 0.6)


## Le porte a battente: ogni anta aperta contro il muro di fianco, dalla parte dove non copre un cartello. Dove di fianco non c'e muro, l'anta non c'e piu.
func _battenti() -> void:
	var muri := {}; for w in _m.walls: muri[_m.board._edge(w[0], w[1])] = true
	for d in _m.doors:
		var vert: bool = d[0].y == d[1].y; var linea := maxi(d[0].x, d[1].x) if vert else maxi(d[0].y, d[1].y); var s: int = d[0].y if vert else d[0].x; var lungo := Vector3.BACK if vert else Vector3.RIGHT; var fuori := Vector3.RIGHT if vert else Vector3.BACK; var passo := Vector2i.DOWN if vert else Vector2i.RIGHT
		for lato: int in [-1, 1]:
			if not muri.has(_m.board._edge(d[0] + passo * lato, d[1] + passo * lato)): continue
			var bordo := s + (0.02 if lato < 0 else 0.98); var meta := bordo + lato * 0.24; var verso := (-1.0 if vert else 1.0) * (1.0 if (s * 3 + linea + lato) % 5 else -1.0); var libero := false   # quasi sempre sul lato che si vede
			for prova in 2:
				libero = true
				for q in AI_MURI_OSPEDALE: if q[0] != "crepa" and q[2] == fuori * verso and absf((q[1].x if vert else q[1].z) - linea) < 0.1 and absf((q[1].z if vert else q[1].x) - meta) < 0.23 + q[3].x / 2: libero = false
				for q in LAVANDINI: if q[1] == fuori * verso and absf((q[0].x if vert else q[0].z) - linea) < 0.1 and absf((q[0].z if vert else q[0].x) - meta) < 0.42: libero = false
				if libero: break
				verso = -verso
			if not libero: continue
			var h := Vector3(linea, 0, bordo) if vert else Vector3(bordo, 0, linea); h += fuori * verso * 0.10; h.y = _alto(Vector2(h.x, h.z) + Vector2(lungo.x, lungo.z) * lato * 0.2 + Vector2(fuori.x, fuori.z) * verso * 0.2)
			_anta(h, (lungo * lato).rotated(Vector3.UP, deg_to_rad(_caso.randf_range(3, 13)) * (-1.0 if (lungo * lato).rotated(Vector3.UP, 0.1).dot(fuori * verso) < 0.0 else 1.0)), _tinta_porta(d[0] if verso * (1 if d[0].x + d[0].y > d[1].x + d[1].y else -1) > 0 else d[1]))
	for q in [[Vector2(6.35, 10.55), 24.0], [Vector2(19.9, 5.75), 98.0], [Vector2(9.3, 13.35), 8.0]]:   # divelte, a terra
		var y := _alto(q[0]); _scatola(Vector3(q[0].x, y + 0.022, q[0].y), Vector3(0.84, 0.032, 0.44), q[1], PORTA.darkened(0.12), 0.7, 0.0, 0.9); _scatola(Vector3(q[0].x, y + 0.026, q[0].y) + Vector3(0.24, 0, 0).rotated(Vector3.UP, deg_to_rad(q[1])), Vector3(0.15, 0.032, 0.15), q[1], Color(0.09, 0.13, 0.15), 0.3, 0.1, 0.3)
		_scatola(Vector3(q[0].x, y + 0.025, q[0].y) - Vector3(0.33, 0, 0).rotated(Vector3.UP, deg_to_rad(q[1])), Vector3(0.14, 0.032, 0.41), q[1], FERRO, 0.4, 0.7, 0.9)


func _tinta_porta(c: Vector2i) -> Color:
	match _m._zona(c):
		MappaOspedale.Z.SOCCORSO: return Color(0.50, 0.17, 0.13)
		MappaOspedale.Z.INTENSIVA: return Color(0.19, 0.31, 0.43)
		MappaOspedale.Z.OPERATORIA, MappaOspedale.Z.BALLATOIO: return Color(0.18, 0.40, 0.40)
		MappaOspedale.Z.ATRIO: return Color(0.42, 0.28, 0.17)
	return PORTA


## cardine a terra, verso in cui si allunga
func _anta(h: Vector3, v: Vector3, tinta: Color) -> void:
	var t := Transform3D(Basis(v, Vector3.UP, v.cross(Vector3.UP)), h); var vetro := Color(0.10, 0.15, 0.17)
	_pezzo(t, Vector3(0.22, 0.44, 0), Vector3(0.43, 0.86, 0.030), tinta, 0.55, 0.05, 0.8); _pezzo(t, Vector3(0.22, 0.10, 0), Vector3(0.41, 0.15, 0.036), FERRO, 0.4, 0.7, 0.9); _pezzo(t, Vector3(0.37, 0.46, 0), Vector3(0.05, 0.16, 0.037), FERRO, 0.35, 0.8, 0.5); _pezzo(t, Vector3(0.22, 0.30, 0), Vector3(0.43, 0.030, 0.034), BIANCO, 0.6, 0.0, 0.7)
	for k in 4: var g := Transform3D(t.basis * Basis(Vector3.BACK, k * PI / 4), t * Vector3(0.21, 0.68, 0)); _blocco(g, Vector3(0.172, 0.071, 0.037), FERRO, 0.4, 0.7, 0.5); _blocco(g, Vector3(0.130, 0.054, 0.042), vetro, 0.15, 0.2, 0.2)   # oblo a otto lati


## Sopra ogni letto: la barra con le prese, la lampada da lettura e la tenda raccolta di fianco.
func _testate(cose: Array) -> void:
	for x in cose:
		if x[3] != "p_letto_m": continue
		var t: Transform3D = x[0].transform; var n := t.basis.z.normalized(); var p := t.origin - n * 1.0; var vert := absf(n.x) > 0.5; if _m.muratura._cima(vert, roundi(p.x if vert else p.z), p.z if vert else p.x) < 0.75: continue
		var q := _posto(Vector3(p.x, 0, p.z), n); var acceso := _caso.randf() < 0.6
		_pezzo(q, Vector3(0.05, 0.665, 0.025), Vector3(0.86, 0.075, 0.05), BIANCO, 0.5, 0.1, 0.6); for k in 3: _pezzo(q, Vector3(-0.22 + k * 0.13, 0.665, 0.053), Vector3(0.045, 0.045, 0.012), [Color(0.10, 0.36, 0.20), Color(0.60, 0.60, 0.56), Color(0.62, 0.50, 0.10)][k], 0.5)
		_pezzo(q, Vector3(0.28, 0.745, 0.05), Vector3(0.30, 0.045, 0.07), FERRO, 0.4, 0.6); _pezzo(q, Vector3(0.28, 0.718, 0.055), Vector3(0.26, 0.012, 0.05), Color(1.0, 0.86, 0.60) if acceso else SCURO, 0.4, 0.0, 0.1, 5 if acceso else 0)
		for k in 7: _pezzo(q, Vector3(0.44 + 0.012 * k, 0.47, 0.04 + 0.045 * k), Vector3(0.032 + 0.018 * (k % 2), 0.76, 0.034), Color(0.34, 0.45, 0.40).darkened(0.10 * (k % 2)), 0.95, 0.0, 0.3, 2)
		_pezzo(q, Vector3(0.47, 0.865, 0.18), Vector3(0.018, 0.018, 0.36), FERRO, 0.35, 0.8)


func _lavandini() -> void:
	for l in LAVANDINI:
		var t := _posto(l[0], l[1])
		_pezzo(t, Vector3(0, 0.40, 0.12), Vector3(0.36, 0.10, 0.24), BIANCO, 0.25, 0.05, 0.5); _pezzo(t, Vector3(0, 0.445, 0.13), Vector3(0.28, 0.022, 0.16), Color(0.24, 0.24, 0.22), 0.4, 0.0, 0.6); _pezzo(t, Vector3(0, 0.18, 0.08), Vector3(0.045, 0.35, 0.045), FERRO, 0.35, 0.7)
		_pezzo(t, Vector3(0, 0.50, 0.03), Vector3(0.12, 0.025, 0.03), FERRO, 0.25, 0.9); _pezzo(t, Vector3(0, 0.53, 0.07), Vector3(0.022, 0.022, 0.11), FERRO, 0.25, 0.9); _pezzo(t, Vector3(0, 0.70, 0.012), Vector3(0.34, 0.28, 0.018), FERRO, 0.4, 0.6); _pezzo(t, Vector3(0, 0.70, 0.022), Vector3(0.30, 0.24, 0.006), Color(0.30, 0.37, 0.40), 0.06, 0.6, 0.1)
		_pezzo(t, Vector3(0.27, 0.62, 0.04), Vector3(0.10, 0.14, 0.07), BIANCO, 0.6, 0.0, 0.7); _pezzo(t, Vector3(0.27, 0.535, 0.045), Vector3(0.08, 0.05, 0.004), Color(0.74, 0.73, 0.68), 0.95)
	for l in LASTRE:
		var t := _posto(l[0], l[1]); _pezzo(t, Vector3(0, 0, 0.012), Vector3(1.02, 0.56, 0.05), SCURO, 0.5, 0.4); _pezzo(t, Vector3(0, 0, 0.020), Vector3(0.96, 0.49, 0.045), Color(0.80, 0.92, 0.95), 0.4, 0.0, 0.0, 5); _pezzo(t, Vector3(0, 0.29, 0.03), Vector3(1.02, 0.03, 0.03), FERRO, 0.35, 0.8)


## Tubi: pluviali sulle facciate del cortile, rame e bianco lungo i corridoi, canalina sopra le finestre.
func _tubi() -> void:
	for lato in 2:
		var g := func(p: Vector3) -> Vector3: return p if lato == 0 else Vector3(24.0 - p.x, p.y, 16.0 - p.z)
		for x: float in [14.02, 14.98]:   # fra le finestre e fuori dalla facciata: a 3.96 stavano dentro il muro
			var tubo: Vector3 = g.call(Vector3(x, 1.74, 4.05))
			_m.impianti.append({tipo="tubo", box=AABB(tubo-Vector3(0.065,0.53,0.065),Vector3(0.13,1.06,0.13)), verso=Vector3.BACK if lato==0 else Vector3.FORWARD})
			_scatola(tubo, Vector3(0.07, 1.06, 0.07), 0, FERRO.darkened(0.2), 0.55, 0.5, 0.9); for y in [1.42, 1.98]: _scatola(g.call(Vector3(x, y, 4.055)), Vector3(0.12, 0.03, 0.09), 0, SCURO, 0.6, 0.5, 0.6)
			_scatola(g.call(Vector3(x, 1.235, 4.01)), Vector3(0.075, 0.07, 0.15), 0, FERRO.darkened(0.2), 0.55, 0.5, 0.9)
		_scatola(g.call(Vector3(9.5, 2.13, 3.94)), Vector3(2.7, 0.028, 0.03), 0, SCURO, 0.7, 0.2, 0.5); _scatola(g.call(Vector3(14.4, 2.13, 3.94)), Vector3(2.7, 0.028, 0.03), 0, SCURO, 0.7, 0.2, 0.5)
		for z in [[6.0, 8.0], [9.0, 11.0]]: for k in 2: _scatola(g.call(Vector3(5.095, MuraturaOspedale.G + 0.20 + k * 0.055, (z[0] + z[1]) / 2)), Vector3(0.036, 0.036, z[1] - z[0] - 0.1), 0, [TUBO, BIANCO][k], 0.5, 0.5, 0.8)
		for z in [6.4, 7.6, 9.4, 10.6]: _scatola(g.call(Vector3(5.085, MuraturaOspedale.G + 0.23, z)), Vector3(0.05, 0.13, 0.02), 0, SCURO, 0.6, 0.5)


## I quattro fari da campo: [lampada, dove battono a terra].
static func fari() -> Array:
	var out := []
	for lato in 2:
		var o := Vector3(FARO.x, MuraturaOspedale.G, FARO.z) if lato == 0 else Vector3(24.0 - FARO.x, MuraturaOspedale.G, 16.0 - FARO.z)
		for k in 2: var v := Vector3(-0.86, -0.42, 0.28 + 0.3 * k).normalized() * (Vector3.ONE if lato == 0 else Vector3(-1, 1, -1)); var da := o + Vector3(-0.13 + 0.26 * k, 1.20, 0) + v * 0.06; out.append([da, da + v * (1.16 / -v.y)])
	return out


## Neon appesi e treppiedi da campo in cortile.
func _lampade() -> void:
	var y := MuraturaOspedale.G + 1.72
	for lato in 2:
		var g := func(x: float, h: float, z: float) -> Vector3: return Vector3(x, h, z) if lato == 0 else Vector3(24.0 - x, h, 16.0 - z)
		for p in [[2.0, 2.7, 90], [6.0, 9.6, 90], [20.0, 2.7, 90], [22.0, 2.7, 90]]: _neon(g.call(p[0], y, p[1]), 1.15, p[2])
		var ce: Vector3 = g.call(6.0, y, 6.7); _scatola(ce, Vector3(0.12, 0.040, 1.15), 0, FERRO, 0.48, 0.5, 0.7); for s in [-0.45, 0.45]: _scatola(ce + Vector3(0, 0.2, s), Vector3(0.02, 0.40, 0.02), 0, FERRO, 0.4, 0.7, 0.3)   # il tubo di questo lo fa AmbienteOspedale: cede
		# uno pende da un gancio solo
		var c: Vector3 = g.call(4.1, y - 0.24, 2.7); var b := Basis(Vector3.RIGHT, 0.42 if lato == 0 else -0.42); _blocco(Transform3D(b, c), Vector3(0.12, 0.040, 1.15), FERRO, 0.48, 0.5, 0.8); _blocco(Transform3D(b, c + b.y * 0.026), Vector3(0.06, 0.026, 1.05), Color(0.38, 0.41, 0.38), 0.4, 0.0, 0.3); _asta(c + b.z * (-0.44 if lato == 0 else 0.44), c + b.z * (-0.44 if lato == 0 else 0.44) + Vector3(0, 0.62, 0), 0.02, FERRO)
		# il treppiede: tre gambe, asta, due fari
		var o: Vector3 = g.call(FARO.x, 0, FARO.z); o.y = _alto(Vector2(o.x, o.z)); var giallo := Color(0.62, 0.42, 0.07)
		for k in 3: var u := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 3 + 0.4); _asta(o + u * 0.21, o + Vector3(0, 0.46, 0), 0.022, giallo, 0.6, 0.3)
		_asta(o + Vector3(0, 0.30, 0), o + Vector3(0, 1.12, 0), 0.026, FERRO); _asta(o + Vector3(-0.17, 1.12, 0), o + Vector3(0.17, 1.12, 0), 0.022, FERRO)
		for k in 2:
			var verso := Vector3(-0.86, -0.42, 0.28 + 0.3 * k).normalized() if lato == 0 else Vector3(0.86, -0.42, -0.28 - 0.3 * k).normalized(); var testa := Transform3D(Basis.looking_at(verso), o + Vector3(-0.13 + 0.26 * k, 1.20, 0)); _blocco(testa, Vector3(0.19, 0.14, 0.09), giallo, 0.55, 0.2, 0.8); _blocco(testa.translated_local(Vector3(0, 0, -0.05)), Vector3(0.16, 0.11, 0.012), Color(1.0, 0.86, 0.60), 0.3, 0.0, 0.0, 5)


## Calcinacci ai piedi dei muri, mattoni sotto quelli crollati.
func _macerie() -> void:
	for w in _m.walls:
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; var vert := a.y == b.y; var dentro_a := _m.board.in_bounds(a); var dentro_b := _m.board.in_bounds(b); var n := Vector3(b.x - a.x, 0, b.y - a.y); var l := n.cross(Vector3.UP); var c := Vector3((a.x + b.x) / 2.0 + 0.5, 0, (a.y + b.y) / 2.0 + 0.5); var fuori := not (dentro_a and dentro_b)
		var crollo := _m.muratura._cima(vert, maxi(a.x, b.x) if vert else maxi(a.y, b.y), c.z if vert else c.x) if fuori else 1.0; var lato := (1.0 if dentro_b else -1.0) if fuori else (1.0 if _caso.randf() < 0.5 else -1.0)
		var quanti := _caso.randi_range(5, 9) if crollo < 0.75 else (_caso.randi_range(2, 4) if _caso.randf() < 0.55 else 0)
		for i in quanti:
			var g := _caso.randf_range(0.05, 0.105) if crollo < 0.75 else _caso.randf_range(0.025, 0.075); var p := c + n * lato * _caso.randf_range(0.11, 0.42 if crollo < 0.75 else 0.26) + l * _caso.randf_range(-0.48, 0.48); if not _m.board.in_bounds(Vector2i(floori(p.x), floori(p.z))): continue
			p.y = _alto(Vector2(p.x, p.z)) + g * 0.28; _blocco(Transform3D(Basis.from_euler(Vector3(_caso.randf_range(-0.3, 0.3), _caso.randf() * TAU, _caso.randf_range(-0.3, 0.3))), p), Vector3(g * 1.6, g * 0.62, g * 0.85), MATTONE.darkened(_caso.randf_range(0, 0.25)) if crollo < 0.75 and i % 3 else CALCE.darkened(_caso.randf_range(0, 0.35)), 0.95, 0.0, 0.6)


## Roba piccola a terra: flaconi, scatole di farmaci, ferri, catini, stampelle.
func _avanzi() -> void:
	var tinte := [Color(0.62, 0.63, 0.58), Color(0.13, 0.38, 0.24), Color(0.14, 0.28, 0.46), Color(0.30, 0.17, 0.07), Color(0.55, 0.14, 0.10)]
	for g in [[Rect2(18, 11, 6, 5), 40], [Rect2(0, 0, 6, 5), 11], [Rect2(0, 11, 6, 5), 11], [Rect2(18, 0, 6, 5), 11], [Rect2(8, 0, 8, 3), 9], [Rect2(8, 13, 8, 3), 9], [Rect2(8, 6, 3, 2), 5], [Rect2(11, 9, 4, 1), 6], [Rect2(19, 5, 5, 6), 8]]:
		for i in g[1]:
			var p := Vector2(_caso.randf_range(g[0].position.x + 0.2, g[0].end.x - 0.2), _caso.randf_range(g[0].position.y + 0.2, g[0].end.y - 0.2)); if _m.board.is_crate(Vector2i(p)): continue
			var s := _caso.randf_range(0.8, 1.2); _scatola(Vector3(p.x, _alto(p) + 0.024 * s, p.y), Vector3(0.09, 0.045, 0.055) * s if i % 3 else Vector3(0.038, 0.038, 0.11) * s, _caso.randf_range(0, 180), tinte[_caso.randi() % 5], 0.7 if i % 3 else 0.35, 0.0, 0.5)
	for q in [Vector2(9.2, 2.3), Vector2(13.4, 1.95), Vector2(14.7, 13.4), Vector2(10.3, 13.9)]: for i in 4: var p: Vector2 = q + Vector2(_caso.randfn(0, 0.22), _caso.randfn(0, 0.22)); _scatola(Vector3(p.x, _alto(p) + 0.008, p.y), Vector3(0.012, 0.010, 0.13), _caso.randf_range(0, 180), FERRO, 0.4, 0.8, 0.2)
	for q in [[Vector3(6, 0, 0.35), Vector3.LEFT], [Vector3(24, 0, 5.95), Vector3.LEFT], [Vector3(2.1, 0, 11), Vector3.BACK]]:   # stampelle appoggiate
		var t := _posto(q[0], q[1]); var a := t * Vector3(-0.05, 0.0, 0.20); var b := t * Vector3(0.05, 0.74, 0.03); _asta(a, b, 0.020, FERRO, 0.35, 0.8); _asta(b - t.basis.x * 0.07, b + t.basis.x * 0.07, 0.030, SCURO, 0.9, 0.0); var h := a.lerp(b, 0.66); _asta(h - t.basis.x * 0.05, h + t.basis.x * 0.05, 0.026, SCURO, 0.9, 0.0)
	for q in [Vector2(1.72, 0.30), Vector2(20.0, 0.30), Vector2(7.2, 10.8)]: var y := _alto(q); _scatola(Vector3(q.x, y + 0.11, q.y), Vector3(0.19, 0.22, 0.19), 12, SCURO, 0.6, 0.4, 0.8); _scatola(Vector3(q.x, y + 0.225, q.y), Vector3(0.14, 0.03, 0.14), 50, Color(0.68, 0.66, 0.60), 0.95, 0.0, 0.4)   # cestini

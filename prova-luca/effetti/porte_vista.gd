class_name PorteVista
extends Node3D
## Le porte (Porte) sul tavolo: anta di legno, con l'oblo o col vetro, maniglia, lucchetto se e a chiave. Si aprono girando sul cardine, sfondate finiscono per terra.
## Solo immagini: com'e una porta lo sanno le regole. `prepara` le crea, `mostra` le mette in pari, `apri` le muove quando si vede chi le apre.
## Gli stipiti li mette la mappa (Mappa.doors).

const LARGA := 0.85
const ALTA := 1.02             # appena sopra il muro tagliato: dall'alto si capisce che c'e
const SPESSA := 0.05
const APRE := 0.75             # secondi
const CADE := 0.38
const GIRO := 97.0             # gradi
const LEGNI := [Color(0.47, 0.31, 0.19), Color(0.40, 0.24, 0.15), Color(0.55, 0.40, 0.26)]
const VERNICI := {"Ospedale": Color(0.50, 0.63, 0.61), "Uffici": Color(0.42, 0.47, 0.50)}
const VERNICE := Color(0.40, 0.50, 0.55)
const STANZE := [VERNICE, Color(0.34, 0.45, 0.56), Color(0.44, 0.49, 0.38), Color(0.66, 0.70, 0.72)]   # nel Supermercato zombie ogni stanza la sua (Porte.STANZE)
const ACCIAIO := Color(0.70, 0.71, 0.72)
const OTTONE := Color(0.80, 0.62, 0.27)

class Porta:
	var nodo: Node3D
	var cardine := Node3D.new()
	var vetro: MeshInstance3D
	var saltato_be031:=false
	var lustro: ShaderMaterial
	var chiave: Node3D
	var stato := -1
	var verso := 1.0               # da che parte si apre: 1 verso la seconda casella del bordo
	var tw: Tween

var ferme := false                 # c'e un'apertura da far vedere: non mettere in pari prima
var _di: Dictionary[Vector3i, Porta] = {}
var _st: SurfaceTool


func prepara(m: Mappa, t: TavolaCarte) -> void:
	m.set_meta("porte_be031",self)
	for k in t.porte:
		var p := t.porte[k]; var o := Porta.new(); _di[k] = o; var a: Vector2i = p.a; var b: Vector2i = p.b; var caso := absi(hash(k))
		o.nodo = Node3D.new(); add_child(o.nodo); var z := (Mappa.at(b) - Mappa.at(a)).normalized(); o.nodo.transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), (Mappa.at(a) + Mappa.at(b)) / 2)
		o.nodo.add_child(o.cardine); o.cardine.position.x = -LARGA / 2; o.verso = 1.0 if caso % 2 == 0 else -1.0
		var suo: Color = VERNICI.get(m.nome, VERNICE); var st := maxi(Porte.stanza(a), Porte.stanza(b)) if m is MappaSupermercatoZombie else -1
		if st >= 0: suo = STANZE[st]
		if m is MappaSupermercatoZombie: o.verso = 1.0 if Porte.stanza(b) >= 0 else (-1.0 if Porte.stanza(a) >= 0 else o.verso)   # le stanze si aprono verso dentro
		var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/porta.gdshader"); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); mat.set_shader_parameter("seme", float(caso % 97) / 97.0)
		var anta := MeshInstance3D.new(); anta.mesh = _anta(p.tipo, LEGNI[caso % LEGNI.size()], suo); anta.material_override = mat; anta.position.x = LARGA / 2; o.cardine.add_child(anta)
		if Porte.trasparente(p.tipo):
			o.lustro = ShaderMaterial.new(); o.lustro.shader = preload("res://effetti/vetro_zombie.gdshader"); o.lustro.set_shader_parameter("fog_map", m.fog_tex); o.lustro.set_shader_parameter("map_size", Vector2(m.dimensione))
			o.vetro = MeshInstance3D.new(); o.vetro.mesh = _vetro(p.tipo); o.vetro.material_override = o.lustro; o.vetro.position = Vector3(LARGA / 2, OCCHIO, 0); o.vetro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.cardine.add_child(o.vetro)
		o.chiave = MeshInstance3D.new(); (o.chiave as MeshInstance3D).mesh = _lucchetto(); (o.chiave as MeshInstance3D).material_override = mat; o.nodo.add_child(o.chiave)


# --- le forme

const OCCHIO := 0.74               # a che altezza sta il centro del vetro
const RAGGIO := 0.165              # oblo
const QUADRO := Vector2(0.40, 0.34)
const LEGNO := 0.0
const LAMIERA := 0.5
const FERRO := 1.0


func _pezzo(da: Vector3, a: Vector3, c: Color, cosa: float, traverso := false) -> void:
	_st.set_color(Color(c, cosa)); _st.set_uv(Vector2(1.0 if traverso else 0.0, 0)); var m := (da + a) / 2; var h := (a - da) / 2
	for asse in 3: for s in [-1.0, 1.0]:
		var n := Vector3.ZERO; n[asse] = s; var u := Vector3.ZERO; u[(asse + 1) % 3] = 1.0; var v := n.cross(u); _st.set_normal(n)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]: _st.add_vertex(m + (n + u * q.x + v * q.y) * h)


## Due facce piatte, davanti e dietro, col taglio in mezzo: per l'oblo.
func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	_st.set_normal(n)
	for p: Vector3 in ([a, b, c] if (b - a).cross(c - a).dot(n) < 0 else [a, c, b]): _st.add_vertex(p)


func _anello(r0: float, r1: float, prof: float, c: Color, cosa: float) -> void:
	_st.set_color(Color(c, cosa)); _st.set_uv(Vector2.ZERO); const N := 28; var o := Vector3(0, OCCHIO, 0)
	for i in N:
		var a := TAU * i / N; var b := TAU * (i + 1) / N; var d := Vector3(cos(a), sin(a), 0); var e := Vector3(cos(b), sin(b), 0)
		for s in [-1.0, 1.0]:
			var z := Vector3(0, 0, prof * s); _tri(o + d * r0 + z, o + d * r1 + z, o + e * r1 + z, Vector3(0, 0, s)); _tri(o + d * r0 + z, o + e * r1 + z, o + e * r0 + z, Vector3(0, 0, s))
		for r: Array in [[r0, -1.0], [r1, 1.0]]:
			var z := Vector3(0, 0, prof); var n: Vector3 = (d + e).normalized() * r[1]; _tri(o + d * r[0] - z, o + e * r[0] - z, o + e * r[0] + z, n); _tri(o + d * r[0] - z, o + e * r[0] + z, o + d * r[0] + z, n)


func _anta(tipo: int, legno: Color, vernice: Color) -> ArrayMesh:
	_st = SurfaceTool.new(); _st.begin(Mesh.PRIMITIVE_TRIANGLES); var l := LARGA / 2; var s := SPESSA / 2; var f := s * 0.45; var chiaro := legno.lightened(0.10); const T := 0.02   # non tocca terra
	if tipo == Porte.Tipo.OBLO:   # lamiera liscia col buco tondo, paracolpi e piastra
		var q := 0.27; var c := vernice
		_pezzo(Vector3(-l, T, -s), Vector3(l, OCCHIO - q, s), c, LAMIERA); _pezzo(Vector3(-l, OCCHIO - q, -s), Vector3(-q, ALTA, s), c, LAMIERA); _pezzo(Vector3(q, OCCHIO - q, -s), Vector3(l, ALTA, s), c, LAMIERA); _pezzo(Vector3(-q, OCCHIO + q, -s), Vector3(q, ALTA, s), c, LAMIERA)
		_st.set_color(Color(c, LAMIERA)); _st.set_uv(Vector2.ZERO); const N := 32
		for i in N:
			var a := TAU * i / N + PI / 4; var b := TAU * (i + 1) / N + PI / 4; var o := Vector3(0, OCCHIO, 0); var d := Vector3(cos(a), sin(a), 0); var e := Vector3(cos(b), sin(b), 0); var dq := d * q / maxf(absf(d.x), absf(d.y)); var eq := e * q / maxf(absf(e.x), absf(e.y))
			for k in [-1.0, 1.0]: var z := Vector3(0, 0, s * k); _tri(o + d * RAGGIO + z, o + dq + z, o + eq + z, Vector3(0, 0, k)); _tri(o + d * RAGGIO + z, o + eq + z, o + e * RAGGIO + z, Vector3(0, 0, k))
		_anello(RAGGIO - 0.012, RAGGIO + 0.032, s + 0.014, ACCIAIO, FERRO)
		for k in [-1.0, 1.0]: _lastra(Vector3(-l + 0.03, 0.05, s * k), Vector3(l - 0.03, 0.25, (s + 0.006) * k), ACCIAIO.darkened(0.12), FERRO)
	else:
		var m := 0.115; var g := legno.darkened(0.16)
		_pezzo(Vector3(-l, T, -s), Vector3(-l + m, ALTA, s), legno, LEGNO); _pezzo(Vector3(l - m, T, -s), Vector3(l, ALTA, s), legno, LEGNO)
		_pezzo(Vector3(-l + m, T, -s), Vector3(l - m, 0.15, s), legno, LEGNO, true); _pezzo(Vector3(-l + m, ALTA - 0.10, -s), Vector3(l - m, ALTA, s), legno, LEGNO, true)
		if tipo == Porte.Tipo.VETRO:   # quadratino di vetro in alto, specchiatura sotto
			var x := QUADRO.x / 2; var y0 := OCCHIO - QUADRO.y / 2; var y1 := OCCHIO + QUADRO.y / 2
			_pezzo(Vector3(-l + m, y0 - 0.10, -s), Vector3(l - m, y0, s), legno, LEGNO, true)
			for k in [-1.0, 1.0]: _pezzo(Vector3(minf(x * k, (l - m) * k), y0, -s), Vector3(maxf(x * k, (l - m) * k), y1, s), legno, LEGNO)
			for k in [-1.0, 1.0]: _pezzo(Vector3(x * k - 0.014, y0, -s - 0.010), Vector3(x * k + 0.014, y1, s + 0.010), chiaro, LEGNO)
			for y in [y0, y1]: _pezzo(Vector3(-x - 0.014, y - 0.014, -s - 0.010), Vector3(x + 0.014, y + 0.014, s + 0.010), chiaro, LEGNO, true)
			_specchiatura(Vector2(-l + m, 0.15), Vector2(l - m, y0 - 0.10), f, g, chiaro)
		else:
			_pezzo(Vector3(-l + m, 0.50, -s), Vector3(l - m, 0.62, s), legno, LEGNO, true); _pezzo(Vector3(-0.045, 0.15, -s), Vector3(0.045, ALTA - 0.10, s), legno, LEGNO)
			for k in [-1.0, 1.0]: for y: Vector2 in [Vector2(0.15, 0.50), Vector2(0.62, ALTA - 0.10)]: _specchiatura(Vector2(minf(0.045 * k, (l - m) * k), y.x), Vector2(maxf(0.045 * k, (l - m) * k), y.y), f, g, chiaro)
	var mt := OTTONE if tipo != Porte.Tipo.OBLO else ACCIAIO   # maniglia, da tutte e due le parti
	for k in [-1.0, 1.0]:
		_lastra(Vector3(l - 0.088, 0.42, s * k), Vector3(l - 0.032, 0.60, (s + 0.008) * k), mt, FERRO); _lastra(Vector3(l - 0.072, 0.515, s * k), Vector3(l - 0.048, 0.540, (s + 0.050) * k), mt, FERRO); _lastra(Vector3(l - 0.185, 0.512, (s + 0.038) * k), Vector3(l - 0.046, 0.543, (s + 0.060) * k), mt, FERRO)
	for y in [0.16, 0.52, 0.88]: _pezzo(Vector3(-l - 0.012, y - 0.045, -s - 0.012), Vector3(-l + 0.012, y + 0.045, s + 0.012), ACCIAIO.darkened(0.3), FERRO)
	return _st.commit()


func _lastra(da: Vector3, a: Vector3, c: Color, cosa: float) -> void: _pezzo(da.min(a), da.max(a), c, cosa)


func _specchiatura(da: Vector2, a: Vector2, f: float, fondo: Color, su: Color) -> void:
	_pezzo(Vector3(da.x, da.y, -f), Vector3(a.x, a.y, f), fondo, LEGNO); var o := Vector2(0.035, 0.035); _pezzo(Vector3(da.x + o.x, da.y + o.y, -f - 0.008), Vector3(a.x - o.x, a.y - o.y, f + 0.008), su, LEGNO)


## La spranga di ferro col lucchetto, a cavallo dello stipite: si vede da tutte e due le parti che e a chiave.
func _lucchetto() -> ArrayMesh:
	_st = SurfaceTool.new(); _st.begin(Mesh.PRIMITIVE_TRIANGLES); var l := LARGA / 2; var s := SPESSA / 2; var nero := Color(0.30, 0.31, 0.33)
	for k in [-1.0, 1.0]:
		_lastra(Vector3(l - 0.30, 0.665, s * k), Vector3(l + 0.10, 0.735, (s + 0.022) * k), nero, FERRO)
		for x in [l - 0.27, l + 0.07]: _lastra(Vector3(x - 0.012, 0.688, s * k), Vector3(x + 0.012, 0.712, (s + 0.034) * k), ACCIAIO, FERRO)
		for x in [l - 0.115, l - 0.045]: _lastra(Vector3(x - 0.009, 0.60, (s + 0.030) * k), Vector3(x + 0.009, 0.72, (s + 0.048) * k), ACCIAIO, FERRO)
		_lastra(Vector3(l - 0.124, 0.705, (s + 0.030) * k), Vector3(l - 0.036, 0.725, (s + 0.048) * k), ACCIAIO, FERRO); _lastra(Vector3(l - 0.145, 0.50, (s + 0.014) * k), Vector3(l - 0.015, 0.625, (s + 0.064) * k), OTTONE, FERRO)
	return _st.commit()


func _vetro(tipo: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_normal(Vector3.BACK)
	if tipo == Porte.Tipo.VETRO:
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]: st.set_uv(Vector2(q.x + 1, 1 - q.y) / 2); st.add_vertex(Vector3(q.x * QUADRO.x / 2, q.y * QUADRO.y / 2, 0))
	else:
		for i in 28: for q: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * (i + 1) / 28), Vector2.from_angle(TAU * i / 28)]: st.set_uv(Vector2(q.x + 1, 1 - q.y) / 2); st.add_vertex(Vector3(q.x, q.y, 0) * RAGGIO)
	return st.commit()


# --- cosa succede

func quante() -> int: return _di.size()
func stato(k: Vector3i) -> int: return _di[k].stato if _di.has(k) else -1
func centro(k: Vector3i) -> Vector3: return _di[k].nodo.position + Vector3(0, 0.6, 0)


## note: bordo -> stato che la squadra conosce. Quelle cambiate si muovono, o sono gia al loro posto se `subito`.
func mostra(note: Dictionary, subito := false) -> void:
	if ferme and not subito: return
	for k: Vector3i in _di: if note.has(k) and note[k] != _di[k].stato: _metti(_di[k], note[k], subito)


## da: dove sta chi la apre. L'anta va dall'altra parte.
func apri(k: Vector3i, s: int, da: Vector3) -> void:
	if not _di.has(k): return
	var o := _di[k]
	if o.stato != Porte.Stato.APERTA: o.verso = -1.0 if o.nodo.to_local(da).z > 0 else 1.0   # una gia aperta cade di la da dove sta
	if o.stato != s: _metti(o, s, false)


func _metti(o: Porta, s: int, subito: bool) -> void:
	var aperta := o.stato == Porte.Stato.APERTA; o.stato = s; o.chiave.visible = s == Porte.Stato.CHIAVE
	if o.vetro != null: o.vetro.visible = s != Porte.Stato.GIU and not o.saltato_be031
	if o.tw != null: o.tw.kill()
	var gira := Vector3.ZERO; var su := 0.0
	match s:
		Porte.Stato.APERTA: gira.y = -o.verso * deg_to_rad(GIRO)
		Porte.Stato.GIU: gira.x = o.verso * deg_to_rad(88.5); su = 0.04
	if subito: o.cardine.rotation = gira; o.cardine.position.y = su; return
	if aperta and s == Porte.Stato.GIU: o.cardine.rotation.y = 0.0
	o.tw = create_tween().set_parallel()
	if s == Porte.Stato.GIU: o.tw.tween_property(o.cardine, "rotation", gira, CADE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); o.tw.tween_property(o.cardine, "position:y", su, CADE)
	else: o.tw.tween_property(o.cardine, "rotation", gira, APRE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Un colpo passa dal vetro: la prima volta s'incrina, poi non c'e piu.
func colpo(da: Vector3, a: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []; var p := Vector2(da.x, da.z); var q := Vector2(a.x, a.z)
	for k in _di:
		var o := _di[k]
		if o.vetro == null or not o.vetro.visible or not Porte.chiusa(o.stato): continue
		var c := Vector2(o.nodo.position.x, o.nodo.position.z); var l := Vector2(o.nodo.basis.x.x, o.nodo.basis.x.z) * 0.5
		if Geometry2D.segment_intersects_segment(p, q, c - l, c + l) == null: continue
		if o.lustro.get_shader_parameter("crepe") == 1.0: o.vetro.visible = false
		else: o.lustro.set_shader_parameter("crepe", 1.0)
		out.append(centro(k))
	return out


func chiuse_be031() -> Array:
	var chiuse:Array=[]
	for o in _di.values():
		if Porte.chiusa(o.stato) and o.nodo.is_visible_in_tree():chiuse.append(o)
	return chiuse

func ripristina_be031() -> void:
	for o in _di.values():
		if o.vetro==null or not o.vetro.has_meta("prima_be031"):continue
		o.lustro.set_shader_parameter("crepe",o.vetro.get_meta("prima_be031"))
		o.vetro.remove_meta("prima_be031")
		o.saltato_be031=false
		o.vetro.visible=o.stato!=Porte.Stato.GIU

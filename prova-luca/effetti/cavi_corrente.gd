class_name CaviCorrente
extends Node3D
## I cavi della corrente fra generatore, ripetitori e difese: solo vista, il conto sta in carte/rete_corrente.gd.
## Generatore e difese hanno un paletto nell'angolo della casella, col cavo che scende. Cavo teso con la sua pancia, una scintilla azzurra che corre verso chi riceve, spia verde se c'e corrente e rossa se manca.

const ATTACCO := {"generatore": Vector3(0.40, 1.42, -0.40), "ripetitore": Vector3(0.0, 1.43, 0.0), "utenza": Vector3(0.40, 1.42, 0.40)}   # dove si aggancia: in alto, cosi passa sopra i muri
const SPIA := Vector3(0.0, 1.60, 0.0)
const PEZZI := 14
const GROSSO := 0.022
const VERDE := Color(0.05, 0.95, 0.16)
const ROSSO := Color(1.0, 0.07, 0.03)
const AZZURRO := Color(0.10, 0.62, 1.0)

var cavi := {}                 # casella che riceve -> {da, nodo, punti, luce}
var spie := {}                 # ripetitore o utenza -> spia
var _mostrata := []            # l'ultima rete disegnata: se non cambia, non si rifa
var _gomma := StandardMaterial3D.new()
var _verde := Pedina.glow(VERDE, 1.0)
var _rosso := Pedina.glow(ROSSO, 1.0)
var _corre := Pedina.glow(AZZURRO, 1.0)
var _legno := StandardMaterial3D.new()
var _paletto: ArrayMesh
var _fonte: MeshInstance3D       # il paletto del generatore
var _sfera := SphereMesh.new()
var _anello: MeshInstance3D
var _bozza: Node3D             # il cavo di prova mentre si sceglie la casella
var _t := 0.0


func _init() -> void:
	_gomma.albedo_color = Color(0.035, 0.035, 0.04); _gomma.roughness = 0.55
	_legno.albedo_color = Color(0.30, 0.21, 0.13); _legno.roughness = 0.9; _paletto = _palo()
	_sfera.radius = 0.5; _sfera.height = 1.0; _sfera.radial_segments = 10; _sfera.rings = 6


## rete: quella di ReteCorrente.rete. ripetitori e utenze: tutti, anche quelli senza corrente, che prendono la spia rossa.
func mostra(rete: Dictionary, generatore: Vector2i, ripetitori: Array, utenze: Array) -> void:
	var ora := [rete.duplicate(), ripetitori.duplicate(), utenze.duplicate()]
	if ora == _mostrata: return
	_mostrata = ora
	for c: Vector2i in cavi.keys():
		if not rete.has(c) or rete[c] != cavi[c].da: cavi[c].nodo.queue_free(); cavi.erase(c)
	for c: Vector2i in rete:
		if cavi.has(c): continue
		var da: Vector2i = rete[c]
		var p := _curva(_punto(da, "generatore" if da == generatore else "ripetitore"), _punto(c, "ripetitore" if c in ripetitori else "utenza"))
		var n := _cavo(p, _gomma); add_child(n)
		var l := MeshInstance3D.new(); l.mesh = _sfera; l.material_override = _corre; l.scale = Vector3.ONE * 0.075; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(l); l.position = p[0]
		cavi[c] = {da = da, nodo = n, punti = p, luce = l}
	if _fonte == null: _fonte = MeshInstance3D.new(); _fonte.mesh = _paletto; add_child(_fonte)
	_fonte.visible = not rete.is_empty(); _fonte.position = Mappa.at(generatore) + ATTACCO.generatore
	for c: Vector2i in spie.keys():
		if c not in ripetitori and c not in utenze: spie[c].queue_free(); spie.erase(c)
	for c: Vector2i in ripetitori + utenze:
		if not spie.has(c):
			var s := MeshInstance3D.new(); s.mesh = _sfera; s.scale = Vector3.ONE * (0.11 if c in ripetitori else 0.09); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(s)
			s.position = Mappa.at(c) + (SPIA if c in ripetitori else ATTACCO.utenza + Vector3(0, 0.09, 0)); spie[c] = s
			if c not in ripetitori: var p := MeshInstance3D.new(); p.mesh = _paletto; s.add_child(p); p.scale = Vector3.ONE / s.scale.x; p.position = Vector3(0, -0.09, 0) / s.scale.x
		spie[c].material_override = _verde if rete.has(c) else _rosso


## Mentre si sceglie dove metterla: il cavo che prenderebbe, verde. Rosso e senza cavo se li la corrente non arriva.
## portata: si disegna anche fin dove arriverebbe il suo cavo (per i ripetitori).
func prova(c: Vector2i, da: Vector2i, generatore: Vector2i, portata: bool) -> void:
	togli_prova(); _bozza = Node3D.new(); add_child(_bozza)
	var arriva := da != c; var m: StandardMaterial3D = (_verde if arriva else _rosso).duplicate(); m.no_depth_test = true
	if arriva: _bozza.add_child(_cavo(_curva(_punto(da, "generatore" if da == generatore else "ripetitore"), _punto(c, "ripetitore" if portata else "utenza")), m))
	if not portata: return
	var t := TorusMesh.new(); t.inner_radius = ReteCorrente.PORTATA - 0.05; t.outer_radius = ReteCorrente.PORTATA + 0.05; t.rings = 72; t.ring_segments = 4
	_anello = MeshInstance3D.new(); _anello.mesh = t; _anello.material_override = m; _anello.scale.y = 0.3; _anello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bozza.add_child(_anello); _anello.position = Mappa.at(c) + Vector3(0, 0.08, 0)


func togli_prova() -> void:
	if _bozza != null: _bozza.queue_free(); _bozza = null


func pulisci() -> void:
	togli_prova(); _mostrata = []
	for c in cavi: cavi[c].nodo.queue_free()
	for c in spie: spie[c].queue_free()
	if _fonte != null: _fonte.queue_free(); _fonte = null
	cavi.clear(); spie.clear()


func _punto(c: Vector2i, cosa: String) -> Vector3: return Mappa.at(c) + ATTACCO[cosa]


func _curva(a: Vector3, z: Vector3) -> PackedVector3Array:
	var p := PackedVector3Array(); var pancia := 0.028 * a.distance_to(z)
	for i in PEZZI + 1: var t := float(i) / PEZZI; p.append(a.lerp(z, t) - Vector3(0, pancia * 4.0 * t * (1.0 - t), 0))
	return p


## Il paletto di legno, dalla cima in giu, col cavo che scende: due superfici, la stessa mesh per tutti.
func _palo() -> ArrayMesh:
	var out := ArrayMesh.new(); var alto: float = ATTACCO.utenza.y
	for q in [[0.030, Vector3(0, -alto / 2 + 0.03, 0), alto + 0.06, _legno], [0.012, Vector3(0.036, -alto / 2, 0.0), alto, _gomma]]:
		var c := CylinderMesh.new(); c.top_radius = q[0]; c.bottom_radius = q[0] * 1.15; c.height = q[2]; c.radial_segments = 6; c.rings = 0
		var st := SurfaceTool.new(); st.append_from(c, 0, Transform3D(Basis.IDENTITY, q[1])); st.commit(out); out.surface_set_material(out.get_surface_count() - 1, q[3])
	return out


## Un tubo a cinque lati lungo i punti: una mesh sola a cavo.
func _cavo(p: PackedVector3Array, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var v := p[-1] - p[0]
	var lato := Vector3(v.z, 0, -v.x).normalized() if Vector2(v.x, v.z).length() > 0.01 else Vector3.RIGHT
	for i in p.size():
		var dir := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized(); var su := dir.cross(lato).normalized()
		for k in 5: var n := lato * cos(k * TAU / 5.0) + su * sin(k * TAU / 5.0); st.set_normal(n); st.add_vertex(p[i] + n * GROSSO)
	for i in p.size() - 1:
		for k in 5:
			var a := i * 5 + k; var b := i * 5 + (k + 1) % 5
			for x: int in [a, b, a + 5, b, b + 5, a + 5]: st.add_index(x)
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return o


func _process(dt: float) -> void:
	_t += dt
	for c: Vector2i in cavi:
		var q: Dictionary = cavi[c]; var p: PackedVector3Array = q.punti
		var f := fposmod(_t * 0.55 + (c.x * 7 + c.y * 3) * 0.13, 1.0) * (p.size() - 1); var i := mini(int(f), p.size() - 2)
		(q.luce as Node3D).position = p[i].lerp(p[i + 1], f - i)
	var acceso := fmod(_t, 0.9) < 0.55   # la spia rossa lampeggia: salta all'occhio
	for c in spie: spie[c].transparency = 0.0 if acceso or spie[c].material_override != _rosso else 0.85

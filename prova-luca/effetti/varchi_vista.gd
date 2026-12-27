class_name VarchiVista
extends Node3D
## I varchi aperti dalla C4 (BattagliaVarchi) e le cariche attaccate ai muri. Solo immagini: dove si passa lo sanno le regole.
## Il muro non si sostituisce, si taglia: in ogni maglia della mappa spariscono i pezzi di triangolo che stanno dentro al varco, con lo stesso materiale di prima. Vale per tutte le mappe, senza sapere come sono fatte.
## A partita nuova `pulisci` rimette tutto com'era.

const LARGO := 0.84            # quanto muro se ne va: ai lati restano i mattoni rotti
const SPESSO := 0.46           # comprende quello che sta appeso alla parete
const PIEGA := 0.03            # da terra: il pavimento non si tocca
const FILE := 8                # file di mattoni ai bordi
const MATTONI := [Color(0.42, 0.40, 0.38), Color(0.36, 0.34, 0.32), Color(0.47, 0.44, 0.40), Color(0.44, 0.27, 0.20), Color(0.52, 0.50, 0.47)]
const PANETTO := Color(0.80, 0.74, 0.55)
const NASTRO := Color(0.10, 0.11, 0.12)
const FERMO := ["FinestreVista", "PorteVista", "Danni", "Sangue", "Rottami"]   # si muovono da se: non sono muro

var aperti := {}               # bordo -> il nodo coi mattoni rotti
var _mappa: Mappa
var _intere := {}              # MeshInstance3D -> la maglia di prima
var _spente: Array = []        # [MultiMesh, quale, posto di prima]
var _pezzi: Array[Node3D] = [] # quel che resta di chi stava in un MultiMesh: un altro varco accanto li taglia ancora
var _mat: ShaderMaterial


func prepara(m: Mappa) -> void: _mappa = m


## Partita nuova: tutti i muri in piedi.
func pulisci() -> void:
	for n in _intere: if is_instance_valid(n): n.mesh = _intere[n]
	for x in _spente: x[0].set_instance_transform(x[1], x[2])
	for n in _pezzi: n.queue_free()
	for n in aperti.values(): n.queue_free()
	_intere.clear(); _spente.clear(); _pezzi.clear(); aperti.clear()


# --- il taglio

## Lo spazio del varco fra due caselle, in coordinate di mondo.
static func volume(a: Vector2i, b: Vector2i) -> AABB:
	var pa := Mappa.at(a); var pb := Mappa.at(b); var c := (pa + pb) / 2; var giu := maxf(pa.y, pb.y) + PIEGA; var alto := minf(pa.y, pb.y) + Mappa.WALL_H + 0.35 - giu
	var g := Vector3(SPESSO, alto, LARGO) if a.y == b.y else Vector3(LARGO, alto, SPESSO); return AABB(Vector3(c.x - g.x / 2, giu, c.z - g.z / 2), g)


## Toglie il muro fra le due caselle. `k` e il bordo della tavola: chiamarla due volte non fa niente.
## fatti: da che parte (+1, -1 lungo il muro) il bordo rotto lo disegna gia Muratura: li il moncone e i mattoni non servono.
func apri(k: Vector3i, a: Vector2i, b: Vector2i, fatti := []) -> bool:
	if aperti.has(k) or _mappa == null: return false
	var v := volume(a, b); var prima := _pezzi.size(); _taglia_in(_mappa, v); for lato: float in fatti: _moncone(prima, a, b, v, lato)
	var m := _macerie(k, a, b, fatti); add_child(m); aperti[k] = m; return true


## Quel che resta del tratto aperto oltre il varco, da quella parte: va via, il muro accanto finisce gia rotto.
func _moncone(da: int, a: Vector2i, b: Vector2i, v: AABB, lato: float) -> void:
	var x := _posto(a, b).basis.x * lato; var q := AABB(v.position + x * LARGO / 2, v.size).grow(0.01)
	for i in range(da, _pezzi.size()):
		var n: MeshInstance3D = _pezzi[i]; if not v.has_point(Vector3(n.global_position.x, v.get_center().y, n.global_position.z)): continue
		var m := taglia(n.mesh, n.global_transform, q); if m != null: n.mesh = m


func _taglia_in(n: Node, v: AABB) -> void:
	for x in n.get_children():
		if x is Node3D and not x.visible: continue
		var s: Script = x.get_script()
		if s != null and s.get_global_name() in FERMO: continue
		if x is MultiMeshInstance3D: _taglia_tanti(x, v)
		elif x is MeshInstance3D and x.mesh != null and not x.mesh.resource_path.begins_with("res://mappe/modelli/") and (x.global_transform * x.mesh.get_aabb()).intersects(v):
			var m := taglia(x.mesh, x.global_transform, v)
			if m != null:
				if not _intere.has(x): _intere[x] = x.mesh
				x.mesh = m
		_taglia_in(x, v)


func _taglia_tanti(x: MultiMeshInstance3D, v: AABB) -> void:
	var mm := x.multimesh
	if mm == null or mm.mesh == null: return
	var forma := mm.mesh.get_aabb(); var quanti := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
	for i in quanti:
		var t := mm.get_instance_transform(i); var q := x.global_transform * t; var s := q * forma
		if s.size.length_squared() < 0.0001 or not s.intersects(v): continue
		if s.get_longest_axis_size() < 0.45:   # un sasso, un ciuffo: o c'e o non c'e
			if v.has_point(s.get_center()): _spegni(mm, i, t)
			continue
		var m := taglia(mm.mesh, q, v)
		if m == null: continue
		var n := MeshInstance3D.new(); n.mesh = m; n.material_override = x.material_override; n.cast_shadow = x.cast_shadow; x.get_parent().add_child(n); n.global_transform = q; _pezzi.append(n); _spegni(mm, i, t)


func _spegni(mm: MultiMesh, i: int, t: Transform3D) -> void: _spente.append([mm, i, t]); mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin))


## La maglia senza quello che sta nella scatola `v` (coordinate di mondo). null se non la tocca.
static func taglia(m: Mesh, t: Transform3D, v: AABB) -> ArrayMesh:
	var out := ArrayMesh.new(); var toccata := false
	for s in m.get_surface_count():
		if m is ArrayMesh and m.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: return null
		var a := m.surface_get_arrays(s); var r := _taglia_faccia(a, t, v)
		toccata = toccata or not r.is_empty()
		if not r.is_empty(): a = r
		if (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty() or a[Mesh.ARRAY_INDEX] != null and (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty(): continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); out.surface_set_material(out.get_surface_count() - 1, m.surface_get_material(s))
	return out if toccata else null


static func _taglia_faccia(a: Array, t: Transform3D, v: AABB) -> Array:
	var p: PackedVector3Array = t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array); var ix := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null: ix = a[Mesh.ARRAY_INDEX]
	else: ix = PackedInt32Array(range(p.size()))
	var giu := v.position; var su := v.end; var resta := PackedInt32Array(); var nuovi := []   # [i0, i1, i2, pesi] dei vertici nuovi
	var base := p.size(); var tolto := false
	for i in range(0, ix.size() - 2, 3):
		var i0 := ix[i]; var i1 := ix[i + 1]; var i2 := ix[i + 2]; var x := p[i0]; var y := p[i1]; var z := p[i2]
		if x.x <= giu.x and y.x <= giu.x and z.x <= giu.x or x.x >= su.x and y.x >= su.x and z.x >= su.x or x.z <= giu.z and y.z <= giu.z and z.z <= giu.z or x.z >= su.z and y.z >= su.z and z.z >= su.z or x.y <= giu.y and y.y <= giu.y and z.y <= giu.y or x.y >= su.y and y.y >= su.y and z.y >= su.y:
			resta.append(i0); resta.append(i1); resta.append(i2); continue
		# un piano alla volta: la parte di fuori si tiene, quella di dentro continua
		var dentro := [[x, Vector3(1, 0, 0)], [y, Vector3(0, 1, 0)], [z, Vector3(0, 0, 1)]]; var fuori := []
		for asse in 3:
			for verso: float in [-1.0, 1.0]:
				var limite: float = giu[asse] if verso < 0 else su[asse]; var si := []; var no := []
				for j in dentro.size():
					var q: Array = dentro[j]; var w: Array = dentro[(j + 1) % dentro.size()]; var dq: float = (q[0][asse] - limite) * verso; var dw: float = (w[0][asse] - limite) * verso
					if dq <= 0: si.append(q)
					if dq >= 0: no.append(q)
					if dq * dw < 0: var f := dq / (dq - dw); var e := [(q[0] as Vector3).lerp(w[0], f), (q[1] as Vector3).lerp(w[1], f)]; si.append(e); no.append(e)
				if no.size() >= 3: fuori.append(no)
				dentro = si
				if dentro.size() < 3: break
			if dentro.size() < 3: break
		if dentro.size() < 3: resta.append(i0); resta.append(i1); resta.append(i2); continue
		tolto = true
		for f: Array in fuori:
			var primo := base + nuovi.size()
			for e: Array in f: nuovi.append([i0, i1, i2, e[1]])
			for j in range(1, f.size() - 1): resta.append(primo); resta.append(primo + j); resta.append(primo + j + 1)
	if not tolto: return []
	var out := a.duplicate(); out[Mesh.ARRAY_INDEX] = resta
	for q in Mesh.ARRAY_INDEX: if a[q] != null: out[q] = _con_nuovi(a[q], nuovi, a[Mesh.ARRAY_VERTEX].size())
	return out


## Allunga un attributo coi valori dei vertici nuovi, qualunque sia.
static func _con_nuovi(dati: Variant, nuovi: Array, n: int) -> Variant:
	var d: Variant = dati.duplicate(); var passo: int = dati.size() / n
	for x in nuovi:
		var w: Vector3 = x[3]
		if dati is PackedVector3Array or dati is PackedVector2Array or dati is PackedColorArray: d.append(dati[x[0]] * w.x + dati[x[1]] * w.y + dati[x[2]] * w.z); continue
		var forte: int = x[0] if w.x >= w.y and w.x >= w.z else (x[1] if w.y >= w.z else x[2])
		for j in passo: d.append(dati[forte * passo + j] if dati is PackedByteArray or dati is PackedInt32Array or passo == 4 and j == 3 else dati[x[0] * passo + j] * w.x + dati[x[1] * passo + j] * w.y + dati[x[2] * passo + j] * w.z)
	return d


# --- mattoni rotti e cariche

func _materiale() -> ShaderMaterial:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = preload("res://effetti/porta.gdshader"); _mat.set_shader_parameter("fog_map", _mappa.fog_tex); _mat.set_shader_parameter("map_size", Vector2(_mappa.dimensione))
	return _mat


static func _blocco(st: SurfaceTool, t: Transform3D, g: Vector3, c: Color) -> void:
	st.set_color(c); st.set_uv(Vector2.ZERO); var h := g / 2
	for asse in 3: for s: float in [-1.0, 1.0]:
		var n := Vector3.ZERO; n[asse] = s; var u := Vector3.ZERO; u[(asse + 1) % 3] = 1.0; var v := n.cross(u); st.set_normal((t.basis * n).normalized())
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]: st.add_vertex(t * ((n + u * q.x + v * q.y) * h))


## Asse x lungo il muro, z da `a` verso `b`, y in su.
static func _posto(a: Vector2i, b: Vector2i) -> Transform3D:
	var z := Vector3(b.x - a.x, 0, b.y - a.y); var o := (Mappa.at(a) + Mappa.at(b)) / 2; o.y = minf(Mappa.at(a).y, Mappa.at(b).y); return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), o)


func _macerie(k: Vector3i, a: Vector2i, b: Vector2i, fatti := []) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = hash(k); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var alta := Mappa.WALL_H / FILE; var spesso := maxf(_mappa.spessore, 0.12)
	var tinta := func() -> Color: return Color((MATTONI[r.randi() % MATTONI.size()] as Color).lightened(r.randf_range(0.0, 0.1)), 0.5)
	for lato: float in [-1.0, 1.0]:
		if lato in fatti: continue
		for i in FILE:
			var lungo := lerpf(0.22, 0.05, float(i) / (FILE - 1)) * r.randf_range(0.35, 1.0) + 0.03
			_blocco(st, Transform3D(Basis(Vector3.UP, r.randf_range(-0.06, 0.06)), Vector3(lato * (LARGO / 2 + 0.02 - lungo / 2), (i + 0.5) * alta, 0)), Vector3(lungo + 0.04, alta * 0.94, spesso * r.randf_range(0.86, 1.02)), tinta.call())
	for i in 30:
		var g := Vector3(r.randf_range(0.04, 0.13), r.randf_range(0.03, 0.07), r.randf_range(0.04, 0.10)); var z := r.randfn(0.0, 0.19); var x := r.randf_range(-0.42, 0.42)
		_blocco(st, Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.3, 0.3), r.randf() * TAU, r.randf_range(-0.3, 0.3))), Vector3(x, g.y * 0.45, z)), g, tinta.call())
	var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = _materiale(); n.transform = _posto(a, b); return n


## La carica attaccata al muro: due panetti col nastro, il detonatore e la spia (verde le proprie, rossa quelle nemiche).
func carica(a: Vector2i, b: Vector2i, mia: bool) -> Node3D:
	var n := Node3D.new(); n.transform = _posto(a, b); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var z := -maxf(_mappa.spessore, 0.12) / 2 - 0.045; var y := 0.52; var gira := Basis(Vector3.BACK, 0.10)
	var qui := func(p: Vector3) -> Transform3D: return Transform3D(gira, Vector3(0, y, z)) * Transform3D(Basis.IDENTITY, p)
	for x: float in [-0.085, 0.085]: _blocco(st, qui.call(Vector3(x, 0, 0)), Vector3(0.155, 0.24, 0.08), Color(PANETTO, 0.5))
	for q: float in [-0.07, 0.07]: _blocco(st, qui.call(Vector3(0, q, 0)), Vector3(0.345, 0.035, 0.088), Color(NASTRO, 0.5))
	_blocco(st, qui.call(Vector3(0, 0.0, -0.05)), Vector3(0.11, 0.08, 0.035), Color(0.24, 0.26, 0.22, 0.5)); _blocco(st, qui.call(Vector3(0.045, 0.12, -0.05)), Vector3(0.008, 0.18, 0.008), Color(0.6, 0.6, 0.6, 1.0))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = _materiale(); n.add_child(m)
	var c := Color(0.25, 1.0, 0.45) if mia else Color(1.0, 0.16, 0.10); var spia := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.02; s.height = 0.04; s.radial_segments = 8; s.rings = 4; spia.mesh = s; spia.material_override = Pedina.glow(c, 5.0); spia.position = Vector3(-0.02, y + 0.02, z - 0.075); n.add_child(spia)
	var luce := OmniLight3D.new(); luce.light_color = c; luce.omni_range = 0.9; luce.light_energy = 0.5; luce.shadow_enabled = false; luce.position = Vector3(0, y + 0.02, z - 0.16); n.add_child(luce)
	var tw := n.create_tween().set_loops(); tw.tween_interval(0.75); tw.tween_callback(_lampeggia.bind(spia, luce, false)); tw.tween_interval(0.25); tw.tween_callback(_lampeggia.bind(spia, luce, true)); return n


static func _lampeggia(spia: Node3D, luce: Node3D, si: bool) -> void: spia.visible = si; luce.visible = si

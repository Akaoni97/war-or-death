class_name Spina
extends MultiMeshInstance3D
## La cosa che esce dal collo dell'Ospite: una spina dorsale di vertebre in fila, con un uncino in cima. Sta dentro fig, in metri del modello, e insegue una curva: la base comanda, la punta arriva dopo.
## Un disegno solo per tutte le vertebre. Modelli: strumenti/morti.py (vertebra, uncino).

const N := 26
const PASSO := 0.045             # lunga cosi una vertebra
const A_RIPOSO := [Vector3(0, 0, 0), Vector3(0.10, 0.28, -0.14), Vector3(-0.16, 0.62, -0.18), Vector3(0.06, 0.86, 0.10), Vector3(0.26, 0.58, 0.40)]
const CARICA := [Vector3(0, 0, 0), Vector3(0, 0.30, -0.26), Vector3(0, 0.62, -0.62), Vector3(0, 1.00, -0.74), Vector3(0, 1.20, -0.40)]
var uncino := MeshInstance3D.new()
var lunga := 1.0                 # da 0, ancora tutta dentro, a 1
var colpo := 0.0                 # 1: distesa verso il bersaglio
var carica := 0.0
var molle := 0.0                 # 1: morta, sul pavimento
var bersaglio := Vector3(0, 0.8, 1.5)
var _nodi := PackedVector3Array()
var _ore := 0.0


func prepara(mat: Material, seme: int) -> void:
	_ore = seme * 2.17; multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.mesh = load("res://operatori/modelli/zombie_vertebra_m.res"); multimesh.instance_count = N; multimesh.custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 6, 8)); material_override = mat
	uncino.mesh = load("res://operatori/modelli/zombie_uncino_m.res"); uncino.material_override = mat; uncino.extra_cull_margin = 1.0; add_child(uncino)


## Dove dovrebbe stare la vertebra a u (0 base, 1 punta). base: il collo, coi suoi assi.
func _curva(u: float, base: Transform3D) -> Vector3:
	var p: Array[Vector3] = []
	for i in 5:
		var h := i / 4.0; var q: Vector3 = A_RIPOSO[i].lerp(CARICA[i], carica); q += Vector3(0.13 * sin(_ore * 1.9 - h * 2.6), 0.03 * sin(_ore * 2.7 - h * 3.0), 0.09 * sin(_ore * 1.3 - h * 2.0 + 1.0)) * h * (1.0 - colpo); q *= Vector3(1, 1, 1) * lerpf(0.16, 1.0, lunga); q = base.origin + base.basis * q
		if colpo > 0.0: var d := base.origin.lerp(bersaglio, h) + Vector3(0, 0.34 * sin(h * PI) * (1.0 - 0.5 * colpo), 0); q = q.lerp(d, colpo if i > 0 else 0.0)
		if molle > 0.0: var via := base.basis.y * Vector3(1, 0, 1); via = via.normalized() if via.length() > 0.15 else Vector3(0, 0, 1); var lato := Vector3(via.z, 0, -via.x); q = q.lerp(Vector3(base.origin.x, 0.035, base.origin.z) + via * h * 1.05 + lato * 0.16 * sin(h * 5.2), molle * minf(1.0, h * 3.0))
		p.append(q)
	var s := u * 3.9999; var k := int(s); var t := s - k; var a: Vector3 = p[k - 1] if k > 0 else p[0] * 2 - p[1]; var z: Vector3 = p[k + 2] if k < 3 else p[4] * 2 - p[3]
	return p[k].cubic_interpolate(p[k + 1], a, z, t)


## Un passo. subito: gia tutta al suo posto.
func muovi(dt: float, base: Transform3D, subito := false) -> void:
	_ore += dt * (1.0 - molle); var prima := _nodi.is_empty(); if prima: _nodi.resize(N + 1)
	for i in N + 1:
		var u := float(i) / N; var meta := _curva(u, base); var svelta := lerpf(60.0, lerpf(9.0, 34.0, colpo), pow(u, 0.6))   # la punta resta indietro: e quello che la fa sembrare viva
		_nodi[i] = meta if prima or subito or i == 0 else _nodi[i].lerp(meta, 1.0 - exp(-dt * svelta))
	var lato := base.basis.x.normalized()
	for i in N:
		var d := _nodi[i + 1] - _nodi[i]; var l := maxf(0.002, d.length()); var y := d / l; lato = (lato - y * lato.dot(y)).normalized() if absf(lato.dot(y)) < 0.98 else y.cross(Vector3(0.3, 0.2, 0.9)).normalized()
		var g := lerpf(1.55, 0.92, float(i) / N) * clampf(sqrt(PASSO / l) , 0.72, 1.0) * lerpf(0.7, 1.0, lunga); multimesh.set_instance_transform(i, Transform3D(Basis(lato * g, y * l / PASSO, lato.cross(y) * g), (_nodi[i] + _nodi[i + 1]) / 2))
		if i == N - 1: uncino.transform = Transform3D(Basis(lato, y, lato.cross(y)) * lerpf(0.3, 1.3, lunga), _nodi[N] - y * 0.012)


func punta() -> Vector3: return _nodi[N] if not _nodi.is_empty() else Vector3.ZERO

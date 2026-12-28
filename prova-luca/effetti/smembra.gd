class_name Smembra
extends Node3D
## I pezzi che si staccano (Nicholas, 28/12/2026): teste, braccia e gambe dei morti; degli operatori solo sul colpo che uccide. Solo immagini: danni, passi e morsi li decidono le regole e non cambiano.
## Il pezzo e quello vero: lo stesso modello, con le ossa dell'altra parte chiuse nel punto del taglio. Sul corpo si chiudono quelle del pezzo. Cosi non si taglia nessun triangolo e la prima volta non costa niente.
## Il pezzo vola con due punti legati da un'asta: basta perche giri, rimbalzi e si stenda a terra.

enum {TESTA, BRACCIO_S, BRACCIO_D, MANO_S, MANO_D, GAMBA_S, GAMBA_D, PIEDE_S, PIEDE_D}
const S := preload("res://operatori/scheletro.gd")
## ossa: quelle che se ne vanno. giunto: dove si taglia. resta: l'osso del corpo a cui sta attaccato il moncone. grosso: raggio del taglio, in metri del modello. fine: il giunto in fondo al pezzo.
const TAGLI := {
	TESTA: {ossa = [S.HEAD], giunto = S.J_COLLO, resta = S.CHS, grosso = 0.066, fine = -1},
	BRACCIO_S: {ossa = [S.AL, S.FL, S.MANO_S], giunto = S.J_SPL, resta = S.CHS, grosso = 0.075, fine = S.J_POL},
	BRACCIO_D: {ossa = [S.AR, S.FR, S.MANO_D], giunto = S.J_SPR, resta = S.CHS, grosso = 0.075, fine = S.J_POR},
	MANO_S: {ossa = [S.FL, S.MANO_S], giunto = S.J_GOL, resta = S.AL, grosso = 0.054, fine = S.J_POL},
	MANO_D: {ossa = [S.FR, S.MANO_D], giunto = S.J_GOR, resta = S.AR, grosso = 0.054, fine = S.J_POR},
	GAMBA_S: {ossa = [S.TL, S.SL, S.FTL], giunto = S.J_ANL, resta = S.PEL, grosso = 0.098, fine = S.J_CAL},
	GAMBA_D: {ossa = [S.TR, S.SR, S.FTR], giunto = S.J_ANR, resta = S.PEL, grosso = 0.098, fine = S.J_CAR},
	PIEDE_S: {ossa = [S.SL, S.FTL], giunto = S.J_GIL, resta = S.TL, grosso = 0.072, fine = S.J_CAL},
	PIEDE_D: {ossa = [S.SR, S.FTR], giunto = S.J_GIR, resta = S.TR, grosso = 0.072, fine = S.J_CAR}}
const DENTRO := {BRACCIO_S: MANO_S, BRACCIO_D: MANO_D, GAMBA_S: PIEDE_S, GAMBA_D: PIEDE_D}   # chi perde il braccio non puo piu perdere la mano
const MASSIMO := 14              # pezzi a terra: poi il piu vecchio sparisce
const PESO := 9.0
const PASSO := 1.0 / 120.0
static var attivo := true
static var _moncone: ArrayMesh
var mappa: Mappa
var sangue: Sangue
var pezzi: Array[Dictionary] = []
var _fiotti: Array[Dictionary] = []
var _carne: ShaderMaterial
var _ora := 0.0
var _resto := 0.0
var _lama := -1        # a chi arriva un colpo d'ascia, e da quando
var _affilata := 0


func prepara(m: Mappa, s: Sangue) -> void:
	mappa = m; sangue = s; _carne = PedinaZombie.materiale(m, Color.WHITE); set_process(false)


func pulisci() -> void:
	for q in pezzi: q.nodo.queue_free()
	pezzi.clear(); _fiotti.clear(); _lama = -1; set_process(false)


# --- chi perde cosa

## Cosa si stacca. morto: contro uno zombie (se no un operatore, e solo se muore). uccide: e il colpo che lo finisce. vicino: a due caselle o meno.
static func cosa(arma: String, zombie: bool, uccide: bool, vicino: bool, c: RandomNumberGenerator, spinta := 1.0) -> Array[int]:
	var out: Array[int] = []; var braccia := [BRACCIO_S, BRACCIO_D]; var mani := [MANO_S, MANO_D]; var gambe := [GAMBA_S, GAMBA_D]; var piedi := [PIEDE_S, PIEDE_D]; var k := c.randi() % 2; var d := c.randf() * spinta
	if not zombie:
		if not uccide: return out
		match arma:
			"scoppio":
				if d < 0.65: out.append((gambe if c.randf() < 0.5 else piedi)[k])
				if d < 0.25: out.append((braccia if c.randf() < 0.5 else mani)[1 - k])
			"rosa": if vicino and d < 0.50: out.append(braccia[k] if d < 0.30 else mani[k])
			"pesante": if vicino and d < 0.25: out.append(mani[k])
			"ascia": if d < 0.55: out.append(TESTA if d < 0.15 else (braccia[k] if d < 0.35 else mani[k]))
		return out
	if not uccide:
		match arma:
			"rosa": if vicino and d < 0.45: out.append(braccia[k] if d < 0.15 else mani[k])
			"pesante", "scoppio": if d < 0.30: out.append(mani[k])
			"ascia": if d < 0.45: out.append(braccia[k] if d < 0.2 else mani[k])
			"precisa": if d < 0.15: out.append(mani[k])
		return out
	match arma:
		"scoppio":
			out.append(gambe[k] if d < 0.6 else piedi[k])
			if d < 0.70: out.append(braccia[1 - k] if d < 0.35 else mani[1 - k])
			if d < 0.28: out.append(TESTA if d < 0.1 else piedi[1 - k])
		"rosa": if d < (0.85 if vicino else 0.35): out.append(TESTA if d < 0.18 else (braccia[k] if d < 0.60 else mani[k]))
		"pesante": if d < (0.60 if vicino else 0.25): out.append(TESTA if d < 0.12 else (braccia[k] if d < 0.30 else mani[k]))
		"precisa": if d < 0.60: out.append(TESTA if d < 0.48 else mani[k])
		"ascia": if d < 0.80: out.append(TESTA if d < 0.40 else (braccia[k] if d < 0.62 else mani[k]))
		"carrello": if d < 0.60: out.append(gambe[k] if d < 0.3 else piedi[k])
		_: if d < 0.08: out.append(mani[k])
	return out


## Si puo tagliare: ha queste ossa (il cane no) e non gli manca gia.
static func si_puo(p: Pedina, t: int) -> bool:
	if p.ossa is ScheletroCane or p.ossa.g.size() < S.J_CAR: return false
	if p is PedinaColosso or (p is PedinaMozzato and (t >= GAMBA_S or (p as PedinaMozzato).stato != PedinaMozzato.LIBERO)): return false
	if p is PedinaMorto and (p as PedinaMorto).razza == Zombie.Tipo.STRISCIANTE and t >= GAMBA_S: return false
	return not p.ossa.mozzati.has(TAGLI[t].ossa[0]) and not (DENTRO.has(t) and p.ossa.mozzati.has(TAGLI[DENTRO[t]].ossa[0]))


# --- il taglio

## Stacca il pezzo. dir: verso dove viaggiava il colpo (ZERO: non si sa). forza: da 0 a 1. chi: chi vede il sangue.
func stacca(p: Pedina, t: int, dir: Vector3, forza: float, chi: int, netto := false) -> void:
	if not attivo or mappa == null or not p.visible or not si_puo(p, t): return
	var q: Dictionary = TAGLI[t]; var fig := p.fig; var misura := fig.global_basis.get_scale().x; var mio := RandomNumberGenerator.new(); mio.seed = hash([p.unit_id, t, p.cell, p.hp])
	var nel_corpo: Vector3 = p.ossa.get_bone_pose_position(q.ossa[0]); var giunto := fig.global_transform * nel_corpo
	# il pezzo: lo stesso modello, tutto il resto chiuso nel giunto
	var nodo := Node3D.new(); add_child(nodo); var m := MeshInstance3D.new(); m.mesh = fig.mesh; m.material_override = fig.material_override; m.extra_cull_margin = 1.2; var o := Skeleton3D.new()
	for i in p.ossa.get_bone_count():
		o.add_bone(p.ossa.get_bone_name(i)); o.set_bone_rest(i, p.ossa.get_bone_rest(i))
		if i in q.ossa: o.set_bone_pose_position(i, p.ossa.get_bone_pose_position(i)); o.set_bone_pose_rotation(i, p.ossa.get_bone_pose_rotation(i))
		else: o.set_bone_pose_position(i, nel_corpo); o.set_bone_pose_scale(i, Vector3.ONE * 0.001)
	var fondo: Vector3   # dall'altra parte del pezzo, sul corpo com'e adesso
	if t == TESTA: fondo = p.ossa.get_bone_pose(S.HEAD) * Vector3(0, 0.20, 0.02)
	else: var ultimo: int = q.ossa[1] if q.ossa.size() == 3 else q.ossa[0]; fondo = p.ossa.get_bone_pose(ultimo) * (p.ossa.get_bone_rest(ultimo).affine_inverse() * p.ossa.g[q.fine])
	var a := giunto; var b := fig.global_transform * fondo; nodo.global_transform = Transform3D(_lungo(a, b, Vector3.UP), (a + b) / 2)
	nodo.add_child(m); m.global_transform = fig.global_transform; m.add_child(o); m.skin = o.create_skin_from_rest_transforms(); m.skeleton = m.get_path_to(o)
	if p.arma.mesh != null and (S.MANO_S in q.ossa or S.MANO_D in q.ossa):   # i guanti stanno nel modello dell'arma
		var guanto := MeshInstance3D.new(); guanto.mesh = p.arma.mesh; guanto.skin = p.arma.skin; guanto.material_override = p.arma.material_override; guanto.extra_cull_margin = 1.2; m.add_child(guanto); guanto.skeleton = guanto.get_path_to(o)
	if p is PedinaMorto: m.set_instance_shader_parameter("ferite", 1.0)
	# i due monconi: uno sul corpo, uno sul pezzo
	var verso := (b - a).normalized(); var resta: int = q.resta; p.ossa.mozza(q.ossa, nel_corpo, resta)
	var r: float = q.grosso * (1.12 if p is PedinaMorto else 1.38); var sporge := 0.045 if t == TESTA else 0.012   # le divise sono piu larghe del braccio che ci sta dentro
	var su := _sul_corpo(p, t, nel_corpo, (fig.global_basis.inverse() * verso).normalized(), r, sporge, mio)
	var giu := _toppa(q.grosso, mio); nodo.add_child(giu); giu.global_transform = Transform3D(_lungo(b, a, Vector3(0.1, 0.2, 1)) * Basis.from_scale(Vector3.ONE * r * misura), a - verso * 0.010 * misura)
	# il volo
	var via := dir if dir != Vector3.ZERO else Vector3.RIGHT.rotated(Vector3.UP, mio.randf() * TAU); var fuori := (verso * Vector3(1, 0, 1)).normalized() if t != TESTA else Vector3.ZERO
	var v := (via * lerpf(1.1, 2.7, forza) + fuori * lerpf(0.5, 1.1, forza)) * mio.randf_range(0.85, 1.15) + Vector3.UP * (lerpf(1.3, 2.7, forza) + (0.6 if t == TESTA else 0.0)); var gira := via.cross(Vector3.UP) * mio.randf_range(-1.6, 1.6) + Vector3(mio.randfn(0, 0.5), mio.randfn(0, 0.9), mio.randfn(0, 0.5))
	pezzi.append({nodo = nodo, di = p.unit_id, quale = t, a = a, b = b, oa = a - (v - gira) * PASSO, ob = b - (v + gira) * PASSO, lungo = a.distance_to(b), ra = q.grosso * misura * 0.9, rb = (0.115 if t == TESTA else q.grosso * 0.72) * misura, su = nodo.global_basis.y, t = 0.0, fermo = false, gocce = 0.0, muri = sangue.ingombri(a), chi = chi, dorme = 0.0, rotola = mio.randf_range(-7, 7) if t == TESTA else 0.0, toccato = false})
	while pezzi.size() > MASSIMO: pezzi.pop_front().nodo.queue_free()
	# il sangue: uno schizzo subito, poi la ferita butta seguendo il corpo
	sangue.colpo(a, via, "rosa" if not netto else "precisa", 0.7, 0.55 + 0.45 * forza, false, chi)
	_fiotti.append({su = su, da = _ora, prossimo = _ora, forza = 1.15 if t == TESTA else 0.95, chi = chi, intorno = sangue._vicini(p.position, 2.2)}); set_process(true)


## Il moncone che resta addosso, attaccato all'osso rimasto.
func _sul_corpo(p: Pedina, t: int, nel_corpo: Vector3, verso: Vector3, r: float, sporge: float, c: RandomNumberGenerator) -> MeshInstance3D:
	var resta: int = TAGLI[t].resta; var qui := BoneAttachment3D.new(); p.ossa.add_child(qui); qui.bone_idx = resta; var su := _toppa(r, c); qui.add_child(su)
	su.transform = p.ossa.get_bone_pose(resta).affine_inverse() * Transform3D(_lungo(Vector3.ZERO, verso, Vector3(0.1, 0.2, 1)) * Basis.from_scale(Vector3.ONE * r), nel_corpo + verso * sporge); return su


## Chi si rialza da un cadavere tiene i tagli delle braccia. Testa e gambe no: gli servono, e allora il pezzo a terra sparisce.
func copia(da: Pedina, a: Pedina) -> void:
	if da == null: return
	for q in pezzi.duplicate(): if q.di == da.unit_id and (q.quale == TESTA or q.quale >= GAMBA_S): q.nodo.queue_free(); pezzi.erase(q)
	var c := RandomNumberGenerator.new(); c.seed = a.unit_id
	for t: int in [BRACCIO_S, BRACCIO_D, MANO_S, MANO_D]:
		var q: Dictionary = TAGLI[t]
		if not da.ossa.mozzati.has(q.ossa[0]) or not si_puo(a, t): continue
		var g: Vector3 = a.ossa.get_bone_pose_position(q.ossa[0]); var verso := (a.ossa.get_bone_pose(q.ossa[0]).basis * Vector3.DOWN).normalized()
		a.ossa.mozza(q.ossa, g, q.resta); _sul_corpo(a, t, g, verso, q.grosso * 1.12, 0.012, c)


# --- chi chiama: partita.gd

## Un colpo che non lo ammazza: solo i morti ci lasciano un braccio, una volta sola, e continuano a venire. I boss no.
func ferito(p: Pedina, arma: String, dir: Vector3, danno: int, vicino: bool, chi: int) -> void:
	if p.hp <= danno: return   # lo finisce: ci pensa caduto()
	if attivo and danno > 0 and p is PedinaZombie and p.ossa.mozzati.is_empty() and not (p is PedinaMorto and (p as PedinaMorto).razza in Bestiario.BOSS): _taglia(p, cosa(_arma(p, arma), true, false, vicino, _sorte(p, 1)), dir, 0.55, chi)
	_lama = -1


## Il colpo che lo butta giu. Gli operatori solo qui, e solo se il medico non li puo piu salvare. finale: il colpo decisivo, dove succede piu spesso.
func caduto(p: Pedina, arma: String, dir: Vector3, vicino: bool, finale: bool, chi: int) -> void:
	if attivo: _taglia(p, cosa(_arma(p, arma), p is PedinaZombie, true, vicino, _sorte(p, 2), 0.5 if finale else 1.0), dir, 1.0 if arma == "scoppio" else 0.8, chi)
	_lama = -1


## Il prossimo colpo a questo qui e dato con l'ascia.
func ascia(id: int) -> void: _lama = id; _affilata = Time.get_ticks_msec()
func _arma(p: Pedina, arma: String) -> String: return "ascia" if _netto(p) else arma
func _netto(p: Pedina) -> bool: return _lama == p.unit_id and Time.get_ticks_msec() - _affilata < 8000
func _sorte(p: Pedina, che: int) -> RandomNumberGenerator: var c := RandomNumberGenerator.new(); c.seed = hash([p.unit_id, p.cell, p.hp, che]); return c
func _taglia(p: Pedina, quali: Array[int], dir: Vector3, forza: float, chi: int) -> void:
	for t in quali: stacca(p, t, dir, forza, chi, _netto(p))


static func _lungo(a: Vector3, b: Vector3, su: Vector3) -> Basis:
	var z := (b - a).normalized(); if z.length() < 0.5: z = Vector3.UP
	if absf(z.dot(su.normalized())) > 0.97: su = Vector3.RIGHT if absf(z.x) < 0.8 else Vector3.UP
	var x := su.cross(z).normalized(); return Basis(x, z.cross(x), z)


## Carne strappata col bordo irregolare e l'osso che sporge, rivolta verso +Z, raggio 1. I tipi sono quelli di morto.gdshader: 9 carne viva, 0 osso.
func _toppa(_r: float, c: RandomNumberGenerator) -> MeshInstance3D:
	if _moncone == null: _moncone = _fai_moncone()
	var m := MeshInstance3D.new(); m.mesh = _moncone; m.material_override = _carne; m.set_instance_shader_parameter("ferite", c.randf_range(0.5, 0.9)); return m


static func _fai_moncone() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT); st.set_custom_format(1, SurfaceTool.CUSTOM_RGB_FLOAT)
	var c := RandomNumberGenerator.new(); c.seed = 7; const N := 22; var orlo := []
	for i in N: orlo.append(Vector2(c.randf_range(0.92, 1.16), c.randf_range(-0.06, 0.34)))   # raggio e quanto sporge ogni lembo
	# dal fianco al centro: [raggio, sporgenza, quanto conta l'orlo, colore]
	var anelli := [[1.02, -0.55, 0.15, Color(0.30, 0.05, 0.04)], [1.0, 0.0, 1.0, Color(0.60, 0.07, 0.06)], [0.80, 0.10, 0.45, Color(0.78, 0.13, 0.10)], [0.52, 0.02, 0.15, Color(0.66, 0.08, 0.07)], [0.27, 0.05, 0.0, Color(0.36, 0.04, 0.04)]]
	var punti := []
	for r: Array in anelli:
		var fila := PackedVector3Array()
		for i in N: var g := TAU * i / N; var rr: float = r[0] * lerpf(1.0, orlo[i].x, r[2]) + c.randf_range(-0.03, 0.03); fila.append(Vector3(cos(g) * rr, sin(g) * rr, r[1] + orlo[i].y * r[2] + c.randf_range(-0.03, 0.03)))
		punti.append(fila)
	for k in anelli.size() - 1:
		for i in N:
			var j := (i + 1) % N; for q: Array in [[k, i], [k + 1, i], [k, j], [k, j], [k + 1, i], [k + 1, j]]: _vertice(st, punti[q[0]][q[1]], anelli[q[0]][3], 9.42, 0.35)
	# l'osso: un moncone spezzato, chiaro
	var osso := []; const L := 9
	for r: Array in [[0.27, 0.0, 0.0], [0.25, 0.42, 0.16], [0.13, 0.36, 0.10]]:
		var fila := PackedVector3Array()
		for i in L: var g := TAU * i / L; fila.append(Vector3(cos(g) * r[0], sin(g) * r[0], r[1] + c.randf_range(-1, 1) * r[2]))
		osso.append(fila)
	for k in 2:
		for i in L:
			var j := (i + 1) % L; for q: Array in [[k, i], [k + 1, i], [k, j], [k, j], [k + 1, i], [k + 1, j]]: _vertice(st, osso[q[0]][q[1]], Color(0.86, 0.79, 0.66) if q[0] < 2 else Color(0.45, 0.10, 0.08), 0.08, 0.55)
	for i in L: for q: Vector3 in [osso[2][i], Vector3(0, 0, 0.26), osso[2][(i + 1) % L]]: _vertice(st, q, Color(0.40, 0.06, 0.05), 9.3, 0.4)
	st.index(); st.generate_normals(); return st.commit()


static func _vertice(st: SurfaceTool, p: Vector3, c: Color, tipo: float, ruvido: float) -> void:
	st.set_smooth_group(0); st.set_color(Color(c, 1.0)); st.set_uv(Vector2(ruvido, 0)); st.set_uv2(Vector2(tipo, 0.2)); st.set_custom(0, Color(p.x * 0.09, 1.2 + p.y * 0.09, p.z * 0.09)); var n := p.normalized(); st.set_custom(1, Color(n.x, n.y, n.z)); st.add_vertex(p)


# --- il volo e i fiotti

func _process(dt: float) -> void:
	_ora += dt; _resto = minf(_resto + dt, 0.1); var passi := int(_resto / PASSO); _resto -= passi * PASSO; var vivi := false
	for q in pezzi:
		if q.fermo: continue
		vivi = true; q.t += dt
		for i in passi: _passo(q)
		q.su = (q.su as Vector3).rotated(((q.b - q.a) as Vector3).normalized(), q.rotola * dt) if q.b != q.a else q.su
		q.nodo.global_transform = Transform3D(_lungo(q.a, q.b, q.su), (q.a + q.b) / 2); q.su = q.nodo.global_basis.y
		q.gocce += dt
		if q.gocce > 0.035 and q.t < 1.3 and not q.toccato:
			q.gocce = 0.0; var v: Vector3 = (q.a - q.oa) / PASSO; for i in 2: sangue._goccia(q.a, v * 0.35 + Vector3(sangue._c.randfn(0, 0.35), sangue._c.randf_range(-0.1, 0.5), sangue._c.randfn(0, 0.35)), sangue._raggio(), [[], []] if q.muri.is_empty() else [q.muri, []], q.chi)
	var restano: Array[Dictionary] = []
	for f in _fiotti:
		if not is_instance_valid(f.su) or not f.su.is_visible_in_tree() or f.forza < 0.12: continue
		restano.append(f); vivi = true
		if _ora < f.prossimo: continue
		# a battiti: tre getti stretti e poi una pausa, sempre piu piano
		var via: Vector3 = f.su.global_basis.z.normalized(); var eta: float = _ora - f.da; var batte := fmod(eta, 0.42) < 0.20; f.prossimo = _ora + 0.028
		if batte: for i in int(1 + 4 * f.forza): sangue._goccia(f.su.global_position, (via * sangue._c.randf_range(1.2, 2.4) + Vector3.UP * 0.5 + Vector3(sangue._c.randfn(0, 0.16), sangue._c.randfn(0, 0.16), sangue._c.randfn(0, 0.16))) * sqrt(f.forza), sangue._raggio() * 1.1, f.intorno, f.chi)
		f.forza *= 0.985
	_fiotti = restano
	if not vivi: set_process(false)


func _passo(q: Dictionary) -> void:
	for k: Array in [["a", "oa", "ra"], ["b", "ob", "rb"]]:
		var x: Vector3 = q[k[0]]; var v: Vector3 = (x - q[k[1]]) * 0.9992; q[k[1]] = x; x += v + Vector3(0, -PESO * PASSO * PASSO, 0); q[k[0]] = x
	for g in 3:
		var d: Vector3 = q.b - q.a; var l := d.length(); if l > 0.0001: d *= (l - q.lungo) / l * 0.5; q.a += d; q.b -= d
		for k: Array in [["a", "oa", "ra"], ["b", "ob", "rb"]]: _urta(q, k[0], k[1], q[k[2]])
	if q.a.distance_squared_to(q.oa) + q.b.distance_squared_to(q.ob) < 0.0000006: q.dorme += PASSO
	else: q.dorme = 0.0
	if q.dorme > 0.25 or q.t > 5.0:
		q.fermo = true; var m: Vector3 = q.a; sangue._pozza(Vector3(m.x, mappa.suolo(m), m.z), 0.42, sangue._vicini(m, 1.2), q.chi, 0.0)


func _urta(q: Dictionary, k: String, ok: String, r: float) -> void:
	var x: Vector3 = q[k]; var o: Vector3 = q[ok]; var v := x - o; var terra := mappa.suolo(x) + r
	if x.y < terra:
		if v.y < -0.012 and not q.toccato: q.toccato = true
		x.y = terra; v.y = -v.y * 0.28 if v.y < -0.006 else 0.0; v.x *= 0.86; v.z *= 0.86; q.rotola *= 0.97; q[k] = x; q[ok] = x - v; return
	for b: AABB in q.muri:
		var g := b.grow(r); if not g.has_point(x): continue
		var c := g.get_center(); var h := g.size / 2; var d := x - c; var fuori := Vector3(h.x - absf(d.x), h.y - absf(d.y), h.z - absf(d.z)); var asse := fuori.min_axis_index(); if d.y < 0.0 and asse == 1: asse = 0 if fuori.x < fuori.z else 2
		x[asse] = c[asse] + h[asse] * (1.0 if d[asse] > 0.0 else -1.0); v[asse] *= -0.30; var a1 := (asse + 1) % 3; var a2 := (asse + 2) % 3; v[a1] *= 0.9; v[a2] *= 0.9; q[k] = x; q[ok] = x - v; return

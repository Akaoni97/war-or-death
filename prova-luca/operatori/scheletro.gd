class_name Scheletro
extends Skeleton3D
## Muove un operatore. Una Posa dice dove stanno bacino, busto, testa, piedi e arma;
## gambe e braccia si piegano da sole per arrivarci, cosi le mani restano sempre sull'arma.
## Misure in metri del modello, +Z avanti. Le ossa nascono in strumenti/ossa.py, nello stesso ordine.

enum {PEL, CHS, HEAD, ARMA, AL, FL, AR, FR, TL, SL, FTL, TR, SR, FTR}
# giunti salvati nel modello
enum {J_PEL, J_VITA, J_COLLO, J_ARMA, J_SPL, J_GOL, J_POL, J_SPR, J_GOR, J_POR, J_ANL, J_GIL, J_CAL, J_ANR, J_GIR, J_CAR, J_GX, J_GY, J_GZ}
const POLO_GOMITO := [Vector3(0.75, -1, -0.1), Vector3(-1, -0.75, -0.25)]


class Posa:
	var pel := Vector3(0, 0.95, 0)      # bacino
	var pel_q := Quaternion.IDENTITY
	var chs_q := Quaternion.IDENTITY    # busto
	var head_q := Quaternion.IDENTITY   # testa (0 = come nel modello a riposo)
	var pie := [Vector3(0.165, 0.105, 0.06), Vector3(-0.185, 0.105, -0.07)]   # caviglie sinistra, destra
	var pie_q := [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var polo := [Vector3(0.25, 0, 1), Vector3(-0.35, 0, 1)]                   # verso cui puntano le ginocchia
	var arma := Vector3(-0.125, 0.355, 0.125)  # calcio dell'arma, visto dal busto
	var arma_q := Quaternion.IDENTITY
	var mano := Vector3(0.22, 0.10, 0.30)      # mano sinistra quando lascia l'arma, vista dal busto
	var libera := 0.0                          # 0 = sull'arma, 1 = dove dice mano
	var destra := Vector3(-0.22, 0.10, 0.30)   # lo stesso per la destra: l'arma resta appesa alla cinghia
	var libera_d := 0.0

	static func mix(a: Posa, b: Posa, t: float) -> Posa:
		var o := Posa.new()
		o.pel = a.pel.lerp(b.pel, t); o.pel_q = a.pel_q.slerp(b.pel_q, t); o.chs_q = a.chs_q.slerp(b.chs_q, t); o.head_q = a.head_q.slerp(b.head_q, t)
		for i in 2:
			o.pie[i] = a.pie[i].lerp(b.pie[i], t); o.pie_q[i] = a.pie_q[i].slerp(b.pie_q[i], t); o.polo[i] = a.polo[i].lerp(b.polo[i], t)
		o.arma = a.arma.lerp(b.arma, t); o.arma_q = a.arma_q.slerp(b.arma_q, t); o.mano = a.mano.lerp(b.mano, t); o.libera = lerpf(a.libera, b.libera, t)
		o.destra = a.destra.lerp(b.destra, t); o.libera_d = lerpf(a.libera_d, b.libera_d, t)
		return o


static func giro(x := 0.0, y := 0.0, z := 0.0) -> Quaternion:
	return Quaternion(Basis.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))))


var g: PackedVector3Array
var _arto0: Array[Basis] = []   # orientamento a riposo delle 8 ossa di braccia e gambe


func prepara(giunti: PackedVector3Array) -> void:
	g = giunti
	var perni := [g[J_PEL], g[J_VITA], g[J_COLLO], g[J_ARMA], g[J_SPL], g[J_GOL], g[J_SPR], g[J_GOR], g[J_ANL], g[J_GIL], g[J_CAL], g[J_ANR], g[J_GIR], g[J_CAR]]
	for i in 14:
		add_bone("osso%d" % i); set_bone_rest(i, Transform3D(Basis.IDENTITY, perni[i])); set_bone_pose_position(i, perni[i])
	var r := Posa.new()
	for a in [[J_SPL, J_GOL, J_POL, POLO_GOMITO[0]], [J_SPR, J_GOR, J_POR, POLO_GOMITO[1]], [J_ANL, J_GIL, J_CAL, r.polo[0]], [J_ANR, J_GIR, J_CAR, r.polo[1]]]:
		var n: Vector3 = (g[a[2]] - g[a[0]]).cross(a[3]).normalized()
		_arto0.append(_asse(g[a[1]] - g[a[0]], n)); _arto0.append(_asse(g[a[2]] - g[a[1]], n))


static func _asse(d: Vector3, n: Vector3) -> Basis:
	d = d.normalized(); var z := (n - d * n.dot(d)).normalized(); return Basis(d, z.cross(d), z)


func _metti(i: int, p: Vector3, b: Basis) -> void:
	set_bone_pose_position(i, p); set_bone_pose_rotation(i, b.get_rotation_quaternion())


## Piega un arto da a verso c. Restituisce dove arriva davvero: se c e troppo lontano l'arto si ferma teso.
func _arto(k: int, osso: int, a: Vector3, c: Vector3, l1: float, l2: float, polo: Vector3) -> Vector3:
	var d := c - a; var u := d.normalized(); var l := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.998)
	var x := (l1 * l1 - l2 * l2 + l * l) / (2 * l); var h := sqrt(maxf(l1 * l1 - x * x, 0)); var p := (polo - u * polo.dot(u)).normalized()
	var m := a + u * x + p * h; var e := a + u * l; var n := u.cross(p)
	_metti(osso, a, _asse(m - a, n) * _arto0[k].transposed()); _metti(osso + 1, m, _asse(e - m, n) * _arto0[k + 1].transposed())
	return e


func applica(p: Posa) -> void:
	var pb := Basis(p.pel_q); var cb := Basis(p.chs_q); _metti(PEL, p.pel, pb)
	var c := p.pel + pb * (g[J_VITA] - g[J_PEL]); _metti(CHS, c, cb)
	_metti(HEAD, c + cb * (g[J_COLLO] - g[J_VITA]), Basis(p.head_q))
	var w := c + cb * p.arma; var wb := cb * Basis(p.arma_q); _metti(ARMA, w, wb)
	for i in 2:
		var s: int = [J_SPL, J_SPR][i]; var h: int = [J_ANL, J_ANR][i]
		var presa := w + wb * (g[s + 2] - g[J_ARMA])
		if i == 0 and p.libera > 0: presa = presa.lerp(c + cb * p.mano, p.libera)
		if i == 1 and p.libera_d > 0: presa = presa.lerp(c + cb * p.destra, p.libera_d)
		_arto(i * 2, AL + i * 2, c + cb * (g[s] - g[J_VITA]), presa, g[s].distance_to(g[s + 1]), g[s + 1].distance_to(g[s + 2]), cb * POLO_GOMITO[i])
		var e := _arto(4 + i * 2, TL + i * 3, p.pel + pb * (g[h] - g[J_PEL]), p.pie[i], g[h].distance_to(g[h + 1]), g[h + 1].distance_to(g[h + 2]), p.polo[i])
		_metti(FTL + i * 3, e, Basis(p.pie_q[i]))


# --- il corpo che cade (corpo.gd)

## Dove stanno i punti del corpo a riposo, in metri del modello, nell'ordine di Corpo.
func punti_a_riposo() -> PackedVector3Array:
	return PackedVector3Array([g[J_ANL], g[J_ANR], _pancia(), g[J_SPL], g[J_SPR], g[J_COLLO], g[J_COLLO] + Vector3(0, 0.17, 0.02), g[J_GOL], g[J_POL], g[J_GIL], g[J_CAL], g[J_GOR], g[J_POR], g[J_GIR], g[J_CAR], g[J_ARMA], g[J_ARMA] + g[J_GZ].normalized() * CANNA_LUNGA, g[J_CAL] + PUNTA, g[J_CAR] + PUNTA])

const CANNA_LUNGA := 0.60
const PUNTA := Vector3(0, -0.06, 0.17)   # del piede, vista dalla caviglia
func _pancia() -> Vector3: return g[J_VITA].lerp(g[J_COLLO], 0.28)

## Dove stanno adesso, con le ossa come sono.
func punti() -> PackedVector3Array:
	var r := punti_a_riposo(); var di := [PEL, PEL, CHS, CHS, CHS, CHS, HEAD, FL, FL, SL, FTL, FR, FR, SR, FTR, ARMA, ARMA, FTL, FTR]
	for i in r.size(): r[i] = get_bone_pose(di[i]) * (get_bone_rest(di[i]).affine_inverse() * r[i])
	return r

func arma_su() -> Vector3: return get_bone_pose(ARMA).basis * g[J_GY]

static func _terna(lato: Vector3, su: Vector3) -> Basis: var y := su.normalized(); var x := (lato - y * lato.dot(y)).normalized(); return Basis(x, y, x.cross(y))

## Mette le ossa dove dicono i punti di un Corpo.
func da_punti(p: PackedVector3Array, su_arma: Vector3) -> void:
	var r := punti_a_riposo(); var mr := (r[0] + r[1]) / 2; var m := (p[0] + p[1]) / 2
	var pb := _terna(p[0] - p[1], p[2] - m) * _terna(r[0] - r[1], r[2] - mr).transposed(); _metti(PEL, m + pb * (g[J_PEL] - mr), pb)
	var cb := _terna(p[3] - p[4], p[5] - p[2]) * _terna(r[3] - r[4], r[5] - r[2]).transposed(); _metti(CHS, p[2] + cb * (g[J_VITA] - _pancia()), cb)
	var hb := _terna(cb.x, p[6] - p[5]) * _terna(Vector3.RIGHT, r[6] - r[5]).transposed(); _metti(HEAD, p[5], hb)
	var gz := (p[16] - p[15]).normalized(); var gy := (su_arma - gz * su_arma.dot(gz)).normalized(); _metti(ARMA, p[15], Basis(gy.cross(gz), gy, gz) * Basis(g[J_GX], g[J_GY], g[J_GZ]).orthonormalized().transposed())
	for i in 2:
		var s := 3 + i; var e := 7 + i * 4; _segmenti(i * 2, AL + i * 2, p[s], p[e], p[e + 1], cb * POLO_GOMITO[i])
		var k: Array = Corpo.GAMBA[i]; var t := Corpo.telaio(pb, r, p, k); _metti(TL + i * 3, p[k[0]], t[0]); _metti(SL + i * 3, p[k[1]], t[1])
		_metti(FTL + i * 3, p[k[2]], Corpo._porta(t[1], PUNTA, p[k[3]] - p[k[2]]))

func _segmenti(k: int, osso: int, a: Vector3, m: Vector3, c: Vector3, polo: Vector3) -> Basis:
	var u := (c - a).normalized(); var piega := m - a - u * (m - a).dot(u); var h := piega.length(); polo = (polo - u * polo.dot(u)).normalized()
	var n := u.cross((piega / maxf(h, 0.0001)).lerp(polo, 1.0 - smoothstep(0.01, 0.06, h)))   # arto teso: il verso lo da il corpo
	if n.length() < 0.001: n = u.cross(polo)
	n = n.normalized(); _metti(osso, a, _asse(m - a, n) * _arto0[k].transposed()); var b := _asse(c - m, n) * _arto0[k + 1].transposed(); _metti(osso + 1, m, b); return b


# --- pose

static func riposo() -> Posa: return Posa.new()

## Arma alla spalla. Il busto si china un poco in avanti, l'arma punta dritta.
func mira() -> Posa:
	var p := Posa.new(); p.pel = Vector3(0, 0.945, -0.01); p.pel_q = giro(0, -6); p.chs_q = giro(8, -18); p.head_q = giro(2, -14, -6)
	p.pie = [Vector3(0.165, 0.105, 0.12), Vector3(-0.185, 0.105, -0.15)]; _imbraccia(p); return p

func ginocchio() -> Posa:
	var p := mira(); p.pel = Vector3(0, 0.55, 0); p.pie = [Vector3(0.13, 0.10, 0.34), Vector3(-0.15, 0.115, -0.36)]
	p.pie_q = [Quaternion.IDENTITY, giro(75)]; p.polo = [Vector3(0.1, 0.6, 1), Vector3(-0.1, -0.7, 0.8)]; return p

func _imbraccia(p: Posa) -> void:
	var cb := Basis(p.chs_q); var canna := Basis.looking_at(Vector3(0.03, 0, 1), Vector3.UP, true)
	p.arma_q = Quaternion((cb.transposed() * canna * Basis(g[J_GX], g[J_GY], g[J_GZ]).orthonormalized().transposed()).orthonormalized())
	var c := p.pel + Basis(p.pel_q) * (g[J_VITA] - g[J_PEL]); p.arma = cb.transposed() * (Vector3(-0.105, p.pel.y + 0.505, 0.165) - c)

## Corsa. f va da 0 a 1 in un ciclo di due passi (due caselle).
static func corsa(f: float) -> Posa:
	const APPOGGIO := 0.28; const PASSO := 0.36
	var p := Posa.new(); var o := sin(f * TAU)
	p.pel = Vector3(0.012 * o, 0.865 + 0.03 * cos((f - 0.14) * 2 * TAU + PI), 0.02); p.pel_q = giro(8, -9 * cos((f - 0.14) * TAU), 2 * o)
	p.chs_q = giro(17, 9 * cos((f - 0.14) * TAU), -2 * o); p.head_q = giro(4, -10, 0)
	for i in 2:
		var t := fposmod(f + 0.5 * i, 1.0); var x: float = [0.095, -0.095][i]
		if t < APPOGGIO:   # piede a terra: scorre indietro alla velocita del corpo
			var s := t / APPOGGIO; p.pie[i] = Vector3(x, 0.105 + 0.09 * maxf(0, s - 0.55) / 0.45, lerpf(PASSO, -PASSO, s)); p.pie_q[i] = giro(lerpf(-14, 0, minf(1, s * 4)) + 42 * maxf(0, s - 0.55) / 0.45)
		else:              # piede in aria: calcia indietro e torna avanti
			var s := (t - APPOGGIO) / (1 - APPOGGIO); var e := s * s * (3 - 2 * s)
			p.pie[i] = Vector3(x, 0.105 + 0.09 * (1 - s) + 0.30 * sin(PI * pow(s, 0.75)), lerpf(-PASSO, PASSO, e)); p.pie_q[i] = giro(lerpf(42, -14, e) + 30 * sin(PI * s) * (1 - s))
		p.polo[i] = Vector3(x, 0, 1)
	p.arma += Vector3(0.012 * o, 0.012 * cos(f * 2 * TAU), 0); return p

## Lancio con la sinistra, la destra tiene l'arma bassa: caricato, rilascio, fine del gesto.
static func lancio(k: int) -> Posa:
	var p := Posa.new(); p.libera = 1.0; p.arma += Vector3(-0.03, -0.10, 0.0); p.arma_q = giro(14, 0, 0)
	p.pie = [Vector3(0.165, 0.105, 0.20), Vector3(-0.185, 0.105, -0.20)]
	match k:
		0: p.pel = Vector3(-0.02, 0.90, -0.10); p.pel_q = giro(-4, 22); p.chs_q = giro(-12, 46, -6); p.head_q = giro(-6, 4); p.mano = Vector3(0.42, 0.52, -0.24)
		1: p.pel = Vector3(0.02, 0.93, 0.07); p.pel_q = giro(6, -8); p.chs_q = giro(16, -20, 5); p.head_q = giro(0, 0); p.mano = Vector3(0.24, 0.66, 0.36)
		_: p.pel = Vector3(0.02, 0.90, 0.09); p.pel_q = giro(8, -14); p.chs_q = giro(26, -34, 6); p.head_q = giro(4, 0); p.mano = Vector3(0.02, 0.16, 0.50)
	return p

## Coltellata con la sinistra, l'arma resta nella destra. k: 0 carica, 1 affondo.
static func affondo(k: float) -> Posa:
	var p := Posa.new(); p.libera = 1.0; p.arma += Vector3(-0.05, -0.12, -0.05); p.arma_q = giro(16, 0, 0)
	p.pie = [Vector3(0.165, 0.105, lerpf(0.05, 0.34, k)), Vector3(-0.185, 0.105, -0.24)]
	p.pel = Vector3(0, lerpf(0.88, 0.82, k), lerpf(-0.04, 0.17, k)); p.pel_q = giro(lerpf(0, 8, k), lerpf(16, -12, k)); p.chs_q = giro(lerpf(2, 22, k), lerpf(30, -30, k)); p.head_q = giro(lerpf(0, -8, k), 0)
	p.mano = Vector3(lerpf(0.36, 0.06, k), lerpf(0.26, 0.28, k), lerpf(0.02, 0.62, k)); return p

## Mentre ricarica, partendo dalla posa b. polso: dove va, visto dall'arma (x a sinistra, y in alto, z verso la bocca); INF = alla tasca sul petto.
## destra: lavora la mano destra, come con l'otturatore del cecchino.
func cambio(b: Posa, polso: Vector3, destra := false) -> Posa:
	var p := Posa.mix(b, b, 0.0); var sua := Basis(g[J_GX], g[J_GY], g[J_GZ]).orthonormalized()
	p.arma = b.arma.lerp(Vector3(-0.10, 0.40, 0.17), 0.8); p.arma_q = b.arma_q.slerp(giro(-20, -10, -8 if destra else 16), 0.8)
	p.chs_q = b.chs_q * giro(5, 0, 0); p.head_q = b.head_q * giro(16, 4, 0)
	var m := p.arma + Basis(p.arma_q) * (sua * polso) if polso.is_finite() else Vector3(0.15, 0.05, 0.19)
	if destra: p.destra = m; p.libera_d = 1.0
	else: p.mano = m; p.libera = 1.0
	return p

## Quello che la mano sinistra tiene mentre ricarica: il caricatore, oppure il nastro del Pesante. Lo toglie chi lo ha chiesto.
func caricatore(arma: String) -> BoneAttachment3D:
	var su := BoneAttachment3D.new(); su.bone_idx = FL; add_child(su); var r := get_bone_rest(FL).affine_inverse(); var polso := r * g[J_POL]; var d := (polso - r * g[J_GOL]).normalized()
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); var mat := StandardMaterial3D.new(); mat.roughness = 0.6; m.mesh = b; m.material_override = mat; su.add_child(m)
	b.size = {pesante = Vector3(0.035, 0.24, 0.05), speciale = Vector3(0.05, 0.22, 0.10)}.get(arma, Vector3(0.034, 0.19, 0.075)); mat.albedo_color = Color(0.80, 0.62, 0.26) if arma == "pesante" else Color(0.40, 0.35, 0.26)
	m.quaternion = Quaternion(Vector3.UP, d) * giro(28); m.position = polso + d * 0.13; return su

## Un coltello nella mano sinistra. Lo toglie chi lo ha chiesto.
func lama() -> BoneAttachment3D:
	var su := BoneAttachment3D.new(); su.bone_idx = FL; add_child(su); var r := get_bone_rest(FL).affine_inverse(); var polso := r * g[J_POL]; var d := (polso - r * g[J_GOL]).normalized(); var q := Quaternion(Vector3.UP, d)
	for k in 2:
		var m := MeshInstance3D.new(); var mat := StandardMaterial3D.new(); mat.metallic = 0.8 * k; mat.roughness = 0.6 - 0.35 * k; mat.albedo_color = [Color(0.03, 0.03, 0.03), Color(0.85, 0.88, 0.92)][k]; m.material_override = mat
		if k == 0: var b := BoxMesh.new(); b.size = Vector3(0.035, 0.15, 0.03); m.mesh = b
		else: var b := PrismMesh.new(); b.size = Vector3(0.05, 0.26, 0.012); m.mesh = b; mat.emission_enabled = true; mat.emission = Color(0.35, 0.38, 0.42)
		m.position = polso + d * (0.07 + 0.20 * k); m.quaternion = q; su.add_child(m)
	return su

## Chino in ginocchio con la sinistra che lavora davanti a se: casse e feriti. basso: quanto scende la mano; k muove la mano.
func chino(basso: float, k: float) -> Posa:
	var p := ginocchio(); p.pel = Vector3(0, 0.52, 0.02); p.chs_q = giro(lerpf(24, 44, basso), 10 + 8 * k, 0); p.head_q = giro(lerpf(20, 38, basso), 4 * k)
	p.arma = Vector3(-0.17, 0.26, 0.10); p.arma_q = giro(18, 0, 0); p.libera = 1.0
	p.mano = Vector3(0.10 + 0.13 * k, lerpf(0.16, 0.04, basso) + 0.05 * absf(k), 0.50); return p

## Due mani libere, arma appesa davanti con la canna in basso. sin e des: dove vanno i palmi, in metri del modello.
func _a_due_mani(p: Posa, sin: Vector3, des: Vector3) -> Posa:
	var cb := Basis(p.chs_q); var giu := Basis.looking_at(Vector3(0.42, -1, 0.10), Vector3(0, 0.2, 1), true); p.arma = Vector3(-0.17, 0.30, 0.15); p.arma_q = Quaternion((giu * Basis(g[J_GX], g[J_GY], g[J_GZ]).orthonormalized().transposed()).orthonormalized())
	var c := p.pel + Basis(p.pel_q) * (g[J_VITA] - g[J_PEL]); p.libera = 1.0; p.libera_d = 1.0
	for i in 2:   # il polso sta dietro al palmo, dalla parte del gomito
		var m: Vector3 = [sin, des][i]; var spalla := c + cb * (g[[J_SPL, J_SPR][i]] - g[J_VITA]); var v := cb.transposed() * (m - (m - (spalla + Vector3(0, -0.28, 0))).normalized() * PALMO - c)
		if i == 0: p.mano = v
		else: p.destra = v
	return p

const PALMO := 0.07

## In piedi, piegato sul lavoro. alto: bacino; avanti: quanto si sporge; chino e storto: gradi del busto.
func lavoro(alto: float, avanti: float, piega: float, storto: float, sin: Vector3, des: Vector3) -> Posa:
	var p := Posa.new(); p.pel = Vector3(0, alto, avanti); p.pel_q = giro(piega * 0.25, storto * 0.4); p.chs_q = giro(piega, storto); p.head_q = giro(piega * 0.5 + 14, storto * 0.3)
	p.pie = [Vector3(0.17, 0.105, 0.20), Vector3(-0.20, 0.105, -0.24)]; p.pie_q = [Quaternion.IDENTITY, giro(0, -18)]; return _a_due_mani(p, sin, des)

## In ginocchio davanti a qualcosa di basso, con tutte e due le mani.
func chinato(alto: float, piega: float, sin: Vector3, des: Vector3) -> Posa:
	var p := ginocchio(); p.pel = Vector3(0, alto, 0.0); p.pel_q = Quaternion.IDENTITY; p.chs_q = giro(piega, 0); p.head_q = giro(piega + 12); return _a_due_mani(p, sin, des)

## I palmi adesso, nel mondo: sinistro, destro.
func palmi() -> Array[Vector3]:
	var r: Array[Vector3] = []
	for k in [[FL, J_POL, J_GOL], [FR, J_POR, J_GOR]]: r.append(global_transform * (get_bone_pose(k[0]) * (get_bone_rest(k[0]).affine_inverse() * (g[k[1]] + (g[k[1]] - g[k[2]]).normalized() * PALMO))))
	return r

## Pugno sinistro alzato, l'arma resta nella destra. su: 0 raccolto, 1 in alto.
static func esulta(su: float) -> Posa:
	var p := Posa.new(); p.pel = Vector3(0, lerpf(0.86, 0.965, su), 0.0); p.chs_q = giro(lerpf(10, -9, su), lerpf(4, 14, su), 0); p.head_q = giro(lerpf(6, -18, su), 6)
	p.arma += Vector3(-0.03, -0.05, 0.0); p.arma_q = giro(lerpf(6, -10, su)); p.libera = 1.0; p.mano = Vector3(0.27, lerpf(0.42, 0.98, su), lerpf(0.26, 0.10, su)); return p


## I punti di un osso che sporgono di piu in ogni direzione. Si calcolano una volta per modello.
static var _sagome := {}
static func sagoma(m: Mesh, osso: int) -> PackedVector3Array:
	var chi := [m, osso]
	if _sagome.has(chi): return _sagome[chi]
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: int = a[Mesh.ARRAY_BONES].size() / v.size(); var dirs: Array[Vector3] = []; var top: Array[float] = []; var out := PackedVector3Array()
	for i in 27:
		if i == 13: continue
		dirs.append(Vector3(i % 3 - 1, i / 3 % 3 - 1, i / 9 - 1).normalized()); top.append(-INF); out.append(Vector3.ZERO)
	for i in range(0, v.size(), 11):
		if a[Mesh.ARRAY_BONES][i * n] != osso or a[Mesh.ARRAY_WEIGHTS][i * n] < 0.6: continue
		for k in dirs.size():
			var d := v[i].dot(dirs[k])
			if d > top[k]: top[k] = d; out[k] = v[i]
	_sagome[chi] = out; return out

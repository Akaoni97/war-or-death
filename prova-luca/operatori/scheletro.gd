class_name Scheletro
extends Skeleton3D
## Muove un operatore. Una Posa dice dove stanno bacino, busto, testa, piedi e arma;
## gambe e braccia si piegano da sole per arrivarci, cosi le mani restano sempre sull'arma.
## Misure in metri del modello, +Z avanti. Le ossa nascono in strumenti/ossa.py, nello stesso ordine.

## Le ultime cinque seguono l'arma: le mani che la stringono, il caricatore, cio che scorre (carrello, otturatore, pompa, canne) e l'attacco della cinghia.
enum {PEL, CHS, HEAD, ARMA, AL, FL, AR, FR, TL, SL, FTL, TR, SR, FTR, MANO_S, MANO_D, CARICA, SCORRE, CINGHIA}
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
# l'arma in mano (operatori/arma.gd): tutto visto dal suo sistema, calcio nell'origine, +Z canna, +Y alto
const ATTACCO := Vector3(0.018, 0, 0.20)      # dove nasce la cinghia nel modello del soldato
const FIANCO_CINGHIA := Vector3(-0.150, 0.03, 0.125)   # con una pistola in mano la cinghia resta sul petto, vista dalla vita
var sua := Basis.IDENTITY                     # com'e girata l'arma a riposo
var polsi: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var pezzi: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]   # caricatore e carrello, spostati dal loro posto
var segue := false                            # la sinistra va dietro a cio che scorre: la pompa, le canne della doppietta
var _cinghia := Vector3.ZERO                  # di quanto si sposta l'attacco; INF = sul petto
var _resta: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]   # la mano vista dall'avambraccio, quando non stringe l'arma
var _libere: Array[float] = [0.0, 0.0]
var _pugno: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # dal polso al centro del pugno, visto dall'arma
enum {AL_POSTO, IN_MANO, CADE}
var caricatore := AL_POSTO                    # dove sta il caricatore mentre si ricarica
var caduto_da := 0.0                          # da quanti secondi cade
var _tenuto := Transform3D.IDENTITY           # visto dalla mano che lo tiene
var _lasciato := Transform3D.IDENTITY         # dov'era quando la mano si e aperta


func prepara(giunti: PackedVector3Array) -> void:
	g = giunti
	var perni := [g[J_PEL], g[J_VITA], g[J_COLLO], g[J_ARMA], g[J_SPL], g[J_GOL], g[J_SPR], g[J_GOR], g[J_ANL], g[J_GIL], g[J_CAL], g[J_ANR], g[J_GIR], g[J_CAR], g[J_POL], g[J_POR], g[J_ARMA], g[J_ARMA], g[J_ARMA]]
	sua = Basis(g[J_GX], g[J_GY], g[J_GZ]).orthonormalized(); polsi = [sua.transposed() * (g[J_POL] - g[J_ARMA]), sua.transposed() * (g[J_POR] - g[J_ARMA])]
	for i in perni.size():
		add_bone("osso%d" % i); set_bone_rest(i, Transform3D(Basis.IDENTITY, perni[i])); set_bone_pose_position(i, perni[i])
	var r := Posa.new()
	for a in [[J_SPL, J_GOL, J_POL, POLO_GOMITO[0]], [J_SPR, J_GOR, J_POR, POLO_GOMITO[1]], [J_ANL, J_GIL, J_CAL, r.polo[0]], [J_ANR, J_GIR, J_CAR, r.polo[1]]]:
		var n: Vector3 = (g[a[2]] - g[a[0]]).cross(a[3]).normalized()
		_arto0.append(_asse(g[a[1]] - g[a[0]], n)); _arto0.append(_asse(g[a[2]] - g[a[1]], n))


## Cambia arma: dove vuole i polsi, dove stringono i pugni e dove si aggancia la cinghia (INF: resta sul petto, come con le pistole).
func monta(sui_polsi: Array[Vector3], sui_pugni: Array[Vector3], attacco: Vector3) -> void:
	polsi = sui_polsi; a_posto(); _cinghia = attacco - ATTACCO if attacco.is_finite() else attacco
	for i in 2: _pugno[i] = sui_pugni[i] - polsi[i]; set_bone_rest(MANO_S + i, Transform3D(Basis.IDENTITY, g[J_ARMA] + sua * polsi[i]))
	applica(Posa.new())   # a riposo le mani stringono l'arma: di qui si sa come stanno rispetto all'avambraccio
	for i in 2: _resta[i] = (Basis(get_bone_pose_rotation(FL + i * 2)).transposed() * Basis(get_bone_pose_rotation(ARMA))).orthonormalized()


## Caricatore e carrello tornano al loro posto.
func a_posto() -> void: pezzi = [Transform3D.IDENTITY, Transform3D.IDENTITY]; caricatore = AL_POSTO; segue = false


## Come sta il caricatore nella mano: lo stesso di quando lo spinge dentro, nella posa p.
func impugna_caricatore(p: Posa) -> void: applica(p); _tenuto = get_bone_pose(MANO_S).affine_inverse() * get_bone_pose(CARICA)
func molla_caricatore() -> void: _lasciato = get_bone_pose(CARICA); caduto_da = 0.0; caricatore = CADE


## Mani, caricatore, carrello e cinghia, quando arma e braccia sono gia al loro posto. libere: 0 stringe l'arma, 1 segue l'avambraccio.
func _dietro_l_arma(w: Vector3, wb: Basis, c: Vector3, cb: Basis, libere: Array[float], dita: Array[Vector3]) -> void:
	_libere = libere; var a := Transform3D(sua, Vector3.ZERO); var su := Transform3D(wb, w) * a; var via := a.affine_inverse()
	for i in 2:
		var t := su * (pezzi[1] if i == 0 and segue else Transform3D.IDENTITY); var k := libere[i]; var q := (t.basis * sua.transposed()).get_rotation_quaternion()
		if k > 0.0: q = q.slerp((Basis(get_bone_pose_rotation(FL + i * 2)) * _resta[i]).get_rotation_quaternion(), k)
		set_bone_pose_position(MANO_S + i, (t * polsi[i]).lerp(dita[i], minf(1.0, k * 6.0))); set_bone_pose_rotation(MANO_S + i, q)
		var p := su * pezzi[i] * via
		if i == 0 and caricatore == IN_MANO: p = get_bone_pose(MANO_S) * _tenuto
		elif i == 0 and caricatore == CADE: p = _lasciato.rotated_local(Vector3.RIGHT, 5.0 * caduto_da); p.origin.y = maxf(0.03, p.origin.y - 0.3 * caduto_da - 7.0 * caduto_da * caduto_da)
		set_bone_pose_position(CARICA + i, p.origin); set_bone_pose_rotation(CARICA + i, p.basis.get_rotation_quaternion())
	if _cinghia.is_finite(): _metti(CINGHIA, w + wb * (sua * _cinghia), wb)
	else: _metti(CINGHIA, c + cb * (FIANCO_CINGHIA - sua * ATTACCO), cb)


## Un punto dell'arma, dov'e adesso, nello spazio dello scheletro.
func dell_arma(p: Vector3) -> Vector3: return get_bone_pose_position(ARMA) + Basis(get_bone_pose_rotation(ARMA)) * (sua * p)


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
	var w := c + cb * p.arma; var wb := cb * Basis(p.arma_q); _metti(ARMA, w, wb); var dita: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for i in 2:
		var s: int = [J_SPL, J_SPR][i]; var h: int = [J_ANL, J_ANR][i]
		var presa := w + wb * (sua * (pezzi[1] * polsi[0] if i == 0 and segue else polsi[i]))
		if i == 0 and p.libera > 0: presa = presa.lerp(c + cb * p.mano, p.libera)
		if i == 1 and p.libera_d > 0: presa = presa.lerp(c + cb * p.destra, p.libera_d)
		dita[i] = _arto(i * 2, AL + i * 2, c + cb * (g[s] - g[J_VITA]), presa, g[s].distance_to(g[s + 1]), g[s + 1].distance_to(g[s + 2]), cb * POLO_GOMITO[i])
		var e := _arto(4 + i * 2, TL + i * 3, p.pel + pb * (g[h] - g[J_PEL]), p.pie[i], g[h].distance_to(g[h + 1]), g[h + 1].distance_to(g[h + 2]), p.polo[i])
		_metti(FTL + i * 3, e, Basis(p.pie_q[i]))
	_dietro_l_arma(w, wb, c, cb, [p.libera, p.libera_d], dita)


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

## Le ossa che non ci sono piu (effetti/smembra.gd): osso -> [osso a cui era attaccato, dove, visto da quello]. Restano chiuse nel punto del taglio, qualunque cosa faccia il resto del corpo.
var mozzati := {}
func mozza(quali: Array, giunto: Vector3, resta: int) -> void:
	for i: int in quali: mozzati[i] = [resta, get_bone_pose(resta).affine_inverse() * giunto]; set_bone_pose_scale(i, Vector3.ONE * 0.001)
	_process(0.0)

func _process(_dt: float) -> void:   # dopo la pedina, che le ha rimesse in fila
	for i: int in mozzati: set_bone_pose_position(i, get_bone_pose(mozzati[i][0]) * mozzati[i][1])

func arma_su() -> Vector3: return get_bone_pose(ARMA).basis * g[J_GY]

static func _terna(lato: Vector3, su: Vector3) -> Basis: var y := su.normalized(); var x := (lato - y * lato.dot(y)).normalized(); return Basis(x, y, x.cross(y))

## Mette le ossa dove dicono i punti di un Corpo. mollate: quanto ogni mano ha gia lasciato l'arma.
func da_punti(p: PackedVector3Array, su_arma: Vector3, mollate: Array[float] = []) -> void:
	var r := punti_a_riposo(); var mr := (r[0] + r[1]) / 2; var m := (p[0] + p[1]) / 2
	var pb := _terna(p[0] - p[1], p[2] - m) * _terna(r[0] - r[1], r[2] - mr).transposed(); _metti(PEL, m + pb * (g[J_PEL] - mr), pb)
	var cb := _terna(p[3] - p[4], p[5] - p[2]) * _terna(r[3] - r[4], r[5] - r[2]).transposed(); _metti(CHS, p[2] + cb * (g[J_VITA] - _pancia()), cb)
	var hb := _terna(cb.x, p[6] - p[5]) * _terna(Vector3.RIGHT, r[6] - r[5]).transposed(); _metti(HEAD, p[5], hb)
	var gz := (p[16] - p[15]).normalized(); var gy := (su_arma - gz * su_arma.dot(gz)).normalized(); _metti(ARMA, p[15], Basis(gy.cross(gz), gy, gz) * Basis(g[J_GX], g[J_GY], g[J_GZ]).orthonormalized().transposed())
	for i in 2:
		var s := 3 + i; var e := 7 + i * 4; _segmenti(i * 2, AL + i * 2, p[s], p[e], p[e + 1], cb * POLO_GOMITO[i])
		var k: Array = Corpo.GAMBA[i]; var t := Corpo.telaio(pb, r, p, k); _metti(TL + i * 3, p[k[0]], t[0]); _metti(SL + i * 3, p[k[1]], t[1])
		_metti(FTL + i * 3, p[k[2]], Corpo._porta(t[1], PUNTA, p[k[3]] - p[k[2]]))
	var ora := _libere
	if not mollate.is_empty(): ora = [maxf(_libere[0], mollate[0]), maxf(_libere[1], mollate[1])]
	_dietro_l_arma(p[15], Basis(get_bone_pose_rotation(ARMA)), get_bone_pose_position(CHS), cb, ora, [p[8], p[12]])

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

## Abbassa l'arma verso la gamba e con la sinistra cerca quella che ha addosso.
func ripone(b: Posa) -> Posa:
	var p := Posa.mix(b, b, 0.0); p.arma = b.arma + Vector3(-0.05, -0.15, -0.03); p.arma_q = b.arma_q * giro(38, 26, 0); p.chs_q = b.chs_q * giro(4, 20, 0); p.head_q = b.head_q * giro(10, 16, 0)
	p.libera = 1.0; p.mano = Vector3(0.16, 0.46, -0.16); return p

## Mentre ricarica, partendo dalla posa b. dove: il punto dell'arma da stringere (x a sinistra, y in alto, z verso la bocca), INF = la tasca sul petto, null = la mano resta sull'arma.
## destra: lavora la mano destra. gira: gradi in piu dell'arma, per chi la rovescia o la spezza.
func cambio(b: Posa, dove: Variant, destra := false, gira := Vector3.ZERO) -> Posa:
	var p := Posa.mix(b, b, 0.0)
	p.arma = b.arma.lerp(Vector3(-0.10, 0.40, 0.17), 0.8); p.arma_q = b.arma_q.slerp(giro(-20, -10, -8 if destra else 16) * giro(gira.x, gira.y, gira.z), 0.8)
	p.chs_q = b.chs_q * giro(5, 0, 0); p.head_q = b.head_q * giro(16, 4, 0)
	if dove == null: return p
	var cb := Basis(p.chs_q); var c := p.pel + Basis(p.pel_q) * (g[J_VITA] - g[J_PEL]); var m := Vector3(0.15, 0.05, 0.19)
	if dove.is_finite(): m = cb.transposed() * (_polso_per(int(destra), c + cb * (g[J_SPR if destra else J_SPL] - g[J_VITA]), cb, c + cb * (p.arma + Basis(p.arma_q) * (sua * dove))) - c)
	if destra: p.destra = m; p.libera_d = 1.0
	else: p.mano = m; p.libera = 1.0
	return p


## Dove deve stare il polso perche il pugno chiuda proprio su quel punto: la mano segue l'avambraccio, quindi si cerca per tentativi. Non muove niente.
func _polso_per(i: int, spalla: Vector3, cb: Basis, punto: Vector3) -> Vector3:
	var s: int = [J_SPL, J_SPR][i]; var m := punto; var prima: Array[Transform3D] = [get_bone_pose(AL + i * 2), get_bone_pose(FL + i * 2)]
	for k in 5: _arto(i * 2, AL + i * 2, spalla, m, g[s].distance_to(g[s + 1]), g[s + 1].distance_to(g[s + 2]), cb * POLO_GOMITO[i]); m = m.lerp(punto - Basis(get_bone_pose_rotation(FL + i * 2)) * (_resta[i] * (sua * _pugno[i])), 0.8)
	for k in 2: _metti(AL + i * 2 + k, prima[k].origin, prima[k].basis)
	return m


## Quello che la mano sinistra ha in mano mentre ricarica: nastro, cartucce, le sei palle del revolver. Lo toglie chi lo ha chiesto.
func in_mano(cosa: String) -> BoneAttachment3D:
	var su := BoneAttachment3D.new(); su.bone_idx = MANO_S; add_child(su); var perno := Node3D.new(); perno.transform = Transform3D(sua, sua * _pugno[0]); su.add_child(perno)
	var ottone := StandardMaterial3D.new(); ottone.albedo_color = Color(0.80, 0.60, 0.24); ottone.metallic = 0.6; ottone.roughness = 0.4; var rosso := StandardMaterial3D.new(); rosso.albedo_color = Color(0.60, 0.08, 0.06); rosso.roughness = 0.6
	var tubo := func(p: Vector3, r: float, l: float, m: Material, giu: bool) -> void:
		var n := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = l; c.radial_segments = 10; c.rings = 0; n.mesh = c; n.material_override = m; n.position = p; perno.add_child(n)
		if not giu: n.rotation_degrees.x = 90
	match cosa:
		"nastro": for i in 9: tubo.call(Vector3(0.0, 0.05 - i * 0.021, 0.0), 0.0075, 0.075, ottone, false)
		"lunetta": for i in 6: tubo.call(Vector3(sin(i * TAU / 6) * 0.0175, cos(i * TAU / 6) * 0.0175, 0.045), 0.0070, 0.045, ottone, false)
		_: for i in 2 if cosa == "cartucce" else 1: tubo.call(Vector3(i * 0.024, 0.0, 0.045), 0.0105, 0.055, rosso, false); tubo.call(Vector3(i * 0.024, 0.0, 0.015), 0.0112, 0.014, ottone, false)
	return su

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
	for i in 2:
		var m: Vector3 = [sin, des][i]; var v := cb.transposed() * (_polso_per(i, c + cb * (g[[J_SPL, J_SPR][i]] - g[J_VITA]), cb, m) - c)
		if i == 0: p.mano = v
		else: p.destra = v
	return p

## In piedi, piegato sul lavoro. alto: bacino; avanti: quanto si sporge; chino e storto: gradi del busto.
func lavoro(alto: float, avanti: float, piega: float, storto: float, sin: Vector3, des: Vector3) -> Posa:
	var p := Posa.new(); p.pel = Vector3(0, alto, avanti); p.pel_q = giro(piega * 0.25, storto * 0.4); p.chs_q = giro(piega, storto); p.head_q = giro(piega * 0.5 + 14, storto * 0.3)
	p.pie = [Vector3(0.17, 0.105, 0.20), Vector3(-0.20, 0.105, -0.24)]; p.pie_q = [Quaternion.IDENTITY, giro(0, -18)]; return _a_due_mani(p, sin, des)

## In ginocchio davanti a qualcosa di basso, con tutte e due le mani.
func chinato(alto: float, piega: float, sin: Vector3, des: Vector3) -> Posa:
	var p := ginocchio(); p.pel = Vector3(0, alto, 0.0); p.pel_q = Quaternion.IDENTITY; p.chs_q = giro(piega, 0); p.head_q = giro(piega + 12); return _a_due_mani(p, sin, des)

## Il Medico tattico sul kit aperto (kit_campo.gd): in ginocchio, busto avanti, tutte e due le mani dentro la cassetta. k da -1 a 1: cosa sta facendo.
func sul_kit(k: float) -> Posa:
	return chinato(0.46, 60.0 + 3.0 * absf(k), Vector3(-0.02 + 0.07 * k, 0.12 + 0.10 * maxf(0.0, k), 0.53), Vector3(-0.23 + 0.05 * k, 0.11 + 0.11 * maxf(0.0, -k), 0.52))


## Il centro dei pugni adesso, nel mondo: sinistro, destro.
func palmi() -> Array[Vector3]: return [global_transform * (get_bone_pose(MANO_S) * (sua * _pugno[0])), global_transform * (get_bone_pose(MANO_D) * (sua * _pugno[1]))]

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

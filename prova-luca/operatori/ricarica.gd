class_name Ricarica
## Come si ricarica ogni arma, istante per istante: dove vanno i pugni, cosa fanno il caricatore e cio che scorre.
## I tempi sono quelli dei suoni (RICARICHE in strumenti/suoni_armi.py): chi li cambia di qua li cambia anche di la.
## I posti si contano dai punti di ogni modello (ArmaInMano): lo stesso gesto va bene per armi diverse.
##
## mani: [quando ci arriva, quale mano, dove]. dove: un punto dell'arma, TASCA sul petto, o null = di nuovo sull'arma. In piu, se serve, quanto si gira l'arma (gradi).
## carica: [la mano lo afferra (meno di 0: cade da solo), lo lascia cadere, ne prende uno nuovo, e dentro].
## espelle: [quando, quanti bossoli escono]: solo le armi che non li buttano fuori da sole. scorre: [quando, quanto e indietro da 0 a 1]. tiene: cosa ha in mano la sinistra, da quando a quando. segue: la sinistra va dietro a cio che scorre.

const SIN := 0
const DES := 1
const TASCA := Vector3.INF
const GIU := Vector3(0.015, -0.17, -0.03)
const CERNIERA := Vector3(0, 0.046, 0.41)          # del coperchio dell'Orso, davanti
const PERNO := Vector3(0, -0.012, 0.398)           # delle canne della Talpa
const GRU := Vector3(0.002, -0.004, 0.0)           # del tamburo del Cinghiale


static func di(gesto: String, p: PackedVector3Array) -> Dictionary:
	var c := p[ArmaInMano.CARICA]; var m := p[ArmaInMano.MANETTA]; var r := p[ArmaInMano.ARRETRA]
	var l := DES if m.x < -0.028 else SIN; var via := m + Vector3(-0.025 if l == DES else 0.025, 0.01, 0)
	match gesto:
		"assalto": return {mani = [[0.12, SIN, c], [0.30, SIN, c + GIU], [0.48, SIN, TASCA], [0.64, SIN, c + GIU], [0.74, SIN, c], [1.08, SIN, m + Vector3(0.05, 0, 0)], [1.17, SIN, m], [1.38, SIN, m + Vector3(0.03, -0.01, 0)]],
			carica = [0.12, 0.30, 0.48, 0.74], scorre = [[0.0, 1], [1.14, 1], [1.18, 0]]}
		"medico": return {mani = [[0.12, SIN, c], [0.24, SIN, c + GIU], [0.36, SIN, TASCA], [0.48, SIN, c], [0.80, l, m], [0.94, l, m + r], [1.06, l, m]],
			carica = [0.12, 0.24, 0.36, 0.48], scorre = [[0.80, 0], [0.94, 1], [1.00, 1], [1.05, 0]]}
		"genio": return {mani = [[0.12, SIN, c], [0.32, SIN, c + GIU + Vector3(0, 0, 0.10)], [0.52, SIN, TASCA], [0.70, SIN, c], [1.20, l, m], [1.38, l, m + r], [1.58, l, m]],
			carica = [0.12, 0.32, 0.52, 0.70], scorre = [[1.22, 0], [1.38, 1], [1.54, 1], [1.59, 0]]}
		"esploratore": var f := Vector3(0.018, 0.0, 0.30); return {mani = [[0.14, SIN, TASCA], [0.40, SIN, TASCA], [0.58, SIN, c + GIU], [0.76, SIN, c], [1.12, SIN, f + Vector3(0.05, 0, 0)], [1.22, SIN, f], [1.42, SIN, f + Vector3(0.03, -0.01, 0)]],
			carica = [-1.0, 0.20, 0.38, 0.76], scorre = [[0.0, 1], [1.19, 1], [1.23, 0]]}
		"caricatore": return {mani = [[0.12, SIN, c], [0.30, SIN, c + GIU], [0.48, SIN, TASCA], [0.62, SIN, c + GIU], [0.72, SIN, c], [1.08, l, m], [1.22, l, m + r], [1.38, l, via]],
			carica = [0.12, 0.30, 0.48, 0.72], scorre = [[1.10, 0], [1.22, 1], [1.28, 1], [1.32, 0]]}
		"pistola": return {mani = [[0.20, SIN, TASCA], [0.38, SIN, TASCA], [0.52, SIN, c + GIU * 0.6], [0.62, SIN, c], [0.86, SIN, m], [0.95, SIN, m + r * 0.4], [1.10, SIN, m + Vector3(0.05, 0.03, -0.05)]],
			carica = [-1.0, 0.04, 0.36, 0.62], scorre = [[0.0, 1], [0.95, 1], [0.985, 0]]}
		"tamburo": var su := Vector3(-52, 0, 0); var fuori := Vector3(0.045, -0.02, c.z); return {mani = [[0.12, SIN, c], [0.24, SIN, fuori], [0.38, SIN, fuori + Vector3(0.0, 0.02, 0.05), su], [0.46, SIN, fuori + Vector3(0, 0.02, 0.0), su], [0.72, SIN, TASCA], [0.96, SIN, fuori + Vector3(0, 0.01, -0.05), Vector3(24, 0, 0)], [1.08, SIN, fuori + Vector3(0, 0.01, -0.03), Vector3(24, 0, 0)], [1.24, SIN, c], [1.36, SIN, c]],
			scorre = [[0.12, 0], [0.24, 1], [1.12, 1], [1.23, 0]], tiene = ["lunetta", 0.72, 1.04], espelle = [0.43, 6]}
		"pompa": var sella := Vector3(0.050, 0.010, 0.330); return {mani = [[0.14, SIN, sella], [0.34, SIN, c], [0.50, SIN, sella], [0.70, SIN, c], [0.92, SIN, null], [1.34, SIN, null]],
			scorre = [[0.96, 0], [1.08, 1], [1.14, 1], [1.26, 0]], segue = 0.90, tiene = ["cartuccia", 0.14, 0.32, 0.50, 0.68]}
		"doppietta": var dentro := Vector3(0.0, 0.045, 0.40); return {mani = [[0.10, SIN, null], [0.30, SIN, null, Vector3(-18, 0, 0)], [0.56, SIN, TASCA, Vector3(-8, 0, 0)], [0.84, SIN, dentro, Vector3(-8, 0, 0)], [0.98, SIN, dentro + Vector3(0, -0.015, 0.015), Vector3(-8, 0, 0)], [1.18, SIN, null, Vector3(-8, 0, 0)], [1.34, SIN, null, Vector3(-14, 0, 0)], [1.50, SIN, null]],
			scorre = [[0.12, 0], [0.26, 1], [1.20, 1], [1.32, 0]], segue = 0.0, tiene = ["cartucce", 0.56, 0.96], espelle = [0.27, 2]}
		"cecchino": return {mani = [[0.08, DES, m], [0.13, DES, _otturatore(0.35, r) * m], [0.22, DES, _otturatore(1.0, r) * m], [0.50, DES, _otturatore(1.0, r) * m], [0.64, DES, _otturatore(0.35, r) * m], [0.76, DES, m]],
			scorre = [[0.08, 0], [0.13, 0.35], [0.22, 1], [0.50, 1], [0.64, 0.35], [0.74, 0]], espelle = [0.21, 1]}
		"pesante": var cop := Vector3(0.0, 0.066, 0.225); var alto := _coperchio(1.0) * cop; return {mani = [[0.14, SIN, cop], [0.42, SIN, alto], [0.66, SIN, c + Vector3(0.03, 0.05, 0.0)], [0.98, SIN, Vector3(0.02, 0.06, 0.33)], [1.14, SIN, alto], [1.27, SIN, cop], [1.74, SIN, m], [1.94, SIN, m + r], [2.14, SIN, m], [2.50, SIN, m]],
			scorre = [[0.14, 0], [0.42, 1], [1.14, 1], [1.26, 0]], tiene = ["nastro", 0.66, 1.06]}
	return {mani = [[0.12, l, m], [0.30, l, m + r], [0.56, SIN, c], [0.76, SIN, c + GIU], [1.02, SIN, c], [1.52, l, m], [1.74, l, m + r], [1.94, l, m], [2.20, l, via]],   # l'arma speciale: tutto pesante
		carica = [0.56, 0.74, 0.80, 1.02], scorre = [[0.14, 0], [0.30, 1], [1.54, 1], [1.74, 1], [1.90, 1], [1.95, 0]]}


static func durata(gesto: String, p: PackedVector3Array) -> float: return di(gesto, p).mani[-1][0]


## Il valore di adesso in una tabella [quando, quanto].
static func quanto(v: Array, t: float) -> float:
	if t <= v[0][0]: return v[0][1] if t >= 0.0 and v[0][0] <= 0.0 else 0.0
	for i in range(1, v.size()): if t < v[i][0]: return lerpf(v[i - 1][1], v[i][1], smoothstep(0, 1, (t - v[i - 1][0]) / (v[i][0] - v[i - 1][0])))
	return v[-1][1]


static func _intorno(perno: Vector3, b: Basis) -> Transform3D: return Transform3D(b, perno - b * perno)
static func _coperchio(k: float) -> Transform3D: return _intorno(CERNIERA, Basis(Vector3.RIGHT, deg_to_rad(62.0 * k)))
static func _otturatore(k: float, r: Vector3) -> Transform3D: var t := _intorno(Vector3(0, 0.014, 0), Basis(Vector3.BACK, deg_to_rad(-58.0 * minf(1.0, k / 0.35)))); t.origin += r * maxf(0.0, (k - 0.35) / 0.65); return t


## Dove va il pezzo che si muove quando k passa da 0 (al suo posto) a 1 (tutto aperto). Per il revolver e il tamburo, per gli altri carrello, otturatore, canne o coperchio.
static func pezzo(gesto: String, p: PackedVector3Array, k: float) -> Transform3D:
	match gesto:
		"cecchino": return _otturatore(k, p[ArmaInMano.ARRETRA])
		"pesante": return _coperchio(k)
		"doppietta": return _intorno(PERNO, Basis(Vector3.RIGHT, deg_to_rad(40.0 * k)))
		"tamburo": return _intorno(GRU, Basis(Vector3.BACK, deg_to_rad(-92.0 * k)))
	return Transform3D(Basis.IDENTITY, p[ArmaInMano.ARRETRA] * k)


## Il tamburo del revolver girato di qualche camera.
static func camere(p: PackedVector3Array, quante: float) -> Transform3D: return _intorno(Vector3(0, 0.026, p[ArmaInMano.CARICA].z), Basis(Vector3.BACK, quante * TAU / 6))

class_name Corpo
extends RefCounted
## Il corpo quando non comanda piu il soldato: punti con un peso, tenuti insieme da ossa e giunti, che cadono e sbattono davvero.
## Da vivo i muscoli lo riportano alla posa: cosi accusa il colpo. Quando muore i muscoli cedono, e come cedono dipende dall'arma.
## Fatto a mano e non con la fisica del motore: al rallentatore resta fluido, costa poco e funziona anche nelle prove senza schermo.
## Lavora in metri del tavolo, con l'origine sulla casella del soldato e il pavimento a zero. Solo immagini: non sa niente di regole.

enum {AL, AR, PANCIA, SL, SR, COLLO, TESTA, GOL, POL, GIL, CAL, GOR, POR, GIR, CAR, CALCIO, CANNA}   # anche, spalle, gomiti, polsi, ginocchia, caviglie, arma
const PASSO := 1.0 / 120.0
const GIRI := 7
const PESO := 8.6
const LONTANO := 0.80        # il corpo resta vicino alla sua casella: il medico deve poterlo trovare
const MASSA := [12.0, 12.0, 14.0, 9.0, 9.0, 5.0, 5.0, 2.5, 1.6, 5.0, 2.8, 2.5, 1.6, 5.0, 2.8, 2.0, 2.0]
const GROSSO := [0.125, 0.125, 0.13, 0.105, 0.105, 0.10, 0.125, 0.055, 0.05, 0.07, 0.075, 0.055, 0.05, 0.07, 0.075, 0.05, 0.05]
const OSSA := [[AL, AR], [AL, PANCIA], [AR, PANCIA], [SL, SR], [SL, PANCIA], [SR, PANCIA], [COLLO, SL], [COLLO, SR], [COLLO, PANCIA], [TESTA, COLLO], [SL, GOL], [GOL, POL], [SR, GOR], [GOR, POR], [AL, GIL], [GIL, CAL], [AR, GIR], [GIR, CAR], [CALCIO, CANNA]]
## Giunti che non si piegano oltre: [a, b, minimo, massimo] in metri del modello. Massimo 0 = libero.
const LIMITI := [[AL, SL, 0.35, 0.53], [AR, SR, 0.35, 0.53], [AL, SR, 0.41, 0.61], [AR, SL, 0.41, 0.61], [TESTA, PANCIA, 0.38, 0.0], [TESTA, SL, 0.21, 0.36], [TESTA, SR, 0.21, 0.36],
	[AL, CAL, 0.34, 0.0], [AR, CAR, 0.34, 0.0], [SL, POL, 0.20, 0.0], [SR, POR, 0.20, 0.0], [GIL, GIR, 0.15, 0.85], [CAL, CAR, 0.16, 1.25], [PANCIA, GOL, 0.22, 0.0], [PANCIA, GOR, 0.22, 0.0], [PANCIA, POL, 0.19, 0.0], [PANCIA, POR, 0.19, 0.0],
	[TESTA, POL, 0.19, 0.0], [TESTA, POR, 0.19, 0.0], [GIL, PANCIA, 0.26, 0.0], [GIR, PANCIA, 0.26, 0.0], [GIL, CAR, 0.13, 0.0], [GIR, CAL, 0.13, 0.0]]
## La tracolla: l'arma cade ma resta addosso.
const TRACOLLA := [[CALCIO, COLLO, 0.42], [CALCIO, PANCIA, 0.46], [CANNA, PANCIA, 0.80]]
## Chi e a terra pian piano si distende: queste distanze crescono, cosi non resta raggomitolato.
const DISTESO := [[AL, CAL, 0.62], [AR, CAR, 0.70], [PANCIA, GIL, 0.50], [PANCIA, GIR, 0.52], [TESTA, AL, 0.62], [TESTA, AR, 0.62], [COLLO, GIL, 0.72], [COLLO, GIR, 0.76], [GIL, GIR, 0.20], [CAL, CAR, 0.26]]
const SOPRA := [PANCIA, SL, SR, COLLO, TESTA, GOL, POL, GOR, POR]
const GAMBE := [AL, AR, GIL, CAL, GIR, CAR]

## Come cade chi e colpito da ogni arma. busto, gambe: da quando a quando cedono i muscoli (secondi).
## spinta: velocita data al petto, bacino e gambe. su: quanto lo solleva. torce: quanto lo gira. passo: arretra prima di cedere. molla: quando perde l'arma. piega: si ripiega in avanti.
const MODI := {
	precisa = {busto = Vector2(0.0, 0.02), gambe = Vector2(0.0, 0.04), spinta = Vector3(3.9, 2.5, 0.8), su = 1.15, torce = 1.3, passo = 0.0, molla = Vector2(0.02, 0.06), piega = 0.0},
	pesante = {busto = Vector2(0.06, 0.30), gambe = Vector2(0.10, 0.30), spinta = Vector3(2.4, 1.6, 0.5), su = 0.3, torce = 3.4, passo = 0.10, tira = 7.5, molla = Vector2(0.0, 0.22), piega = 0.0},
	leggera = {busto = Vector2(0.12, 0.44), gambe = Vector2(0.20, 0.42), spinta = Vector3(1.9, 1.2, 0.3), su = 0.1, torce = 2.2, passo = 0.24, tira = 6.0, molla = Vector2(0.12, 0.45), piega = 0.0},
	carabina = {busto = Vector2(0.30, 0.70), gambe = Vector2(0.0, 0.14), spinta = Vector3(0.35, 0.3, 0.0), su = 0.0, torce = 0.8, passo = 0.0, molla = Vector2(0.55, 0.30), piega = 1.5},
	scoppio = {busto = Vector2(0.0, 0.02), gambe = Vector2(0.0, 0.02), spinta = Vector3(2.9, 2.9, 2.6), su = 3.5, torce = 4.5, passo = 0.0, molla = Vector2(0.0, 0.03), piega = 0.0},
	sfinito = {busto = Vector2(0.40, 0.85), gambe = Vector2(0.0, 0.34), spinta = Vector3.ZERO, su = 0.0, torce = 0.5, passo = 0.0, molla = Vector2(0.35, 0.60), piega = 0.7}}
## Chi resta vivo: spinta di ogni proiettile, quanto si allentano i muscoli, dopo quanto si riprende.
const ACCUSA := {precisa = [3.4, 0.05, 0.85], pesante = [1.5, 0.30, 0.60], leggera = [1.7, 0.35, 0.50], carabina = [1.4, 0.45, 0.45], scoppio = [3.0, 0.08, 0.90], sfinito = [0.8, 0.5, 0.4]}

var x: PackedVector3Array
var o: PackedVector3Array        # dov'erano al passo prima: la velocita sta qui
var mira: PackedVector3Array     # dove li vorrebbero i muscoli
var morto := false
var fermo := false
var caduto := false              # il busto ha toccato terra
var tempo := 0.0                 # dall'ultimo colpo, o da quando e morto
var tono := 1.0                  # muscoli di chi e vivo
var arma_su := Vector3.UP        # l'alto dell'arma: da sola gira finche non sta di piatto
var scatole: Array[AABB] = []
var modo := {}
var _tono0 := 1.0
var _ripresa := 0.5
var _w: PackedFloat32Array
var _l: PackedFloat32Array
var _lim: Array = []
var _mani: Array = []            # [polso, punto dell'arma, distanza]
var _molla := [INF, INF]
var _dir := Vector3.ZERO
var _resto := 0.0
var _quieto := 0.0
var _steso := 0.0           # quanto si e disteso, da 0 a 1
var _s := 1.0
var _c := RandomNumberGenerator.new()


func _init(punti: PackedVector3Array, riposo: PackedVector3Array, misura: float, ostacoli: Array[AABB], seme := -1) -> void:
	x = punti.duplicate(); o = punti.duplicate(); mira = punti.duplicate(); _s = misura
	if seme >= 0: _c.seed = seme
	else: _c.randomize()
	for m: float in MASSA: _w.append(1.0 / m)
	for r in OSSA: _l.append(riposo[r[0]].distance_to(riposo[r[1]]) * misura)
	for r in LIMITI:   # chi parte gia piegato (in ginocchio) non deve scattare
		var d := x[r[0]].distance_to(x[r[1]]); _lim.append([r[0], r[1], minf(r[2] * misura, d), maxf(r[3] * misura, d) if r[3] > 0.0 else INF])
	for m in [POL, POR]: for a in [CALCIO, CANNA]: _mani.append([m, a, x[m].distance_to(x[a])])
	for b in ostacoli: if not b.grow(0.02).has_point(x[PANCIA]) and not b.has_point(x[CAL]) and not b.has_point(x[CAR]): scatole.append(b)


func _spingi(i: int, v: Vector3) -> void: o[i] -= v * PASSO * _s
func _caso(a: float) -> float: return _c.randf_range(-a, a)


## Un proiettile (o una scheggia) su chi e ancora in piedi. dir: verso cui viaggia.
func colpo(dir: Vector3, arma: String) -> void:
	if morto: return
	var a: Array = ACCUSA[arma]; tempo = 0.0; fermo = false; _tono0 = minf(tono, a[1]); tono = _tono0; _ripresa = a[2]; _dir = dir
	var f: float = a[0] * _c.randf_range(0.8, 1.2); var lato := dir.cross(Vector3.UP); var parte := _c.randi() % (4 if arma != "precisa" else 2)
	for i: int in SOPRA: _spingi(i, dir * f * 0.45)
	match parte:   # dove prende: spalla, petto, fianco
		0: _spingi(SL, dir * f * 1.7); _spingi(GOL, dir * f * 1.5 + lato * 0.4)
		1: _spingi(SR, dir * f * 1.7); _spingi(GOR, dir * f * 1.5 - lato * 0.4)
		2: _spingi(COLLO, dir * f * 0.8); _spingi(TESTA, dir * f * 0.9 + lato * _caso(0.8))
		_: _spingi(PANCIA, dir * f * 1.4); _spingi(TESTA, -dir * f * 0.7); _spingi(AL if _c.randf() < 0.5 else AR, dir * f)
	if arma == "precisa": _spingi(TESTA, -dir * f * 0.5); _spingi(GIL if _c.randf() < 0.5 else GIR, dir * -0.8 + Vector3.DOWN)


## Da qui comanda la gravita.
func muori(dir: Vector3, arma: String) -> void:
	if morto: return
	morto = true; fermo = false; tempo = 0.0; tono = 1.0; dir = dir.rotated(Vector3.UP, _c.randfn(0.0, 0.28)); _dir = dir; modo = MODI.get(arma, MODI.sfinito).duplicate(); mira = x.duplicate()
	var lato := dir.cross(Vector3.UP); var k := _c.randf_range(0.85, 1.15); var gira: float = modo.torce * (1.0 if _c.randf() < 0.5 else -1.0) * _c.randf_range(0.6, 1.2); var sp: Vector3 = modo.spinta * k
	_molla = [modo.molla.x * _c.randf_range(0.8, 1.3), modo.molla.y * _c.randf_range(0.8, 1.3)]
	var cen := (x[PANCIA] + x[COLLO]) / 2
	for i: int in SOPRA: _spingi(i, dir * sp.x * (1.15 if i in [COLLO, TESTA] else 1.0) + Vector3.UP * modo.su + Vector3.UP.cross(x[i] - cen) * gira * 2.2)
	for i in [AL, AR]: _spingi(i, dir * sp.y + Vector3.UP * modo.su * 0.9)
	for i in [GIL, GIR, CAL, CAR]: _spingi(i, dir * sp.z + Vector3.UP * modo.su * 0.45 + lato * _caso(0.35))
	for i in [POL, POR]: _spingi(i, Vector3(_caso(1.2), _c.randf_range(0.0, 1.2), _caso(1.2)) * minf(1.0, sp.x / 2.0))
	if arma == "precisa":
		if _c.randf() < 0.4: _spingi(TESTA, dir * 3.2 + Vector3.UP); modo.colpo = "testa"   # la testa scatta e si porta dietro il corpo
		else: _spingi(TESTA, -dir * 1.6); _spingi(SL if gira > 0 else SR, dir * 2.4); modo.colpo = "petto"
	for i in [CALCIO, CANNA]: _spingi(i, dir * sp.x * 0.3 + Vector3(_caso(0.8), 0.8 + modo.su * 0.5, _caso(0.8)))
	if modo.piega > 0.0: var avanti := -dir; for i in [COLLO, TESTA, SL, SR]: _spingi(i, avanti * modo.piega * 0.35)


## Fa passare dt secondi. Restituisce i punti da disegnare, tra un passo e l'altro: al rallentatore non si vedono scatti.
func avanza(dt: float) -> PackedVector3Array:
	if fermo: return x
	_resto = minf(_resto + dt, PASSO * 14)
	while _resto >= PASSO: _resto -= PASSO; _passo()
	var q := _resto / PASSO; var out := PackedVector3Array(); out.resize(x.size())
	for i in x.size(): out[i] = o[i].lerp(x[i], q)
	return out


## Tutto subito: per i corpi che nessuno ha visto cadere.
func fino_in_fondo() -> void:
	for i in 420:
		_passo()
		if fermo: return


static func _cala(t: float, v: Vector2) -> float: return 1.0 - smoothstep(v.x, maxf(v.y, v.x + 0.001), t)


func _passo() -> void:
	tempo += PASSO; var freno := 0.996 if morto else 0.972
	if morto and tempo > 1.3: freno = 0.985 if tempo < 2.2 else 0.95
	for i in x.size():
		var p := x[i]; x[i] = p + (p - o[i]) * freno + Vector3(0, -PESO * PASSO * PASSO, 0); o[i] = p
	_muscoli()
	for g in GIRI:
		for k in OSSA.size(): _asta(OSSA[k][0], OSSA[k][1], _l[k])
		for l in _lim:
			var d := x[l[0]].distance_squared_to(x[l[1]])
			if d < l[2] * l[2]: _asta(l[0], l[1], l[2])
			elif d > l[3] * l[3]: _asta(l[0], l[1], l[3])
		for k in 4: if not morto or tempo < _molla[k / 2]: _asta(_mani[k][0], _mani[k][1], _mani[k][2])
		if morto:
			for l in TRACOLLA: if x[l[0]].distance_squared_to(x[l[1]]) > l[2] * l[2] * _s * _s: _asta(l[0], l[1], l[2] * _s)
			if _steso > 0.0: for l in DISTESO: _allarga(l[0], l[1], l[2] * _s, 0.22 * _steso)
		_cerniere(); _urti(g == GIRI - 1)
	var z := x[CANNA] - x[CALCIO]; z = z.normalized(); arma_su -= z * arma_su.dot(z)
	if morto and maxf(x[CANNA].y, x[CALCIO].y) < 0.22:   # l'arma si corica di fianco
		var piatto := z.cross(Vector3.UP); piatto *= 1.0 if piatto.dot(arma_su) >= 0.0 else -1.0; arma_su = arma_su.lerp(piatto, 0.09)
	arma_su = arma_su.normalized() if arma_su.length() > 0.01 else z.cross(Vector3.RIGHT).normalized()
	if not morto: return
	if tempo > _molla[1] and x[CANNA].y > 0.15: var via := Vector3(z.x, 0, z.z) if absf(z.y) < 0.98 else Vector3(z.y, 0, 0.3); x[CANNA] += via.normalized() * 0.0006; x[CANNA].y -= 0.0004   # da sola non sta in piedi
	if caduto:   # niente resta puntellato su un ginocchio o un gomito
		_steso = minf(1.0, _steso + PASSO / 0.5)
		for i in 15: if x[i].y > (GROSSO[i] + 0.06) * _s: x[i].y -= PESO * PASSO * PASSO * _steso
	if not caduto and (minf(x[PANCIA].y, x[COLLO].y) < 0.20 or tempo > 1.7): caduto = true
	var mosso := 0.0
	for i in x.size(): mosso = maxf(mosso, x[i].distance_squared_to(o[i]))
	_quieto = _quieto + PASSO if mosso < 0.0000016 else 0.0
	if (_quieto > 0.12 and _steso >= 1.0) or tempo > 3.4: fermo = true; o = x.duplicate()


## I muscoli tirano verso la posa. Da morto si spengono, prima le gambe o prima il busto secondo il modo.
func _muscoli() -> void:
	if not morto:
		tono = minf(1.0, _tono0 + (1.0 - _tono0) * smoothstep(0.08, _ripresa, tempo)); var k := 0.010 + 0.10 * tono * tono
		for i in x.size(): x[i] = x[i].lerp(mira[i], k)
		for i in [CAL, CAR]: x[i] = mira[i]; o[i] = mira[i]
		return
	if modo.has("tira") and tempo < modo.gambe.y + 0.12: for i: int in SOPRA: x[i] += _dir * modo.tira * PASSO * PASSO * _s * (1.3 if i in [COLLO, TESTA] else 1.0)   # barcolla all'indietro
	var b := _cala(tempo, modo.busto); var g := _cala(tempo, modo.gambe)
	if b <= 0.0 and g <= 0.0: return
	var via := Vector3.ZERO
	if modo.passo > 0.0: via = _dir * modo.passo * _s * smoothstep(0.0, 0.26, tempo)
	var bac := (x[AL] + x[AR] - mira[AL] - mira[AR]) / 2
	if b > 0.0:   # il busto resta dritto sopra il bacino, dovunque sia. Muscoli e basta: non spostano il corpo da soli
		var tot := Vector3.ZERO; var kg := 0.0
		var piega: Vector3 = -_dir * modo.piega * smoothstep(modo.busto.x - 0.1, modo.busto.y, tempo) * _s
		for i: int in SOPRA: var m: Vector3 = (mira[i] + bac + piega * maxf(0.0, mira[i].y - mira[AL].y) * 0.9 - x[i]) * 0.055 * b; x[i] += m; tot += m * MASSA[i]; kg += MASSA[i]
		tot.y = 0.0; tot /= kg + MASSA[AL] + MASSA[AR]
		for i: int in SOPRA: x[i] -= tot
		x[AL] -= tot; x[AR] -= tot
	if g > 0.0:
		for i: int in GAMBE: x[i] = x[i].lerp(mira[i] + via, 0.10 * g)
		if modo.passo > 0.0:   # un piede si alza e arretra, l'altro lo segue
			x[CAR].y += 0.012 * _s * g * maxf(0.0, sin(tempo / 0.16 * PI)) * float(tempo < 0.16); x[CAL].y += 0.012 * _s * g * maxf(0.0, sin((tempo - 0.12) / 0.16 * PI)) * float(tempo > 0.12 and tempo < 0.28)


func _asta(a: int, b: int, l: float) -> void:
	var d := x[b] - x[a]; var n := d.length()
	if n < 0.0001: return
	var wa := _w[a]; var wb := _w[b]; d *= (n - l) / (n * (wa + wb)); x[a] += d * wa; x[b] -= d * wb


## Come _asta, ma piano e solo per allontanare.
func _allarga(a: int, b: int, l: float, k: float) -> void:
	var d := x[b] - x[a]; var n := d.length()
	if n < l and n > 0.0001: d *= (n - l) / (n * (_w[a] + _w[b])) * k; x[a] += d * _w[a]; x[b] -= d * _w[b]


## Le ginocchia si piegano solo in avanti, i gomiti solo indietro.
func _cerniere() -> void:
	var f := (x[AL] - x[AR]).cross(x[PANCIA] - (x[AL] + x[AR]) / 2).normalized(); var p := (x[SL] - x[SR]).cross(x[COLLO] - x[PANCIA]).normalized()
	for t in [[AL, GIL, CAL, f, 0.012], [AR, GIR, CAR, f, 0.012], [SL, GOL, POL, -p, -0.03], [SR, GOR, POR, -p, -0.03]]:
		var v: Vector3 = t[3]; var d: float = t[4] - (x[t[1]] - (x[t[0]] + x[t[2]]) / 2).dot(v)
		if d > 0.0: x[t[1]] += v * d * 0.30; x[t[0]] -= v * d * 0.10; x[t[2]] -= v * d * 0.20


func _urti(ultimo: bool) -> void:
	for i in x.size():
		var p := x[i]; var r: float = GROSSO[i] * _s
		for b in scatole:
			var m := b.position - Vector3(r, r, r); var n := b.end + Vector3(r, r, r)
			if p.x <= m.x or p.y <= m.y or p.z <= m.z or p.x >= n.x or p.y >= n.y or p.z >= n.z: continue
			var q := [p.x - m.x, n.x - p.x, p.z - m.z, n.z - p.z, n.y - p.y]; var k := 0   # mai da sotto
			for j in range(1, 5): if q[j] < q[k]: k = j
			match k:
				0: p.x = m.x
				1: p.x = n.x
				2: p.z = m.z
				3: p.z = n.z
				_: p.y = n.y
			if ultimo: o[i] = o[i].lerp(p, 0.10 if k < 4 else 0.30)   # attrito
		if p.y < r:
			p.y = r
			if ultimo: var a := 0.34 if i < 7 else 0.20 - 0.17 * _steso; o[i] = Vector3(lerpf(o[i].x, p.x, a), lerpf(o[i].y, p.y, 0.8), lerpf(o[i].z, p.z, a))
		if ultimo and morto and i <= PANCIA:
			var l := Vector2(p.x, p.z)
			if l.length() > LONTANO: var v := Vector3(o[i].x, o[i].y, o[i].z); v.x = lerpf(v.x, p.x, 0.25); v.z = lerpf(v.z, p.z, 0.25); o[i] = v
		x[i] = p


## Il busto: dove esce il sangue.
func busto() -> Vector3: return (x[PANCIA] + x[SL] + x[SR]) / 3.0

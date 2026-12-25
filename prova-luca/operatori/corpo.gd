class_name Corpo
extends RefCounted
## Il corpo quando non comanda piu il soldato: punti con un peso, tenuti insieme da ossa e giunti, che cadono e sbattono davvero.
## Da vivo i muscoli lo riportano alla posa: cosi accusa il colpo. Quando muore i muscoli cedono, e come cedono dipende dall'arma.
## Fatto a mano e non con la fisica del motore: al rallentatore resta fluido, costa poco e funziona anche nelle prove senza schermo.
## Lavora in metri del tavolo, con l'origine sulla casella del soldato e il pavimento a zero. Solo immagini: non sa niente di regole.

enum {AL, AR, PANCIA, SL, SR, COLLO, TESTA, GOL, POL, GIL, CAL, GOR, POR, GIR, CAR, CALCIO, CANNA, PUL, PUR}   # anche, spalle, gomiti, polsi, ginocchia, caviglie, arma, punte dei piedi
const PASSO := 1.0 / 120.0
const GIRI := 7
const PESO := 8.6
const LONTANO := 0.80        # il corpo resta vicino alla sua casella: il medico deve poterlo trovare
const MASSA := [12.0, 12.0, 14.0, 9.0, 9.0, 5.0, 5.0, 2.5, 1.6, 5.0, 2.8, 2.5, 1.6, 5.0, 2.8, 2.0, 2.0, 1.0, 1.0]
const GROSSO := [0.145, 0.145, 0.13, 0.105, 0.105, 0.11, 0.150, 0.06, 0.055, 0.075, 0.085, 0.06, 0.055, 0.075, 0.085, 0.06, 0.06, 0.055, 0.055]
const OSSA := [[AL, AR], [AL, PANCIA], [AR, PANCIA], [SL, SR], [SL, PANCIA], [SR, PANCIA], [COLLO, SL], [COLLO, SR], [COLLO, PANCIA], [TESTA, COLLO], [SL, GOL], [GOL, POL], [SR, GOR], [GOR, POR], [AL, GIL], [GIL, CAL], [AR, GIR], [GIR, CAR], [CALCIO, CANNA], [CAL, PUL], [CAR, PUR]]
## Giunti che non si piegano oltre: [a, b, minimo, massimo] in metri del modello. Massimo 0 = libero.
const LIMITI := [[AL, SL, 0.35, 0.53], [AR, SR, 0.35, 0.53], [AL, SR, 0.41, 0.61], [AR, SL, 0.41, 0.61], [TESTA, PANCIA, 0.38, 0.0], [TESTA, SL, 0.21, 0.36], [TESTA, SR, 0.21, 0.36],
	[AL, CAL, 0.34, 0.0], [AR, CAR, 0.34, 0.0], [GIL, PUL, 0.36, 0.575], [GIR, PUR, 0.36, 0.575], [SL, POL, 0.20, 0.0], [SR, POR, 0.20, 0.0], [GIL, GIR, 0.15, 0.64], [CAL, CAR, 0.16, 1.10], [PANCIA, GOL, 0.22, 0.0], [PANCIA, GOR, 0.22, 0.0], [PANCIA, POL, 0.19, 0.0], [PANCIA, POR, 0.19, 0.0],
	[TESTA, POL, 0.19, 0.0], [TESTA, POR, 0.19, 0.0], [GIL, PANCIA, 0.26, 0.0], [GIR, PANCIA, 0.26, 0.0], [GIL, COLLO, 0.50, 0.0], [GIR, COLLO, 0.50, 0.0]]
## Le gambe: [anca, ginocchio, caviglia, punta, lato].
const GAMBA := [[AL, GIL, CAL, PUL, 1.0], [AR, GIR, CAR, PUR, -1.0]]
## Anca: seno dell'angolo massimo in fuori, in dentro (verso l'altra gamba), all'indietro. Oltre, le gambe si incrocerebbero.
const FUORI := 0.62
const DENTRO := 0.05
const INDIETRO := 0.34
## Le gambe hanno uno spessore: non si passano attraverso. [da, a, da, a, distanza]
const SPESSE := [[GIL, CAL, GIR, CAR, 0.165], [AL, GIL, GIR, CAR, 0.18], [AR, GIR, GIL, CAL, 0.18], [CAL, PUL, CAR, PUR, 0.13], [CAL, PUL, GIR, CAR, 0.14], [CAR, PUR, GIL, CAL, 0.14]]
## Attrito nei giunti: un corpo molle si piega, non sventola. [da, a, attrito, velocita massima di uno rispetto all'altro, a passo]
const GIUNTI := [[AL, AR, 0.0, 0.010], [AL, GIL, 0.030, 0.021], [AR, GIR, 0.030, 0.021], [GIL, CAL, 0.045, 0.021], [GIR, CAR, 0.045, 0.021], [CAL, PUL, 0.09, 0.009], [CAR, PUR, 0.09, 0.009]]
## La tracolla: l'arma cade ma resta addosso.
const TRACOLLA := [[CALCIO, COLLO, 0.42], [CALCIO, PANCIA, 0.46], [CANNA, PANCIA, 0.80]]
## Chi e a terra pian piano si distende: queste distanze crescono, cosi non resta raggomitolato.
const DISTESO := [[TESTA, AL, 0.62], [TESTA, AR, 0.62]]
const SOPRA := [PANCIA, SL, SR, COLLO, TESTA, GOL, POL, GOR, POR]
const GAMBE := [AL, AR, GIL, CAL, GIR, CAR, PUL, PUR]

## Come cade chi e colpito da ogni arma. busto, gambe: da quando a quando cedono i muscoli (secondi).
## spinta: velocita data al petto, bacino e gambe. su: quanto lo solleva (gambe_su: le gambe, rispetto al busto). rovescia: gambe avanti e testa indietro, radianti al secondo. torce: quanto lo gira. passo: arretra prima di cedere. molla: quando perde l'arma. piega: si ripiega in avanti.
const MODI := {
	precisa = {busto = Vector2(0.0, 0.02), gambe = Vector2(0.0, 0.04), spinta = Vector3(3.9, 2.5, 0.8), su = 1.15, torce = 1.3, passo = 0.0, molla = Vector2(0.02, 0.06), piega = 0.0},
	pesante = {busto = Vector2(0.06, 0.30), gambe = Vector2(0.10, 0.30), spinta = Vector3(2.4, 1.6, 0.5), su = 0.3, torce = 3.4, passo = 0.10, tira = 7.5, molla = Vector2(0.0, 0.22), piega = 0.0},
	leggera = {busto = Vector2(0.12, 0.44), gambe = Vector2(0.20, 0.42), spinta = Vector3(1.9, 1.2, 0.3), su = 0.1, torce = 2.2, passo = 0.24, tira = 6.0, molla = Vector2(0.12, 0.45), piega = 0.0},
	carabina = {busto = Vector2(0.30, 0.70), gambe = Vector2(0.0, 0.14), spinta = Vector3(0.35, 0.3, 0.0), su = 0.0, torce = 0.8, passo = 0.0, molla = Vector2(0.55, 0.30), piega = 1.5},
	rosa = {busto = Vector2(0.0, 0.03), gambe = Vector2(0.0, 0.06), spinta = Vector3(4.3, 4.6, 2.4), su = 1.75, torce = 1.0, passo = 0.0, molla = Vector2(0.03, 0.08), piega = 0.0},   # i pallini: lo prendono tutto insieme e lo portano via
	carrello = {busto = Vector2(0.0, 0.05), gambe = Vector2(0.0, 0.03), spinta = Vector3(0.2, 0.5, 0.8), su = 4.0, gambe_su = 1.1, rovescia = 5.2, torce = 1.6, passo = 0.0, molla = Vector2(0.05, 0.20), piega = 0.0},   # il ferro gli porta via le gambe: si rovescia per aria e ricade di schiena
	scoppio = {busto = Vector2(0.0, 0.02), gambe = Vector2(0.0, 0.02), spinta = Vector3(2.9, 2.9, 2.6), su = 3.5, torce = 4.5, passo = 0.0, molla = Vector2(0.0, 0.03), piega = 0.0},
	sfinito = {busto = Vector2(0.40, 0.85), gambe = Vector2(0.0, 0.34), spinta = Vector3.ZERO, su = 0.0, torce = 0.5, passo = 0.0, molla = Vector2(0.35, 0.60), piega = 0.7}}
## Chi resta vivo: spinta di ogni proiettile, quanto si allentano i muscoli, dopo quanto si riprende.
const ACCUSA := {precisa = [3.4, 0.05, 0.85], pesante = [1.5, 0.30, 0.60], leggera = [1.7, 0.35, 0.50], carabina = [1.4, 0.45, 0.45], rosa = [3.3, 0.06, 0.90], scoppio = [3.0, 0.08, 0.90], sfinito = [0.8, 0.5, 0.4]}

var x: PackedVector3Array
var o: PackedVector3Array        # dov'erano al passo prima: la velocita sta qui
var mira: PackedVector3Array     # dove li vorrebbero i muscoli
var morto := false
var canna := 0.82               # quanto e lunga l'arma dal calcio, in metri del modello
var fermo := false
var sagoma := PackedVector3Array()   # i punti piu sporgenti del busto: zaino, borse, mantello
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
var _energia := INF
var _posa: Array[Vector3] = [Vector3(0.12, 0.04, 0.1), Vector3(0.12, 0.16, 0.28)]   # come si stende ogni gamba: apertura, anca, ginocchio
var _da_terra := 0.0             # da quanto ha toccato terra
var _quieto := 0.0
var _steso := 0.0           # quanto si e disteso, da 0 a 1
var _s := 1.0
var in_volo := 0.0           # fino a quando puo stare lontano dalla sua casella
var _c := RandomNumberGenerator.new()
var _r: PackedFloat32Array       # ingombro di ogni punto adesso: zaino, tasche e visiera sporgono solo da una parte
var _rip: PackedVector3Array     # a riposo, per sapere com'e fatta una gamba dritta
var _torace: Basis               # riporta il busto a riposo
var _telai: Array = [[Basis(), Basis()], [Basis(), Basis()]]   # coscia e tibia di ogni gamba


func _init(punti: PackedVector3Array, riposo: PackedVector3Array, misura: float, ostacoli: Array[AABB], seme := -1) -> void:
	x = punti.duplicate(); o = punti.duplicate(); mira = punti.duplicate(); _s = misura; _rip = riposo; _torace = Scheletro._terna(riposo[SL] - riposo[SR], riposo[COLLO] - riposo[PANCIA]).transposed()
	if seme >= 0: _c.seed = seme
	else: _c.randomize()
	for m: float in MASSA: _w.append(1.0 / m)
	for r: float in GROSSO: _r.append(r * misura)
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
	var piu := _c.randi() % 2   # una gamba resta piu piegata dell'altra, mai due corpi uguali
	for n in 2: _posa[n] = Vector3(_c.randf_range(0.06, 0.30), _c.randf_range(0.0, 0.12) + (_c.randf_range(0.1, 0.5) if n == piu else 0.0), _c.randf_range(0.05, 0.25) + (_c.randf_range(0.2, 0.8) if n == piu else 0.0))
	if morto: return
	morto = true; fermo = false; tempo = 0.0; tono = 1.0; dir = dir.rotated(Vector3.UP, _c.randfn(0.0, 0.28)); _dir = dir; modo = MODI.get(arma, MODI.sfinito).duplicate(); mira = x.duplicate()
	var lato := dir.cross(Vector3.UP); var k := _c.randf_range(0.85, 1.15); var gira: float = modo.torce * (1.0 if _c.randf() < 0.5 else -1.0) * _c.randf_range(0.6, 1.2); var sp: Vector3 = modo.spinta * k
	_molla = [modo.molla.x * _c.randf_range(0.8, 1.3), modo.molla.y * _c.randf_range(0.8, 1.3)]
	var cen := (x[PANCIA] + x[COLLO]) / 2
	for i: int in SOPRA: _spingi(i, dir * sp.x * (1.15 if i in [COLLO, TESTA] else 1.0) + Vector3.UP * modo.su + Vector3.UP.cross(x[i] - cen) * gira * 2.2)
	for i in [AL, AR]: _spingi(i, dir * sp.y + Vector3.UP * modo.su * 0.9)
	for i in [GIL, GIR, CAL, CAR, PUL, PUR]: _spingi(i, dir * sp.z + Vector3.UP * modo.su * modo.get("gambe_su", 0.45) + lato * _caso(0.35))
	if modo.has("rovescia"): for i in 15: _spingi(i, lato.cross(x[i] - x[PANCIA]) * modo.rovescia / _s)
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
## Parte da un'altra casella e arriva nella sua volando. off: da dov'e a dov'era; quanto: secondi in aria.
func arriva_da(off: Vector3, quanto: float) -> void:
	var v := -off / quanto; in_volo = quanto + 0.15
	for i in x.size(): x[i] += off; mira[i] += off; o[i] = o[i] + off - v * PASSO


## Un sussulto di chi e gia a terra.
func scuoti(forza: float) -> void:
	if not morto: return
	fermo = false; _quieto = 0.0; _energia = INF; _da_terra = minf(_da_terra, 0.7)
	for i in x.size(): _spingi(i, Vector3(_caso(0.5), _c.randf_range(0.3, 1.0), _caso(0.5)) * forza * (1.6 if i in SOPRA else 0.7))


func fino_in_fondo() -> void:
	for i in 420:
		_passo()
		if fermo: return


static func _cala(t: float, v: Vector2) -> float: return 1.0 - smoothstep(v.x, maxf(v.y, v.x + 0.001), t)


func _passo() -> void:
	tempo += PASSO; var freno := 0.996 if morto else 0.972
	if morto: freno = lerpf(freno, 0.978, _steso) if tempo < 2.2 else 0.95
	var inizio := x.duplicate()
	for i in x.size():
		var p := x[i]; x[i] = p + (p - o[i]) * freno + Vector3(0, -PESO * PASSO * PASSO, 0); o[i] = p
	if morto: _frena()
	_muscoli(); if morto: _ingombri()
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
		_cerniere(); _anche(); _urti(g == GIRI - 1)
	var z := x[CANNA] - x[CALCIO]; z = z.normalized(); arma_su -= z * arma_su.dot(z)
	if morto and maxf(x[CANNA].y, x[CALCIO].y) < 0.22:   # l'arma si corica di fianco
		var piatto := z.cross(Vector3.UP); piatto *= 1.0 if piatto.dot(arma_su) >= 0.0 else -1.0; arma_su = arma_su.lerp(piatto, 0.09)
	arma_su = arma_su.normalized() if arma_su.length() > 0.01 else z.cross(Vector3.RIGHT).normalized()
	for i in x.size(): o[i] = x[i] - (x[i] - o[i]).limit_length(0.052)   # niente schizza via
	if not morto: return
	_stanca()
	if tempo > _molla[1] and x[CANNA].y > 0.15: var via := Vector3(z.x, 0, z.z) if absf(z.y) < 0.98 else Vector3(z.y, 0, 0.3); x[CANNA] += via.normalized() * 0.0006; x[CANNA].y -= 0.0004   # da sola non sta in piedi
	if caduto:   # niente resta puntellato su un ginocchio o un gomito
		_steso = minf(1.0, _steso + PASSO / 0.5); _da_terra += PASSO
		var su := smoothstep(0.30, 0.42, x[COLLO].y / _s) * _steso
		if su > 0.0:   # seduto sui talloni non ci resta: si rovescia su un fianco
			var l := x[SL] - x[SR]; l.y = 0.0; l = l.normalized() * (1.0 if x[SL].y < x[SR].y else -1.0) * su * 9.0 * PASSO * PASSO * _s; _energia = INF
			for i: int in SOPRA: x[i] += l * (1.0 if i != PANCIA else 0.4)
		var calma := smoothstep(0.8, 1.9, _da_terra)   # si assesta sempre piu piano, poi e fermo
		for i in x.size(): x[i] = x[i].lerp(inizio[i], calma); o[i] = o[i].lerp(x[i], calma)
		for i in 15: if x[i].y > _r[i] + 0.06 * _s: x[i].y -= PESO * PASSO * PASSO * _steso
	if not caduto and (minf(x[PANCIA].y, x[COLLO].y) < 0.27 or tempo > 1.7): caduto = true
	var mosso := 0.0
	for i in x.size(): mosso = maxf(mosso, x[i].distance_squared_to(o[i]))
	_quieto = _quieto + PASSO if mosso < 0.0000016 else 0.0
	if (_quieto > 0.12 and _steso >= 1.0) or tempo > 3.4: fermo = true; o = x.duplicate()


## Un corpo senza vita non guadagna energia: cade e si ferma. Quella che nasce dalle correzioni si toglie dal movimento.
func _stanca() -> void:
	var moto := 0.0; var alto := 0.0
	for i in x.size(): moto += MASSA[i] * (x[i] - o[i]).length_squared() / 2.0; alto += MASSA[i] * x[i].y * PESO * PASSO * PASSO
	if tempo > maxf(modo.busto.y, modo.gambe.y) and moto + alto > _energia:
		var k := sqrt(maxf(0.0, _energia - alto) / maxf(moto, 1e-12))
		for i in x.size(): o[i] = x[i] - (x[i] - o[i]) * k
		_energia = maxf(alto, _energia)
	else: _energia = moto + alto


## I muscoli tirano verso la posa. Da morto si spengono, prima le gambe o prima il busto secondo il modo.
func _muscoli() -> void:
	if not morto:
		tono = minf(1.0, _tono0 + (1.0 - _tono0) * smoothstep(0.08, _ripresa, tempo)); var k := 0.010 + 0.10 * tono * tono
		for i in x.size(): x[i] = x[i].lerp(mira[i], k)
		for i in [CAL, CAR, PUL, PUR]: x[i] = mira[i]; o[i] = mira[i]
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
	var d := x[b] - x[a]; var n := d.length(); d.y = 0.0; var piano := d.length()   # solo in orizzontale: non deve tenere su nessuno
	if n < l and piano > 0.0001: d *= (n - l) / (piano * (_w[a] + _w[b])) * k; x[a] += d * _w[a]; x[b] -= d * _w[b]


## I gomiti si piegano solo indietro.
func _cerniere() -> void:
	var p := (x[SL] - x[SR]).cross(x[COLLO] - x[PANCIA]).normalized()
	for t in [[SL, GOL, POL, -p, -0.03], [SR, GOR, POR, -p, -0.03]]:
		var v: Vector3 = t[3]; var d: float = t[4] - (x[t[1]] - (x[t[0]] + x[t[2]]) / 2).dot(v)
		if d > 0.0: x[t[1]] += v * d * 0.30; x[t[0]] -= v * d * 0.10; x[t[2]] -= v * d * 0.20


## Come e girata una gamba: la coscia segue il bacino, la tibia segue la coscia. Senza salti, comunque sia piegata.
static func telaio(bacino: Basis, r: PackedVector3Array, p: PackedVector3Array, k: Array) -> Array:
	var c := _piega(bacino, r[k[1]] - r[k[0]], p[k[1]] - p[k[0]]); return [c, _piega(c, r[k[2]] - r[k[1]], p[k[2]] - p[k[1]])]

## Prima la piega attorno all'asse del giunto, poi il resto: cosi non impazzisce nemmeno con il ginocchio contro il petto.
static func _piega(b: Basis, da: Vector3, a: Vector3) -> Basis:
	var v := b.transposed() * a; return _porta(b * Basis(Vector3.RIGHT, atan2(v.z, v.y) - atan2(da.z, da.y)), da, a)

static func _porta(b: Basis, da: Vector3, a: Vector3) -> Basis:
	var u := (b * da).normalized(); var v := a.normalized()
	return b if v == Vector3.ZERO or u.dot(v) < -0.9999 else Basis(Quaternion(u, v)) * b

func bacino() -> Basis: var m := (x[AL] + x[AR]) / 2; var mr := (_rip[AL] + _rip[AR]) / 2; return Scheletro._terna(x[AL] - x[AR], x[PANCIA] - m) * Scheletro._terna(_rip[AL] - _rip[AR], _rip[PANCIA] - mr).transposed()


## Anche e ginocchia vere: la coscia ha un'apertura, il ginocchio e una cerniera, il piede sta in linea con la tibia. E le gambe non si attraversano.
func _anche() -> void:
	if not morto: return
	var b := bacino(); var lat := b.x; var prima := x.duplicate()
	for n in 2:
		var k: Array = GAMBA[n]; var lato: float = k[4]
		var c := x[k[1]] - x[k[0]]; var l := c.length(); var fuori := c.dot(lat) * lato; var avanti := c.dot(b.z); var via := Vector3.ZERO
		if fuori < -DENTRO * l: via += lat * lato * (-DENTRO * l - fuori)
		elif fuori > FUORI * l: via += lat * lato * (FUORI * l - fuori)
		if avanti < -INDIETRO * l: via += b.z * (-INDIETRO * l - avanti)
		_coppia(k[0], k[1], via * 0.6)
		var t := telaio(b, _rip, x, k); _telai[n] = t; var tc: Basis = t[0]; var d := x[k[2]] - x[k[1]]; var ld := d.length(); via = Vector3.ZERO
		var storto := d.dot(tc.x); var gioco := 0.22 * ld   # un po' di giro la coscia lo concede
		if absf(storto) > gioco: via -= tc.x * (storto - signf(storto) * gioco)
		var oltre := d.dot(tc.z) - 0.03 * ld
		if oltre > 0.0: via -= tc.z * oltre
		_coppia(k[1], k[2], via * 0.6)
		var tt: Basis = t[1]; var q := x[k[3]] - x[k[2]]; via = -tt.x * (q.dot(tt.x) - clampf(q.dot(tt.x), -0.03, 0.03))
		if q.dot(tt.z) < 0.02: via += tt.z * (0.02 - q.dot(tt.z))
		_coppia(k[2], k[3], via * 0.6)
	for v in SPESSE:
		var r := Geometry3D.get_closest_points_between_segments(x[v[0]], x[v[1]], x[v[2]], x[v[3]]); var m: Vector3 = r[0] - r[1]; var d := m.length(); var lim: float = v[4] * _s
		if d >= lim: continue
		var segno := 1.0 if v[0] in [AL, GIL, CAL] else -1.0; var n := m / d if d > 0.01 else lat * segno
		if n.dot(lat) * segno < -0.3: n = lat * segno; d = -d   # gia passata di la: torna dalla sua parte
		var ta := clampf(x[v[0]].distance_to(r[0]) / maxf(0.001, x[v[0]].distance_to(x[v[1]])), 0.0, 1.0); var tb := clampf(x[v[2]].distance_to(r[1]) / maxf(0.001, x[v[2]].distance_to(x[v[3]])), 0.0, 1.0)
		var s := n * (lim - d) * 0.35
		for q in [[v[0], s * (1.0 - ta)], [v[1], s * ta], [v[2], -s * (1.0 - tb)], [v[3], -s * tb]]: x[q[0]] += q[1]; o[q[0]] += q[1] * 0.8
	_contraccolpo(prima, 0.8)


## Una gamba che gira spinge il busto dall'altra parte: senza questo contraccolpo il corpo si muoverebbe da solo e tremerebbe per terra.
const BUSTO := [AL, AR, PANCIA, SL, SR, COLLO, TESTA]
func _contraccolpo(prima: PackedVector3Array, fermo_: float) -> void:
	var c := Vector3.ZERO; var kg := 0.0
	for i: int in BUSTO: c += x[i] * MASSA[i]; kg += MASSA[i]
	c /= kg; var giro := Vector3.ZERO
	for i: int in GAMBE: giro += (prima[i] - c).cross(x[i] - prima[i]) * MASSA[i]
	if giro.length_squared() < 1e-14: return
	var ix := Vector3.ZERO; var iy := Vector3.ZERO; var iz := Vector3.ZERO
	for i: int in BUSTO: var r := x[i] - c; var q := r.length_squared() + 0.0004; var m: float = MASSA[i]; ix += (Vector3(q, 0, 0) - r * r.x) * m; iy += (Vector3(0, q, 0) - r * r.y) * m; iz += (Vector3(0, 0, q) - r * r.z) * m
	var w := (Basis(ix, iy, iz).inverse() * giro).limit_length(0.05)
	for i: int in BUSTO: var d := (x[i] - c).cross(w); x[i] += d; o[i] += d * fermo_


## Sposta il secondo punto rispetto al primo senza spostare il peso di tutti e due. fermo_: quanta parte non diventa velocita,
## perche un'articolazione che arriva a fine corsa si ferma, non da una spinta.
func _coppia(a: int, b: int, via: Vector3, fermo_ := 0.8) -> void:
	var w := _w[a] + _w[b]; var vb := via * _w[b] / w; var va := via * _w[a] / w
	x[b] += vb; x[a] -= va; o[b] += vb * fermo_; o[a] -= va * fermo_


## I giunti hanno attrito, e le gambe un resto di tono: in volo tornano verso una piega naturale invece di sventolare.
func _frena() -> void:
	for g in GIUNTI:
		var a: int = g[0]; var b: int = g[1]; var v := (x[b] - o[b]) - (x[a] - o[a]); v -= v.limit_length(g[3]) * (1.0 - float(g[2]) * (1.0 + 2.0 * _steso)); var w := _w[a] + _w[b]; o[b] += v * _w[b] / w; o[a] -= v * _w[a] / w
	var molle := lerpf(0.022, 0.048, _steso) * smoothstep(0.0, 0.12, tempo)
	var b := bacino(); var prima := x.duplicate()
	for n in 2:
		var k: Array = GAMBA[n]; var lato: float = k[4]
		var alto := minf(x[k[2]].y - _r[k[2]], x[k[1]].y - _r[k[1]]); var su := maxf(_steso, lerpf(0.2, 1.0, smoothstep(0.0, 0.15, alto)))   # con piede o ginocchio a terra spinge poco: non deve rialzarsi
		var gin := x[k[0]] + b * Vector3(lerpf(0.11, _posa[n].x, _steso) * lato, -0.94, lerpf(0.33, _posa[n].y, _steso)).normalized() * x[k[0]].distance_to(x[k[1]]); var tt: Basis = _telai[n][0]
		_coppia(k[0], k[1], (gin - x[k[1]]) * molle * su, 0.0)
		var cav := x[k[1]] + tt * Vector3(0, -0.90, lerpf(-0.42, -_posa[n].z, _steso)).normalized() * x[k[1]].distance_to(x[k[2]]); _coppia(k[1], k[2], (cav - x[k[2]]) * molle * su, 0.0)
	_contraccolpo(prima, 0.0)
	for i: int in BUSTO: x[i].y = minf(x[i].y, prima[i].y)   # le gambe molli non rialzano nessuno
	if _steso > 0.0: for i: int in GAMBE: x[i].y = minf(x[i].y, prima[i].y)   # e non restano per aria


## Lo zaino tiene la schiena sollevata, la visiera il viso, il caricatore l'arma: niente entra nel pavimento.
func _ingombri() -> void:
	var z := (x[SL] - x[SR]).cross(x[COLLO] - x[PANCIA]).normalized().y   # 1 = a pancia in su
	var b := Scheletro._terna(x[SL] - x[SR], x[COLLO] - x[PANCIA]) * _torace; var giu := [GROSSO[PANCIA], GROSSO[COLLO]]; var mezzo := (_rip[PANCIA].y + _rip[COLLO].y) / 2
	for v in sagoma: var k := int(v.y > mezzo); giu[k] = maxf(giu[k], minf(-(b * (v - _rip[COLLO if k else PANCIA])).y, 0.33))
	_gonfia(PANCIA, giu[0]); _gonfia(COLLO, giu[1]); _gonfia(TESTA, maxf(GROSSO[TESTA], -z * 0.20))
	_gonfia(CAL, _tacco(0)); _gonfia(CAR, _tacco(1)); _gonfia(CALCIO, maxf(GROSSO[CALCIO], absf(arma_su.y) * 0.16))
	var bocca := (x[CALCIO].y + (x[CANNA].y - x[CALCIO].y) * canna / 0.6) / _s; _gonfia(CANNA, maxf(maxf(GROSSO[CANNA], absf(arma_su.y) * 0.10), minf(x[CANNA].y / _s + (0.05 - bocca) * 0.6 / canna, 0.40) if bocca < 0.05 else 0.0), 0.02)

## Un ingombro cresce piano: di colpo farebbe saltare il corpo.
func _gonfia(i: int, r: float, passo := 0.006) -> void: _r[i] = minf(r * _s, _r[i] + passo)


## Quanto sta alta la caviglia perche tacco e suola non entrino nel pavimento, comunque sia girato il piede.
func _tacco(n: int) -> float:
	var k: Array = GAMBA[n]; var f := (x[k[3]] - x[k[2]]).normalized(); var d := x[k[2]] - x[k[1]]; d = (d - f * d.dot(f)).normalized()
	return maxf(GROSSO[k[2]], maxf(-(d * 0.066 - f * 0.135).y, -(d * 0.112 + f * 0.05).y) + absf(d.cross(f).y) * 0.055)


func _urti(ultimo: bool) -> void:
	for i in x.size():
		var p := x[i]; var r := _r[i]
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
			if ultimo: var a := 0.34 if i < 7 else 0.20 - 0.08 * _steso; o[i] = Vector3(lerpf(o[i].x, p.x, a), maxf(lerpf(o[i].y, p.y, 0.8), p.y - 0.002), lerpf(o[i].z, p.z, a))
		if ultimo and morto and i <= PANCIA:
			var l := Vector2(p.x, p.z)
			if l.length() > LONTANO and tempo > in_volo: var v := Vector3(o[i].x, o[i].y, o[i].z); v.x = lerpf(v.x, p.x, 0.25); v.z = lerpf(v.z, p.z, 0.25); o[i] = v
		x[i] = p


## Il busto: dove esce il sangue.
func busto() -> Vector3: return (x[PANCIA] + x[SL] + x[SR]) / 3.0

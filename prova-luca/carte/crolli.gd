class_name Crolli
## CROLLI (idea di Luca, 25/12/2026): le cose alte che si rompono cadono, e chi c'e sotto se ne accorge.
## Qui c'e solo dove cadono e i numeri. Chi si fa male lo decide BattagliaFisica; li usano anche l'anteprima e il computer.
##
## Cadono lontano da chi ha dato l'ultimo colpo; quelle lunghe due caselle sempre di fianco. Dove finiscono resta un mucchio che ripara e chiude il passo.

const CADE := true             # falso = regola spenta: si sbriciolano sul posto come prima
const DANNO := 2               # a chi c'e sotto. Lo scudo assorbe, il giubbotto no
## Quante caselle prendono oltre la base.
const LUNGHE := {p_scaffale_m = 1, p_scaffale_corto_m = 1, p_libreria_m = 1, p_armadio_m = 1, p_farmaci_m = 1, p_schedario_m = 1, p_distributore_m = 1, p_server_m = 1, p_mattoni_m = 1, p_bancarella_m = 1,
	p_faro_m = 1, p_lampione_m = 2, p_corsiaA_m = 1, p_corsiaB_m = 1, p_corsiaC_m = 1}


## Puo cadere? Un mucchio e gia caduto.
static func alto(o: Dictionary) -> bool: return CADE and LUNGHE.has(o.nome) and not o.has("mucchio")


## Da che parte va giu e cosa prende. Non cambia niente.
## da: da dove arriva il colpo. spinto: per il domino, la parte e gia decisa.
## Restituisce {verso, celle, urta, barili}. urta: le altre cose alte che si porta dietro. barili: quelli che schiaccia. Senza celle si sbriciola sul posto; vuoto = resta in piedi.
static func caduta(b: Board, o: Dictionary, da: Vector2i, spinto := Vector2i.ZERO) -> Dictionary:
	if not alto(o): return {}
	var versi := _versi(o, da)
	if spinto != Vector2i.ZERO:
		if spinto not in _possibili(o): return {}   # preso di testa non si muove
		versi = [spinto] as Array[Vector2i]
	var meglio := {}
	for v in versi:
		var c := _prova(b, o, v)
		if meglio.is_empty() or c.celle.size() > meglio.celle.size(): meglio = c
	return meglio


## I lati su cui puo cadere: una corsia o una cosa lunga solo di fianco.
static func _possibili(o: Dictionary) -> Array[Vector2i]:
	if o.has("bordi"): var v: Vector2i = o.bordi[0][1] - o.bordi[0][0]; return [v, -v]
	if o.celle.size() > 1: var l: Vector2i = o.celle[1] - o.celle[0]; var v := Vector2i(absi(l.y), absi(l.x)); return [v, -v]
	return Board.DIRS


## Il lato opposto a chi ha sparato. Se il colpo arriva esattamente di testa, o da li sopra, restano tutti e due: decide lo spazio libero.
static func _versi(o: Dictionary, da: Vector2i) -> Array[Vector2i]:
	var qui := Vector2i.ZERO; var tutte := caselle(o)   # il centro per quante caselle sono: niente virgole
	for c: Vector2i in tutte: qui += c
	var via := qui - da * tutte.size(); var out: Array[Vector2i] = []; var forte := 0
	for v in _possibili(o):
		var f := via.x * v.x + via.y * v.y
		if out.is_empty() or f > forte: out = [v]; forte = f
		elif f == forte: out.append(v)
	return out


## Le caselle dell'oggetto. Una corsia sta sul bordo: tutte quelle che tocca.
static func caselle(o: Dictionary) -> Array:
	if not o.has("bordi"): return o.celle
	var out := []; for k: Array in o.bordi: out.append_array(k)
	return out


static func _prova(b: Board, o: Dictionary, v: Vector2i) -> Dictionary:
	var out := {verso = v, celle = [] as Array[Vector2i], urta = [], barili = []}
	for q in _base(o, v):
		var c := q
		for i in LUNGHE[o.nome]:
			var n := c + v
			if not b.in_bounds(n): break
			if b.has_wall(c, n) and not (o.has("bordi") and i == 0):   # la corsia sta proprio su quel bordo: non si ferma da sola
				var k := b.corsia(c, n)
				if not k.is_empty() and alto(k) and k not in out.urta: out.urta.append(k)
				break
			if absi(b.quota(n) - b.quota(c)) > 1: break
			if b.is_crate(n):
				if b.barili.has(n) and n not in out.barili: out.barili.append(n)
				if b.rompibili.has(n) and alto(b.rompibili[n]) and b.rompibili[n] not in out.urta: out.urta.append(b.rompibili[n])
				break
			out.celle.append(n); c = n
	return out


## Da dove parte la caduta. Per una corsia, le caselle dalla parte opposta.
static func _base(o: Dictionary, v: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if o.has("bordi"): for k: Array in o.bordi: out.append(k[0] if k[1] - k[0] == v else k[1])
	else: out.assign(o.celle)
	return out


## Tutto quello che viene giu, domino compreso: elenco di `caduta`. Conta la mappa com'e adesso: basta per l'anteprima e per il computer.
static func catena(b: Board, o: Dictionary, da: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var visti := [o]; var giro := [[o, Vector2i.ZERO]]
	while not giro.is_empty():
		var p: Array = giro.pop_front(); var c := caduta(b, p[0], da, p[1])
		if c.is_empty(): continue
		c.o = p[0]; out.append(c)
		for g: Dictionary in c.urta: if g not in visti: visti.append(g); giro.append([g, c.verso])
	return out


## Un mucchio su quelle caselle taglierebbe in due la mappa? Allora ci si cammina sopra.
static func chiude(b: Board, celle: Array) -> bool:
	var lati: Array[Vector2i] = []
	for c: Vector2i in celle: for d in Board.DIRS: if c + d not in celle and b.is_walkable(c + d) and not b.has_wall(c, c + d) and c + d not in lati: lati.append(c + d)
	if lati.is_empty(): return true   # un buco senza uscita: meglio lasciarlo libero
	var visti := {lati[0]: true}; var giro: Array[Vector2i] = [lati[0]]; var i := 0
	while i < giro.size():
		var c := giro[i]; i += 1
		for d in Board.DIRS:
			var n := c + d
			if not visti.has(n) and n not in celle and b.is_walkable(n) and not b.has_wall(c, n): visti[n] = true; giro.append(n)
	return not lati.all(func(c: Vector2i) -> bool: return visti.has(c))

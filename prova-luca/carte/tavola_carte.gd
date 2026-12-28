class_name TavolaCarte
extends Board
## La stessa mappa, piu cio che cambia in partita: fumo e fuoco, barili esplosi, passaggi sbarrati.

var fumo: Dictionary[Vector2i, int] = {}   # casella -> turni di squadra rimasti
var fuoco: Dictionary[Vector2i, int] = {}  # come il fumo
var acqua: Dictionary[Vector2i, bool] = {}     # pozze: restano tutta la partita
var corrente: Dictionary[Vector2i, int] = {}   # acqua sotto tensione, come il fumo
var spenti: Dictionary[int, bool] = {}     # quadri staccati: posto nella lista `quadri`
var fisica := false                        # contano i materiali: la accende BattagliaFisica
var _senza_luce: Dictionary[Vector2i, bool] = {}   # caselle delle zone spente
var _sguardo := false                      # si cerca una linea di vista: i vetri la lasciano passare
var porte: Dictionary[Vector3i, Dictionary] = {}   # bordo -> {a, b, tipo, stato} (Porte). Chiusa, sta anche in _walls
var scaffali := {}                          # bordi chiusi da una corsia che qui non si rompe (zombie): non sono muri, la C4 non ci si attacca
var barricate: Dictionary[Vector3i, Array] = {}   # bordo -> tutti i bordi della stessa barricata, come coppie di caselle


static func da(b: Board) -> TavolaCarte:
	var t := TavolaCarte.new(b.size); t._crates = b._crates.duplicate(); t._walls = b._walls.duplicate(); t.barili = b.barili.duplicate(); t.quadri = b.quadri; t.quote = b.quote; t.ponti = b.ponti; t.muri_su = b.muri_su; t._salti = b._salti.duplicate(); t.feritoie = b.feritoie.duplicate(); t.cose = b.cose.duplicate(); t.suolo = b.suolo; t.pioggia = b.pioggia; t.finestre = b.finestre.duplicate()
	for c in b.rompibili: if b.rompibili[c].celle[0] == c: var o: Dictionary = b.rompibili[c].duplicate(); for q: Vector2i in o.celle: t.rompibili[q] = o
	if b is TavolaCarte: t.porte = b.porte.duplicate(true)
	for k in b.corsie:
		var o := b.corsie[k]
		if k == t._edge(o.bordi[0][0], o.bordi[0][1]): var mia := o.duplicate(); for q: Array in o.bordi: t.corsie[t._edge(q[0], q[1])] = mia
	return t


## Nel fumo o attraverso il fumo ci si vede solo da vicini.
func has_line_of_sight(from: Vector2i, to: Vector2i) -> bool:
	_sguardo = true; var ok := super(from, to); _sguardo = false
	if not ok: return false
	if fumo.is_empty(): return true
	var d := (to - from).abs()
	return maxi(d.x, d.y) <= 1 or not _nel_fumo(from, to)


## Si arriva da una casella all'altra con le mani, o con uno scoppio: niente muri e niente piano in mezzo.
func muri_liberi(from: Vector2i, to: Vector2i) -> bool:
	_mani = true; var ok := super.has_line_of_sight(from, to) and (quote.is_empty() or absi(quota(from) - quota(to)) <= 1); _mani = false; return ok


## Stesso percorso della linea di vista, estremi compresi.
func _nel_fumo(from: Vector2i, to: Vector2i) -> bool:
	var delta := (to - from).abs(); var passo := (to - from).sign(); var c := from; var fatti := Vector2i.ZERO
	while true:
		if fumo.has(c): return true
		if c == to: return false
		var lato := (1 + 2 * fatti.x) * delta.y - (1 + 2 * fatti.y) * delta.x
		var m := passo if lato == 0 else (Vector2i(passo.x, 0) if lato < 0 else Vector2i(0, passo.y))
		c += m; fatti += m.abs()
	return false


func passa_turno() -> void:
	for area: Dictionary in [fumo, fuoco, corrente]:
		for c: Vector2i in area.keys():
			area[c] -= 1
			if area[c] <= 0: area.erase(c)


# --- luci

## Stacca o riattacca un quadro. Restituisce se ora la luce c'e.
func gira_quadro(i: int) -> bool:
	if spenti.has(i): spenti.erase(i)
	else: spenti[i] = true
	_senza_luce.clear()
	for k in spenti: for c in Quadri.caselle(quadri[k]): _senza_luce[c] = true
	return not spenti.has(i)


func al_buio(c: Vector2i) -> bool:
	if not _senza_luce.has(c): return false
	for f: Vector2i in fuoco:
		var d := (f - c).abs()
		if maxi(d.x, d.y) <= Quadri.LUCE_FUOCO and muri_liberi(f, c): return false
	return true


func si_distingue(from: Vector2i, to: Vector2i) -> bool:
	if _senza_luce.is_empty(): return true
	var d := (to - from).abs(); return maxi(d.x, d.y) <= Quadri.VISTA_BUIO or not al_buio(to)


# --- barili e barricate

## Cartone, stoffa e piante non fermano niente.
func ripara(cell: Vector2i) -> bool: return super(cell) and not (fisica and Materiali.morbido(cose.get(cell, "")))


## Il Colosso (BattagliaColosso) spunta sopra a tutto: nelle sue caselle non c'e riparo che tenga.
var allo_scoperto := {}
func copre(target: Vector2i, dir: Vector2i, shooter: Vector2i) -> bool: return not allo_scoperto.has(target) and super(target, dir, shooter)


## Le corsie si rompono solo dove conta la fisica.
func ripari(target: Vector2i, shooter: Vector2i) -> Array[Dictionary]:
	if allo_scoperto.has(target): return []
	var out := super(target, shooter)
	if not fisica or corsie.is_empty(): return out
	var delta := shooter - target; var dist := delta.abs()
	for d: Vector2i in [Vector2i(signi(delta.x), 0) if dist.x >= dist.y else Vector2i.ZERO, Vector2i(0, signi(delta.y)) if dist.y >= dist.x else Vector2i.ZERO]:
		if d == Vector2i.ZERO: continue
		var o := corsia(target, target + d); if not o.is_empty() and o not in out: out.append(o)
	return out


## Un riparo distrutto: si passa, e non copre piu.
func abbatti(o: Dictionary) -> void:
	if o.has("bordi"): for b: Array in o.bordi: var k := _edge(b[0], b[1]); corsie.erase(k); _walls.erase(k)
	else: for c: Vector2i in o.celle: rompibili.erase(c); _crates.erase(c)


func togli_barile(c: Vector2i) -> void: barili.erase(c); _crates.erase(c)


## Il passaggio stretto tra due caselle vicine, come bordi da sbarrare: porte e strettoie fino a `largo` caselle.
## Vuoto se li il terreno e aperto o gia chiuso.
func varco(a: Vector2i, b: Vector2i, largo: int) -> Array:
	if finestra(a, b) >= 0: return [[a, b]] if is_walkable(a) and is_walkable(b) and barricata(a, b).is_empty() else []   # le assi inchiodate su una finestra
	if not is_walkable(a) or not is_walkable(b) or has_wall(a, b): return []
	var avanti := b - a; var fianco := Vector2i(avanti.y, avanti.x); var out := [[a, b]]
	for s in [1, -1]:
		var c := a
		while true:
			var n: Vector2i = c + fianco * s
			if not is_walkable(n) or not is_walkable(n + avanti) or has_wall(n, n + avanti): break
			if has_wall(c, n) and has_wall(c + avanti, n + avanti): break
			out.append([n, n + avanti]); c = n
			if out.size() > largo: return []
	return out


func sbarra(bordi: Array) -> void:
	for b in bordi: add_wall(b[0], b[1]); barricate[_edge(b[0], b[1])] = bordi


## I bordi della barricata tra due caselle vicine, vuoto se non c'e.
func barricata(a: Vector2i, b: Vector2i) -> Array:
	return barricate.get(_edge(a, b), []) if (a - b).length_squared() == 1 else []


## Tolte le assi, se c'era una finestra c'e ancora.
func libera(bordi: Array) -> void:
	for b in bordi: var k := _edge(b[0], b[1]); barricate.erase(k); if not finestre.has(k): _walls.erase(k)


# --- finestre (Finestre): il bordo resta un muro per i passi e per la copertura. Lo sguardo e i colpi ci passano; le mani e gli scoppi solo se e rotta.

func metti_finestra(a: Vector2i, b: Vector2i, stato := Finestre.Stato.INTERA) -> void: add_finestra(a, b, stato)


## -1 se tra le due caselle non c'e una finestra.
func finestra(a: Vector2i, b: Vector2i) -> int: return finestre.get(_edge(a, b), -1) if (a - b).length_squared() == 1 else -1


func has_wall(a: Vector2i, b: Vector2i) -> bool:
	var k := _edge(a, b)
	if not _walls.has(k): return false
	return (finestre.is_empty() and porte.is_empty()) or not _attraverso(k)


## Quello che si sta cercando adesso passa da quel vetro?
func _attraverso(k: Vector3i) -> bool: return _vetrata(k) and _sguardo and not _mani or (_sguardo or _mani) and finestre.has(k) and not barricate.has(k) and not (_mani and not Finestre.aperta(finestre[k]))


## Anche un colpo che va oltre il bersaglio (Traiettoria), e sulle mappe con le quote.
func _passa(a: Vector2i, b: Vector2i, h: int, den: int) -> bool:
	if super(a, b, h, den): return true
	if finestre.is_empty() and porte.is_empty(): return false
	var k := _edge(a, b)
	if _vetrata(k): return not _mani and h >= maxi(quota(a), quota(b)) * den
	return finestre.has(k) and not barricate.has(k) and not (_mani and not Finestre.aperta(finestre[k])) and h >= maxi(quota(a), quota(b)) * den


# --- porte (Porte): chiusa e un muro, aperta non c'e. Dall'oblo e dal vetro si guarda e si spara.

func metti_porta(a: Vector2i, b: Vector2i, tipo: Porte.Tipo, stato: Porte.Stato) -> void:
	var k := _edge(a, b); porte[k] = {a = a, b = b, tipo = tipo, stato = stato}
	if Porte.chiusa(stato): _walls[k] = true
	else: _walls.erase(k)


## Vuoto se tra le due caselle non c'e una porta chiusa.
func porta_chiusa(a: Vector2i, b: Vector2i) -> Dictionary:
	if porte.is_empty() or (a - b).length_squared() != 1: return {}
	var p: Dictionary = porte.get(_edge(a, b), {}); return p if not p.is_empty() and Porte.chiusa(p.stato) else {}


func apri_porta(a: Vector2i, b: Vector2i, stato: Porte.Stato) -> void:
	var k := _edge(a, b); porte[k].stato = stato
	if not barricate.has(k): _walls.erase(k)


func _vetrata(k: Vector3i) -> bool: return porte.has(k) and Porte.chiusa(porte[k].stato) and Porte.trasparente(porte[k].tipo)


## I due lati di un bordo.
static func lati(k: Vector3i) -> Array[Vector2i]: var a := Vector2i(k.x, k.y); return [a, a + (Vector2i.RIGHT if k.z == 0 else Vector2i.DOWN)]


## Le finestre che la linea da qui a li attraversa. Per uno spigolo passa dal lato che ne ha meno.
func finestre_tra(from: Vector2i, to: Vector2i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []; var delta := (to - from).abs(); var passo := (to - from).sign(); var c := from; var fatti := Vector2i.ZERO
	while c != to:
		var lato := (1 + 2 * fatti.x) * delta.y - (1 + 2 * fatti.y) * delta.x
		var strade := []
		if lato <= 0: strade.append([c, c + Vector2i(passo.x, 0)])
		if lato >= 0: strade.append([c, c + Vector2i(0, passo.y)])
		if lato == 0: for s in strade: s.append(c + passo)
		var meglio: Array[Vector3i] = []; var trovata := false
		for s: Array in strade:
			var vetri: Array[Vector3i] = []; var libera_ := true
			for i in s.size() - 1:
				var k := _edge(s[i], s[i + 1])
				if finestre.has(k): vetri.append(k)
				elif _walls.has(k) and not _vetrata(k): libera_ = false
			if libera_ and (not trovata or vetri.size() < meglio.size()): meglio = vetri; trovata = true
		out.append_array(meglio); var n: Vector2i = strade[0][-1]; fatti += (n - c).abs(); c = n
	return out

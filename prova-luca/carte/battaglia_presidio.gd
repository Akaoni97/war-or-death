class_name BattagliaPresidio
extends BattagliaMana
## La SOPRAVVIVENZA ZOMBIE al Presidio: le regole sono quelle di sempre (BattagliaMana). Cambia solo dove si comincia, da dove entrano i morti e dove si esce, che qui li dice la mappa.

const MAI_ADDOSSO := 3         # caselle: se i suoi ingressi sono tutti sorvegliati i morti entrano lo stesso, ma non in braccio a qualcuno


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaMana:
	if not m is MappaPresidio: return BattagliaMana.crea(m, tavola, sd, ruoli)
	var us := squadra(m, tavola, ruoli)
	for i in us.size(): us[i].cell = m.partenze[0][i]; us[i].verso = Vector2i.DOWN
	return BattagliaPresidio.new(tavola, us, sd, m.casse_carte, Bottino.dove(m))


## Come BattagliaOndate.ingressi, ma sulle caselle della mappa: lontano dalla squadra e non sotto i suoi occhi, dai lati di quest'orda.
func ingressi() -> Array[Vector2i]:
	var miei: Array[Vector2i] = []; for u in living(0): miei.append(u.cell)
	var suoi: Array[Vector2i] = []; for l in 4: if lati.is_empty() or l in lati: suoi.append_array(MappaPresidio.INGRESSI[l])
	var out: Array[Vector2i] = []; var tutte: Array[Vector2i] = []
	for prova: Array[Vector2i] in [suoi, _tutti()]:
		var libere: Array[Vector2i] = prova.filter(func(c: Vector2i) -> bool: return board.is_walkable(c) and not _is_occupied(c))
		out = _oltre(libere, miei, Zombie.LONTANI).filter(func(c: Vector2i) -> bool: return not _vede(0, c))
		if out.is_empty(): out = _oltre(libere, miei, Zombie.LONTANI_VISTI)
		if out.is_empty(): out = _oltre(libere, miei, MAI_ADDOSSO)
		if not out.is_empty(): return out
		tutte = libere
	return tutte   # uno di guardia su ogni ingresso: passano da quello che resta



static func _tutti() -> Array[Vector2i]:
	var out: Array[Vector2i] = []; for l in MappaPresidio.INGRESSI: out.append_array(l)
	return out


static func _oltre(celle: Array[Vector2i], miei: Array[Vector2i], quanto: int) -> Array[Vector2i]: return celle.filter(func(c: Vector2i) -> bool: return miei.all(func(u: Vector2i) -> bool: return (u - c).length_squared() >= quanto ** 2))


## L'uscita e sempre la stessa: la galleria della metropolitana.
func _apri(ev: Array[Dictionary]) -> void:
	if _fermi: return
	uscita.assign(MappaPresidio.USCITA); ev.append({type = "exit", cells = uscita.duplicate(), seen_by = [0, 1]})

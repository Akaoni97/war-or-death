class_name CpuRazze
extends CpuOrda
## La testa del Carrellista: chi ha gia preso la mira parte prima di tutti; gli altri cercano la fila giusta. Finto morto e Bruciato fanno i morti qualsiasi.


func choose(battle: Battle) -> Dictionary:
	var b := battle as BattagliaRazze
	if b != null and not b.is_over and b.current_team == team:
		for z: UnitaZombie in b.living(team): if z.ap > 0 and z.carica != Vector2i.ZERO: return {type = "charge", unit = z.id}
	return super(battle)


func _pensa(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var o := b as BattagliaRazze
	if o == null or not BattagliaRazze.razza(z, Zombie.Tipo.CARRELLISTA) or z.accoltellato or not o.mordibili(z).is_empty(): return super(b, z)
	var fila := o.allineati(z)
	if not fila.is_empty(): return {type = "aim", unit = z.id, dir = _la_piu_piena(o, z, fila)}
	var preda := o.vede_chi(z)
	if preda == null: return super(b, z)
	var c := _dove_mirare(o, z, preda) if z.ap > 1 else z.cell
	if c != z.cell: return {type = "move", unit = z.id, to = c}
	var pista := _pista(o, z, preda.cell)   # da qui non ce la fa: si porta dove la corsa sarebbe libera, anche girando attorno
	if pista == z.cell: return super(b, z)
	z.meta = pista; var a := _verso(b, z); return super(b, z) if a.is_empty() else a


## La casella piu vicina a lui da cui la corsa arriverebbe a quella della preda. La sua, se non ce n'e.
static func _pista(o: BattagliaRazze, z: UnitaZombie, preda: Vector2i) -> Vector2i:
	var passi := distances(o.board, [z.cell] as Array[Vector2i]); var meglio := z.cell; var meno := 1 << 30
	for d in Board.DIRS:
		var c := preda
		for i in Bestiario.RINCORSA:
			if o._contro(c - d, c) != "": break
			c -= d
			if i + 1 >= Bestiario.RINCORSA_MINIMA and passi.get(c, 1 << 30) < meno: meno = passi[c]; meglio = c
	return meglio


## La fila con dentro piu soldati; a parita, quella col piu vicino.
static func _la_piu_piena(o: BattagliaRazze, z: UnitaZombie, fila: Dictionary[Vector2i, Unit]) -> Vector2i:
	var meglio: Vector2i = fila.keys()[0]; var punti := -INF
	for d in fila:
		var celle := o.rincorsa(z.cell, d); var p: float = -0.1 * (fila[d].cell - z.cell).length() + o.living(0).filter(func(x: Unit) -> bool: return x.cell in celle).size()
		if p > punti: punti = p; meglio = d
	return meglio


## La casella piu comoda da cui avrebbe qualcuno in linea: chi sta guardando, o un altro che vede.
static func _dove_mirare(o: BattagliaRazze, z: UnitaZombie, preda: Unit) -> Vector2i:
	var meglio := z.cell; var meno := 1 << 30
	for c: Vector2i in o.reachable(z):
		var v := (c - z.cell).length_squared()
		if v < meno and v > 0 and Board.DIRS.any(func(d: Vector2i) -> bool: return o.in_fila(z, c, d, preda) != null): meno = v; meglio = c
	return meglio

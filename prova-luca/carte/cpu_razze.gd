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
	var c := _dove_mirare(o, z) if z.ap > 1 else z.cell
	return super(b, z) if c == z.cell else {type = "move", unit = z.id, to = c}


## La fila con dentro piu soldati; a parita, quella col piu vicino.
static func _la_piu_piena(o: BattagliaRazze, z: UnitaZombie, fila: Dictionary[Vector2i, Unit]) -> Vector2i:
	var meglio: Vector2i = fila.keys()[0]; var punti := -INF
	for d in fila:
		var celle := o.rincorsa(z.cell, d); var p: float = -0.1 * (fila[d].cell - z.cell).length() + o.living(0).filter(func(x: Unit) -> bool: return x.cell in celle).size()
		if p > punti: punti = p; meglio = d
	return meglio


## La casella piu comoda da cui avrebbe in linea chi sta guardando.
static func _dove_mirare(o: BattagliaRazze, z: UnitaZombie) -> Vector2i:
	var preda := o.vede_chi(z); var meglio := z.cell; var meno := 1 << 30
	if preda == null: return meglio
	for c: Vector2i in o.reachable(z):
		var v := (c - z.cell).length_squared()
		if v < meno and v > 0 and Board.DIRS.any(func(d: Vector2i) -> bool: return o.in_fila(z, c, d, preda) == preda): meno = v; meglio = c
	return meglio

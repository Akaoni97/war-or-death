class_name CpuOndate
extends CpuInfezione
## La testa dei morti nelle orde: come sempre, ma una radiosveglia che suona viene prima di tutto, tranne di chi hanno gia addosso.

const GIRO_MASSIMO := 30      # passi: oltre, il giro largo non vale la pena


func _pensa(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var o := b as BattagliaOndate; var m := b as BattagliaMana
	if m != null and m.cane_mordibile(z) and m.mordibili(z).is_empty(): return {type = "bite_cane", unit = z.id}
	if o != null and z.tipo == Zombie.Tipo.URLATORE and z.era < 0:   # urla e viene avanti: qui non resta a guardare da lontano
		var chi := o.vede_chi(z)
		if chi != null and z.has_shot: z.meta = chi.cell; return {} if o._vicina(z.cell, chi.cell) else _verso(b, z)
	if o == null or z.boss() or o.sveglie.is_empty() or not o.mordibili(z).is_empty() or z.accoltellato: return super(b, z)
	var c := o.sveglia_per(z)
	if c == BattagliaTattica.NESSUNA: return super(b, z)
	z.meta = c; return {} if maxi(absi(c.x - z.cell.x), absi(c.y - z.cell.y)) <= 1 else _verso(b, z)


## Imbottigliato dietro gli altri: prima cerca un'altra strada, poi la vetrina che ha accanto, se no si leva di mezzo. Senza, in un passaggio stretto facevano la fila per sempre.
func _verso(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var a := super(b, z)
	if not a.is_empty() or b._tz() == null or not b.living(team).any(func(x: Unit) -> bool: return x != z and (x.cell - z.cell).length_squared() <= 2): return a
	var c := _giro_largo(b, z)
	if c != z.cell: return {type = "move", unit = z.id, to = c}
	var f := b.finestre_vicine(z)
	for q in f:
		if not Finestre.aperta(f[q]): return {type = "smash", unit = z.id, to = q}
		if q in b.scavalcabili(z): return {type = "climb", unit = z.id, to = q}
	return _ciondola(b, z)


## La casella che lo porta piu vicino alla meta senza passare dove stanno gli altri morti. La sua, se non c'e strada o se girarci attorno e troppo lungo.
static func _giro_largo(b: BattagliaZombie, z: UnitaZombie) -> Vector2i:
	var pieni := {}; for x in b.living(z.team): if x != z: pieni[x.cell] = true
	var passi := {z.meta: 0}; var fila: Array[Vector2i] = [z.meta]; var i := 0
	while i < fila.size():
		var c := fila[i]; i += 1
		if passi[c] >= GIRO_MASSIMO: break
		for d in Board.DIRS:
			var n := c + d
			if passi.has(n) or pieni.has(n) or not b.board.is_walkable(n) or b.board.has_wall(c, n): continue
			passi[n] = passi[c] + 1; fila.append(n)
	var meglio := z.cell; var meno: int = passi.get(z.cell, 999)
	for c: Vector2i in b.reachable(z): if passi.get(c, 999) < meno: meno = passi[c]; meglio = c
	return meglio

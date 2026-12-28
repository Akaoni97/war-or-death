class_name CpuColosso
extends CpuOndate
## La testa dei morti nella campagna: come sempre, piu il Colosso. Schiaccia chi ha accanto, se no fa un passo verso il piu vicino passando attraverso quello che trova.


func _pensa(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	if BattagliaColosso.attaccato(z): return {}
	if not BattagliaColosso.grande(z): return super(b, z)
	var c := b as BattagliaColosso; var vicini := c.a_portata(z)
	if not vicini.is_empty(): vicini.sort_custom(func(x: Unit, y: Unit) -> bool: return x.hp < y.hp); return {type = "schianto", unit = z.id, target = vicini[0].id}
	if z.accoltellato or z.corsi > 0: return {}
	var meta := c._il_piu_vicino(z.cell); if meta == BattagliaTattica.NESSUNA: return {}
	var passo := Colosso.prossimo(c._tav(), z.cell, meta.clamp(Vector2i.ONE, c.board.size - Vector2i(2, 2)))
	return {type = "incede", unit = z.id, to = passo} if passo != z.cell and c.puo_incedere(z, passo) else {}

class_name CpuOrda
extends CpuZombie
## La testa dei morti che sanno fare qualcosa. Prima la loro mossa, se serve; poi quello che farebbe un morto qualsiasi.


func _pensa(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var o := b as BattagliaOrda
	if o != null and z.era < 0:
		match z.tipo:
			Zombie.Tipo.GONFIO: if not o.addosso(z).is_empty(): return {type = "burst", unit = z.id}
			Zombie.Tipo.VOMITATORE:
				var chi := o.vomitabili(z)
				if not chi.is_empty(): return {type = "vomit", unit = z.id, target = _il_piu_debole(chi)}
			Zombie.Tipo.MACELLAIO:
				var chi := o.agganciabili(z)
				if z.ap > 1 and o.mordibili(z).is_empty() and not chi.is_empty(): return {type = "hook", unit = z.id, target = _il_piu_debole(chi)}   # tirarlo a se e poi non fare niente non serve
			Zombie.Tipo.VEDOVA: if not o.rialzabili(z).is_empty(): return {type = "raise", unit = z.id}
	return super(b, z)


static func _il_piu_debole(chi: Array[Unit]) -> int:
	var x := chi[0]
	for y in chi: if y.hp < x.hp: x = y
	return x.id

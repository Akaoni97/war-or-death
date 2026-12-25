class_name CpuOndate
extends CpuOrda
## La testa dei morti nelle orde: come sempre, ma una radiosveglia che suona viene prima di tutto, tranne di chi hanno gia addosso.


func _pensa(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var o := b as BattagliaOndate
	if o != null and z.tipo == Zombie.Tipo.URLATORE and z.era < 0:   # urla e viene avanti: qui non resta a guardare da lontano
		var chi := o.vede_chi(z)
		if chi != null and z.has_shot: z.meta = chi.cell; return {} if o._vicina(z.cell, chi.cell) else _verso(b, z)
	if o == null or z.boss() or o.sveglie.is_empty() or not o.mordibili(z).is_empty() or z.accoltellato: return super(b, z)
	var c := o.sveglia_per(z)
	if c == BattagliaTattica.NESSUNA: return super(b, z)
	z.meta = c; return {} if maxi(absi(c.x - z.cell.x), absi(c.y - z.cell.y)) <= 1 else _verso(b, z)

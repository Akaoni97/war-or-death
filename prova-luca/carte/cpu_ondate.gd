class_name CpuOndate
extends CpuInfezione
## La testa dei morti nelle orde: come sempre, ma una radiosveglia che suona viene prima di tutto, tranne di chi hanno gia addosso.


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


## Imbottigliato dietro gli altri: passa dalla vetrina che ha accanto, o si leva di mezzo. Senza, tre morti in un corridoio possono restare fermi per sempre.
func _verso(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var a := super(b, z)
	if not a.is_empty() or b._tz() == null or not b.living(team).any(func(x: Unit) -> bool: return x != z and (x.cell - z.cell).length_squared() <= 2): return a
	var f := b.finestre_vicine(z)
	for c in f:
		if not Finestre.aperta(f[c]): return {type = "smash", unit = z.id, to = c}
		if c in b.scavalcabili(z): return {type = "climb", unit = z.id, to = c}
	return _ciondola(b, z)

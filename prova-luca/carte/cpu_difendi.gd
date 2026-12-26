class_name CpuDifendi
extends CpuOndate
## La testa dei morti in DIFENDI O MUORI: come nelle orde, ma chi ha il generatore
## come meta ci va dritto e lo morde quando ci arriva (il danno lo conta la battaglia).
## Le difese si rompono: quella sulla strada la buttano giu se girarle intorno e lungo (Assedio), e chi passa accanto a qualcosa di elettrico se la prende con quello.


func _pensa(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var d := b as BattagliaDifendi
	if d == null or z.finge or z.accoltellato or z.carica != Vector2i.ZERO or not d.mordibili(z).is_empty(): return super(b, z)
	for c in Assedio.accanto(d.board, z.cell, d.chiuse_per(z)):
		if d.board.vedette.has(c) and d._is_occupied(c): return {type = "abbatte", unit = z.id, to = c}   # c'e qualcuno sopra: giu la torre
		if d.difese[c].tipo == Difendi.Difesa.RIPETITORE or d.difese[c].tipo in Difendi.ELETTRICHE: return {type = "abbatte", unit = z.id, to = c}
	var f := b as BattagliaFortezza
	if f != null and f.sente(z): z.meta = f.sirena.to; return _verso(b, z)   # la sirena: accanto ci pensa gia il giro qui sopra
	var a := super(b, z)
	# chi punta il generatore ci va dritto: un soldato intravisto da lontano non gli fa cambiare strada (se no andava avanti e indietro per sempre). Il carrellista prende la rincorsa.
	if a.get("type", "move") != "move" or not d.punta_generatore(z) or z.tipo == Zombie.Tipo.CARRELLISTA: return a
	if maxi(absi(d.generatore.x - z.cell.x), absi(d.generatore.y - z.cell.y)) <= 1: return {}   # e li: lo morde
	z.meta = d.generatore; return _verso(b, z)


func _verso(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var d := b as BattagliaDifendi; var chiuse := d.chiuse_per(z) if d != null else {}
	if chiuse.is_empty() or z.meta == BattagliaTattica.NESSUNA: return super(b, z)
	var mira: Array[Vector2i] = [z.meta]; var passi := Assedio.strada(d._tz(), mira, chiuse); var qui: int = passi.get(z.cell, 999)
	if qui == 999: return super(b, z)
	var vetro := finestra(b, z, passi)
	if not vetro.is_empty(): return vetro
	var c := Assedio.davanti(d.board, z.cell, chiuse, passi)
	if c != z.cell: return {type = "abbatte", unit = z.id, to = c}
	var meglio := z.cell; var meno := qui
	for x: Vector2i in b.reachable(z): if passi.get(x, 999) < meno: meno = passi[x]; meglio = x
	return super(b, z) if meglio == z.cell else {type = "move", unit = z.id, to = meglio}

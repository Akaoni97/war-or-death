class_name CpuFisica
## Come il computer mette in conto l'onda d'urto quando sceglie dove far saltare qualcosa. Usa solo chi la sua squadra vede.


## Quanto vale in piu, o in meno, uno scoppio in `centro` per chi viene spinto. Si somma ai punti di CpuTattica._punti.
static func spinta(b: Battle, team: int, centro: Vector2i, danno: int) -> int:
	var f := b as BattagliaFisica
	if f == null: return 0
	var chi := f.posizioni(team); var p := 0
	for c in f.area_granata(centro):
		if not chi.has(c): continue
		var x := f.units[chi[c]] as UnitaCarte; var resta := x.hp + x.scudo - danno; var e := Urto.esito(f.board, centro, c, chi)
		if resta <= 0 or e.is_empty(): continue
		var male: int = e.danno
		if e.esito in ["libero", "cade"] and (f.board as TavolaCarte).fuoco.has(e.to) and f._vede(team, e.to): male += Carte.MOLOTOV_DANNO
		p += _vale(male, resta, x.team == team)
		if e.esito == "soldato": var y := f.units[e.contro] as UnitaCarte; p += _vale(e.danno, y.hp + y.scudo, y.team == team)
	return p


static func _vale(danno: int, vita: int, amico: bool) -> int:
	if danno <= 0: return 0
	if amico: return -4 if danno >= vita else -2 * danno
	return 3 if danno >= vita else danno

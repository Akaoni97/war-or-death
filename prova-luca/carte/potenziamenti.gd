class_name Potenziamenti
## Quando conviene giocare le carte che potenziano (BattagliaPotenziata), per il computer: l'avversario del DeathMatch e i compagni della Sopravvivenza zombie.

## Dove la giocherebbe, o (-1, -1). tiri: le anteprime dei tiri che ha adesso; nemici: quelli che vede.
static func dove(b: BattagliaPotenziata, u: UnitaCarte, id: int, tiri: Array, nemici: Array) -> Vector2i:
	var no := Vector2i(-1, -1); var ok := b.bersagli(u, id)
	if ok.is_empty(): return no
	var meglio := 0; for p: Dictionary in tiri: meglio = maxi(meglio, p.chance)
	var spara := not tiri.is_empty() and not u.has_shot
	match id:
		Carte.Id.MIRA: return u.cell if spara and meglio <= 90 else no
		Carte.Id.MIRA_FINE: return u.cell if spara and meglio <= 75 else no
		Carte.Id.COLPO_FORTE: return u.cell if spara and meglio >= 60 else no
		Carte.Id.SILENZIATORE: return u.cell if spara else no
		Carte.Id.CANNA_LUNGA:
			var ci_arriva := func(f: Unit) -> bool: return b.board.a_gittata(u.cell, f.cell, b.gittata(u) + Carte.CANNA_LUNGA_CASELLE) and b.board.has_line_of_sight(u.cell, f.cell)
			return u.cell if tiri.is_empty() and not u.has_shot and nemici.any(ci_arriva) else no
		Carte.Id.BIBITA: return u.cell if nemici.is_empty() and u.ap >= 2 else no
		Carte.Id.SCARPONI: return u.cell
		Carte.Id.ELMETTO: return u.cell if tiri.is_empty() or u.has_shot else no   # costa un'azione: prima si spara
		Carte.Id.RAZIONE: return u.cell if nemici.is_empty() or u.has_shot else no
		Carte.Id.NASTRO: return u.cell if nemici.is_empty() and b.ferro_consumato(u) or u.has_shot else no
		Carte.Id.PASTIGLIE, Carte.Id.CHIRURGICO:
			var manca := 1 if id == Carte.Id.PASTIGLIE else 3
			for x: UnitaCarte in b.living(u.team): if x.cell in ok and x.max_hp - x.hp >= manca and (manca > 1 or tiri.is_empty() or u.has_shot or x.hp <= 2): return x.cell
	return no

class_name Reazione
## REAZIONE (scelta di Luca, 24/12/2026): con 1 azione un soldato si prepara a essere preso di mira nel turno nemico.
## Uno per squadra alla volta, e non insieme alla guardia. Non toglie il tiro. Vale una volta, fino al proprio turno dopo. Il nemico non lo sa.
##   RISPONDI: se gli sparano e resta in piedi, spara a sua volta. Chi ha sparato deve essere in vista e a tiro.
##   RIPARO:   se gli sparano allo scoperto, prima del colpo si butta in una casella accanto dove e coperto.

enum { NIENTE, RISPONDI, RIPARO }
const COSTO := 1
const PERCENTO := 35


## Puo prepararsi? La mossa si sblocca vincendo (Carriera).
static func puo(b: BattagliaTattica, u: UnitaCarte) -> bool:
	return b._puo(u) and u.ap >= COSTO and b.sbloccate[u.team].has("reazione") and not u.guardia and not b.living(u.team).any(func(x: UnitaCarte) -> bool: return x.reazione != NIENTE)


static func prepara(b: BattagliaTattica, u: UnitaCarte, modo: Variant) -> Array[Dictionary]:
	if u == null or modo not in [RISPONDI, RIPARO] or not puo(b, u): return []
	u.ap -= COSTO; u.reazione = modo
	return [{type = "react", unit = u.id, modo = modo, seen_by = [u.team]}]


## Dove si butterebbe se u gli sparasse adesso: la casella accanto in cui il colpo fa meno danno e, a pari danno, prende meno. La sua, se li farebbe male uguale.
static func casella(b: BattagliaTattica, u: UnitaCarte, t: UnitaCarte) -> Vector2i:
	var qui := t.cell; var meglio := qui; var ora: int = b.tiro_noto(u, t).get("damage", 0); var meno := ora * 1000
	for d in Board.DIRS:
		var c := qui + d
		if not b.board.is_walkable(c) or b.board.has_wall(qui, c) or b._is_occupied(c) or b.trappole.has(c) or b._tav().fuoco.has(c) or b._tav().corrente.has(c) or c == b.arma_cella: continue
		t.cell = c; var p := b.tiro_noto(u, t)
		if not p.is_empty() and p.damage < ora and p.damage * 1000 + p.chance < meno: meno = p.damage * 1000 + p.chance; meglio = c
		t.cell = qui
	return meglio


## Prima del colpo. Restituisce quello che si vede: il passo e la scritta.
static func si_butta(b: BattagliaTattica, u: UnitaCarte, t: UnitaCarte) -> Array[Dictionary]:
	if t.reazione != RIPARO: return []
	var da := t.cell; var c := casella(b, u, t)
	if c == da: return []   # gia coperto, o niente dietro cui buttarsi: resta pronto
	t.cell = c; b._gira(t, u.cell); var vista := b._refresh_sight()
	if b.tiro_noto(u, t).is_empty(): t.cell = da; b._refresh_sight(); return []
	t.reazione = NIENTE
	var ev: Array[Dictionary] = [{type = "reacted", unit = t.id, modo = RIPARO, seen_by = [0, 1]}, {type = "step", unit = t.id, from = da, to = c, seen_by = [0, 1]}]
	ev.append_array(vista); return ev


## Dopo il colpo.
static func risponde(b: BattagliaTattica, u: UnitaCarte, t: UnitaCarte, ev: Array[Dictionary]) -> void:
	if t.reazione != RISPONDI or b.is_over or not t.is_alive() or not u.is_alive() or not b._visible[t.team].has(u.id) or not b._a_tiro(t, u.cell): return
	t.reazione = NIENTE; ev.append({type = "reacted", unit = t.id, modo = RISPONDI, seen_by = [0, 1]})
	b._colpo_di_guardia(t, u, ev, PERCENTO, "reazione")


## Cosa preparerebbe il computer con un'azione d'avanzo e un nemico che puo sparargli. NIENTE se non serve.
static func consiglio(b: BattagliaTattica, u: UnitaCarte) -> int:
	if not puo(b, u): return NIENTE
	var scoperto := false; var a_tiro := false
	for f: UnitaCarte in b.visible_enemies(u.team):
		if (f.cell - u.cell).length_squared() > (f.gittata() + f.passo()) ** 2: continue
		if b._a_tiro(u, f.cell): a_tiro = true
		if b._a_tiro(f, u.cell) and not b.board.is_covered(u.cell, f.cell):
			for d in Board.DIRS: if b.board.is_walkable(u.cell + d) and not b.board.has_wall(u.cell, u.cell + d) and not b._is_occupied(u.cell + d) and b.board.is_covered(u.cell + d, f.cell) and b.board.has_line_of_sight(f.cell, u.cell + d): scoperto = true
	return RIPARO if scoperto else (RISPONDI if a_tiro else NIENTE)

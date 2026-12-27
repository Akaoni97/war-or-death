class_name PercentoTiro
## Quante probabilita ci sono di prendere un nemico, scritte addosso a lui (richiesta di Luca, 25/12/2026). Solo disegno: i conti sono in carte/tiro.gd.
##   Con un soldato scelto: un cartellino su ogni nemico a tiro.
##   Col puntatore su un nemico: il numero grande e i motivi, uno per riga.
##   Col puntatore su una casella dove si puo andare: quanto lo si prenderebbe da li, e quanto prenderebbe lui.
## Vale in ogni modalita: partita_tattica.gd lo attacca al disegno sopra la partita.

const SU := 26.0               # quanto sta sopra il nome
const RIGA := 19.0
const BARRA := 134.0          # fin dove arriva la barra del turno


static func colore(n: int) -> Color: return Stile.VITA if n >= 70 else (Stile.ORO if n >= 50 else Stile.POCA)


## Quello che c'e da scrivere, un nemico per voce: {id, n} e, secondo dove sta il puntatore, `motivi` (sul nemico) oppure `da_li` e `prende` (su una casella). -1 = niente da dire.
static func voci(g: Node3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if g.battle == null or g.cover.visible or g.busy or not g._my_turn() or g.in_uso >= 0 or g.sopprime: return out
	var b: Battle = g.battle; var u := b.get_unit(g.selected)
	if u == null or not u.is_alive() or u.team != g.viewer: return out
	var sotto: Unit = g._foe(g.hover); var passo: bool = g.reach.has(g.hover) and g.hover != u.cell
	for f in b.visible_enemies(g.viewer):
		var p: Pedina = g.pieces[f.id]
		if not p.visible or p.hp <= 0: continue
		var tiro: Dictionary = b.call("tiro_noto", u, f); var v := {id = f.id, n = tiro.get("chance", -1)}
		if f == sotto and not tiro.is_empty(): v.motivi = b.motivi_tiro(u, f)
		elif passo:
			v.n = -1; v.da_li = -1; v.prende = -1; var c: Vector2i = g.hover
			if b.board.has_line_of_sight(c, f.cell):
				if u.ap > 1 and not u.has_shot and b.board.a_gittata(c, f.cell, b.gittata(u)): v.da_li = b.percento_da(u, c, f)
				if not (f is UnitaZombie or f is UnitaCane) and b.board.a_gittata(f.cell, c, f.gittata()): v.prende = clampi(Tiro.percento(b.board, f.cell, c, f.imbracciata(), f.gittata()) + (Andatura.ESPOSTO if PassoVista.arrivo(g, c).get("andatura", 0) == Andatura.Passo_.CORSA else 0), Tiro.MINIMO, Tiro.MASSIMO)
		out.append(v)
	return out


## g: la partita.
static func disegna(g: Node3D) -> void:
	var su: Control = g.over; var tutte := voci(g); tutte.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return y.has("motivi") and not x.has("motivi"))   # quello sotto il puntatore per ultimo, sopra agli altri
	for v in tutte:
		var p: Pedina = g.pieces[v.id]; var testa := p.position + Vector3(0, p.testa(), 0)
		if g.rig.cam.is_position_behind(testa): continue
		var s: Vector2 = g.rig.cam.unproject_position(testa) - Vector2(0, SU); var piedi: Vector2 = g.rig.cam.unproject_position(p.position)
		if su.get_rect().has_point(piedi): s = s.clamp(Vector2(54, BARRA), Vector2(su.size.x - 54, su.size.y))   # chi sta in cima allo schermo ha il nome sotto la barra: il numero no
		if v.has("motivi"): _grande(su, s, v.n); _motivi(su, s + Vector2(46, 4), g.battle.arma_in_mano(g.battle.get_unit(g.selected)), v.motivi)
		elif v.has("da_li"):
			if v.da_li >= 0: _piccolo(su, s, "DA LÌ %d%%" % v.da_li, colore(v.da_li))
			if v.prende >= 0: Stile.centro(su, Stile.TITOLI, "TI PRENDE %d%%" % v.prende, s - Vector2(0, 24), 13, Stile.SQUADRA[1])
		elif v.n >= 0: _piccolo(su, s, "%d%%" % v.n, colore(v.n))


static func _piccolo(su: Control, s: Vector2, t: String, c: Color) -> void:
	var l := Stile.largo(Stile.TITOLI, t, 16) + 16; Stile.fascia(su, Rect2(s.x - l / 2 - 4, s.y - 18, l + 8, 22), c, 5.0); Stile.centro(su, Stile.TITOLI, t, s, 16, c, 3)


static func _grande(su: Control, s: Vector2, n: int) -> void:
	var c := colore(n); Stile.fascia(su, Rect2(s.x - 46, s.y - 38, 92, 44), c, 8.0); Stile.centro(su, Stile.TITOLI, "%d%%" % n, s - Vector2(0, 3), 32, c)


## Da dove viene quel numero: l'arma, poi quello che aggiunge e quello che toglie.
static func _motivi(su: Control, s: Vector2, arma: Dictionary, motivi: Array) -> void:
	var righe := [[str(arma.nome).to_upper(), "%d" % arma.mira, Stile.CHIARO]]
	for m: Array in motivi: righe.append([m[0], "%+d" % m[1] if m[1] != 0 else "", Stile.VITA if m[1] > 0 else (Stile.POCA if m[1] < 0 else Stile.ORO)])
	var l := 0.0
	for r: Array in righe: l = maxf(l, Stile.largo(Stile.PIANO, r[0], 13) + 44)
	var x := s.x + 8; var alto := RIGA * righe.size() + 6
	if x + l + 8 > su.size.x: x = s.x - 92 - l - 16   # sul bordo destro passa dall'altra parte
	var y := clampf(s.y - 42, 4, su.size.y - alto - 4); su.draw_rect(Rect2(x, y, l + 8, alto), Color(Stile.FONDO, 0.97)); su.draw_rect(Rect2(x, y, 2, alto), Color(Stile.CHIARO, 0.5))
	for i in righe.size():
		var q := Vector2(x + 9, y + RIGA * i + 17); Stile.scrivi(su, Stile.PIANO, righe[i][0], q, 13, Stile.CHIARO, 3); Stile.scrivi(su, Stile.PIANO, righe[i][1], Vector2(x + l + 1 - Stile.largo(Stile.PIANO, righe[i][1], 13), q.y), 13, righe[i][2], 3)

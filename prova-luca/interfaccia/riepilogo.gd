class_name Riepilogo
extends Control
## Il riepilogo di fine partita: il migliore in campo, i premi, il confronto tra le squadre (o tra i giocatori) e chi e rimasto in piedi.
## I numeri arrivano da partita/cronaca.gd. Si apre pezzo per pezzo; un clic lo mostra tutto.

const MISURA := Vector2(1440, 548)
const CARTA := Vector2(300, 424)
const PREMI := [["danni", "PIÙ DANNI", "danni fatti"], ["mira", "MIRA MIGLIORE", ""], ["ripari", "DEMOLITORE", "ripari distrutti"], ["rialzati", "SALVAVITA", "compagni rialzati"]]
const X := 336.0             # dove comincia la parte destra
var posti := Battle.IN_SQUADRA   # quanti per squadra nella fila in basso: nell'Incursione sono quattro
var _t := -0.2
var _suonati := 0
var _schede: Array = []
var _cr: Cronaca
var _mvp := 0
var _nomi: Array = []        # i due che si confrontano, o i tre
var _colori: Array = []
var _dati: Array = []
var _titolo := ""
var _capo := -1              # chi vince la sfida
var _polvere: Array[Dictionary] = []


## schede: i dieci riquadri di Stile.operatore. nomi: i giocatori in cooperativa, due o tre, vuoto altrove.
func prepara(cr: Cronaca, vincitore: int, schede: Array, nomi: Array = [], colori: Array = []) -> void:
	_cr = cr; _schede = schede; _mvp = cr.migliore(vincitore); custom_minimum_size = MISURA; mouse_filter = Control.MOUSE_FILTER_PASS; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var coop := nomi.size() >= 2; _nomi = nomi if coop else ["BLU", "ROSSO"]; _colori = colori if coop else Stile.SQUADRA; _dati = cr.giocatori if coop else [cr.squadra(0), cr.squadra(1)]
	var punti := _nomi.map(func(_n: String) -> int: return 0)
	for r in _righe(): var primo := _primo(r.slice(0, -1).slice(1)); if primo >= 0: punti[primo] += 1
	_capo = _primo(punti)
	_titolo = "LA SFIDA   " + " - ".join(PackedStringArray(punti.map(func(p: int) -> String: return str(p)))) if coop else "SQUADRE A CONFRONTO"
	var caso := RandomNumberGenerator.new()
	for i in 34: _polvere.append({x = caso.randf(), y = caso.randf(), v = caso.randf_range(0.015, 0.05), r = caso.randf_range(0.8, 2.4), f = caso.randf() * TAU})


## Chi ha il numero piu alto da solo, o -1.
static func _primo(v: Array) -> int: return v.find(v.max()) if v.count(v.max()) == 1 else -1


## [cosa, uno, due (e tre), come si scrive]
func _righe() -> Array:
	var riga := func(cosa: String, conta: Callable, come: String) -> Array: return [cosa] + range(_nomi.size()).map(conta) + [come]
	return [riga.call("Danni", func(i: int) -> int: return _dati[i].danni, "%d"), riga.call("Mandati a terra", func(i: int) -> int: return _dati[i].giu, "%d"), riga.call("Colpi a segno", func(i: int) -> int: return Cronaca.mira(_dati[i]), "%d%%"), riga.call("Compagni rialzati", func(i: int) -> int: return _dati[i].rialzati, "%d")]


func _gui_input(ev: InputEvent) -> void: if ev is InputEventMouseButton and ev.pressed: _t = maxf(_t, 9.0)


func _process(dt: float) -> void:
	if not is_visible_in_tree() or get_parent_control().get_parent_control().modulate.a < 0.5: return   # prima la squadra esulta
	_t += dt; queue_redraw()
	var tempi := [0.30, 1.02, 1.20, 1.38, 1.56]
	while _suonati < tempi.size() and _t >= tempi[_suonati]:
		var a := get_node_or_null("/root/AudioGioco"); if a != null and _t < 2.0: a.suona("mat_timbro", Vector3.INF, Vector3.INF, 0.0 if _suonati == 0 else -9.0)
		_suonati += 1


## Tutto al suo posto, e il tempo di un'occhiata: da qui si puo aprire altro sopra (sblocco.gd). Un click sul riepilogo ci arriva subito.
func finito() -> bool: return _t >= 3.8


## Da 0 a 1 in dur secondi, a partire da quando.
func _su(quando: float, dur := 0.3) -> float: return smoothstep(0.0, 1.0, clampf((_t - quando) / dur, 0.0, 1.0))


## Cade sul tavolo come una carta: da grande a giusta, con un piccolo schiacciamento.
func _posa(centro: Vector2, quando: float, storta := 0.0) -> float:
	var k := clampf((_t - quando) / 0.26, 0.0, 1.0); var dopo := maxf(0.0, _t - quando - 0.26); var g := 1.0 + 0.7 * pow(1.0 - k, 3) - 0.035 * sin(minf(dopo * 14.0, PI))
	draw_set_transform_matrix(Transform2D(storta + 0.12 * (1.0 - k), Vector2.ONE * g, 0.0, centro)); return smoothstep(0.0, 0.5, k)


func _draw() -> void:
	draw_set_transform(Vector2((size.x - MISURA.x) / 2, 0)); _migliore(); _premi(); _confronto(); _squadre()


func _sposta(p: Vector2) -> Vector2: return p + Vector2((size.x - MISURA.x) / 2, 0)


func _migliore() -> void:
	var s: Dictionary = _cr.soldati[_mvp]; var d: Dictionary = _schede[_mvp]; var c: Color = Stile.SQUADRA[d.squadra]; var y0 := 34.0
	# raggi d'oro lenti dietro la carta
	var q := _su(0.25, 0.8); var m := Vector2(CARTA.x / 2, y0 + CARTA.y / 2)
	for i in (14 if q > 0.02 else 0):   # troppo corti non sono nemmeno triangoli
		var a := i * TAU / 14 + _t * 0.05; var l := 330.0 * q; draw_polygon(PackedVector2Array([m, m + Vector2.from_angle(a - 0.09) * l, m + Vector2.from_angle(a + 0.09) * l]), PackedColorArray([Color(Stile.ORO, 0.26 * q), Color(Stile.ORO, 0), Color(Stile.ORO, 0)]))
	for p in _polvere:
		var z := fposmod(p.y - _t * p.v, 1.0); draw_circle(Vector2(-40 + p.x * 380 + sin(_t * 0.6 + p.f) * 10, z * 540), p.r, Color(Stile.ORO, q * 0.55 * sin(z * PI)), true, -1, true)
	var al := _posa(_sposta(m), 0.05, -0.022); var r := Rect2(-CARTA / 2, CARTA); var bianco := Color(1, 1, 1, al)
	draw_rect(r.grow(5).abs(), Color(0, 0, 0, 0.55 * al)); Stile.bagliore(self, r, Stile.ORO, 0.9 * al)
	draw_texture_rect(Stile.ritratto(d.ruolo, d.squadra), Rect2(r.position + Vector2(7, 7), Vector2(286, 410)), false, bianco)
	draw_polygon(PackedVector2Array([Vector2(-143, 40), Vector2(143, 40), Vector2(143, 205), Vector2(-143, 205)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.88 * al), Color(0, 0, 0, 0.88 * al)]))
	# il riflesso che attraversa la carta ogni tanto
	var lu := fposmod(_t - 0.7, 5.0) / 0.9
	if lu < 1.0 and _t > 0.7:
		var x := lerpf(-143, 200, lu); var pz := PackedVector2Array(); for v: Vector2 in [Vector2(x - 34, -205), Vector2(x + 10, -205), Vector2(x - 50, 205), Vector2(x - 94, 205)]: pz.append(Vector2(clampf(v.x, -143, 143), v.y))
		if pz[1].x - pz[0].x > 1 and pz[2].x - pz[3].x > 1: draw_colored_polygon(pz, Color(1, 0.95, 0.8, 0.16 * sin(lu * PI)))
	draw_texture_rect(Stile.CORNICE, r, false, bianco); draw_rect(Rect2(-142, 200, 284, 6), Color(c, al))
	var nome: String = d.nome.to_upper(); var corpo := 46
	while Stile.largo(Stile.TITOLI, nome, corpo) > 262: corpo -= 1
	Stile.centro(self, Stile.TITOLI, nome, Vector2(0, 158), corpo, Color(Stile.CHIARO, al), 8); Stile.centro(self, Stile.PIANO, "SQUADRA " + ["BLU", "ROSSA"][d.squadra], Vector2(0, 186), 17, Color(c, al))
	# il nastro
	var n := _posa(_sposta(Vector2(m.x, y0 + 4)), 0.32, -0.022)
	if n > 0: Stile.fascia(self, Rect2(-162, -24, 324, 46), Color(Stile.ORO, n), 16, Color(0.20, 0.13, 0.03, 0.97 * n)); Stile.centro(self, Stile.TITOLI, "MIGLIORE IN CAMPO", Vector2(0, 8), 24, Color(Stile.ORO, n))
	draw_set_transform(_sposta(Vector2.ZERO))
	var k := _su(0.6); var voci := "%d %s   %d a terra   mira %d%%" % [s.danni, "danno" if s.danni == 1 else "danni", s.giu, Cronaca.mira(s)]
	Stile.centro(self, Stile.PIANO, voci, Vector2(m.x, y0 + CARTA.y + 32), 19, Color(Stile.CHIARO, k)); var altro := []
	for v in [["ripari", "ripari distrutti", "riparo distrutto"], ["rialzati", "compagni rialzati", "compagno rialzato"], ["curati", "vita ridata", "vita ridata"]]: if s[v[0]] > 0: altro.append("%d %s" % [s[v[0]], v[2] if s[v[0]] == 1 else v[1]])
	if not altro.is_empty(): Stile.centro(self, Stile.PIANO, "   ".join(altro.slice(0, 2)), Vector2(m.x, y0 + CARTA.y + 58), 16, Color(Stile.GRIGIO, k))


func _premi() -> void:
	var w := (MISURA.x - X - 3 * 14) / 4; var h := 196.0
	for i in 4:
		var p: Array = PREMI[i]; var id := _cr.primo(p[0]); var q := 0.8 + i * 0.18; var al := _posa(_sposta(Vector2(X + i * (w + 14) + w / 2, 14 + h / 2)), q)
		if al <= 0: continue
		var r := Rect2(-w / 2, -h / 2, w, h); var vivo := id >= 0; var c: Color = Stile.SQUADRA[Battle.lato(id)] if vivo else Color(0.3, 0.32, 0.35)
		draw_rect(r, Color(Stile.FONDO, 0.94 * al))
		if vivo:
			var tx := Stile.ritratto(_schede[id].ruolo, _schede[id].squadra); var rx := Rect2(r.position, Vector2(118, h)); draw_texture_rect_region(tx, rx, Rect2(52, 8, 200, 200 * h / 118), Color(1, 1, 1, al))
			draw_polygon(PackedVector2Array([rx.position + Vector2(40, 0), Vector2(rx.end.x + 1, rx.position.y), rx.end + Vector2(1, 0), Vector2(rx.position.x + 40, rx.end.y)]), PackedColorArray([Color(Stile.FONDO, 0), Color(Stile.FONDO, al), Color(Stile.FONDO, al), Color(Stile.FONDO, 0)]))
		draw_rect(Rect2(r.position, Vector2(w, 34)), Color(0, 0, 0, 0.72 * al)); draw_rect(r, Color(0.42, 0.45, 0.48, 0.55 * al), false, 1.0); draw_rect(Rect2(r.position.x, r.end.y - 4, w, 4), Color(c, al))
		Stile.centro(self, Stile.TITOLI, p[1], Vector2(0, r.position.y + 24), 18, Color(Stile.ORO if vivo else Stile.GRIGIO, al)); var x := 48.0
		if not vivo: Stile.centro(self, Stile.PIANO, "nessuno", Vector2(0, 22), 20, Color(0.5, 0.52, 0.55, al)); continue
		var s: Dictionary = _cr.soldati[id]; var n: int = Cronaca.mira(s) if p[0] == "mira" else s[p[0]]; var conta := roundi(n * _su(q + 0.2, 0.6)); var sotto: String = "%d su %d" % [s.segno, s.tiri] if p[0] == "mira" else p[2]
		if n == 1: sotto = {"ripari distrutti": "riparo distrutto", "compagni rialzati": "compagno rialzato", "danni fatti": "danno fatto"}.get(sotto, sotto)
		var cifra := str(conta) + ("%" if p[0] == "mira" else ""); var corpo := 58
		while Stile.largo(Stile.TITOLI, cifra, corpo) > 140: corpo -= 2
		Stile.centro(self, Stile.TITOLI, cifra, Vector2(x, 20), corpo, Color(Stile.CHIARO, al), 8); Stile.centro(self, Stile.PIANO, sotto, Vector2(x, 44), 15, Color(Stile.GRIGIO, al)); Stile.centro(self, Stile.TITOLI, _schede[id].nome.to_upper(), Vector2(x, 76), 19, Color(c, al))
	draw_set_transform(_sposta(Vector2.ZERO))


## In tre: una colonna a testa, la cosa contata a sinistra.
func _confronto_tre() -> void:
	var y := 246.0; var a := _su(1.75); var x0 := X + 178.0; var largo := (MISURA.x - x0) / 3
	var t := _titolo.replace("   ", "  "); var corpo := 17
	while corpo > 11 and Stile.largo(Stile.TITOLI, t, corpo) > 162: corpo -= 1
	Stile.scrivi(self, Stile.TITOLI, t, Vector2(X + 4, y), corpo, Color(Stile.ORO, a))
	for k in 3:
		var nome: String = _nomi[k].to_upper(); var px := x0 + k * largo; Stile.scrivi(self, Stile.TITOLI, nome, Vector2(px, y), 21, Color(_colori[k], a))
		if _capo == k: _stella(Vector2(px + Stile.largo(Stile.TITOLI, nome, 21) + 18, y - 7), 10, a)
	var i := 0
	for r in _righe():
		var ry := y + 16 + i * 35; var su := _su(1.9 + i * 0.12, 0.6); var v: Array = r.slice(1, 4); var tot := maxf(v.max(), 100.0 if "%%" in r[4] else 1.0); var primo := _primo(v)
		Stile.scrivi(self, Stile.PIANO, r[0], Vector2(X + 4, ry + 19), 16, Color(Stile.CHIARO, a))
		for k in 3:
			var q := Rect2(x0 + k * largo, ry, largo - 12, 26); var l: float = q.size.x * v[k] / tot * su; draw_rect(q, Color(0, 0, 0, 0.5 * a))
			if l > 2: draw_colored_polygon(PackedVector2Array([q.position, q.position + Vector2(l, 0), q.position + Vector2(maxf(l - 9, 0), 26), q.position + Vector2(0, 26)]), Color(_colori[k], a * (1.0 if primo in [k, -1] else 0.45)))
			Stile.scrivi(self, Stile.TITOLI, r[4] % roundi(v[k] * su), q.position + Vector2(12, 20), 19, Color(Stile.CHIARO, a), 7)
		i += 1


func _confronto() -> void:
	if _nomi.size() > 2: _confronto_tre(); return
	var y := 246.0; var a := _su(1.75); var m := (X + MISURA.x) / 2; var mezzo := (MISURA.x - X) / 2; var buco := 104.0
	Stile.centro(self, Stile.TITOLI, _titolo, Vector2(m, y), 19, Color(Stile.ORO, a))
	for k in 2:
		var nome: String = _nomi[k].to_upper(); var px := X + 4 if k == 0 else MISURA.x - 4 - Stile.largo(Stile.TITOLI, nome, 21)
		Stile.scrivi(self, Stile.TITOLI, nome, Vector2(px, y), 21, Color(_colori[k], a)); if _capo == k: _stella(Vector2(px + (Stile.largo(Stile.TITOLI, nome, 21) + 18 if k == 0 else -18.0), y - 7), 10, a)
	var i := 0
	for r in _righe():
		var ry := y + 16 + i * 35; var su := _su(1.9 + i * 0.12, 0.6); var tot := maxf(maxf(r[1], r[2]), 100.0 if "%%" in r[3] else 1.0)
		Stile.centro(self, Stile.PIANO, r[0], Vector2(m, ry + 19), 16, Color(Stile.CHIARO, a))
		for k in 2:
			var v: int = r[1 + k]; var l: float = (mezzo - buco) * v / tot * su; var meglio: bool = v > r[2 - k]; var c := Color(_colori[k], a * (1.0 if meglio or r[1] == r[2] else 0.45)); var dentro := m - buco if k == 0 else m + buco; var verso := -1.0 if k == 0 else 1.0
			draw_rect(Rect2(m - mezzo if k == 0 else dentro, ry, mezzo - buco, 26), Color(0, 0, 0, 0.5 * a))
			if l > 2: draw_colored_polygon(PackedVector2Array([Vector2(dentro, ry), Vector2(dentro + l * verso, ry), Vector2(dentro + maxf(l - 9, 0) * verso, ry + 26), Vector2(dentro, ry + 26)]), c)
			var t: String = r[3] % roundi(v * su); var tx := dentro - 12 - Stile.largo(Stile.TITOLI, t, 19) if k == 0 else dentro + 12
			Stile.scrivi(self, Stile.TITOLI, t, Vector2(tx, ry + 20), 19, Color(Stile.CHIARO, a), 7)
		i += 1


func _stella(p: Vector2, r: float, a: float) -> void:
	var st := PackedVector2Array(); for k in 10: st.append(p + Vector2.UP.rotated(k * PI / 5) * (r if k % 2 == 0 else r * 0.42))
	draw_colored_polygon(st, Color(Stile.ORO, a))


## Chi e rimasto in piedi.
func _squadre() -> void:
	var n := posti; var salto := 28.0; var passo := (MISURA.x - X - salto + 6.0) / (n * 2); var m := Vector2(minf(91.0, passo - 6.0), 0); m.y = m.x * 128.6 / 91.0
	for i in n * 2:
		var su := _su(2.3 + (i % n) * 0.06, 0.25)
		if su <= 0: continue
		draw_set_transform(_sposta(Vector2(X + i * passo + (salto if i >= n else 0.0), 417 + 14 * (1.0 - su)))); Stile.operatore(self, m, _schede[Battle.numero(i / n, i % n)])
	draw_set_transform(_sposta(Vector2.ZERO))

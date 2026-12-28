class_name ValigettaHud
extends Control
## La valigetta delle armi (Nicholas e Luca, 28/12/2026): a sinistra, sopra i ritratti. Chiusa e piccola, con accanto l'arma in mano e i suoi numeri. Si apre con un clic o con I: nel coperchio l'arma in mano, sotto la griglia con tutto quello che l'operatore ha addosso.
## Le armi non stanno piu nella plancia: li restano solo le mosse. Il 3D e in valigetta_scena.gd. Non decide niente: i clic arrivano ai soliti pulsanti (g.cambio, g.rastrelliera, g.tasca), che stanno sopra gli scomparti.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const INTERA := Vector2(470, 590)
const CHIUSA := Vector2(172, 100)        # lo spazio della valigetta chiusa, in basso a sinistra
const TARGA := Vector2(238, 92)
const RUMORI := [[0.22, "mat_cassa_gancio_1", -8.0], [0.27, "mat_cassa_gancio_2", -8.0], [0.38, "mat_coperchio_1", -7.0], [0.72, "equip_movimento_1", -6.0]]
const MEGLIO := Color("8ee07f")
const PEGGIO := Color("ff8d78")
var v: VestitoHud
var g: Node3D
var scena := ValigettaScena.new()
var aperta := false
var ferite := false                      # il riquadro delle ferite, chiesto con un clic sui rimedi
var _figura := TextureRect.new()
var _scritte := Control.new()
var _targa := Button.new()
var _chiudi := Button.new()              # sopra alla scritta CHIUDI, nel coperchio
var _t := 0.0                            # il tempo dell'animazione, da 0 a 1
var _firma := []
var _chi := -1
var _stato := []
var _pari := false
var _carta := false                      # la carta appena giocata, in grande, sta nello stesso posto
var _sporca := 3                         # quante volte va ancora ridisegnata


func vesti() -> void:
	g = v.g; name = "Valigetta"; mouse_filter = Control.MOUSE_FILTER_IGNORE; g.ui.add_child(self); g.ui.move_child(self, v.get_index() + 1); add_child(scena); scena.vesti(v.tema, v._morti())
	_figura.texture = scena.get_texture(); _figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _figura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; _figura.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_figura)
	_targa.focus_mode = Control.FOCUS_NONE; _targa.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; add_child(_targa); v._ridisegna(_targa, _chiusa_scritte); _targa.pressed.connect(tocca)
	for c: Control in [_scritte]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; add_child(c); c.draw.connect(_aperta_scritte)
	for s in ["normal", "hover", "pressed", "disabled", "focus"]: _chiudi.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_chiudi.focus_mode = Control.FOCUS_NONE; _chiudi.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; _chiudi.visible = false; g.ui.add_child(_chiudi); v._ridisegna(_chiudi, func() -> void: if _chiudi.is_hovered(): _chiudi.draw_rect(Rect2(Vector2.ZERO, _chiudi.size), Color(v.accento(), 0.25))); _chiudi.pressed.connect(chiudi)
	g.ui.move_child(_chiudi, maxi(g.cambio.get_index() if not v._morti() else 0, maxi(g.rastrelliera.get_index(), g.tasca.get_index()) if v._morti() else 0) + 1)


## Apre e chiude. Da tasto I, dalla targa e dalla maniglia.
func tocca() -> void:
	if not si_vede(): return
	aperta = not aperta; ferite = false; g._ag().ui_click(); if aperta: _segna()
	else: g._ag().suona("mat_coperchio_2", Vector3.INF, Vector3.INF, -7.0)


func chiudi() -> void: if aperta: tocca()
func si_vede() -> bool: return v._pronta() and not v._di_giorno() and not g.cover.visible and _u() != null and _u().is_alive() and _u().team == g.viewer and not dentro().is_empty()
func _u() -> UnitaCarte: return g._scelto()
## Cosa la fa chiudere: chi la guarda si e mosso, ha sparato, o non tocca piu a lui.
func _segna() -> void: var u := _u(); _stato = [g.selected, u.cell, u.has_shot, g.battle.current_team] if u != null else []


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_I and si_vede(): tocca(); get_viewport().set_input_as_handled()


# --- cosa c'e dentro

## Le armi dell'operatore scelto, la prima e quella in mano: {posto, arma, voce, colpi (-1: senza fine), mano, viva: si puo prendere, dopo: la prende N, tasto: il suo posto nella rastrelliera o nella targa}.
func dentro() -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var u := _u()
	if u == null: return out
	if v._morti():
		var b: BattagliaBottino = g._bo()
		if b == null or not b.armi.has(u.id): return out
		for i in 3:
			var p: Array = v.plancia._posto(i)
			if p.size() < 5: continue
			out.append({posto = ["pistola", "lunga", "media"][i], arma = p[0], voce = Armeria.ARMI[p[0]], colpi = p[1], mano = p[2], viva = p[3], dopo = p[3] and p[4], tasto = i})
	else:
		if g._mu() == null: return out
		var ora: Dictionary = g._vedi(u); var puo: Array = g._mu().prendibili(u) if not g.cambio.disabled else []; var dopo: String = g._mu().prossima(u) if not g.cambio.disabled else ""; var liberi := ["pistola", "lunga", "media"]; var i := 0
		for q: Dictionary in ora.sue: out.append({arma = q.quale, voce = q.voce, colpi = -1 if q.corta else ora.colpi, mano = i == 0, viva = i > 0 and q.q in puo, dopo = i > 0 and q.q == dopo, tasto = i, q = q.q}); i += 1
		# ognuna tiene il suo scomparto anche quando passa in mano: fucile e seconda arma si scambiano il posto nelle regole, quindi si va per nome
		var ordine := out.duplicate(); var nomi := Armeria.ARMI.keys(); ordine.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return nomi.find(x.arma) + (999 if x.q == "fondina" else 0) < nomi.find(y.arma) + (999 if y.q == "fondina" else 0))
		for x: Dictionary in ordine: var p: String = "pistola" if not Munizioni.lunga(x.arma) and "pistola" in liberi else ("lunga" if "lunga" in liberi else ("media" if "media" in liberi else "pistola")); x.posto = p; liberi.erase(p)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.mano and not y.mano); return out


func _ferro() -> int: var u := _u(); return g._z().lame[u.id].get("quale", -1) if v._morti() else g._v().ferro(u)


## Le cose da mettere negli scomparti, per la scena.
func cose() -> Dictionary:
	var out := {}; var u := _u()
	for x in dentro(): out[x.posto] = {arma = x.arma}
	out.lama = {pezzo = ["piede", "mazza", "ascia"][_ferro()] if _ferro() in [0, 1, 2] else "coltello"}
	if not v._morti():
		if u.caricatore > 0: out.colpi = {pezzo = "colpi"}
	else:
		var z: BattagliaZombie = g._z(); for k in ["bende", "antidoti", "stecche"]: if z.get(k).get(u.id, 0) > 0: out[k] = {pezzo = k}
		if g._bw() != null and g._bw().giubbotti.get(u.id, 0) > 0 and u.scudo > 0: out.giubbotto = {pezzo = "giubbotto"}
	return out


# --- a ogni fotogramma

func _posto_aperta() -> Rect2:
	var giu := chiusa().end.y; var alto := v.turni.fondo() + 10.0 if v.turni.sinistra() < v.LATO + INTERA.x + 6 else 100.0; var h := minf(INTERA.y, giu - alto); return Rect2(maxf(2.0, v.LATO - 16), giu - h, INTERA.x * h / INTERA.y, h)
func _giu() -> float: return get_viewport_rect().size.y - VestitoHud.GIU - SchedeHud.GRANDE.y - (32 if g.in_due else 14)
## La valigetta chiusa con la sua targa accanto.
func chiusa() -> Rect2: return Rect2(v.LATO, _giu() - CHIUSA.y, CHIUSA.x + TARGA.x, CHIUSA.y)
## Fin dove arriva a destra, e da dove comincia in alto: li non si mettono altre scritte.
func occupa() -> Rect2: return Rect2() if not si_vede() else (_posto_aperta() if aperta or _t > 0.0 else chiusa())


func segui(dt: float) -> void:
	visible = si_vede()
	if not visible: aperta = false; _t = 0.0; _comandi(); return
	var u := _u()
	if aperta and not _stato.is_empty():
		if g.battle.current_team != _stato[3] or (g.selected == _stato[0] and (u.cell != _stato[1] or u.has_shot != _stato[2])): chiudi()
		elif g.selected != _stato[0]: _segna()
	if g.in_mostra.visible and not _carta: chiudi()
	_carta = g.in_mostra.visible
	var prima := _t; _t = clampf(_t + (dt / ValigettaScena.DURA if aperta else -dt / ValigettaScena.CHIUDE), 0.0, 1.0)
	if aperta: for q: Array in RUMORI: if prima < q[0] and _t >= q[0]: g._ag().suona(q[1], Vector3.INF, Vector3.INF, q[2])
	var posto := _posto_aperta(); VestitoHud._posa(_figura, posto); VestitoHud._posa(_scritte, posto); VestitoHud._posa(_targa, chiusa()); var k := clampf(get_viewport().get_final_transform().get_scale().y, 1.0, 1.6); var misura := Vector2i(posto.size * k)
	if scena.size != misura: scena.size = misura; _sporca = 3
	var c := cose(); var d := dentro(); var firma := [c, d[0].posto, g.selected]
	if firma != _firma: scena.riempi(c, d[0].posto, _chi != g.selected); _firma = firma; _chi = g.selected; _sporca = 30
	var sopra := _sopra(d); scena.sopra(sopra); scena.aperta = _t; var m := (_figura.get_local_mouse_position() / posto.size * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE); scena.guarda = scena.guarda.lerp(m if aperta else Vector2.ZERO, 1.0 - exp(-7.0 * dt))
	# si ridisegna solo se si muove qualcosa; da aperta e ferma un fotogramma si e uno no
	_pari = not _pari; var corre := prima != _t or _sporca > 0; scena.passa(dt); _sporca = maxi(0, _sporca - 1)
	if corre or (_t > 0.0 and _pari): scena.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _t > 0.0 or prima > 0.0: _scritte.queue_redraw()
	_scritte.visible = _t > 0.0; _targa.visible = _t < 0.3; _targa.modulate.a = 1.0 - _t / 0.3; v._se_cambia(_targa, [d, u.arma, u.caricatore, g.battle.gittata(u), _targa.is_hovered(), v.accento(), Lingua.codice]); _comandi()
	if v._morti(): _mostra_ferite()


## I pulsanti veri, sopra agli scomparti. Con la valigetta chiusa non ci sono.
func _comandi() -> void:
	var si := visible and _t > 0.75; var o := _figura.position; var tutti: Array = []
	if v._morti():
		tutti = g.rastrelliera.posti + g.tasca.posti + [v.rimedi]; VestitoHud._posa(g.rastrelliera, Rect2(o, _figura.size)); VestitoHud._posa(g.tasca, Rect2(o, _figura.size))
		for i in 4: VestitoHud._posa(g.rastrelliera.posti[i], scena.riquadro(["pistola", "lunga", "media", "lama"][i]) if visible else Rect2(0, 0, 60, 30))
		for i in 3: VestitoHud._posa(g.tasca.posti[i], scena.riquadro(["giubbotto", "h", "j"][i]) if visible else Rect2(0, 0, 60, 30))
		if visible: var r := scena.riquadro("bende").merge(scena.riquadro("stecche")); VestitoHud._posa(v.rimedi, Rect2(r.position + o, r.size))
	else:
		tutti = [g.cambio]
		if visible: VestitoHud._posa(g.cambio, Rect2(o, _figura.size))
	_figura.mouse_filter = Control.MOUSE_FILTER_STOP if visible and _t > 0.3 else Control.MOUSE_FILTER_IGNORE; _chiudi.visible = si   # sotto alla valigetta aperta la mappa non si clicca
	if si: var q := scena.nel_coperchio(0.545, 0.345, -0.01); VestitoHud._posa(_chiudi, Rect2(o + q - Vector2(86, 0), Vector2(86, 24)))
	for c: Control in tutti: c.modulate.a = float(si); c.mouse_filter = Control.MOUSE_FILTER_STOP if si else Control.MOUSE_FILTER_IGNORE


## Per la targa del cambio (partita_munizioni.gd): dove sta la i-esima arma, dentro g.cambio.
func posto_arma(i: int) -> Rect2:
	var d := dentro(); for x in d: if x.tasto == i: return _vano() if i == 0 else scena.riquadro(x.posto)
	return Rect2()


func _vano() -> Rect2: var a := scena.nel_coperchio(-0.5, 0.27); return Rect2(a, scena.nel_coperchio(0.5, -0.09) - a)
func _sopra(d: Array[Dictionary]) -> String:
	if _t < 0.9: return ""
	var p := _figura.get_local_mouse_position()
	for x in d: if not x.mano and scena.riquadro(x.posto).has_point(p): return x.posto
	return ""


## Il corpo e le ferite: accanto alla valigetta aperta, se c'e una ferita o se le si chiede.
func _mostra_ferite() -> void:
	var u := _u(); var si: bool = _t > 0.75 and (ferite or not g._z().ferite.get(u.id, {}).is_empty()); if g.zaino._chiuso == si: g.zaino._chiuso = not si; g.zaino.mostra(g._z(), g.selected)
	var q := _figura.position + _figura.size; VestitoHud._posa(g.zaino, Rect2(Vector2(q.x + 6, q.y - ZainoZombie.MISURA.y - 60), ZainoZombie.MISURA))


# --- scritte

## I cinque numeri: [nome, scritta, valore per il confronto].
func numeri(x: Dictionary) -> Array:
	var u := _u(); var w: Dictionary = x.voce; var mira: int = w.mira; var lontano: int = w.gittata
	if x.mano:
		var ora: Dictionary = g.battle.arma_in_mano(u) if v._morti() else (u.imbracciata() if u.arma > 0 else w); w = ora; mira = ora.mira - (g._bo().meno_mira(u) if v._morti() else 0); lontano = g.battle.gittata(u) if v._morti() else u.gittata()
	return [["DANNO", str(w.danno), w.danno], ["AI RIPARI", str(w.get("coperto", x.voce.coperto)), w.get("coperto", x.voce.coperto)], ["MIRA", "%d%%" % mira, mira], ["GITTATA", str(lontano), lontano], ["COLPI", "∞" if x.colpi < 0 else str(x.colpi), 99 if x.colpi < 0 else x.colpi]]


func _colpi(su: CanvasItem, p: Vector2, x: Dictionary) -> void:
	var u := _u()
	if x.mano and u.arma > 0: T.scrivi(su, T.FORTE, "SPECIALE x%d" % u.arma, p + Vector2(0, 6), 16, v.t.colpi)
	elif x.colpi < 0: ColpiVista.infinito(su, p + Vector2(11, 0), 1.0, v.t.colpi)
	elif x.colpi < 1: T.icona(su, "colpo", p + Vector2(8, 0), 16, v.t.poca); T.scrivi(su, T.FORTE, "0", p + Vector2(18, 7), 18, v.t.poca)
	elif x.colpi < 7: T.colpi(su, p, x.colpi, x.colpi, 15, v.t.colpi)
	else: T.icona(su, "colpo", p + Vector2(8, 0), 16, v.t.colpi); T.scrivi(su, T.FORTE, str(x.colpi), p + Vector2(18, 7), 18, v.t.colpi)


## Chiusa: accanto alla valigetta, l'arma in mano.
func _chiusa_scritte() -> void:
	var d := dentro()
	if d.is_empty(): return
	var x := d[0]; var r := Rect2(CHIUSA.x, CHIUSA.y - TARGA.y, TARGA.x, TARGA.y); var a: Color = v.accento(); var su := _targa.is_hovered(); var o := r.position
	_targa.draw_rect(r, Color(v.t.fondo, 0.92)); _targa.draw_rect(Rect2(o, Vector2(4, r.size.y)), a); if su: _targa.draw_rect(r, Color(a, 0.16)); _targa.draw_rect(r.grow(-1), a, false, 2.0)
	var corpo := T.adatta(v.t.nomi, x.voce.nome, 24, 118); T.scrivi(_targa, v.t.nomi, x.voce.nome, o + Vector2(14, 27), corpo, v.t.testo); _colpi(_targa, o + Vector2(22 + T.largo(v.t.nomi, x.voce.nome, corpo), 19), x); var n := numeri(x); var qui := 14.0
	for i in [0, 2, 3]: T.scrivi(_targa, T.TESTO, n[i][0], o + Vector2(qui, 44), 14, v.plancia.st.grigio); T.scrivi(_targa, T.FORTE, n[i][1], o + Vector2(qui, 64), 21, Color.WHITE); qui += 72.0
	T.scrivi(_targa, T.FORTE, "VALIGETTA", o + Vector2(14, 84), 15, a); T.destra(_targa, T.FORTE, "I", o + Vector2(r.size.x - 10, 84), 16, a)


## Aperta: i nomi negli scomparti, e nel coperchio l'arma coi suoi numeri. Con il puntatore su un'altra si leggono i numeri di quella, in verde o in rosso rispetto a quella in mano.
func _aperta_scritte() -> void:
	var si := clampf((_t - 0.78) / 0.2, 0.0, 1.0); var d := dentro(); var su := _scritte
	if si <= 0.0 or d.is_empty(): return
	var k := _figura.size.y / INTERA.y; var chiaro := Color(v.t.testo, si); var a := Color(v.accento(), si); var grigio := Color(v.plancia.st.grigio, si); var quale := _sopra(d); var io := d[0]; var x := io; for q in d: if q.posto == quale: x = q
	# il coperchio
	var p := scena.nel_coperchio(-0.535, 0.318, -0.01); T.scrivi(su, v.t.nomi, Libreria.NOMI[_u().role].to_upper(), p + Vector2(0, 8 * k), roundi(21 * k), chiaro, 4); var fine := scena.nel_coperchio(0.535, 0.318, -0.01); T.destra(su, T.FORTE, "CHIUDI  I", fine + Vector2(0, 7 * k), roundi(15 * k), a, 4)
	p = scena.nel_coperchio(-0.500, -0.112, -0.03); T.scrivi(su, v.t.nomi, io.voce.nome, p, roundi(26 * k), a, 6); var l := T.largo(v.t.nomi, io.voce.nome, roundi(26 * k))
	if x.mano: T.scrivi(su, T.FORTE, "IN MANO", p + Vector2(l + 10, 0), roundi(16 * k), chiaro, 5)
	else: var con := ("1 azione" if v._morti() else "gratis") if x.viva else "ora no"; var tinta_con := Color(MEGLIO if x.viva else PEGGIO, si); var d2 := scena.nel_coperchio(0.500, -0.112, -0.03); T.destra(su, T.FORTE, con, d2, roundi(16 * k), tinta_con, 5); T.destra(su, v.t.nomi, x.voce.nome, d2 - Vector2(T.largo(T.FORTE, con, roundi(16 * k)) + 8, 0), roundi(22 * k), chiaro, 6)
	var n := numeri(x); var mia := numeri(d[0])
	for i in 5:
		var c := scena.nel_coperchio(ValigettaScena.NUMERI[i], -0.232, -0.03); var tinta := Color(1, 1, 1, si); if not x.mano and n[i][2] != mia[i][2]: tinta = Color(MEGLIO if n[i][2] > mia[i][2] else PEGGIO, si)
		T.centro(su, T.TESTO, n[i][0], c + Vector2(0, -7 * k), roundi(13 * k), grigio); if n[i][1] == "∞": ColpiVista.infinito(su, c + Vector2(0, 9 * k), 1.0, tinta)
		else: T.centro(su, v.t.titoli, n[i][1], c + Vector2(0, 17 * k), roundi(24 * k), tinta)
	# gli scomparti
	for q in d:
		var r := scena.riquadro(q.posto)
		if q.mano: su.draw_rect(r.grow(-1), a, false, 2.0); T.centro(su, T.FORTE, "IN MANO", r.get_center() + Vector2(0, 6), roundi(17 * k), a, 5); continue
		if q.posto == quale: su.draw_rect(r.grow(-1), Color(a, 0.14 * si)); su.draw_rect(r.grow(-1), chiaro, false, 2.0)
		var luce := chiaro if q.viva else Color(chiaro, 0.6 * si); T.scrivi(su, v.t.nomi, q.voce.nome, Vector2(r.position.x + 8, r.end.y - 8), roundi(16 * k), luce, 5); if q.posto != quale: _colpi(su, Vector2(r.position.x + 15 + T.largo(v.t.nomi, q.voce.nome, roundi(16 * k)), r.end.y - 14), q)
		if q.dopo: T.destra(su, T.FORTE, "N", Vector2(r.end.x - 9, r.position.y + 19), 17, a, 5)
	var f := scena.riquadro("lama"); T.destra(su, T.FORTE, "K", Vector2(f.end.x - 9, f.position.y + 18), 16, a, 5); T.scrivi(su, T.FORTE, v._lama(), Vector2(f.end.x - 22 - T.largo(T.FORTE, v._lama(), 15), f.position.y + 18), 15, chiaro, 5)
	if v._morti(): _scorte(si, k, chiaro, a)


func _scorte(si: float, k: float, chiaro: Color, a: Color) -> void:
	var su := _scritte; var u := _u(); var z: BattagliaZombie = g._z(); var b: BattagliaOndate = g._bw(); var dura: int = z.lame[u.id].get("dura", 0); if dura > 0: var f := scena.riquadro("lama"); T.destra(su, T.FORTE, "x%d" % dura, f.end - Vector2(9, 5), 15, Color(v.t.colpi, si), 5)
	for q: String in ["bende", "antidoti", "stecche"]: var n: int = z.get(q).get(u.id, 0); var r := scena.riquadro(q); T.destra(su, T.FORTE, str(n), Vector2(r.end.x - 6, r.end.y - 4), roundi(17 * k), chiaro if n > 0 else Color(chiaro, 0.4 * si), 5); if n < 1: T.icona(su, {bende = "benda", antidoti = "disinf", stecche = "stecca"}[q], r.get_center() - Vector2(6, 0), 20, Color(chiaro, 0.25 * si))
	if b == null: return
	var g0 := scena.riquadro("giubbotto"); var ha: int = u.scudo if b.giubbotti.get(u.id, 0) > 0 else 0
	if ha > 0: T.icona(su, "scudo", g0.end - Vector2(34, 13), 17, Color(T.AZZURRO, si)); T.destra(su, T.FORTE, str(ha), g0.end - Vector2(8, 6), 18, Color(T.AZZURRO, si), 5)
	else: T.icona(su, "scudo", g0.get_center(), 30, Color(chiaro, 0.20 * si))
	for i in 2:
		var r := scena.riquadro("hj"[i]); var suoi: Array = b.gadget.get(u.id, []); T.scrivi(su, T.FORTE, "HJ"[i], r.position + Vector2(8, 19), 16, a if i < suoi.size() else Color(a, 0.35 * si), 5)
		if i >= suoi.size(): continue
		var c: Button = g.tasca.posti[i + 1]; if g.posa == i or c.is_hovered(): su.draw_rect(r.grow(-1), Color(a, 0.2 * si)); su.draw_rect(r.grow(-1), a, false, 2.0)
		var lato := minf(r.size.x, r.size.y) * 0.72; su.draw_texture_rect(IconeGadget.gadget(suoi[i]), Rect2(r.get_center() - Vector2(lato, lato) / 2, Vector2(lato, lato)), false, Color(1, 1, 1, si * (1.0 if not b.usabili(u, suoi[i]).is_empty() else 0.45)))

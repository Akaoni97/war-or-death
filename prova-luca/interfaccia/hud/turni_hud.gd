class_name TurniHud
extends Control
## A CHI TOCCA (Nicholas, 28/12/2026), sempre in vista e uguale in ogni modalita: la fila dei turni sotto la barra in alto, il bordo dello schermo del colore di chi gioca, il pulsante che dice cosa succede e HAI FINITO al centro.
## Solo disegno: di chi e il turno lo dicono partita_turni.gd e partita_coppia.gd. Dei nemici si legge quante azioni restano solo dove sono sempre cinque (DeathMatch e Incursione), mai chi le ha: altrove direbbe quanti ce ne sono al buio.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const BLU := Color("4aa3ff")
const ROSSO := Color("ff5a48")
const NERO := Color("14110c")
const ALTA := 62.0
const GRANDE := 330.0
const PICCOLA := 166.0
const SOTTO := {zombie = 134.0, dm = 72.0, inc = 120.0, dif = 147.0, est = 130.0}   # dove finisce la barra in alto di ogni modalita
var v: VestitoHud
var g: Node3D
var _firma := []
var _suonato := []      # l'ultimo turno annunciato col suono


func vesti() -> void:
	g = v.g; name = "Turni"; mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_preset(Control.PRESET_FULL_RECT); v.add_child(self)


func si_vede() -> bool: return v._pronta() and not v._di_giorno() and not g.cover.visible and not g.battle.is_over and not g.sorteggio.visible and not g.decisivo.attivo and not g.apertura.attiva
func fondo() -> float: return SOTTO[v.tema] + ALTA
## Dove comincia la fila, a sinistra: la valigetta aperta non ci va sopra.
func sinistra() -> float:
	var l := -7.0
	for x in voci(): l += (GRANDE if x.attivo else PICCOLA) + 7
	return (size.x - l) / 2 - 7
func _in_rete() -> bool: return g._online()
## Uno contro uno sullo stesso computer: non c'e un "te".
func _faccia_a_faccia() -> bool: return g.cpu == null and not _in_rete()


## Tocca a una persona che sta davanti a questo schermo?
func mia() -> bool:
	if g.battle.current_team != g.viewer: return false
	return not g._a_ruota() or g.tocca != Giocatori.COMPUTER and (not _in_rete() or g.tocca == g._rete().giocatore)


## chi: solo i suoi, quando i nemici sono piu persone.
func _del_nemico(chi := -1) -> int:
	if v.tema not in ["dm", "inc"]: return -1
	var n := 0
	for u: Unit in g.battle.living(1 - g.viewer): if (chi < 0 or g._di(u.id) == chi) and not (v._a_terra.has(u.id) and not g.pieces[u.id].visible): n += maxi(u.ap, 0)   # chi si e rialzato al buio non si conta
	return n


## La fila: {nome, ora (scritta quando tocca a lui), c, azioni (-1 = non si dice), sotto, attivo}
func voci() -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var nostra: bool = g.battle.current_team == g.viewer; var morti := v._morti(); var nemico: Color = v.t.nemico if morti else ROSSO
	if g._a_ruota() and g.a_squadre: return _squadre()
	if g._a_ruota():
		var trovato := false
		for chi: int in range(g.nomi.size()) + [Giocatori.COMPUTER]:
			if not g.battle.living(0).any(func(u: Unit) -> bool: return g._di(u.id) == chi): continue
			var attivo: bool = nostra and g.tocca == chi; var nome: String = g._nome_di(chi).to_upper(); var aperto: bool = nostra and not attivo and not g.liberi(chi).is_empty(); var dopo: bool = aperto and nome == g._dopo_di_me().to_upper(); trovato = trovato or aperto
			var io: bool = _in_rete() and chi == g._rete().giocatore
			out.append({nome = "TU" if io else nome, ora = "TOCCA A TE" if io else ("MUOVE IL COMPUTER" if chi == Giocatori.COMPUTER else "TOCCA A " + nome), c = g._colore_di(chi), azioni = g._mosse_rimaste() if attivo else -1, sotto = "" if attivo else ("DOPO" if dopo else ("" if aperto else ("HAI FINITO" if io else "HA FINITO"))), attivo = attivo})
		out.append({nome = "I MORTI" if morti else "NEMICO", ora = "TOCCA AI MORTI" if morti else "TURNO NEMICO", c = nemico, azioni = -1 if nostra else _del_nemico(), sotto = "" if not nostra or trovato else "DOPO", attivo = not nostra}); return out
	for s in 2:
		var io: bool = s == g.viewer; var attivo: bool = g.battle.current_team == s; var nome := "TU" if io else ("I MORTI" if morti else "NEMICO"); var ora := "TOCCA A TE" if io else ("TOCCA AI MORTI" if morti else "TURNO NEMICO")
		if _faccia_a_faccia(): nome = g.TEAM[s]; ora = "TOCCA AL " + g.TEAM[s]
		elif not io and _in_rete() and str(g._rete().nomi[s]) != "": nome = str(g._rete().nomi[s]).to_upper(); ora = "TOCCA A " + nome
		out.append({nome = nome, ora = ora, c = [BLU, ROSSO][s] if v.tema in ["dm", "inc"] else (v.t.accento if io else nemico), azioni = -1 if not attivo else (g._mosse_rimaste() if io else _del_nemico()), sotto = "" if attivo else "DOPO", attivo = attivo})
	return out


## DeathMatch in tre o in quattro: i blu e poi i rossi, ognuno col suo colore e sotto quello della squadra.
func _squadre() -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var adesso: int = g.battle.current_team; var prossimo := false
	for s in 2:
		for chi: int in Giocatori.di_squadra(g.lati, s) + [Giocatori.COMPUTER]:
			if not g.battle.living(s).any(func(u: Unit) -> bool: return g._di(u.id) == chi): continue
			var attivo: bool = adesso == s and g.tocca == chi; var io: bool = _in_rete() and chi == g._rete().giocatore; var nome: String = g._nome_di(chi).to_upper(); var aperto: bool = adesso == s and not attivo and not g.liberi(chi).is_empty()
			var dopo: bool = aperto and not prossimo; prossimo = prossimo or aperto
			var sotto := "" if attivo or adesso != s or aperto and not dopo else ("DOPO" if dopo else ("HAI FINITO" if io else "HA FINITO"))
			out.append({nome = "TU" if io else nome, ora = "TOCCA A TE" if io else ("MUOVE IL COMPUTER" if chi == Giocatori.COMPUTER else "TOCCA A " + nome), c = g._colore_di(chi), azioni = -1 if not attivo else (g._mosse_rimaste() if s == g.viewer else _del_nemico(chi)), sotto = sotto, attivo = attivo, lato = s})
	return out


func _ora() -> Dictionary:
	for x in voci(): if x.attivo: return x
	return {nome = "", ora = "", c = v.t.testo, azioni = -1, sotto = "", attivo = true}


static func quante(n: int) -> String: return "" if n < 0 else ("AZIONI FINITE" if n == 0 else ("RESTA 1 AZIONE" if n == 1 else "RESTANO %d AZIONI" % n))


## A ogni fotogramma, da vestito_hud.gd.
func segui() -> void:
	visible = si_vede()
	if not visible: return
	var f := [voci(), size, Lingua.codice]
	if f != _firma: _firma = f; queue_redraw()
	v._se_cambia(g.end_btn, [f, g._testo_fine(), g.end_btn.disabled, g.end_btn.is_hovered(), g._finito()])
	var turno: Array = [g.game, g.battle.round_number, g.battle.current_team, g.tocca if g._a_ruota() else -1]
	if turno != _suonato and mia() and g._my_turn():
		if not _suonato.is_empty(): g._ag().suona("tocca_a_te", Vector3.INF, Vector3.INF, -4.0)
		_suonato = turno


func _draw() -> void:
	if not v._pronta(): return
	var tutte := voci(); var titoli: Font = v.t.titoli; var l := -7.0; var chi := _ora().c as Color
	for i in 12: draw_rect(Rect2(i, i, size.x - 2 * i, size.y - 2 * i), Color(chi, 0.95 if i < 5 else 0.42 * (1.0 - (i - 5) / 7.0)), false, 1.0)
	for x in tutte: l += (GRANDE if x.attivo else PICCOLA) + 7
	var o := Vector2((size.x - l) / 2, SOTTO[v.tema])
	draw_rect(Rect2(o - Vector2(7, 5), Vector2(l + 14, ALTA + 10)), Color(v.t.fondo, 0.94))
	for x in tutte:
		var r := Rect2(o, Vector2(GRANDE if x.attivo else PICCOLA, ALTA)); var c: Color = x.c; var fatto: bool = x.sotto in ["HA FINITO", "HAI FINITO"]; var m := r.get_center().x; o.x = r.end.x + 7
		if x.attivo:
			draw_rect(r, c); var s := quante(x.azioni); T.centro(self, titoli, x.ora, Vector2(m, r.position.y + (32 if s != "" else 42)), T.adatta(titoli, x.ora, 33, r.size.x - 20), NERO)
			if s != "": T.centro(self, T.FORTE, s, Vector2(m, r.end.y - 8), 20, NERO)
		else:
			draw_rect(r, Color(c, 0.12)); draw_rect(r.grow(-1), Color(c, 0.35 if fatto else 0.6), false, 2.0); var chiaro := Color(c.lightened(0.2), 0.55 if fatto else 1.0)
			T.centro(self, titoli, x.nome, Vector2(m, r.position.y + (30 if x.sotto != "" else 38)), T.adatta(titoli, x.nome, 24, r.size.x - 16), chiaro); T.centro(self, T.FORTE, x.sotto, Vector2(m, r.end.y - 8), 17, chiaro)
		if x.has("lato"): draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), [BLU, ROSSO][x.lato])


## Il pulsante in basso a destra: pieno se tocca a chi guarda, solo il contorno se si aspetta. Non dice mai ATTENDI senza dire chi.
func tasto() -> void:
	if not v._pronta(): return
	var b: Button = g.end_btn; var r := Rect2(Vector2.ZERO, b.size); var x := _ora(); var c: Color = x.c; var titoli: Font = v.t.titoli; var m := r.size.x / 2
	if not mia():
		b.draw_rect(r, Color(v.t.fondo, 0.96)); b.draw_rect(r.grow(-1.5), c, false, 3.0); var s: String = {"": "si muove", "AZIONI FINITE": "azioni finite", "RESTA 1 AZIONE": "resta 1 azione"}.get(quante(x.azioni), "restano %d azioni" % x.azioni)
		if x.azioni < 0 and v._morti(): s = "si muovono"
		T.centro(b, titoli, x.ora, Vector2(m, 43), T.adatta(titoli, x.ora, 34, r.size.x - 24), c.lightened(0.15)); T.centro(b, T.FORTE, s, Vector2(m, 67), 19, c.lightened(0.3)); return
	var finito: bool = g._finito(); var spento := b.disabled; var n: int = g._mosse_rimaste(); var testo: String = g._testo_fine()[0]; var batte := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.003) if finito else 0.0
	b.draw_rect(r, c.darkened(0.45) if spento else c.lightened(0.12 * float(b.is_hovered()) + 0.22 * batte))
	if finito: b.draw_rect(r.grow(3), Color(1, 1, 1, 0.35 + 0.4 * batte), false, 3.0)
	T.centro(b, titoli, testo, Vector2(m, 43), T.adatta(titoli, testo, 36, r.size.x - 20), NERO); var sotto := "SPAZIO · azioni finite" if n == 0 else ("SPAZIO · resta %d azione" if n == 1 else "SPAZIO · restano %d azioni") % n
	if b.is_hovered() and not finito: sotto = "MAIUSC+SPAZIO: finito con tutti"
	T.centro(b, T.FORTE, sotto, Vector2(m, 67), T.adatta(T.FORTE, sotto, 19, r.size.x - 16), NERO)


## Al centro finche chi gioca non chiude. Se gli restano azioni lo dice prima, e si torna indietro cliccando un soldato.
func finito() -> void:
	if g._avviso_t < 0.0 or not v._s.is_empty() or not si_vede(): return
	var su: Control = g.avviso_fine; var a := clampf(g._avviso_t / 0.2, 0.0, 1.0); var c := Color(_ora().c as Color, a); var r := Rect2(Vector2.ZERO, su.size); var n: int = g._mosse_rimaste(); var dopo: String = g._dopo_di_me().to_upper(); var titoli: Font = v.t.titoli
	var poi := ("SPAZIO: tocca ai morti" if v._morti() else "SPAZIO: tocca al nemico") if dopo == "" else ("SPAZIO: tocca al computer" if dopo == "COMPUTER" else "SPAZIO: tocca a " + dopo)
	su.draw_rect(r, Color(0.03, 0.04, 0.05, 0.92 * a)); for y in [0.0, r.size.y - 4]: su.draw_rect(Rect2(0, y, r.size.x, 4), c)
	var titolo := "HAI FINITO" if n == 0 else ("TI RESTA 1 AZIONE" if n == 1 else "TI RESTANO %d AZIONI" % n)
	T.centro(su, titoli, titolo, Vector2(r.size.x / 2, 51), T.adatta(titoli, titolo, 48, r.size.x - 40), c)
	var sotto: String = Lingua.t(poi) + ("" if n == 0 else "   ·   " + Lingua.t("clicca un soldato per usarle")); T.centro(su, T.FORTE, sotto, Vector2(r.size.x / 2, 81), T.adatta(T.FORTE, sotto, 24, r.size.x - 30), Color(0.95, 0.96, 0.96, a))

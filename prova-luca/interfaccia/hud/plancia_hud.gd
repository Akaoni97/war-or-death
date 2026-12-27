class_name PlanciaHud
## La plancia di armi, azioni e mossa (la scelta di Nicholas del 27/12/2026: a Luca non convincevano). Lo schema e uno, il materiale e i colori sono della modalita: pezzi/<tema>_plancia.png e STILE.
##   In alto quanto resta: azioni, tiro e mossa. In mezzo l'arma in mano coi suoi numeri e le altre. Sotto i tasti, divisi fra quelli che si prendono il tiro e quelli che lo lasciano; se uno e spento dice perche.
##   Sulla mappa la strada fino alla casella, quanto costa e cosa si puo fare dopo.
## In Zombie e Difendi o Muori ci stanno anche la lama, le tasche e i rimedi. Non decide niente: regole, tasti e spiegazioni restano nei partita_*.gd. La usa vestito_hud.gd.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const X := 694.0
const STATO := 30.0
const TASTO := 70.0
const TASCHE := 36.0
const IN_MANO := 213.0         # con quattro posti: quella in mano, le altre fanno a meta
const SPENTO := Color("ffb9a8")
const RUMORE := Color("ff9a4d")
const ORDINE := [1, 0, 2, 3]   # dopo quella in mano: le trovate, la pistola, la lama
## grigio: le scritte piccole. bordo: dove comincia la riga in alto. nome, tasto, numero: i corpi, ogni carattere ha il suo.
const STILE := {
	dm = {grigio = Color("9fb0bf"), bordo = 12.0, nome = 25, tasto = 20, numero = 28}, inc = {grigio = Color("cfd2cc"), bordo = 12.0, nome = 25, tasto = 18, numero = 29},
	zombie = {grigio = Color("d6ccb4"), bordo = 14.0, nome = 17, tasto = 15, numero = 20}, dif = {grigio = Color("bcc6c8"), bordo = 26.0, nome = 17, tasto = 13, numero = 19},
	est = {grigio = Color("bccabf"), bordo = 14.0, nome = 23, tasto = 17, numero = 26}}
var cartello := Rect2()   # dove sta il cartellino della casella sotto il puntatore: li le scritte della mappa tacciono
var v: VestitoHud
var g: Node3D
var st: Dictionary
var morti := false             # Zombie e Difendi o Muori: quattro posti per le armi e le tasche
var largo := 514.0             # fin qui: a destra le carte in mano tengono la loro misura
var alto := 212.0
var armi_alte := 82.0
var fondo := Control.new()


func vesti() -> void:
	g = v.g; st = STILE[v.tema]; morti = v._morti(); if morti: largo = 468.0; alto = 236.0; armi_alte = 70.0
	fondo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; fondo.mouse_filter = Control.MOUSE_FILTER_STOP; g.ui.add_child(fondo); g.ui.move_child(fondo, v.get_index() + 1); fondo.draw.connect(_fondo)


## Torna dove comincia, dall'alto.
func disponi(giu: float) -> float:
	var y := giu - alto; VestitoHud._posa(fondo, Rect2(X, y, largo, alto)); fondo.visible = not v._di_giorno()
	if morti: _posti(y + STATO)
	else: VestitoHud._posa(g.cambio, Rect2(X, y + STATO, largo, armi_alte))
	var n := v._comandi.size(); var l := (largo - 16 - 12 - 6 * (n - 2)) / n; var x := X + 8
	for b in _in_fila(): VestitoHud._posa(b, Rect2(x, giu - TASTO - 8, l, TASTO)); x += l + (12.0 if b == g.tasti[1] else 6.0)
	return y


## Zombie e Difendi o Muori: quella in mano per prima e larga, poi le altre, la lama in fondo. Sotto le tasche e i rimedi.
func _posti(y: float) -> void:
	VestitoHud._posa(g.rastrelliera, Rect2(X, y, largo, armi_alte)); var u: UnitaCarte = g._scelto()
	if u != null and g._bo().armi.has(u.id):
		var in_mano: int = g._bo().posto_in_mano(u) + 1; var x := 0.0; var l := (largo - IN_MANO) / 3
		for i: int in [in_mano] + ORDINE.filter(func(k: int) -> bool: return k != in_mano): var q := IN_MANO if i == in_mano else l; VestitoHud._posa(g.rastrelliera.posti[i], Rect2(x, 0, q, armi_alte)); x += q
	y += armi_alte + 3; VestitoHud._posa(g.tasca, Rect2(X + 8, y, 262, 32)); var xt := 0.0
	for i in 3: var l: float = [122.0, 62.0, 62.0][i]; VestitoHud._posa(g.tasca.posti[i], Rect2(xt, 0, l, 32)); xt += l + 6
	VestitoHud._posa(v.rimedi, Rect2(X + largo - 158, y, 150, 32))


## Prima quelli al posto del tiro.
func _in_fila() -> Array[Button]:
	var prima: Array[Button] = [g.tasti[0], g.tasti[1]]
	for b: Button in [g.reagisci] + v._comandi: if b not in prima: prima.append(b)
	return prima


func aggiorna() -> void:
	v._se_cambia(fondo, [stato(), g._scelto().fiato if g._scelto() != null else 0, v.accento(), Lingua.codice]); if g.info.text.begins_with(" "): g.info.text = g.info.text.strip_edges()
	if morti: for i in 4: v._se_cambia(g.rastrelliera.posti[i], [g.selected, stato(), _posto(i), g.rastrelliera.posti[i].size, g.rastrelliera.posti[i].is_hovered(), v.accento(), Lingua.codice])
	else: v._se_cambia(g.cambio, [g.selected, _sue(), g._scelto().altra if g._scelto() != null else "", g.cambio.disabled, Lingua.codice])
	g.info.modulate.a = float(g.info.text != "")


func _sue() -> Array: var u: UnitaCarte = g._scelto(); return [] if u == null or g._mu() == null else [g._vedi(u), g._mu().prendibili(u), u.gittata(), u.scambiato]
func _mio() -> bool: var u: UnitaCarte = g._scelto(); return u != null and u.is_alive() and u.team == g.viewer


## Puo ancora sparare, con quello che ha in mano?
func _carica(u: UnitaCarte) -> bool: return g._z().ha_colpi(u) if morti else u.arma > 0 or g._mu().senza_fine(u) or u.caricatore > 0


## Quello che si legge in alto: {azioni, tiro, si, passo, rumore}. Vuoto se non c'e un operatore scelto.
func stato() -> Dictionary:
	if not _mio() or (g._z() if morti else g._mu()) == null: return {}
	var u: UnitaCarte = g._scelto(); var ap := maxi(u.ap, 0); var s := {azioni = ap, tiro = "TIRO PRONTO", si = true, passo = maxi(1, g.battle.passo_di(u) + u.scatto), rumore = u.mosse > 0 and Passo.la_prossima(u)}
	if g._so() != null and g._so().in_soccorso(u): s.tiro = "MANI OCCUPATE"; s.si = false; s.fermo = true
	elif u.guardia: s.tiro = "IN GUARDIA"
	elif u.has_shot: s.tiro = "TIRO USATO"; s.si = false
	elif not _carica(u): s.tiro = "SENZA COLPI"; s.si = false
	elif ap < 1: s.tiro = "NIENTE TIRO"; s.si = false
	return s


## Perche un tasto e spento: [scritta, e una buona notizia]. Vuoto se non c'e niente da dire.
func motivo(b: Button) -> Array:
	if not b.disabled or not _mio() or g._b() == null: return []
	var u: UnitaCarte = g._scelto(); var i: int = g.tasti.find(b); var reazione: bool = b == g.reagisci and not morti
	var mossa := "guardia" if i == 0 else ("soppressione" if i == 1 else ("reazione" if reazione else ""))
	if mossa != "" and g._chiusa(mossa): return ["livello %d" % Carriera.quando(mossa), false]
	if g._so() != null and g._so().in_soccorso(u): return ["in ginocchio", false]
	if i == 0 and u.guardia or reazione and u.reazione != Reazione.NIENTE or i == 3 and u.attorno: return ["già attiva", true]
	if g.battle.current_team != g.viewer: return []
	if morti and b == g.reagisci: return ["azioni finite" if u.ap < 1 else ("niente da dare" if g.battle.living(u.team).any(func(x: UnitaCarte) -> bool: return x != u and g.battle._accanto(u.cell, x.cell)) else "nessuno accanto"), false]
	if morti and i == 2: return [_senza_cura(u), false]
	if i == 2 and u.sangue < 1: return ["non sanguina", false]
	if i in [0, 1] and u.has_shot: return ["tiro usato", false]
	if i == 0 and Andatura.vale(u) and u.andatura == Andatura.Passo_.CORSA: return ["hai corso", false]
	if u.ap < 1: return ["azioni finite", false]
	if i == 0 and u.reazione != Reazione.NIENTE: return ["è in reazione", false]
	if i in [0, 1] and not _carica(u): return ["senza colpi", false]
	if i == 1:
		if not g.battle.sopprimibili(u).is_empty(): return []
		return ["già fatto" if g.battle.visible_enemies(u.team).any(func(f: UnitaCarte) -> bool: return f.soppresso and not g.battle.tiro_noto(u, f).is_empty()) else "nessuno a tiro", false]
	if reazione: return ["è in guardia" if u.guardia else ("già un altro" if g.battle.living(u.team).any(func(x: UnitaCarte) -> bool: return x.reazione != Reazione.NIENTE) else ""), false]
	return []


## Zombie: cosa manca per curarsi.
func _senza_cura(u: UnitaCarte) -> String:
	var z: BattagliaZombie = g._z(); var f: Array = z.ferite.get(u.id, {}).values()
	if f.is_empty() and u.sangue < 1: return "nessuna ferita"
	if u.ap < 1: return "azioni finite"
	if u.sangue > 0 and z.bende.get(u.id, 0) < 1: return "senza bende"
	if f.any(func(q: Dictionary) -> bool: return q.chiusa or q.febbre) and z.antidoti.get(u.id, 0) < 1: return "senza antidoti"
	return "senza stecche" if f.any(func(q: Dictionary) -> bool: return q.tipo == Ferite.Tipo.FRATTURA) and z.stecche.get(u.id, 0) < 1 else ""


# --- disegno

func _corpo(quanto: String) -> int: return st[quanto]
## Il segno di un'azione: quadro, o tondo se la modalita li ha a penna. m: il centro.
func _costo(su: CanvasItem, m: Vector2, c: Color) -> void:
	if v.tema == "zombie": su.draw_circle(m, 5.5, c, true, -1, true)
	else: su.draw_rect(Rect2(m - Vector2(5, 5), Vector2(10, 10)), c)


func _fondo() -> void:
	var s := stato(); var a := v.accento(); var r := Rect2(Vector2.ZERO, fondo.size); var da: float = st.bordo; var grigio: Color = st.grigio
	if v.tema == "dm": fondo.draw_rect(r, Color(0.05, 0.074, 0.096, 0.96)); fondo.draw_rect(Rect2(0, 0, r.size.x, STATO), Color(0.015, 0.025, 0.035, 0.9)); fondo.draw_rect(r.grow(-0.5), Color(1, 1, 1, 0.16), false, 1.0)
	else: T.pezzo(fondo, v.tema + "_plancia", r)
	if s.is_empty(): T.centro(fondo, v.t.nomi, "SCEGLI UN OPERATORE", Vector2(r.size.x / 2, 23), 18, v.t.testo); return
	var y := 21.0; var ap: int = s.azioni; var l := T.azioni(fondo, Vector2(da, 15), ap, maxi(ap, 2), 13, a, v.tema == "zombie")
	T.scrivi(fondo, T.FORTE, "%d AZIONI" % ap if ap != 1 else "1 AZIONE", Vector2(da + 10 + l, y), 18, v.t.testo if ap > 0 else SPENTO)
	T.centro(fondo, T.FORTE, s.tiro, Vector2(r.size.x * 0.47, y), 18, (v.t.vita as Color).lightened(0.15) if s.si else SPENTO)
	var m := "MOSSA %d CASELLE" % s.passo if s.passo != 1 else "MOSSA 1 CASELLA"
	if ap < 1 or s.has("fermo"): m = "FERMO"
	elif s.rumore: m = "MOSSA %d · FA RUMORE" % s.passo
	T.destra(fondo, T.FORTE, m, Vector2(r.size.x - da, y), 18, grigio if ap < 1 else (RUMORE if s.rumore else v.t.testo))
	var corto := PassoVista.fiatone(g._scelto())
	if not corto.is_empty():   # il fiato corto sta appoggiato sopra la plancia: cosa toglie e quanto dura
		var lf := maxf(T.largo(T.FORTE, corto[0], 17), T.largo(T.TESTO, corto[1], 16)) + 24; var qf := Rect2(r.size.x - lf, -48, lf, 45)
		fondo.draw_rect(qf, Color(v.t.fondo, 0.94)); fondo.draw_rect(Rect2(qf.position, Vector2(4, 45)), corto[2]); T.scrivi(fondo, T.FORTE, corto[0], qf.position + Vector2(13, 19), 17, corto[2]); T.scrivi(fondo, T.TESTO, corto[1], qf.position + Vector2(13, 37), 16, v.t.testo)
	var sotto := alto - TASTO - 14; T.scrivi(fondo, T.TESTO, "AL POSTO DEL TIRO", Vector2(9, sotto), 15, grigio); T.scrivi(fondo, T.TESTO, "IL TIRO TI RESTA", Vector2(_in_fila()[2].position.x - X + 1, sotto), 15, grigio)


func tasto(b: Button) -> void:
	var d: Dictionary = v._voci[b].call(); var si := not b.disabled; var acceso: bool = si and (b.is_hovered() or d.get("acceso", false)); var r := Rect2(Vector2.ZERO, b.size); var m := motivo(b); var a := 1.0 if si else 0.6; var dm := v.tema == "dm"
	if acceso and dm: T.pezzo(b, "dm_tasto_su", r)
	else: T.pezzo(b, "%s_tasto%d" % [v.tema, 1 + v._comandi.find(b) % {zombie = 3, inc = 2}.get(v.tema, 1)], r, Color.WHITE if si else Color(0.5, 0.5, 0.5, 0.9))
	if acceso and not dm: b.draw_rect(r.grow(-2), v.accento())
	var c := Color(0.08, 0.07, 0.05) if acceso else Color(v.t.testo, a); var x := r.size.x / 2; var perche: bool = not m.is_empty() and m[0] != ""
	if v.tema == "zombie" and d.i in ["benda", "disinf", "stecca"] and si and not acceso: c = Color("cfe07c")
	T.icona(b, d.i, Vector2(x, 18 if perche else 25), 22 if perche else 29, c); T.centro(b, v.t.nomi, d.nome, Vector2(x, 46 if perche else 60), T.adatta(v.t.nomi, d.nome, _corpo("tasto"), r.size.x - 8), c)
	if perche: T.centro(b, T.FORTE, m[0], Vector2(x, 62), T.adatta(T.FORTE, m[0], 15, r.size.x - 6), (v.t.vita as Color).lightened(0.15) if m[1] else SPENTO)
	T.destra(b, T.FORTE, d.k, Vector2(r.size.x - 6, 17), 16, c if acceso else Color(v.accento(), a))
	if si: _costo(b, Vector2(12, 12), c if acceso else v.accento())   # costa un'azione


## Dove sta ogni arma dentro la targa: larga quella in mano.
func posto_arma(i: int, quante: int) -> Rect2:
	var s: Vector2 = g.cambio.size; var primo := s.x if quante < 2 and v.tema != "est" else (306.0 if quante < 3 else 274.0)
	if i == 0: return Rect2(0, 0, primo, s.y)
	var l := (s.x - primo) / maxi(1, quante - 1); return Rect2(primo + l * (i - 1), 0, l, s.y)


func armi() -> void:
	var u: UnitaCarte = g._scelto(); var b: Button = g.cambio
	if u == null or g._mu() == null: return
	var ora: Dictionary = g._vedi(u); var sue: Array[Dictionary] = ora.sue; var sopra: int = g._sotto_il_mouse(sue); var puo: Array = g._mu().prendibili(u) if not b.disabled else []; var dopo: String = g._mu().prossima(u) if not b.disabled else ""; var a := v.accento()
	if v.tema == "est" and sue.size() == 1: T.scrivi(b, T.FORTE, "secondo posto", Vector2(320, 38), 20, Color(v.t.testo, 0.65)); T.scrivi(b, T.TESTO, "vuoto", Vector2(320, 60), 16, Color(v.t.testo, 0.5))
	for i in sue.size():
		var q := sue[i]; var r := posto_arma(i, sue.size())
		if i == 0: _in_mano(b, r, u, q, ora, sue.size()); continue
		var viva: bool = q.q in puo; var luce := 1.0 if viva else 0.5; var x := r.position.x + 9; var tre := sue.size() > 2
		if viva and i == sopra: b.draw_rect(r.grow_individual(-1, -1, -1, -1), Color(a, 0.2))
		b.draw_rect(Rect2(r.position.x, 0, 1, r.size.y), Color(1, 1, 1, 0.16)); FotoArma.disegna(b, q.quale, Vector2(x + (23 if tre else 45), 18), Vector2(48 if tre else 90, 28), 0.0, Color(1.2, 1.2, 1.2) * Color(luce, luce, luce))
		if q.q == dopo: T.destra(b, T.FORTE, "N", Vector2(r.end.x - 8, 19), 17, a)
		if viva: T.destra(b, T.FORTE, "gratis", Vector2(r.end.x - (22 if q.q == dopo else 8), 19), 15, v.t.vita)
		var c := Color(v.t.testo, 1.0 if viva else 0.55); var corpo := T.adatta(v.t.nomi, q.voce.nome, _corpo("nome") - 5, r.size.x - (44 if q.corta else 58)); T.scrivi(b, v.t.nomi, q.voce.nome, Vector2(x, 50), corpo, c); var l := T.largo(v.t.nomi, q.voce.nome, corpo)
		if q.corta: ColpiVista.infinito(b, Vector2(x + l + 15, 44), 1.0, Color(v.t.colpi, luce))
		else: T.icona(b, "colpo", Vector2(x + l + 12, 44), 14, Color(v.t.colpi, luce)); T.scrivi(b, T.FORTE, str(ora.colpi), Vector2(x + l + 21, 50), 16, Color(v.t.colpi, luce))
		if tre: T.scrivi(b, T.TESTO, "danno %d · %d%%" % [q.voce.danno, q.voce.mira], Vector2(x, 69), 15, Color(st.grigio, 1.0 if viva else 0.7))
		else: T.scrivi(b, T.TESTO, "danno %d · mira %d%% · gittata %d" % [q.voce.danno, q.voce.mira, q.voce.gittata], Vector2(x, 69), T.adatta(T.TESTO, "danno %d · mira %d%% · gittata %d" % [q.voce.danno, q.voce.mira, q.voce.gittata], 16, r.size.x - 16), Color(st.grigio, 1.0 if viva else 0.7))


func _in_mano(b: Button, r: Rect2, u: UnitaCarte, q: Dictionary, ora: Dictionary, quante: int) -> void:
	b.draw_rect(r, Color(v.accento(), 0.12)); b.draw_rect(Rect2(0, 0, 5, r.size.y), v.accento()); var lf := 88.0 if quante > 2 else 112.0
	FotoArma.disegna(b, q.quale, Vector2(14 + lf / 2, r.size.y / 2), Vector2(lf, 56), 0.0, Color(1.3, 1.3, 1.3)); var x := lf + 26; var spazio := r.end.x - x - 8; var voce: Dictionary = u.imbracciata() if ora.speciale > 0 else q.voce
	var corpo := T.adatta(v.t.nomi, q.voce.nome, _corpo("nome"), spazio - (62 if not q.corta and ora.speciale < 1 else 26)); T.scrivi(b, v.t.nomi, q.voce.nome, Vector2(x, 27), corpo, v.t.testo); var dopo := x + T.largo(v.t.nomi, q.voce.nome, corpo) + 8
	if ora.speciale > 0: T.scrivi(b, T.FORTE, "SPECIALE x%d" % ora.speciale, Vector2(dopo, 25), T.adatta(T.FORTE, "SPECIALE x%d" % ora.speciale, 15, r.end.x - dopo - 4), v.t.colpi)
	elif q.corta: ColpiVista.infinito(b, Vector2(dopo + 10, 20), 1.1, v.t.colpi)
	elif ora.colpi < 1: T.icona(b, "colpo", Vector2(dopo + 8, 19), 16, v.t.poca); T.scrivi(b, T.FORTE, "0", Vector2(dopo + 18, 26), 18, v.t.poca)
	else: T.colpi(b, Vector2(dopo, 19), ora.colpi, ora.colpi, 14, v.t.colpi)
	var n := [["DANNO", str(voce.danno)], ["MIRA", "%d%%" % voce.mira], ["GITTATA", str(u.gittata())]]
	for i in 3: var qui: float = x + spazio * [0.0, 0.33, 0.74][i]; T.scrivi(b, T.TESTO, n[i][0], Vector2(qui, 46), 14, st.grigio); T.scrivi(b, v.t.titoli, n[i][1], Vector2(qui, 73), _corpo("numero"), Color.WHITE)


# --- le armi in Zombie e Difendi o Muori

## Quello che mostra un posto della rastrelliera. i: 0 la pistola, 1 e 2 le trovate, 3 la lama.
func _posto(i: int) -> Array:
	var u: UnitaCarte = g._scelto(); var b: BattagliaBottino = g._bo()
	if u == null or b == null or not b.armi.has(u.id): return []
	if i == ArmiZombie.FERRO: return [b.lame[u.id].duplicate()]
	var sue: Array = b.armi[u.id]
	if i > sue.size(): return ["vuoto"]
	return [b.pistole[u.id] if i == 0 else Arsenale.nome_roster(sue[i - 1].quale), -1 if i == 0 else sue[i - 1].colpi, b.posto_in_mano(u) == i - 1, i - 1 in b.impugnabili(u), i - 1 == b.quella_giusta(u), b.meno_mira(u)]


func posto_morti(i: int) -> void:
	var c: Button = g.rastrelliera.posti[i]; var r := Rect2(Vector2.ZERO, c.size); var p := _posto(i); var a := v.accento(); var lampo: float = g.rastrelliera._lampi.get(i, 0.0); var u: UnitaCarte = g._scelto()
	if p.is_empty(): return
	if c.position.x > 1: c.draw_rect(Rect2(0, 4, 1, r.size.y - 8), Color(1, 1, 1, 0.2))
	if i == ArmiZombie.FERRO:
		var q: int = p[0].get("quale", -1); var s := v._lama()
		if q < 0: T.icona(c, "coltello", Vector2(54, 25), 30, v.t.testo)
		else: c.draw_set_transform(Vector2(50, 24), -0.35, Vector2(0.72, 0.72)); ArmiZombie._sagoma(c, q, Vector2.ZERO); c.draw_set_transform(Vector2.ZERO)
		T.scrivi(c, v.t.nomi, s, Vector2(9, 60), T.adatta(v.t.nomi, s, _corpo("nome") - 3, r.size.x - 16 - (22 if p[0].get("dura", 0) > 0 else 0)), v.t.testo); T.scrivi(c, T.FORTE, "K", Vector2(9, 19), 16, a)
		if p[0].get("dura", 0) > 0: T.destra(c, T.FORTE, "x%d" % p[0].dura, Vector2(r.size.x - 8, 60), 15, v.t.colpi)
	elif p[0] is String and p[0] == "vuoto": T.centro(c, T.TESTO, "vuoto", r.size / 2 + Vector2(0, 6), 17, Color(v.t.testo, 0.5))
	else:
		var voce: Dictionary = Armeria.ARMI[p[0]]
		if p[2]: _tenuta(c, r, u, p, voce)
		else:
			var viva: bool = p[3]; var luce := 1.0 if viva else 0.55; var chiaro := Color(v.t.testo, luce)
			if viva and c.is_hovered(): c.draw_rect(r.grow(-1), Color(a, 0.22))
			FotoArma.disegna(c, p[0], Vector2(r.size.x * 0.44, 18), Vector2(62, 26), 0.0, Color(1.25, 1.25, 1.25) * Color(luce, luce, luce)); T.scrivi(c, v.t.nomi, voce.nome, Vector2(9, 47), T.adatta(v.t.nomi, voce.nome, _corpo("nome") - 3, r.size.x - 42), chiaro)
			if p[1] < 0: ColpiVista.infinito(c, Vector2(r.size.x - 17, 42), 0.9, Color(v.t.colpi, luce))
			else: T.destra(c, T.FORTE, str(p[1]), Vector2(r.size.x - 7, 47), 16, Color(v.t.colpi if p[1] > 0 else v.t.poca, luce)); T.icona(c, "colpo", Vector2(r.size.x - 14 - T.largo(T.FORTE, str(p[1]), 16), 41), 13, Color(v.t.colpi if p[1] > 0 else v.t.poca, luce))
			var n := "danno %d · %d%%" % [voce.danno, voce.mira]; T.scrivi(c, T.TESTO, n, Vector2(9, 64), T.adatta(T.TESTO, n, 15, r.size.x - 14), Color(st.grigio, luce))
			if viva: _costo(c, Vector2(r.size.x - 12, 12), a)   # cambiare costa un'azione
			if viva and p[4]: T.destra(c, T.FORTE, "N", Vector2(r.size.x - 21, 18), 16, a)
	if lampo > 0: c.draw_rect(r, Color(1, 0.9, 0.6, 0.55 * lampo))


func _tenuta(c: Button, r: Rect2, u: UnitaCarte, p: Array, voce: Dictionary) -> void:
	c.draw_rect(r, Color(v.accento(), 0.13)); c.draw_rect(Rect2(0, 0, 5, r.size.y), v.accento()); FotoArma.disegna(c, p[0], Vector2(52, 47), Vector2(80, 36), 0.0, Color(1.3, 1.3, 1.3))
	var corpo := T.adatta(v.t.nomi, voce.nome, _corpo("nome"), r.size.x - 96); T.scrivi(c, v.t.nomi, voce.nome, Vector2(13, 22), corpo, v.t.testo); var fine := r.size.x - 9
	if u.arma > 0: T.destra(c, T.FORTE, "SPECIALE x%d" % u.arma, Vector2(fine, 21), 15, v.t.colpi)
	elif p[1] < 0: ColpiVista.infinito(c, Vector2(fine - 10, 16), 1.0, v.t.colpi)
	elif p[1] > 6 or p[1] < 1: var col: Color = v.t.colpi if p[1] > 0 else v.t.poca; T.destra(c, T.FORTE, str(p[1]), Vector2(fine, 22), 18, col); T.icona(c, "colpo", Vector2(fine - 9 - T.largo(T.FORTE, str(p[1]), 18), 16), 15, col)
	else: T.colpi(c, Vector2(fine - p[1] * 10.9 - 2, 16), p[1], p[1], 14, v.t.colpi)
	var ora: Dictionary = g.battle.arma_in_mano(u); var trema: int = p[5]; var n := [["DANNO", str(ora.danno), 0], ["MIRA", "%d%%" % (ora.mira - trema), trema], ["GITT.", str(g.battle.gittata(u)), 0]]
	for i in 3: var qui: float = 97 + [0.0, 41.0, 84.0][i]; T.scrivi(c, T.TESTO, n[i][0], Vector2(qui, 42), T.adatta(T.TESTO, n[i][0], 13, 34), st.grigio); T.scrivi(c, T.FORTE, n[i][1], Vector2(qui, 63), 21, Color.WHITE if n[i][2] == 0 else SPENTO)


# --- sulla mappa

## La strada fino alla casella sotto il puntatore, e un cartellino: quanto costa e cosa resta. p: i punti sullo schermo.
func strada(p: PackedVector2Array, u: UnitaCarte) -> void:
	var su: Control = g.over; var a: Color = v.t.colpi; su.draw_polyline(p, Color(0.02, 0.03, 0.045, 0.6), 10, true)
	for i in p.size() - 1: su.draw_dashed_line(p[i], p[i + 1], a, 5, 13, true, true)
	for i in range(1, p.size()): su.draw_circle(p[i], 9.0 if i == p.size() - 1 else 7.0, Color(0.02, 0.03, 0.045, 0.8), true, -1, true); su.draw_circle(p[i], 7.0 if i == p.size() - 1 else 5.0, a, true, -1, true)
	var vai: int = {dm = 22, inc = 21}.get(v.tema, 17); var s := dopo_la_mossa(u); var come := PassoVista.arrivo(g, g.hover); var fa: bool = come.rumore if not come.is_empty() else u.mosse >= Passo.zitte(u.role); var titolo: String = come.get("titolo", "VAI QUI")
	var righe: Array = [[s[0], v.t.vita if s[1] else SPENTO]] + come.get("righe", [])
	if fa: righe.append(["fa rumore: ti sentono", RUMORE])
	var l := T.largo(v.t.nomi, titolo, vai) + 26 + T.largo(T.FORTE, "1 azione", 17)
	for r: Array in righe: l = maxf(l, T.largo(T.FORTE, r[0], 16))
	l += 24; var h: float = 31.0 + 19 * righe.size(); var q := Rect2(p[-1] + Vector2(-l / 2, 40), Vector2(l, h)); var fondo_mappa := fondo.position.y - (6 if PassoVista.fiatone(u).is_empty() else 54)   # sopra la plancia, o sopra il cartellino del fiato
	if q.end.y > fondo_mappa:   # sotto c'e la plancia: di fianco, dalla parte dove non arriva la strada
		var a_destra := p.size() < 2 or p[-2].x <= p[-1].x; q.position = Vector2(p[-1].x + 24 if a_destra else p[-1].x - 24 - l, minf(p[-1].y - h / 2, fondo_mappa - h))
	q.position.x = clampf(q.position.x, 8, su.size.x - l - 8); cartello = q; su.draw_rect(q, Color(v.t.fondo, 0.94)); su.draw_rect(Rect2(q.position, Vector2(4, h)), come.get("tinta", a) if come.get("andatura", 2) != Andatura.Passo_.NORMALE else a); var x := q.position.x + 14; var y := q.position.y
	T.scrivi(su, v.t.nomi, titolo, Vector2(x, y + 22), vai, come.tinta if come.get("andatura", 2) != Andatura.Passo_.NORMALE else v.t.testo); x += T.largo(v.t.nomi, titolo, vai) + 9; su.draw_rect(Rect2(x, y + 9, 12, 12), a); T.scrivi(su, T.FORTE, "1 azione", Vector2(x + 17, y + 21), 17, v.t.testo)
	for i in righe.size(): T.scrivi(su, T.FORTE, righe[i][0], Vector2(q.position.x + 14, y + 42 + 19 * i), 16, righe[i][1])


## [scritta, e una buona notizia]
func dopo_la_mossa(u: UnitaCarte) -> Array:
	if u.ap < 2: return ["è l'ultima azione", false]
	if not u.has_shot and _carica(u): return ["poi puoi ancora sparare", true]
	return ["poi ti resta 1 azione" if u.ap == 2 else "poi ti restano %d azioni" % (u.ap - 1), true]

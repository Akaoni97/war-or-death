class_name PlanciaHud
## La plancia di armi, azioni e mossa (la scelta di Nicholas del 27/12/2026: a Luca non convincevano). Per adesso solo nel DeathMatch, da soli e in due.
##   In alto quanto resta: azioni, tiro e mossa. In mezzo l'arma in mano coi suoi numeri e le altre. Sotto i tasti, divisi fra quelli che si prendono il tiro e quelli che lo lasciano; se uno e spento dice perche.
##   Sulla mappa la strada fino alla casella, quanto costa e cosa si puo fare dopo.
## Non decide niente: regole, tasti e spiegazioni restano nei partita_*.gd. La usa vestito_hud.gd.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const X := 694.0
const LARGO := 514.0           # fin qui: a destra le carte in mano tengono la loro misura
const ALTO := 212.0
const STATO := 30.0
const ARMI := 82.0
const TASTO := 70.0
const SPENTO := Color("ffb9a8")
const GRIGIO := Color("9fb0bf")
var v: VestitoHud
var g: Node3D
var fondo := Control.new()


func vesti() -> void:
	g = v.g; fondo.mouse_filter = Control.MOUSE_FILTER_STOP; g.ui.add_child(fondo); g.ui.move_child(fondo, v.get_index() + 1); fondo.draw.connect(_fondo)


## Torna dove comincia, dall'alto.
func disponi(giu: float) -> float:
	var y := giu - ALTO; VestitoHud._posa(fondo, Rect2(X, y, LARGO, ALTO)); VestitoHud._posa(g.cambio, Rect2(X, y + STATO, LARGO, ARMI))
	var n := v._comandi.size(); var l := (LARGO - 16 - 12 - 6 * (n - 2)) / n; var x := X + 8
	for b in _in_fila(): VestitoHud._posa(b, Rect2(x, giu - TASTO - 8, l, TASTO)); x += l + (12.0 if b == g.tasti[1] else 6.0)
	return y


## Prima quelli al posto del tiro.
func _in_fila() -> Array[Button]:
	var prima: Array[Button] = [g.tasti[0], g.tasti[1]]
	for b: Button in [g.reagisci] + v._comandi: if b not in prima: prima.append(b)
	return prima


func aggiorna() -> void:
	v._se_cambia(fondo, [stato(), v.accento(), Lingua.codice]); v._se_cambia(g.cambio, [g.selected, _sue(), g._scelto().altra if g._scelto() != null else "", g.cambio.disabled, Lingua.codice])
	g.info.modulate.a = float(g.info.text != "")


func _sue() -> Array: var u: UnitaCarte = g._scelto(); return [] if u == null or g._mu() == null else [g._vedi(u), g._mu().prendibili(u), u.gittata(), u.scambiato]
func _mio() -> bool: var u: UnitaCarte = g._scelto(); return u != null and u.is_alive() and u.team == g.viewer


## Puo ancora sparare, con quello che ha in mano?
func _carica(u: UnitaCarte) -> bool: return u.arma > 0 or g._mu().senza_fine(u) or u.caricatore > 0


## Quello che si legge in alto: {azioni, tiro, si, passo, rumore}. Vuoto se non c'e un operatore scelto.
func stato() -> Dictionary:
	if not _mio() or g._mu() == null: return {}
	var u: UnitaCarte = g._scelto(); var ap := maxi(u.ap, 0); var s := {azioni = ap, tiro = "TIRO PRONTO", si = true, passo = u.passo() + u.scatto, rumore = u.mosse > 0 and Passo.la_prossima(u)}
	if u.guardia: s.tiro = "IN GUARDIA"
	elif u.has_shot: s.tiro = "TIRO USATO"; s.si = false
	elif not _carica(u): s.tiro = "SENZA COLPI"; s.si = false
	elif ap < 1: s.tiro = "NIENTE TIRO"; s.si = false
	return s


## Perche un tasto e spento: [scritta, e una buona notizia]. Vuoto se non c'e niente da dire.
func motivo(b: Button) -> Array:
	if not b.disabled or not _mio() or g._b() == null: return []
	var u: UnitaCarte = g._scelto(); var i: int = g.tasti.find(b); var reazione: bool = b == g.reagisci
	var mossa := "guardia" if i == 0 else ("reazione" if reazione else "")
	if mossa != "" and g._chiusa(mossa): var n := Carriera.mancano(mossa); return ["%d vittorie" % n if n != 1 else "1 vittoria", false]
	if i == 0 and u.guardia or reazione and u.reazione != Reazione.NIENTE or i == 3 and u.attorno: return ["già attiva", true]
	if g.battle.current_team != g.viewer: return []
	if i == 2 and u.sangue < 1: return ["non sanguina", false]
	if i in [0, 1] and u.has_shot: return ["tiro usato", false]
	if u.ap < 1: return ["azioni finite", false]
	if i == 0 and u.reazione != Reazione.NIENTE: return ["è in reazione", false]
	if i in [0, 1] and not _carica(u): return ["senza colpi", false]
	if i == 1:
		if not g.battle.sopprimibili(u).is_empty(): return []
		return ["già fatto" if g.battle.visible_enemies(u.team).any(func(f: UnitaCarte) -> bool: return f.soppresso and not g.battle.tiro_noto(u, f).is_empty()) else "nessuno a tiro", false]
	if reazione: return ["è in guardia" if u.guardia else ("già un altro" if g.battle.living(u.team).any(func(x: UnitaCarte) -> bool: return x.reazione != Reazione.NIENTE) else ""), false]
	return []


# --- disegno

func _fondo() -> void:
	var s := stato(); var a := v.accento(); var r := Rect2(Vector2.ZERO, fondo.size); fondo.draw_rect(r, Color(0.05, 0.074, 0.096, 0.96)); fondo.draw_rect(Rect2(0, 0, r.size.x, STATO), Color(0.015, 0.025, 0.035, 0.9)); fondo.draw_rect(r.grow(-0.5), Color(1, 1, 1, 0.16), false, 1.0)
	if s.is_empty(): T.centro(fondo, v.t.nomi, "SCEGLI UN OPERATORE", Vector2(r.size.x / 2, 23), 20, v.t.testo); return
	var y := 21.0; var ap: int = s.azioni; var l := T.azioni(fondo, Vector2(12, 15), ap, maxi(ap, 2), 13, a)
	T.scrivi(fondo, T.FORTE, "%d AZIONI" % ap if ap != 1 else "1 AZIONE", Vector2(22 + l, y), 18, v.t.testo if ap > 0 else SPENTO)
	T.centro(fondo, T.FORTE, s.tiro, Vector2(r.size.x * 0.47, y), 18, v.t.vita if s.si else SPENTO)
	var m := "MOSSA %d CASELLE" % s.passo if s.passo != 1 else "MOSSA 1 CASELLA"
	if ap < 1: m = "FERMO"
	elif s.rumore: m = "MOSSA %d · FA RUMORE" % s.passo
	T.destra(fondo, T.FORTE, m, Vector2(r.size.x - 12, y), 18, GRIGIO if ap < 1 else (Color("ff9a4d") if s.rumore else v.t.testo))
	var sotto := STATO + ARMI + 16; T.scrivi(fondo, T.TESTO, "AL POSTO DEL TIRO", Vector2(9, sotto), 15, GRIGIO); T.scrivi(fondo, T.TESTO, "IL TIRO TI RESTA", Vector2(g.reagisci.position.x - X + 1, sotto), 15, GRIGIO)


func tasto(b: Button) -> void:
	var d: Dictionary = v._voci[b].call(); var si := not b.disabled; var acceso: bool = si and (b.is_hovered() or d.get("acceso", false)); var r := Rect2(Vector2.ZERO, b.size); var m := motivo(b); var a := 1.0 if si else 0.55
	if acceso: T.pezzo(b, "dm_tasto_su", r)
	else: T.pezzo(b, "dm_tasto1", r, Color.WHITE if si else Color(0.5, 0.5, 0.5, 0.9))
	var c := Color(0.08, 0.07, 0.05) if acceso else Color(v.t.testo, a); var x := r.size.x / 2; var perche: bool = not m.is_empty() and m[0] != ""
	T.icona(b, d.i, Vector2(x, 18 if perche else 25), 22 if perche else 29, c); T.centro(b, v.t.nomi, d.nome, Vector2(x, 46 if perche else 60), T.adatta(v.t.nomi, d.nome, 20, r.size.x - 8), c)
	if perche: T.centro(b, T.FORTE, m[0], Vector2(x, 62), T.adatta(T.FORTE, m[0], 15, r.size.x - 6), v.t.vita if m[1] else SPENTO)
	T.destra(b, T.FORTE, d.k, Vector2(r.size.x - 6, 17), 16, c if acceso else Color(v.accento(), a))
	if si: b.draw_rect(Rect2(7, 7, 10, 10), c if acceso else v.accento())   # costa un'azione


## Dove sta ogni arma dentro la targa: larga quella in mano.
func posto_arma(i: int, quante: int) -> Rect2:
	var s: Vector2 = g.cambio.size; var primo := s.x if quante < 2 else (306.0 if quante < 3 else 274.0)
	if i == 0: return Rect2(0, 0, primo, s.y)
	var l := (s.x - primo) / maxi(1, quante - 1); return Rect2(primo + l * (i - 1), 0, l, s.y)


func armi() -> void:
	var u: UnitaCarte = g._scelto(); var b: Button = g.cambio
	if u == null or g._mu() == null: return
	var ora: Dictionary = g._vedi(u); var sue: Array[Dictionary] = ora.sue; var sopra: int = g._sotto_il_mouse(sue); var puo: Array = g._mu().prendibili(u) if not b.disabled else []; var dopo: String = g._mu().prossima(u) if not b.disabled else ""; var a := v.accento()
	for i in sue.size():
		var q := sue[i]; var r := posto_arma(i, sue.size())
		if i == 0: _in_mano(b, r, u, q, ora, sue.size()); continue
		var viva: bool = q.q in puo; var luce := 1.0 if viva else 0.5; var x := r.position.x + 9; var tre := sue.size() > 2
		if viva and i == sopra: b.draw_rect(r.grow_individual(-1, -1, -1, -1), Color(a, 0.2))
		b.draw_rect(Rect2(r.position.x, 0, 1, r.size.y), Color(1, 1, 1, 0.16)); FotoArma.disegna(b, q.quale, Vector2(x + (23 if tre else 45), 18), Vector2(48 if tre else 90, 28), 0.0, Color(1.2, 1.2, 1.2) * Color(luce, luce, luce))
		if q.q == dopo: T.destra(b, T.FORTE, "N", Vector2(r.end.x - 8, 19), 17, a)
		if viva: T.destra(b, T.FORTE, "gratis", Vector2(r.end.x - (22 if q.q == dopo else 8), 19), 15, v.t.vita)
		var c := Color(v.t.testo, 1.0 if viva else 0.55); var corpo := T.adatta(v.t.nomi, q.voce.nome, 20, r.size.x - (44 if q.corta else 58)); T.scrivi(b, v.t.nomi, q.voce.nome, Vector2(x, 50), corpo, c); var l := T.largo(v.t.nomi, q.voce.nome, corpo)
		if q.corta: ColpiVista.infinito(b, Vector2(x + l + 15, 44), 1.0, Color(v.t.colpi, luce))
		else: T.icona(b, "colpo", Vector2(x + l + 12, 44), 14, Color(v.t.colpi, luce)); T.scrivi(b, T.FORTE, str(ora.colpi), Vector2(x + l + 21, 50), 16, Color(v.t.colpi, luce))
		if tre: T.scrivi(b, T.TESTO, "danno %d · %d%%" % [q.voce.danno, q.voce.mira], Vector2(x, 69), 15, Color(GRIGIO, 1.0 if viva else 0.7))
		else: T.scrivi(b, T.TESTO, "danno %d · mira %d%% · gittata %d" % [q.voce.danno, q.voce.mira, q.voce.gittata], Vector2(x, 69), T.adatta(T.TESTO, "danno %d · mira %d%% · gittata %d" % [q.voce.danno, q.voce.mira, q.voce.gittata], 16, r.size.x - 16), Color(GRIGIO, 1.0 if viva else 0.7))


func _in_mano(b: Button, r: Rect2, u: UnitaCarte, q: Dictionary, ora: Dictionary, quante: int) -> void:
	b.draw_rect(r, Color(v.accento(), 0.12)); b.draw_rect(Rect2(0, 0, 5, r.size.y), v.accento()); var lf := 88.0 if quante > 2 else 112.0
	FotoArma.disegna(b, q.quale, Vector2(14 + lf / 2, r.size.y / 2), Vector2(lf, 56), 0.0, Color(1.3, 1.3, 1.3)); var x := lf + 26; var spazio := r.end.x - x - 8; var voce: Dictionary = u.imbracciata() if ora.speciale > 0 else q.voce
	var corpo := T.adatta(v.t.nomi, q.voce.nome, 25, spazio - (62 if not q.corta and ora.speciale < 1 else 26)); T.scrivi(b, v.t.nomi, q.voce.nome, Vector2(x, 27), corpo, v.t.testo); var dopo := x + T.largo(v.t.nomi, q.voce.nome, corpo) + 8
	if ora.speciale > 0: T.scrivi(b, T.FORTE, "SPECIALE x%d" % ora.speciale, Vector2(dopo, 25), T.adatta(T.FORTE, "SPECIALE x%d" % ora.speciale, 15, r.end.x - dopo - 4), v.t.colpi)
	elif q.corta: ColpiVista.infinito(b, Vector2(dopo + 10, 20), 1.1, v.t.colpi)
	elif ora.colpi < 1: T.icona(b, "colpo", Vector2(dopo + 8, 19), 16, v.t.poca); T.scrivi(b, T.FORTE, "0", Vector2(dopo + 18, 26), 18, v.t.poca)
	else: T.colpi(b, Vector2(dopo, 19), ora.colpi, ora.colpi, 14, v.t.colpi)
	var n := [["DANNO", str(voce.danno)], ["MIRA", "%d%%" % voce.mira], ["GITTATA", str(u.gittata())]]
	for i in 3: var qui: float = x + spazio * [0.0, 0.33, 0.74][i]; T.scrivi(b, T.TESTO, n[i][0], Vector2(qui, 46), 14, GRIGIO); T.scrivi(b, v.t.titoli, n[i][1], Vector2(qui, 73), 28, Color.WHITE)


# --- sulla mappa

## La strada fino alla casella sotto il puntatore, e un cartellino: quanto costa e cosa resta. p: i punti sullo schermo.
func strada(p: PackedVector2Array, u: UnitaCarte) -> void:
	var su: Control = g.over; var a := v.accento(); su.draw_polyline(p, Color(0.02, 0.03, 0.045, 0.6), 10, true)
	for i in p.size() - 1: su.draw_dashed_line(p[i], p[i + 1], a, 5, 13, true, true)
	for i in range(1, p.size()): su.draw_circle(p[i], 9.0 if i == p.size() - 1 else 7.0, Color(0.02, 0.03, 0.045, 0.8), true, -1, true); su.draw_circle(p[i], 7.0 if i == p.size() - 1 else 5.0, a, true, -1, true)
	var s := dopo_la_mossa(u); var fa: bool = u.mosse >= Passo.zitte(u.role); var l := maxf(T.largo(v.t.nomi, "VAI QUI", 22) + 26 + T.largo(T.FORTE, "1 azione", 17), maxf(T.largo(T.FORTE, s[0], 16), T.largo(T.FORTE, "fa rumore: ti sentono", 16) if fa else 0.0)) + 24
	var h := 70.0 if fa else 50.0; var q := Rect2(p[-1] + Vector2(-l / 2, 40), Vector2(l, h)); var fondo_mappa := fondo.position.y - 6
	if q.end.y > fondo_mappa:   # sotto c'e la plancia: di fianco, dalla parte dove non arriva la strada
		var a_destra := p.size() < 2 or p[-2].x <= p[-1].x; q.position = Vector2(p[-1].x + 24 if a_destra else p[-1].x - 24 - l, minf(p[-1].y - h / 2, fondo_mappa - h))
	q.position.x = clampf(q.position.x, 8, su.size.x - l - 8); su.draw_rect(q, Color(0.035, 0.055, 0.075, 0.93)); su.draw_rect(Rect2(q.position, Vector2(4, h)), a); var x := q.position.x + 14; var y := q.position.y
	T.scrivi(su, v.t.nomi, "VAI QUI", Vector2(x, y + 23), 22, v.t.testo); x += T.largo(v.t.nomi, "VAI QUI", 22) + 9; su.draw_rect(Rect2(x, y + 9, 12, 12), a); T.scrivi(su, T.FORTE, "1 azione", Vector2(x + 17, y + 21), 17, v.t.testo)
	T.scrivi(su, T.FORTE, s[0], Vector2(q.position.x + 14, y + 42), 16, v.t.vita if s[1] else SPENTO)
	if fa: T.scrivi(su, T.FORTE, "fa rumore: ti sentono", Vector2(q.position.x + 14, y + 61), 16, Color("ff9a4d"))


## [scritta, e una buona notizia]
func dopo_la_mossa(u: UnitaCarte) -> Array:
	if u.ap < 2: return ["è l'ultima azione", false]
	if not u.has_shot and _carica(u): return ["poi puoi ancora sparare", true]
	return ["poi ti resta 1 azione" if u.ap == 2 else "poi ti restano %d azioni" % (u.ap - 1), true]

class_name SchermataProgressi
extends LastraHud
## PROGRESSI: il livello con la barra, le partite e le uccisioni, modalita per modalita, e la scala di cio che si apre. Si apre dalla targa del livello nel menu.
## Una modalita nuova si aggiunge da se (Carriera.MODALITA), e cosi una cosa da sbloccare (Carriera.SCALA): oltre venti la scala scorre con la rotella.

const COLONNE := 4
const RIGHE := 5
const CELLA := Vector2(152, 52)
const SCALA := Vector2(558, 456)       # angolo in alto a sinistra della scala
var _dati := {}
var _primo := 0                        # prima riga della scala in vista
var _btn: Button


func _ready() -> void:
	super(); veste("coop"); _btn = tasto(Rect2(44, 734, 300, 58), {nome = "CHIUDI"}, chiudi)


func apri() -> void:
	var b := Carriera.barra(Carriera.xp()); var no := Carriera._mancanti(); var modi := {}; for m: String in Carriera.MODALITA: modi[m] = Carriera.conti(m)
	_dati = {barra = b, chiuse = no, tutti = Carriera.conti(), modi = modi, prossima = Carriera.prossima(), libero = Carriera.tutto_aperto()}
	_primo = clampi((b.livello - 1) / COLONNE - 2, 0, _ultima()); visible = true; foglio.queue_redraw(); _btn.grab_focus()
func chiudi() -> void: visible = false


func _ultima() -> int: return maxi(0, ceili(Carriera.SCALA.size() / float(COLONNE)) - RIGHE)


func _input(ev: InputEvent) -> void:
	if not visible: return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); chiudi()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _primo = clampi(_primo + (1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, _ultima()); foglio.queue_redraw()


func _scrivi() -> void:
	if _dati.is_empty(): return
	var b: Dictionary = _dati.barra; var p: Dictionary = _dati.prossima
	titolo("LIVELLO %d" % b.livello, "al livello %d si apre %s" % [p.livello, Carriera.cosa(p.nome)] if not p.is_empty() else ("tutto aperto da Sviluppatori" if _dati.libero else "hai aperto tutto"), 900.0)
	T.destra(foglio, T.FORTE, "%d / %d XP" % [b.fatti, b.servono], Vector2(1194, 236), 28, t.testo); BarraXp.disegna(foglio, Rect2(46, 254, 1148, 30), b, t.accento)
	var n: Dictionary = _dati.tutti; var fatte: int = n.giocate
	for i in 5:
		var q: Array = [["PARTITE", str(fatte)], ["VINTE", str(n.vinte)], ["PERSE", str(n.perse)], ["VITTORIE", "%d%%" % roundi(100.0 * n.vinte / fatte) if fatte > 0 else "0%"], ["UCCISIONI", str(n.uccisioni)]][i]; var r := Rect2(46 + i * 232, 304, 220, 100); _riquadro(r)
		T.centro(foglio, t.titoli, q[1], r.position + Vector2(110, 62), T.adatta(t.titoli, q[1], 66, 200), [t.testo, t.vita, t.poca, t.testo, t.accento][i]); T.centro(foglio, T.FORTE, q[0], r.position + Vector2(110, 90), 21, Color(t.testo, 0.75))
	_modalita(); _scala()


func _riquadro(r: Rect2) -> void: foglio.draw_rect(r, Color(0, 0, 0, 0.44)); foglio.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), t.accento); foglio.draw_rect(r, Color(1, 1, 1, 0.09), false, 1.0)


func _modalita() -> void:
	T.scrivi(foglio, T.FORTE, "MODALITÀ", Vector2(46, 442), 20, t.accento); var x := [330, 400, 470, 540]
	for i in 4: T.destra(foglio, T.FORTE, ["FATTE", "VINTE", "PERSE", "UCCISI"][i], Vector2(x[i], 442), 18, Color(t.testo, 0.7))
	var passo := minf(45.0, 270.0 / Carriera.MODALITA.size()); var y := 456.0
	for m: String in Carriera.MODALITA:
		var d: Dictionary = _dati.modi[m]; var c := Color(t.testo, 1.0 if d.giocate > 0 else 0.42); foglio.draw_rect(Rect2(46, y, 500, passo - 5), Color(0, 0, 0, 0.40)); var su := y + passo * 0.5 + 5
		T.scrivi(foglio, T.FORTE, Carriera.MODALITA[m], Vector2(58, su), T.adatta(T.FORTE, Carriera.MODALITA[m], 24, 206), c)
		for i in 4: T.destra(foglio, T.FORTE, str(d[["giocate", "vinte", "perse", "uccisioni"][i]]), Vector2(x[i], su), 24, c)
		y += passo


func _scala() -> void:
	T.scrivi(foglio, T.FORTE, "COSA SI APRE", Vector2(SCALA.x, 442), 20, t.accento)
	var fatte: int = Carriera.SCALA.size() - _dati.chiuse.size(); T.destra(foglio, T.FORTE, "%d di %d" % [fatte, Carriera.SCALA.size()], Vector2(1194, 442), 20, Color(t.testo, 0.8))
	for i in range(_primo * COLONNE, mini(Carriera.SCALA.size() + 1, (_primo + RIGHE) * COLONNE)):
		var r := Rect2(SCALA + Vector2(i % COLONNE, i / COLONNE - _primo) * (CELLA + Vector2(9.3, 3)), CELLA); foglio.draw_rect(r, Color(0, 0, 0, 0.44))
		if i == Carriera.SCALA.size(): T.centro(foglio, T.FORTE, "ALTRO IN ARRIVO", r.get_center() + Vector2(0, 7), 19, Color(t.testo, 0.45)); foglio.draw_rect(r, Color(1, 1, 1, 0.09), false, 1.0); continue
		var n := Carriera.SCALA[i]; var chiusa: bool = _dati.chiuse.has(n); var prossima: bool = _dati.prossima.get("nome", "") == n; var c: Color = Color(t.testo, 0.5) if chiusa else t.testo
		if Carriera.e_arma(n): foglio.draw_texture_rect(SceltaArma.immagine(n), Rect2(r.position + Vector2(38, -1), Vector2(112, 39)), false, Color(0.55, 0.6, 0.7, 0.35) if chiusa else Color.WHITE)
		else: T.icona(foglio, {guardia = "guardia", soppressione = "sopprimi", reazione = "reazione"}.get(n, "scoppio"), r.position + Vector2(94, 18), 28, c)
		T.centro(foglio, T.FORTE, Carriera.cosa(n), r.position + Vector2(94, 47), T.adatta(T.FORTE, Carriera.cosa(n), 17, 108), c)
		foglio.draw_rect(Rect2(r.position, Vector2(34, r.size.y)), Color(t.accento, 0.10 if chiusa else 0.9)); T.centro(foglio, t.titoli, str(i + 2), r.position + Vector2(17, 27 if chiusa else 36), 30, Color(t.testo, 0.7) if chiusa else INCHIOSTRO)
		if chiusa: Stile.lucchetto(foglio, r.position + Vector2(17, 41), 0.8, Color(t.testo, 0.6))
		foglio.draw_rect(r, t.accento if prossima else Color(1, 1, 1, 0.09), false, 2.0 if prossima else 1.0)

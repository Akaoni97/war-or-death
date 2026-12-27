extends "res://partita/partita_coppia.gd"
## IL GIOCO, con il punto di stabilizzazione del Medico tattico (T): in ogni modalita. Regole: carte/battaglia_soccorso.gd, numeri: carte/soccorso.gd.
## Modello, kit aperto e animazioni li fa Nicholas: per ora si inginocchia con la posa di tutti, e il punto si vede dal contorno a terra.

const CURA := Color(0.42, 0.95, 0.62)
const ATTESA_KIT := Color(0.95, 0.80, 0.40)
var soccorso_btn := Button.new()


func _so() -> BattagliaSoccorso: return battle as BattagliaSoccorso
func _online_hash() -> int: return super() if _so() == null or _so().soccorsi.is_empty() else [super(), _so().soccorsi].hash()


# --- comandi

## Il soldato scelto e il Medico tattico di chi gioca: il tasto T e suo.
func _suo_soccorso() -> bool: return _so() != null and _scelto() != null and _scelto().team == viewer and _scelto().is_alive() and Soccorso.suo(_scelto())
func _puo_soccorso() -> bool: return _suo_soccorso() and _my_turn() and (_so().puo_soccorrere(_scelto()) or _so().puo_rialzarsi(_scelto()))


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible and ev.keycode == KEY_T and _suo_soccorso(): _premi_soccorso(); return
	super(ev)


func _premi_soccorso() -> void:
	if not _puo_soccorso(): return
	_annulla(); in_uso = -1; sopprime = false; _scelta_aperta = false; _ag().ui_click()
	await _act({type = "rialza" if _so().in_soccorso(_scelto()) else "inginocchia", unit = selected})


## Chi tiene aperto il kit non ha mosse in sospeso: resta li apposta.
func _mosse_rimaste() -> int:
	var n := super()
	if _so() == null or battle.current_team != viewer or _a_ruota(): return n
	for id in _so().soccorsi: var u := battle.get_unit(id); if u.team == viewer and u.is_alive(): n -= maxi(u.ap, 0)
	return maxi(n, 0)


# --- cosa si vede

func _in_posa() -> void:
	if _so() == null or pieces.size() < battle.units.size(): return
	for u in battle.units:
		var p := pieces[u.id]; var giu := _so().in_soccorso(u)
		if p.in_ginocchio == giu: continue
		p.in_ginocchio = giu
		if u.is_alive(): p.rest(map.board)


func _online_sincronizza_pedine() -> void: _in_posa(); super()


func _nuovo(e: Dictionary, seen: bool) -> void:
	if e.type not in ["inginocchia", "rialza", "interrotto", "stabilizza"]: await super(e, seen); return
	var g := game; var p := pieces[e.unit]; var mio: bool = Battle.lato(e.unit) == viewer; seen = seen and p.visible
	match e.type:
		"inginocchia":
			p.in_ginocchio = true
			if not seen: p.rest(map.board); return
			rig.look(p.position); p.soccorre(); _ag().suona("equipaggiamento", p.position, rig.goal); await _aspetta(1.0)
			if g != game: return
			p.rest(map.board); _pop(p.position, "KIT APERTO", CURA)
			if mio: _avvisa("Punto di stabilizzazione aperto: " + ("è arrivato col fiatone, comincia a curare fra 2 turni" if e.ritardo > 0 else "chi gli sta attaccato riprende %d vita dal prossimo turno" % Soccorso.VITA))
		"rialza":
			p.in_ginocchio = false; p.rest(map.board)
			if seen: _ag().suona("equipaggiamento", p.position, rig.goal, -3.0); _pop(p.position, "IN PIEDI", CURA); await _aspetta(0.35)
		"interrotto":
			p.in_ginocchio = false; if p.hp > 0: p.rest(map.board)
			if seen: _pop(p.position + Vector3(0, 0.3, 0), "CURA INTERROTTA", ROSSO); _ag().suona("equipaggiamento", p.position, rig.goal, -3.0); await _aspetta(0.45)
			if mio: _avvisa("%s: cura interrotta, deve riaprire il kit" % NAMES[battle.get_unit(e.unit).role])
		"stabilizza":
			for id: int in e.chi: pieces[id].hp += e.quanto
			if e.chi.is_empty():
				if seen and mio: _pop(p.position, "PREPARA IL KIT", ATTESA_KIT); await _aspetta(0.35)
				return
			if seen: rig.look(p.position); p.soccorre(); _ag().suona("cura", p.position, rig.goal, -4.0)
			for id: int in e.chi: if pieces[id].visible: effetti.aura(pieces[id].position, VERDE); _pop(pieces[id].position, "+%d VITA" % e.quanto, CURA)
			await _aspetta(0.6)


func _effetti(u: UnitaCarte, prima := "") -> String:
	var t := super(u, prima)
	if _so() == null or not _so().in_soccorso(u): return t
	var s := "KIT PRONTO FRA %d" % _so().ritardo_di(u) if _so().ritardo_di(u) > 0 else "KIT APERTO"
	return t + "  " + s if t != "" else prima + s


func _scheda(x: Unit) -> Dictionary:
	var d := super(x)
	if _so() != null and _so().in_soccorso(x): d.nota = "KIT APERTO" if _so().ritardo_di(x) < 1 else "KIT FRA %d" % _so().ritardo_di(x); d.nota_colore = CURA if _so().ritardo_di(x) < 1 else ATTESA_KIT
	return d


## Il contorno delle caselle che cura: di chi l'ha aperto, e di quello che si aprirebbe col mouse sul tasto.
func _draw_over() -> void:
	if _so() != null and not cover.visible and not decisivo.attivo:
		for id in _so().soccorsi:
			var u := battle.get_unit(id)
			if u.is_alive() and pieces[id].visible: _contorno(u, (CURA if u.team == viewer else ROSSO) if _so().ritardo_di(u) < 1 else ATTESA_KIT, 0.16)
		if soccorso_btn.visible and soccorso_btn.is_hovered() and not _so().in_soccorso(_scelto()): _contorno(_scelto(), CURA, 0.08)
	super()


func _contorno(u: Unit, c: Color, pieno: float) -> void:
	var dentro := _so().punto(u.cell); dentro.append(u.cell)
	for q in dentro:
		var y := Mappa.at(q) + Vector3(0, 0.05, 0); var a: Array[Vector2] = []
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p := y + Vector3(k.x, 0, k.y) * 0.5
			if rig.cam.is_position_behind(p): return
			a.append(rig.cam.unproject_position(p))
		over.draw_colored_polygon(PackedVector2Array(a), Color(c, pieno))
		for i in 4: if q + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][i] not in dentro: over.draw_line(a[i], a[(i + 1) % 4], Color(c, 0.9), 2.5, true)


# --- interfaccia

func _build_ui() -> void:
	super(); _bottone(soccorso_btn, _posto_tasto(5), _premi_soccorso, _disegna_soccorso, _spiega_soccorso); soccorso_btn.visible = false
	ui.move_child(cover, -1)


func _nome_soccorso() -> String: return "RIALZATI" if _so() != null and _so().in_soccorso(_scelto()) else "APRI IL KIT"
func _disegna_soccorso() -> void: _targa(soccorso_btn, _nome_soccorso(), "T", CURA, false)


func _spiega_soccorso() -> void:
	_ag().ui_hover(); info.visible = true; over.queue_redraw()
	if _so().in_soccorso(_scelto()): info.text = "RIALZATI: 1 azione. Chiude il kit e torna a combattere"; return
	var chi := _so().da_curare(_scelto()).size()
	info.text = "APRI IL KIT: 1 azione. Resta in ginocchio e non fa altro: a ogni vostro turno +%d vita a chi gli sta attaccato (adesso %d). Fa rumore; scoppi, spinte e prese lo interrompono" % [Soccorso.VITA, chi]
	if Soccorso.trafelato(_scelto()): info.text += ". Ha il fiatone: comincia un turno dopo"


func _refresh() -> void:
	super()
	if _so() == null: return
	if not busy: _in_posa()
	soccorso_btn.visible = _suo_soccorso() and not cover.visible; soccorso_btn.disabled = not _puo_soccorso(); soccorso_btn.queue_redraw()
	if _suo_soccorso() and _my_turn() and _so().in_soccorso(_scelto()):
		var r := _so().ritardo_di(_scelto()); info.visible = true
		info.text = "IN GINOCCHIO COL KIT APERTO: %s. T per rialzarsi (1 azione)" % ("comincia a curare fra %d turni" % (r + 1) if r > 0 else "cura chi gli sta attaccato a ogni vostro turno")

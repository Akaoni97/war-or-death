extends "res://partita/partita_quadri.gd"
## IL GIOCO, con la coltellata: dopo lo sparo si clicca di nuovo il nemico attaccato, oppure tasto COLTELLO (K) in ogni momento. Regole: carte/coltello.gd.

const LAMA := Color(1, 0.42, 0.30)
var taglio := Button.new()     # c'e solo quando serve


## Chi prenderebbe il tasto: prima chi e girato, poi chi ha meno vita.
func _a_tiro_di_lama() -> UnitaCarte:
	if _b() == null or not _my_turn() or _scelto() == null or _scelto().team != viewer: return null
	var u := _scelto(); var meglio: UnitaCarte = null
	for x: UnitaCarte in _b().accoltellabili(u):
		if x.cell == hover: return x
		if meglio == null or Coltello.danno(u, x) * 100 - x.hp > Coltello.danno(u, meglio) * 100 - meglio.hp: meglio = x
	return meglio


func _colpisci(x: UnitaCarte) -> void:
	if x == null: return
	_annulla(); in_uso = -1; sopprime = false
	await _act({type = "knife", unit = selected, target = x.id})


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible and ev.keycode == KEY_K: _colpisci(_a_tiro_di_lama()); return
	super(ev)


## Finche puo sparare il click spara. Dopo, sullo stesso nemico, accoltella.
func _azione(c: Vector2i) -> Dictionary:
	var f := _foe(c) as UnitaCarte
	if f != null and _b() != null and _my_turn() and selected >= 0 and battle.preview_shot(_scelto(), f).is_empty() and f in _b().accoltellabili(_scelto()): return {type = "knife", unit = selected, target = f.id}
	return super(c)


func _nuovo(e: Dictionary, seen: bool) -> void:
	if e.type != "knife": await super(e, seen); return
	var a := pieces[e.unit]; var x := pieces[e.target]; var g := game; var d := x.cell - a.cell; var dir := (x.position - a.position).normalized(); var su := x.visible
	a.face(d); rig.look((a.position + x.position) / 2 if a.visible else x.position); a.accoltella(); _autore = e.unit; await _aspetta(Pedina.AFFONDO - 0.12); _ag().armi.coltello(x.position, rig.goal); await _aspetta(0.12)
	if g != game: return
	if su: _colpito_da(e.target, "leggera", dir, e.damage)
	_ag().suona("impatto_operatore", x.position, rig.goal, -4.0)
	if su and e.damage > 0: sangue.colpo(x.position + Vector3(0, 0.85, 0), dir if a.visible else Vector3.ZERO, "leggera", 1.0, e.damage / 3.0, true, _chi_vede(e.target)); sangue.ferite[e.target] = 1.0
	if x.hp > 0 and x.hp <= e.damage: _muore_ora(e.target)
	x.hp -= e.damage; scudi[e.target] -= e.absorbed; _lamenta(e.target, e.damage); _parato = e.absorbed; _pop(x.position, "-%d" % e.damage, ROSSO); _parato = 0; rig.scossa(0.2)
	if e.spalle: _pop(x.position + Vector3(0, 0.4, 0), "DI SORPRESA", GIALLO)
	await _aspetta(0.6)
	if g == game: a.rest(map.board); a.face(d)


# --- interfaccia

func _build_ui() -> void:
	super()
	taglio.focus_mode = Control.FOCUS_NONE; taglio.visible = false; taglio.pressed.connect(func() -> void: _colpisci(_a_tiro_di_lama())); taglio.draw.connect(_disegna_taglio); taglio.mouse_entered.connect(_spiega_taglio); taglio.mouse_exited.connect(_refresh)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]: taglio.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	var r := _posto_tasto(3); r.position.y -= 62; _place(taglio, 1, 1, r); ui.move_child(cover, -1)


func _disegna_taglio() -> void:
	Stile.fascia(taglio, Rect2(Vector2.ZERO, taglio.size), LAMA, 12.0, Stile.FONDO.lerp(Color(LAMA, 1), 0.3 if taglio.is_hovered() else 0.1))
	Stile.centro(taglio, Stile.TITOLI, "COLTELLO", Vector2(taglio.size.x / 2, 28), 16, Stile.CHIARO); Stile.centro(taglio, Stile.PIANO, "K", Vector2(taglio.size.x / 2, 45), 12, LAMA, 3)


func _dice(x: UnitaCarte) -> String: return "COLTELLATA A %s: danno %d%s, non sbaglia, %d azione" % [NAMES[x.role].to_upper(), Coltello.DANNO + (Coltello.SORPRESA if Coltello.di_sorpresa(_scelto(), x) else 0), ", DI SORPRESA" if Coltello.di_sorpresa(_scelto(), x) else "", Coltello.COSTO]


func _spiega_taglio() -> void:
	var x := _a_tiro_di_lama()
	if x != null: _ag().ui_hover(); info.visible = true; info.text = _dice(x)


func _refresh() -> void:
	super()
	var x := _a_tiro_di_lama(); taglio.visible = x != null and not cover.visible; taglio.queue_redraw()
	if x == null or in_uso >= 0 or sopprime or fase != Fase.NIENTE or x.cell != hover: return
	if battle.preview_shot(_scelto(), x).is_empty(): info.visible = true; info.text = _dice(x)
	else: info.text += "   oppure COLTELLO (K): %d" % (Coltello.DANNO + (Coltello.SORPRESA if Coltello.di_sorpresa(_scelto(), x) else 0))

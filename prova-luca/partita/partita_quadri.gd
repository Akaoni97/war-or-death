extends "res://partita/partita_telecamera.gd"
## IL GIOCO, con i quadri elettrici: accanto a uno compare il tasto LUCI. Regole: carte/quadri.gd. Modello: effetti/quadri_vista.gd.

const ELETTRICO := Color(1, 0.82, 0.25)
var luci := Button.new()       # c'e solo quando serve


func _quadro_qui() -> int:
	if _b() == null or not _my_turn() or _scelto() == null or _scelto().team != viewer: return -1
	var q := _b().quadri_vicini(_scelto()); return -1 if q.is_empty() else q[0]


func _accese(i: int) -> bool: return not (map.board as TavolaCarte).spenti.has(i)


func _usa_quadro() -> void:
	var i := _quadro_qui()
	if i < 0: return
	_annulla(); in_uso = -1; sopprime = false; _ag().ui_click()
	await _act({type = "quadro", unit = selected, to = map.board.quadri[i].cella})


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible and ev.keycode == KEY_L: _usa_quadro(); return
	super(ev)


func _gesto(a: Dictionary) -> void:
	super(a)
	if a.type != "quadro": return
	var p := pieces[a.unit]; var q: Dictionary = map.board.quadri.filter(func(x: Dictionary) -> bool: return x.cella == a.to)[0]
	var verso: Vector2i = a.to + q.su - p.cell
	if verso != Vector2i.ZERO: p.face(verso)
	p.fruga()


func _nuovo(e: Dictionary, seen: bool) -> void:
	if e.type != "quadro": await super(e, seen); return
	var d := Mappa.at(e.to); var nome: String = map.board.quadri[e.quale].nome
	rig.look(d); _ag().suona("equipaggiamento", d, rig.goal); _fog(); _terreno()
	_pop(d, "LUCE" if e.acceso else "BLACKOUT", ELETTRICO); _avvisa("%s: %s" % [nome.to_upper(), "luci riaccese" if e.acceso else "luci spente"]); await _aspetta(0.9)


# --- interfaccia

func _build_ui() -> void:
	super()
	luci.focus_mode = Control.FOCUS_NONE; luci.visible = false; luci.pressed.connect(_usa_quadro); luci.draw.connect(_disegna_luci); luci.mouse_entered.connect(_spiega_luci); luci.mouse_exited.connect(_refresh)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]: luci.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	var r := _posto_tasto(4); r.position.y -= 62; _place(luci, 1, 1, r); ui.move_child(cover, -1)


func _disegna_luci() -> void:
	var i := _quadro_qui()
	if i < 0: return
	Stile.fascia(luci, Rect2(Vector2.ZERO, luci.size), ELETTRICO, 12.0, Stile.FONDO.lerp(Color(ELETTRICO, 1), 0.3 if luci.is_hovered() else 0.1))
	Stile.centro(luci, Stile.TITOLI, "SPEGNI" if _accese(i) else "ACCENDI", Vector2(luci.size.x / 2, 28), 17, Stile.CHIARO); Stile.centro(luci, Stile.PIANO, "L", Vector2(luci.size.x / 2, 45), 12, ELETTRICO, 3)


func _spiega_luci() -> void:
	var i := _quadro_qui()
	if i < 0: return
	_ag().ui_hover(); info.visible = true; info.text = "QUADRO %s: %d azione. %s" % [map.board.quadri[i].nome.to_upper(), Quadri.COSTO, "Al buio ci si vede solo entro %d caselle, per tutti" % Quadri.VISTA_BUIO if _accese(i) else "Riaccende le luci"]


func _refresh() -> void:
	super()
	luci.visible = _quadro_qui() >= 0 and not cover.visible; luci.queue_redraw()
	if _b() == null or not _my_turn() or in_uso >= 0 or fase != Fase.NIENTE or sopprime or _foe(hover) != null: return
	for i in map.board.quadri.size(): if map.board.quadri[i].cella == hover: info.visible = true; info.text = "Quadro elettrico, %s: luci %s. Vai accanto per %s" % [map.board.quadri[i].nome, "accese" if _accese(i) else "spente", "spegnerle" if _accese(i) else "riaccenderle"]


func _draw_over() -> void:
	super()
	if _b() == null or cover.visible or decisivo.attivo or scudi.size() < pieces.size(): return
	for i in map.board.quadri.size():
		var q: Dictionary = map.board.quadri[i]; var p := Mappa.at(q.cella) + Vector3(q.su.x * 0.37, 0.95, q.su.y * 0.37)
		if rig.cam.is_position_behind(p): continue
		var dove := rig.cam.unproject_position(p)
		if vestito != null and reach.has(hover) and vestito.plancia.cartello.grow(26).has_point(dove): continue   # non sopra al cartellino della mossa
		_scritta("QUADRO", dove, ELETTRICO if _accese(i) else ROSSO, 12)

extends "res://partita/partita_tattica.gd"
## IL GIOCO, con la vista in avanti: nebbia a cono, GUARDATI ATTORNO, e da che parte guarda ogni soldato.
## Regole: carte/vista.gd e carte/battaglia_tattica.gd.

const CELESTE := Color(0.45, 0.9, 1)
const GUARDATI := 3          # posto del pulsante tra i tasti


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible and ev.keycode == KEY_V: _tasto(GUARDATI); return
	super(ev)


func _puo_tasto(i: int) -> bool:
	if i != GUARDATI: return super(i)
	return _b() != null and _my_turn() and _scelto() != null and _scelto().team == viewer and _b().puo_guardarsi(_scelto())


func _tasto(i: int) -> void:
	if i != GUARDATI: await super(i); return
	if not _puo_tasto(i): return
	in_uso = -1; sopprime = false; _ag().ui_click(); await _act({type = "look", unit = selected})


func _build_ui() -> void:
	super()
	if not Vista.ATTIVA: return
	var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(_tasto.bind(GUARDATI)); b.draw.connect(_disegna_tasto.bind(GUARDATI)); b.mouse_entered.connect(_spiega_tasto.bind(GUARDATI)); b.mouse_exited.connect(_refresh)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	_place(b, 1, 1, _posto_tasto(4)); tasti.append(b); ui.move_child(cover, -1)


func _disegna_tasto(i: int) -> void:
	if i != GUARDATI: super(i); return
	var b := tasti[i]; var si := not b.disabled
	Stile.fascia(b, Rect2(Vector2.ZERO, b.size), CELESTE if si else Color(0.3, 0.32, 0.35), 12.0, Stile.FONDO.lerp(Color(CELESTE, 1), 0.28 if b.is_hovered() else 0.08) if si else Stile.FONDO); var tinta := Stile.CHIARO if si else Color(0.5, 0.52, 0.55)
	Stile.centro(b, Stile.TITOLI, "GUARDATI", Vector2(b.size.x / 2, 28), 17, tinta); Stile.centro(b, Stile.PIANO, "V", Vector2(b.size.x / 2, 45), 12, Color(CELESTE, 0.95) if si else tinta, 3)


func _spiega_tasto(i: int) -> void:
	if i != GUARDATI: super(i); return
	_ag().ui_hover(); info.visible = true
	info.text = "GUARDATI ATTORNO: %s. I soldati vedono solo davanti: così vede in ogni direzione finché resta lì" % ("gratis" if Vista.GUARDA_COSTO == 0 else "1 azione")


# --- nebbia e versi

func _fog(instant := false) -> void:
	var chi: Array[Vector2i] = []; var versi: Array[Vector2i] = []
	for p in pieces:
		if Battle.lato(p.unit_id) != viewer or p.hp <= 0: continue
		var u := battle.get_unit(p.unit_id) as UnitaCarte
		chi.append(p.cell); versi.append(Vector2i.ZERO if u == null or u.attorno or u.verso == Vector2i.ZERO else p.verso)
	map.set_seen(chi, instant, versi, _altri_occhi())


## Per chi aggiunge altri punti che vedono (partita_telecamera.gd).
func _altri_occhi() -> Array[Callable]: return []


## Finita l'azione, i pezzi guardano dove dicono le regole.
func _versi() -> void:
	for p in pieces:
		var u := battle.get_unit(p.unit_id) as UnitaCarte
		if u != null and u.is_alive() and u.verso != Vector2i.ZERO and p.verso != u.verso: p.face(u.verso)


func _show_side(instant: bool) -> void:
	if _b() != null: _versi()
	super(instant)


func _play(events: Array[Dictionary]) -> void:
	var g := game
	if not events.is_empty() and events[0].type == "look": await _si_guarda(events[0])
	if g != game: return
	await super(events)
	if g == game: _versi(); _fog(); _terreno()


func _si_guarda(e: Dictionary) -> void:
	var p := pieces[e.unit]
	if viewer not in e.seen_by: return
	var g := game; var prima := p.verso; _pop(p.position, "SI GUARDA ATTORNO", CELESTE); _fog()
	for giro in [Vector2i(prima.y, -prima.x), Vector2i(-prima.y, prima.x), prima]:
		p.face(giro); await _aspetta(0.2)
		if g != game: return


## Un ventaglio a terra davanti ai soldati: il proprio scelto e quello sotto il mouse, piu grande; gli altri in vista, piccolo.
func _draw_over() -> void:
	if Vista.ATTIVA and _b() != null and not cover.visible and not decisivo.attivo:
		for p in pieces:
			if not p.visible or p.hp <= 0 or p.posa == "morto" or p.verso == Vector2i.ZERO: continue
			var grande := p.unit_id == selected or p.cell == hover
			_ventaglio(p, 2.6 if grande else 0.85, 0.2 if grande else 0.34)
	super()


func _ventaglio(p: Pedina, raggio: float, forza: float) -> void:
	var a := atan2(p.verso.y, p.verso.x); var c: Color = Stile.SQUADRA[Battle.lato(p.unit_id)]; var da := p.position + Vector3(0, 0.04, 0); var u := battle.get_unit(p.unit_id) as UnitaCarte
	var mezzo := PI if u.attorno else deg_to_rad(Vista.GRADI / 2.0); var arco := PackedVector2Array(); var interno := PackedVector2Array()
	for i in 17:
		var g := a + lerpf(-mezzo, mezzo, i / 16.0); var v := Vector3(cos(g), 0, sin(g))
		if rig.cam.is_position_behind(da + v * raggio): return
		arco.append(rig.cam.unproject_position(da + v * raggio)); interno.append(rig.cam.unproject_position(da + v * minf(0.5, raggio * 0.6)))
	for i in 16: over.draw_colored_polygon(PackedVector2Array([interno[i], arco[i], arco[i + 1], interno[i + 1]]), Color(c, forza))
	over.draw_polyline(arco, Color(c, 0.75), 1.5, true)

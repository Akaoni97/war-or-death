extends Node3D

## Autoload audio via nodo: i test caricano questo script prima degli autoload.
func _ag() -> Node: return get_node_or_null("/root/AudioGioco")
## PROTOTIPO GIOCABILE. Le regole sono quelle della repo (battle.gd, board.gd, unit.gd): qui ci sono solo comandi e scena.
const NAMES := {Unit.Role.ASSAULT: "Assalto", Unit.Role.MEDIC: "Medico", Unit.Role.HEAVY: "Pesante", Unit.Role.SNIPER: "Cecchino", Unit.Role.ENGINEER: "Genio"}
const START := [[Vector2i(1, 9), Vector2i(3, 7), Vector2i(3, 10), Vector2i(3, 8), Vector2i(1, 7)], [Vector2i(21, 9), Vector2i(20, 5), Vector2i(21, 11), Vector2i(20, 8), Vector2i(21, 6)]]
const TEAM := ["BLU", "ROSSO"]
var map := Mappa.new()
var rig := CameraTavolo.new()
var effetti := Effetti.new()
var battle: Battle
var pieces: Array[Pedina] = []
var cpu: Cpu
var viewer := 0
var selected := -1
var hover := Vector2i(-1, -1)
var busy := true
var game := 0
var reach: Dictionary[Vector2i, Vector2i] = {}
var ui := CanvasLayer.new()
var over := Control.new()
var cards: Array[Panel] = []
var title := Label.new()
var info := Label.new()
var fps := Label.new()
var end_btn := Button.new()
var cover := ColorRect.new()
var cover_box := VBoxContainer.new()
var select_ring := MeshInstance3D.new()
var impostazioni := Impostazioni.new()

static func make_battle(board: Board, sd: int) -> Battle:
	var us: Array[Unit] = []
	for t in 2: for i in 5: us.append(Unit.new(t * 5 + i, t, Battle.SQUAD[i], START[t][i]))
	return Battle.new(board, us, sd)

static func make_cpu(t: int) -> Cpu:
	var p: Array[Vector2i] = [Vector2i(12, 7), Vector2i(8, 8), Vector2i(3, 11)]; if t == 0: p = [Vector2i(8, 8), Vector2i(17, 8), Vector2i(20, 8)]
	return Cpu.new(t, p)

func _ready() -> void:
	map.build_rules(); add_child(map); map.build_view(); add_child(rig); add_child(effetti); add_child(ui); _build_ui(); ui.add_child(impostazioni)
	var t := TorusMesh.new(); t.inner_radius = 0.45; t.outer_radius = 0.49; t.rings = 40; t.ring_segments = 6; select_ring.mesh = t; select_ring.scale.y = 0.4; select_ring.material_override = Pedina.glow(Color.WHITE, 1.4); select_ring.visible = false; add_child(select_ring)
	var musica := get_node_or_null("/root/Musica")
	if musica != null and musica.pending >= 0:
		var vs_cpu: bool = musica.pending == 1; musica.pending = -1; start(vs_cpu)
	else:
		_menu("WAR OR DEATH", "Prova Luca: elimina la squadra avversaria.\nDopo 15 round vince chi ha piu vita.")

func start(vs_cpu: bool) -> void:
	_ag().ambiente_avvia()
	if get_node_or_null("/root/Musica"): get_node("/root/Musica").in_partita()
	game += 1; effetti.pulisci(); cover.visible = false; rig.yaw = -28.0
	for p in pieces: p.queue_free()
	pieces.clear(); battle = make_battle(map.board, randi()); cpu = make_cpu(1) if vs_cpu else null; viewer = 0
	var mats := [map.make_material(Mappa.BLUE, 0.16), map.make_material(Mappa.RED, 0.30, true)]
	for u in battle.units:
		var p := Pedina.new(); add_child(p); p.setup(u, mats[u.team], [Mappa.BLUE, Mappa.RED][u.team]); p.rest(map.board); pieces.append(p)
	busy = false; _show_side(true); _select_next()

# --- comandi

func _unhandled_input(ev: InputEvent) -> void:
	if battle == null or cover.visible: return
	if ev is InputEventMouseMotion: _hover(_pick(ev.position))
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _click(_pick(ev.position))
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_TAB: _select_next()
		elif ev.keycode == KEY_SPACE: end_turn()
		elif ev.keycode >= KEY_1 and ev.keycode <= KEY_5: _pick_card(ev.keycode - KEY_1)
		elif ev.keycode == KEY_ESCAPE: _menu("PAUSA", "", true)

## Prima le sagome, poi il pavimento: cliccare addosso a un soldato vale come cliccare la sua casella.
func _pick(m: Vector2) -> Vector2i:
	var best := 0.0; var out := Vector2i(-1, -1)
	for p in pieces:
		if not p.visible: continue
		var a := rig.cam.unproject_position(p.position); var b := rig.cam.unproject_position(p.position + Vector3(0, 1.2, 0)); var r := a.distance_to(b) * 0.24
		var d := m.distance_to(Geometry2D.get_closest_point_to_segment(m, a, b)); if d < r and r - d > best: best = r - d; out = p.cell
	if out.x >= 0: return out
	var hit: Variant = Plane(Vector3.UP, 0).intersects_ray(rig.cam.project_ray_origin(m), rig.cam.project_ray_normal(m))
	if hit == null: return out
	var c := Vector2i(floori(hit.x), floori(hit.z)); return c if map.board.in_bounds(c) else out

func _mine(c: Vector2i) -> int:
	for u in battle.living(viewer): if u.cell == c: return u.id
	return -1

func _foe(c: Vector2i) -> Unit:
	for u in battle.visible_enemies(viewer): if u.cell == c: return u
	return null

func _my_turn() -> bool: return battle != null and not busy and not battle.is_over and battle.current_team == viewer

func _click(c: Vector2i) -> void:
	if not _my_turn() or c.x < 0: return
	var id := _mine(c)
	if id >= 0: _select(id); return
	if selected < 0: return
	var f := _foe(c)
	if f != null:
		if not battle.preview_shot(battle.get_unit(selected), f).is_empty(): await _act({type = "shoot", unit = selected, target = f.id})
	elif reach.has(c): await _act({type = "move", unit = selected, to = c})

func _pick_card(i: int) -> void:
	if not _my_turn(): return
	var id := viewer * 5 + i
	if battle.get_unit(id).is_alive(): _select(id); rig.look(Mappa.at(battle.get_unit(id).cell))

func _select(id: int) -> void:
	if id >= 0 and id != selected: _ag().suona("selezione")
	selected = id; _refresh()

func _select_next() -> void:
	if not _my_turn(): return
	for k in range(1, 6):
		var id := viewer * 5 + (maxi(selected - viewer * 5, -1) + k) % 5; var u := battle.get_unit(id)
		if u.is_alive() and u.ap > 0: _select(id); rig.look(Mappa.at(u.cell)); return
	_select(-1)

func _hover(c: Vector2i) -> void:
	if c == hover: return
	hover = c; _refresh()

# --- turno ed eventi

func _act(a: Dictionary) -> void:
	busy = true; var g := game; var ev := battle.apply(a); _refresh(); await _play(ev)
	if g != game: return
	busy = false
	if battle.is_over: _finish()
	elif battle.get_unit(selected) != null and battle.get_unit(selected).ap < 1 and battle.current_team == viewer: _select_next()
	_refresh()

func end_turn() -> void:
	if not _my_turn(): return
	_ag().suona("fine_turno"); _ag().suona("radio_statica", Vector3.INF, Vector3.INF, -8.0)
	selected = -1; battle.apply({type = "end_turn"})
	if battle.is_over: _finish(); return
	if cpu == null:
		busy = true; _refresh(); _menu("TURNO " + TEAM[1 - viewer], "Passa il mouse all'altro giocatore: niente sbirciate.", false, true); return
	busy = true; _refresh(); var g := game; await get_tree().create_timer(0.5).timeout
	while g == game and not battle.is_over and battle.current_team == cpu.team:
		var a := cpu.choose(battle); await _play(battle.apply(a)); if g != game: return
		await get_tree().create_timer(0.12).timeout
	if g != game: return
	busy = false
	if battle.is_over: _finish()
	else: _select_next(); _refresh()

func _show_side(instant: bool) -> void:
	for p in pieces:
		var u := battle.get_unit(p.unit_id); p.visible = u.is_alive() and (u.team == viewer or battle.visible_enemies(viewer).has(u))
	_fog(instant); var c := Vector3.ZERO; var l := battle.living(viewer)
	for u in l: c += Mappa.at(u.cell)
	rig.look(c / maxi(1, l.size())); _refresh()

func _fog(instant := false) -> void:
	var v: Array[Vector2i] = []
	for p in pieces: if p.unit_id / 5 == viewer and p.hp > 0: v.append(p.cell)
	map.set_seen(v, instant)

## Mostra solo cio che la squadra di chi guarda puo sapere.
func _play(events: Array[Dictionary]) -> void:
	var g := game; var moved: Pedina = null
	for e in events:
		if g != game: return
		var seen: bool = viewer in e.seen_by
		match e.type:
			"step":
				var p := pieces[e.unit]; moved = p
				if seen and p.visible:
					if p.unit_id / 5 != viewer: rig.look(Mappa.at(e.to))
					_ag().passo(p.position, rig.goal); await p.step(e.to, true)
				else: p.step(e.to, false)
				if p.unit_id / 5 == viewer: _fog()
			"spotted":
				if seen: _ag().suona("radio_click"); pieces[e.unit].visible = true; _pop(pieces[e.unit].position, "!", Color(1, 0.8, 0.2)); await get_tree().create_timer(0.25).timeout
			"lost": if seen: pieces[e.unit].visible = false
			"shot": await _shot(e)
			"eliminated": _ag().suona("caduta", pieces[e.unit].position, rig.goal); pieces[e.unit].hp = 0; _fog(); _polvere_caduta(pieces[e.unit]); await pieces[e.unit].die()
		if g == game: over.queue_redraw()
	if g == game and moved != null: moved.rest(map.board)

func _polvere_caduta(p: Pedina) -> void:
	if not p.visible: return
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(p) and p.visible: effetti.polvere(p.position, 1.2)

func _shot(e: Dictionary) -> void:
	var a := pieces[e.unit]; var b := pieces[e.target]; var d := b.cell - a.cell; var from_seen := a.visible
	a.face(d); a.pose("aim_m"); rig.look((a.position + b.position) / 2 if from_seen else b.position); await get_tree().create_timer(0.35).timeout
	var dir := (b.position - a.position).normalized(); var bocca := a.position + dir * 0.75 + Vector3(0, 1.0, 0); var side := dir.cross(Vector3.UP) * (0.0 if e.hit else (0.5 if randf() < 0.5 else -0.5))
	var t := b.position + Vector3(0, 0.85, 0) + side
	if not e.hit: t += dir * 0.9; t.y = 0.05   # i colpi a vuoto alzano polvere dietro il bersaglio
	var cosa := "terra" if not e.hit else ("scudo" if e.get("absorbed", 0) > 0 else "carne"); var n: int = a.raffica[0]
	for i in n:
		_ag().sparo(battle.get_unit(e.unit).role, a.position, rig.goal, from_seen, 0.0 if i == 0 else -7.0)
		if from_seen: effetti.sparo(bocca, dir, a.grosso)
		rig.scossa(0.12 * a.grosso)
		var q := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(0.03, 0.03, 0.7) * a.grosso; q.mesh = m; q.material_override = Pedina.glow(Color(1, 0.7, 0.3), 3.0); add_child(q); var j := Vector3(randf_range(-0.09, 0.09), randf_range(-0.1, 0.1) if e.hit else 0.0, randf_range(-0.09, 0.09))
		q.look_at_from_position(bocca if from_seen else t - dir * 2.0 + Vector3(0, 0.0 if e.hit else 0.9, 0), t + j); var tw := q.create_tween(); tw.tween_property(q, "position", t + j, 0.08); tw.tween_callback(q.queue_free); tw.tween_callback(effetti.impatto.bind(t + j, dir, cosa))
		await get_tree().create_timer(a.raffica[1]).timeout
	_ag().suona("impatto_operatore" if e.hit else "impatto_copertura", b.position, rig.goal, -3.0)
	if e.hit: rig.scossa(0.25)
	b.hp -= e.damage; _pop(b.position, "-%d" % e.damage if e.hit else "MANCATO", Color(1, 0.3, 0.2) if e.hit else Color(0.85, 0.88, 0.9)); await get_tree().create_timer(0.6).timeout; a.rest(map.board); a.face(d)

func _pop(p: Vector3, s: String, c: Color) -> void:
	var l := Label3D.new(); l.text = s; l.font_size = 72; l.pixel_size = 0.006; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.modulate = c; l.outline_size = 16; l.position = p + Vector3(0, 1.7, 0); add_child(l)
	var tw := l.create_tween(); tw.tween_property(l, "position:y", 2.4, 0.9); tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN); tw.tween_callback(l.queue_free)

func _finish() -> void:
	busy = true; _refresh()
	_ag().ambiente_ferma()
	if battle.winner == viewer: _ag().suona("vittoria")
	elif battle.winner >= 0: _ag().suona("sconfitta")
	else: _ag().suona("radio_statica")
	if get_node_or_null("/root/Musica"): get_node("/root/Musica").in_menu()
	var w := battle.winner
	_menu("PAREGGIO" if w < 0 else "VINCE IL " + TEAM[w], "Vita rimasta: blu %d, rosso %d" % [battle.total_hp(0), battle.total_hp(1)])

# --- interfaccia

func _refresh() -> void:
	if battle == null: return
	var marks := {}; reach = {}; var u := battle.get_unit(selected); var text := ""
	if u != null and _my_turn() and u.is_alive():
		if u.ap > 0:
			reach = battle.reachable(u); reach.erase(u.cell)
			for c in reach: marks[c] = 1
		for f in battle.visible_enemies(viewer): if not battle.preview_shot(u, f).is_empty(): marks[f.cell] = 4
		text = "%s: movimento %d, gittata %d" % [NAMES[u.role], Unit.MOVE[u.role], Unit.REACH[u.role]]
		var foe := _foe(hover)
		if foe != null:
			var pv := battle.preview_shot(u, foe)
			if not pv.is_empty(): text = "SPARA A %s: %d%%, danno %d%s" % [NAMES[foe.role].to_upper(), pv.chance, pv.damage, " (in copertura)" if pv.damage == 1 else ""]
			elif u.has_shot: text = "Ha gia sparato in questo turno"
			elif u.ap < 1: text = "Azioni finite"
			elif not map.board.has_line_of_sight(u.cell, foe.cell): text = "Lui non lo vede: lo vede un compagno"
			else: text = "Fuori gittata"
	elif battle.current_team != viewer: text = "Turno avversario..."
	else: text = "Azioni finite: chiudi il turno (Spazio)" if _my_turn() else ""
	select_ring.visible = u != null and u.is_alive() and u.team == viewer
	map.set_marks(marks); info.text = text; title.text = "TURNO %s     ROUND %d / %d" % [TEAM[battle.current_team], battle.round_number, Battle.MAX_ROUNDS]; end_btn.disabled = not _my_turn()
	for i in 5:
		var m := battle.get_unit(viewer * 5 + i); cards[i].self_modulate = Color(1.9, 1.9, 1.9) if m.id == selected else Color.WHITE; cards[i].modulate.a = 1.0 if m.is_alive() else 0.35; cards[i].queue_redraw()
	over.queue_redraw()

func _process(_dt: float) -> void:
	fps.text = "%d FPS" % Engine.get_frames_per_second()
	if select_ring.visible: select_ring.position = pieces[selected].position * Vector3(1, 0, 1) + Vector3(0, 0.03, 0)
	over.queue_redraw()

func _draw_over() -> void:
	if battle == null or cover.visible: return
	var font := ThemeDB.fallback_font
	for p in pieces:
		if not p.visible or p.hp <= 0: continue
		var s := rig.cam.unproject_position(p.position + Vector3(0, 1.55, 0)); var u := battle.get_unit(p.unit_id); var col := Color(0.55, 0.78, 1) if u.team == 0 else Color(1, 0.55, 0.5)
		var n: String = NAMES[u.role]; var w := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		over.draw_string_outline(font, s + Vector2(-w / 2, -6), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, 0.8)); over.draw_string(font, s + Vector2(-w / 2, -6), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
		over.draw_rect(Rect2(s.x - 25, s.y - 1, 50, 7), Color(0, 0, 0, 0.75))
		for k in p.hp: over.draw_rect(Rect2(s.x - 24 + k * 12, s.y, 11, 5), Color(0.3, 0.9, 0.45) if p.hp > 1 else Color(1, 0.35, 0.2))
	if not _my_turn() or selected < 0: return
	var a := battle.get_unit(selected); var up := Vector3(0, 0.05, 0)
	if reach.has(hover):
		var full := reach.duplicate(); full[a.cell] = a.cell; var pts := PackedVector2Array([rig.cam.unproject_position(Mappa.at(a.cell) + up)])
		for c in Board.path_to(hover, full): pts.append(rig.cam.unproject_position(Mappa.at(c) + up))
		over.draw_polyline(pts, Color(0.75, 0.93, 1), 4, true); over.draw_circle(pts[-1], 7, Color(0.75, 0.93, 1), true, -1, true)
		# Da li chi potrei colpire dopo?
		if a.ap >= 2 and not a.has_shot:
			for f in battle.visible_enemies(viewer):
				if (f.cell - hover).length_squared() <= Unit.REACH[a.role] ** 2 and map.board.has_line_of_sight(hover, f.cell): over.draw_dashed_line(pts[-1], rig.cam.unproject_position(Mappa.at(f.cell) + Vector3(0, 0.8, 0)), Color(1, 0.75, 0.25), 2, 8)
	var foe := _foe(hover)
	if foe != null and not battle.preview_shot(a, foe).is_empty(): over.draw_dashed_line(rig.cam.unproject_position(Mappa.at(a.cell) + Vector3(0, 1, 0)), rig.cam.unproject_position(Mappa.at(foe.cell) + Vector3(0, 0.8, 0)), Color(1, 0.2, 0.15), 3, 10)

func _style(border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = Color(0.03, 0.045, 0.06, 0.9); s.border_color = border; s.set_border_width_all(1); s.border_width_top = 3; s.set_corner_radius_all(4); s.set_content_margin_all(12); return s

func _place(c: Control, ax: float, ay: float, r: Rect2) -> void:
	c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = r.position.x; c.offset_top = r.position.y; c.offset_right = r.end.x; c.offset_bottom = r.end.y; ui.add_child(c)

func _build_ui() -> void:
	over.set_anchors_preset(Control.PRESET_FULL_RECT); over.mouse_filter = Control.MOUSE_FILTER_IGNORE; over.draw.connect(_draw_over); ui.add_child(over)
	for l in [title, info]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_stylebox_override("normal", _style(Color(0.35, 0.45, 0.55)))
	title.add_theme_font_size_override("font_size", 22); _place(title, 0.5, 0, Rect2(-210, 12, 420, 50)); info.add_theme_font_size_override("font_size", 18); _place(info, 0.5, 1, Rect2(-280, -150, 560, 44))
	_place(fps, 0, 0, Rect2(14, 10, 100, 24))
	var help := Label.new(); help.text = "Click: scegli, muovi, spara\nTab o 1-5: operatore\nSpazio: fine turno\nWASD sposta   Q/E o tasto destro ruota\nRotella: zoom   Esc: menu"; help.add_theme_font_size_override("font_size", 13); help.modulate = Color(1, 1, 1, 0.65); _place(help, 0, 0, Rect2(14, 36, 260, 100))
	end_btn.text = "FINE TURNO"; end_btn.focus_mode = Control.FOCUS_NONE; end_btn.add_theme_font_size_override("font_size", 20); end_btn.pressed.connect(end_turn); _place(end_btn, 1, 1, Rect2(-190, -84, 172, 66))
	for i in 5:
		var p := Panel.new(); p.add_theme_stylebox_override("panel", _style(Color(0.30, 0.42, 0.60))); _place(p, 0.5, 1, Rect2(-490 + i * 166, -92, 158, 78)); cards.append(p); p.draw.connect(_draw_card.bind(i))
		p.gui_input.connect(func(ev: InputEvent) -> void: if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _pick_card(i))
	cover.color = Color(0.01, 0.015, 0.02, 0.82); cover.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(cover); cover_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE); cover_box.grow_horizontal = Control.GROW_DIRECTION_BOTH; cover_box.grow_vertical = Control.GROW_DIRECTION_BOTH; cover_box.add_theme_constant_override("separation", 14); cover.add_child(cover_box)

func _draw_card(i: int) -> void:
	if battle == null: return
	var p := cards[i]; var u := battle.get_unit(viewer * 5 + i); var f := ThemeDB.fallback_font
	p.draw_string(f, Vector2(12, 25), "%d  %s" % [i + 1, NAMES[u.role]], HORIZONTAL_ALIGNMENT_LEFT, -1, 17); p.draw_string(f, Vector2(12, 46), "VITA", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.62, 0.7, 0.76)); p.draw_string(f, Vector2(98, 46), "AZIONI", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.62, 0.7, 0.76))
	for k in 4: p.draw_rect(Rect2(12 + k * 17, 54, 14, 9), Color(0.25, 0.85, 0.4) if k < u.hp else Color(0.17, 0.21, 0.24))
	for k in 2: p.draw_rect(Rect2(98 + k * 17, 54, 14, 9), Color(0.3, 0.7, 1) if k < u.ap and battle.current_team == viewer else Color(0.17, 0.21, 0.24))

func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	for c in cover_box.get_children(): c.queue_free()
	cover.visible = true; cover.color.a = 1.0 if swap else 0.82
	for t in [[head, 46], [sub, 18]]:
		if t[0] == "": continue
		var l := Label.new(); l.text = t[0]; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", t[1]); cover_box.add_child(l)
	if swap: _button("Sono pronto", func() -> void: cover.visible = false; viewer = 1 - viewer; busy = false; selected = -1; rig.yaw += 180; _show_side(true); _select_next())
	else:
		if resume: _button("Riprendi", func() -> void: cover.visible = false)
		_button("Contro il computer", start.bind(true)); _button("Due giocatori, stesso PC", start.bind(false)); _button("Impostazioni", impostazioni.apri); _button("Menu principale", func() -> void: get_node("/root/Musica").torna_menu()); _button("Esci", func() -> void: get_tree().quit())

func _button(t: String, f: Callable) -> void:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(320, 50); b.add_theme_font_size_override("font_size", 20); b.mouse_entered.connect(func() -> void: _ag().ui_hover()); b.pressed.connect(func() -> void: _ag().ui_click(); f.call()); cover_box.add_child(b)


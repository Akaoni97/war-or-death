extends "res://partita/partita_mira.gd"
## IL GIOCO, con la telecamera dell'Esploratore: si sceglie dove metterla, poi da che parte guarda.
## Regole: carte/battaglia_telecamera.gd. Modello: effetti/terreno.gd.

const TELECAMERA := 4          # posto del pulsante tra i tasti
enum Fase { NIENTE, DOVE, VERSO }
var fase := Fase.NIENTE
var posto := Vector2i.ZERO     # casella scelta, mentre si decide il verso


func _t() -> BattagliaTelecamera: return battle as BattagliaTelecamera


# --- comandi

func _annulla() -> void: fase = Fase.NIENTE


func start(vs_cpu: bool) -> void: _annulla(); super(vs_cpu)
func _select(id: int) -> void: _annulla(); super(id)
func _scegli_carta(i: int) -> void: _annulla(); await super(i)
func end_turn() -> void: _annulla(); await super()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if ev.keycode == KEY_ESCAPE and fase != Fase.NIENTE: _annulla(); _refresh(); return
		if ev.keycode == KEY_T and tasti.size() > TELECAMERA: _tasto(TELECAMERA); return
	super(ev)


func _riprende() -> bool: return _t() != null and _t().riprendibile(_scelto()) != BattagliaTattica.NESSUNA


func _puo_tasto(i: int) -> bool:
	if i != TELECAMERA: return super(i)
	return _t() != null and _my_turn() and _scelto() != null and _scelto().team == viewer and (_riprende() or not _t().posti_camera(_scelto()).is_empty())


func _tasto(i: int) -> void:
	if i != TELECAMERA:
		if _puo_tasto(i): _annulla()
		await super(i); return
	if not _puo_tasto(i): return
	in_uso = -1; sopprime = false; _ag().ui_click()
	if _riprende(): await _act({type = "camera_take", unit = selected, to = _t().riprendibile(_scelto())}); return
	fase = Fase.DOVE if fase == Fase.NIENTE else Fase.NIENTE; _refresh()


func _click(c: Vector2i) -> void:
	if fase == Fase.NIENTE or not _my_turn(): await super(c); return
	if fase == Fase.DOVE:
		if c in _t().posti_camera(_scelto()): posto = c; fase = Fase.VERSO; _ag().ui_click()
		else: _annulla()
		_refresh(); return
	var v := Telecamera.verso_per(posto, c)
	if v == Vector2i.ZERO: return
	_annulla(); await _act({type = "camera", unit = selected, to = posto, verso = v})


func _azione(c: Vector2i) -> Dictionary:
	var a := super(c)
	if not a.is_empty() or _t() == null or not _my_turn() or selected < 0 or _foe(c) != null: return a
	if c == _t().riprendibile(_scelto()) and c != BattagliaTattica.NESSUNA: return {type = "camera_take", unit = selected, to = c}
	return {type = "camera_shot", unit = selected, to = c} if not _t().tiro_camera(_scelto(), c).is_empty() else {}


func _gesto(a: Dictionary) -> void:
	super(a)
	if a.type in ["camera", "camera_take"]: pieces[a.unit].face(a.to - pieces[a.unit].cell); pieces[a.unit].fruga()


# --- cosa si vede

func _altri_occhi() -> Array[Callable]:
	var out: Array[Callable] = []
	if _t() != null and not _t().camere[viewer].is_empty(): out.append(func(c: Vector2i) -> bool: return _t().camera_vede(viewer, c))
	return out


func _altre_cose(v: Dictionary) -> void:
	super(v)
	var mia := _t().camere[viewer]; var sua := _t().camere[1 - viewer]
	if not mia.is_empty(): v[["camera", mia.cella, mia.verso, true]] = [terreno.telecamera, [mia.cella, mia.verso, true]]
	if not sua.is_empty() and _t().camere_note[viewer] == sua.cella: v[["camera", sua.cella, sua.verso, false]] = [terreno.telecamera, [sua.cella, sua.verso, false]]


func _nuovo(e: Dictionary, seen: bool) -> void:
	var d := Mappa.at(e.to) if e.has("to") else Vector3.ZERO
	match e.type:
		"camera", "camera_take":
			_terreno()
			if seen: rig.look(d); _ag().suona("equipaggiamento", d, rig.goal); _pop(d, "TELECAMERA" if e.type == "camera" else "TELECAMERA RIPRESA", CELESTE); _fog(); await _aspetta(0.5)
		"camera_shot":
			await _colpo_al_barile(e)
		"camera_down":
			_terreno(); suoni.suona("mat_vetro", d); effetti.polvere(d, 0.8); _fog(); _pop(d, "TELECAMERA DISTRUTTA", ROSSO)
			_avvisa("Il nemico ha distrutto la tua telecamera" if e.team == viewer else "Telecamera nemica distrutta"); await _aspetta(0.5)
		_: await super(e, seen)


# --- interfaccia

func _build_ui() -> void:
	super()
	if not Vista.ATTIVA: return
	var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(_tasto.bind(TELECAMERA)); b.draw.connect(_disegna_tasto.bind(TELECAMERA)); b.mouse_entered.connect(_spiega_tasto.bind(TELECAMERA)); b.mouse_exited.connect(_refresh)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	_place(b, 1, 1, _posto_tasto(5)); tasti.append(b); ui.move_child(cover, -1)


func _disegna_tasto(i: int) -> void:
	if i != TELECAMERA: super(i); return
	var b := tasti[i]; var si := not b.disabled; var acceso := si and (b.is_hovered() or fase != Fase.NIENTE)
	Stile.fascia(b, Rect2(Vector2.ZERO, b.size), CELESTE if si else Color(0.3, 0.32, 0.35), 12.0, Stile.FONDO.lerp(Color(CELESTE, 1), 0.28 if acceso else 0.08) if si else Stile.FONDO); var tinta := Stile.CHIARO if si else Color(0.5, 0.52, 0.55)
	Stile.centro(b, Stile.TITOLI, "RIPRENDI" if si and _riprende() else "TELECAMERA", Vector2(b.size.x / 2, 28), 14, tinta); Stile.centro(b, Stile.PIANO, "T", Vector2(b.size.x / 2, 45), 12, Color(CELESTE, 0.95) if si else tinta, 3)


func _spiega_tasto(i: int) -> void:
	if i != TELECAMERA: super(i); return
	_ag().ui_hover(); info.visible = true
	info.text = "TELECAMERA (Esploratore): 1 azione. Resta ferma e vede da una parte, fino a %d caselle. Ne ha una sola" % Telecamera.RAGGIO


func _refresh() -> void:
	super()
	if tasti.size() > TELECAMERA and battle != null: tasti[TELECAMERA].visible = squadre.is_empty() or Unit.Role.SCOUT in squadre[viewer]
	if _t() == null or _scelto() == null or not _my_turn(): return
	if fase == Fase.NIENTE:
		match _azione(hover).get("type", ""):
			"camera_take": info.text = "RIPRENDI LA TELECAMERA: 1 azione"
			"camera_shot": info.text = "SPARA ALLA TELECAMERA: %d%%, al posto del tiro" % _t().tiro_camera(_scelto(), hover).chance
			"":
				if _foe(hover) == null and hover == _t().camere[viewer].get("cella"): info.text = "La tua telecamera: l'Esploratore può riprenderla da accanto"
				elif _foe(hover) == null and hover == _t().camere_note[viewer] and hover != BattagliaTattica.NESSUNA: info.text = "Telecamera nemica: mettiti a tiro e sparale"
		return
	var m := {}; reach = {}
	if fase == Fase.DOVE:
		for c in _t().posti_camera(_scelto()): m[c] = 1
		if m.has(hover): m[hover] = 2
		info.text = "TELECAMERA: scegli la casella. Esc annulla"
	else:
		var v := Telecamera.verso_per(posto, hover)
		if v != Vector2i.ZERO: for c in Carte.area(posto, Telecamera.RAGGIO, map.board): if Telecamera.inquadra(posto, v, c) and map.board.has_line_of_sight(posto, c): m[c] = 3
		m[posto] = 2; info.text = "TELECAMERA: scegli da che parte guarda. Esc annulla"
	map.set_marks(m); info.visible = true


func _altri_segni(u: UnitaCarte, segni_mappa: Dictionary) -> void:
	super(u, segni_mappa)
	var c := _t().camere_note[u.team]
	if not _t().tiro_camera(u, c).is_empty(): segni_mappa[c] = 4
	if _t().riprendibile(u) != BattagliaTattica.NESSUNA: segni_mappa[_t().riprendibile(u)] = 2


func _scheda(x: Unit) -> Dictionary:
	var d := super(x); var u := x as UnitaCarte
	if u == null or _t() == null or not u.is_alive() or u.role != Unit.Role.SCOUT or d.nota != "": return d
	d.nota = "TELECAMERA" if _t().ha_camera(u) else ("ROTTA" if _t().perse[u.team] else "PIAZZATA"); d.nota_colore = Stile.POCA if _t().perse[u.team] else CELESTE
	return d


func _draw_over() -> void:
	if _t() != null and not cover.visible and not decisivo.attivo:
		var k := _t().camere[viewer]
		if not k.is_empty(): _cono_camera(k, hover == k.cella)
	super()
	if _t() == null or cover.visible or scudi.size() < pieces.size(): return
	for c: Vector2i in [_t().camere[viewer].get("cella", BattagliaTattica.NESSUNA), _t().camere_note[viewer]]:
		if c != BattagliaTattica.NESSUNA: _scritta("TELECAMERA", rig.cam.unproject_position(Mappa.at(c) + Vector3(0, 1.05, 0)), CELESTE if c == _t().camere[viewer].get("cella") else ROSSO, 12)


func _cono_camera(k: Dictionary, grande: bool) -> void:
	var a := atan2(k.verso.y, k.verso.x); var da := Mappa.at(k.cella) + Vector3(0, 0.05, 0); var arco := PackedVector2Array(); var r := 2.6 if grande else 1.4
	if not Tratto.davanti(rig.cam, da): return
	arco.append(rig.cam.unproject_position(da))
	for i in 13:
		var g := a + deg_to_rad(Telecamera.GRADI) * (i / 12.0 - 0.5); var p := da + Vector3(cos(g), 0, sin(g)) * r
		if not Tratto.davanti(rig.cam, p): return
		arco.append(rig.cam.unproject_position(p))
	over.draw_colored_polygon(arco, Color(CELESTE, 0.2)); arco.append(arco[0]); over.draw_polyline(arco, Color(CELESTE, 0.8), 1.5, true)

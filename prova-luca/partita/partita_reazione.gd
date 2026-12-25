extends "res://partita/partita_allarme.gd"
## IL GIOCO, con la REAZIONE: tasto F, poi si sceglie se rispondere al fuoco o buttarsi al riparo. Regole: carte/reazione.gd.

const RIFLESSI := Color(0.78, 0.62, 1.0)
const MODI := {Reazione.RISPONDI: ["RISPONDI", "F", "RISPONDI: se gli sparano nel turno nemico e resta in piedi, spara a sua volta (%d%%)"], Reazione.RIPARO: ["RIPARO", "C", "RIPARO: se gli sparano allo scoperto, prima del colpo si butta in una casella accanto dove è coperto"]}
var reagisci := Button.new()
var modi: Dictionary[int, Button] = {}
var _scelta_aperta := false


func _puo_reagire() -> bool: return _b() != null and _my_turn() and _scelto() != null and _scelto().team == viewer and Reazione.puo(_b(), _scelto())


func _apri_reazione() -> void:
	if not _puo_reagire(): return
	_annulla(); in_uso = -1; sopprime = false; _ag().ui_click(); _scelta_aperta = not _scelta_aperta; _refresh()
	if _scelta_aperta: info.visible = true; info.text = "REAZIONE: scegli cosa fa se gli sparano. Esc annulla"


func _prepara(modo_scelto: int) -> void:
	if not _scelta_aperta or not _puo_reagire(): return
	_scelta_aperta = false; _ag().ui_click(); await _act({type = "react", unit = selected, modo = modo_scelto})


func start(vs_cpu: bool) -> void: _scelta_aperta = false; super(vs_cpu)
func _select(id: int) -> void: _scelta_aperta = false; super(id)
func _click(c: Vector2i) -> void: _scelta_aperta = false; await super(c)
func end_turn() -> void: _scelta_aperta = false; await super()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if ev.keycode == KEY_ESCAPE and _scelta_aperta: _scelta_aperta = false; _refresh(); return
		if ev.keycode == KEY_F:
			if _scelta_aperta: _prepara(Reazione.RISPONDI)
			else: _apri_reazione()
			return
		if ev.keycode == KEY_C and _scelta_aperta: _prepara(Reazione.RIPARO); return
	super(ev)


# --- cosa si vede

func _nuovo(e: Dictionary, seen: bool) -> void:
	match e.type:
		"react":
			if seen: _ag().suona("radio_click"); _parla("guardia", e.unit); _pop(pieces[e.unit].position, "PRONTO: " + MODI[e.modo][0], RIFLESSI); await _aspetta(0.4)
		"reacted":
			var p := pieces[e.unit]
			if p.visible: rig.look(p.position); _pop(p.position, "RISPONDE AL FUOCO!" if e.modo == Reazione.RISPONDI else "AL RIPARO!", RIFLESSI); await _aspetta(0.4)
		_: await super(e, seen)


func _scheda(x: Unit) -> Dictionary:
	var d := super(x); var u := x as UnitaCarte
	if u != null and u.is_alive() and u.reazione != Reazione.NIENTE and u.sangue < 1: d.nota = "PRONTO: " + MODI[u.reazione][0]; d.nota_colore = RIFLESSI
	return d


# --- interfaccia

func _build_ui() -> void:
	super()
	var r := _posto_tasto(5); r.position.y -= 62; _bottone(reagisci, r, _apri_reazione, _disegna_reagisci, _spiega_reagisci)
	for m in MODI:
		var b := Button.new(); modi[m] = b; var q := _posto_tasto(5 if m == Reazione.RISPONDI else 4); q.position.y -= 124
		_bottone(b, q, _prepara.bind(m), _disegna_modo.bind(m), _spiega_modo.bind(m)); b.visible = false
	ui.move_child(cover, -1)


func _bottone(b: Button, r: Rect2, preme: Callable, disegna: Callable, dice: Callable) -> void:
	b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(preme); b.draw.connect(disegna); b.mouse_entered.connect(dice); b.mouse_exited.connect(_refresh)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	_place(b, 1, 1, r)


func _disegna_reagisci() -> void: _targa(reagisci, "REAZIONE", "F", RIFLESSI, _scelta_aperta)
func _disegna_modo(m: int) -> void: _targa(modi[m], MODI[m][0], MODI[m][1], RIFLESSI, false)


func _targa(b: Button, nome: String, tasto: String, c: Color, acceso: bool) -> void:
	var si := not b.disabled; var tinta := Stile.CHIARO if si else Color(0.5, 0.52, 0.55)
	Stile.fascia(b, Rect2(Vector2.ZERO, b.size), c if si else Color(0.3, 0.32, 0.35), 12.0, Stile.FONDO.lerp(Color(c, 1), 0.28 if acceso or b.is_hovered() else 0.08) if si else Stile.FONDO)
	Stile.centro(b, Stile.TITOLI, nome, Vector2(b.size.x / 2, 28), 16, tinta); Stile.centro(b, Stile.PIANO, tasto, Vector2(b.size.x / 2, 45), 12, Color(c, 0.95) if si else tinta, 3)


func _spiega_reagisci() -> void:
	_ag().ui_hover(); info.visible = true; info.text = "REAZIONE: %d azione, il tiro ti resta. Un soldato alla volta si prepara a essere preso di mira" % Reazione.COSTO


func _spiega_modo(m: int) -> void:
	_ag().ui_hover(); info.visible = true; info.text = MODI[m][2] % (_scelto().mano_ferma(Reazione.PERCENTO) if _scelto() != null else Reazione.PERCENTO) if m == Reazione.RISPONDI else MODI[m][2]


func _refresh() -> void:
	super()
	if not _puo_reagire(): _scelta_aperta = false
	reagisci.disabled = not _puo_reagire(); reagisci.queue_redraw()
	for m in modi: modi[m].visible = _scelta_aperta; modi[m].queue_redraw()

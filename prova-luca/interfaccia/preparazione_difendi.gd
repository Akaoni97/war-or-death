class_name PreparazioneDifendi
extends PanelContainer
## Il pannello di DIFENDI O MUORI, a sinistra. Di giorno: le difese aperte, con la foto e il prezzo, l'albero e PRONTI. Di notte: quelle che il soldato scelto puo usare.
## Segnali: scelta(quale) una difesa da costruire, usa(casella) una da usare, albero() l'albero di sblocco, pronti() fa venire notte.

signal scelta(quale: int)
signal usa(casella: Vector2i)
signal albero
signal pronti

const TESSERA := Vector2(84, 62)
const COLONNE := 5
## Nella tessera il nome intero non ci sta: si legge intero passandoci sopra.
const BREVE := {Difendi.Difesa.SACCHI: "Sacchi", Difendi.Difesa.TORRETTA: "Sentinella", Difendi.Difesa.RECINZIONE: "Recinzione", Difendi.Difesa.FILO: "Filo", Difendi.Difesa.FOSSA: "Fossa", Difendi.Difesa.CAVALLO: "Cavallo", Difendi.Difesa.RICCIO: "Riccio",
	Difendi.Difesa.CANCELLO: "Cancello", Difendi.Difesa.BARILE: "Barile", Difendi.Difesa.CARICA: "Carica", Difendi.Difesa.TORRE: "Torre", Difendi.Difesa.MUNIZIONI: "Munizioni", Difendi.Difesa.BANCO: "Banco"}
static func breve(q: int) -> String: return BREVE.get(q, Difendi.voce(q).nome)
var _testa := Label.new()
var _griglia := GridContainer.new()
var _dice := Label.new()
var _albero := Button.new()
var _pronti := Button.new()
var _tessere := {}               # difesa -> tasto
var _comandi: Array[Button] = []
var _firma := []                 # cosa mostrano i comandi di notte: si rifanno solo se cambia, se no il clic cade su un tasto appena sparito
var _b: BattagliaFortezza
var _mano := -1
var _sopra := -1
var fuori := false               # di giorno il vassoio e del vestito (interfaccia/hud/giorno_hud.gd): il pannello resta acceso ma fuori dallo schermo


func _init() -> void:
	var s := StyleBoxFlat.new(); s.bg_color = Color(0.045, 0.055, 0.045, 0.96); s.border_color = Color(0.55, 1.0, 0.38); s.set_border_width_all(2); s.set_corner_radius_all(6); s.set_content_margin_all(10); add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 5); add_child(v)
	_testa.add_theme_font_override("font", Stile.TITOLI); _testa.add_theme_font_size_override("font_size", 19); _testa.add_theme_color_override("font_color", Color(0.78, 1.0, 0.62)); v.add_child(_testa)
	_griglia.columns = COLONNE; _griglia.add_theme_constant_override("h_separation", 4); _griglia.add_theme_constant_override("v_separation", 4); v.add_child(_griglia)
	for q: int in AlberoDifese.NODI:
		var b := _tessera(); _tessere[q] = b; b.text = Difendi.voce(q).nome; b.pressed.connect(func() -> void: scelta.emit(q)); b.draw.connect(_disegna.bind(b, q)); _griglia.add_child(b)
		b.mouse_entered.connect(func() -> void: _sopra = q; _scrivi()); b.mouse_exited.connect(func() -> void: if _sopra == q: _sopra = -1; _scrivi())
	_dice.custom_minimum_size = Vector2(TESSERA.x * COLONNE + 16, 66); _dice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _dice.add_theme_font_size_override("font_size", 15); _dice.add_theme_color_override("font_color", Stile.CHIARO); v.add_child(_dice)
	var riga := HBoxContainer.new(); riga.add_theme_constant_override("separation", 6); v.add_child(riga)
	for x: Array in [[_albero, "ALBERO (U)", albero], [_pronti, "PRONTI: NOTTE (P)", pronti]]:
		var b: Button = x[0]; b.text = x[1]; b.custom_minimum_size = Vector2(0, 38); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 17); var segnale: Signal = x[2]; b.pressed.connect(func() -> void: segnale.emit()); riga.add_child(b)


func _tessera() -> Button:
	var b := Button.new(); b.custom_minimum_size = TESSERA; b.clip_text = true; b.focus_mode = Control.FOCUS_NONE; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]: b.add_theme_color_override(s, Color(0, 0, 0, 0))
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	return b


## Perche non si puo costruire adesso. "" = si puo.
func manca(q: int) -> String:
	var d := Difendi.voce(q)
	if _b.piena(q): return "ne avete già %d, il massimo" % d.massimo
	if _b.rottami < d.rottami: return "mancano %d rottami" % (d.rottami - _b.rottami)
	return "manca energia" if _b.energia < d.energia else ""


func aggiorna(b: BattagliaFortezza, in_mano: int, soldato: UnitaCarte) -> void:
	_b = b; _mano = in_mano; var giorno := b != null and b.preparazione() and b.current_team == 0
	var usabili: Array[Vector2i] = []
	if b != null and b.notte() and b.current_team == 0 and soldato != null and soldato.team == 0: usabili = b._di_tipo(Difendi.COMANDI)
	visible = giorno or not usabili.is_empty()
	if not visible: return
	_griglia.columns = COLONNE if giorno else 3
	for q: int in _tessere: _tessere[q].visible = giorno and b.aperte.has(q); _tessere[q].queue_redraw()
	_mostra_comandi(usabili, soldato); _dice.visible = giorno; _albero.visible = giorno; _pronti.visible = giorno; _pronti.disabled = not b.puo_chiudere()
	if giorno:
		_testa.text = "GIORNO %d · PRIMA DELL'ORDA %d/%d\nROTTAMI %d   ENERGIA %d   GEN. %d/%d" % [b.giorno(), mini(b.ondata + 1, Difendi.ORDE), Difendi.ORDE, b.rottami, b.energia, b.generatore_vita, Difendi.GENERATORE_VITA]
		var nuovi := AlberoDifese.apribili(b.aperte, b.giorno(), b.progetti).size()
		_albero.text = "SBLOCCA: ALBERO (U)" if nuovi > 0 else "ALBERO (U)"; _albero.add_theme_color_override("font_color", Color(1.0, 0.82, 0.36) if nuovi > 0 else Stile.CHIARO); _scrivi()
	else: _testa.text = "DIFESE DA USARE"
	_posto.call_deferred(giorno)


## Di giorno a sinistra, sotto l'elenco dei comandi. Di notte a destra, sotto l'ORDA: a sinistra c'e lo zaino.
func _posto(giorno: bool) -> void:
	reset_size(); position = Vector2(-2000, 212) if giorno and fuori else Vector2(18, 212) if giorno or not is_inside_tree() else Vector2(get_viewport_rect().size.x - size.x - 26, 132)


func _scrivi() -> void:
	if _b == null: return
	var q := _sopra if _sopra >= 0 else _mano
	if q < 0: _dice.text = "Scegliete una difesa, poi la casella. Le altre si aprono dall'albero."; return
	var d := Difendi.voce(q); var m := manca(q); _dice.text = "%s: %s.%s" % [String(d.nome).to_upper(), d.dice, "" if m == "" else "\n" + m.to_upper()]


func _disegna(b: Button, q: int) -> void:
	if _b == null: return
	var d := Difendi.voce(q); var si := manca(q) == ""; _fondo(b, q, si, q == _mano); FotoDifesa.disegna(b, q, Rect2(22, 5, TESSERA.x - 30, 38), Color.WHITE if si else Color(0.42, 0.42, 0.42))
	Stile.scrivi(b, Stile.TITOLI, str(d.rottami), Vector2(6, 17), 16, Color(1.0, 0.82, 0.42) if _b.rottami >= d.rottami else Color(1.0, 0.42, 0.32), 4)
	if d.energia > 0: var t := "+%d" % d.energia; Stile.scrivi(b, Stile.TITOLI, t, Vector2(TESSERA.x - 6 - Stile.largo(Stile.TITOLI, t, 16), 17), 16, Color(0.50, 0.85, 1.0) if _b.energia >= d.energia else Color(1.0, 0.42, 0.32), 4)
	_nome(b, breve(q), si)


func _fondo(b: Button, q: int, si: bool, preso: bool) -> void:
	var c := SchermataAlbero.colore(q); b.draw_rect(Rect2(Vector2.ZERO, TESSERA), c.darkened(0.72 if b.is_hovered() and si else 0.84)); b.draw_rect(Rect2(0, 44, TESSERA.x, 18), Color(0.01, 0.012, 0.012, 0.9))
	b.draw_rect(Rect2(Vector2.ZERO, TESSERA).grow(-1), Color.WHITE if preso else Color(c, 0.9 if si else 0.3), false, 3.0 if preso else 2.0)


func _nome(b: Button, s: String, si: bool) -> void:
	var c := 14; while c > 11 and Stile.largo(Stile.PIANO, s, c) > TESSERA.x - 6: c -= 1
	Stile.centro(b, Stile.PIANO, s, Vector2(TESSERA.x / 2, 58), c, Stile.CHIARO if si else Stile.GRIGIO, 3)


# --- di notte

func _mostra_comandi(celle: Array[Vector2i], u: UnitaCarte) -> void:
	var firma := celle.map(func(c: Vector2i) -> Array: return [c, _b.difese[c].tipo, _b.usabile(u, c), _b.difese[c].get("scorte", 0)])
	if firma == _firma: return
	_firma = firma; for x in _comandi: _griglia.remove_child(x); x.queue_free()
	_comandi.clear()
	for c in celle:
		var q: int = _b.difese[c].tipo; var m := _b.usabile(u, c); var b := _tessera(); b.text = Difendi.voce(q).nome; b.tooltip_text = "%s: %s" % [Difendi.voce(q).nome, Difendi.voce(q).dice if m == "" else m]
		b.pressed.connect(func() -> void: usa.emit(c)); _griglia.add_child(b); _comandi.append(b)
		b.draw.connect(func() -> void:
			_fondo(b, q, m == "", false); FotoDifesa.disegna(b, q, Rect2(8, 4, TESSERA.x - 16, 39), Color.WHITE if m == "" else Color(0.42, 0.42, 0.42)); _nome(b, breve(q), m == "")
			if _b != null and _b.difese.has(c) and _b.difese[c].has("scorte"): Stile.scrivi(b, Stile.TITOLI, str(_b.difese[c].scorte), Vector2(6, 18), 16, Color(1.0, 0.82, 0.42), 4))

class_name TargaAmici
extends Control
## In alto a destra nel menu: quanti amici sono in linea, chi mi chiama nella sua stanza, e la strada per tornare nella stanza aperta.

signal amici_richiesti
signal stanza_richiesta
signal entra_da(codice_stanza: String)

const T := preload("res://interfaccia/hud/tema_hud.gd")
const Schermata := preload("res://online/schermata_amici.gd")
const DURA := 25.0
const LARGA := 380.0

var amici: Amici
var stanza: Control
var schermata: Control
var btn := Button.new()
var _avviso := Control.new()
var _btn_entra := Button.new()
var _btn_no := Button.new()
var _chi := {}               # la chiamata, o {} e solo _riga
var _riga := ""
var _resta := 0.0


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; _avviso.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(btn); add_child(_avviso); _avviso.visible = false; _avviso.draw.connect(_disegna_avviso)
	_prepara(btn, Vector2(250, 40), _premuto); btn.draw.connect(_disegna_targa)
	_avviso.size = Vector2(LARGA, 122); _avviso.add_child(_btn_entra); _avviso.add_child(_btn_no)
	_prepara(_btn_entra, Vector2(226, 44), _entro); _btn_entra.position = Vector2(16, 66); _btn_entra.draw.connect(func() -> void: _tasto(_btn_entra, "ENTRA", true))
	_prepara(_btn_no, Vector2(114, 44), _via); _btn_no.position = Vector2(250, 66); _btn_no.draw.connect(func() -> void: _tasto(_btn_no, "NON ORA", false))
	resized.connect(_posto); _posto()
	if amici != null:
		amici.cambiato.connect(btn.queue_redraw); amici.rete.stanza_aggiornata.connect(btn.queue_redraw)
		amici.chiamata.connect(func(d: Dictionary) -> void: _chi = d; _annuncia("%s ti chiama" % d.name))
		amici.entrato_in_linea.connect(func(n: String) -> void: if _chi.is_empty(): _annuncia("%s è in linea" % n))


func _prepara(b: Button, misura: Vector2, f: Callable) -> void:
	b.size = misura; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for s: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]: s.connect(b.queue_redraw)
	b.pressed.connect(func() -> void:
		if _ag(): _ag().ui_click()
		f.call())


func _posto() -> void: btn.position = Vector2(size.x - btn.size.x - 24, 6); _avviso.position = Vector2(size.x - LARGA - 24, 54)
func _in_stanza() -> bool: return amici != null and amici.rete.attivo and not amici.rete.avviata
func _premuto() -> void:
	if _in_stanza(): stanza_richiesta.emit()
	else: amici_richiesti.emit()


func _annuncia(s: String) -> void:
	_riga = s; _resta = DURA if not _chi.is_empty() else 5.0; _avviso.visible = true; _btn_entra.visible = not _chi.is_empty(); _btn_no.visible = _btn_entra.visible; _avviso.size.y = 122 if _btn_entra.visible else 54; _avviso.queue_redraw()
	if _ag(): _ag().ui_hover()
func _via() -> void: _chi = {}; _avviso.visible = false
func _entro() -> void: var c: String = _chi.get("room", ""); _via(); entra_da.emit(c)


func _process(dt: float) -> void:
	if amici == null: return
	btn.visible = not (stanza != null and stanza.visible) and not (schermata != null and schermata.visible)
	if not _avviso.visible: return
	_resta -= dt; _avviso.modulate.a = clampf(_resta * 2.0, 0.0, 1.0)
	if _resta <= 0.0: _via()


# --- il disegno

func _disegna_targa() -> void:
	if amici == null: return
	var t: Dictionary = T.TEMI.dm; var r := Rect2(Vector2.ZERO, btn.size); var su := btn.is_hovered() or btn.has_focus(); var in_st := _in_stanza(); var chiede := amici.richieste.size(); var n := amici.quanti_in_linea()
	btn.draw_rect(r, Color(0.03, 0.035, 0.04, 0.92)); btn.draw_rect(r, Color(t.accento, 1.0 if su or in_st or chiede > 0 else 0.55), false, 2.0)
	var s := "TORNA ALLA STANZA" if in_st else "AMICI"; var c: Color = t.accento if su or in_st else t.testo
	T.scrivi(btn, t.titoli, s, Vector2(16, 30), T.adatta(t.titoli, s, 30, 220), c)
	if in_st: return
	var d := "%d nuov%s" % [chiede, "o" if chiede == 1 else "i"] if chiede > 0 else ("%d in linea" % n if n > 0 else ""); T.destra(btn, T.FORTE, d, Vector2(234, 28), 22, t.accento if chiede > 0 else Schermata.VERDE)


func _disegna_avviso() -> void:
	var t: Dictionary = T.TEMI.dm; var r := Rect2(Vector2.ZERO, _avviso.size); _avviso.draw_rect(r, Color(0.03, 0.035, 0.04, 0.96)); _avviso.draw_rect(Rect2(0, 0, 6, r.size.y), t.accento if not _chi.is_empty() else Schermata.VERDE); _avviso.draw_rect(r, Color(t.accento, 0.8), false, 2.0)
	T.scrivi(_avviso, t.titoli, _riga, Vector2(18, 36), T.adatta(t.titoli, _riga, 32, LARGA - 36), t.testo)
	if not _chi.is_empty(): T.scrivi(_avviso, T.TESTO, Schermata.GIOCHI.get(_chi.game, ""), Vector2(18, 58), 20, t.accento)


func _tasto(b: Button, s: String, forte: bool) -> void:
	var t: Dictionary = T.TEMI.dm; var r := Rect2(Vector2.ZERO, b.size); var su := b.is_hovered() or b.has_focus()
	b.draw_rect(r, t.accento.lightened(0.2) if forte and su else (t.accento if forte else Color(t.testo, 0.22 if su else 0.10))); T.centro(b, t.titoli, s, r.get_center() + Vector2(0, 10), 27, Color("1d1812") if forte else t.testo)

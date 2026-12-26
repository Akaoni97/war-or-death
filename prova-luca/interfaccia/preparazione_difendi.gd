class_name PreparazioneDifendi
extends PanelContainer
## Pannello preparazione DIFENDI O MUORI: risorse e difese piazzabili.
## Segnali: scelta(quale) quando si preme una difesa, pronti() per far partire l'orda.

signal scelta(quale: int)
signal pronti

var _testa: Label
var _bottoni: Array[Button] = []
var _pronti: Button


func _init() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.07, 0.04, 0.96); s.border_color = Color(0.55, 1.0, 0.38)
	s.set_border_width_all(2); s.set_corner_radius_all(6); s.set_content_margin_all(12)
	add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); add_child(v)
	_testa = Label.new(); _testa.add_theme_font_override("font", Stile.TITOLI)
	_testa.add_theme_font_size_override("font_size", 20); _testa.add_theme_color_override("font_color", Color(0.78, 1.0, 0.62))
	v.add_child(_testa)
	for q in Difendi.DIFESE.size():
		var d := Difendi.voce(q)
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(330, 32)
		b.add_theme_font_size_override("font_size", 17)
		b.text = "%s   %d rottami%s" % [d.nome, d.rottami, ("  ·  %d energia" % d.energia) if d.energia > 0 else ""]
		b.tooltip_text = d.dice
		b.pressed.connect(func() -> void: scelta.emit(q))
		v.add_child(b); _bottoni.append(b)
	_pronti = Button.new(); _pronti.text = "PRONTI · FAI VENIRE NOTTE (P)"
	_pronti.custom_minimum_size = Vector2(330, 40)
	_pronti.add_theme_font_override("font", Stile.TITOLI); _pronti.add_theme_font_size_override("font_size", 19)
	_pronti.pressed.connect(func() -> void: pronti.emit())
	v.add_child(_pronti)


func aggiorna(b: BattagliaDifendi, in_mano: int) -> void:
	visible = b != null and b.preparazione() and b.current_team == 0
	if not visible: return
	_testa.text = "GIORNO · PRIMA DELL'ORDA %d/%d\nRottami %d   Energia %d   Generatore %d/%d" % [
		mini(b.ondata + 1, Difendi.ORDE), Difendi.ORDE, b.rottami, b.energia, b.generatore_vita, Difendi.GENERATORE_VITA]
	for q in _bottoni.size():
		var d := Difendi.voce(q)
		_bottoni[q].disabled = b.rottami < d.rottami or b.energia < d.energia or b.dove_difesa(q).is_empty()
		_bottoni[q].modulate = Color(1.25, 1.25, 0.8) if q == in_mano else Color.WHITE
	_pronti.disabled = not b.puo_chiudere()

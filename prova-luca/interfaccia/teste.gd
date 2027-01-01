class_name Teste
extends HBoxContainer
## IN DUE, IN TRE, IN QUATTRO: in alto nelle voci DeathMatch e Cooperativa (Luca, 29/12/2026). I tasti sotto restano tre, e fanno quello che dice la scelta.

signal cambiate(quante: int)
const NOMI := {2: "IN DUE", 3: "IN TRE", 4: "IN QUATTRO"}
var fra := [2, 3]
var quante := 2


func _init(scelte: Array = [2, 3], ora := 2) -> void:
	fra = scelte; quante = ora; alignment = BoxContainer.ALIGNMENT_CENTER; add_theme_constant_override("separation", 10)
	for n: int in fra:
		var b := Button.new(); var suo := n == quante; b.text = "DA SOLI O IN DUE" if n == 2 and 4 in fra else NOMI[n]; b.custom_minimum_size = Vector2(190, 42); b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 21)
		for k in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(k, Stile.scatola(Color(Stile.ORO, 0.95) if suo else Color(0.05, 0.055, 0.05, 0.90), Stile.ORO if suo or k in ["hover", "focus"] else Color(0.42, 0.40, 0.33, 0.9)))
		for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: b.add_theme_color_override(k, Color(0.08, 0.07, 0.03) if suo else Stile.CHIARO)
		b.pressed.connect(func() -> void: if n != quante: cambiate.emit(n))
		add_child(b)

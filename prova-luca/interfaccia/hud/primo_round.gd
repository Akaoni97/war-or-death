class_name PrimoRound
extends Label
## La targhetta fissa del primo round corto (Inizio), sotto la fila dei turni: resta finche dura, in ogni modalita, online e offline.
## Prima lo diceva solo una scritta di due secondi, e sembrava che mancassero delle azioni (Luca, 28/12/2026).

const ALTA := 38.0      # quanto scendono gli avvisi per farle posto (vestito_hud.gd)
const ORO := Color(1, 0.8, 0.3)

var g: Node


func _init(gioco: Node) -> void:
	g = gioco; visible = false; mouse_filter = Control.MOUSE_FILTER_IGNORE; text = Inizio.nota(); horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_override("font", Stile.TITOLI); add_theme_font_size_override("font_size", 20); add_theme_color_override("font_color", ORO)
	var s := StyleBoxFlat.new(); s.bg_color = Color(0.05, 0.06, 0.08, 0.88); s.set_content_margin_all(3); s.content_margin_left = 16; s.content_margin_right = 16; s.border_width_bottom = 2; s.border_color = ORO; add_theme_stylebox_override("normal", s)
	anchor_left = 0.5; anchor_right = 0.5; offset_top = 116; grow_horizontal = Control.GROW_DIRECTION_BOTH


func _process(_d: float) -> void:
	visible = Inizio.in_corso(g.battle as BattagliaTattica) and not g.cover.visible and not g.sorteggio.visible
	if g.vestito != null and g.vestito.turni != null: visible = visible and (g.vestito.turni.visible or g.vestito._di_giorno()); offset_top = g.vestito.turni.fondo() + 10.0

class_name CartaVista
extends Button
## Una carta disegnata: cornice di metallo, illustrazione, nome, costo e testo. Tutto in proporzione alla larghezza,
## quindi si puo ingrandire restando nitida. Colore e simbolo dicono il tipo: attacco, difesa, tattica, cura.

const BASE := Vector2(300, 424)          # misure di disegno
const FINESTRA := Rect2(14, 54, 272, 212)
const TITOLI: Font = preload("res://assets/font/BlackOpsOne-Regular.ttf")
const TESTI: Font = preload("res://assets/font/ShareTechMono-Regular.ttf")
const CORNICE: Texture2D = preload("res://assets/carte/cornice.png")
const RETRO: Texture2D = preload("res://assets/carte/retro.png")
const CHIARO := Color(0.93, 0.91, 0.84)

enum Tipo { ATTACCO, DIFESA, TATTICA, CURA }
const TIPI := {
	Tipo.ATTACCO: {nome = "ATTACCO", colore = Color(1.0, 0.40, 0.20)},
	Tipo.DIFESA: {nome = "DIFESA", colore = Color(0.40, 0.68, 1.0)},
	Tipo.TATTICA: {nome = "TATTICA", colore = Color(1.0, 0.76, 0.28)},
	Tipo.CURA: {nome = "CURA", colore = Color(0.35, 0.90, 0.50)},
}
const ASPETTO := {
	Carte.Id.MIRA: ["mira", Tipo.ATTACCO], Carte.Id.PERFORANTE: ["perforante", Tipo.ATTACCO], Carte.Id.GRANATA: ["granata", Tipo.ATTACCO],
	Carte.Id.FUMOGENO: ["fumogeno", Tipo.TATTICA], Carte.Id.SCATTO: ["scatto", Tipo.TATTICA], Carte.Id.DRONE: ["drone", Tipo.TATTICA],
	Carte.Id.PIASTRA: ["piastra", Tipo.DIFESA], Carte.Id.GIUBBOTTO: ["giubbotto", Tipo.DIFESA], Carte.Id.KIT: ["kit", Tipo.CURA],
}

var id := -1                  # -1 = retro
var ruolo := -1
var scelta := false
var ingrandibile := false     # in mano: sotto il mouse cresce verso l'alto
var posto := Rect2()          # posizione a riposo, in coordinate del genitore
var _sopra := false
var _cresce := 0.0
var _art: Texture2D


static func colore(carta: int) -> Color: return TIPI[ASPETTO[carta][1]].colore


func _init() -> void:
	focus_mode = Control.FOCUS_NONE; flat = true; clip_contents = false; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for s in ["normal", "hover", "pressed", "disabled", "focus"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(func() -> void: _sopra = true); mouse_exited.connect(func() -> void: _sopra = false)


func mostra(carta: int, chi := -1) -> void:
	if carta != id: _art = load("res://assets/carte/%s.jpg" % ASPETTO[carta][0]) if carta >= 0 else null
	id = carta; ruolo = chi; queue_redraw()


func _process(dt: float) -> void:
	if not ingrandibile or not visible: _cresce = 0.0; return
	_cresce = move_toward(_cresce, 1.0 if _sopra or scelta else 0.0, dt * 7.0); disponi()


func disponi() -> void:
	var e := ease(_cresce, 0.4)
	var g := posto.size * (1.0 + (0.5 if _sopra else 0.12) * e); var x := clampf(posto.get_center().x - g.x / 2, 0, maxf(0, get_parent_control().size.x - g.x) if get_parent_control() else INF)
	size = g; position = Vector2(x, posto.end.y - g.y); z_index = 1 if _sopra else 0


func _draw() -> void:
	var k := size.x / BASE.x; var sp := disabled and not _sopra; var luce := Color(0.50, 0.50, 0.52) if disabled else Color.WHITE
	draw_set_transform(Vector2.ZERO)
	if id < 0: draw_texture_rect(RETRO, Rect2(Vector2.ZERO, BASE * k), false); return
	var t: Dictionary = TIPI[ASPETTO[id][1]]; var c: Color = t.colore * luce; var v: Dictionary = Carte.ELENCO[id]
	if scelta or (_sopra and not disabled):
		for i in 4: draw_rect(Rect2(-Vector2.ONE * (2 + i * 3) * k, BASE * k + Vector2.ONE * (4 + i * 6) * k), Color(c, 0.34 - i * 0.08 if scelta else 0.20 - i * 0.05), false, 3 * k)
	draw_texture_rect(_art, Rect2(FINESTRA.position * k, FINESTRA.size * k), false, luce * (Color(0.8, 0.8, 0.8) if sp else Color.WHITE))
	draw_texture_rect(CORNICE, Rect2(Vector2.ZERO, BASE * k), false, luce)
	# nome
	var corpo := 26; var nome: String = v.nome.to_upper()
	while TITOLI.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > 196: corpo -= 1
	_simbolo(Vector2(34, 31) * k, 11 * k, ASPETTO[id][1], c)
	_scrivi(TITOLI, nome, Vector2(52, 31 + corpo * 0.36), corpo, CHIARO * luce, k)
	# costo
	var gratis: bool = v.costo == 0; var o := Vector2(258, 72) * k; var pc := Color(0.30, 0.85, 0.45) if gratis else Color(1.0, 0.72, 0.22)
	draw_circle(o + Vector2(0, 2) * k, 27 * k, Color(0, 0, 0, 0.55)); draw_circle(o, 25 * k, Color(0.07, 0.075, 0.07)); draw_arc(o, 23 * k, 0, TAU, 40, pc * luce, 3.5 * k, true)
	_centro(TITOLI, str(v.costo), Vector2(258, 72 + 11), 30, pc * luce, k)
	# riga del colore, testo e tipo
	draw_rect(Rect2(14 * k, 266 * k, 272 * k, 5 * k), c)
	var righe := _a_capo(Carte.testo(id, ruolo), 25, 252); var y := 334 + 9 - (righe.size() - 1) * 14.0
	for r in righe: _centro(TESTI, r, Vector2(150, y), 25, CHIARO * luce, k); y += 28
	_centro(TITOLI, t.nome + ("  •  GENIO" if id == Carte.Id.FUMOGENO and ruolo == Unit.Role.ENGINEER else ""), Vector2(150, 410), 15, c, k)


func _scrivi(f: Font, s: String, p: Vector2, corpo: float, col: Color, k: float) -> void:
	var n := maxi(6, roundi(corpo * k)); draw_string_outline(f, p * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, maxi(2, roundi(4 * k)), Color(0, 0, 0, 0.75)); draw_string(f, p * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, col)


func _centro(f: Font, s: String, p: Vector2, corpo: float, col: Color, k: float) -> void:
	_scrivi(f, s, p - Vector2(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(6, roundi(corpo * k))).x / k / 2, 0), corpo, col, k)


static func _a_capo(t: String, corpo: int, largo: float) -> PackedStringArray:
	var out: PackedStringArray = []; var riga := ""
	for p in t.split(" "):
		var prova := p if riga == "" else riga + " " + p
		if TESTI.get_string_size(prova, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > largo: out.append(riga); riga = p
		else: riga = prova
	out.append(riga); return out


## Mirino, scudo, freccia doppia, croce: il tipo si riconosce anche senza colori.
func _simbolo(p: Vector2, r: float, tipo: int, c: Color) -> void: simbolo(self, p, r, tipo, c)


static func simbolo(su: CanvasItem, p: Vector2, r: float, tipo: int, c: Color) -> void:
	match tipo:
		Tipo.ATTACCO:
			su.draw_arc(p, r * 0.72, 0, TAU, 24, c, r * 0.22, true)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: su.draw_line(p + d * r * 0.4, p + d * r * 1.1, c, r * 0.22, true)
		Tipo.DIFESA: su.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -1.05) * r, p + Vector2(0.9, -0.7) * r, p + Vector2(0.8, 0.25) * r, p + Vector2(0, 1.1) * r, p + Vector2(-0.8, 0.25) * r, p + Vector2(-0.9, -0.7) * r]), c)
		Tipo.TATTICA: for i in 2: su.draw_polyline(PackedVector2Array([p + Vector2(-0.8 + i * 0.8, -0.85) * r, p + Vector2(0.05 + i * 0.8, 0) * r, p + Vector2(-0.8 + i * 0.8, 0.85) * r]), c, r * 0.32, true)
		Tipo.CURA: su.draw_rect(Rect2(p - Vector2(0.3, 1) * r, Vector2(0.6, 2) * r), c); su.draw_rect(Rect2(p - Vector2(1, 0.3) * r, Vector2(2, 0.6) * r), c)

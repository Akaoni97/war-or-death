class_name ArmiZombie
extends Control
## L'equipaggiamento delle armi, sopra lo zaino della SOPRAVVIVENZA ZOMBIE (Luca, 25/12/2026): la pistola, due armi trovate e il ferro da vicino.
## Accesa e quella in mano. Un clic su un'altra la imbraccia, e costa Bottino.CAMBIO azioni. Le regole sono di BattagliaBottino.

const LARGO := 248.0
const TITOLO := 24.0
const POSTO := Vector2(120, 50)
const MISURA := Vector2(LARGO, TITOLO + 2 * 54.0)
const FERRO := 3                   # l'ultimo riquadro: non si imbraccia, si usa con K
signal premuto(posto: int)         # -1 la pistola, 0 e 1 le trovate
signal guardato(posto: int)        # come sopra, 2 il ferro
var vesti := Callable()          # chi lo disegna al posto suo (interfaccia/hud/vestito_hud.gd)
var posti: Array[Button] = []
var _b: BattagliaBottino
var _id := -1
var _lampi := {}                   # posto -> quanto manca


func _init() -> void:
	custom_minimum_size = MISURA; mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; visible = false
	for i in 4:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.position = Vector2(3 + (i % 2) * (POSTO.x + 2), TITOLO + (i / 2) * (POSTO.y + 2)); b.size = POSTO
		for k in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		b.draw.connect(_disegna.bind(i)); b.mouse_entered.connect(func() -> void: guardato.emit(i - 1))
		if i != FERRO: b.pressed.connect(func() -> void: premuto.emit(i - 1))
		add_child(b); posti.append(b)


func mostra(b: BattagliaBottino, id: int) -> void:
	_b = b; _id = id; visible = b != null and b.armi.has(id) and b.get_unit(id).is_alive(); queue_redraw()
	for p in posti: p.queue_redraw()


## Appena trovata: il riquadro si accende.
func lampo(posto: int) -> void: _lampi[posto + 1] = 1.0


func _process(dt: float) -> void:
	if not visible or _lampi.is_empty(): return
	for k in _lampi.keys(): _lampi[k] -= dt * 0.9; if _lampi[k] <= 0: _lampi.erase(k)
	for p in posti: p.queue_redraw()


func _draw() -> void:
	if vesti.is_valid(): vesti.call(self); return
	if _b == null or not _b.armi.has(_id): return
	draw_rect(Rect2(Vector2.ZERO, MISURA), Color(0.045, 0.05, 0.042, 0.94)); draw_rect(Rect2(Vector2.ZERO, MISURA), Color(Stile.KAKI, 0.45), false, 1.0); draw_rect(Rect2(0, 0, LARGO, 4), Stile.AMBRA)
	Stile.scrivi(self, Stile.TITOLI, "ARMI", Vector2(12, 19), 12, Stile.CHIARO, 3); var t := "cambiare: %d azion%s" % [Bottino.CAMBIO, "e" if Bottino.CAMBIO == 1 else "i"]
	Stile.scrivi(self, Stile.PIANO, t, Vector2(LARGO - 10 - Stile.largo(Stile.PIANO, t, 11), 18), 11, Color(Stile.KAKI, 0.9), 3)


func _disegna(i: int) -> void:
	if _b == null or not _b.armi.has(_id): return
	var su := posti[i]; var r := Rect2(Vector2.ZERO, POSTO); var lampo_: float = _lampi.get(i, 0.0)
	if i == FERRO: _ferro(su, r); return
	var u := _b.get_unit(_id) as UnitaCarte; var sue: Array = _b.armi[_id]
	if i > sue.size():
		su.draw_rect(r, Color(1, 1, 1, 0.03)); Stile.centro(su, Stile.PIANO, "vuoto", POSTO / 2 + Vector2(0, 4), 12, Color(Stile.CHIARO, 0.28), 2); su.draw_rect(r, Color(Stile.KAKI, 0.25), false, 1.0); return
	var nome: String = _b.pistole[_id] if i == 0 else Arsenale.nome_roster(sue[i - 1].quale); var colpi: int = -1 if i == 0 else sue[i - 1].colpi
	var mano := _b.posto_in_mano(u) == i - 1; var puo := i - 1 in _b.impugnabili(u); var c := Stile.AMBRA if mano else Stile.CHIARO; var a := 1.0 if mano or puo or colpi != 0 else 0.45
	su.draw_rect(r, Color(Stile.AMBRA, 0.20) if mano else Color(1, 1, 1, 0.12 if puo and su.is_hovered() else 0.045))
	if lampo_ > 0: su.draw_rect(r, Color(1, 0.9, 0.6, 0.55 * lampo_))
	su.draw_texture_rect(SceltaArma.immagine(nome), Rect2((POSTO.x - 92) / 2, 1, 92, 32), false, Color(1, 1, 1, a))
	Stile.scrivi(su, Stile.PIANO, Armeria.ARMI[nome].nome.capitalize(), Vector2(6, POSTO.y - 6), 12, Color(c, a), 3)
	if colpi > 0:   # a destra del nome, uno per uno
		var posti_ := Munizioni.in_zombie(u.role); var k := 0.72; ColpiVista.fila(su, Vector2(POSTO.x - 5 - (ColpiVista.lunga(colpi, posti_, k) if colpi <= ColpiVista.TANTI else 28.0), POSTO.y - 10), colpi, posti_, k, 1.0 if mano else 0.8)
	var t := "" if colpi > 0 else ("senza fine" if colpi < 0 else "scarica"); Stile.scrivi(su, Stile.PIANO, t, Vector2(POSTO.x - 6 - Stile.largo(Stile.PIANO, t, 11), POSTO.y - 6), 11, Stile.POCA if colpi == 0 else Color(c, 0.8 * a), 3)
	su.draw_rect(r, Color(Stile.AMBRA, 0.95) if mano else Color(Stile.KAKI, 0.75 if puo else 0.35), false, 2.0 if mano else 1.0)


func _ferro(su: Control, r: Rect2) -> void:
	var l: Dictionary = _b.lame[_id]; var q: int = l.get("quale", -1); su.draw_rect(r, Color(1, 1, 1, 0.045))
	if _lampi.has(FERRO): su.draw_rect(r, Color(1, 0.9, 0.6, 0.55 * _lampi[FERRO]))
	_sagoma(su, q, Vector2(POSTO.x / 2, 18)); var t := "" if l.is_empty() or l.dura < 1 else "%d colpi" % l.dura; var nome: String = "Coltello" if q < 0 else ["Piede di porco", "Mazza", "Ascia"][q]
	Stile.scrivi(su, Stile.PIANO, nome, Vector2(6, POSTO.y - 6), 12, Color(Stile.CHIARO, 0.6 if q < 0 else 1.0), 3)
	if t != "": Stile.scrivi(su, Stile.PIANO, t, Vector2(POSTO.x - 6 - Stile.largo(Stile.PIANO, t, 11), POSTO.y - 6), 11, Color(Stile.CHIARO, 0.8), 3)
	su.draw_rect(Rect2(POSTO.x - 17, 0, 17, 16), Color(0, 0, 0, 0.6)); Stile.centro(su, Stile.PIANO, "K", Vector2(POSTO.x - 8.5, 13), 12, Stile.KAKI, 2); su.draw_rect(r, Color(Stile.KAKI, 0.35), false, 1.0)


## Di profilo, stesa: manico a sinistra, testa a destra.
static func _sagoma(su: CanvasItem, q: int, o: Vector2) -> void:
	var legno := Color(0.56, 0.38, 0.20); var ferro := Color(0.66, 0.70, 0.74); var buio := Color(0.36, 0.39, 0.42)
	match q:
		Arsenale.Arma.PIEDE:
			su.draw_polyline(PackedVector2Array([o + Vector2(-38, 5), o + Vector2(-32, 1), o + Vector2(28, 1), o + Vector2(35, -2), o + Vector2(38, -8), o + Vector2(34, -13), o + Vector2(28, -12)]), Color(0.72, 0.20, 0.14), 5.0, true)
		Arsenale.Arma.MAZZA:
			su.draw_colored_polygon(PackedVector2Array([o + Vector2(-40, -2), o + Vector2(0, -4), o + Vector2(36, -7), o + Vector2(39, 0), o + Vector2(36, 7), o + Vector2(0, 4), o + Vector2(-40, 2)]), legno)
			for k in 4: var x := 12.0 + k * 7; su.draw_line(o + Vector2(x, -11), o + Vector2(x + 1, 11), ferro, 1.6, true)
		Arsenale.Arma.ASCIA:
			su.draw_colored_polygon(PackedVector2Array([o + Vector2(-40, 0), o + Vector2(34, -4), o + Vector2(34, 0), o + Vector2(-40, 5)]), legno)
			su.draw_colored_polygon(PackedVector2Array([o + Vector2(18, -8), o + Vector2(32, -8), o + Vector2(34, 1), o + Vector2(38, 13), o + Vector2(25, 15), o + Vector2(14, 13), o + Vector2(19, 1)]), Color(0.74, 0.17, 0.12))
			su.draw_polyline(PackedVector2Array([o + Vector2(38, 13), o + Vector2(25, 15.5), o + Vector2(14, 13)]), ferro, 2.6, true)
		_:
			su.draw_rect(Rect2(o + Vector2(-28, -3), Vector2(22, 7)), Color(0.16, 0.17, 0.17)); su.draw_rect(Rect2(o + Vector2(-7, -5), Vector2(3, 11)), buio)
			su.draw_colored_polygon(PackedVector2Array([o + Vector2(-4, -3), o + Vector2(20, -3), o + Vector2(30, 1), o + Vector2(22, 4), o + Vector2(-4, 4)]), Color(ferro, 0.9))

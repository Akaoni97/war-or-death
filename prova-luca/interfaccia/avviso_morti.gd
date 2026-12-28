class_name AvvisoMorti
extends Control
## Chi c'e in giro stanotte: la prima volta che si vede una razza esce la sua scheda, quando entra un boss il suo nome a tutto schermo,
## e finche un boss e in vista la sua vita sta in alto. Non ferma niente e non prende clic.

const SCHEDA := Vector2(312, 92)
const DURA := 5.0
const CAPO_DURA := 3.4
var capo_in_vista: UnitaZombie       # lo tiene aggiornato la partita
var capo_vita := 0
var _coda: Array[UnitaZombie] = []
var _dette := {}                     # razza -> gia presentata questa notte
var _t := 0.0
var _capo: UnitaZombie               # quello che entra adesso
var _tc := 0.0
var _barra := 0.0


func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_preset(Control.PRESET_FULL_RECT); texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func ricomincia() -> void: _coda.clear(); _dette.clear(); _t = 0.0; _capo = null; capo_in_vista = null; _barra = 0.0; queue_redraw()


func visto(z: UnitaZombie) -> void:
	var chiave := -1 if z.era >= 0 else int(z.aspetto())
	if _dette.has(chiave): return
	_dette[chiave] = true
	if chiave >= 0: _coda.append(z)


func entra(z: UnitaZombie) -> void: _capo = z; _tc = 0.0; _dette[int(z.tipo)] = true


func _process(dt: float) -> void:
	var prima := _barra; _barra = move_toward(_barra, 1.0 if capo_in_vista != null else 0.0, dt * 4.0)
	if _capo != null:
		_tc += dt
		if _tc > CAPO_DURA: _capo = null
		queue_redraw()
	if not _coda.is_empty():
		_t += dt * (1.6 if _coda.size() > 2 else 1.0)
		if _t > DURA: _t = 0.0; _coda.pop_front()
		queue_redraw()
	if prima != _barra or _barra > 0: queue_redraw()


func _draw() -> void:
	if _barra > 0 and capo_in_vista != null: _vita_del_capo()
	if not _coda.is_empty(): _scheda(_coda[0])
	if _capo != null: _entrata()


func _vita_del_capo() -> void:
	var c := IconeMorti.colore(capo_in_vista); var n := capo_in_vista.max_hp; const PASSO := 30.0; var t := capo_in_vista.nome().to_upper(); var l := Stile.largo(Stile.TITOLI, t, 17); var x := size.x / 2 - (l + 56 + n * PASSO) / 2; const Y := 76.0
	draw_rect(Rect2(x - 6, Y, l + 62 + n * PASSO, 30), Color(0.06, 0.0, 0.07, 0.82 * _barra)); draw_rect(Rect2(x - 6, Y + 29, l + 62 + n * PASSO, 2), Color(c, 0.8 * _barra)); IconeMorti.disegna(self, capo_in_vista, Vector2(x + 18, Y + 14), 38, _barra)
	Stile.scrivi(self, Stile.TITOLI, t, Vector2(x + 42, Y + 21), 17, Color(c, _barra), 4)
	for k in n: Stile.tacca(self, Rect2(x + l + 54 + k * PASSO, Y + 9, PASSO - 4, 11), Color(c, _barra) if k < capo_vita else Color(0.25, 0.14, 0.25, 0.8 * _barra))


## Entra da destra, resta, se ne va.
func _scheda(z: UnitaZombie) -> void:
	var k := smoothstep(0.0, 0.3, _t) * (1.0 - smoothstep(DURA - 0.35, DURA, _t)); var c := IconeMorti.colore(z); var testo := z.dice().left(1).to_upper() + z.dice().substr(1); var alto := Stile.PIANO.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, SCHEDA.x - 106, 14).y; var p := Vector2(size.x - (SCHEDA.x + 18) * k, 262); var r := Rect2(p, Vector2(SCHEDA.x, maxf(SCHEDA.y, 62 + alto)))
	Stile.fascia(self, r, Color(c, 0.9), 10.0, Color(0.075, 0.035, 0.10, 0.94)); IconeMorti.disegna(self, z, p + Vector2(48, 46), 70)
	Stile.scrivi(self, Stile.TITOLI, z.nome().to_upper(), p + Vector2(94, 30), 19, c, 4); IconeMorti.vita(self, p + Vector2(95, 40), 13, 6, z.max_hp, z.max_hp, c)
	draw_multiline_string(Stile.PIANO, p + Vector2(94, 65), Lingua.t(testo), HORIZONTAL_ALIGNMENT_LEFT, SCHEDA.x - 106, 14, -1, Stile.CHIARO)


func _entrata() -> void:
	var k := smoothstep(0.0, 0.18, _tc) * (1.0 - smoothstep(CAPO_DURA - 0.5, CAPO_DURA, _tc)); var c := IconeMorti.colore(_capo); var y := size.y * (0.66 if _capo.tipo == Zombie.Tipo.COLOSSO else 0.36); var g := 1.0 + 0.6 * pow(1.0 - smoothstep(0.0, 0.25, _tc), 2)
	draw_rect(Rect2(0, y - 78, size.x, 156), Color(0.05, 0.0, 0.06, 0.80 * k)); draw_rect(Rect2(0, y - 80, size.x, 2), Color(c, 0.8 * k)); draw_rect(Rect2(0, y + 78, size.x, 2), Color(c, 0.8 * k))
	var t := _capo.nome().to_upper(); var l := Stile.largo(Stile.TITOLI, t, 58); var x := size.x / 2 - (l + 150) / 2
	draw_circle(Vector2(x + 58, y), 66, Color(c, 0.12 * k)); IconeMorti.disegna(self, _capo, Vector2(x + 58, y), 126 * g, k)
	Stile.scrivi(self, Stile.PIANO, "È ENTRATO QUALCOSA DI GROSSO" if _capo.tipo in [Zombie.Tipo.MACELLAIO, Zombie.Tipo.COLOSSO] else "È ENTRATO QUALCUNO", Vector2(x + 152, y - 32), 18, Color(Stile.KAKI, k), 4)
	Stile.scrivi(self, Stile.TITOLI, t, Vector2(x + 150, y + 22), 58, Color(c, k), 8); Stile.scrivi(self, Stile.PIANO, "%d di vita. %s" % [_capo.max_hp, _capo.dice().left(1).to_upper() + _capo.dice().substr(1)], Vector2(x + 152, y + 52), 19, Color(Stile.CHIARO, k), 4)

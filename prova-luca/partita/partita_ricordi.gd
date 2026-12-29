extends "res://partita/partita_coltello.gd"
## IL GIOCO, con la memoria della squadra: dove si e visto un nemico che adesso non si vede (idea di Luca, 24/12/2026).
## Sagoma = e li, non ha ancora avuto un turno per muoversi. Punto di domanda = ha avuto il suo turno, puo essersi mosso o no.
## Regole: BattagliaTattica.ricordi. Il "?" giallo e un'altra cosa: un rumore sentito.

const NEMICO := Color(1.0, 0.36, 0.26)
const DUBBIO := Color(0.86, 0.60, 0.55)
var _noti := {}                # quello che si disegna: cambia ad azione finita, cosi non anticipa cio che si sta vedendo


func start(vs_cpu: bool) -> void: _noti = {}; super(vs_cpu)


func _ricorda() -> void:
	_noti = _b().ricordi[viewer].duplicate(true) if _b() != null else {}; over.queue_redraw()


func _show_side(instant: bool) -> void: super(instant); _ricorda()


func _play(events: Array[Dictionary]) -> void:
	var g := game; await super(events)
	if g == game: _ricorda()


## I nemici da disegnare adesso: chi e in scena non ha bisogno del segno.
func segnati() -> Array: return _noti.keys().filter(func(id: int) -> bool: return id < pieces.size() and not pieces[id].visible and pieces[id].hp > 0)


func _refresh() -> void:
	super()
	if _b() == null or not _my_turn() or in_uso >= 0 or sopprime or fase != Fase.NIENTE or _foe(hover) != null: return
	for id: int in segnati():
		var r: Dictionary = _noti[id]
		if r.cella == hover: info.visible = true; info.text = "%s: %s" % [NAMES[battle.get_unit(id).role].to_upper(), "visto qui, non si è ancora mosso" if r.certo else ("è sparito da qui nel suo turno" if r.has("uscito") else "visto qui l'ultima volta, può essersi spostato")]


func _draw_over() -> void:
	super()
	if _b() == null or cover.visible or decisivo.attivo or scudi.size() < pieces.size(): return
	for id: int in segnati():
		var r: Dictionary = _noti[id]; var d := Mappa.at(r.cella)
		if not Tratto.davanti(rig.cam, d): continue
		var c: Color = NEMICO if r.certo else DUBBIO; _casella_a_terra(d, c, r.certo)
		var piede := rig.cam.unproject_position(d); var p := rig.cam.unproject_position(d + Vector3(0, 1.15, 0)); if piede.y - p.y < 34: p.y = piede.y - 34
		_spillo(p, piede, c, r.certo); _scritta(NAMES[battle.get_unit(id).role], p - Vector2(0, 27), c, 12)


## Gli angoli della casella: pieni se e li, spezzati se non si sa.
func _casella_a_terra(d: Vector3, c: Color, certo: bool) -> void:
	var a := Tratto.sullo_schermo(rig.cam, [Vector3(-0.42, 0.02, -0.42), Vector3(0.42, 0.02, -0.42), Vector3(0.42, 0.02, 0.42), Vector3(-0.42, 0.02, 0.42)].map(func(v: Vector3) -> Vector3: return d + v))
	if a.is_empty(): return
	if certo: over.draw_colored_polygon(a, Color(c, 0.16))
	for i in 4:
		var x := a[i]; var y := a[(i + 1) % 4]
		if certo: over.draw_line(x, y, Color(c, 0.9), 2.0, true)
		else: Tratto.linea(over, x, y, Color(c, 0.75), 1.5, 6.0, true, true)


## Un segnaposto: dentro, un soldato stilizzato oppure il punto di domanda.
func _spillo(p: Vector2, piede: Vector2, c: Color, certo: bool) -> void:
	var g := 20.0
	over.draw_line(p + Vector2(0, g), piede, Color(0, 0, 0, 0.55), 4.0, true); over.draw_line(p + Vector2(0, g), piede, Color(c, 0.8), 1.5, true); over.draw_circle(piede, 3.0, c, true, -1, true)
	over.draw_circle(p, g + 2, Color(0, 0, 0, 0.55), true, -1, true); over.draw_circle(p, g, Color(0.09, 0.03, 0.03, 0.92) if certo else Color(0.06, 0.05, 0.05, 0.85), true, -1, true)
	_soldato(p, c if certo else Color(c, 0.22))
	over.draw_arc(p, g, 0, TAU, 40, c, 2.0, true)
	if not certo: Stile.centro(over, Stile.TITOLI, "?", p + Vector2(0, 9), 26, Color(1, 0.86, 0.82))


## Elmetto, viso e spalle.
func _soldato(p: Vector2, c: Color) -> void:
	var elmo := PackedVector2Array()
	for i in 13: elmo.append(p + Vector2(0, -4) + Vector2(cos(PI + PI * i / 12.0) * 8.5, sin(PI + PI * i / 12.0) * 8.5))
	over.draw_colored_polygon(elmo, c); over.draw_rect(Rect2(p + Vector2(-10.5, -4.2), Vector2(21, 2.6)), c)
	over.draw_colored_polygon(PackedVector2Array([p + Vector2(-5.5, -0.4), p + Vector2(5.5, -0.4), p + Vector2(4.2, 4.6), p + Vector2(-4.2, 4.6)]), c)
	over.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 6.2), p + Vector2(7, 6.2), p + Vector2(12, 10), p + Vector2(10.5, 15.0), p + Vector2(-10.5, 15.0), p + Vector2(-12, 10)]), c)

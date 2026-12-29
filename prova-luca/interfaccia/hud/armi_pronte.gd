class_name ArmiPronte
extends Control
## Le armi di riserva, sopra alla valigetta chiusa (Luca, 29/12/2026): foto, numeri, colpi e, in fondo, cosa succede col clic: PRENDI e quanto costa, oppure perche adesso non si puo. Un clic e l'arma passa in mano, senza aprire niente.
## Non decide niente: chiede alla valigetta cosa c'e (dentro) e chiama gli stessi comandi di sempre.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const POSTI := ["lunga", "media", "pistola"]   # sempre in quest'ordine: cambiando arma non saltano da un riquadro all'altro
const MISURA := Vector2(202, 96)
const STACCO := 6.0
const SOPRA := 18.0                     # il coperchio della valigetta chiusa sporge un po
const FASCIA := 24.0                   # la striscia in fondo, con il costo
var h: ValigettaHud
var posti: Array[Button] = []
var _cosa: Array[Dictionary] = []      # l'arma di ogni riquadro, come in ValigettaHud.dentro
var _no := {}                          # riquadro -> quanto manca: cliccato quando non si poteva


func vesti(hud: ValigettaHud) -> void:
	h = hud; name = "ArmiPronte"; mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(self)
	for i in 2:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.visible = false; add_child(b); posti.append(b); h.v._ridisegna(b, _disegna.bind(i))
		b.pressed.connect(_premuto.bind(i)); b.mouse_entered.connect(func() -> void: if i < _cosa.size(): h.spiega(_cosa[i])); b.mouse_exited.connect(func() -> void: if h.is_inside_tree(): h.g._refresh())


## Quanto spazio prende, sopra alla valigetta chiusa. Vuoto: ha solo quella in mano.
func riquadro(quante: int) -> Rect2: var c := h.chiusa(); return Rect2(c.position - Vector2(0, MISURA.y + SOPRA), Vector2(MISURA.x * quante + STACCO * (quante - 1), MISURA.y)) if quante > 0 else Rect2()


func segui(d: Array[Dictionary], quanto: float, dt: float) -> void:
	_cosa = d.filter(func(x: Dictionary) -> bool: return not x.mano); _cosa.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return POSTI.find(x.posto) < POSTI.find(y.posto)); visible = quanto > 0.0; modulate.a = quanto; var r := riquadro(_cosa.size())
	for i in posti.size():
		var b := posti[i]; b.visible = i < _cosa.size(); b.mouse_filter = Control.MOUSE_FILTER_STOP if quanto >= 1.0 else Control.MOUSE_FILTER_IGNORE
		if not b.visible: continue
		var scosso: float = _no.get(i, 0.0); if scosso > 0.0: _no[i] = scosso - dt * 2.5
		VestitoHud._posa(b, Rect2(r.position + Vector2(i * (MISURA.x + STACCO) + (sin(scosso * 30.0) * 5.0 * scosso if scosso > 0.0 else 0.0), 0), MISURA)); h.v._se_cambia(b, [_cosa[i], d[0], h.perche(_cosa[i]), h.numeri(_cosa[i]), b.is_hovered(), scosso > 0.0, h.v.accento(), Lingua.codice])


func _premuto(i: int) -> void:
	if i >= _cosa.size(): return
	var x := _cosa[i]; h.g._ag().ui_click()
	if x.viva: h.prendi(x)
	else: _no[i] = 1.0; h.spiega(x)


func _disegna(i: int) -> void:
	if i >= _cosa.size(): return
	var su := posti[i]; var x := _cosa[i]; var t: Dictionary = h.v.t; var a: Color = h.v.accento(); var sopra: bool = x.viva and su.is_hovered(); var luce := 1.0 if x.viva else 0.55; var chiaro := Color(t.testo, luce); var r := Rect2(Vector2.ZERO, MISURA)
	su.draw_rect(r, Color(t.fondo, 0.92)); if sopra: su.draw_rect(r, Color(a, 0.16))
	# nome, colpi e tasto
	var fine := MISURA.x - 8
	if x.dopo: su.draw_rect(Rect2(fine - 18, 6, 18, 18), Color(a, 0.18)); su.draw_rect(Rect2(fine - 18, 6, 18, 18), a, false, 1.0); T.centro(su, T.FORTE, "N", Vector2(fine - 9, 21), 16, a); fine -= 26
	var corpo := T.adatta(t.nomi, x.voce.nome, 20, 96); T.scrivi(su, t.nomi, x.voce.nome, Vector2(10, 23), corpo, chiaro); h._colpi(su, Vector2(18 + T.largo(t.nomi, x.voce.nome, corpo), 16), x)
	FotoArma.disegna(su, x.arma, Vector2(58, 50), Vector2(94, 36), 0.0, Color(luce, luce, luce))
	# i numeri, in verde o in rosso rispetto all'arma in mano
	var n := h.numeri(x); var mia := h.numeri(h.dentro()[0]); var y := 40.0
	for k in [0, 2, 3]:
		var c := Color(1, 1, 1, luce); if n[k][2] != mia[k][2]: c = Color(h.MEGLIO if n[k][2] > mia[k][2] else h.PEGGIO, luce)
		T.scrivi(su, T.TESTO, n[k][0], Vector2(114, y), 13, Color(h.v.plancia.st.grigio, luce)); T.destra(su, T.FORTE, n[k][1], Vector2(MISURA.x - 8, y), 15, c); y += 14.5
	h.striscia(su, Rect2(0, MISURA.y - FASCIA, MISURA.x, FASCIA), x, sopra)
	if sopra: su.draw_rect(r.grow(-1), a, false, 2.0)

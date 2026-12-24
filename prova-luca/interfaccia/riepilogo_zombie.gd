class_name RiepilogoZombie
extends Control
## Fine della notte: quattro numeri in alto, sotto i cinque della squadra con chi e uscito e quanti morti ha abbattuto.
## I numeri li prepara partita/partita_zombie.gd. Le carte cadono una alla volta; un clic le mostra tutte.

const MISURA := Vector2(1200, 470)
const SCHEDA := Vector2(212, 299)
var _schede: Array = []      # [riquadro di Stile.operatore, abbattuti, mira o -1]
var _numeri: Array = []      # [nome, valore]
var _t := -0.2
var _suonate := 0


func prepara(schede: Array, numeri: Array) -> void:
	_schede = schede; _numeri = numeri; custom_minimum_size = MISURA; mouse_filter = Control.MOUSE_FILTER_PASS; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _gui_input(ev: InputEvent) -> void: if ev is InputEventMouseButton and ev.pressed: _t = maxf(_t, 9.0)


func _process(dt: float) -> void:
	if not is_visible_in_tree() or get_parent_control().get_parent_control().modulate.a < 0.5: return
	_t += dt; queue_redraw()
	while _suonate < _schede.size() and _t >= 0.5 + _suonate * 0.16 + 0.24:
		var a := get_node_or_null("/root/AudioGioco"); if a != null and _t < 3.0: a.suona("mat_timbro", Vector3.INF, Vector3.INF, -8.0)
		_suonate += 1


func _draw() -> void:
	var x0 := (size.x - MISURA.x) / 2; var largo := MISURA.x / _numeri.size()
	for i in _numeri.size():
		var q := clampf((_t - i * 0.08) / 0.7, 0.0, 1.0); var x := x0 + (i + 0.5) * largo
		Stile.centro(self, Stile.TITOLI, str(roundi(_numeri[i][1] * (1.0 - pow(1.0 - q, 3)))), Vector2(x, 50), 50, Color(Stile.CHIARO, minf(1.0, q * 3))); Stile.centro(self, Stile.PIANO, _numeri[i][0], Vector2(x, 76), 17, Color(Stile.KAKI, minf(1.0, q * 3)), 3)
		if i > 0: draw_line(Vector2(x0 + i * largo, 16), Vector2(x0 + i * largo, 76), Color(1, 1, 1, 0.14), 1.0)
	var passo := MISURA.x / _schede.size(); var meglio := 0
	for s in _schede: meglio = maxi(meglio, s[1])
	for i in _schede.size():
		var k := clampf((_t - 0.5 - i * 0.16) / 0.26, 0.0, 1.0)
		if k <= 0.0: continue
		var g := 1.0 + 0.5 * pow(1.0 - k, 3); var centro := Vector2(x0 + (i + 0.5) * passo, 100 + SCHEDA.y / 2); var s: Array = _schede[i]
		draw_set_transform(centro - SCHEDA * g / 2, 0.0, Vector2.ONE * g); Stile.operatore(self, SCHEDA, s[0]); draw_set_transform(Vector2.ZERO)
		var c := Stile.ORO if s[1] == meglio and meglio > 0 else Stile.CHIARO
		Stile.centro(self, Stile.TITOLI, "%d abbattut%s" % [s[1], "o" if s[1] == 1 else "i"], Vector2(centro.x, 428), 21, Color(c, k)); Stile.centro(self, Stile.PIANO, "MIRA %d%%" % s[2] if s[2] >= 0 else "NESSUN COLPO SPARATO", Vector2(centro.x, 450), 15, Color(Stile.GRIGIO, k), 3)

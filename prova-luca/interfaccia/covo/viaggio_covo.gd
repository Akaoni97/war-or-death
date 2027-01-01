class_name ViaggioCovo
extends ViaggioComando
## Partenza e ritorno dal Covo: niente mezzo e niente cancello. La squadra corre fuori dalla porta davanti a sinistra; al ritorno rientra da li, e chi manca lascia l'elmetto al suo posto.

const PORTA := Vector3(-7.2, 0, 3.3)
const VA := {da = Vector3(0.9, 3.1, 9.4), a = Vector3(-0.7, 0.75, 0.3), fov = 34.0, poi = Vector3(-0.2, 2.5, 8.9), arriva = 2.9, dura = 2.9}
const VIENE := {da = Vector3(0.5, 3.3, 9.6), a = Vector3(0.1, 0.75, 0.3), fov = 32.0, poi = Vector3(0.1, 2.3, 8.2), arriva = 3.4, dura = 4.6}


func prepara(uber: Material, pedine: Array[Pedina], guardia: Pedina, schiera: Callable) -> void:
	_pedine = pedine; _guardia = guardia; _schiera = schiera
	for n: Node3D in [mezzo, _barra, _faro, _alone]: n.visible = false; add_child(n)
	for i in pedine.size(): var e := _ricordo(uber); e.visible = false; add_child(e); _elmetti.append(e)
	_voce.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"; add_child(_voce)


func _ripresa() -> Dictionary: return VA if stato == PARTE else VIENE
func posto(i: int) -> Vector3: return Vector3(-1.45 + 0.78 * i - (0.0 if _pedine.size() < 6 else 0.35), 0, 1.0 + 0.16 * absf(i - 2.0))
func _guida(_dt: float) -> void: pass


func riponi() -> void:
	stato = FERMO; buio = 0.0; _saltato = -1.0; _voce.stop()
	for e in _elmetti: e.visible = false
	for p in _pedine: p.visible = true; if p.posa == "kneel": p.pose("ready")


func parti() -> void:
	_comincia(PARTE, tutti()); _sedile.fill(0)
	for i in _pedine.size(): _corri(i, posto(i), PORTA + Vector3(0, 0, 0.35 * (i % 2)), 0.25 + 0.16 * i)
	passa(0.0)


func torna(quali: Array[bool]) -> void:
	_comincia(TORNA, quali); _sedile.fill(0)
	for i in _pedine.size():
		if not quali[i]: _sedile[i] = -1; _pedine[i].visible = false; _elmetti[i].position = posto(i); _elmetti[i].rotation_degrees = Vector3(0, 60.0 + 17.0 * i, 3.0); _elmetti[i].visible = true; continue
		_corri(i, PORTA + Vector3(0, 0, 0.35 * (i % 2)), posto(i), 0.2 + 0.28 * (_pedine.size() - 1 - i))
	passa(0.0)

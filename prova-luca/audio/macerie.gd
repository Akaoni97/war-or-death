extends Node

# Un solo candidato per materiale a ogni fotogramma, senza usare il RNG globale.
const VOCI := 6
const BANCA := {
	metallo = [preload("res://audio/urti/metallo0.wav"), preload("res://audio/urti/metallo1.wav"), preload("res://audio/urti/metallo2.wav"), preload("res://audio/urti/metallo3.wav")],
	legno = [preload("res://audio/urti/legno0.wav"), preload("res://audio/urti/legno1.wav"), preload("res://audio/urti/legno2.wav"), preload("res://audio/urti/legno3.wav")],
	pietra = [preload("res://audio/urti/pietra0.wav"), preload("res://audio/urti/pietra1.wav"), preload("res://audio/urti/pietra2.wav"), preload("res://audio/urti/pietra3.wav")],
	vetro = [preload("res://audio/urti/vetro0.wav"), preload("res://audio/urti/vetro1.wav"), preload("res://audio/urti/vetro2.wav"), preload("res://audio/urti/vetro3.wav")],
	ghiaia = [preload("res://audio/urti/ghiaia0.wav"), preload("res://audio/urti/ghiaia1.wav"), preload("res://audio/urti/ghiaia2.wav")]
}
var lettori: Array[AudioStreamPlayer] = []
var _coda := {}
var _pausa := {}
var _indice := {}

func _ready() -> void:
	for i in VOCI:
		var p := AudioStreamPlayer.new()
		add_child(p)
		lettori.append(p)

func pulisci() -> void:
	for p in lettori: p.stop()
	_coda.clear()
	_pausa.clear()
	_indice.clear()

func urto(tipo: String, fondo: String, pos: Vector3, forza: float, misura: float, centro: Vector3, nome: String, conteggio: Dictionary) -> void:
	if forza <= 0.7 or _pausa.get(tipo, 0.0) > 0.0: return
	var intensita := clampf(log(forza / 0.7) / log(10.0), 0.0, 1.0)
	var db := -8.0 - 20.0 * (1.0 - intensita) + clampf(linear_to_db(maxf(misura, 0.01) / 0.20) * 0.55, -9.0, 2.0)
	db -= minf(24.0, pos.distance_to(centro) * 0.72)
	if tipo in ["pietra", "ceramica"]: db -= 3.0
	if fondo == "sacco": db -= 10.0
	if db < -36.0 or (_coda.has(tipo) and _coda[tipo].db >= db): return
	_coda[tipo] = {tipo=tipo, fondo=fondo, pos=pos, db=db, forte=intensita > 0.66, nome=nome, conti=conteggio}

func _lato(pos: Vector3) -> String:
	var cam := get_viewport().get_camera_3d()
	if cam != null and not cam.is_position_behind(pos):
		var x := cam.unproject_position(pos).x / maxf(1.0, get_viewport().get_visible_rect().size.x)
		var lato := "Lato %d" % clampi(roundi((x - 0.5) * 5.0), -2, 2)
		if AudioServer.get_bus_index(lato) >= 0: return lato
	return "Effetti"

func _voce(tipo: String, db: float, bus: String, forte: bool) -> bool:
	for p in lettori:
		if p.playing: continue
		var i: int = _indice.get(tipo, 0)
		var campioni: Array = BANCA[tipo]
		if tipo == "ghiaia": p.stream = campioni[i % 3]
		else: p.stream = campioni[(2 if forte else 0) + i % 2]
		_indice[tipo] = i + 1
		p.volume_db = db
		p.bus = bus
		p.play()
		return true
	return false

func _process(dt: float) -> void:
	for k in _pausa: _pausa[k] -= dt
	if _coda.is_empty(): return
	var eventi := _coda.values()
	_coda.clear()
	eventi.sort_custom(func(a, b): return a.db > b.db)
	var strati := []
	for e in eventi.slice(0, 3):
		var bus := _lato(e.pos)
		var base: String = "pietra" if e.tipo == "ceramica" else e.tipo
		if not _voce(base, e.db, bus, e.forte): break
		e.conti[e.nome] = e.conti.get(e.nome, 0) + 1
		_pausa[e.tipo] = 0.105 if base == "pietra" else 0.075
		if e.fondo == "sacco": continue
		var risposta: String = "pietra" if e.fondo in ["muro", "ceramica"] else e.fondo
		if e.tipo == "ceramica": risposta = "vetro"
		elif risposta == base and base == "pietra": risposta = "ghiaia"
		if risposta != base and BANCA.has(risposta) and e.db > -23.0:
			strati.append([risposta, e.db - 7.0, bus])
	for s in strati.slice(0, 2): _voce(s[0], s[1], s[2], false)

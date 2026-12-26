class_name SchermataOpzioni
extends SchermataModalita
## Opzioni: la console. Due cursori con le spie del volume, che si muovono col suono vero, due levette ON/OFF, schermo intero, voci, FPS e grafica.
## Legge e scrive direttamente dove stanno le scelte (Musica, AudioGioco): se si girano le manopole della radio, qui si muove tutto da solo.

const RIGA := [342.0, 502.0]
const X0 := 1000.0
const LUNGO := 480.0
const NOMI_RIGA := [["MUSICA", "Menu e canzoni"], ["EFFETTI", "Spari, passi, radio"]]

var cursori: Array[HSlider] = []
var levette: Array[Button] = []
var _pezzi := {}
var _visto := []
var _picco := [0.0, 0.0]
var _trilla := 0.0


static func voci(fps: Callable) -> Array: return [["FPS E GRAFICA", fps, false], ["Schermo intero", Callable(), false], ["Voci degli operatori", Callable(), false]]


func _mu() -> Node: return get_node("/root/Musica")
func _volume(i: int) -> float: return _mu().volume if i == 0 else (_ag().volume if _ag() else 0.0)
func _muto(i: int) -> bool: return _mu().muto if i == 0 else (_ag().muto if _ag() else false)
func _lingua() -> String: return _ag().voci.lingua if _ag() else "no"


func metti_volume(i: int, v: float) -> void:
	if i == 0: _mu().set_volume(v)
	elif _ag(): _ag().set_volume(v)


func leva(i: int) -> void:
	if i == 0: _mu().set_muto(not _mu().muto)
	elif _ag(): _ag().set_muto(not _ag().muto)
	_suona("mat_cassa_gancio_1", -6.0)


func _finestra(_mappa: Mappa) -> void:
	viva.disable_3d = true; viva.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_voci[1][1] = func() -> void: _mu().set_schermo_intero(not _mu().schermo_intero())
	_voci[2][1] = func() -> void: if _ag(): var l: Array = _ag().voci.LINGUE.keys(); _ag().set_voci(l[(l.find(_lingua()) + 1) % l.size()]); _ag().voci.a_caso()
	for n in ["cursore", "leva_su", "leva_giu"]: _pezzi[n] = load("res://interfaccia/schermate/immagini/pezzo_%s.webp" % n)
	var file_ := []; for i in 2: file_.append(Vector4(X0 - CENTRO.x, RIGA[i] + 20 - CENTRO.y, LUNGO, 28))
	_mat.set_shader_parameter("fila", file_)


func apri(da_zero: bool, tastiera := true) -> void:
	var vuoto := PlaceholderTexture2D.new(); vuoto.size = Vector2.ONE
	for i in 2:
		var c := HSlider.new(); c.max_value = 100; c.step = 5; c.set_value_no_signal(_volume(i) * 100.0); c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for s in ["grabber", "grabber_highlight", "grabber_disabled", "tick"]: c.add_theme_icon_override(s, vuoto)
		for s in ["slider", "grabber_area", "grabber_area_highlight"]: c.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		c.value_changed.connect(func(v: float) -> void: metti_volume(i, v / 100.0); _tacca(i)); c.mouse_entered.connect(c.grab_focus); c.focus_entered.connect(func() -> void: acceso = -1 - i); add_child(c); cursori.append(c)
		var b := _bottone(100 + i, "%s ON/OFF" % NOMI_RIGA[i][0], false, false); for q in b.pressed.get_connections(): b.pressed.disconnect(q.callable)
		b.pressed.connect(leva.bind(i)); levette.append(b)
	super(da_zero, tastiera)


## Uno scatto a ogni tacca; gli effetti fanno sentire quanto forte sono.
func _tacca(i: int) -> void: if _t - _trilla > 0.05: _trilla = _t; _suona("ui_hover" if i == 0 else "radio_click", -8.0)


## La spia dello schermo intero resta accesa a mezza luce finche e attivo.
func _quanto(i: int) -> float: return 1.0 if i == acceso else (0.5 if i == 1 and _mu().schermo_intero() else 0.0)


func etichetta(i: int) -> Array:
	match i:
		0: return ["FPS E GRAFICA", "Limite FPS, ombre, nitidezza: per i PC più lenti"]
		1: return ["SCHERMO INTERO", "Acceso" if _mu().schermo_intero() else "Spento"]
	return ["VOCI: %s" % (_ag().voci.LINGUE[_lingua()].to_upper() if _ag() else ""), "Premi per cambiarle e sentirle"]


func _scrivi_altro() -> void:
	for i in 2:
		var y: float = RIGA[i]; var c := CREMA if not _muto(i) else Color(0.60, 0.56, 0.48); _testo("T", NOMI_RIGA[i][0], 782, y + 50, 25, c, -1, 190); _testo("P", NOMI_RIGA[i][1], 782, y + 86, 13, GRIGIA, -1, 190)
		_testo("T", "%d%%" % roundi(_volume(i) * 100.0) if not _muto(i) else "MUTO", 1578, y + 65, 22, [ARANCIO, Color(0.62, 1.0, 0.40)][i] if not _muto(i) else Color(1.0, 0.36, 0.26), 0, 92)
		_testo("P", "ON", 1762, y + 40, 13, CREMA if not _muto(i) else GRIGIA.darkened(0.4), -1, 40); _testo("P", "OFF", 1762, y + 92, 13, CREMA if _muto(i) else GRIGIA.darkened(0.4), -1, 40)
		_pezzo("cursore", Vector2(X0 + LUNGO * _volume(i), y + 88), Vector2(60, 84), 1.18 if acceso == -1 - i else 1.0); _pezzo("leva_giu" if _muto(i) else "leva_su", Vector2(1726, y + 65 + (16 if _muto(i) else -16)), Vector2(48, 80) * 1.1, 1.2 if acceso == 100 + i else 1.0)
	_testo("T", "TASTO M", 772, 858, 17, ARANCIO, -1, 150); _testo("P", "in partita: effetti muti", 930, 858, 14, GRIGIA, -1, 540); _testo("P", "Le scelte restano salvate. La canzone del menu sfuma quando comincia la partita.", 772, 900, 13, GRIGIA, -1, 700)


func _pezzo(n: String, c: Vector2, m: Vector2, luce: float) -> void:
	var kt := _scritte.get_meta("k", 1.0) as float; _scritte.draw_texture_rect(_pezzi[n], Rect2((c - m * 0.5 - QUADRO.position) * kt, m * kt), false, Color(luce, luce, luce))


func _process(dt: float) -> void:
	super(dt); if cursori.is_empty(): return
	for i in 2:
		cursori[i].set_value_no_signal(_volume(i) * 100.0); _metti(cursori[i], Rect2(X0, RIGA[i] + 46, LUNGO, 80)); _metti(levette[i], Rect2(1672, RIGA[i] + 8, 128, 114))
	var ora := [_volume(0), _volume(1), _muto(0), _muto(1), _lingua(), _mu().schermo_intero(), acceso]; if ora != _visto: _visto = ora; riscrivi()


func _metti(c: Control, r: Rect2) -> void: var a := punto(r.position, RILIEVO_TASTO); c.position = a; c.size = punto(r.end, RILIEVO_TASTO) - a


func _scena(dt: float, luci: PackedFloat32Array) -> void:
	for i in 2:
		var bus := AudioServer.get_bus_index(["Musica", "Effetti"][i]); var p := 0.0 if bus < 0 or _muto(i) else clampf(inverse_lerp(-34.0, -6.0, maxf(AudioServer.get_bus_peak_volume_left_db(bus, 0), AudioServer.get_bus_peak_volume_right_db(bus, 0))), 0.0, 1.0)
		_picco[i] = maxf(p, _picco[i] - dt * 1.8); luci[4 + i] = 0.0 if _muto(i) else 0.62 + 0.55 * _picco[i]
	_mat.set_shader_parameter("livello", Vector2(0.0 if _muto(0) else maxf(_volume(0), 0.001), 0.0 if _muto(1) else maxf(_volume(1), 0.001)))

class_name RadioMenu
extends Control
## La radio da campo del menu, in 3D vero (Nicholas, 24/12/2026: quella di prima, disegnata, sembrava uno sticker).
## Segue il mouse, i sei tasti si premono, due manopole sono il volume di musica ed effetti, la levetta spegne la musica,
## quella grande cerca le frequenze: su ogni canale c'e una scena diversa dietro al menu. Anche il microfono risponde.
## Vive in un mondo suo, sopra il Magazzino. I tasti restano bottoni veri: mouse, frecce e Invio come prima. Pezzi: strumenti/radio.py.

signal sintonizzata(canale: int)          # 0, 1, 2... la scena da mostrare

const AMBRA := Color(1.0, 0.56, 0.16)
const CANALI := [36.4, 47.9, 62.5, 79.1]  # uno per scena di SceneMenu
const NOMI := ["IMBOSCATA", "IRRUZIONE", "ALLE SPALLE", "AGGUATO"]
const TASTO_Y := 0.248                    # centro del primo tasto
const PASSO := 0.129                      # sei tasti (SVILUPPATORI, Luca 26/12/2026), appena piu bassi di quando erano cinque
const TASTO := Vector3(0.415, 0.042, 0.030)
const BASSO := 0.86                       # quanto sono schiacciati: 1 con cinque tasti
const GRANDE := Vector3(0.375, 0.70, 0.216)
const MUSICA := Vector3(0.055, -0.69, 0.216)
const EFFETTI := Vector3(0.250, -0.69, 0.216)
const LEVA := Vector3(0.405, -0.69, 0.222)
const CORNETTA := Vector3(-0.592, 0.30, 0.03)
const POSA := Vector2(13.0, -3.0)         # gradi: girata verso il centro dello schermo
const LARGA := 0.69                       # larghezza del riquadro rispetto all'altezza

var placche: Array[Button] = []
var zone := {}                            # nome -> Control sopra manopole, levetta e microfono
var schermo := RadioSchermo.new()
var buio := 0.0                           # 0 si recita, 1 nero dietro: la radio si abbassa con la stanza
var freq := 47.9

var _vista := SubViewport.new()
var _foto := TextureRect.new()
var _aria_luce := -1.0                    # ultima luce d'ambiente scritta nel cielo della radio
var _cam := Camera3D.new()
var _corpo := Node3D.new()
var _tasti := []                          # {nodo, scritta, bordo, spia, fuoco, giu, nome, riga}
var _pezzi := {}
var _mat := ShaderMaterial.new()
var _luce := OmniLight3D.new()
var _faro := SpotLight3D.new()
var _aria := Environment.new()
var _antenna := Node3D.new()
var _t := 0.0
var _gira := Vector2.ZERO
var _scossa := 0.0
var _gracchio := 8.0
var _canale := 1
var _mostra := 0.0                        # secondi in cui lo schermo parla di una manopola
var _presa := ""                          # manopola in mano
var _sopra := ""


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")
func _musica() -> Node: return get_node_or_null("/root/Musica")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE; _mat.shader = preload("res://interfaccia/radio.gdshader")
	var ombra := TextureRect.new(); var g := Gradient.new(); g.colors = PackedColorArray([Color(0, 0, 0, 0.78), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0)]); g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var gt := GradientTexture2D.new(); gt.gradient = g; ombra.texture = gt; ombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ombra.mouse_filter = Control.MOUSE_FILTER_IGNORE; ombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(ombra)
	_vista.own_world_3d = true; _vista.transparent_bg = true; _vista.msaa_3d = Viewport.MSAA_4X; _vista.handle_input_locally = false; add_child(_vista)
	_foto.texture = _vista.get_texture(); _foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _foto.mouse_filter = Control.MOUSE_FILTER_IGNORE; _foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(_foto)
	_mondo(); _costruisci()


func _mondo() -> void:
	var cielo := ProceduralSkyMaterial.new(); cielo.sky_top_color = Color(0.10, 0.13, 0.20); cielo.sky_horizon_color = Color(0.62, 0.50, 0.38); cielo.ground_horizon_color = Color(0.20, 0.15, 0.11); cielo.ground_bottom_color = Color(0.015, 0.015, 0.02); cielo.sky_curve = 0.35; cielo.sun_angle_max = 0.0
	var sky := Sky.new(); sky.sky_material = cielo; sky.radiance_size = Sky.RADIANCE_SIZE_128; _aria.sky = sky; _aria.background_mode = Environment.BG_CLEAR_COLOR
	_aria.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; _aria.ambient_light_energy = 0.55; _aria.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; _aria.tonemap_mode = Environment.TONE_MAPPER_ACES; _aria.tonemap_exposure = 1.25
	var we := WorldEnvironment.new(); we.environment = _aria; _vista.add_child(we)
	_faro.position = Vector3(-1.5, 2.1, 2.4); _faro.light_color = Color(1.0, 0.84, 0.64); _faro.light_energy = 9.0; _faro.spot_range = 7.0; _faro.spot_angle = 34.0; _faro.shadow_enabled = true; _faro.shadow_blur = 1.6; _vista.add_child(_faro); _faro.look_at_from_position(_faro.position, Vector3(0, 0.05, 0))
	var taglio := OmniLight3D.new(); taglio.position = Vector3(1.5, 0.5, 0.35); taglio.light_color = Color(0.45, 0.65, 1.0); taglio.light_energy = 2.6; taglio.omni_range = 3.4; _vista.add_child(taglio)   # il freddo del magazzino, da destra
	_luce.light_color = AMBRA; _luce.omni_range = 0.55; _luce.omni_attenuation = 1.2; _luce.light_specular = 0.8; _corpo.add_child(_luce)
	_cam.fov = 26.0; _vista.add_child(_cam); _vista.add_child(_corpo)


func _pezzo(nome: String, dove: Vector3, padre: Node3D = _corpo, mat: Material = _mat) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = load("res://mappe/modelli/r_%s_m.res" % nome); n.material_override = mat; n.position = dove; padre.add_child(n); return n


func _lampada(c: Color, forza: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c * 0.25; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = forza; m.roughness = 0.3; return m


## Scritte in rilievo vere, non disegnate.
func _scritta(t: String, alta: float, spessa: float, dove: Vector3, m: Material, padre: Node3D = _corpo, dove_sta := HORIZONTAL_ALIGNMENT_CENTER) -> MeshInstance3D:
	var tm := TextMesh.new(); tm.text = Lingua.t(t); tm.font = Stile.TITOLI; tm.font_size = 48; tm.pixel_size = alta / 48.0; tm.depth = spessa; tm.curve_step = 1.2; tm.horizontal_alignment = dove_sta
	var n := MeshInstance3D.new(); n.mesh = tm; n.material_override = m; n.position = dove; n.set_meta("_lingua_orig_mesh", t); padre.add_child(n); return n


func _tinta(c: Color, metallo: float, ruvido: float) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.metallic = metallo; m.roughness = ruvido; return m


func _costruisci() -> void:
	_pezzo("corpo", Vector3.ZERO); _pezzo("stemma", Vector3(-0.295, 0.715, 0.222))
	_scritta("WAR OR DEATH", 0.106, 0.022, Vector3(0, 0.442, 0.222), _tinta(Color(0.82, 0.78, 0.68), 0.45, 0.38))
	_scritta("TACTICAL SQUAD WARFARE", 0.036, 0.006, Vector3(0, 0.374, 0.220), _tinta(Color(0.80, 0.44, 0.13), 0.1, 0.6))
	var chiara := _tinta(Color(0.62, 0.58, 0.44), 0.0, 0.7)
	for s in [["MUSICA", MUSICA + Vector3(0, -0.118, 0)], ["EFFETTI", EFFETTI + Vector3(0, -0.118, 0)], ["ON", LEVA + Vector3(0, 0.068, -0.006)], ["OFF", LEVA + Vector3(0, -0.068, -0.006)], ["WD-07", Vector3(-0.245, -0.846, 0.212)], ["SINTONIA", GRANDE + Vector3(0, -0.108, -0.002)]]: _scritta(s[0], 0.027, 0.003, s[1], chiara)
	for k in [["sintonia", GRANDE, 1.12], ["musica", MUSICA, 1.0], ["effetti", EFFETTI, 1.0]]: _pezzi[k[0]] = _pezzo("manopola", k[1]); _pezzi[k[0]].scale = Vector3(k[2], k[2], 1.0)
	for i in 11:   # tacche intorno ai volumi
		var a := deg_to_rad(225.0 - i * 27.0)
		for c in [MUSICA, EFFETTI]: var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.013, 0.0035, 0.003); q.mesh = b; q.material_override = chiara; q.position = c + Vector3(cos(a), sin(a), 0) * 0.099 - Vector3(0, 0, 0.004); q.rotation.z = a; _corpo.add_child(q)
	_pezzi.leva = _pezzo("leva", LEVA); _pezzi.pwr = _pezzo("spia", Vector3(0.405, -0.815, 0.214), _corpo, _lampada(Color(1.0, 0.10, 0.04), 2.0))
	_pezzi.cornetta = _pezzo("cornetta", CORNETTA); _cavo()
	_antenna.position = Vector3(0.33, 0.98, -0.02); _corpo.add_child(_antenna)
	var asta := MeshInstance3D.new(); var cil := CylinderMesh.new(); cil.bottom_radius = 0.014; cil.top_radius = 0.006; cil.height = 1.3; cil.radial_segments = 10; cil.rings = 1; asta.mesh = cil; asta.position.y = 0.65; asta.material_override = _tinta(Color(0.03, 0.03, 0.032), 0.2, 0.5); _antenna.add_child(asta)
	# schermo: disegnato a parte, acceso, dietro un vetro lucido
	var sv := SubViewport.new(); sv.size = Vector2i(RadioSchermo.MISURA); sv.disable_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.add_child(schermo); add_child(sv); _pezzi.sv = sv
	var vetro := StandardMaterial3D.new(); vetro.albedo_color = Color(0.01, 0.01, 0.01); vetro.roughness = 0.12; vetro.emission_enabled = true; vetro.emission = Color.BLACK; vetro.emission_operator = BaseMaterial3D.EMISSION_OP_ADD; vetro.emission_texture = sv.get_texture(); vetro.emission_energy_multiplier = 1.5
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.392, 0.223); q.mesh = qm; q.material_override = vetro; q.position = Vector3(0.09, 0.70, 0.204); _corpo.add_child(q)
	for k in ["sintonia", "musica", "effetti", "leva", "cornetta"]: _zona(k)


## Il filo a molla del microfono: un tubicino avvolto lungo una curva.
func _cavo() -> void:
	var c := Curve3D.new(); c.add_point(Vector3(-0.592, 0.10, 0.02), Vector3.ZERO, Vector3(-0.03, -0.55, 0.06)); c.add_point(Vector3(-0.505, -0.60, 0.04), Vector3(-0.17, -0.42, 0.04), Vector3.ZERO)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var giri := 46; var n := giri * 11; var l := c.get_baked_length(); var centri := PackedVector3Array(); var lati := 6
	for i in n + 1:
		var d := l * i / n; var p := c.sample_baked(d); var v := (c.sample_baked(minf(d + 0.01, l)) - c.sample_baked(maxf(d - 0.01, 0))).normalized(); var x := v.cross(Vector3.BACK).normalized(); var a := TAU * giri * i / n
		centri.append(p + (x * cos(a) + v.cross(x) * sin(a)) * 0.021 * smoothstep(0.0, 0.05, d) * smoothstep(0.0, 0.05, l - d))
	for i in n + 1:
		var v := (centri[mini(i + 1, n)] - centri[maxi(i - 1, 0)]).normalized(); var x := v.cross(Vector3.BACK).normalized(); var y := v.cross(x)
		for k in lati: var a := TAU * k / lati; var o := x * cos(a) + y * sin(a); st.set_normal(o); st.add_vertex(centri[i] + o * 0.0068)
	for i in n: for k in lati: var a := i * lati + k; var b := i * lati + (k + 1) % lati; for j in [a, a + lati, b, b, a + lati, b + lati]: st.add_index(j)
	var m := _tinta(Color(0.028, 0.028, 0.030), 0.0, 0.45); m.cull_mode = BaseMaterial3D.CULL_DISABLED; var q := MeshInstance3D.new(); q.mesh = st.commit(); q.material_override = m; _corpo.add_child(q)


## Un tasto in piu. riga: cosa scrive lo schermo quando e scelto.
func aggiungi(nome: String, riga: String, f: Callable) -> Button:
	var i := placche.size(); var n := Node3D.new(); n.position = Vector3(0, TASTO_Y - i * PASSO, 0.216); _corpo.add_child(n); _pezzo("tasto", Vector3.ZERO, n).scale.y = BASSO
	var scritta := StandardMaterial3D.new(); scritta.albedo_color = Color(0.70, 0.66, 0.54); scritta.roughness = 0.6; scritta.emission_enabled = true; scritta.emission = AMBRA; scritta.emission_energy_multiplier = 0.0
	_scritta(nome.to_upper(), 0.058 * minf(1.0, 14.5 / nome.length()), 0.006, Vector3(-0.315, 0.0, 0.031), scritta, n, HORIZONTAL_ALIGNMENT_LEFT)
	var bordo := _lampada(Color(1.0, 0.36, 0.06), 0.0); var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.842, 0.125 * BASSO, 0.006); q.mesh = b; q.material_override = bordo; q.position = Vector3(0, n.position.y, 0.188); _corpo.add_child(q)
	var spia := _lampada(Color(1.0, 0.30, 0.06), 0.1); _pezzo("spia", Vector3(0.355, 0, 0.034), n, spia)
	_tasti.append({nodo = n, scritta = scritta, bordo = bordo, spia = spia, fuoco = 0.0, giu = 0.0, nome = nome.to_upper(), riga = riga})
	var p := Button.new(); p.text = nome; p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND   # si vede il tasto in 3D: il testo resta per le prove e per chi legge lo schermo
	for s in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]: p.add_theme_color_override(s, Color(0, 0, 0, 0))
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: p.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	p.mouse_entered.connect(func() -> void: if _presa == "": p.grab_focus())
	p.focus_entered.connect(func() -> void: _mostra = 0.0; if _ag(): _ag().ui_hover())
	p.pressed.connect(func() -> void:
		if not p.button_pressed: _tasti[i].giu = maxf(_tasti[i].giu, 1.0)
		if _ag(): _ag().suona("radio_click", Vector3.INF, Vector3.INF, -4.0); _ag().ui_click()
		f.call())
	add_child(p); placche.append(p)
	for k in placche.size(): placche[k].focus_neighbor_top = placche[k].get_path_to(placche[maxi(k - 1, 0)]); placche[k].focus_neighbor_bottom = placche[k].get_path_to(placche[mini(k + 1, placche.size() - 1)])
	return p


func scelto() -> int:
	for i in placche.size(): if placche[i].has_focus(): return i
	return -1


# --- manopole, levetta, microfono

func _zona(k: String) -> void:
	var z := Control.new(); z.mouse_filter = Control.MOUSE_FILTER_STOP; z.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if k in ["leva", "cornetta"] else Control.CURSOR_HSIZE
	z.tooltip_text = {sintonia = "Cerca una frequenza: trascina o rotella", musica = "Volume musica: trascina o rotella", effetti = "Volume effetti: trascina o rotella", leva = "Accende e spegne la musica", cornetta = "Chiama la squadra"}[k]
	z.gui_input.connect(func(ev: InputEvent) -> void: _tocca(k, ev)); z.mouse_entered.connect(func() -> void: _sopra = k); z.mouse_exited.connect(func() -> void: if _sopra == k: _sopra = "")
	zone[k] = z; add_child(z)


func _tocca(k: String, ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if k in ["leva", "cornetta"]:
				if ev.pressed: (leva if k == "leva" else chiama).call()
			else:
				_presa = k if ev.pressed else ""
				if ev.pressed: ruota(k, 0.0)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP: ruota(k, 0.04)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN: ruota(k, -0.04)
		zone[k].accept_event()
	elif ev is InputEventMouseMotion and _presa == k: ruota(k, (ev.relative.x - ev.relative.y) * 0.0035)


func volume(k: String) -> float: var n := _musica() if k == "musica" else _ag(); return n.volume if n else 0.5


## quanto: in giri della corsa, 1 = da zero al massimo.
func ruota(k: String, quanto: float) -> void:
	if k in ["leva", "cornetta"]: return
	if k == "sintonia": _cerca(quanto); return
	var prima := volume(k); var v := clampf(prima + quanto, 0.0, 1.0); var n := _musica() if k == "musica" else _ag()
	if n and quanto != 0.0: n.set_volume(v)
	if _ag() and roundi(v * 20.0) != roundi(prima * 20.0): _ag().suona("radio_click", Vector3.INF, Vector3.INF, -16.0)
	_mostra = 1.6; schermo.titolo = "MUSICA  %d" % roundi(v * 100) if k == "musica" else "EFFETTI  %d" % roundi(v * 100); schermo.barra = v


func _cerca(quanto: float) -> void:
	freq = clampf(freq + quanto * 40.0, 30.0, 88.0); var c := -1
	for i in CANALI.size(): if absf(freq - CANALI[i]) < 1.1: c = i
	if c >= 0 and _presa == "": freq = CANALI[c]   # con la rotella ci si ferma sopra
	_mostra = 2.5; schermo.barra = -1.0; schermo.titolo = NOMI[c] if c >= 0 else "RICERCA..."; schermo.riga = "Trasmissione dal Settore 7" if c >= 0 else "Gira ancora: quattro canali attivi"
	if c == _canale: return
	_canale = c; if c < 0: if _ag(): _ag().suona("radio_statica", Vector3.INF, Vector3.INF, -16.0, 0.10)
	if c >= 0: _aggancia(c)


## La scena dietro e cambiata da sola: la manopola la insegue, se nessuno la tiene.
func segui(c: int) -> void:
	if _presa != "" or c == _canale and absf(freq - CANALI[c]) < 0.05: return
	_canale = c; create_tween().tween_property(self, "freq", CANALI[c], 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _aggancia(c: int) -> void:
	_scossa = 0.5; if _ag(): _ag().suona("radio_click"); _ag().voci.a_caso(-7.0)
	sintonizzata.emit(c)


func leva() -> void:
	var m := _musica(); if m == null: return
	m.set_muto(not m.muto); if _ag(): _ag().suona("radio_click")
	_mostra = 1.6; schermo.barra = -1.0; schermo.titolo = "MUSICA OFF" if m.muto else "MUSICA ON"; schermo.riga = "Levetta su: accesa"


func chiama() -> void:
	_scossa = 0.6; _mostra = 2.4; schermo.barra = -1.0; schermo.titolo = "IN ASCOLTO"; schermo.riga = ["Squadra pronta, passo.", "Vi riceviamo forte e chiaro.", "In posizione, attendiamo ordini."].pick_random()
	if _ag(): _ag().suona("radio_statica", Vector3.INF, Vector3.INF, -12.0); _ag().voci.a_caso(-4.0)


# --- ogni istante

func _process(dt: float) -> void:
	var si := is_visible_in_tree(); _vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED; _pezzi.sv.render_target_update_mode = _vista.render_target_update_mode
	if not si or size.x < 2.0: return
	_t += dt; _mostra = maxf(_mostra - dt, 0.0); _scossa = maxf(_scossa - dt, 0.0); _gracchio -= dt
	if _presa != "" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and DisplayServer.get_name() != "headless": _presa = ""
	if _gracchio <= 0.0:   # ogni tanto gracchia da sola, sotto la musica
		_gracchio = randf_range(10.0, 18.0); _scossa = 0.45; if _ag(): _ag().suona("radio_statica", Vector3.INF, Vector3.INF, -19.0, 0.10)
	var s := clampf(_scossa / 0.45, 0.0, 1.0); var piano := 1.0 - exp(-dt * 6.0)
	# segue il mouse, e respira anche se il mouse sta fermo
	var m := ((get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size) * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	_gira = _gira.lerp(Vector2(m.x * 11.0 + sin(_t * 0.5) * 0.9, m.y * 6.0 + sin(_t * 0.37 + 1.0) * 0.6), piano * 0.6)
	_corpo.rotation_degrees = Vector3(POSA.y + _gira.y, POSA.x + _gira.x, 1.6 + sin(_t * 0.31) * 0.25 + sin(_t * 71.0) * 0.18 * s); _antenna.rotation_degrees = Vector3(sin(_t * 0.9) * 0.8 - _gira.y * 0.3, 0, sin(_t * 0.7) * 1.1 + sin(_t * 23.0) * 1.2 * s)
	_pezzi.cornetta.rotation_degrees.z = sin(_t * 0.6) * 0.5 + sin(_t * 60.0) * 1.2 * s
	_faro.light_energy = 9.0 * lerpf(1.0, 0.62, buio)
	# La luce d'ambiente cambia solo con la dissolvenza: riscriverla sempre
	# rifaceva calcolare i riflessi del cielo della radio a ogni fotogramma.
	var luce_aria := 0.55 * lerpf(1.0, 0.6, buio)
	if not is_equal_approx(luce_aria, _aria_luce):
		_aria_luce = luce_aria
		_aria.ambient_light_energy = luce_aria
	var qui := scelto(); if qui < 0 and _ultimo >= 0: qui = _ultimo
	_ultimo = qui
	for i in _tasti.size():
		var t: Dictionary = _tasti[i]; t.fuoco = move_toward(t.fuoco, 1.0 if i == qui else 0.0, dt * 7.0); t.giu = move_toward(t.giu, 1.0 if placche[i].button_pressed else 0.0, dt * (22.0 if placche[i].button_pressed else 7.0))
		t.nodo.position.z = 0.216 + 0.006 * t.fuoco - 0.024 * t.giu; t.bordo.emission_energy_multiplier = 1.15 * t.fuoco + 0.9 * t.giu; t.scritta.emission_energy_multiplier = 0.85 * t.fuoco; t.spia.emission_energy_multiplier = 0.12 + 3.2 * t.fuoco
	if qui >= 0: _luce.position = _luce.position.lerp(Vector3(-0.05, _tasti[qui].nodo.position.y - 0.02, 0.36), 1.0 - exp(-dt * 16.0))
	_luce.light_energy = 0.50 * (0.94 + 0.06 * sin(_t * 2.1)) if qui >= 0 else 0.0
	_pezzi.sintonia.rotation.z = -deg_to_rad((freq - 59.0) * 9.0)
	for k in ["musica", "effetti"]: _pezzi[k].rotation.z = deg_to_rad(135.0 - 270.0 * volume(k))
	var acceso: bool = _musica() == null or not _musica().muto; _pezzi.leva.rotation.x = lerpf(_pezzi.leva.rotation.x, deg_to_rad(-30.0 if acceso else 30.0), piano * 2.0); _pezzi.pwr.material_override.emission_energy_multiplier = (1.4 + 0.9 * sin(_t * 2.6) + s) if acceso else 0.1
	var segnale := 0.0
	for c: float in CANALI: segnale = maxf(segnale, clampf(1.0 - absf(freq - c) / 2.6, 0.0, 1.0))
	schermo.freq = freq; schermo.canale = _canale + 1; schermo.segnale = lerpf(schermo.segnale, segnale, piano); schermo.disturbo = s
	if _mostra <= 0.0 and qui >= 0: schermo.titolo = _tasti[qui].nome; schermo.riga = _tasti[qui].riga; schermo.barra = -1.0
	_posa()

var _ultimo := 0


## Bottoni e zone invisibili stanno sempre esattamente sopra i pezzi, comunque sia girata la radio.
func _posa() -> void:
	var pixel := Vector2i((size * minf(get_viewport().get_screen_transform().get_scale().y, 1.6)).max(Vector2(8, 8)))
	if _vista.size != pixel: _vista.size = pixel
	_cam.position = Vector3(-0.035, 0.035, 4.50); _cam.look_at(Vector3(-0.035, 0.035, 0))
	for i in placche.size(): var r := _sullo_schermo(_tasti[i].nodo.position, TASTO).grow_individual(0, -2.5, 0, -2.5); placche[i].position = r.position; placche[i].size = r.size
	for z in [["sintonia", GRANDE, Vector3(0.088, 0.088, 0.05)], ["musica", MUSICA, Vector3(0.082, 0.082, 0.05)], ["effetti", EFFETTI, Vector3(0.082, 0.082, 0.05)], ["leva", LEVA, Vector3(0.042, 0.06, 0.05)], ["cornetta", CORNETTA, Vector3(0.05, 0.19, 0.08)]]: var r := _sullo_schermo(z[1], z[2]); zone[z[0]].position = r.position; zone[z[0]].size = r.size


func _sullo_schermo(centro: Vector3, mezza: Vector3) -> Rect2:
	var r := Rect2(); var primo := true; var k := size / Vector2(_vista.size)
	for v in 8:
		var p := _cam.unproject_position(_corpo.transform * (centro + mezza * Vector3(1 if v & 1 else -1, 1 if v & 2 else -1, 1 if v & 4 else 0))) * k
		if primo: r = Rect2(p, Vector2.ZERO); primo = false
		else: r = r.expand(p)
	return r


## Riempie il lato sinistro, alta quanto lo schermo meno la fascia in fondo.
func disponi(schermo_intero: Vector2, fondo: float) -> void: position = Vector2.ZERO; size = Vector2((schermo_intero.y - fondo) * LARGA, schermo_intero.y - fondo); _posa()

class_name SelezioneSquadra
extends ColorRect
## Prima della partita, concetto B scelto da Nicholas (26/12/2026): la squadra vera
## in 3D nel diorama del Magazzino, il dossier dell'operatore guardato a destra,
## il roster dei tredici sotto. Click su un operatore = entra nel primo posto libero;
## click su chi e gia in squadra = esce; un altro dello stesso ramo (Libreria.RAMI) prende il suo posto. Click sull'arma sotto il posto = ARMERIA.
## Si parte a squadra piena. Funzioni e numeri sono quelli di prima.

signal pronta
signal indietro

const QUADRO := Vector2(1600, 900)
const POSTO := Vector2(192, 48)        # targhetta del posto, sotto il diorama
const ARMA := Vector2(192, 42)         # la sua arma, sotto la targhetta
const CARTA := Vector2(111, 208)       # un operatore del roster: tredici in fila
const FERRO := Vector2(106, 26)        # sopra ogni posto, in fondo al diorama: con cosa mena da vicino (Arsenale.DI_SERIE)
const LAME := {-1: ["COLTELLO", preload("res://interfaccia/hud/icone/coltello.svg")], Arsenale.Arma.ASCIA: ["ASCIA", preload("res://interfaccia/hud/icone/ascia.svg")], Arsenale.Arma.PIEDE: ["PIEDE", preload("res://interfaccia/hud/icone/piede.svg")]}
const CELLE := [Vector2i(8, 6), Vector2i(9, 9), Vector2i(11, 7), Vector2i(12, 10), Vector2i(14, 8), Vector2i(6, 9)]

var quanti := Battle.IN_SQUADRA   # i posti da riempire: nell'Incursione sono quattro
var squadra: Array = []        # per posto: ruolo, o -1 se vuoto
var posti: Array[Button] = []
var griglia: Array[Button] = []
var armi: Array[Button] = []   # sotto ogni posto, l'arma di chi c'e
var ferri: Array[Button] = []
var armeria := SceltaArma.new()
var inizia := Button.new()
var btn_indietro := Button.new()
var _modo := Label.new()
var _nome := Label.new()
var _testo := Label.new()
var _guarda := -1              # ruolo sotto il mouse
var _dettaglio := -1           # ruolo nel dossier: l'ultimo guardato, o il primo in squadra
var _con_armi := true          # nella sopravvivenza zombie ognuno ha la sua di serie
var _alla_pari := false        # DeathMatch online: armi di serie per tutti e due (partita/partita_armi.gd)
var _nuove := []               # armi appena sbloccate e mai guardate: chi le puo portare ha il segno
var _quadro := Control.new()
var _dossier := Control.new()
var _vista := SubViewportContainer.new()
var _scena := SubViewport.new()
var _mappa: Mappa
var _cam := Camera3D.new()
var _mat: ShaderMaterial
var _soldati: Array = []       # Pedina o null, per posto
var _firma := ""               # squadra + armi in scena: si rimonta solo se cambia
var _ora := 0.0
var _diorama_t := 0.0   # conto alla rovescia per ridisegnare il diorama


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void:
	visible = false; color = Color(0.012, 0.012, 0.01, 0.97); theme = Stile.tema(); z_index = 20


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(centro)
	_quadro.custom_minimum_size = QUADRO; _quadro.draw.connect(_disegna_quadro); centro.add_child(_quadro)
	_etichetta("SCEGLI LA SQUADRA", Vector2(34, 16), 36, Stile.ORO, true)
	_modo.position = Vector2(36, 58); _modo.add_theme_font_size_override("font_size", 16); _modo.add_theme_color_override("font_color", Stile.GRIGIO); _quadro.add_child(_modo)
	_nome.position = Vector2(436, 24); _nome.size = Vector2(664, 34); _nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.add_theme_font_size_override("font_size", 20); _nome.add_theme_color_override("font_color", Stile.CHIARO); _nome.add_theme_font_override("font", Stile.TITOLI); _quadro.add_child(_nome)
	for x in [[btn_indietro, "INDIETRO", _indietro, Rect2(1112, 18, 176, 54)], [inizia, "INIZIA", _via, Rect2(1304, 18, 262, 54)]]:
		var b: Button = x[0]; b.text = x[1]; b.position = x[3].position; b.size = x[3].size
		b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 22); b.pressed.connect(x[2]); _quadro.add_child(b)
		b.add_theme_stylebox_override("focus", Stile.scatola(Color(0.12, 0.14, 0.17, 0.4), Stile.ORO))
	# il diorama: il Magazzino vero, la squadra vera dentro
	_vista.position = Vector2(36, 100); _vista.size = Vector2(1000, 428); _vista.stretch = true; _vista.mouse_filter = Control.MOUSE_FILTER_IGNORE; _quadro.add_child(_vista)
	# Niente MSAA nel diorama: in un SubViewport col bagliore costava piu di
	# tutto il resto e inchiodava la pagina all'apertura (bug Nicholas 28/12).
	# La vista e piccola e filtrata: i bordi restano puliti lo stesso.
	_scena.own_world_3d = true; _scena.msaa_3d = Viewport.MSAA_DISABLED; _scena.positional_shadow_atlas_size = 1024
	_scena.render_target_update_mode = SubViewport.UPDATE_DISABLED; _vista.add_child(_scena)
	_etichetta("MAGAZZINO", Vector2(48, 108), 15, Stile.ORO, true)
	for i in CELLE.size():
		var chi := func() -> int: return squadra[i] if i < squadra.size() else -1
		var x := 40.0 + i * (POSTO.x + 8)
		posti.append(_casella(Rect2(x, 536, POSTO.x, POSTO.y), _disegna_posto.bind(i), _togli.bind(i), chi))
		armi.append(_casella(Rect2(x, 588, ARMA.x, ARMA.y), _disegna_arma.bind(i), _apri_armi.bind(i), chi))
	for i in CELLE.size(): ferri.append(_casella(Rect2(40.0 + i * (POSTO.x + 8) + POSTO.x - FERRO.x, 504, FERRO.x, FERRO.y), _disegna_ferro.bind(i), func() -> void: pass, func() -> int: return squadra[i] if i < squadra.size() else -1))
	_dossier.position = Vector2(1060, 92); _dossier.size = Vector2(512, 548); _dossier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dossier.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; _dossier.draw.connect(_disegna_dossier); _quadro.add_child(_dossier)
	_etichetta("SQUADRA", Vector2(34, 646), 17, Stile.KAKI, true)
	for i in Libreria.ELENCO.size():
		griglia.append(_casella(Rect2(29 + i * (CARTA.x + 8), 672, CARTA.x, CARTA.y), _disegna_libreria.bind(i), _scegli.bind(i), func() -> int: return Libreria.ELENCO[i].ruolo))
	_testo.position = Vector2(300, 644); _testo.size = Vector2(1000, 24); _testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_testo.add_theme_font_size_override("font_size", 16); _testo.add_theme_color_override("font_color", Stile.GRIGIO); _quadro.add_child(_testo)
	add_child(armeria); armeria.chiusa.connect(func() -> void: _nuove = Carriera.nuove(); _firma = ""; _mostra(-1); armi[maxi(0, squadra.find(armeria.ruolo))].grab_focus())
	set_process(false)


func _etichetta(t: String, p: Vector2, corpo: int, c: Color, titolo := false) -> void:
	var l := Label.new(); l.text = t; l.position = p; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", c)
	if titolo: l.add_theme_font_override("font", Stile.TITOLI)
	_quadro.add_child(l)


## ruolo: chi c'e in quella casella adesso, per la descrizione.
func _casella(r: Rect2, disegna: Callable, premi: Callable, ruolo: Callable) -> Button:
	var b := Button.new(); b.position = r.position; b.size = r.size; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.draw.connect(disegna); b.pressed.connect(premi)
	b.mouse_entered.connect(func() -> void: _mostra(ruolo.call())); b.mouse_exited.connect(func() -> void: _mostra(-1))
	b.focus_entered.connect(func() -> void: _mostra(ruolo.call()))
	_quadro.add_child(b); return b


# --- scelta

## con_armi: false dove il roster non si usa (zombie: ognuno con la sua di serie).
func apri(modo: String, con_armi := true) -> void:
	_con_armi = con_armi; _alla_pari = modo.begins_with("DEATHMATCH ONLINE") or modo.begins_with("DEATHMATCH FRA VOI")
	for i in posti.size(): posti[i].visible = i < quanti; armi[i].visible = con_armi and i < quanti; ferri[i].visible = i < quanti
	var largo := POSTO.x if quanti < 6 else 160.0   # in sei si stringono, sotto lo stesso diorama
	for i in posti.size():
		var x := 40.0 + i * (largo + 8); posti[i].position.x = x; posti[i].size.x = largo; armi[i].position.x = x; armi[i].size.x = largo; ferri[i].position.x = x + largo - FERRO.x
	_modo.text = modo; squadra = Libreria.ricorda(quanti); Libreria.ricorda_armi(); _nuove = Carriera.nuove()
	_dettaglio = squadra[0] if not squadra.is_empty() else -1; _firma = ""; visible = true
	# La pagina e opaca: il 3D dietro (menu o partita) si spegne, come in
	# SCEGLI LA MAPPA. Il diorama si ridisegna a ritmo suo in _process.
	get_viewport().disable_3d = true; _diorama_t = 0.0
	_scena.render_target_update_mode = SubViewport.UPDATE_ONCE; set_process(true); _mostra(-1); inizia.grab_focus()


func piena() -> bool: return Libreria.valida(squadra, quanti)


func _scegli(i: int) -> void:
	var r: int = Libreria.ELENCO[i].ruolo; var dove := squadra.find(r)
	if dove >= 0: _togli(dove); return
	var via := Libreria.rivale(squadra, r)   # un medico solo: chi arriva prende il posto di chi c'era
	dove = squadra.find(via) if via >= 0 else squadra.find(-1)
	if dove < 0: _mostra(r); _testo.text = "Squadra piena: prima togli qualcuno."; _testo.add_theme_color_override("font_color", Stile.POCA); return
	squadra[dove] = r
	if _ag(): _ag().ui_click()
	_mostra(r)
	if via >= 0: _testo.text = "Un solo medico per squadra: prende il posto di quello che c'era."; _testo.add_theme_color_override("font_color", Stile.ORO)


func _togli(posto: int) -> void:
	if squadra[posto] < 0: return
	_dettaglio = squadra[posto]; squadra[posto] = -1
	if _ag(): _ag().ui_click()
	_mostra(-1)


func _apri_armi(posto: int) -> void:
	if posto >= squadra.size() or squadra[posto] < 0 or _alla_pari: return
	if _ag(): _ag().ui_click()
	armeria.apri(squadra[posto])


func _via() -> void:
	if not piena(): return
	if _ag(): _ag().ui_click()
	Libreria.scegli(squadra); _chiudi(); pronta.emit()


func _indietro() -> void:
	if _ag(): _ag().ui_click()
	_chiudi(); indietro.emit()


func _chiudi() -> void:
	visible = false; set_process(false); _scena.render_target_update_mode = SubViewport.UPDATE_DISABLED; get_viewport().disable_3d = false


func _input(ev: InputEvent) -> void:
	if visible and not armeria.visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: _indietro(); get_viewport().set_input_as_handled()


# --- il diorama

## La scena si costruisce la prima volta che serve: Magazzino vero, niente file di mappa toccati.
func _monta() -> void:
	if _mappa != null: return
	_mappa = Mappa.new(); _mappa.build_rules(); _scena.add_child(_mappa); _mappa.build_view()
	var celle: Array[Vector2i] = []
	for c in CELLE: celle.append(c)
	_mappa.set_seen(celle, true)
	_cam.fov = 32.0; _scena.add_child(_cam); _cam.make_current()
	_mat = _mappa.make_material(Mappa.BLUE, 0.16)
	_inquadra(0.0)


func _inquadra(t: float) -> void:
	var centro := Vector3(11.2, 0.45, 8.0)
	var yaw := deg_to_rad(-38.0 + sin(t * 0.16) * 3.5); var pitch := deg_to_rad(37.0 + sin(t * 0.11 + 1.0) * 2.0)
	var d := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -pitch).rotated(Vector3.UP, yaw)
	_cam.position = centro + d * 12.6; _cam.basis = Basis.looking_at(-d)


## I cinque in formazione: si rimontano solo quando squadra o armi cambiano davvero.
func _aggiorna_scena() -> void:
	if not visible: return
	_monta()
	var firma := str(squadra) + str(squadra.map(func(r: int) -> String: return _scelta(r) if r >= 0 else ""))
	if firma == _firma: return
	_firma = firma
	for p in _soldati: if is_instance_valid(p): p.queue_free()
	_soldati.clear()
	for i in squadra.size():
		if squadra[i] < 0: _soldati.append(null); continue
		var p := Pedina.new(); _scena.add_child(p)
		var u := Unit.new(i, 0, squadra[i], CELLE[i]); u.armamento = _scelta(squadra[i])
		p.setup(u, _mat, Mappa.BLUE); p.position = Mappa.at(CELLE[i])
		p._yaw = deg_to_rad(-128.0 + i * 7.0); p._yaw_meta = p._yaw; p._orienta()
		_soldati.append(p)


func _process(dt: float) -> void:
	if not visible or _mappa == null: return
	_ora += dt; _inquadra(_ora)
	# Diorama vivo ma non a ogni fotogramma: circa 24 fps su un PC veloce, e
	# se il fotogramma e pesante si allarga il ritmo invece di bloccare i clic.
	_diorama_t -= dt
	if _diorama_t <= 0.0:
		_diorama_t = clampf(dt * 2.0, 1.0 / 24.0, 0.25)
		_scena.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in _soldati.size():
		var p: Pedina = _soldati[i]
		if p == null or not is_instance_valid(p): continue
		p.respira(dt)
		var acceso: bool = squadra[i] == _dettaglio
		p.ring.scale = Vector3(1, 0.6, 1) * (1.22 + 0.08 * sin(_ora * 4.0) if acceso else 1.0)


# --- disegno

func _mostra(ruolo: int) -> void:
	_guarda = ruolo
	if ruolo >= 0: _dettaglio = ruolo
	elif _dettaglio < 0 and not squadra.is_empty(): _dettaglio = squadra[0]
	var mancano := squadra.count(-1); inizia.disabled = not piena(); _testo.add_theme_color_override("font_color", Stile.GRIGIO)
	if ruolo >= 0:
		var scudo: int = UnitaCarte.SCUDO.get(ruolo, 0); var a := _arma(ruolo)
		_nome.text = "%s   ·   vita %d%s   ·   movimento %d   ·   gittata %d" % [Libreria.NOMI[ruolo].to_upper(), UnitaCarte.VITA[ruolo], " + scudo %d" % scudo if scudo > 0 else "", Unit.MOVE[ruolo] + a.passo, a.gittata]; _testo.text = Libreria.voce(ruolo).fa
		if not _con_armi and Mana.di(ruolo) >= 0: var v: Dictionary = Mana.ELENCO[Mana.di(ruolo)]; _testo.text = "Contro i morti: %s, %d mana. %s." % [v.nome.to_upper(), v.mana, v.dice[0].to_upper() + v.dice.substr(1)]
	else:
		_nome.text = "SQUADRA PRONTA" if mancano == 0 else ("MANCA 1 OPERATORE" if mancano == 1 else "MANCANO %d OPERATORI" % mancano); _testo.text = "Click su un operatore per metterlo in squadra, click di nuovo per toglierlo." + (" Online si combatte alla pari: armi di serie per tutti e due." if _alla_pari else " Click sull'arma per cambiarla." if _con_armi else "")
	for i in ferri.size():
		if (ferri[i].is_hovered() or ferri[i].has_focus()) and i < squadra.size() and squadra[i] >= 0: _testo.text = _dice_ferro(squadra[i])
	_aggiorna_scena()
	_quadro.queue_redraw(); _dossier.queue_redraw()
	for b in posti + griglia + armi + ferri: b.queue_redraw()


func _scelta(ruolo: int) -> String: return Libreria.armi.get(ruolo, "") if _con_armi and not _alla_pari else ""
func _arma(ruolo: int) -> Dictionary: return Armeria.arma(_scelta(ruolo), ruolo)


func _dati(ruolo: int, b: Button, numero: String) -> Dictionary:
	var scudo: int = UnitaCarte.SCUDO.get(ruolo, 0); var vita: int = UnitaCarte.VITA[ruolo]
	return {ruolo = ruolo, squadra = 0, numero = numero, nome = Libreria.NOMI[ruolo], vita = vita, vita_max = vita, scudo = scudo, azioni = Unit.MAX_AP, scelto = false, sopra = b.is_hovered() or b.has_focus(), nota = "", nota_colore = Stile.AZIONE, carte = [], carte_max = 0}


## Fondo, cornici premium e targhe: metallo oliva/gunmetal, viti, hazard, LED.
func _disegna_quadro() -> void:
	var c := _quadro
	c.draw_rect(Rect2(Vector2.ZERO, QUADRO), Color(0.030, 0.036, 0.042))
	for i in 40: c.draw_line(Vector2(0, i * 24), Vector2(QUADRO.x, i * 24), Color(1, 1, 1, 0.016), 1.0)
	for i in 67: c.draw_line(Vector2(i * 24, 0), Vector2(i * 24, QUADRO.y), Color(1, 1, 1, 0.012), 1.0)
	_placca(Rect2(24, 88, 1024, 556), Stile.AMBRA)
	_placca(Rect2(1052, 88, 524, 556), Stile.AZIONE)
	Stile.ventole(c, Vector2(930, 104), 7, 11.0, 15.0, Stile.KAKI)
	for p in [Vector2(36, 100), Vector2(1036, 100), Vector2(36, 632), Vector2(1036, 632), Vector2(1064, 100), Vector2(1564, 100), Vector2(1064, 632), Vector2(1564, 632)]:
		Stile.rivetto(c, p, 5.0, Color.WHITE, p.x * 0.01 + p.y * 0.013)
	c.draw_circle(Vector2(1022, 112), 4.5, Color(1.0, 0.36, 0.16), true, -1, true)
	c.draw_circle(Vector2(1022, 112), 9.0, Color(1.0, 0.36, 0.16, 0.16), true, -1, true)


func _placca(r: Rect2, accento: Color) -> void:
	var c := _quadro
	c.draw_rect(r.grow(3), Color(0, 0, 0, 0.55))
	c.draw_rect(r, Stile.GUNMETAL)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 44)), Color(Stile.OLIVA, 0.85))
	c.draw_rect(r, Color(accento, 0.55), false, 1.5)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), accento)
	for i in int(r.size.x / 26.0):
		var x := r.position.x + i * 26.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, r.end.y - 7), Vector2(x + 13, r.end.y - 7), Vector2(x + 7, r.end.y - 1), Vector2(x - 6, r.end.y - 1)]), Color(Stile.ORO, 0.20 if i % 2 == 0 else 0.07))


func _disegna_posto(i: int) -> void:
	var b := posti[i]
	if i >= squadra.size(): return
	var r := Rect2(Vector2.ZERO, b.size); var sopra := b.is_hovered() or b.has_focus()
	if squadra[i] < 0:
		b.draw_rect(r, Color(Stile.FONDO, 0.88)); b.draw_rect(r, Color(Stile.ORO, 0.75 if sopra else 0.4), false, 1.5)
		Stile.centro(b, Stile.TITOLI, str(i + 1), Vector2(30, 34), 26, Color(Stile.ORO, 0.8))
		Stile.scrivi(b, Stile.TITOLI, "LIBERO", Vector2(58, 31), 17, Color(Stile.ORO, 0.85), 3); return
	var ruolo: int = squadra[i]; var scelto := ruolo == _dettaglio
	b.draw_rect(r, Color(0.10, 0.13, 0.16, 0.96) if scelto or sopra else Color(Stile.FONDO, 0.92))
	b.draw_rect(r, Stile.ORO if scelto else Color(0.42, 0.45, 0.48, 0.8), false, 2.0 if scelto else 1.0)
	b.draw_texture_rect(Stile.ritratto(ruolo, 0), Rect2(4, 4, 30, 40), false)
	Stile.scrivi(b, Stile.TITOLI, str(i + 1), Vector2(42, 22), 17, Stile.ORO, 3); var nome: String = Libreria.NOMI[ruolo].to_upper()
	Stile.scrivi(b, Stile.TITOLI, nome, Vector2(62, 22), mini(16, int(16 * (r.size.x - 68) / Stile.largo(Stile.TITOLI, nome, 16))), Stile.CHIARO, 3)
	b.draw_string(Stile.PIANO, Vector2(42, 40), Lingua.t(Libreria.voce(ruolo).esperto), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, 11, Stile.GRIGIO)


## La sua arma: com'e fatta, come si chiama, i numeri che contano.
func _disegna_arma(i: int) -> void:
	var b := armi[i]; var r := Rect2(Vector2.ZERO, b.size)
	if i >= squadra.size() or squadra[i] < 0: b.draw_rect(r, Color(Stile.FONDO, 0.55)); b.draw_rect(r, Color(0.42, 0.45, 0.48, 0.25), false, 1.0); return
	var k := r.size.x / ARMA.x; var a := _arma(squadra[i]); var sopra := b.is_hovered() or b.has_focus()
	b.draw_rect(r, SceltaArma.FONDO_CARTA.lightened(0.08) if sopra else SceltaArma.FONDO_CARTA)
	b.draw_rect(r, Stile.ORO if sopra else Color(0.34, 0.37, 0.41, 0.9), false, 1.5 if sopra else 1.0)
	b.draw_texture_rect(SceltaArma.immagine(Armeria.nome_di(_scelta(squadra[i]), squadra[i])), Rect2(2, -4, 104 * k, 36.4 * k), false)
	Stile.scrivi(b, Stile.TITOLI, a.nome, Vector2(108 * k, 18), mini(13, int(13 * (r.size.x - 108 * k - 4) / Stile.largo(Stile.TITOLI, a.nome, 13))), Stile.CHIARO, 3)
	var t := "%d · %d%% · %d" % [a.danno, a.mira, a.gittata]; Stile.scrivi(b, Stile.PIANO, t, Vector2(108 * k, 35), 11, Stile.GRIGIO, 2)
	if _alla_pari: Stile.scrivi(b, Stile.PIANO, "DI SERIE", Vector2(r.size.x - 6 - Stile.largo(Stile.PIANO, "DI SERIE", 10), 12), 10, Stile.GRIGIO, 2)
	elif _nuove.any(func(n: String) -> bool: return Armeria.puo(squadra[i], n)): Stile.scrivi(b, Stile.TITOLI, "ARMA NUOVA", Vector2(r.size.x - 6 - Stile.largo(Stile.TITOLI, "ARMA NUOVA", 10), 12), 10, Stile.ORO, 2)
	elif sopra: Stile.scrivi(b, Stile.PIANO, "CAMBIA", Vector2(r.size.x - 6 - Stile.largo(Stile.PIANO, "CAMBIA", 10), 12), 10, Stile.ORO, 2)


func _dice_ferro(ruolo: int) -> String:
	match Arsenale.DI_SERIE.get(ruolo, -1):
		Arsenale.Arma.ASCIA: return "Al posto del coltello ha l'ASCIA: fa più male e spacca i mobili di legno, ma sui nemici dopo un po' si rompe."
		Arsenale.Arma.PIEDE: return "Al posto del coltello ha il PIEDE DI PORCO: porte a chiave, barricate e vetri con un'azione sola. Non si rompe."
	return "Ha il COLTELLO. Un ferro lo può trovare in giro."


func _disegna_ferro(i: int) -> void:
	var b := ferri[i]
	if i >= squadra.size() or squadra[i] < 0: return
	var r := Rect2(Vector2.ZERO, b.size); var q: int = Arsenale.DI_SERIE.get(squadra[i], -1); var col := Stile.ORO if q >= 0 else Stile.GRIGIO; var sopra := b.is_hovered() or b.has_focus()
	b.draw_rect(r, Color(0.20, 0.15, 0.05, 0.95) if q >= 0 else Color(Stile.FONDO, 0.80)); b.draw_rect(r, Color(col, 1.0 if sopra else 0.55), false, 1.5 if sopra else 1.0)
	b.draw_texture_rect(LAME[q][1], Rect2(5, 3, 20, 20), false, col); Stile.scrivi(b, Stile.TITOLI, LAME[q][0], Vector2(29, 18), 13, col, 3)


func _disegna_libreria(i: int) -> void:
	var b := griglia[i]; var r: int = Libreria.ELENCO[i].ruolo; var d := _dati(r, b, ""); var dove := squadra.find(r)
	if dove >= 0: d.velo = true; d.numero = str(dove + 1); d.nota = "IN SQUADRA"
	elif Libreria.rivale(squadra, r) >= 0: d.velo = true; d.nota = "SCAMBIA"
	if r == _dettaglio: d.scelto = true
	Stile.operatore(b, b.size, d)


## Il dossier a destra: ritratto, mestiere, numeri veri, specialita e arma.
func _disegna_dossier() -> void:
	var c := _dossier; var ruolo := _dettaglio
	if ruolo < 0: return
	var v := Libreria.voce(ruolo); var a := _arma(ruolo); var scudo: int = UnitaCarte.SCUDO.get(ruolo, 0)
	Stile.scrivi(c, Stile.PIANO, "SQUADRA", Vector2(22, 30), 14, Stile.KAKI, 3)
	var dove := squadra.find(ruolo)
	var stato := "IN SQUADRA" if dove >= 0 else ("UN SOLO MEDICO: SCAMBIA" if Libreria.rivale(squadra, ruolo) >= 0 else "LIBERO")
	Stile.scrivi(c, Stile.TITOLI, stato, Vector2(490 - Stile.largo(Stile.TITOLI, stato, 15), 30), 15, Stile.VITA if dove >= 0 else Stile.ORO, 3)
	var d := _dati(ruolo, griglia[0], str(dove + 1) if dove >= 0 else ""); d.sopra = false; d.scelto = true
	c.draw_set_transform(Vector2(22, 48)); Stile.operatore(c, Vector2(132, 186), d); c.draw_set_transform(Vector2.ZERO)
	Stile.scrivi(c, Stile.TITOLI, Libreria.NOMI[ruolo].to_upper(), Vector2(174, 82), 32, Stile.CHIARO, 4)
	c.draw_multiline_string(Stile.PIANO, Vector2(174, 108), Lingua.t(v.esperto), HORIZONTAL_ALIGNMENT_LEFT, 316, 16, 2, Stile.ORO)
	c.draw_multiline_string(Stile.PIANO, Vector2(174, 150), Lingua.t(v.fa), HORIZONTAL_ALIGNMENT_LEFT, 316, 15, 3, Stile.GRIGIO)
	var y := 266.0
	for q in [["VITA", UnitaCarte.VITA[ruolo] + scudo, 9, str(UnitaCarte.VITA[ruolo]) + (" + %d" % scudo if scudo > 0 else "")],
			["MOVIMENTO", Unit.MOVE[ruolo] + a.passo, 6, str(Unit.MOVE[ruolo] + a.passo)],
			["GITTATA", a.gittata, 12, str(a.gittata)], ["DANNO", a.danno, 4, str(a.danno)], ["MIRA", a.mira, 100, "%d%%" % a.mira]]:
		Stile.scrivi(c, Stile.PIANO, q[0], Vector2(22, y), 13, Stile.GRIGIO, 2)
		c.draw_rect(Rect2(150, y - 11, 250, 12), Color(0.16, 0.18, 0.20))
		c.draw_rect(Rect2(150, y - 11, 250.0 * clampf(float(q[1]) / float(q[2]), 0.0, 1.0), 12), Stile.AZIONE if q[0] != "VITA" else Stile.VITA)
		Stile.scrivi(c, Stile.TITOLI, q[3], Vector2(490 - Stile.largo(Stile.TITOLI, q[3], 17), y + 2), 17, Stile.CHIARO, 3)
		y += 25
	y += 10
	var righe: Array = []
	var scarti := Libreria.scarti(ruolo)
	if not scarti.is_empty(): righe.append(["  ·  ".join(scarti.map(func(s: Array) -> String: return s[0])), Stile.VITA])
	for s in Libreria.speciali(ruolo): righe.append([s, Stile.CHIARO])
	if not _con_armi and Mana.di(ruolo) >= 0:
		var m: Dictionary = Mana.ELENCO[Mana.di(ruolo)]; righe = [["%s · %d mana" % [m.nome.to_upper(), m.mana], Stile.ORO], [m.dice, Stile.CHIARO]]
	for riga in righe.slice(0, 4):
		c.draw_circle(Vector2(30, y - 5), 3.5, Stile.ORO, true, -1, true)
		c.draw_multiline_string(Stile.PIANO, Vector2(44, y), Lingua.t(riga[0]), HORIZONTAL_ALIGNMENT_LEFT, 446, 15, 1, riga[1])
		y += 21
	if _con_armi:
		var q := Rect2(22, 486, 468, 54)
		c.draw_rect(q, SceltaArma.FONDO_CARTA); c.draw_rect(q, Color(Stile.ORO, 0.55), false, 1.0)
		c.draw_texture_rect(SceltaArma.immagine(Armeria.nome_di(_scelta(ruolo), ruolo)), Rect2(28, 480, 176, 61.6), false)
		Stile.scrivi(c, Stile.TITOLI, a.nome, Vector2(220, 508), 19, Stile.CHIARO, 3)
		Stile.scrivi(c, Stile.PIANO, "DANNO %d   MIRA %d%%   GITTATA %d" % [a.danno, a.mira, a.gittata], Vector2(220, 530), 12, Stile.GRIGIO, 2)

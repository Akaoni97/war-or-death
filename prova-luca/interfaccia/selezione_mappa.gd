class_name SelezioneMappa
extends ColorRect
## Scelta della mappa prima della partita: la mappa vera in 3D a tutto schermo (si gira trascinando, rotella per avvicinarsi),
## a sinistra che posto e, a destra la pianta letta dalla mappa, sotto le foto di tutte.
## Click o frecce su una foto la mostrano; GIOCA QUI, un secondo click o Invio la scelgono, poi viene l'avversario. CASUALE ne pesca una.
## L'ultima scelta resta salvata (Mappa.imposta_scelta, lo stesso posto del cambio mappa in pausa ESC) e si riapre da li.

signal scelta(id: String)
signal indietro

const AMBRA := Color(1.0, 0.62, 0.25)
const KHAKI := Color(0.87, 0.80, 0.62)
const CHIARO := Color(0.93, 0.91, 0.84)
const ACCIAIO := Color(0.075, 0.08, 0.085, 0.98)
const MAPPE := [
	{"id": "magazzino", "nome": "MAGAZZINO", "misura": "la prima mappa",
		"desc": "Deposito e uffici: corridoi stretti, scaffali e coperture ovunque. Il contatto arriva subito.",
		"tattica": "RITMO ALTO  ·  ANGOLI CIECHI  ·  CASSE AL CENTRO"},
	{"id": "supermercato", "nome": "SUPERMERCATO", "misura": "grande come il Magazzino",
		"desc": "Corsie al posto dei muri: tolgono la vista e non si sfondano. Si entra dai due lati, ci si trova al centro.",
		"tattica": "RITMO ALTO  ·  CORSIE  ·  SCONTRO AL CENTRO"},
	{"id": "uffici", "nome": "UFFICI", "misura": "palazzo sfondato",
		"desc": "Stanze e corridoi attorno ad atrio e open space. Quasi tutti i mobili si distruggono.",
		"tattica": "STANZE PICCOLE  ·  TRE STRADE  ·  RIPARI FRAGILI"},
	{"id": "favela", "nome": "FAVELA", "misura": "si combatte anche sui tetti",
		"desc": "Vicoli sotto, tetti e passerelle sopra. Dalle scale si sale: dall'alto si vede e si tira meglio.",
		"tattica": "PIANI ALTI  ·  SCALE  ·  TORRETTA AL CENTRO"},
	{"id": "trincee", "nome": "TRINCEE", "misura": "passo di montagna",
		"desc": "Trincee, bunker sulle colline e un ponte rotto sul burrone. In trincea si sta coperti, ma dalla cima ci si tira dentro.",
		"tattica": "TRINCEE  ·  COLLINE  ·  BURRONE"},
	{"id": "ospedale", "nome": "OSPEDALE", "misura": "si combatte su tre piani",
		"desc": "Corsie attorno a un cortile bombardato, sale operatorie al primo piano e un tunnel sotto. Dalle vetrate si vede e si spara, ma non si passa.",
		"tattica": "PRIMO PIANO  ·  TUNNEL  ·  VETRATE"},
]

const FOTO := Vector2(200, 112)   # sette in fila: sei mappe e CASUALE
const RIENTRO := 56.0

var carte: Array[Button] = []
var distintivi: Array[Label] = []
var btn_casuale := Button.new()
var btn_gioca := Button.new()
var btn_indietro := Button.new()
var mostrata := -1            # quale si vede adesso
var pianta := PiantaMappa.new()
var _modo := Label.new()
var _nome: Label; var _misura: Label; var _desc: Label
var _tattica := HFlowContainer.new()
var _numeri: Array[Label] = []
var _ultima := "magazzino"
var _appena := false          # la foto ha preso il fuoco con questo stesso click: per ora si guarda soltanto
var _vista := SubViewport.new()
var _quadro := TextureRect.new()
var _segnale := ShaderMaterial.new()
var _cam := Camera3D.new()
var _tavolo := MeshInstance3D.new()
var _pronte := {}             # id -> mappa gia costruita, finche la schermata e aperta
var _giro := -34.0; var _alza := 46.0; var _zoom := 1.0; var _tiene := false; var _fermo := 0.0
var _attesa := -1.0           # secondi prima di costruire quella scelta: scorrendo veloce non se ne costruiscono cinque
var _dim := Vector2(24, 18)


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void:
	visible = false
	color = Color(0.010, 0.012, 0.015)
	z_index = 20


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vista.own_world_3d = true; _vista.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(_vista); _vista.add_child(_cam); _cam.fov = 30.0; _cam.far = 400.0
	var pm := PlaneMesh.new(); pm.size = Vector2(6, 6); _tavolo.mesh = pm; var tm := ShaderMaterial.new(); tm.shader = preload("res://interfaccia/tavolo.gdshader"); _tavolo.material_override = tm; _tavolo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _vista.add_child(_tavolo)
	_segnale.shader = preload("res://interfaccia/segnale.gdshader"); _quadro.material = _segnale; _quadro.texture = _vista.get_texture(); _quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _quadro.mouse_default_cursor_shape = Control.CURSOR_DRAG; _quadro.gui_input.connect(_gira_mappa); add_child(_quadro)
	_sfuma(Vector2(0, 0.5), Vector2(1, 0.5), 0.0, 0.0, 0.52, 1.0, 0.96); _sfuma(Vector2(0.5, 1), Vector2(0.5, 0), 0.0, 0.62, 1.0, 1.0, 0.92); _sfuma(Vector2(0.5, 0), Vector2(0.5, 1), 0.0, 0.0, 1.0, 0.16, 0.75)
	_sinistra(); _destra(); _sotto()
	visibility_changed.connect(func() -> void: _accendi(is_visible_in_tree())); tree_exiting.connect(func() -> void: _accendi(false))
	for i in carte.size():
		carte[i].focus_neighbor_left = carte[i].get_path_to(carte[maxi(i - 1, 0)])
		carte[i].focus_neighbor_right = carte[i].get_path_to(carte[i + 1] if i + 1 < carte.size() else btn_casuale)
		carte[i].focus_neighbor_top = carte[i].get_path_to(btn_gioca); carte[i].focus_neighbor_bottom = carte[i].get_path_to(carte[i])
	btn_casuale.focus_neighbor_left = btn_casuale.get_path_to(carte[-1]); btn_casuale.focus_neighbor_top = btn_casuale.get_path_to(btn_gioca)
	btn_gioca.focus_neighbor_left = btn_gioca.get_path_to(btn_indietro); btn_indietro.focus_neighbor_right = btn_indietro.get_path_to(btn_gioca)


## Ombra morbida da un lato, per leggere i testi sopra la mappa.
func _sfuma(da: Vector2, a: Vector2, x0: float, y0: float, x1: float, y1: float, forza: float) -> void:
	var g := Gradient.new(); g.colors = PackedColorArray([Color(0.010, 0.012, 0.015, forza), Color(0.010, 0.012, 0.015, forza * 0.62), Color(0.010, 0.012, 0.015, 0)]); g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var t := GradientTexture2D.new(); t.gradient = g; t.fill_from = da; t.fill_to = a; var r := TextureRect.new(); r.texture = t; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.anchor_left = x0; r.anchor_top = y0; r.anchor_right = x1; r.anchor_bottom = y1; add_child(r)


func _colonna(ancora: Vector2, r: Rect2) -> VBoxContainer:
	var v := VBoxContainer.new(); v.anchor_left = ancora.x; v.anchor_right = ancora.x; v.anchor_top = ancora.y; v.anchor_bottom = ancora.y; v.position = r.position; v.offset_left = r.position.x; v.offset_top = r.position.y; v.offset_right = r.end.x; v.offset_bottom = r.end.y; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(v); return v


func _sinistra() -> void:
	var v := _colonna(Vector2.ZERO, Rect2(RIENTRO, 34, 560, 560)); v.add_theme_constant_override("separation", 6)
	_testo(v, "SCEGLI LA MAPPA", 30, AMBRA, true)
	_modo.add_theme_font_size_override("font_size", 17); _modo.add_theme_color_override("font_color", KHAKI); v.add_child(_modo)
	var aria := Control.new(); aria.custom_minimum_size.y = 46; v.add_child(aria)
	_nome = _testo(v, "", 66, CHIARO, true); _misura = _testo(v, "", 21, AMBRA)
	_desc = _testo(v, "", 20, CHIARO); _desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _desc.custom_minimum_size = Vector2(500, 92); _desc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tattica.add_theme_constant_override("h_separation", 8); _tattica.add_theme_constant_override("v_separation", 8); _tattica.custom_minimum_size.x = 540; v.add_child(_tattica)
	_senza_mouse(v)


func _destra() -> void:
	var fondo := Panel.new(); fondo.add_theme_stylebox_override("panel", Stile.scatola(Color(0.018, 0.022, 0.027, 0.84), Color(0.40, 0.37, 0.28, 0.7))); fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE; fondo.anchor_left = 1; fondo.anchor_right = 1; fondo.offset_left = -RIENTRO - 372; fondo.offset_right = -RIENTRO + 16; fondo.offset_top = 22; fondo.offset_bottom = 452; add_child(fondo)
	var v := _colonna(Vector2(1, 0), Rect2(-RIENTRO - 356, 34, 356, 500)); v.add_theme_constant_override("separation", 8)
	_testo(v, "PIANTA", 20, AMBRA, true); pianta.custom_minimum_size = Vector2(356, 268); v.add_child(pianta)
	var legenda := HBoxContainer.new(); legenda.add_theme_constant_override("separation", 16); v.add_child(legenda)
	for q in [["VOI", Stile.SQUADRA[0]], ["LORO", Stile.SQUADRA[1]], ["CASSE", PiantaMappa.CASSA], ["RIPARI", Color(0.55, 0.65, 0.72)]]:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); legenda.add_child(h); var c := ColorRect.new(); c.color = q[1]; c.custom_minimum_size = Vector2(12, 12); c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(c); _testo(h, q[0], 14, CHIARO)
	var n := HBoxContainer.new(); n.add_theme_constant_override("separation", 10); v.add_child(n)
	for t in ["CASELLE", "CASSE", "RIPARI"]:
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Stile.scatola(Color(0.03, 0.038, 0.045, 0.80), Color(0.40, 0.37, 0.28, 0.7), 2)); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.size_flags_stretch_ratio = 1.5 if t == "CASELLE" else 1.0; n.add_child(p)
		var d := VBoxContainer.new(); d.add_theme_constant_override("separation", -2); p.add_child(d); _numeri.append(_testo(d, "", 24, CHIARO, true)); _testo(d, t, 13, KHAKI)
	_senza_mouse(v)


func _sotto() -> void:
	var azioni := HBoxContainer.new(); azioni.add_theme_constant_override("separation", 14); azioni.alignment = BoxContainer.ALIGNMENT_END; azioni.anchor_left = 1; azioni.anchor_right = 1; azioni.anchor_top = 1; azioni.anchor_bottom = 1
	azioni.offset_left = -RIENTRO - 620; azioni.offset_right = -RIENTRO; azioni.offset_top = -304; azioni.offset_bottom = -240; azioni.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(azioni)
	_bottone(btn_indietro, "INDIETRO", azioni, _indietro, false); btn_indietro.custom_minimum_size = Vector2(180, 64)
	_bottone(btn_gioca, "GIOCA QUI  ▸", azioni, func() -> void: _scegli(_elenco()[mostrata].id), true); btn_gioca.custom_minimum_size = Vector2(330, 64)
	var fila := HBoxContainer.new(); fila.add_theme_constant_override("separation", 14); fila.alignment = BoxContainer.ALIGNMENT_CENTER; fila.anchor_right = 1; fila.anchor_top = 1; fila.anchor_bottom = 1; fila.offset_left = 20; fila.offset_right = -20; fila.offset_top = -218; fila.offset_bottom = -46; fila.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(fila)
	for i in _elenco().size(): fila.add_child(_carta(i))
	_casuale_vista(fila)
	var aiuto := _testo(self, "Click su una foto per vederla, ancora per giocarci   ·   Trascina per girare la mappa, rotella per avvicinarti   ·   Frecce e Invio   ·   Esc indietro", 15, Color(KHAKI, 0.8))
	aiuto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; aiuto.anchor_right = 1; aiuto.anchor_top = 1; aiuto.anchor_bottom = 1; aiuto.offset_top = -34; aiuto.offset_bottom = -10; aiuto.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _testo(parent: Node, t: String, corpo: int, col: Color, titolo := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", col); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2); l.add_theme_constant_override("shadow_offset_y", 2); if titolo: l.add_theme_font_override("font", Stile.TITOLI)
	parent.add_child(l); return l


func _stile(bg: Color, bordo: Color, spessore: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = bordo; s.set_border_width_all(spessore); s.set_corner_radius_all(3); s.shadow_color = Color(0, 0, 0, 0.55); s.shadow_size = 6; s.shadow_offset = Vector2(0, 3); return s


func _bottone(b: Button, t: String, parent: Node, f: Callable, forte: bool) -> void:
	b.text = t; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 27 if forte else 19)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: b.add_theme_color_override(c, Color(0.10, 0.06, 0.02) if forte else (KHAKI if c == "font_color" else Color(1, 0.86, 0.5)))
	var riposo := _stile(AMBRA if forte else Color(ACCIAIO, 0.86), Color(1.0, 0.80, 0.45) if forte else Color(0.45, 0.40, 0.30), 2); var sopra := _stile(Color(1.0, 0.74, 0.38) if forte else Color(0.16, 0.10, 0.04, 0.98), Color(1.0, 0.90, 0.68) if forte else AMBRA, 3)
	b.add_theme_stylebox_override("normal", riposo); for k in ["hover", "focus", "pressed"]: b.add_theme_stylebox_override(k, sopra)
	b.mouse_entered.connect(func() -> void: if _ag(): _ag().ui_hover())
	b.pressed.connect(func() -> void:
		if _ag(): _ag().ui_click()
		f.call())
	parent.add_child(b)


## Una foto della fila. Quella mostrata si alza e prende il bordo ambra.
func _carta(i: int) -> Button:
	var d: Dictionary = _elenco()[i]; var b := _riquadro(d.nome); b.tooltip_text = d.nome + ": " + d.misura
	var foto := TextureRect.new(); foto.texture = _foto(d.id); foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; foto.position = Vector2(4, 4); foto.size = FOTO; foto.clip_contents = true; b.add_child(foto)
	var nome := _testo(b, d.nome, 19, CHIARO, true); nome.position = Vector2(4, FOTO.y + 7); nome.size = Vector2(FOTO.x, 26); nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var badge := _testo(b, "ULTIMA SCELTA", 13, Color(0.10, 0.06, 0.02), true); badge.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0)); var p := _stile(AMBRA, AMBRA, 0); p.shadow_size = 0; p.content_margin_left = 8; p.content_margin_right = 8; p.content_margin_top = 2; p.content_margin_bottom = 2; badge.add_theme_stylebox_override("normal", p); badge.position = Vector2(4, 4); badge.visible = false
	distintivi.append(badge); _senza_mouse(foto); _senza_mouse(nome); _senza_mouse(badge)
	b.focus_entered.connect(func() -> void:
		_appena = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and mostrata != i
		if _ag(): _ag().ui_hover()
		mostra(i))
	b.button_up.connect(func() -> void: set_deferred("_appena", false))   # anche se si lascia il mouse fuori dalla foto
	b.pressed.connect(func() -> void:
		if _appena: _appena = false; return
		_scegli(d.id))
	carte.append(b); return b


func _riquadro(t: String) -> Button:
	var b := Button.new(); b.text = t; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.custom_minimum_size = Vector2(FOTO.x + 8, FOTO.y + 41); b.size_flags_vertical = Control.SIZE_SHRINK_END
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: b.add_theme_color_override(c, Color(0, 0, 0, 0))
	b.add_theme_stylebox_override("normal", _stile(Color(ACCIAIO, 0.92), Color(0.36, 0.33, 0.26), 2)); b.add_theme_stylebox_override("hover", _stile(Color(0.12, 0.11, 0.09, 0.98), KHAKI, 2))
	for k in ["focus", "pressed"]: b.add_theme_stylebox_override(k, _stile(Color(0.16, 0.11, 0.05, 0.98), AMBRA, 3))
	b.mouse_entered.connect(func() -> void: if _ag(): _ag().ui_hover())
	return b


func _casuale_vista(fila: Node) -> void:
	var b := _riquadro("CASUALE"); btn_casuale = b; b.tooltip_text = "Una mappa a sorpresa"
	for i in _elenco().size():   # una striscia per mappa
		var f := TextureRect.new(); var a := AtlasTexture.new(); a.atlas = _foto(_elenco()[i].id); var l := FOTO.x / _elenco().size(); a.region = Rect2(290, 0, 402.0 * l / FOTO.y, 402); f.texture = a; f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; f.position = Vector2(4 + i * l, 4); f.size = Vector2(l, FOTO.y); f.modulate = Color(0.42, 0.42, 0.45); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(f)
	var q := _testo(b, "?", 84, AMBRA, true); q.position = Vector2(4, 8); q.size = FOTO; q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := _testo(b, "CASUALE", 19, AMBRA, true); n.position = Vector2(4, FOTO.y + 7); n.size = Vector2(FOTO.x, 26); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(_casuale); fila.add_child(b)


func _senza_mouse(n: Node) -> void:
	if n is Control: (n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children(): _senza_mouse(c)


# --- la mappa mostrata

func mostra(i: int) -> void:
	if i == mostrata: return
	mostrata = i; var d: Dictionary = _elenco()[i]; _nome.text = d.nome; _misura.text = d.misura.to_upper(); _desc.text = d.desc
	var corpo := 66; while Stile.largo(Stile.TITOLI, d.nome, corpo) > 540: corpo -= 2
	_nome.add_theme_font_size_override("font_size", corpo)
	for c in _tattica.get_children(): c.queue_free()
	for t: String in d.tattica.split("  ·  "):
		var l := _testo(_tattica, t, 15, KHAKI); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; var p := _stile(Color(0.05, 0.05, 0.045, 0.80), Color(0.55, 0.48, 0.32, 0.8), 1); p.shadow_size = 0; p.content_margin_left = 12; p.content_margin_right = 12; p.content_margin_top = 5; p.content_margin_bottom = 5; l.add_theme_stylebox_override("normal", p)
	for k in carte.size():
		carte[k].add_theme_stylebox_override("normal", _stile(Color(0.16, 0.11, 0.05, 0.98), AMBRA, 3) if k == i else _stile(Color(ACCIAIO, 0.92), Color(0.36, 0.33, 0.26), 2)); carte[k].pivot_offset = Vector2(FOTO.x / 2 + 4, FOTO.y + 41)
		create_tween().tween_property(carte[k], "scale", Vector2.ONE * (1.05 if k == i else 0.97), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_attesa = 0.14; if _ag(): _ag().suona("radio_statica", Vector3.INF, Vector3.INF, -22.0, 0.1)


static func nuova(id: String) -> Mappa: return {"supermercato": MappaSupermercato, "uffici": MappaUffici, "favela": MappaFavela, "trincee": MappaTrincee, "ospedale": MappaOspedale}.get(id, Mappa).new()


# --- quello che cambia per chi la estende (SelezioneNotte): quali mappe, dove si salva la scelta, come si vestono

func _elenco() -> Array: return MAPPE
func _salvata() -> String: return Mappa.scelta()
func _salva(id: String) -> void: Mappa.imposta_scelta(id)
func _crea(id: String) -> Mappa: return nuova(id)
func _foto(id: String) -> Texture2D: return AnteprimeMappa.texture(id)


func _vesti(m: Mappa, tutto: Node3D) -> void:
	for a: GDScript in [Ambiente, AmbienteSupermercato, AmbienteUffici, AmbienteFavela, AmbienteTrincee, AmbienteOspedale]:
		if (a == Ambiente and Ambiente.adatta(m)) or (a == AmbienteSupermercato and m is MappaSupermercato) or (a == AmbienteUffici and m is MappaUffici) or (a == AmbienteFavela and m is MappaFavela) or (a == AmbienteTrincee and m is MappaTrincee) or (a == AmbienteOspedale and m is MappaOspedale): var n: Node3D = a.new(); tutto.add_child(n); n.prepara(m)


## Costruisce la mappa vera, tutta in vista, con la sua atmosfera. Le altre gia viste restano pronte ma staccate.
func _costruisci() -> void:
	var id: String = _elenco()[mostrata].id
	for k: String in _pronte: if _pronte[k].is_inside_tree(): _vista.remove_child(_pronte[k])
	if _pronte.has(id): _vista.add_child(_pronte[id])
	else:
		var m := _crea(id); var tutto := Node3D.new(); m.build_rules(); tutto.add_child(m); _vista.add_child(tutto); m.build_view(); m._fog_now.fill(1.0); m._fog_goal.fill(1.0); m.fog_tex.update(m._fog_image()); tutto.set_meta("mappa", m); _pronte[id] = tutto
		_vesti(m, tutto)
	var m: Mappa = _pronte[id].get_meta("mappa"); _dim = Vector2(m.dimensione); pianta.leggi(m); _zoom = 1.0
	_numeri[0].text = "%d×%d" % [m.dimensione.x, m.dimensione.y]; _numeri[1].text = str(PiantaMappa.casse(m).size()); _numeri[2].text = str(m._props().size()); _tavolo.position = Vector3(_dim.x / 2, -0.4, _dim.y / 2); _tavolo.scale = Vector3.ONE * _dim[_dim.max_axis_index()]; (_tavolo.material_override as ShaderMaterial).set_shader_parameter("misura", _dim)


## Mentre si sceglie il menu 3D dietro non si vede: si spegne, cosi si disegna una mappa sola.
func _accendi(si: bool) -> void:
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED
	if is_inside_tree(): get_viewport().disable_3d = si
	if si: return
	for k: String in _pronte: _pronte[k].queue_free()
	_pronte.clear(); mostrata = -1; _attesa = -1.0; _tiene = false


func _gira_mappa(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT: _tiene = ev.pressed
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(_zoom * 0.90, 0.38)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(_zoom * 1.11, 1.25)
	elif ev is InputEventMouseMotion and _tiene: _giro -= ev.relative.x * 0.28; _alza = clampf(_alza + ev.relative.y * 0.18, 22.0, 80.0); _fermo = 4.0


func _process(dt: float) -> void:
	if not visible: return
	if _attesa >= 0.0:
		_segnale.set_shader_parameter("disturbo", 1.0 - clampf(_attesa / 0.14, 0.0, 1.0)); _attesa -= dt
		if _attesa < 0.0: _attesa = -1.0; _costruisci(); _segnale.set_shader_parameter("disturbo", 1.0)
	else: _segnale.set_shader_parameter("disturbo", move_toward(_segnale.get_shader_parameter("disturbo"), 0.0, minf(dt, 0.05) * 2.6))
	_fermo = maxf(_fermo - dt, 0.0); if _fermo <= 0.0 and not _tiene: _giro += dt * 3.0   # gira piano da sola
	var vp := get_viewport(); var pixel := Vector2i((size * vp.get_screen_transform().get_scale()).max(Vector2(8, 8))); if _vista.size != pixel: _vista.size = pixel
	_vista.scaling_3d_scale = vp.scaling_3d_scale; _vista.msaa_3d = vp.msaa_3d
	var lungo := _dim.length() * 1.72 * _zoom; var d := Vector3(0, 0, 1).rotated(Vector3.RIGHT, deg_to_rad(-_alza)).rotated(Vector3.UP, deg_to_rad(_giro))
	_cam.position = _cam.position.lerp(Vector3(_dim.x / 2, 0, _dim.y / 2) + d * lungo, 1.0 if _attesa >= 0.0 or _segnale.get_shader_parameter("disturbo") > 0.9 else 1.0 - exp(-dt * 9.0)); _cam.basis = Basis.looking_at(-d); _cam.h_offset = -lungo * 0.045; _cam.v_offset = -lungo * 0.055


## Apre la scelta per la modalita data, gia sull'ultima mappa giocata: Invio riparte da li.
func apri(modo: String) -> void:
	_modo.text = modo; _ultima = _salvata(); var indice := 0; visible = true; modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.22)
	for i in _elenco().size(): distintivi[i].visible = _elenco()[i].id == _ultima; if distintivi[i].visible: indice = i
	carte[indice].grab_focus(); mostra(indice); _appena = false


func _scegli(id: String) -> void:
	if _ag(): _ag().ui_click()
	_salva(id)
	visible = false
	scelta.emit(id)


func _casuale() -> void:
	_scegli(_elenco().filter(func(m: Dictionary) -> bool: return not m.has("prova")).pick_random().id)   # le piante in prova si scelgono apposta


func _indietro() -> void:
	visible = false
	indietro.emit()


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		_indietro()
		get_viewport().set_input_as_handled()

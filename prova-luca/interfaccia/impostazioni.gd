class_name Impostazioni
extends ColorRect
## Pannello impostazioni, autonomo: si aggancia a qualsiasi menu.
##   var imp := Impostazioni.new(); livello_ui.add_child(imp)   applica subito le scelte salvate
##   imp.apri()
## Le scelte restano in user://impostazioni.cfg, sul computer di chi gioca.

const FPS_MIN := 30
const FPS_MAX := 180
const FPS_RAPIDI := [30, 60, 90, 120, 144, 180]
const BASE := {fps = 180, vsync = true, schermo_intero = false, ombre = 2, bordi = 1, risoluzione = 100, atmosfera = true, grana = true, sangue = true, smembra = true, narratore = true, caselle = 0, caselle_colore = 0, caselle_forza = 1}
const OMBRE := ["Spente", "Basse", "Alte"]
const BORDI := ["Spento", "2x", "4x"]
const RISOLUZIONI := [50, 75, 100]

static var percorso := "user://impostazioni.cfg"

var valori := BASE.duplicate()
var numero := SpinBox.new()
var cursore := HSlider.new()
var _rapidi: Array[Button] = []
var _voci := {}
var caselle := PannelloCaselle.new(self)
var video := PannelloVideo.new()
var _prima: Control   # chi aveva il fuoco della tastiera


func _ready() -> void:
	color = Color(0.03, 0.04, 0.055); set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); visible = false
	carica(); _leggi_finestra(); _costruisci(); add_child(caselle); add_child(video); video.torna = func() -> void: _voci.video.grab_focus()
	if ModoVideo.attivo(): valori.merge({ombre = 2, bordi = 2, risoluzione = 100, atmosfera = true, grana = true}, true)   # si registra sempre al massimo
	applica()


func apri() -> void: _prima = get_viewport().gui_get_focus_owner(); visible = true; _leggi_finestra(); _mostra(); _voci.fine.grab_focus()


func chiudi() -> void:
	numero.apply(); salva(); visible = false
	if is_instance_valid(_prima) and _prima.is_inside_tree(): _prima.grab_focus()


## Lo schermo intero lo ricorda Musica (opzioni del menu): qui si parte sempre da com'e la finestra adesso.
func _leggi_finestra() -> void:
	if DisplayServer.get_name() != "headless" and has_node("/root/Musica"): valori.schermo_intero = get_node("/root/Musica").schermo_intero()


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); chiudi()


func cambia(voce: String, v: Variant) -> void:
	valori[voce] = _valido(voce, v); applica(); salva(); _mostra()


## Un file rovinato o modificato a mano non deve rompere il gioco.
func _valido(voce: String, v: Variant) -> Variant:
	if typeof(v) == TYPE_FLOAT and typeof(BASE[voce]) == TYPE_INT: v = int(v)
	if typeof(v) != typeof(BASE[voce]): return BASE[voce]
	match voce:
		"fps": return clampi(v, FPS_MIN, FPS_MAX)
		"ombre": return clampi(v, 0, OMBRE.size() - 1)
		"bordi": return clampi(v, 0, BORDI.size() - 1)
		"risoluzione": return clampi(v, RISOLUZIONI[0], RISOLUZIONI[-1])
		"caselle": return clampi(v, 0, Caselle.STILI.size() - 1)
		"caselle_colore": return clampi(v, 0, Caselle.COLORI.size() - 1)
		"caselle_forza": return clampi(v, 0, Caselle.FORZE.size() - 1)
	return v


func carica() -> void:
	var f := ConfigFile.new()
	if f.load(percorso) != OK: return
	for voce: String in BASE: valori[voce] = _valido(voce, f.get_value("grafica", voce, BASE[voce]))


func salva() -> void:
	if ModoVideo.attivo(): return   # valgono solo per la registrazione
	var f := ConfigFile.new()
	for voce: String in valori: f.set_value("grafica", voce, valori[voce])
	f.save(percorso)


func applica() -> void:
	Engine.max_fps = valori.fps
	var vp := get_viewport(); vp.scaling_3d_scale = valori.risoluzione / 100.0
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][valori.bordi]
	var alte: bool = valori.ombre == 2
	vp.positional_shadow_atlas_size = 4096 if alte else 2048
	RenderingServer.directional_shadow_atlas_set_size(4096 if alte else 2048, true)
	for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if not l.has_meta("ombra"): l.set_meta("ombra", l.shadow_enabled)
		l.shadow_enabled = l.get_meta("ombra") and valori.ombre > 0
	Ambiente.attiva = valori.atmosfera; get_tree().call_group("atmosfera", "aggiorna"); Mappa.scegli_grana(valori.grana, get_tree())
	Narratore.scegli(valori.narratore); Smembra.attivo = valori.smembra and valori.sangue; Sangue.attivo = valori.sangue; get_tree().call_group("sangue", "aggiorna")
	Caselle.scegli(valori.caselle, valori.caselle_colore, valori.caselle_forza, get_tree())
	if DisplayServer.get_name() == "headless": return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if valori.vsync else DisplayServer.VSYNC_DISABLED)
	var pieno := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if pieno == valori.schermo_intero: return
	if has_node("/root/Musica"): get_node("/root/Musica").set_schermo_intero(valori.schermo_intero)
	else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if valori.schermo_intero else DisplayServer.WINDOW_MODE_WINDOWED)


# --- aspetto: volutamente semplice

func _costruisci() -> void:
	var centro := CenterContainer.new(); add_child(centro); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new(); col.custom_minimum_size.x = 640; col.add_theme_constant_override("separation", 16); centro.add_child(col)
	var t := Label.new(); t.text = "IMPOSTAZIONI"; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.add_theme_font_size_override("font_size", 40); col.add_child(t)
	var r := _riga(col, "Limite FPS")
	cursore.min_value = FPS_MIN; cursore.max_value = FPS_MAX; cursore.step = 1; cursore.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cursore.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(cursore)
	numero.min_value = FPS_MIN; numero.max_value = FPS_MAX; numero.step = 1; r.add_child(numero)
	cursore.value_changed.connect(func(v: float) -> void: cambia("fps", v)); numero.value_changed.connect(func(v: float) -> void: cambia("fps", v))
	r = _riga(col, ""); var acceso := StyleBoxFlat.new(); acceso.bg_color = Color(0.10, 0.36, 0.95); acceso.set_corner_radius_all(3); acceso.set_content_margin_all(4)
	for v: int in FPS_RAPIDI:
		var b := Button.new(); b.text = str(v); b.toggle_mode = true; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: cambia("fps", v)); r.add_child(b); _rapidi.append(b); b.add_theme_stylebox_override("pressed", acceso); b.add_theme_stylebox_override("hover_pressed", acceso)
	_spunta(col, "vsync", "Sincronia verticale (max Hz dello schermo)")
	_spunta(col, "schermo_intero", "Schermo intero")
	_scelta(col, "ombre", "Ombre", OMBRE, range(OMBRE.size()))
	_scelta(col, "bordi", "Bordi morbidi", BORDI, range(BORDI.size()))
	_scelta(col, "risoluzione", "Risoluzione 3D", RISOLUZIONI.map(func(x: int) -> String: return "%d%%" % x), RISOLUZIONI)
	_spunta(col, "atmosfera", "Atmosfera (polvere, fumo, fuoco, luci che tremano)")
	_spunta(col, "grana", "Muri e pavimenti consumati (spegni se il gioco rallenta)")
	_spunta(col, "sangue", "Sangue")
	_spunta(col, "smembra", "Smembramento (con il sangue acceso)")
	_spunta(col, "narratore", "Narratore (annuncia modalità, orde e risultato)")
	var cm := Button.new(); cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cm.text = "Caselle di movimento: stile e colore"; cm.pressed.connect(caselle.apri); _riga(col, "Caselle").add_child(cm); _voci["caselle"] = cm
	var vd := Button.new(); vd.size_flags_horizontal = Control.SIZE_EXPAND_FILL; vd.text = "Modalità video: registra filmati fluidi"; vd.pressed.connect(video.apri); _riga(col, "Video").add_child(vd); _voci["video"] = vd
	var rl := _riga(col, "Lingua / Language")
	for coppia in [["it", "ITALIANO"], ["en", "ENGLISH"]]:
		var bl := Button.new(); bl.text = coppia[1]; bl.toggle_mode = true; bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bl.pressed.connect(func() -> void: Lingua.imposta(coppia[0]); _mostra()); rl.add_child(bl); _voci["lingua_" + coppia[0]] = bl
	var fine := Button.new(); fine.text = "Indietro"; fine.custom_minimum_size.y = 50; fine.pressed.connect(chiudi); col.add_child(fine); _voci["fine"] = fine
	for n in col.find_children("*", "Control", true, false): if n != t: n.add_theme_font_size_override("font_size", 18)


func _riga(col: Control, testo: String) -> HBoxContainer:
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 10); col.add_child(r)
	var l := Label.new(); l.text = testo; l.custom_minimum_size.x = 180; r.add_child(l); return r


func _spunta(col: Control, voce: String, testo: String) -> void:
	var c := CheckButton.new(); c.text = testo; c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.toggled.connect(func(v: bool) -> void: cambia(voce, v)); _riga(col, "").add_child(c); _voci[voce] = c


func _scelta(col: Control, voce: String, testo: String, nomi: Array, valori_possibili: Array) -> void:
	var o := OptionButton.new(); o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in nomi.size(): o.add_item(nomi[i], valori_possibili[i])
	o.item_selected.connect(func(i: int) -> void: cambia(voce, o.get_item_id(i))); _riga(col, testo).add_child(o); _voci[voce] = o


func _mostra() -> void:
	cursore.set_value_no_signal(valori.fps); numero.set_value_no_signal(valori.fps)
	numero.get_line_edit().text = str(valori.fps)   # subito: chiudi() rilegge il testo
	for i in _rapidi.size(): _rapidi[i].set_pressed_no_signal(FPS_RAPIDI[i] == valori.fps)
	for voce in ["vsync", "schermo_intero", "atmosfera", "grana", "sangue", "smembra", "narratore"]: _voci[voce].set_pressed_no_signal(valori[voce])
	for voce in ["ombre", "bordi", "risoluzione"]: _voci[voce].select(_voci[voce].get_item_index(valori[voce]))
	for c in ["it", "en"]: _voci["lingua_" + c].set_pressed_no_signal(Lingua.codice == c)
	if caselle.visible: caselle.mostra()

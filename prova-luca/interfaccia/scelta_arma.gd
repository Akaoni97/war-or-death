class_name SceltaArma
extends ColorRect
## L'ARMERIA (richiesta di Nicholas, 25/12/2026): si apre sopra SCEGLI LA SQUADRA e da a un operatore un'arma del roster (carte/armeria.gd).
## A sinistra quelle che puo portare, al centro lui che la impugna, a destra i numeri a confronto con la sua di serie.
## Un click e l'arma e sua: la ricarica e si sente. PROVALA la fa sparare. FATTO o ESC chiudono.
## Quelle ancora da sbloccare (Carriera) hanno il lucchetto: si guardano e si provano, ma in partita non ci vanno.

signal chiusa

const CARTA := Vector2(226, 74)
const ALTA := 668.0
const LARGA := 480.0           # la scena e la scheda dei numeri
const FONDO_CARTA := Color(0.085, 0.10, 0.12)
const LATO := 0.38             # quanto puo sporgere di fianco la bocca della canna mentre spara
const VISTA := 18.5            # l'inquadratura delle armi corte
const CORPO := 0.25            # mezzo soldato: testa e petto restano nel quadro insieme a tutta la canna

static var _immagini := {}

var ruolo := -1
var in_mano := ""              # quella che il soldato tiene adesso: puo essere una ancora chiusa, solo da provare
var carte := {}                # nome dell'arma -> il suo bottone
var fatto := Button.new()
var prova := Button.new()
var soldato: Pedina
var effetti: Effetti
var _guarda := ""              # arma sotto il mouse: la scheda mostra i suoi numeri
var _chiuse := {}              # armi ancora da sbloccare -> quante vittorie mancano
var _nuove := []               # aperte dall'ultima vittoria e mai guardate
var _vinte := 0                # quante righe di Carriera.ARMI sono gia aperte
var _poi := []                 # cosa apre la prossima vittoria
var _chi := Label.new()
var _scala := Control.new()    # le vittorie fatte e cosa apre la prossima
var _elenco := VBoxContainer.new()
var _scheda := Control.new()
var _cornice := SubViewportContainer.new()
var _vetrina := SubViewport.new()
var _cam := Camera3D.new()
var _mat: ShaderMaterial
var _ora := 0.0
var _spinta := 0.0             # quanto l'ha girato chi trascina col mouse
var _spara := false
var _verso := 0.0              # quanto s'e girato verso chi guarda per sparare
var _lunga := 0.0              # quanto sporge la canna a riposo: da questo dipende quanto si allarga la camera
var _largo := 0.0              # quante volte VISTA. 0: appena aperta, si mette subito al suo posto


static func immagine(quale: String) -> Texture2D:
	if not _immagini.has(quale): _immagini[quale] = load("res://interfaccia/armi/%s.webp" % quale)
	return _immagini[quale]


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")
## Quella che ha in mano adesso.
func sua() -> String: return Armeria.nome_di(Libreria.armi.get(ruolo, ""), ruolo)


func _init() -> void:
	visible = false; color = Color(0.012, 0.012, 0.01); theme = Stile.tema(); z_index = 1; process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(centro)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 9); centro.add_child(v)
	for q: Array in [[Label.new(), "ARMERIA", 34, Stile.ORO, true], [_chi, "", 17, Stile.GRIGIO, false]]:
		var l: Label = q[0]; l.text = q[1]; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", q[2]); l.add_theme_color_override("font_color", q[3]); v.add_child(l)
		if q[4]: l.add_theme_font_override("font", Stile.TITOLI)
	_scala.custom_minimum_size = Vector2(0, 20); _scala.draw.connect(_disegna_scala); v.add_child(_scala)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26); v.add_child(h)
	_elenco.custom_minimum_size = Vector2(CARTA.x * 2 + 8, ALTA); _elenco.add_theme_constant_override("separation", 6); h.add_child(_elenco)
	var luce := TextureRect.new(); var t := GradientTexture2D.new(); t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.42); t.fill_to = Vector2(0.5, 1.05); t.gradient = Gradient.new(); t.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0]); t.gradient.colors = PackedColorArray([Color(0.17, 0.22, 0.30), Color(0.065, 0.08, 0.105), Color(0.03, 0.036, 0.045)])
	luce.texture = t; luce.custom_minimum_size = Vector2(LARGA, ALTA); h.add_child(luce)
	_cornice.stretch = true; _cornice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _cornice.mouse_default_cursor_shape = Control.CURSOR_DRAG; luce.add_child(_cornice)
	_vetrina.own_world_3d = true; _vetrina.transparent_bg = true; _vetrina.msaa_3d = Viewport.MSAA_4X; _cornice.add_child(_vetrina)
	_cornice.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: _spinta += e.relative.x * 0.011)
	_scheda.custom_minimum_size = Vector2(LARGA, ALTA); _scheda.draw.connect(_disegna_scheda); _scheda.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; h.add_child(_scheda)
	var giu := HBoxContainer.new(); giu.alignment = BoxContainer.ALIGNMENT_CENTER; giu.add_theme_constant_override("separation", 16); v.add_child(giu)
	for x: Array in [[prova, "PROVALA", _fuoco, 240], [fatto, "FATTO", _chiudi, 420]]:
		var b: Button = x[0]; b.text = x[1]; b.custom_minimum_size = Vector2(x[3], 54); b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 22); b.pressed.connect(x[2]); giu.add_child(b)
		b.add_theme_stylebox_override("focus", Stile.scatola(Color(0.12, 0.14, 0.17, 0.4), Stile.ORO))
	set_process(false)


## La scena si costruisce la prima volta che serve.
func _monta() -> void:
	if effetti != null: return
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.66, 0.74, 0.90); e.environment.ambient_light_energy = 0.62; _vetrina.add_child(e)
	for q: Array in [[Vector3(-38, 12, 0), Color(1.0, 0.95, 0.87), 1.9], [Vector3(-22, 196, 0), Color(0.55, 0.74, 1.0), 2.4], [Vector3(-10, 100, 0), Color(0.75, 0.84, 1.0), 0.6]]:
		var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_color = q[1]; l.light_energy = q[2]; _vetrina.add_child(l)
	_cam.fov = VISTA; _vetrina.add_child(_cam); _cam.look_at_from_position(Vector3(0.0, 1.18, 3.55), Vector3(0.0, 0.80, 0)); _cam.make_current()
	effetti = EffettiVetrina.new(); _vetrina.add_child(effetti)
	var m := Mappa.new(); _mat = m.make_material(Mappa.BLUE, 0.16); _mat.set_shader_parameter("fog_on", 0.0); m.free()


# --- apri, scegli, chiudi

func apri(r: int) -> void:
	ruolo = r; _guarda = ""; _spara = false; _verso = 0.0; _spinta = 0.0; _ora = 0.0; _largo = 0.0; visible = true; _monta(); _chiuse = Carriera.chiuse(); _nuove = Carriera.nuove(); _vinte = mini(Carriera.vittorie(), Carriera.ARMI.size()) if Carriera.attiva else Carriera.ARMI.size(); _poi = Carriera.prossime(); in_mano = sua()
	for n in _elenco.get_children(): _elenco.remove_child(n); n.queue_free()
	carte.clear(); var sue := Armeria.di(r); var prima: int = Armeria.ARMI[sue[0]].classe
	for c: int in [prima] + Armeria.CLASSI.keys().filter(func(k: int) -> bool: return k != prima):
		var quali := sue.filter(func(n: String) -> bool: return Armeria.ARMI[n].classe == c); if quali.is_empty(): continue
		var l := Label.new(); l.text = Armeria.CLASSI[c]; l.add_theme_font_size_override("font_size", 14); l.add_theme_color_override("font_color", Stile.KAKI); _elenco.add_child(l)
		var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 6); _elenco.add_child(g)
		for n: String in quali: carte[n] = _carta(g, n)
	if soldato != null: soldato.queue_free()
	soldato = Pedina.new(); _vetrina.add_child(soldato); var u := Unit.new(0, 0, r, Vector2i.ZERO); u.armamento = sua(); soldato.setup(u, _mat, Mappa.BLUE); soldato.position = Vector3.ZERO; _misura()
	soldato.espelle.connect(func(quanti: int) -> void: effetti.bossoli(soldato.espulsione(), _avanti(), quanti, soldato.grosso, soldato.a_pallini(), quanti > 1))
	set_process(true); carte[sua()].grab_focus(); _mostra(""); _dice()


func _carta(su: Node, n: String) -> Button:
	var b := Button.new(); b.custom_minimum_size = CARTA; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.draw.connect(_disegna_carta.bind(b, n)); b.pressed.connect(_sceglie.bind(n)); su.add_child(b)
	b.mouse_entered.connect(_mostra.bind(n)); b.mouse_exited.connect(_mostra.bind("")); b.focus_entered.connect(_mostra.bind(n)); b.focus_exited.connect(_mostra.bind(""))
	return b


func _mostra(n: String) -> void: _guarda = n; _scheda.queue_redraw(); _scala.queue_redraw(); for q: String in carte: carte[q].queue_redraw()


## Sotto il titolo: chi e, e se quella che tiene in mano e solo da provare.
func _dice() -> void:
	var prova_e_basta := _chiuse.has(in_mano); _chi.add_theme_color_override("font_color", Stile.ORO if prova_e_basta else Stile.GRIGIO)
	if prova_e_basta: _chi.text = "%s è ancora da sbloccare: qui la puoi provare, in partita resta %s" % [Armeria.ARMI[in_mano].nome, Armeria.ARMI[sua()].nome]
	else: _chi.text = "%s  ·  scegli con che arma combatte. Resta sua finché non la cambi" % Libreria.NOMI[ruolo].to_upper()


func _sceglie(n: String) -> void:
	if not _chiuse.has(n): Libreria.impugna(ruolo, n)
	in_mano = n; _dice(); _spara = false; soldato.prendi(n); _misura(); soldato.pose("ready"); soldato.ricarica()
	if _ag(): _ag().armi.carica([soldato.suono()]); _ag().armi.ricarica(soldato.suono(), Vector3.INF, Vector3.INF)
	_mostra(n)


## Quanto sporge la canna quando l'arma e a riposo.
func _misura() -> void: var p := soldato; p.ossa.applica(p._pose.ready); var b := p.bocca(); _lunga = Vector2(b.x, b.z).length(); p.ossa.applica(p._ora)


func _chiudi() -> void:
	if _ag(): _ag().ui_click()
	Carriera.viste(carte.keys()); visible = false; set_process(false); chiusa.emit()


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: _chiudi(); get_viewport().set_input_as_handled()


# --- la scena

func _avanti() -> Vector3: return Vector3(sin(soldato._yaw), 0, cos(soldato._yaw))


func _process(dt: float) -> void:
	if not visible or soldato == null: return
	_ora += dt; _verso = move_toward(_verso, float(_spara), dt * 4.5); var y := deg_to_rad(-58.0 + 24.0 * sin(_ora * 0.45)) + _spinta
	var b := soldato.bocca(); var k := smoothstep(0.0, 1.0, _verso); var lungo := maxf(LATO, Vector2(b.x, b.z).length())
	# le armi lunghe allargano l'inquadratura: lui e tutta la canna ci stanno insieme
	var t := tan(deg_to_rad(VISTA / 2.0)) * _vetrina.size.x / _vetrina.size.y
	var serve := maxf(1.0, (CORPO + _lunga) / (_cam.position.z * t * 1.84)); _largo = serve if _largo == 0.0 else lerpf(_largo, serve, 1.0 - exp(-7.0 * dt)); _cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(VISTA / 2.0)) * _largo)); _cam.v_offset = -0.2 * (_largo - 1.0)
	# quando punta, la canna e la vampa devono restare nel quadro: si gira quanto basta e la camera le va incontro
	var lato := LATO * _largo / lungo; var dentro := asin(clampf(sin(y), -lato, lato))
	soldato._yaw = lerp_angle(y, PI - dentro if cos(y) < 0.0 else dentro, k)
	var mezzo := (_cam.position.z - b.z) * t * _largo * 0.90   # a riposo la camera segue la canna solo quanto basta
	_cam.h_offset = lerpf(b.x - clampf(b.x, -mezzo, mezzo), clampf(0.27 * lungo - 0.02, 0.1, 0.25) * clampf(sin(soldato._yaw) * 3.0, -1.0, 1.0), k)
	soldato._yaw_meta = soldato._yaw; soldato._orienta(); soldato.respira(dt)


## Una raffica nel vuoto: come suona, come rincula, quanta vampa fa.
func _fuoco() -> void:
	if _spara: return
	_spara = true; var p := soldato; var n: int = p.raffica[0]; p.pose("aim"); await get_tree().create_timer(Pedina.MIRA).timeout
	if not is_instance_valid(p) or not _spara: return
	if _ag(): _ag().armi.assaggio(p.suono(), n)
	for i in n:
		effetti.sparo(p.bocca(), _avanti(), p.grosso, p.espulsione() if p.da_sola() else Vector3.INF, p.a_pallini())
		if i < n - 1: await get_tree().create_timer(p.raffica[1]).timeout
		if not is_instance_valid(p) or not _spara: return
	await get_tree().create_timer(0.9).timeout
	if is_instance_valid(p) and _spara: p.pose("ready"); _spara = false


# --- disegno

## Una tacca per vittoria: piene quelle fatte. Con il mouse su un'arma chiusa si accende il bordo di quella che la apre.
func _disegna_scala() -> void:
	var c := _scala; var tutte := Carriera.ARMI.size(); var t := Vector2(26, 12); var passo := t.x + 6.0; var y := 15.0; var prime := "VITTORIE CONTRO IL COMPUTER"
	var fine := "la prossima apre %s" % Carriera.elenco(_poi) if not _poi.is_empty() else "hai aperto tutte le armi"; var x := (c.size.x - Stile.largo(Stile.PIANO, prime, 14) - Stile.largo(Stile.PIANO, fine, 15) - passo * tutte - 28) / 2
	Stile.scrivi(c, Stile.PIANO, prime, Vector2(x, y), 14, Stile.KAKI, 3); x += Stile.largo(Stile.PIANO, prime, 14) + 14; var questa := Carriera.quando(_guarda) if _chiuse.has(_guarda) else 0
	for i in tutte:
		var r := Rect2(Vector2(x + i * passo, y - 11), t); if i + 1 == questa: Stile.tacca(c, r.grow(2.5), Stile.CHIARO)
		Stile.tacca(c, r, Stile.ORO if i < _vinte else (Color(0.27, 0.29, 0.32) if i + 1 != questa else Color(0.42, 0.36, 0.22)))
	Stile.scrivi(c, Stile.PIANO, fine, Vector2(x + passo * tutte + 8, y), 15, Stile.CHIARO, 3)


func _disegna_carta(b: Button, n: String) -> void:
	var r := Rect2(Vector2.ZERO, b.size); var mia := n == sua(); var sopra := b.is_hovered() or b.has_focus(); var a: Dictionary = Armeria.ARMI[n]; var chiusa_ancora := _chiuse.has(n)
	b.draw_rect(r, FONDO_CARTA.lightened(0.07) if sopra else (FONDO_CARTA.darkened(0.35) if chiusa_ancora else FONDO_CARTA)); b.draw_rect(Rect2(0, 0, r.size.x, r.size.y * 0.6), Color(0.35, 0.42, 0.52, 0.05 if chiusa_ancora else 0.13)); b.draw_rect(r, Stile.ORO if mia else (Color(Stile.CHIARO, 0.7) if sopra or n == in_mano else Color(0.34, 0.37, 0.41, 0.8)), false, 2.0 if mia else 1.0)
	b.draw_texture_rect(immagine(n), Rect2(21, -2, 184, 64.4), false, Color(0.55, 0.60, 0.70, 0.5) if chiusa_ancora else Color.WHITE); Stile.scrivi(b, Stile.TITOLI, a.nome, Vector2(9, r.size.y - 8), 16, Stile.ORO if mia else (Color(0.58, 0.60, 0.62) if chiusa_ancora else Stile.CHIARO), 4)
	if chiusa_ancora:
		var fra := "fra " + Carriera.quante(_chiuse[n]); var x := r.size.x - 9 - Stile.largo(Stile.PIANO, fra, 12); Stile.scrivi(b, Stile.PIANO, fra, Vector2(x, r.size.y - 9), 12, Stile.ORO, 3); Stile.lucchetto(b, Vector2(x - 11, r.size.y - 12), 1.0); return
	if n in _nuove: Stile.scrivi(b, Stile.TITOLI, "NUOVA", Vector2(r.size.x - 9 - Stile.largo(Stile.TITOLI, "NUOVA", 12), 17), 12, Stile.ORO, 4)
	var nota := ("IN MANO" if in_mano == n else "IN PARTITA") if mia else ("DI SERIE" if n == Armeria.DI_SERIE[ruolo] else ""); if nota != "": Stile.scrivi(b, Stile.PIANO, nota, Vector2(r.size.x - 9 - Stile.largo(Stile.PIANO, nota, 12), r.size.y - 9), 12, Stile.ORO if mia else Stile.GRIGIO, 3)


func _disegna_scheda() -> void:
	if ruolo < 0: return
	var n := _guarda if _guarda != "" else in_mano; var a: Dictionary = Armeria.ARMI[n]; var s: Dictionary = Armeria.ARMI[Armeria.DI_SERIE[ruolo]]; var c := _scheda; var w := LARGA
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Stile.FONDO); c.draw_rect(Rect2(0, 0, w, 196), Color(0.35, 0.42, 0.52, 0.10)); c.draw_rect(Rect2(0, 0, w, 3), Stile.ORO); c.draw_texture_rect(immagine(n), Rect2(12, 16, 456, 159.6), false)
	if _chiuse.has(n): var fra := "SI APRE FRA " + Carriera.quante(_chiuse[n]).to_upper(); var m := Stile.largo(Stile.TITOLI, fra, 15) / 2; Stile.fascia(c, Rect2(w / 2 - m - 44, 166, m * 2 + 88, 30), Stile.ORO, 12.0); Stile.centro(c, Stile.TITOLI, fra, Vector2(w / 2 + 10, 187), 15, Stile.ORO, 3); Stile.lucchetto(c, Vector2(w / 2 - m - 10, 183), 1.25)
	Stile.scrivi(c, Stile.TITOLI, a.nome, Vector2(20, 232), 38, Stile.CHIARO); var cl: String = Armeria.CLASSE_DI[a.classe]; Stile.scrivi(c, Stile.PIANO, cl, Vector2(w - 20 - Stile.largo(Stile.PIANO, cl, 16), 230), 16, Stile.KAKI, 3)
	c.draw_multiline_string(Stile.PIANO, Vector2(20, 262), Lingua.t(a.dice), HORIZONTAL_ALIGNMENT_LEFT, w - 40, 17, 2, Stile.GRIGIO)
	var y := 326.0; var passo: int = Unit.MOVE[ruolo]
	for q: Array in [["DANNO ALLO SCOPERTO", a.danno, s.danno, 4, "%d"], ["DANNO DIETRO UN RIPARO", a.coperto, s.coperto, 4, "%d"], ["MIRA", a.mira, s.mira, 100, "%d%%"], ["GITTATA", a.gittata, s.gittata, 12, "%d"], ["MOVIMENTO", passo + a.passo, passo + s.passo, 6, "%d"]]:
		var val: String = q[4] % q[1]; var di: int = q[1] - q[2]; var col: Color = Stile.CHIARO if di == 0 else (Stile.VITA if di > 0 else Stile.POCA)
		Stile.scrivi(c, Stile.PIANO, q[0], Vector2(20, y), 14, Stile.GRIGIO, 3); Stile.scrivi(c, Stile.TITOLI, val, Vector2(w - 20 - Stile.largo(Stile.TITOLI, val, 22), y + 1), 22, col, 4)
		if di != 0: var t: String = "%+d" % di; Stile.scrivi(c, Stile.PIANO, t, Vector2(w - 34 - Stile.largo(Stile.TITOLI, val, 22) - Stile.largo(Stile.PIANO, t, 15), y), 15, col, 3)
		_barra(c, Rect2(20, y + 10, w - 40, 11), q[1], q[2], q[3], q[3] <= 12, col); y += 51
	var note: Array[String] = []
	if a.muta: note.append("SILENZIATA: chi è lontano non sente da dove spari")
	if ruolo in Passante.RUOLI: note.append("COLPO PASSANTE: %d danno a chi sta dietro il bersaglio" % Passante.DANNO)
	if a.classe == Armeria.Classe.PISTOLA: note.append("NELLA FONDINA: colpi senza fine, si comincia col fucile di serie")
	for t in note: Stile.tacca(c, Rect2(20, y - 9, 15, 9), Stile.ORO); Stile.scrivi(c, Stile.PIANO, t, Vector2(44, y), 15, Stile.CHIARO, 3); y += 26
	Stile.scrivi(c, Stile.PIANO, "La tacca bianca è l'arma di serie: %s" % s.nome if n != Armeria.DI_SERIE[ruolo] else "È l'arma di serie: tutte le altre si confrontano con questa", Vector2(20, ALTA - 14), 13, Color(Stile.GRIGIO, 0.75), 3)


## Piena fino al valore; verde o rosso il pezzo in piu o in meno rispetto a quella di serie.
func _barra(c: Control, r: Rect2, v: float, base: float, tutto: float, a_tacche: bool, col: Color) -> void:
	var x := func(k: float) -> float: return r.position.x + r.size.x * clampf(k / tutto, 0.0, 1.0)
	c.draw_rect(r, Color(1, 1, 1, 0.07)); c.draw_rect(Rect2(r.position, Vector2(x.call(minf(v, base)) - r.position.x, r.size.y)), Color(Stile.CHIARO, 0.82))
	if v != base: var da: float = x.call(minf(v, base)); c.draw_rect(Rect2(da, r.position.y, x.call(maxf(v, base)) - da, r.size.y), Color(col, 0.95 if v > base else 0.45))
	if a_tacche: for i in range(1, int(tutto)): c.draw_rect(Rect2(x.call(i) - 1, r.position.y, 2, r.size.y), Stile.FONDO)
	c.draw_rect(Rect2(x.call(base) - 1.5, r.position.y - 4, 3, r.size.y + 8), Color.WHITE)

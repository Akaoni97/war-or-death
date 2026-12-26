class_name SelezioneSquadra
extends ColorRect
## Prima della partita: in alto la squadra, sotto la libreria degli operatori (Luca, 23/12/2026).
## Sotto ogni operatore scelto: in cosa e esperto, un riquadro con le sue specialita e la sua arma. Click sull'arma = ARMERIA (scelta_arma.gd).
## Click su un operatore = entra nel primo posto libero; click su chi e gia in squadra = esce. Si parte a squadra piena.

signal pronta
signal indietro

const COLONNE := 10
const CASELLE := 20            # la griglia mostra almeno questi posti: quelli vuoti aspettano operatori nuovi
const GRANDE := Vector2(138, 195)     # l'immagine di chi e in squadra
const POSTO := Vector2(244, 334)      # immagine, didascalia e riquadro
const PICCOLA := Vector2(94, 133)
const ARMA := Vector2(244, 94)        # la striscia con l'arma

var quanti := Battle.IN_SQUADRA   # i posti da riempire: nell'Incursione sono quattro
var squadra: Array = []        # per posto: ruolo, o -1 se vuoto
var posti: Array[Button] = []
var griglia: Array[Button] = []
var armi: Array[Button] = []   # sotto ogni posto, l'arma di chi c'e
var armeria := SceltaArma.new()
var inizia := Button.new()
var btn_indietro := Button.new()
var _modo := Label.new()
var _nome := Label.new()
var _testo := Label.new()
var _guarda := -1              # ruolo sotto il mouse
var _con_armi := true          # nella sopravvivenza zombie ognuno ha la sua di serie
var _alla_pari := false        # DeathMatch online: armi di serie per tutti e due (partita/partita_armi.gd)
var _nuove := []               # armi appena sbloccate e mai guardate: chi le puo portare ha il segno
var _scorri := ScrollContainer.new()


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void:
	visible = false; color = Color(0.012, 0.012, 0.01, 0.9); theme = Stile.tema(); z_index = 20


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(centro)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 9); centro.add_child(v)
	_riga(v, Label.new(), "SCEGLI LA SQUADRA", 34, Stile.ORO, true); _riga(v, _modo, "", 17, Stile.GRIGIO)
	var su := HBoxContainer.new(); su.alignment = BoxContainer.ALIGNMENT_CENTER; su.add_theme_constant_override("separation", 14); v.add_child(su)
	for i in Battle.IN_SQUADRA:
		var chi := func() -> int: return squadra[i] if i < squadra.size() else -1
		var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 6); su.add_child(col); posti.append(_casella(col, POSTO, _disegna_posto.bind(i), _togli.bind(i), chi)); armi.append(_casella(col, ARMA, _disegna_arma.bind(i), _apri_armi.bind(i), chi))
	_riga(v, _nome, "", 20, Stile.CHIARO, true); _riga(v, _testo, "", 17, Stile.GRIGIO)
	var scorri := _scorri; scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scorri.follow_focus = true; scorri.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(scorri)
	var g := GridContainer.new(); g.columns = COLONNE; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); scorri.add_child(g)
	for i in maxi(CASELLE, ceili(Libreria.ELENCO.size() / float(COLONNE)) * COLONNE):
		var pieno := i < Libreria.ELENCO.size(); var b := _casella(g, PICCOLA, _disegna_libreria.bind(i), _scegli.bind(i), func() -> int: return Libreria.ELENCO[i].ruolo if pieno else -1)
		b.disabled = not pieno; b.focus_mode = Control.FOCUS_ALL if pieno else Control.FOCUS_NONE
		griglia.append(b)
	var giu := HBoxContainer.new(); giu.alignment = BoxContainer.ALIGNMENT_CENTER; giu.add_theme_constant_override("separation", 16); v.add_child(giu)
	for x in [[btn_indietro, "INDIETRO", _indietro, 240], [inizia, "INIZIA", _via, 420]]:
		var b: Button = x[0]; b.text = x[1]; b.custom_minimum_size = Vector2(x[3], 54); b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 22); b.pressed.connect(x[2]); giu.add_child(b)
		b.add_theme_stylebox_override("focus", Stile.scatola(Color(0.12, 0.14, 0.17, 0.4), Stile.ORO))
	add_child(armeria); armeria.chiusa.connect(func() -> void: _nuove = Carriera.nuove(); _mostra(-1); armi[maxi(0, squadra.find(armeria.ruolo))].grab_focus())


func _riga(v: Node, l: Label, t: String, corpo: int, c: Color, titolo := false) -> void:
	l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", c)
	if titolo: l.add_theme_font_override("font", Stile.TITOLI)
	v.add_child(l)


## ruolo: chi c'e in quella casella adesso, per la descrizione.
func _casella(su: Node, mis: Vector2, disegna: Callable, premi: Callable, ruolo: Callable) -> Button:
	var b := Button.new(); b.custom_minimum_size = mis; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.draw.connect(disegna); b.pressed.connect(premi)
	b.mouse_entered.connect(func() -> void: _mostra(ruolo.call())); b.mouse_exited.connect(func() -> void: _mostra(-1))
	b.focus_entered.connect(func() -> void: _mostra(ruolo.call()))
	su.add_child(b); return b


# --- scelta

## con_armi: false dove il roster non si usa. La libreria allora mostra due file, altrimenti una e il resto scorre.
func apri(modo: String, con_armi := true) -> void:
	_con_armi = con_armi; _alla_pari = modo.begins_with("DEATHMATCH ONLINE"); for b in armi: b.visible = con_armi
	for i in posti.size(): (posti[i].get_parent() as Control).visible = i < quanti
	_scorri.custom_minimum_size = Vector2(COLONNE * (PICCOLA.x + 10) + 12, (1 if con_armi else 2) * (PICCOLA.y + 10) + 4)
	_modo.text = modo; squadra = Libreria.ricorda(quanti); Libreria.ricorda_armi(); _nuove = Carriera.nuove(); visible = true; _mostra(-1); inizia.grab_focus()


func piena() -> bool: return Libreria.valida(squadra, quanti)


func _scegli(i: int) -> void:
	var r: int = Libreria.ELENCO[i].ruolo; var dove := squadra.find(r)
	if dove >= 0: _togli(dove); return
	dove = squadra.find(-1)
	if dove < 0: _mostra(r); _testo.text = "Squadra piena: prima togli qualcuno."; _testo.add_theme_color_override("font_color", Stile.POCA); return
	squadra[dove] = r
	if _ag(): _ag().ui_click()
	_mostra(r)


func _togli(posto: int) -> void:
	if squadra[posto] < 0: return
	squadra[posto] = -1
	if _ag(): _ag().ui_click()
	_mostra(-1)


func _apri_armi(posto: int) -> void:
	if posto >= squadra.size() or squadra[posto] < 0 or _alla_pari: return
	if _ag(): _ag().ui_click()
	armeria.apri(squadra[posto])


func _via() -> void:
	if not piena(): return
	if _ag(): _ag().ui_click()
	Libreria.scegli(squadra); visible = false; pronta.emit()


func _indietro() -> void:
	if _ag(): _ag().ui_click()
	visible = false; indietro.emit()


func _input(ev: InputEvent) -> void:
	if visible and not armeria.visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: _indietro(); get_viewport().set_input_as_handled()


# --- disegno

func _mostra(ruolo: int) -> void:
	_guarda = ruolo; var mancano := squadra.count(-1); inizia.disabled = not piena(); _testo.add_theme_color_override("font_color", Stile.GRIGIO)
	if ruolo >= 0:
		var scudo: int = UnitaCarte.SCUDO.get(ruolo, 0); var a := _arma(ruolo)
		_nome.text = "%s   ·   vita %d%s   ·   movimento %d   ·   gittata %d" % [Libreria.NOMI[ruolo].to_upper(), UnitaCarte.VITA[ruolo], " + scudo %d" % scudo if scudo > 0 else "", Unit.MOVE[ruolo] + a.passo, a.gittata]; _testo.text = Libreria.voce(ruolo).fa
		if not _con_armi: var v: Dictionary = Mana.ELENCO[Mana.di(ruolo)]; _testo.text = "Contro i morti: %s, %d mana. %s." % [v.nome.to_upper(), v.mana, v.dice[0].to_upper() + v.dice.substr(1)]
	else:
		_nome.text = "SQUADRA PRONTA" if mancano == 0 else ("MANCA 1 OPERATORE" if mancano == 1 else "MANCANO %d OPERATORI" % mancano); _testo.text = "Click su un operatore per metterlo in squadra, click di nuovo per toglierlo." + (" Online si combatte alla pari: armi di serie per tutti e due." if _alla_pari else " Click sull'arma per cambiarla." if _con_armi else "")
	for b in posti + griglia + armi: b.queue_redraw()


func _scelta(ruolo: int) -> String: return Libreria.armi.get(ruolo, "") if _con_armi and not _alla_pari else ""
func _arma(ruolo: int) -> Dictionary: return Armeria.arma(_scelta(ruolo), ruolo)


func _dati(ruolo: int, b: Button, numero: String) -> Dictionary:
	var scudo: int = UnitaCarte.SCUDO.get(ruolo, 0); var vita: int = UnitaCarte.VITA[ruolo]
	return {ruolo = ruolo, squadra = 0, numero = numero, nome = Libreria.NOMI[ruolo], vita = vita, vita_max = vita, scudo = scudo, azioni = Unit.MAX_AP, scelto = false, sopra = b.is_hovered() or b.has_focus(), nota = "", nota_colore = Stile.AZIONE, carte = [], carte_max = 0}


func _disegna_posto(i: int) -> void:
	var b := posti[i]
	if i >= squadra.size(): return
	b.draw_set_transform(Vector2((b.size.x - GRANDE.x) / 2, 0))
	if squadra[i] < 0: _vuota(b, GRANDE, str(i + 1), "LIBERO", Color(Stile.ORO, 0.7)); b.draw_set_transform(Vector2.ZERO); return
	var r: int = squadra[i]; Stile.operatore(b, GRANDE, _dati(r, b, str(i + 1))); b.draw_set_transform(Vector2.ZERO)
	var x := b.size.x / 2; var y := GRANDE.y + 20; Stile.centro(b, Stile.PIANO, Libreria.voce(r).esperto, Vector2(x, y), 15, Stile.CHIARO)
	var q := Rect2(0, y + 9, b.size.x, b.size.y - y - 9); b.draw_rect(q, Color(Stile.FONDO, 0.92)); b.draw_rect(q, Color(Stile.ORO, 0.45), false, 1.0); b.draw_rect(Rect2(q.position, Vector2(q.size.x, 2)), Stile.ORO)
	var scarti := Libreria.scarti(r); var righe := []   # a due a due: verde a favore, rosso contro
	for k in range(0, scarti.size(), 2): righe.append(scarti.slice(k, k + 2))
	for t in Libreria.speciali(r): righe.append([[t, null]])
	y = q.position.y + (q.size.y - righe.size() * 22) / 2 + 16
	for riga in righe:
		var testo := "    ".join(riga.map(func(v: Array) -> String: return v[0])); var px := x - Stile.largo(Stile.PIANO, testo, 14) / 2
		for v in riga: Stile.scrivi(b, Stile.PIANO, v[0], Vector2(px, y), 14, Stile.CHIARO if v[1] == null else (Stile.VITA if v[1] else Stile.POCA)); px += Stile.largo(Stile.PIANO, v[0] + "    ", 14)
		y += 22


## La sua arma: com'e fatta, come si chiama, i numeri che contano.
func _disegna_arma(i: int) -> void:
	var b := armi[i]; var r := Rect2(Vector2.ZERO, b.size)
	if i >= squadra.size() or squadra[i] < 0: b.draw_rect(r, Color(Stile.FONDO, 0.5)); b.draw_rect(r, Color(0.42, 0.45, 0.48, 0.25), false, 1.0); return
	var a := _arma(squadra[i]); var sopra := b.is_hovered() or b.has_focus()
	b.draw_rect(r, SceltaArma.FONDO_CARTA.lightened(0.08) if sopra else SceltaArma.FONDO_CARTA); b.draw_rect(Rect2(0, 0, r.size.x, 56), Color(0.35, 0.42, 0.52, 0.13)); b.draw_rect(r, Stile.ORO if sopra else Color(0.34, 0.37, 0.41, 0.9), false, 1.5 if sopra else 1.0)
	b.draw_texture_rect(SceltaArma.immagine(Armeria.nome_di(_scelta(squadra[i]), squadra[i])), Rect2(25, -3, 194, 67.9), false)
	Stile.scrivi(b, Stile.TITOLI, a.nome, Vector2(9, 72), 16, Stile.CHIARO, 4)
	if _alla_pari: Stile.scrivi(b, Stile.PIANO, "DI SERIE", Vector2(r.size.x - 9 - Stile.largo(Stile.PIANO, "DI SERIE", 12), 71), 12, Stile.GRIGIO, 3)
	elif _nuove.any(func(n: String) -> bool: return Armeria.puo(squadra[i], n)): var m := Stile.largo(Stile.TITOLI, "ARMA NUOVA", 12); b.draw_rect(Rect2(r.size.x - m - 18, 58, m + 12, 18), Stile.ORO); b.draw_string(Stile.TITOLI, Vector2(r.size.x - m - 12, 71), Lingua.t("ARMA NUOVA"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.08, 0.07, 0.04))
	else: Stile.scrivi(b, Stile.PIANO, "CAMBIA", Vector2(r.size.x - 9 - Stile.largo(Stile.PIANO, "CAMBIA", 12), 71), 12, Stile.ORO if sopra else Color(Stile.ORO, 0.75), 3)
	var t := "danno %d   mira %d%%   gittata %d" % [a.danno, a.mira, a.gittata] + ("   muta" if a.muta else ""); Stile.scrivi(b, Stile.PIANO, t, Vector2(9, 88), 12, Stile.GRIGIO, 3)


func _disegna_libreria(i: int) -> void:
	var b := griglia[i]
	if i >= Libreria.ELENCO.size(): _vuota(b, b.size, "?", "", Color(0.42, 0.45, 0.48, 0.3)); return
	var r: int = Libreria.ELENCO[i].ruolo; var d := _dati(r, b, ""); var dove := squadra.find(r)
	if dove >= 0: d.velo = true; d.numero = str(dove + 1); d.nota = "IN SQUADRA"
	Stile.operatore(b, b.size, d)


func _vuota(b: Button, mis: Vector2, segno: String, sotto: String, c: Color) -> void:
	var r := Rect2(Vector2.ZERO, mis).grow(-3); b.draw_rect(r, Color(Stile.FONDO, 0.8)); b.draw_rect(r, c, false, 1.5)
	Stile.centro(b, Stile.TITOLI, segno, mis * Vector2(0.5, 0.56), roundi(mis.x * 0.34), c)
	if sotto != "": Stile.centro(b, Stile.PIANO, sotto, mis * Vector2(0.5, 0.78), 15, c)

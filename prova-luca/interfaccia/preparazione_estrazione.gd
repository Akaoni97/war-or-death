class_name PreparazioneEstrazione
extends ColorRect
## Prima di una spedizione: la storia, i cinque operatori con quello che indossano, e sotto l'armadio di casa (carte/armadio.gd).
## Click su un operatore = e lui che si veste. Click su una cosa dell'armadio = la prende lui. Click su una cosa che indossa = torna nell'armadio.
## INIZIA porta via dall'armadio quello che hanno addosso: da li in poi e in gioco.

signal pronta
signal indietro

const CARTA := Vector2(120, 170)
const COLONNA := 268.0
const VERDE := Color(0.45, 1.0, 0.62)

var armadio: Armadio
var storia := {}
var scelto := 0
var operatori: Array[Button] = []
var slot: Array[Button] = []             # per operatore, di fila: arma, seconda arma, tasche
var ripiani := HFlowContainer.new()
var inizia := Button.new()
var btn_indietro := Button.new()
var _titolo := Label.new()
var _testo := Label.new()
var _nota := Label.new()
var _conta := Label.new()


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void: visible = false; color = Color(0.010, 0.014, 0.012, 0.95); theme = Stile.tema(); z_index = 20


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(centro)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); centro.add_child(v)
	_riga(v, _titolo, 32, VERDE, true); _riga(v, _testo, 17, Stile.CHIARO); _testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _testo.custom_minimum_size = Vector2(1180, 48)
	var su := HBoxContainer.new(); su.alignment = BoxContainer.ALIGNMENT_CENTER; su.add_theme_constant_override("separation", 14); v.add_child(su)
	for i in Battle.IN_SQUADRA:
		var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 5); su.add_child(col)
		operatori.append(_casella(col, Vector2(COLONNA, CARTA.y), _disegna_operatore.bind(i), _scegli.bind(i), ""))
		for k in 2: slot.append(_casella(col, Vector2(COLONNA, 52), _disegna_arma.bind(i, k), _togli.bind(i, k), ""))
		var tasche := HBoxContainer.new(); tasche.add_theme_constant_override("separation", 5); col.add_child(tasche)
		for k in Estrazione.TASCHE: slot.append(_casella(tasche, Vector2((COLONNA - 5.0 * (Estrazione.TASCHE - 1)) / Estrazione.TASCHE, 46), _disegna_tasca.bind(i, k), _togli.bind(i, 2 + k), ""))
	_riga(v, _conta, 20, Stile.ORO, true)
	var scorri := ScrollContainer.new(); scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scorri.custom_minimum_size = Vector2(COLONNA * 5 + 56, 178); scorri.follow_focus = true; v.add_child(scorri)
	ripiani.add_theme_constant_override("h_separation", 8); ripiani.add_theme_constant_override("v_separation", 8); ripiani.size_flags_horizontal = Control.SIZE_EXPAND_FILL; scorri.add_child(ripiani)
	_riga(v, _nota, 16, Stile.GRIGIO)
	var giu := HBoxContainer.new(); giu.alignment = BoxContainer.ALIGNMENT_CENTER; giu.add_theme_constant_override("separation", 16); v.add_child(giu)
	for x in [[btn_indietro, "INDIETRO", _indietro, 240], [inizia, "INIZIA LA SPEDIZIONE", _via, 420]]:
		var b: Button = x[0]; b.text = x[1]; b.custom_minimum_size = Vector2(x[3], 54); b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 22); b.pressed.connect(x[2]); giu.add_child(b); b.add_theme_stylebox_override("focus", Stile.scatola(Color(0.12, 0.14, 0.17, 0.4), VERDE))


func _riga(v: Node, l: Label, corpo: int, c: Color, titolo := false) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", c); v.add_child(l)
	if titolo: l.add_theme_font_override("font", Stile.TITOLI)


func _casella(su: Node, mis: Vector2, disegna: Callable, premi: Callable, dice: String) -> Button:
	var b := Button.new(); b.custom_minimum_size = mis; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	if disegna.is_valid(): b.draw.connect(disegna)
	b.pressed.connect(premi)
	if dice != "": b.mouse_entered.connect(func() -> void: _nota.text = dice)
	b.mouse_exited.connect(_consiglio); su.add_child(b); return b


## Una cosa sul ripiano: si disegna da se, con quante ce ne sono.
func _cosa(mis: Vector2, disegna: Callable, quale: Variant, quante: int, premi: Callable, dice: String) -> void:
	var b := _casella(ripiani, mis, Callable(), premi.bind(quale), dice); b.set_meta("cosa", quale); b.draw.connect(func() -> void: disegna.call(b, quale, quante))


# --- scelte

func apri(a: Armadio) -> void:
	armadio = a; var tornata := a.recupera(); storia = Estrazione.STORIE.pick_random(); scelto = 0; visible = true
	_titolo.text = storia.titolo; _testo.text = storia.testo; _aggiorna()
	if tornata: _nota.text = "L'ultima spedizione si è interrotta: quello che era partito da casa è tornato nell'armadio."
	inizia.grab_focus()


func _suona() -> void: if _ag(): _ag().ui_click()


func _scegli(i: int) -> void: scelto = i; _suona(); _aggiorna()


func _togli(i: int, k: int) -> void:
	scelto = i; var fatto := armadio.togli_arma(i, ["arma", "altra"][k]) if k < 2 else armadio.togli_roba(i, k - 2)
	if fatto: armadio.salva()
	_suona(); _aggiorna()


func _prendi_arma(nome: String) -> void:
	if armadio.dai_arma(scelto, nome): armadio.salva(); _suona()
	_aggiorna()


func _prendi_roba(id: int) -> void:
	var si := armadio.dai_roba(scelto, id)
	if si: armadio.salva(); _suona()
	_aggiorna()
	if not si: _nota.text = "%s ha le tasche piene: prima rimetti qualcosa nell'armadio." % _nome(scelto)


func _via() -> void:
	_suona(); var partita := load("res://partita/partita_estrazione.gd"); partita.prossima = {armadio = armadio, equip = armadio.parte(), storia = storia.id}; visible = false; pronta.emit()


func _indietro() -> void: _suona(); visible = false; indietro.emit()


func _input(ev: InputEvent) -> void:
	if is_visible_in_tree() and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: _indietro(); get_viewport().set_input_as_handled()


# --- disegno

func _nome(i: int) -> String: return Estrazione.NOMI[Estrazione.ASPETTI[i]]
static func _numeri(n: String) -> String: var a: Dictionary = Armeria.ARMI[n]; return "%s: danno %d, ai ripari %d, mira %d%%, gittata %d, movimento %d%s" % [a.nome, a.danno, a.coperto, a.mira, a.gittata, maxi(1, Estrazione.PASSO + a.passo), ", silenziata" if a.muta else ""]


func _consiglio() -> void: _nota.text = "Si veste %s: clicca una cosa nell'armadio per dargliela, clicca quello che indossa per rimetterla a posto. Chi non torna perde tutto." % _nome(scelto)


func _aggiorna() -> void:
	for c in ripiani.get_children(): ripiani.remove_child(c); c.queue_free()
	var tot := 0
	for n: String in Armeria.ARMI: if armadio.armi.has(n): tot += armadio.armi[n]; _cosa(Vector2(210, 82), _disegna_ripiano, n, armadio.armi[n], _prendi_arma, _numeri(n))
	for id: int in Carte.ELENCO: if armadio.roba.has(id): tot += armadio.roba[id]; var v: Dictionary = Carte.ELENCO[id]; _cosa(Vector2(156, 82), _disegna_roba, id, armadio.roba[id], _prendi_roba, "%s: %s %s. %s" % [v.nome, v.valore, v.unita.to_lower(), v.testo])
	if tot == 0: var l := Label.new(); l.text = "Vuoto. Quello che portate fuori vivi finisce qui: per ora si parte con le pistole di servizio."; l.add_theme_color_override("font_color", Stile.GRIGIO); l.add_theme_font_size_override("font_size", 17); ripiani.add_child(l)
	_conta.text = "ARMADIO  ·  %d COS%s  ·  SPEDIZIONI %d, USCITI %d, PERSI %d" % [tot, "A" if tot == 1 else "E", armadio.conti.spedizioni, armadio.conti.usciti, armadio.conti.caduti]
	for b in operatori + slot: b.queue_redraw()
	_consiglio()


func _bottone_disegnato(i: int, k: int) -> Button: return slot[i * (2 + Estrazione.TASCHE) + k]


func _disegna_operatore(i: int) -> void:
	var b := operatori[i]; var r := Rect2(Vector2.ZERO, b.size); var mio := i == scelto; var ruolo: int = Estrazione.ASPETTI[i]
	b.draw_rect(r, Color(Stile.FONDO, 0.92)); b.draw_texture_rect_region(Stile.ritratto(ruolo, 0), Rect2(6, 6, CARTA.x + 34, r.size.y - 12), Rect2(0, 30, 304, 312), Color.WHITE if mio or b.is_hovered() else Color(0.68, 0.70, 0.70))
	b.draw_rect(r, VERDE if mio else Color(0.42, 0.45, 0.48, 0.6), false, 2.5 if mio else 1.0); var x := CARTA.x + 50
	Stile.scrivi(b, Stile.TITOLI, str(i + 1), Vector2(x, 42), 30, VERDE if mio else Stile.GRIGIO); var corpo := 17; var nome := _nome(i).to_upper()
	while Stile.largo(Stile.TITOLI, nome, corpo) > r.size.x - x - 8: corpo -= 1
	Stile.scrivi(b, Stile.TITOLI, nome, Vector2(x, 72), corpo, Stile.CHIARO, 4); Stile.scrivi(b, Stile.PIANO, "vita %d" % Estrazione.VITA, Vector2(x, 98), 14, Stile.GRIGIO, 3)
	var a: Dictionary = Armeria.ARMI[_in_mano(armadio.posti[i])]; Stile.scrivi(b, Stile.PIANO, "passo %d" % maxi(1, Estrazione.PASSO + a.passo), Vector2(x, 118), 14, Stile.GRIGIO, 3)
	if mio: Stile.scrivi(b, Stile.PIANO, "SI VESTE", Vector2(x, 150), 14, VERDE, 3)


func _fondo(b: Button, pieno: bool, c := Stile.ORO) -> void:
	var r := Rect2(Vector2.ZERO, b.size); var sopra := (b.is_hovered() or b.has_focus()) and pieno
	b.draw_rect(r, Color(0.09, 0.10, 0.11, 0.95) if pieno else Color(Stile.FONDO, 0.6)); b.draw_rect(r, c if sopra else (Color(c, 0.45) if pieno else Color(0.42, 0.45, 0.48, 0.3)), false, 1.5 if sopra else 1.0)


func _disegna_arma(i: int, k: int) -> void:
	var b := _bottone_disegnato(i, k); var n: String = armadio.posti[i][["arma", "altra"][k]]; _fondo(b, n != "")
	if n == "" and k == 1: Stile.centro(b, Stile.PIANO, "seconda arma", b.size / 2 + Vector2(0, 5), 13, Color(Stile.GRIGIO, 0.6)); return
	var vera := n if n != "" else Estrazione.SERVIZIO; FotoArma.disegna(b, vera, Vector2(66, b.size.y / 2), Vector2(112, 40), 0.0, Color.WHITE if n != "" else Color(0.55, 0.57, 0.6))
	Stile.scrivi(b, Stile.TITOLI, Armeria.ARMI[vera].nome, Vector2(134, 24), 14, Stile.CHIARO if n != "" else Stile.GRIGIO, 3); Stile.scrivi(b, Stile.PIANO, "di servizio" if n == "" else "danno %d  gittata %d" % [Armeria.ARMI[n].danno, Armeria.ARMI[n].gittata], Vector2(134, 42), 12, Stile.GRIGIO, 3)


func _disegna_tasca(i: int, k: int) -> void:
	var b := _bottone_disegnato(i, 2 + k); var r: Array = armadio.posti[i].roba; var pieno := k < r.size(); var c := CartaVista.colore(r[k]) if pieno else Stile.ORO; _fondo(b, pieno, c)
	if pieno: _stretto(b, Carte.ELENCO[r[k]].nome, b.size / 2 + Vector2(0, 5), 13, c)
	else: Stile.centro(b, Stile.PIANO, "tasca", b.size / 2 + Vector2(0, 5), 12, Color(Stile.GRIGIO, 0.5))


func _stretto(b: Button, t: String, p: Vector2, corpo: int, c: Color) -> void:
	while corpo > 9 and Stile.largo(Stile.PIANO, t, corpo) > b.size.x - 8: corpo -= 1
	Stile.centro(b, Stile.PIANO, t, p, corpo, c, 3)


func _disegna_ripiano(b: Button, n: String, quante: int) -> void:
	_fondo(b, true); FotoArma.disegna(b, n, Vector2(b.size.x / 2, 32), Vector2(150, 48)); Stile.scrivi(b, Stile.TITOLI, Armeria.ARMI[n].nome, Vector2(9, 73), 14, Stile.CHIARO, 3); _quante(b, quante)


## Tenute da parte: una texture che nessuno tiene sparisce prima di essere disegnata, e resta un rettangolo bianco.
static var _immagini := {}
static func _immagine(id: int) -> Texture2D:
	if not _immagini.has(id): _immagini[id] = load("res://carte/immagini/%s.jpg" % CartaVista.ASPETTO[id][0])
	return _immagini[id]


func _disegna_roba(b: Button, id: int, quante: int) -> void:
	var c := CartaVista.colore(id); _fondo(b, true, c); var foto := _immagine(id); var m := foto.get_size(); var q := Vector2(b.size.x - 8, 52)
	b.draw_texture_rect_region(foto, Rect2(Vector2(4, 4), q), Rect2(0, m.y * 0.36 - m.x * q.y / q.x / 2, m.x, m.x * q.y / q.x))
	_stretto(b, Carte.ELENCO[id].nome, Vector2(b.size.x / 2 - 12, 74), 14, c); _quante(b, quante)


func _quante(b: Button, n: int) -> void: Stile.scrivi(b, Stile.TITOLI, "x%d" % n, Vector2(b.size.x - 12 - Stile.largo(Stile.TITOLI, "x%d" % n, 16), 73), 16, Stile.ORO, 3)


## Quella che avra in mano entrando: se ha un fucile, quello (BattagliaEstrazione._veste).
static func _in_mano(p: Dictionary) -> String:
	if p.arma == "": return Estrazione.SERVIZIO
	return p.altra if not Munizioni.lunga(p.arma) and Munizioni.lunga(p.altra) else p.arma

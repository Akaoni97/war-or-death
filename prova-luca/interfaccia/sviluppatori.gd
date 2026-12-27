class_name Sviluppatori
extends VBoxContainer
signal cambiata(voce: String)
## La sezione SVILUPPATORI della radio (Luca, 26/12/2026): le cose in prova, ognuna col suo interruttore. Stanno nella versione di tutti, spente finche uno non le accende.
## Quando una cosa piace, Luca e Nicholas la assorbono nel gioco: si toglie la voce da qui e si toglie il controllo dove la si usa.
##
## Cosa nuova da provare: una riga in VOCI, e nel codice `if Sviluppatori.attiva("nome")`.
## Le scelte stanno in user://sviluppatori.cfg. Le legge solo il menu: le prove, che il menu non lo aprono, partono con tutto spento.

const VOCI := {porte = {nome = "PORTE", dove = "DeathMatch: Uffici, Ospedale, Supermercato  •  Sopravvivenza zombie",
	dice = "Porte di legno, con l'oblò o col vetro. Accostata: 1 azione, in silenzio. Chiusa a chiave: 2 azioni a calci, 1 col piede di porco, e la sentono tutti, o una granata.\nNel DeathMatch quasi tutte aperte. Nella Sopravvivenza il Supermercato ha quattro stanze vere: aperte, accostate o chiuse a chiave, col bottino dentro. E a volte non solo quello.",
	note = "Cambiano dalla prossima partita. Online restano spente."},
	sblocca = {nome = "TUTTO SBLOCCATO", dove = "Tutte le modalità  •  mosse, armi e quello che verrà",
	dice = "Apre ogni mossa e ogni arma, anche al computer. XP, livello, partite e uccisioni restano i tuoi e continuano a salire.\nSpento, si torna a sbloccare le cose salendo di livello.",
	note = "Vale dalla prossima partita. Online decide chi ospita."}}
const ACCESO := Color(0.45, 0.95, 0.45)
const SPENTO := Color(0.62, 0.57, 0.48)

static var percorso := "user://sviluppatori.cfg"
static var _accese := {}


static func attiva(voce: String) -> bool: return _accese.get(voce, false)


static func carica() -> void:
	var f := ConfigFile.new(); var c_e := f.load(percorso) == OK
	for v: String in VOCI: _accese[v] = c_e and f.get_value("prove", v, false) is bool and f.get_value("prove", v, false)


static func imposta(voce: String, si: bool, ricorda := true) -> void:
	_accese[voce] = si
	if not ricorda: return
	var f := ConfigFile.new(); f.load(percorso); f.set_value("prove", voce, si); f.save(percorso)


# --- il pannello, dentro la finestra del menu

var interruttori := {}         # voce -> CheckButton


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL; add_theme_constant_override("separation", 14)
	for v: String in VOCI: _riga(v)


func _riga(v: String) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = Color(0.05, 0.05, 0.045, 0.92); s.set_border_width_all(1); s.border_width_left = 7; s.set_content_margin_all(20); s.set_corner_radius_all(2)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", s); add_child(p)
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 8); p.add_child(col)
	var cima := HBoxContainer.new(); col.add_child(cima); var nome := _scritta(VOCI[v].nome, 30, Stile.CHIARO, cima); nome.add_theme_font_override("font", Stile.TITOLI); nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := CheckButton.new(); b.button_pressed = attiva(v); b.focus_mode = Control.FOCUS_ALL; b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 28); b.custom_minimum_size = Vector2(170, 48); b.alignment = HORIZONTAL_ALIGNMENT_RIGHT; cima.add_child(b); interruttori[v] = b
	_scritta(VOCI[v].dove, 16, Color(0.95, 0.72, 0.35), col); _scritta(VOCI[v].dice, 18, Stile.CHIARO, col); _scritta(VOCI[v].note, 16, SPENTO, col)
	var veste := func(si: bool) -> void:
		b.text = "ON" if si else "OFF"; var c := ACCESO if si else SPENTO; s.border_color = c
		for k in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, c)
	veste.call(b.button_pressed); b.toggled.connect(func(si: bool) -> void: imposta(v, si); veste.call(si); cambiata.emit(v))


func _scritta(t: String, alta: int, c: Color, padre: Node) -> Label:
	var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size", alta); l.add_theme_color_override("font_color", c); padre.add_child(l); return l

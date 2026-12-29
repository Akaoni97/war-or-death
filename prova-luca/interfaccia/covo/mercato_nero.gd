class_name MercatoNero
extends Control
## IL MERCATO NERO del Bottino: a sinistra i potenziamenti dell'operatore scelto, in mezzo le armi, a destra la roba. Si paga coi soldi del covo. Prezzi e regole in carte/covo.gd: qui si guarda e si clicca.
## Chi compra lo sceglie il quadro della squadra in basso (interfaccia/covo/preparazione_bottino.gd).

signal comprato
signal dice(testo: String, dura: float)
const T := preload("res://interfaccia/hud/tema_hud.gd")
const SOLDI := Color(0.62, 0.95, 0.42)
const OSSO := Color(0.93, 0.90, 0.82)
const AMBRA := Color(1.0, 0.64, 0.26)
const ICONE := {"mira": "cecchino", "vita": "benda", "passo": "piede", "muto": "rumore", "danno": "colpo", "azione": "energia"}
const STACCO := 8.0

var covo: Covo
var chi := 0
var _potenziamenti: Array[Button] = []
var _armi: Array[Button] = []
var _roba: Array[Button] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for d: String in Covo.MODIFICHE: _potenziamenti.append(_tasto(_potenzia.bind(d), _disegna_dote.bind(d)))
	for n: String in Covo.ARMI: _armi.append(_tasto(_arma.bind(n), _disegna_arma.bind(n)))
	for id: int in Covo.ROBA: _roba.append(_tasto(_cosa.bind(id), _disegna_roba.bind(id)))
	resized.connect(_disponi)


func usa(c: Covo, i: int) -> void:
	covo = c; chi = i; queue_redraw()
	for b: Button in _potenziamenti + _armi + _roba: b.queue_redraw()


func _tasto(premi: Callable, disegna: Callable) -> Button:
	var b := Button.new(); b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.pressed.connect(premi); b.draw.connect(func() -> void: if covo != null: disegna.call(b)); b.mouse_entered.connect(func() -> void: var ag := get_node_or_null("/root/AudioGioco"); if ag: ag.ui_hover()); add_child(b); return b


## Tre colonne: 40% potenziamenti, 32% armi, 28% roba.
func _colonne() -> Array: var a := size.x * 0.40; var b := size.x * 0.32; return [Rect2(0, 0, a - 14, size.y), Rect2(a, 0, b - 14, size.y), Rect2(a + b, 0, size.x - a - b, size.y)]
func _disponi() -> void:
	var c := _colonne()
	for q: Array in [[_potenziamenti, c[0]], [_armi, c[1]], [_roba, c[2]]]:
		var file := ceili(q[0].size() / 2.0); var r: Rect2 = q[1]; var l := (r.size.x - 28 - STACCO) / 2; var h := (r.size.y - 52 - STACCO * (file - 1)) / file
		for i in q[0].size(): q[0][i].position = r.position + Vector2(14 + (i % 2) * (l + STACCO), 40 + (i / 2) * (h + STACCO)); q[0][i].size = Vector2(l, h)
	queue_redraw()


# --- comprare

func _nome() -> String: return Estrazione.NOMI[Estrazione.ASPETTI[chi]]
func _fatto(testo: String) -> void: comprato.emit(); dice.emit(testo, 3.5)
func _no(prezzo: int) -> void: dice.emit(Lingua.t("Non bastano i soldi: mancano %s.") % Covo.scritti(prezzo - covo.dollari), 3.0)


func _potenzia(d: String) -> void:
	var c := covo.costo(chi, d)
	if c < 0: dice.emit(Lingua.t("%s: è già al massimo.") % Lingua.t(Covo.MODIFICHE[d].nome), 3.0)
	elif not covo.potenzia(chi, d): _no(c)
	else: _fatto("%s: %s" % [_nome(), Lingua.t(Covo.MODIFICHE[d].nome)])


func _arma(n: String) -> void:
	if covo.compra_arma(n): _fatto(Lingua.t("%s: è sulla rastrelliera.") % Armeria.ARMI[n].nome)
	else: _no(Covo.ARMI[n])
func _cosa(id: int) -> void:
	if covo.compra_roba(id): _fatto(Lingua.t("%s: è sugli scaffali.") % Lingua.t(Carte.ELENCO[id].nome))
	else: _no(Covo.ROBA[id])


# --- disegno

func _draw() -> void:
	if covo == null: return
	var c := _colonne(); var t := [Lingua.t("POTENZIAMENTI DI %s") % Lingua.t(_nome()).to_upper(), "ARMI", "ROBA"]
	for i in 3: draw_rect(c[i], Color(0.022, 0.020, 0.018, 0.88)); draw_rect(Rect2(c[i].position, Vector2(c[i].size.x, 3)), Color(AMBRA, 0.8)); Stile.scrivi(self, Stile.TITOLI, t[i], c[i].position + Vector2(14, 29), T.adatta(Stile.TITOLI, t[i], 18, c[i].size.x - 28), AMBRA, 3)


func _fondo(b: Button, puo: bool, pieno := false) -> void:
	var r := Rect2(Vector2.ZERO, b.size); var si := b.is_hovered() or b.has_focus()
	b.draw_rect(r, Color(0.13, 0.10, 0.06, 0.96) if si else Color(0.075, 0.068, 0.060, 0.96)); b.draw_rect(r, AMBRA if si else (Color(SOLDI, 0.35) if pieno else Color(OSSO, 0.20 if puo else 0.10)), false, 1.5 if si else 1.0)


func _prezzo(b: Button, n: int, p: Vector2, corpo: int) -> void: var s := Covo.scritti(n); T.destra(b, Stile.TITOLI, s, p, corpo, SOLDI if n <= covo.dollari else Color(1.0, 0.42, 0.30), 3)


func _disegna_dote(b: Button, d: String) -> void:
	var m: Dictionary = Covo.MODIFICHE[d]; var ora := covo.livello(chi, d); var c := covo.costo(chi, d); _fondo(b, c >= 0 and c <= covo.dollari, c < 0); var h := b.size.y
	T.icona(b, ICONE[d], Vector2(32, h * 0.36), minf(38.0, h * 0.42), SOLDI if ora > 0 else Color(OSSO, 0.75)); var l := b.size.x - 74
	T.scrivi(b, T.FORTE, m.nome, Vector2(62, h * 0.32), T.adatta(T.FORTE, m.nome, 22, l), OSSO); T.scrivi(b, T.TESTO, m.dice, Vector2(62, h * 0.32 + 20), T.adatta(T.TESTO, m.dice, 17, l), Color(OSSO, 0.75))
	for i in m.costi.size(): var q := Rect2(14 + i * 26, h - 24, 21, 9); b.draw_rect(q, SOLDI if i < ora else Color(OSSO, 0.14)); if i >= ora: b.draw_rect(q, Color(OSSO, 0.30), false, 1.0)
	if c < 0: T.destra(b, T.FORTE, "AL MASSIMO", Vector2(b.size.x - 12, h - 13), 17, SOLDI)
	else: _prezzo(b, c, Vector2(b.size.x - 12, h - 12), 20)


func _disegna_arma(b: Button, n: String) -> void:
	var a: Dictionary = Armeria.ARMI[n]; _fondo(b, Covo.ARMI[n] <= covo.dollari); var h := b.size.y; FotoArma.disegna(b, n, Vector2(b.size.x * 0.5, h * 0.30), Vector2(b.size.x - 40, h * 0.42), 0.0, Color.WHITE if Covo.ARMI[n] <= covo.dollari else Color(0.72, 0.72, 0.72))
	T.scrivi(b, T.FORTE, a.nome, Vector2(12, h - 31), 19, OSSO); var s := Lingua.t("danno %d  mira %d%%  portata %d") % [a.danno, a.mira, a.gittata]; T.scrivi(b, T.TESTO, s, Vector2(12, h - 12), T.adatta(T.TESTO, s, 16, b.size.x - 84), Color(OSSO, 0.70)); _prezzo(b, Covo.ARMI[n], Vector2(b.size.x - 12, h - 12), 18)
	_quante(b, covo.armi.get(n, 0), Vector2(b.size.x - 12, h - 31))


func _disegna_roba(b: Button, id: int) -> void:
	var v: Dictionary = Carte.ELENCO[id]; var p: int = Covo.ROBA[id]; _fondo(b, p <= covo.dollari); var h := b.size.y; var foto := PreparazioneEstrazione._immagine(id); var m := foto.get_size(); var q := Vector2(58, h - 12)
	b.draw_texture_rect_region(foto, Rect2(Vector2(6, 6), q), Rect2(0, clampf(m.y * 0.36 - m.x * q.y / q.x / 2, 0, m.y), m.x, minf(m.x * q.y / q.x, m.y)), Color.WHITE if p <= covo.dollari else Color(0.7, 0.7, 0.7))
	T.scrivi(b, T.FORTE, v.nome, Vector2(74, 26), T.adatta(T.FORTE, v.nome, 19, b.size.x - 82), OSSO); var s := "%s %s" % [v.valore, Lingua.t(v.unita).to_lower()]; T.scrivi(b, T.TESTO, s, Vector2(74, 45), T.adatta(T.TESTO, s, 16, b.size.x - 82), Color(OSSO, 0.70)); _prezzo(b, p, Vector2(b.size.x - 12, h - 12), 18)
	_quante(b, covo.roba.get(id, 0), Vector2(b.size.x - 12, h - 32))


func _quante(b: Button, n: int, p: Vector2) -> void: if n > 0: T.destra(b, T.FORTE, Lingua.t("in casa %d") % n, p, 15, AMBRA)

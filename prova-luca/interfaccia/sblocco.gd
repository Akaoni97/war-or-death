class_name Sblocco
extends ColorRect
## La finestra al centro dopo una vittoria: cosa si e aperto. Una mossa: il soldato e come si usa (Luca). Un'arma: lei in 3D, i numeri e chi la porta (Nicholas, 25/12/2026).
## Una finestra per cosa nuova; l'ultima dice cosa apre la prossima vittoria.

signal chiuso
const FOGLIO := Vector2(1080, 596)     # la finestra di un'arma
const MOSTRA := Rect2(60, 118, 960, 254)
const SBORDA := 170.0                  # la vampa esce dalla finestra invece di tagliarsi sul bordo
const RIQUADRO := Vector2(196, 78)
const DOVE := "Mettila in mano a chi vuoi: in SCEGLI LA SQUADRA clicca l'arma sotto un operatore."
const NUMERI := ["DANNO", "AI RIPARI", "MIRA", "GITTATA", "MOVIMENTO"]

var arma := ""                         # quella in mostra adesso; vuoto = una mossa
var vetrina: VetrinaArma
var prova: Button
var _coda: Array[Dictionary] = []
var _quante := 0
var _poi := []                         # cosa apre la prossima vittoria
var _box := PanelContainer.new()
var _foglio: Control
var _luce: GradientTexture2D
var _t := 0.0


func _init() -> void:
	color = Color(0, 0, 0, 0.72); visible = false; z_index = 20; theme = Stile.tema(); mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(c)
	var s := Stile.scatola(Color(0.035, 0.042, 0.052, 0.99), Stile.ORO); s.set_content_margin_all(26); _box.add_theme_stylebox_override("panel", s); c.add_child(_box)


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


## cose: quello che restituisce Carriera.vince().
func mostra(cose: Array[Dictionary]) -> void:
	_coda = cose.duplicate(); _quante = _coda.size(); visibility_layer = 1   # a fine partita la scena nasconde il resto dell'interfaccia
	move_to_front()   # i click vanno per ordine nella scena e non per z_index: senza questo li prende lo sfondo di fine partita
	if not _coda.is_empty(): _apri(_coda.pop_front())


func _svuota() -> void:
	for c in _box.get_children(): _box.remove_child(c); c.queue_free()
	arma = ""; vetrina = null; prova = null; _foglio = null; _t = 0.0


func _apri(m: Dictionary) -> void:
	_svuota(); arma = m.get("arma", "")
	if arma == "": _mossa(m)
	else: _arma_nuova()
	visible = true; modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	if arma != "" and _ag(): _ag().armi.carica([Armeria.ARMI[arma].suono]); _ag().armi.ricarica(Armeria.ARMI[arma].suono, Vector3.INF, Vector3.INF)


# --- una mossa

func _mossa(m: Dictionary) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 28); _box.add_child(h)
	var foto := Control.new(); foto.custom_minimum_size = Stile.BASE * 0.92; h.add_child(foto)
	foto.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, foto.size); var k := foto.size.x / Stile.BASE.x; Stile.bagliore(foto, r, Stile.ORO, 0.5)
		foto.draw_texture_rect(Stile.ritratto(m.ruolo, 0), Rect2(Vector2(7, 7) * k, Vector2(286, 410) * k), false); foto.draw_texture_rect(Stile.CORNICE, r, false))
	foto.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); v.custom_minimum_size.x = 470; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v)
	_riga(v, "HAI SBLOCCATO UNA NUOVA MOSSA", 17, Stile.ORO, true); _riga(v, m.nome, 50, Stile.CHIARO, true); _riga(v, m.frase, 18, Stile.GRIGIO)
	for t in m.come: _riga(v, t, 18, Stile.CHIARO)
	_riga(v, "In partita: tasto %s, oppure il pulsante in basso a destra." % m.tasto, 16, Stile.ORO)
	var b := _bottone(v, "RICEVUTO", _avanti, 220); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func _riga(v: Control, t: String, corpo: int, c: Color, titolo := false) -> void:
	var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", c); v.add_child(l)
	if titolo: l.add_theme_font_override("font", Stile.TITOLI)


func _bottone(su: Control, t: String, premi: Callable, largo: float) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(largo, 48); b.add_theme_font_size_override("font_size", 20); b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(premi); su.add_child(b); return b


# --- un'arma

func _arma_nuova() -> void:
	_poi = Carriera.prossime() if _coda.is_empty() else []; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); _box.add_child(v)
	_foglio = Control.new(); _foglio.custom_minimum_size = FOGLIO; _foglio.draw.connect(_disegna); v.add_child(_foglio)
	vetrina = VetrinaArma.new(); _foglio.add_child(vetrina); vetrina.position.x = -SBORDA; vetrina.size = Vector2(FOGLIO.x + SBORDA * 2, MOSTRA.get_center().y * 2); vetrina.mostra(arma, MOSTRA.size)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 16); v.add_child(h)
	prova = _bottone(h, "PROVALA", _fuoco, 220); _bottone(h, "RICEVUTO", _avanti, 320)


## Si sente e si vede sparare, a vuoto.
func _fuoco() -> void:
	if vetrina == null or vetrina.occupata(): return
	var a: Dictionary = Armeria.ARMI[arma]
	if _ag(): _ag().armi.assaggio(a.suono, a.raffica[0])
	vetrina.spara()


## In mano a chi si leggono i numeri: il primo della squadra che la puo portare, altrimenti il primo di tutti.
func _chi() -> int:
	var suoi: Array = Armeria.ARMI[arma].chi; var mio := Libreria.blu.filter(func(r: int) -> bool: return r in suoi); return mio[0] if not mio.is_empty() else suoi[0]


## Quanto e gia comparso cio che arriva dopo q secondi.
func _su(q: float) -> float: return smoothstep(0.0, 1.0, clampf((_t - q) / 0.3, 0.0, 1.0))


func _process(dt: float) -> void:
	if not visible or arma == "": return
	if _t < 2.0: _foglio.queue_redraw()
	_t += dt


func _disegna() -> void:
	var c := _foglio; var w := FOGLIO.x; var x := w / 2; var a: Dictionary = Armeria.ARMI[arma]; var r := _chi(); var s: Dictionary = Armeria.ARMI[Armeria.DI_SERIE[r]]
	# testata
	Stile.centro(c, Stile.TITOLI, "NUOVA ARMA SBLOCCATA", Vector2(x, 18), 18, Stile.ORO); var m := Stile.largo(Stile.TITOLI, "NUOVA ARMA SBLOCCATA", 18) / 2 + 18
	for k: float in [-1.0, 1.0]: Stile.sfuma(c, Vector2(x + k * m, 12), Vector2(x + k * (m + 300), 12), Stile.ORO)
	if _quante > 1: var n := "%d di %d" % [_quante - _coda.size(), _quante]; Stile.scrivi(c, Stile.PIANO, n, Vector2(w - Stile.largo(Stile.PIANO, n, 15), 18), 15, Stile.GRIGIO, 3)
	Stile.centro(c, Stile.TITOLI, a.nome, Vector2(x, 76), 56, Stile.CHIARO); Stile.centro(c, Stile.PIANO, Armeria.CLASSE_DI[a.classe] + ("  ·  silenziata" if a.muta else ""), Vector2(x, 104), 17, Stile.KAKI, 3)
	# il piano illuminato sotto l'arma
	if _luce == null:
		_luce = GradientTexture2D.new(); _luce.fill = GradientTexture2D.FILL_RADIAL; _luce.fill_from = Vector2(0.5, 0.5); _luce.fill_to = Vector2(0.5, 1.0); _luce.gradient = Gradient.new(); _luce.gradient.offsets = PackedFloat32Array([0.0, 1.0]); _luce.gradient.colors = PackedColorArray([Color(0.30, 0.38, 0.50, 0.62), Color(0.30, 0.38, 0.50, 0.0)])
	c.draw_texture_rect(_luce, MOSTRA.grow_individual(30, 6, 30, 6), false)
	Stile.centro(c, Stile.PIANO, a.dice, Vector2(x, 396), 18, Color(Stile.GRIGIO, _su(0.3)), 3)
	# i numeri, uno dopo l'altro
	var passo: int = Unit.MOVE[r]; var dati := [[a.danno, s.danno, "%d"], [a.coperto, s.coperto, "%d"], [a.mira, s.mira, "%d%%"], [a.gittata, s.gittata, "%d"], [passo + a.passo, passo + s.passo, "%d"]]; var px := x - (RIQUADRO.x * 5 + 12 * 4) / 2
	for i in 5:
		var k := _su(0.45 + i * 0.09); var q := Rect2(Vector2(px + i * (RIQUADRO.x + 12), 418 + 10 * (1.0 - k)), RIQUADRO); var di: int = dati[i][0] - dati[i][1]; var col := Color(Stile.CHIARO if di == 0 else (Stile.VITA if di > 0 else Stile.POCA), k)
		c.draw_rect(q, Color(0.085, 0.10, 0.12, k)); c.draw_rect(q, Color(0.34, 0.37, 0.41, 0.8 * k), false, 1.0); c.draw_rect(Rect2(q.position.x, q.end.y - 3, q.size.x, 3), Color(col, 0.9 * k))
		Stile.centro(c, Stile.PIANO, NUMERI[i], q.position + Vector2(q.size.x / 2, 21), 13, Color(Stile.GRIGIO, k), 3); var val: String = dati[i][2] % dati[i][0]; Stile.centro(c, Stile.TITOLI, val, q.position + Vector2(q.size.x / 2, 60), 32, col, 4)
		if di != 0: Stile.scrivi(c, Stile.PIANO, "%+d" % di, q.position + Vector2(q.size.x / 2 + Stile.largo(Stile.TITOLI, val, 32) / 2 + 10, 58), 16, col, 3)
	Stile.centro(c, Stile.PIANO, "In mano a: %s. In verde e in rosso la differenza con %s, la sua arma di serie." % [Libreria.NOMI[r], s.nome], Vector2(x, 516), 14, Color(Stile.GRIGIO, 0.8 * _su(0.9)), 3)
	_portano(c, x, 548, Color(Stile.CHIARO, _su(1.0)))
	Stile.centro(c, Stile.PIANO, DOVE + (" La prossima vittoria apre %s." % Carriera.elenco(_poi) if not _poi.is_empty() else ""), Vector2(x, 584), 15, Color(Stile.ORO, _su(1.1)), 3)


## Chi la puo portare, col simbolo del ruolo.
func _portano(c: Control, x: float, y: float, col: Color) -> void:
	var chi: Array = Armeria.ARMI[arma].chi
	if chi.size() == Libreria.ELENCO.size(): Stile.centro(c, Stile.PIANO, "LA PORTANO TUTTI GLI OPERATORI", Vector2(x, y), 16, col, 3); return
	var testa := "LA PORTA SOLO" if chi.size() == 1 else "LA PORTANO"; var tot := Stile.largo(Stile.PIANO, testa, 14) + 22; for r: int in chi: tot += Stile.largo(Stile.PIANO, Libreria.NOMI[r], 16) + 50
	var px := x - (tot - 22) / 2; Stile.scrivi(c, Stile.PIANO, testa, Vector2(px, y), 14, Color(Stile.GRIGIO, col.a), 3); px += Stile.largo(Stile.PIANO, testa, 14) + 22
	for r: int in chi: Stile.simbolo_ruolo(c, r, Vector2(px + 8, y - 6), 8, Color(Stile.ORO, col.a)); Stile.scrivi(c, Stile.PIANO, Libreria.NOMI[r], Vector2(px + 24, y), 16, col, 3); px += Stile.largo(Stile.PIANO, Libreria.NOMI[r], 16) + 50


# --- avanti

func _avanti() -> void:
	if not _coda.is_empty(): _apri(_coda.pop_front()); return
	visible = false; _svuota(); chiuso.emit()   # l'arma in 3D non resta in memoria


func _input(ev: InputEvent) -> void:
	if not visible or not ev is InputEventKey: return
	get_viewport().set_input_as_handled()
	if ev.pressed and not ev.echo and ev.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: _avanti()

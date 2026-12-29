class_name Novita
extends LastraHud
## NOVITA (Nicholas, 28/12/2026): tutti gli aggiornamenti del gioco, versione per versione. Si apre dalla targa in alto nel menu (targa_novita.gd).
## Il testo e VERSIONI.md, quello che scriviamo gia a ogni uscita: qui non c'e niente da aggiornare a mano.
## Una foto vera: interfaccia/novita/v0.166.jpg, 1086x272. Senza, se la versione parla di una mappa si vede la sua anteprima.

const DIARIO := "res://VERSIONI.md"
const FOTO := "res://interfaccia/novita/%s.jpg"
const ANTEPRIMA := "res://interfaccia/anteprime/%s.jpg"
const MAPPE := {"magazzino": "magazzino", "uffici": "uffici", "ospedale": "ospedale", "favela": "favela", "trincee": "trincee", "presidio": "notte_presidio", "supermercato": "supermercato", "banca": "banca", "negozietto": "negozietto", "covo": "negozietto"}
const LISTA := Rect2(46, 262, 404, 456)
const PAGINA := Rect2(474, 262, 720, 456)
const FOTO_ALTA := 180.0

static var percorso := "user://novita.cfg"     # l'ultima versione letta. Le prove lo cambiano
static var _tutte: Array[Dictionary] = []

var scelta := {}
var righe: Array[Button] = []
var cerca: LineEdit
var testo := RichTextLabel.new()
var _nuove: Array = []
var _scorri := ScrollContainer.new()
var _colonna := VBoxContainer.new()
var _btn: Button
var _foto: Texture2D        # tenuta da parte: chi disegna non la tiene, e uscirebbe bianca


# --- il diario

## [{v, giorno, titolo, testo}], la piu recente per prima.
static func tutte() -> Array[Dictionary]:
	if _tutte.is_empty() and FileAccess.file_exists(DIARIO): _tutte = leggi(FileAccess.get_file_as_string(DIARIO))
	return _tutte


static func leggi(diario: String) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for riga in diario.split("\n"):
		if riga.begins_with("## "):
			var p := riga.substr(3).split(" - ", true, 2); var nome := p[2].strip_edges() if p.size() > 2 else ""
			r.append({v = p[0].strip_edges(), giorno = p[1].strip_edges() if p.size() > 1 else "", titolo = nome.left(1).to_upper() + nome.substr(1), testo = ""})
		elif not r.is_empty(): r[-1].testo += riga + "\n"
	for d in r: d.testo = d.testo.strip_edges()
	return r


## Quelle uscite dopo l'ultima letta. La prima volta: solo l'ultima.
static func nuove() -> Array:
	var f := ConfigFile.new(); var letta := str(f.get_value("novita", "letta", "")) if f.load(percorso) == OK else ""; var r := []
	for d in tutte():
		if d.v == letta: return r
		r.append(d.v)
	return r.slice(0, 1)


static func segna_lette() -> void:
	if tutte().is_empty(): return
	var f := ConfigFile.new(); f.set_value("novita", "letta", tutte()[0].v); f.save(percorso)


static func foto(d: Dictionary) -> String:
	if ResourceLoader.exists(FOTO % d.v): return FOTO % d.v
	var dove: String = d.titolo.to_lower()
	for m: String in MAPPE: if m in dove: return ANTEPRIMA % MAPPE[m]
	return ""


## Dal diario a quello che si legge: grassetti nel colore della pagina, un pallino per voce.
static func vesti(s: String, colore: Color) -> String:
	var r := s.replace("[", "[lb]").replace("`", ""); var pezzi := r.split("**"); r = ""
	for i in pezzi.size(): r += pezzi[i] if i % 2 == 0 or i == pezzi.size() - 1 else "[color=#%s]%s[/color]" % [colore.to_html(false), pezzi[i]]
	var fatte := PackedStringArray()
	for riga in r.split("\n"):
		if riga.strip_edges() == "": continue
		fatte.append("[indent][color=#%s]•[/color]  %s[/indent]" % [colore.to_html(false), riga.substr(2)] if riga.begins_with("- ") else riga)
	return "\n".join(fatte)


# --- la pagina

func _ready() -> void:
	super(); veste("coop"); _btn = tasto(Rect2(44, 734, 300, 58), {nome = "CHIUDI"}, chiudi)
	cerca = campo(Rect2(894, 192, 300, 46), 24, Lingua.t("Cerca: banca, zombie..."), 30); tingi(cerca); cerca.text_changed.connect(func(_s: String) -> void: _elenca())
	_scorri.position = LISTA.position; _scorri.size = LISTA.size; _scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _scorri.follow_focus = true; foglio.add_child(_scorri)
	_colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _colonna.add_theme_constant_override("separation", 4); _scorri.add_child(_colonna)
	testo.bbcode_enabled = true; testo.add_theme_font_override("normal_font", T.TESTO); testo.add_theme_font_size_override("normal_font_size", 24); testo.add_theme_color_override("default_color", t.testo)
	testo.add_theme_constant_override("line_separation", 2); testo.add_theme_constant_override("paragraph_separation", 9); testo.mouse_filter = Control.MOUSE_FILTER_PASS; foglio.add_child(testo)


func apri() -> void:
	_nuove = nuove(); segna_lette(); cerca.text = ""; cerca.placeholder_text = Lingua.t("Cerca: banca, zombie..."); visible = true; _elenca()
	if righe.is_empty(): _btn.grab_focus()
	else: righe[0].grab_focus()


func chiudi() -> void: visible = false


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); chiudi()


func _elenca() -> void:
	for c in _colonna.get_children(): _colonna.remove_child(c); c.queue_free()
	righe.clear(); var che := cerca.text.strip_edges().to_lower(); var giorno := ""
	for d in tutte():
		if che != "" and not (che in d.titolo.to_lower() or che in d.testo.to_lower() or che in d.v): continue
		if d.giorno != giorno: giorno = d.giorno; _testata(giorno)
		_riga(d)
	_scorri.scroll_vertical = 0; _mostra(righe[0].get_meta("d") if not righe.is_empty() else {})


func _testata(giorno: String) -> void:
	var c := Control.new(); c.custom_minimum_size = Vector2(0, 30); c.mouse_filter = Control.MOUSE_FILTER_PASS; _colonna.add_child(c)
	c.draw.connect(func() -> void: T.scrivi(c, T.FORTE, giorno, Vector2(4, 23), 20, t.accento); c.draw_line(Vector2(112, 17), Vector2(c.size.x - 6, 17), Color(t.accento, 0.35), 1.0))


func _riga(d: Dictionary) -> void:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 46); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.mouse_filter = Control.MOUSE_FILTER_PASS; b.set_meta("d", d)
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for s: Signal in [b.mouse_entered, b.mouse_exited, b.focus_exited]: s.connect(b.queue_redraw)
	b.focus_entered.connect(_mostra.bind(d)); b.pressed.connect(func() -> void:
		if _ag(): _ag().ui_click()
		_mostra(d))
	b.draw.connect(_disegna_riga.bind(b)); _colonna.add_child(b); righe.append(b)


func _disegna_riga(b: Button) -> void:
	var d: Dictionary = b.get_meta("d"); var r := Rect2(0, 0, b.size.x - 6, b.size.y); var qui: bool = scelta.get("v", "") == d.v; var c: Color = INCHIOSTRO if qui else t.testo; var fine := r.end.x - 12
	b.draw_rect(r, Color(t.accento, 0.94) if qui else Color(0, 0, 0, 0.62 if b.is_hovered() else 0.42))
	if b.is_hovered() and not qui: b.draw_rect(r, Color(t.accento, 0.8), false, 2.0)
	T.scrivi(b, T.FORTE, d.v, Vector2(12, 31), 22, c if qui else t.accento)
	if d.v in _nuove: var q := Rect2(fine - 62, 11, 62, 24); b.draw_rect(q, INCHIOSTRO if qui else t.vita); T.centro(b, T.FORTE, "NUOVO", q.get_center() + Vector2(0, 7), 18, t.testo if qui else INCHIOSTRO); fine -= 72
	_scritta(b, T.TESTO, d.titolo, Vector2(82, 31), 22, fine - 82, c)


## I testi del diario sono solo in italiano: si scrivono come sono, senza passare da Lingua che ne tradurrebbe mezza riga.
func _scritta(su: CanvasItem, f: Font, s: String, p: Vector2, corpo: int, largo: float, c: Color) -> void:
	var l := TextLine.new(); l.add_string(s, f, corpo); l.width = largo; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; l.draw(su.get_canvas_item(), p - Vector2(0, l.get_line_ascent()), c)


func _mostra(d: Dictionary) -> void:
	scelta = d; for b in righe: b.queue_redraw()
	var f := foto(d) if not d.is_empty() else ""; _foto = load(f) if f != "" else null
	var y := PAGINA.position.y + (FOTO_ALTA + 12 if _foto != null else 0.0) + 78
	testo.position = Vector2(PAGINA.position.x + 18, y); testo.size = Vector2(PAGINA.size.x - 30, PAGINA.end.y - y - 10); testo.text = vesti(d.get("testo", ""), t.accento); testo.scroll_to_line(0); foglio.queue_redraw()


func _scrivi() -> void:
	titolo("NOVITÀ", "cosa abbiamo aggiunto, versione per versione", 830.0)
	foglio.draw_rect(PAGINA, Color(0, 0, 0, 0.50)); foglio.draw_rect(PAGINA, Color(1, 1, 1, 0.09), false, 1.0)
	if Lingua.inglese(): T.destra(foglio, T.TESTO, "Update notes are written in Italian", Vector2(1194, 772), 20, Color(t.testo, 0.7))
	elif not tutte().is_empty(): T.destra(foglio, T.TESTO, "%d versioni dal %s" % [tutte().size(), tutte()[-1].giorno], Vector2(1194, 772), 20, Color(t.testo, 0.7))
	if scelta.is_empty(): T.centro(foglio, T.FORTE, "Nessuna novità con questa parola" if not tutte().is_empty() else "Non trovo il diario delle versioni", PAGINA.get_center(), 28, Color(t.testo, 0.7)); return
	var y := PAGINA.position.y
	if _foto != null:
		var g := _foto.get_size(); var alta := g.x * FOTO_ALTA / PAGINA.size.x
		foglio.draw_texture_rect_region(_foto, Rect2(PAGINA.position, Vector2(PAGINA.size.x, FOTO_ALTA)), Rect2(0, maxf(0, (g.y - alta) * 0.5), g.x, minf(alta, g.y))); foglio.draw_rect(Rect2(PAGINA.position.x, y + FOTO_ALTA, PAGINA.size.x, 3), t.accento); y += FOTO_ALTA + 12
	else: foglio.draw_rect(Rect2(PAGINA.position, Vector2(PAGINA.size.x, 3)), t.accento)
	_scritta(foglio, T.FORTE, scelta.titolo, Vector2(PAGINA.position.x + 18, y + 40), 36, PAGINA.size.x - 36, t.testo)
	_scritta(foglio, T.FORTE, "%s  ·  %s" % [scelta.v, scelta.giorno], Vector2(PAGINA.position.x + 18, y + 66), 20, 600, t.accento)

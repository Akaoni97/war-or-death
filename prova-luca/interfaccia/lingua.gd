class_name Lingua
extends Node
## Lingua del gioco: italiano (originale) o inglese.
## Al primo avvio chiede la scelta e la ricorda in user://lingua.cfg; si cambia anche da Opzioni.
## I testi del gioco restano scritti in italiano nel codice: qui si traducono al momento di mostrarli
## (Stile.scrivi/largo, Schermata._testo, carta_vista e i nodi Label/Button/Label3D).
## Dizionario in lingua_en.gd e, per le frasi nuove, lingua_en_altre.gd (i pacchetti zombie in lingua_en_pacchetti.gd): chiave = testo italiano esatto, valore = inglese.

const CFG := "user://lingua.cfg"
const CODICI := ["it", "en"]

static var codice := "it"          # "it" o "en"
static var scelta_fatta := false   # false finche il giocatore non ha scelto almeno una volta
static var _cache := {}
static var _frasi: Array = []      # chiavi senza segnaposto, dalla piu lunga: per i testi composti
var _velo: CanvasLayer
var _orologio := 0.0


static func _static_init() -> void: LinguaEN.EN.merge(LinguaENPacchetti.EN); LinguaEN.EN.merge(LinguaENBottino.EN)


func _ready() -> void:
	var f := ConfigFile.new()
	if f.load(CFG) == OK:
		var c: String = str(f.get_value("lingua", "codice", ""))
		if c in CODICI: codice = c; scelta_fatta = true
	for k: String in LinguaEN.EN:
		if not ("%" in k) and k.length() >= 3: _frasi.append(k)
	_frasi.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	set_process(true)
	if not scelta_fatta and DisplayServer.get_name() != "headless": _chiedi()


static func imposta(c: String) -> void:
	if not c in CODICI: return
	codice = c; scelta_fatta = true; _cache.clear()
	var f := ConfigFile.new(); f.set_value("lingua", "codice", c); f.save(CFG)
	var albero := Engine.get_main_loop() as SceneTree
	if albero == null: return
	var istanza: Node = albero.root.get_node_or_null("LinguaScelta")
	if istanza: istanza._traduci_nodi()
	albero.call_group("lingua", "lingua_cambiata")
	# Le schermate disegnate a mano si ridisegnano da sole a ogni fotogramma o alla riapertura;
	# qui si forza un giro a tutti i controlli visibili.
	for n in albero.root.find_children("*", "Control", true, false): n.queue_redraw()


static func inglese() -> bool: return codice == "en"


## Traduce un testo gia pronto da mostrare. In italiano torna com'e.
static func t(s: String) -> String:
	if codice != "en" or s.is_empty(): return s
	if _frasi.is_empty():
		for k: String in LinguaEN.EN:
			if not ("%" in k) and k.length() >= 3: _frasi.append(k)
		_frasi.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	if _cache.has(s): return _cache[s]
	var r := _traduci(s)
	_cache[s] = r
	return r


static func _traduci(s: String) -> String:
	if LinguaEN.EN.has(s): return LinguaEN.EN[s]
	if "\n" in s:
		var parti := []
		for riga in s.split("\n"): parti.append(_traduci(riga))
		return "\n".join(parti)
	# Testo con numeri gia inseriti ("ORDA 3/10"): si cerca la forma con %d e si rimettono i numeri.
	var numeri := []
	var forma := ""
	var i := 0
	while i < s.length():
		if s[i].is_valid_int():
			var j := i
			while j < s.length() and (s[j].is_valid_int() or s[j] in ".,"): j += 1
			numeri.append(s.substr(i, j - i)); forma += "%d"; i = j
		else:
			forma += s[i]; i += 1
	if not numeri.is_empty() and LinguaEN.EN.has(forma):
		var out: String = LinguaEN.EN[forma]
		for n in numeri:
			var p := out.find("%d")
			if p >= 0: out = out.substr(0, p) + n + out.substr(p + 2)
		return out
	# Testo composto ("MEDICO A TERRA", "colpito da CECCHINO"): frasi note dentro, dalla piu lunga.
	var r := s
	for k: String in _frasi:
		if k in r:
			var v: String = LinguaEN.EN[k]
			if v != k: r = _sostituisci(r, k, v)
	return r


## Sostituisce solo a confini di parola, per non rompere parole piu lunghe che contengono la chiave.
static func _sostituisci(s: String, k: String, v: String) -> String:
	var out := ""
	var da := 0
	while true:
		var p := s.find(k, da)
		if p < 0: return out + s.substr(da)
		var prima_ok := p == 0 or not _lettera(s[p - 1])
		var dopo := p + k.length()
		var dopo_ok := dopo >= s.length() or not _lettera(s[dopo])
		if prima_ok and dopo_ok:
			out += s.substr(da, p - da) + v; da = dopo
		else:
			out += s.substr(da, p - da + 1); da = p + 1
	return out


static func _lettera(c: String) -> bool:
	return c.to_lower() != c.to_upper() or c in "àèéìòùÀÈÉÌÒÙ"


# --- nodi con testo: Label, Button, RichTextLabel, Label3D, segnaposto dei campi ---

func _process(delta: float) -> void:
	_orologio += delta
	if _orologio < 0.4: return
	_orologio = 0.0
	_traduci_nodi()


func _traduci_nodi() -> void:
	if not is_inside_tree(): return
	for n in get_tree().root.find_children("*", "", true, false):
		if n == self or is_ancestor_of(n): continue
		if n is Label or n is Button or n is RichTextLabel or n is Label3D:
			_nodo(n, "text")
		elif n is MeshInstance3D and n.mesh is TextMesh:
			var tm := n.mesh as TextMesh
			var visto: String = str(n.get_meta("_lingua_visto_mesh", "\u0001"))
			if tm.text != visto: n.set_meta("_lingua_orig_mesh", tm.text)
			var orig: String = str(n.get_meta("_lingua_orig_mesh", tm.text))
			tm.text = t(orig); n.set_meta("_lingua_visto_mesh", tm.text)
		elif n is LineEdit:
			_nodo(n, "placeholder_text")


func _nodo(n: Node, proprieta: String) -> void:
	var visto: String = str(n.get_meta("_lingua_visto_" + proprieta, "\u0001"))
	var adesso: String = str(n.get(proprieta))
	if adesso != visto: n.set_meta("_lingua_orig_" + proprieta, adesso)
	var orig: String = str(n.get_meta("_lingua_orig_" + proprieta, adesso))
	var nuovo := t(orig)
	if nuovo != adesso: n.set(proprieta, nuovo)
	n.set_meta("_lingua_visto_" + proprieta, nuovo)


# --- scelta al primo avvio ---

func _chiedi() -> void:
	_velo = CanvasLayer.new(); _velo.layer = 128; add_child(_velo)
	var buio := ColorRect.new(); buio.color = Color(0.01, 0.015, 0.02, 0.88)
	buio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _velo.add_child(buio)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _velo.add_child(centro)
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 22); centro.add_child(col)
	var titolo := Label.new(); titolo.text = "WAR OR DEATH"; titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titolo.add_theme_font_override("font", Stile.TITOLI); titolo.add_theme_font_size_override("font_size", 64)
	titolo.add_theme_color_override("font_color", Stile.CHIARO); col.add_child(titolo)
	var sotto := Label.new(); sotto.text = "SCEGLI LA LINGUA  ·  CHOOSE YOUR LANGUAGE"
	sotto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sotto.add_theme_font_size_override("font_size", 22); sotto.add_theme_color_override("font_color", Stile.AMBRA); col.add_child(sotto)
	var riga := HBoxContainer.new(); riga.add_theme_constant_override("separation", 26); riga.alignment = BoxContainer.ALIGNMENT_CENTER; col.add_child(riga)
	for coppia in [["it", "ITALIANO"], ["en", "ENGLISH"]]:
		var b := Button.new(); b.text = coppia[1]; b.custom_minimum_size = Vector2(320, 96)
		b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 34)
		b.add_theme_color_override("font_color", Stile.CHIARO); b.add_theme_color_override("font_hover_color", Stile.AMBRA)
		var normale := StyleBoxFlat.new(); normale.bg_color = Stile.OLIVA; normale.border_color = Stile.OTTONE
		normale.set_border_width_all(3); normale.set_corner_radius_all(6)
		var sopra := normale.duplicate() as StyleBoxFlat; sopra.bg_color = Color(0.20, 0.19, 0.12); sopra.border_color = Stile.AMBRA
		b.add_theme_stylebox_override("normal", normale); b.add_theme_stylebox_override("hover", sopra); b.add_theme_stylebox_override("pressed", sopra)
		b.pressed.connect(_scelto.bind(coppia[0])); riga.add_child(b)
		if coppia[0] == "it": b.grab_focus()


func _scelto(c: String) -> void:
	imposta(c)
	if is_instance_valid(_velo): _velo.queue_free(); _velo = null

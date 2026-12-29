class_name SchermataAmici
extends LastraHud
## AMICI: il mio codice, come aggiungerne uno, chi e in linea e dove sta. Se un amico ha la stanza aperta si entra con un tasto, senza codici.

signal entra_da(codice_stanza: String)
signal crea_richiesta

const RIGA := Rect2(44, 392, 1152, 54)
const QUANTE := 5
const PASSO := 57.0
const VERDE := Color("5fe08a")
const GIOCHI := {"zombie": "Sopravvivenza zombie", "difendi": "Difendi o Muori", "incursione": "Incursione", "estrazione": "Estrazione", "bottino": "Bottino", "coop": "Cooperativa", "dm": "DeathMatch"}

var amici: Amici
var _nome: LineEdit
var _codice: LineEdit
var _mio: LineEdit
var _btn_copia: Button
var _btn_aggiungi: Button
var _btn_chiudi: Button
var _btn_crea: Button
var _si := []                 # il tasto buono di ogni riga
var _no := []                 # la crocetta
var _primo := 0
var _righe := []
var _nota := ""
var _tocca := ""              # chi sto per togliere: si preme due volte
var _t := 0.0


func _ready() -> void:
	super(); veste("coop")
	_nome = campo(Rect2(884, 200, 312, 48), 27, "Come ti chiami?", 16)
	_nome.text_submitted.connect(func(_s: String) -> void: _nome.release_focus())
	_nome.focus_exited.connect(_salva_nome)
	_mio = campo(Rect2(66, 292, 300, 62), 44, ""); _mio.editable = false
	_btn_copia = tasto(Rect2(380, 296, 200, 54), {nome = "COPIA"}, func() -> void: DisplayServer.clipboard_set(_mio.text); _t = 2.5; cambia(_btn_copia, "COPIATO"))
	_codice = campo(Rect2(652, 292, 300, 62), 40, "XXXX-XXXX", 9); _codice.text_submitted.connect(func(_s: String) -> void: _aggiungi())
	_btn_aggiungi = tasto(Rect2(966, 296, 208, 54), {nome = "AGGIUNGI"}, _aggiungi)
	for i in QUANTE:
		_si.append(tasto(Rect2(884, RIGA.position.y + i * PASSO + 4, 220, 46), {nome = "ENTRA"}, _premi.bind(i, true)))
		_no.append(tasto(Rect2(1112, RIGA.position.y + i * PASSO + 4, 76, 46), {nome = "✕"}, _premi.bind(i, false)))
	_btn_chiudi = tasto(Rect2(44, 698, 300, 74), {nome = "CHIUDI"}, _chiudi)
	_btn_crea = tasto(Rect2(364, 698, 832, 74), {nome = "APRI UNA STANZA", sotto = "gli amici la vedono ed entrano da soli"}, func() -> void: crea_richiesta.emit(), true)
	for e: LineEdit in [_nome, _codice, _mio]: tingi(e)
	_mio.add_theme_color_override("font_uneditable_color", t.accento)
	if amici != null: amici.cambiato.connect(_aggiorna)


func apri() -> void:
	if amici == null: return
	_nome.text = amici.mio_nome(); _nota = ""; _tocca = ""; _primo = 0; visible = true
	if DisplayServer.get_name() != "headless": amici.accendi()
	if _nome.text == "": _nota = "Scrivi il tuo nome qui sopra, così gli amici ti riconoscono."; _nome.grab_focus()
	else: _codice.grab_focus()
	_aggiorna()
func _chiudi() -> void: _salva_nome(); visible = false


func _salva_nome() -> void:
	var n := _nome.text.strip_edges()
	if n == "" or n == amici.mio_nome(): return
	_nota = ""
	var cfg := ConfigFile.new(); cfg.load("user://opzioni.cfg"); cfg.set_value("online", "nome", n); cfg.save("user://opzioni.cfg"); amici._dico_dove_sono()


func _aggiungi() -> void:
	if _codice.text.strip_edges() == "": return
	_nota = amici.aggiungi(_codice.text)
	if _nota == "": _codice.text = ""; _nota = "Fatto. Appena accetta lo vedi qui: vale anche se adesso è spento."
	_aggiorna()


func _in_stanza() -> bool: return amici.rete.attivo and amici.rete.host and not amici.rete.connesso and amici.rete.codice_relay != ""


func _premi(i: int, buono: bool) -> void:
	if _primo + i >= _righe.size(): return
	var r: Dictionary = _righe[_primo + i]; _nota = ""
	if not buono:
		if r.tipo == "chiede": amici.rifiuta(r.code); return
		if _tocca == r.code: _tocca = ""; amici.togli(r.code); return
		_tocca = r.code; _nota = "Premi ancora la crocetta per togliere %s dalla lista." % _come(r); _aggiorna(); return
	_tocca = ""
	match r.tipo:
		"chiede": amici.accetta(r.code)
		"stanza", "rientra": visible = false; entra_da.emit(r.room)
		_: if _in_stanza() and r.tipo == "menu": amici.chiama(r.code); _nota = "Hai chiamato %s." % _come(r)
	_aggiorna()


func _come(r: Dictionary) -> String: return r.name if r.name != "" else Amici.bello(r.code)
func _tasto_di(r: Dictionary) -> String:
	match r.tipo:
		"chiede": return "ACCETTA"
		"stanza": return "ENTRA"
		"rientra": return "RIENTRA"
		"menu": return "CHIAMA" if _in_stanza() else ""
	return ""


func _aggiorna() -> void:
	if not is_inside_tree() or not visible or amici == null: return
	_righe = amici.righe(); _primo = clampi(_primo, 0, maxi(0, _righe.size() - QUANTE)); _mio.text = Amici.bello(amici.codice) if amici.codice != "" else "..."; _btn_copia.disabled = amici.codice == ""
	for i in QUANTE:
		var c: bool = _primo + i < _righe.size(); var s := _tasto_di(_righe[_primo + i]) if c else ""
		_no[i].visible = c; _si[i].visible = s != ""
		if s != "": cambia(_si[i], s)
	var gia: bool = amici.rete.attivo; _btn_crea.visible = not gia; cambia(_btn_chiudi, "TORNA ALLA STANZA" if gia else "CHIUDI"); _btn_chiudi.size.x = 1152 if gia else 300
	foglio.queue_redraw()


func _process(dt: float) -> void:
	super(dt)
	if _t > 0.0: _t -= dt; if _t <= 0.0: cambia(_btn_copia, "COPIA")


func _input(ev: InputEvent) -> void:
	if not visible: return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); _chiudi()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _primo += 1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1; _aggiorna()


# --- il disegno

func _scrivi() -> void:
	if amici == null: return
	var n := amici.quanti_in_linea(); titolo("AMICI", "%d in linea" % n if n > 0 else "", 760.0); T.destra(foglio, T.FORTE, "IL TUO NOME", Vector2(1194, 190), 20, t.accento)
	for i in 2:
		var r := Rect2(44 + i * 586, 258, 566, 112); foglio.draw_rect(r, Color(0, 0, 0, 0.44)); foglio.draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), t.accento); foglio.draw_rect(r, Color(1, 1, 1, 0.09), false, 1.0)
		T.scrivi(foglio, T.FORTE, ["IL TUO CODICE AMICO, mandalo a chi vuoi", "AGGIUNGI UN AMICO COL SUO CODICE"][i], r.position + Vector2(22, 28), 21, t.testo)
	for i in QUANTE: _riga(i)
	if _righe.is_empty():
		T.centro(foglio, t.titoli, "ANCORA NESSUN AMICO", Vector2(620, 500), 44, Color(t.testo, 0.85)); T.centro(foglio, T.TESTO, "Mandagli il tuo codice o scrivi il suo: basta che lo faccia uno dei due, l'altro accetta.", Vector2(620, 536), 24, Color(t.testo, 0.8))
	if _righe.size() > QUANTE:
		var alto := QUANTE * PASSO - 3; var k := alto * QUANTE / _righe.size(); foglio.draw_rect(Rect2(1202, RIGA.position.y, 6, alto), Color(0, 0, 0, 0.5)); foglio.draw_rect(Rect2(1202, RIGA.position.y + (alto - k) * _primo / (_righe.size() - QUANTE), 6, k), t.accento)
	var s := _nota if _nota != "" else amici.stato
	if s != "": T.scrivi(foglio, T.TESTO, s, Vector2(46, 690), T.adatta(T.TESTO, s, 22, 1150, 14), t.accento)


func _riga(i: int) -> void:
	var r := Rect2(RIGA.position + Vector2(0, i * PASSO), RIGA.size); var c: bool = _primo + i < _righe.size(); foglio.draw_rect(r, Color(0, 0, 0, 0.50 if c else 0.18))
	if not c: return
	var d: Dictionary = _righe[_primo + i]; var vivo: bool = d.tipo not in ["spento", "attesa"]; var col: Color = t.accento if d.tipo in ["chiede", "stanza", "rientra"] else (VERDE if d.tipo == "menu" else (T.AZZURRO if vivo else Color(t.testo, 0.35)))
	foglio.draw_rect(Rect2(r.position, Vector2(6, r.size.y)), col); var m := r.position + Vector2(34, r.size.y / 2)
	if vivo: foglio.draw_circle(m, 8, col, true, -1, true)
	else: foglio.draw_circle(m, 7, col, false, 2.0, true)   # spento: anche la forma lo dice, non solo il colore
	var n := _come(d).to_upper(); T.scrivi(foglio, t.titoli, n, r.position + Vector2(60, 39), T.adatta(t.titoli, n, 36, 330, 16), t.testo if vivo else Color(t.testo, 0.6))
	var g := Lingua.t(GIOCHI.get(d.get("game", ""), "")); var s := ""
	match d.tipo:
		"chiede": s = "ti ha aggiunto: accetti?"
		"stanza": s = Lingua.t("stanza aperta") + (": " + g if g != "" else "")
		"stanza_piena": s = Lingua.t("in stanza con un altro") + (": " + g if g != "" else "")
		"rientra": s = "vi aspetta la partita di prima"
		"partita": s = Lingua.t("sta giocando") + (": " + g if g != "" else "")
		"menu": s = "in linea"
		"attesa": s = "richiesta mandata, deve accettare"
		"spento": s = "non in linea"
	T.scrivi(foglio, T.TESTO, s, r.position + Vector2(410, 36), T.adatta(T.TESTO, s, 25, 410, 14), Color(t.testo, 0.95 if vivo else 0.6))

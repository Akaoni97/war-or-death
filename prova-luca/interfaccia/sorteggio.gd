class_name Sorteggio
extends ColorRect
## INTERCETTAZIONE RADIO: chi si avvicina di piu alla frequenza nemica decide chi comincia (minigioco chiesto da Luca, 24/12/2026).
## La lancetta corre sulla banda: SPAZIO o clic la ferma, un colpo solo. Contro il computer tira anche lui; in due sullo stesso PC, uno per volta.
## Solo la scena: le regole ricevono soltanto chi comincia (carte/inizio.gd). Esc salta: decide la sorte.

signal deciso(primo: int)
enum Fase { FERMO, CORRE, NEMICO, ESITO, SCEGLI }
const BANDA := [30.0, 88.0]                   # MHz
const ERRORE_NEMICO := 0.085                  # quanto puo sbagliare il computer, in parte di banda
const GIRO := 1.15                            # secondi da un capo all'altro
const FOSFORO := Color(0.42, 1.0, 0.62)
static var attivo := not Carriera.in_prova()   # le prove partono subito, se non lo chiedono
var fase := Fase.FERMO
var bersaglio := 0.5                          # 0..1 sulla banda
var tiri := [-1.0, -1.0]                      # dove si e fermato ognuno
var tocca := 0
var vince := -1
var contro_cpu := true
var nomi := ["SQUADRA BLU", "SQUADRA ROSSA"]
var strade: Array[String] = ["", ""]
var nota := ""                                # cosa cambia per tutti in questa mappa
var _t := 0.0
var _pausa := 0.0
var _quadro := Control.new()
var _fila := HBoxContainer.new()
var _bottoni: Array[Button] = []
var suona := Callable()                       # (nome del suono)


func _init() -> void:
	visible = false; z_index = 15; theme = Stile.tema(); mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE; _quadro.set_anchors_preset(Control.PRESET_CENTER); _quadro.offset_left = -440; _quadro.offset_right = 440; _quadro.offset_top = -270; _quadro.offset_bottom = 270; _quadro.draw.connect(_disegna); add_child(_quadro)
	_fila.set_anchors_preset(Control.PRESET_CENTER); _fila.offset_left = -400; _fila.offset_right = 400; _fila.offset_top = 162; _fila.offset_bottom = 245; _fila.add_theme_constant_override("separation", 16); add_child(_fila)
	for i in 2:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_theme_font_size_override("font_size", 17); b.pressed.connect(_scegli.bind(i)); _fila.add_child(b); _bottoni.append(b)


## vs_cpu: il rosso e il computer. chi: i nomi delle due parti. modi: cosa vuol dire cominciare o aspettare in questa mappa. vale: cosa cambia per tutti.
func apri(vs_cpu: bool, chi: Array, modi: Array[String], vale := "") -> void:
	contro_cpu = vs_cpu; nomi = chi; strade = modi; nota = vale; tiri = [-1.0, -1.0]; tocca = 0; vince = -1; _t = randf(); fase = Fase.CORRE; _fila.visible = false
	bersaglio = randf_range(0.14, 0.86); color = Color(0.0, 0.01, 0.01, 0.74 if vs_cpu else 1.0); visible = true; _suona("radio_statica")


func lancetta() -> float: return pingpong(_t, 1.0)


func _suona(n: String) -> void: if suona.is_valid(): suona.call(n)


func _process(dt: float) -> void:
	if not visible: return
	_quadro.queue_redraw(); _t += dt / GIRO
	if fase == Fase.CORRE or fase == Fase.SCEGLI: return
	_pausa -= dt
	if _pausa > 0: return
	match fase:
		Fase.NEMICO: _segna(clampf(bersaglio + randf_range(0.004, ERRORE_NEMICO) * (1 if randf() < 0.5 else -1), 0.0, 1.0))
		Fase.ESITO:
			if contro_cpu and vince == 1: _chiudi(1)
			else:
				fase = Fase.SCEGLI; _fila.visible = true
				for i in 2: _bottoni[i].text = ["ATTACCHIAMO NOI\n", "PRIMA LORO\n"][i] + strade[i]


## Ferma la lancetta di chi tocca.
func ferma() -> void: if fase == Fase.CORRE: _segna(lancetta())


func _segna(dove: float) -> void:
	tiri[tocca] = dove; _suona("radio_click")
	if tocca == 0:
		tocca = 1; _t = randf(); fase = Fase.NEMICO if contro_cpu else Fase.CORRE; _pausa = 0.9
		return
	vince = 0 if absf(tiri[0] - bersaglio) <= absf(tiri[1] - bersaglio) else 1
	fase = Fase.ESITO; _pausa = 1.7 if contro_cpu and vince == 1 else 0.9; _suona("selezione" if vince == 0 or not contro_cpu else "radio_statica")


## i: 0 comincia chi ha vinto, 1 comincia l'altro.
func _scegli(i: int) -> void: if fase == Fase.SCEGLI: _suona("ui_click"); _chiudi(vince if i == 0 else 1 - vince)


func _chiudi(primo: int) -> void: fase = Fase.FERMO; visible = false; deciso.emit(primo)


func _input(ev: InputEvent) -> void:
	if not visible: return
	if ev is InputEventKey:
		get_viewport().set_input_as_handled()
		if not ev.pressed or ev.echo: return
		if ev.keycode == KEY_ESCAPE: _chiudi(randi() % 2)
		elif ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: ferma()
	elif ev is InputEventMouseButton and fase != Fase.SCEGLI:
		get_viewport().set_input_as_handled()
		if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: ferma()


# --- disegno

static func mhz(q: float) -> String: return "%.2f MHz" % lerpf(BANDA[0], BANDA[1], q)


func _scritta() -> String:
	match fase:
		Fase.CORRE: return ("" if contro_cpu else nomi[tocca] + ": ") + "SPAZIO O CLIC PER FERMARE LA LANCETTA"
		Fase.NEMICO: return "%s STA CERCANDO..." % nomi[1]
		Fase.ESITO, Fase.SCEGLI:
			var v := "%s INTERCETTA LA TRASMISSIONE" % nomi[vince]
			return v + (": COMINCIA" if fase == Fase.ESITO and contro_cpu and vince == 1 else (". DECIDI TU" if fase == Fase.SCEGLI and contro_cpu else ""))
	return ""


func _disegna() -> void:
	var q := _quadro; var m := q.size; var t := Time.get_ticks_msec() * 0.001
	Stile.fascia(q, Rect2(Vector2.ZERO, m), FOSFORO, 26.0, Color(0.03, 0.045, 0.042, 0.98))
	Stile.centro(q, Stile.TITOLI, "INTERCETTAZIONE RADIO", Vector2(m.x / 2, 50), 32, Stile.CHIARO)
	var vale := fase == Fase.SCEGLI and nota != ""   # prima di scegliere si legge cosa cambia in questa mappa
	Stile.centro(q, Stile.PIANO, nota + ", per tutte e due le squadre" if vale else "Trova la frequenza nemica. Chi ci va più vicino decide chi comincia", Vector2(m.x / 2, 78), 16, Stile.ORO if vale else Stile.GRIGIO, 3)
	# schermo a fosfori
	var s := Rect2(50, 100, m.x - 100, 200); q.draw_rect(s, Color(0.01, 0.05, 0.03)); q.draw_rect(s, Color(FOSFORO, 0.35), false, 1.5)
	for i in range(1, 12): q.draw_line(Vector2(s.position.x + s.size.x * i / 12, s.position.y), Vector2(s.position.x + s.size.x * i / 12, s.end.y), Color(FOSFORO, 0.09))
	for i in range(1, 5): q.draw_line(Vector2(s.position.x, s.position.y + s.size.y * i / 5), Vector2(s.end.x, s.position.y + s.size.y * i / 5), Color(FOSFORO, 0.09))
	var onda := PackedVector2Array(); var base := s.end.y - 26
	for i in 261:
		var x := i / 260.0; var picco := exp(-pow((x - bersaglio) / 0.016, 2.0)) * (118 + 10 * sin(t * 23)) + exp(-pow((x - bersaglio) / 0.05, 2.0)) * 22
		onda.append(Vector2(s.position.x + x * s.size.x, base - picco - absf(sin(x * 190 + t * 9) * sin(x * 71 - t * 6)) * 15 - 4 * sin(x * 37 + t * 4)))
	q.draw_polyline(onda, Color(FOSFORO, 0.22), 6.0, true); q.draw_polyline(onda, FOSFORO, 1.8, true)
	Stile.centro(q, Stile.PIANO, mhz(bersaglio), Vector2(s.position.x + bersaglio * s.size.x, s.position.y + 20), 14, FOSFORO, 3)
	# scala
	for i in 59:
		var x := s.position.x + s.size.x * i / 58.0; var dieci := (int(BANDA[0]) + i) % 10 == 0; q.draw_line(Vector2(x, s.end.y + 6), Vector2(x, s.end.y + (18 if dieci else 11)), Color(Stile.CHIARO, 0.7 if dieci else 0.3), 1.0)
		if dieci: Stile.centro(q, Stile.PIANO, str(int(BANDA[0]) + i), Vector2(x, s.end.y + 33), 12, Stile.GRIGIO, 2)
	for i in 2: if tiri[i] >= 0: _asta(s, tiri[i], Stile.SQUADRA[i], 1.0)
	if fase == Fase.CORRE or fase == Fase.NEMICO: _asta(s, lancetta(), Stile.SQUADRA[tocca] if fase == Fase.NEMICO or not contro_cpu else Stile.ORO, 1.0)
	# le due letture
	for i in 2:
		var x := m.x * (0.27 if i == 0 else 0.73); var c: Color = Stile.SQUADRA[i]; var su := vince == i
		Stile.centro(q, Stile.TITOLI, nomi[i], Vector2(x, 362), 17, c if vince < 0 or su else Color(c, 0.45))
		Stile.centro(q, Stile.PIANO, "in ascolto" if tiri[i] < 0 else "%s, scarto %.2f" % [mhz(tiri[i]), absf(tiri[i] - bersaglio) * (BANDA[1] - BANDA[0])], Vector2(x, 384), 15, Stile.CHIARO if su else Stile.GRIGIO, 3)
	var lampo := 0.65 + 0.35 * sin(t * 6) if fase == Fase.CORRE else 1.0
	Stile.centro(q, Stile.TITOLI, _scritta(), Vector2(m.x / 2, 419 if fase == Fase.SCEGLI else 446), 20, Color(Stile.ORO, lampo))
	if fase == Fase.CORRE: Stile.centro(q, Stile.PIANO, "Esc: tira a sorte", Vector2(m.x / 2, 500), 13, Stile.GRIGIO, 3)


func _asta(s: Rect2, dove: float, c: Color, a: float) -> void:
	var x := s.position.x + dove * s.size.x; _quadro.draw_line(Vector2(x, s.position.y), Vector2(x, s.end.y + 4), Color(c, 0.25 * a), 8.0); _quadro.draw_line(Vector2(x, s.position.y - 4), Vector2(x, s.end.y + 4), Color(c, a), 2.5, true)
	_quadro.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, s.position.y - 12), Vector2(x + 8, s.position.y - 12), Vector2(x, s.position.y)]), Color(c, a))

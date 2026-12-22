extends Control
## WAR OR DEATH - Launcher premium autoaggiornante.
## Controlla GitHub Releases, scarica l'ultima build se e' cambiata,
## poi lancia il gioco. Offline: se il gioco c'e' gia', si gioca lo stesso.

const Agg := preload("res://scripts/aggiornamento.gd")
## Sfondo scelto da Nicholas (22/12/2026): variante A «Squadra nella nebbia».
const SFONDO: Texture2D = preload("res://assets/sfondo-a.jpg")
## Font militari liberi (SIL OFL 1.1, licenze in assets/font/):
## Black Ops One = stencil da equipaggiamento (titolo, targhette, pulsanti),
## Share Tech Mono = strumentazione tecnica (numeri, stati, display).
const FONT_STENCIL: Font = preload("res://assets/font/BlackOpsOne-Regular.ttf")
const FONT_TECNICO: Font = preload("res://assets/font/ShareTechMono-Regular.ttf")
const URL_RELEASE := "https://api.github.com/repos/Akaoni97/war-or-death/releases/latest"

## Palette militare (richiesta Nicholas 22/12/2026): oliva, kaki, gunmetal,
## nero fumo, ambra/ottone. Niente blu/arancione neon.
const OLIVA_SCURO := Color(0.075, 0.09, 0.045, 0.92)
const GUNMETAL := Color(0.115, 0.125, 0.11, 0.94)
const NERO_FUMO := Color(0.045, 0.05, 0.04)
const KAKI := Color(0.62, 0.58, 0.42)
const SABBIA := Color(0.84, 0.77, 0.59)
const AMBRA := Color(0.85, 0.57, 0.15)
const OTTONE := Color(0.96, 0.73, 0.31)
const TESTO := Color(0.94, 0.93, 0.86)
const TESTO_FIOCO := Color(0.69, 0.69, 0.58)
const VERDE := Color(0.58, 0.78, 0.34)
const ROSSO := Color(0.87, 0.27, 0.19)

var _cartella_base := ""
var _cartella_gioco := ""
var _versione_locale: Dictionary = {}
var _release: Dictionary = {}
var _stato := "avvio"  # controllo | aggiornato | disponibile | scarico | installo | offline | errore
var _tempo := 0.0
var _demo := false

var _lbl_stato: Label
var _lbl_dettaglio: Label
var _lbl_installata: Label
var _lbl_disponibile: Label
var _registro: Label
var _pannello_radio: PanelContainer
var _btn_gioca: Button
var _btn_aggiorna: Button
var _barra: ProgressBar
var _lbl_progresso: Label
var _punto_stato: ColorRect

var _radio: RadioOverlay

var _http_check: HTTPRequest
var _http_download: HTTPRequest
var _scaricati_prec := 0
var _tempo_prec := 0.0
var _velocita := 0.0


func _ready() -> void:
	_demo = "--demo" in OS.get_cmdline_user_args()
	_cartella_base = OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor"):
		_cartella_base = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	_cartella_gioco = _cartella_base.path_join("gioco")
	_versione_locale = Agg.leggi_versione_locale(_cartella_gioco)
	_costruisci_ui()
	_http_check = HTTPRequest.new()
	_http_check.timeout = 15.0
	add_child(_http_check)
	_http_check.request_completed.connect(_on_controllo_finito)
	_http_download = HTTPRequest.new()
	add_child(_http_download)
	_http_download.request_completed.connect(_on_download_finito)
	if _demo:
		_mostra_demo()
	else:
		_controlla_aggiornamenti()
	_gestisci_screenshot()


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()
	if _radio:
		_radio.tempo = _tempo
		_radio.stato = _stato
		_radio.progresso = _barra.value if _barra else 0.0
		_radio.queue_redraw()
	if _punto_stato:
		var s := 0.75 + 0.25 * sin(_tempo * 3.0)
		_punto_stato.modulate.a = s
	if _stato == "scarico" and _http_download:
		var scaricati := _http_download.get_downloaded_bytes()
		var totale := _http_download.get_body_size()
		if totale <= 0:
			totale = int(_release.get("zip_size", 0))
		if _tempo - _tempo_prec >= 0.4:
			_velocita = float(scaricati - _scaricati_prec) / maxf(_tempo - _tempo_prec, 0.001)
			_scaricati_prec = scaricati
			_tempo_prec = _tempo
		if totale > 0:
			var pct := clampf(float(scaricati) / float(totale) * 100.0, 0.0, 100.0)
			_barra.value = pct
			_lbl_progresso.text = "%d%%  -  %s di %s  -  %s/s" % [
				int(pct), Agg.formatta_mb(scaricati), Agg.formatta_mb(totale),
				Agg.formatta_mb(int(_velocita))]


# ------------------------------------------------------------------ logica

func _controlla_aggiornamenti() -> void:
	_imposta_stato("controllo", "Controllo aggiornamenti...",
		"Sto chiedendo a GitHub se c'e' una build piu' nuova.")
	var err := _http_check.request(URL_RELEASE, [
		"Accept: application/vnd.github+json",
		"User-Agent: WarOrDeath-Launcher",
	])
	if err != OK:
		_offline("Non riesco a contattare GitHub.")


func _on_controllo_finito(risultato: int, codice: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
	if risultato != HTTPRequest.RESULT_SUCCESS or codice != 200:
		if codice == 404:
			_offline("Nessuna release pubblicata su GitHub, per ora.")
		else:
			_offline("GitHub non risponde (codice %d). Sei offline?" % codice)
		return
	var release: Dictionary = Agg.analizza_release(corpo.get_string_from_utf8())
	if not release.get("ok", false):
		_offline(String(release.get("errore", "Release non leggibile.")))
		return
	_release = release
	_lbl_disponibile.text = "Ultima build:  %s" % release["tag"]
	# Niente descrizione nella radio (richiesta Nicholas 22/12/2026):
	# le note build restano solo nel tooltip del pannello.
	_pannello_radio.tooltip_text = String(release.get("note", "Nessuna nota per questa build."))
	_aggiorna_registro("BUILD RILEVATA")
	var tag_locale := String(_versione_locale.get("tag", ""))
	if Agg.e_piu_nuova(String(release["tag"]), tag_locale):
		if Agg.gioco_presente(_cartella_gioco):
			_imposta_stato("disponibile", "Nuova build disponibile!",
				"Premi AGGIORNA ORA, oppure gioca subito con la build attuale.")
			_btn_aggiorna.visible = true
		else:
			_scarica()  # prima installazione: via, senza chiedere
	else:
		_imposta_stato("aggiornato", "Sei aggiornato. Buona caccia, operatore.",
			"Build %s pronta." % String(release["tag"]))


func _offline(messaggio: String) -> void:
	if Agg.gioco_presente(_cartella_gioco):
		_imposta_stato("offline", messaggio,
			"Nessun problema: la build installata si avvia lo stesso.")
	else:
		_imposta_stato("errore", messaggio,
			"Il gioco non e' ancora installato: serve una connessione per il primo download.")


func _scarica() -> void:
	if _release.is_empty():
		_controlla_aggiornamenti()
		return
	DirAccess.make_dir_recursive_absolute(_cartella_gioco)
	_http_download.download_file = _cartella_gioco.path_join(".download.zip")
	_scaricati_prec = 0
	_tempo_prec = _tempo
	_velocita = 0.0
	_barra.value = 0
	_imposta_stato("scarico", "Scarico la nuova build...",
		"%s  -  non chiudere il launcher." % String(_release.get("tag", "")))
	var err := _http_download.request(String(_release["zip_url"]), [
		"User-Agent: WarOrDeath-Launcher",
	])
	if err != OK:
		_offline("Download non partito. Riprova tra un attimo.")


func _on_download_finito(risultato: int, codice: int, _h: PackedStringArray, _c: PackedByteArray) -> void:
	var zip := _cartella_gioco.path_join(".download.zip")
	if risultato != HTTPRequest.RESULT_SUCCESS or codice != 200:
		DirAccess.remove_absolute(zip)
		_offline("Download interrotto (codice %d). La build precedente e' intatta." % codice)
		return
	_imposta_stato("installo", "Installo la nuova build...", "Un attimo, quasi fatto.")
	_barra.value = 100
	_lbl_progresso.text = "Installazione..."
	await get_tree().process_frame
	var versione := {
		"tag": String(_release.get("tag", "")),
		"nome": String(_release.get("nome", "")),
		"data": String(_release.get("data", "")),
		"note": String(_release.get("note", "")),
	}
	var esito: Dictionary = Agg.installa_zip(zip, _cartella_gioco, versione)
	DirAccess.remove_absolute(zip)
	if esito.get("ok", false):
		_versione_locale = versione
		_lbl_installata.text = "Installata:  %s" % versione["tag"]
		_btn_aggiorna.visible = false
		_imposta_stato("aggiornato", "Aggiornato! Buona caccia, operatore.",
			"Build %s pronta. Premi GIOCA." % versione["tag"])
	else:
		_offline(String(esito.get("errore", "Installazione fallita.")))


func _gioca() -> void:
	var exe := _cartella_gioco.path_join(Agg.NOME_EXE)
	if not FileAccess.file_exists(exe):
		_offline("Il gioco non e' installato: scarica prima la build.")
		return
	var pid := OS.create_process(exe, [])
	if pid > 0:
		_imposta_stato(_stato, "Buona caccia, operatore.", "WAR OR DEATH si sta avviando...")
		await get_tree().create_timer(1.2).timeout
		get_tree().quit()
	else:
		_imposta_stato("errore", "Non riesco ad avviare il gioco.",
			"Prova ad aprire %s a mano dalla cartella gioco." % Agg.NOME_EXE)


func _imposta_stato(stato: String, titolo: String, dettaglio: String) -> void:
	_stato = stato
	_lbl_stato.text = titolo
	_lbl_dettaglio.text = dettaglio
	var presente := Agg.gioco_presente(_cartella_gioco)
	_btn_gioca.disabled = not presente or stato in ["scarico", "installo"]
	_btn_aggiorna.disabled = stato in ["scarico", "installo", "controllo"]
	_barra.visible = stato in ["scarico", "installo"]
	_lbl_progresso.visible = _barra.visible
	match stato:
		"aggiornato":
			_punto_stato.color = VERDE
		"disponibile", "scarico", "installo", "controllo":
			_punto_stato.color = OTTONE
		"offline":
			_punto_stato.color = SABBIA
		_:
			_punto_stato.color = ROSSO


# ------------------------------------------------------------------ UI

func _stile(bg: Color, bordo: Color, raggio: int, spessore := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(raggio)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 12
	s.shadow_offset = Vector2(0, 4)
	return s


func _aggiorna_registro(evento: String) -> void:
	if _registro:
		_registro.text = "> CANALE APERTO\n> %s\n> IN ATTESA ORDINI" % evento


func _etichetta(testo: String, dimensione: int, colore := TESTO, stencil := false) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_override("font", FONT_STENCIL if stencil else FONT_TECNICO)
	l.add_theme_font_size_override("font_size", dimensione)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _pannello(pos: Vector2, dim: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.size = dim
	p.add_theme_stylebox_override("panel", _stile(OLIVA_SCURO, Color(0.62, 0.58, 0.42, 0.55), 6, 2))
	add_child(p)
	return p


func _viti(rect: Rect2) -> void:
	# Viti agli angoli: pannelli come piastre di equipaggiamento.
	for angolo in [rect.position + Vector2(9, 9),
			rect.position + Vector2(rect.size.x - 15, 9),
			rect.position + Vector2(9, rect.size.y - 15),
			rect.position + Vector2(rect.size.x - 15, rect.size.y - 15)]:
		var v := ColorRect.new()
		v.color = Color(0.55, 0.5, 0.36, 0.9)
		v.position = angolo
		v.size = Vector2(6, 6)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(v)


func _pulsante(testo: String, pos: Vector2, dim: Vector2, primario: bool) -> Button:
	var b := Button.new()
	b.text = testo
	b.position = pos
	b.size = dim
	b.add_theme_font_override("font", FONT_STENCIL)
	b.add_theme_font_size_override("font_size", 32 if primario else 17)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	if primario:
		b.add_theme_stylebox_override("normal", _stile(Color(0.30, 0.37, 0.14), AMBRA, 6, 2))
		b.add_theme_stylebox_override("hover", _stile(Color(0.40, 0.48, 0.18), OTTONE, 6, 2))
		b.add_theme_stylebox_override("pressed", _stile(Color(0.23, 0.29, 0.10), AMBRA, 6, 2))
		b.add_theme_stylebox_override("disabled", _stile(Color(0.16, 0.17, 0.12, 0.85), Color(0.45, 0.44, 0.34, 0.5), 6, 1))
	else:
		b.add_theme_stylebox_override("normal", _stile(GUNMETAL, Color(0.62, 0.58, 0.42, 0.65), 6, 1))
		b.add_theme_stylebox_override("hover", _stile(Color(0.17, 0.19, 0.13, 0.96), OTTONE, 6, 1))
		b.add_theme_stylebox_override("pressed", _stile(Color(0.08, 0.09, 0.06, 0.96), AMBRA, 6, 1))
		b.add_theme_stylebox_override("disabled", _stile(Color(0.07, 0.08, 0.06, 0.75), Color(0.4, 0.4, 0.32, 0.45), 6, 1))
	b.pivot_offset = dim / 2.0
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.12))
	b.mouse_exited.connect(func() -> void:
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	add_child(b)
	return b


func _costruisci_ui() -> void:
	# Titolo
	var sopratitolo := _etichetta("[ T A C T I C A L   S Q U A D   W A R F A R E ]", 16, OTTONE)
	sopratitolo.position = Vector2(52, 44)
	add_child(sopratitolo)
	var titolo := _etichetta("WAR OR DEATH", 72, TESTO, true)
	titolo.position = Vector2(46, 74)
	titolo.add_theme_color_override("font_outline_color", Color(0.03, 0.035, 0.02))
	titolo.add_theme_constant_override("outline_size", 10)
	add_child(titolo)
	var linea := ColorRect.new()
	linea.color = AMBRA
	linea.position = Vector2(52, 168)
	linea.size = Vector2(300, 4)
	add_child(linea)
	var firma := _etichetta("Un gioco di Nicholas & Luca", 18, TESTO_FIOCO)
	firma.position = Vector2(52, 182)
	add_child(firma)

	# Pannello radio (destra): niente descrizione (richiesta Nicholas
	# 22/12/2026), solo equipaggiamento vero e registro telegrafico.
	var pannello_note := _pannello(Vector2(852, 44), Vector2(376, 400))
	_pannello_radio = pannello_note
	_viti(Rect2(852, 44, 376, 400))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pannello_note.add_child(vb)
	# Testata radio: griglia grande, manopole, LED, levetta (overlay).
	var testata := Control.new()
	testata.custom_minimum_size = Vector2(330, 96)
	testata.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(testata)
	var modello := _etichetta("RT-97 · RADIO DA CAMPO", 15, SABBIA, true)
	modello.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(modello)
	_lbl_installata = _etichetta("Installata:  %s" % String(_versione_locale.get("tag", "nessuna")), 17, Color(0.98, 0.97, 0.90))
	vb.add_child(_lbl_installata)
	_lbl_disponibile = _etichetta("Ultima build:  controllo...", 17, SABBIA)
	vb.add_child(_lbl_disponibile)
	# Strumenti: S-meter, batteria, selettore canale (disegnati dall'overlay).
	var strumenti := Control.new()
	strumenti.custom_minimum_size = Vector2(330, 84)
	strumenti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(strumenti)
	_registro = _etichetta("> CANALE APERTO\n> IN ATTESA ORDINI", 14, Color(0.62, 0.85, 0.42))
	vb.add_child(_registro)

	# Pannello stato (basso, largo)
	var pannello_stato := _pannello(Vector2(48, 548), Vector2(1184, 128))
	_viti(Rect2(48, 548, 1184, 128))
	var vs := VBoxContainer.new()
	vs.add_theme_constant_override("separation", 6)
	pannello_stato.add_child(vs)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	vs.add_child(riga)
	_punto_stato = ColorRect.new()
	_punto_stato.color = OTTONE
	_punto_stato.custom_minimum_size = Vector2(14, 14)
	_punto_stato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(_punto_stato)
	_lbl_stato = _etichetta("Avvio...", 24)
	riga.add_child(_lbl_stato)
	_lbl_dettaglio = _etichetta("", 17, TESTO_FIOCO)
	vs.add_child(_lbl_dettaglio)
	_barra = ProgressBar.new()
	_barra.min_value = 0
	_barra.max_value = 100
	_barra.value = 0
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(848, 18)
	_barra.add_theme_stylebox_override("background", _stile(NERO_FUMO, Color(0.62, 0.58, 0.42, 0.5), 4))
	_barra.add_theme_stylebox_override("fill", _stile(Color(0.72, 0.52, 0.18), OTTONE, 4))
	vs.add_child(_barra)
	_lbl_progresso = _etichetta("", 16, OTTONE)
	vs.add_child(_lbl_progresso)

	# Pulsanti
	_btn_gioca = _pulsante("▶  GIOCA", Vector2(52, 430), Vector2(360, 92), true)
	_btn_gioca.pressed.connect(_gioca)
	_btn_aggiorna = _pulsante("⬇  AGGIORNA ORA", Vector2(432, 448), Vector2(280, 56), false)
	_btn_aggiorna.visible = false
	_btn_aggiorna.pressed.connect(_scarica)
	var btn_controlla := _pulsante("↻  CONTROLLA", Vector2(432, 448), Vector2(280, 56), false)
	btn_controlla.pressed.connect(func() -> void:
		_btn_aggiorna.visible = false
		_controlla_aggiornamenti())
	# AGGIORNA sostituisce CONTROLLA quando c'e' una build nuova.
	_btn_aggiorna.visibility_changed.connect(func() -> void:
		btn_controlla.visible = not _btn_aggiorna.visible)

	# Dettagli radio militare sopra i pannelli (richiesta Nicholas 22/12/2026):
	# griglia, quadrante frequenza, manopole, LED, targhette, antenna, PTT.
	_radio = RadioOverlay.new()
	_radio.font_stencil = FONT_STENCIL
	_radio.font_tecnico = FONT_TECNICO
	_radio.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_radio)


# ------------------------------------------------------------------ radio
# Banner come equipaggiamento radio militare vero (richiesta Nicholas
# 22/12/2026: «i banner tipo più militari, magari una radio»): corpo in
# metallo oliva vissuto, griglia altoparlante, quadrante frequenza con ago,
# manopole zigrinate, levetta, LED di stato, targhette avvitate, antenna,
# pulsante GIOCA come tasto di trasmissione PTT, scarico a segmenti segnale.
class RadioOverlay:
	extends Control
	var tempo := 0.0
	var stato := "avvio"
	var progresso := 0.0
	var font_stencil: Font
	var font_tecnico: Font

	const OLIVA := Color(0.16, 0.19, 0.09)
	const OLIVA_CHIARO := Color(0.30, 0.35, 0.17)
	const GUN := Color(0.13, 0.14, 0.12)
	const FUMO := Color(0.05, 0.055, 0.045)
	const KAKI := Color(0.62, 0.58, 0.42)
	const SABBIA := Color(0.84, 0.77, 0.59)
	const AMBRA := Color(0.85, 0.57, 0.15)
	const OTTONE := Color(0.96, 0.73, 0.31)
	const LCD := Color(0.07, 0.11, 0.05)
	const LCD_TESTO := Color(0.62, 0.85, 0.42)

	func _colore_led() -> Color:
		match stato:
			"aggiornato":
				return Color(0.45, 0.90, 0.35)
			"disponibile", "scarico", "installo", "controllo":
				return OTTONE
			"offline":
				return SABBIA
			_:
				return Color(0.95, 0.30, 0.20)

	func _vite(centro: Vector2, angolo: float) -> void:
		draw_circle(centro + Vector2(1.2, 1.8), 6.0, Color(0, 0, 0, 0.55))
		draw_circle(centro, 6.0, Color(0.03, 0.03, 0.025, 0.9))
		draw_circle(centro, 5.0, Color(0.52, 0.50, 0.40))
		draw_arc(centro, 5.0, 0, TAU, 24, Color(0.78, 0.74, 0.58), 1.2)
		var d := Vector2(cos(angolo), sin(angolo)) * 3.6
		draw_line(centro - d, centro + d, Color(0.10, 0.10, 0.08), 1.8)

	func _viti_pannello(rect: Rect2) -> void:
		var m := 13.0
		_vite(rect.position + Vector2(m, m), 0.6)
		_vite(rect.position + Vector2(rect.size.x - m, m), 2.1)
		_vite(rect.position + Vector2(m, rect.size.y - m), 1.2)
		_vite(rect.position + Vector2(rect.size.x - m, rect.size.y - m), 2.8)

	func _piastra(rect: Rect2, riempimento: Color) -> void:
		# Metallo oliva usurato: ombra portata, gradiente verticale, bordi
		# consumati chiari, graffi deterministici, sporco agli angoli.
		draw_rect(rect.grow(2.0).grow_side(SIDE_BOTTOM, 3.0), Color(0, 0, 0, 0.55))
		for i in 12:
			var t := float(i) / 11.0
			var c := riempimento.lerp(Color(0, 0, 0, riempimento.a), t * 0.35)
			c = c.lerp(Color(1, 0.98, 0.88, riempimento.a), (1.0 - t) * 0.06)
			draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y * t,
				rect.size.x, rect.size.y / 11.0 + 1.0), c)
		draw_rect(rect, Color(KAKI, 0.55), false, 1.5)
		draw_line(rect.position + Vector2(2, 1.5), rect.position + Vector2(rect.size.x - 2, 1.5),
			Color(1, 1, 1, 0.16), 1.5)
		draw_line(rect.position + Vector2(1.5, 2), rect.position + Vector2(1.5, rect.size.y - 2),
			Color(1, 1, 1, 0.07), 1.5)
		draw_line(rect.position + Vector2(2, rect.size.y - 1.5),
			rect.position + Vector2(rect.size.x - 2, rect.size.y - 1.5), Color(0, 0, 0, 0.5), 2.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(rect.position.x * 7.0 + rect.position.y * 13.0 + rect.size.x)
		for i in 14:
			var gx := rect.position.x + rng.randf() * rect.size.x
			var gy := rect.position.y + rng.randf() * rect.size.y
			var lung := rng.randf_range(6.0, 30.0)
			var ang := rng.randf_range(-0.25, 0.25)
			draw_line(Vector2(gx, gy), Vector2(gx + cos(ang) * lung, gy + sin(ang) * lung),
				Color(0.85, 0.83, 0.68, rng.randf_range(0.05, 0.16)), 1.0)
		for angolo in [rect.position, rect.position + Vector2(rect.size.x, 0),
				rect.position + Vector2(0, rect.size.y), rect.position + rect.size]:
			draw_circle(angolo, 16.0, Color(0, 0, 0, 0.10))
			draw_circle(angolo, 8.0, Color(0, 0, 0, 0.12))

	func _griglia(rect: Rect2) -> void:
		# Griglia altoparlante con profondita': incasso scuro, fori con
		# luce sotto e ombra sopra, rete metallica fine.
		_piastra(rect, Color(0.07, 0.08, 0.05))
		var interno := rect.grow(-7.0)
		draw_rect(interno, Color(0.015, 0.02, 0.012))
		draw_rect(interno, Color(0, 0, 0, 0.8), false, 2.0)
		var colonne := int(interno.size.x / 11.0)
		var righe := int(interno.size.y / 11.0)
		for r in righe:
			for c in colonne:
				var centro := interno.position + Vector2(6.0 + float(c) * 11.0, 6.0 + float(r) * 11.0)
				draw_circle(centro + Vector2(0, 1.2), 3.1, Color(0.42, 0.43, 0.31, 0.85))
				draw_circle(centro, 3.1, Color(0.0, 0.0, 0.0))
				draw_arc(centro, 3.1, PI * 0.15, PI * 0.85, 10, Color(0.65, 0.64, 0.48, 0.7), 1.0)
		draw_line(interno.position + Vector2(8, interno.size.y - 4),
			interno.position + Vector2(interno.size.x * 0.4, 4), Color(1, 1, 1, 0.05), 10.0)
		_vite(rect.position + Vector2(7, 7), 0.4)
		_vite(rect.position + Vector2(rect.size.x - 7, 7), 1.7)
		_vite(rect.position + Vector2(7, rect.size.y - 7), 2.9)
		_vite(rect.position + Vector2(rect.size.x - 7, rect.size.y - 7), 2.4)

	func _manopola(centro: Vector2, raggio: float, rotazione: float) -> void:
		draw_circle(centro + Vector2(0, 3), raggio + 2.0, Color(0, 0, 0, 0.5))
		draw_circle(centro, raggio + 2.0, GUN)
		# Zigrinatura: tacche tutto intorno al bordo.
		for i in 24:
			var a := float(i) / 24.0 * TAU
			var d := Vector2(cos(a), sin(a))
			draw_line(centro + d * (raggio - 2.5), centro + d * (raggio + 1.5),
				Color(0.42, 0.43, 0.34), 2.0)
		draw_circle(centro, raggio - 3.0, OLIVA_CHIARO)
		draw_arc(centro, raggio - 5.0, PI * 0.9, PI * 1.9, 24, Color(1, 1, 1, 0.20), 3.0)
		draw_arc(centro, raggio - 5.0, -PI * 0.1, PI * 0.9, 24, Color(0, 0, 0, 0.35), 3.0)
		for i in 18:
			var a2 := float(i) / 18.0 * TAU
			var d2 := Vector2(cos(a2), sin(a2))
			draw_line(centro + d2 * (raggio * 0.55), centro + d2 * (raggio - 6.0),
				Color(0, 0, 0, 0.18), 1.6)
		draw_arc(centro, raggio - 3.0, 0, TAU, 40, Color(KAKI, 0.7), 1.5)
		draw_circle(centro, raggio * 0.38, GUN)
		var ago := Vector2(cos(rotazione), sin(rotazione))
		draw_line(centro + ago * raggio * 0.30, centro + ago * (raggio - 5.0), OTTONE, 3.0)
		draw_circle(centro, 2.6, SABBIA)

	func _led(centro: Vector2, raggio: float) -> void:
		var c := _colore_led()
		var pulsa := 0.72 + 0.28 * sin(tempo * 3.2)
		draw_circle(centro, raggio + 10.0, Color(c, 0.07 * pulsa))
		draw_circle(centro, raggio + 5.0, Color(c, 0.18 * pulsa))
		draw_circle(centro, raggio + 1.8, GUN)
		draw_circle(centro, raggio, Color(c, pulsa))
		draw_circle(centro + Vector2(-raggio * 0.3, -raggio * 0.3), raggio * 0.32,
			Color(1, 1, 1, 0.75))

	func _levetta(rect: Rect2, attiva: bool) -> void:
		_piastra(rect, GUN)
		var centro := rect.get_center()
		draw_circle(centro, 7.0, Color(0.30, 0.31, 0.26))
		var punta := centro + Vector2(0, -13) if attiva else centro + Vector2(0, 13)
		draw_line(centro, punta, Color(0.72, 0.70, 0.58), 5.0)
		draw_circle(punta, 5.0, SABBIA)
		draw_circle(punta + Vector2(-1.5, -1.5), 1.8, Color.WHITE)

	func _targhetta(rect: Rect2, testo: String, colore := OTTONE) -> void:
		_piastra(rect, Color(0.10, 0.11, 0.07, 0.96))
		_vite(rect.position + Vector2(8, rect.size.y / 2), 0.9)
		_vite(rect.position + Vector2(rect.size.x - 8, rect.size.y / 2), 2.2)
		var font: Font = font_stencil if font_stencil else get_theme_default_font()
		var larghezza := font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, rect.position + Vector2((rect.size.x - larghezza) / 2.0, rect.size.y / 2 + 4.5),
			testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, colore)

	func _quadrante(rect: Rect2) -> void:
		# Finestra frequenza: LCD verde militare, tacche, ago sul progresso.
		_piastra(rect, LCD)
		var font: Font = font_tecnico if font_tecnico else get_theme_default_font()
		draw_string(font, rect.position + Vector2(10, 16), "CANALE  BUILD",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(LCD_TESTO, 0.75))
		var x0 := rect.position.x + 14.0
		var x1 := rect.position.x + rect.size.x - 14.0
		var y := rect.position.y + rect.size.y - 16.0
		draw_line(Vector2(x0, y), Vector2(x1, y), Color(LCD_TESTO, 0.55), 1.5)
		for i in 21:
			var t := float(i) / 20.0
			var alto := 13.0 if i % 5 == 0 else 7.0
			draw_line(Vector2(lerpf(x0, x1, t), y), Vector2(lerpf(x0, x1, t), y - alto),
				Color(LCD_TESTO, 0.8), 1.5)
			if i % 5 == 0:
				draw_string(font, Vector2(lerpf(x0, x1, t) - 7, y - alto - 4),
					str(30 + i * 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(LCD_TESTO, 0.85))
		var frazione: float
		if stato in ["scarico", "installo"]:
			frazione = clampf(progresso / 100.0, 0.0, 1.0)
		elif stato == "aggiornato":
			frazione = 1.0
		else:
			frazione = 0.5 + 0.38 * sin(tempo * 0.9)
		var ax := lerpf(x0, x1, frazione)
		draw_line(Vector2(ax, rect.position.y + 8), Vector2(ax, y + 3), Color(0.95, 0.35, 0.20), 2.2)
		draw_circle(Vector2(ax, rect.position.y + 8), 3.0, Color(0.95, 0.35, 0.20))
		# Riflesso vetro.
		draw_line(rect.position + Vector2(16, rect.size.y - 6),
			rect.position + Vector2(rect.size.x * 0.45, 6), Color(1, 1, 1, 0.07), 12.0)

	func _draw() -> void:
		var note := Rect2(852, 44, 376, 400)
		var stato_rect := Rect2(48, 548, 1184, 128)
		# Antenna telescopica dal pannello note, punta con sfera.
		var base_antenna := Vector2(1192, 46)
		draw_circle(base_antenna, 9.0, GUN)
		draw_circle(base_antenna, 5.5, OLIVA_CHIARO)
		var punta := Vector2(1252, 6)
		draw_line(base_antenna + Vector2(2, 2), punta + Vector2(2, 2), Color(0, 0, 0, 0.4), 4.0)
		draw_line(base_antenna, base_antenna.lerp(punta, 0.38), Color(0.42, 0.42, 0.34), 5.0)
		draw_line(base_antenna.lerp(punta, 0.36), base_antenna.lerp(punta, 0.72), Color(0.58, 0.57, 0.46), 3.4)
		draw_line(base_antenna.lerp(punta, 0.70), punta, Color(0.78, 0.76, 0.63), 2.2)
		for f in [0.38, 0.72]:
			draw_circle(base_antenna.lerp(punta, f), 3.6, GUN)
			draw_arc(base_antenna.lerp(punta, f), 3.6, 0, TAU, 16, Color(KAKI, 0.8), 1.2)
		draw_circle(punta + Vector2(1, 1.5), 4.5, Color(0, 0, 0, 0.45))
		draw_circle(punta, 4.5, AMBRA)
		draw_circle(punta + Vector2(-1.4, -1.4), 1.6, Color(1, 1, 1, 0.8))
		# Cavo a spirale pulito tra pannello note e pannello stato.
		var punti := PackedVector2Array()
		for i in 41:
			var t := float(i) / 40.0
			var p := Vector2(1214, 446).lerp(Vector2(1218, 556), t)
			p.x += sin(t * PI * 7.0) * 7.0 * sin(t * PI)
			punti.append(p)
		draw_polyline(punti, Color(0.04, 0.04, 0.03, 0.9), 4.5)
		draw_polyline(punti, Color(0.30, 0.31, 0.23, 0.9), 1.6)
		# Testata radio: griglia grande, manopole, LED, levetta.
		_griglia(Rect2(872, 60, 176, 84))
		_manopola(Vector2(1092, 102), 27.0, -2.2 + progresso / 100.0 * 2.6 + sin(tempo * 0.4) * 0.05)
		_manopola(Vector2(1156, 102), 19.0, 0.8)
		_led(Vector2(1196, 70), 6.5)
		_levetta(Rect2(1178, 96, 42, 30), stato != "errore")
		_targhetta(Rect2(1062, 56, 66, 20), "VOL", SABBIA)
		# Display frequenza intorno alle versioni installata/disponibile.
		var display := Rect2(868, 196, 344, 64)
		draw_rect(display.grow(1.5), Color(0, 0, 0, 0.55))
		draw_rect(display, Color(LCD, 0.16))
		draw_rect(display, Color(KAKI, 0.65), false, 1.5)
		for i in 11:
			var x := display.position.x + 12.0 + float(i) * (display.size.x - 24.0) / 10.0
			draw_line(Vector2(x, display.position.y + display.size.y - 8),
				Vector2(x, display.position.y + display.size.y - 3), Color(LCD_TESTO, 0.55), 1.5)
		draw_line(display.position + Vector2(18, display.size.y - 5),
			display.position + Vector2(display.size.x * 0.42, 5), Color(1, 1, 1, 0.08), 13.0)
		# Strumenti: S-meter a barre, batteria, selettore canale.
		var font_t: Font = font_tecnico if font_tecnico else get_theme_default_font()
		var smeter := Rect2(872, 282, 196, 62)
		_piastra(smeter, Color(0.08, 0.09, 0.055))
		draw_string(font_t, smeter.position + Vector2(10, 16), "SEGNALE RX",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(SABBIA, 0.85))
		var livello := 0.82 if stato == "aggiornato" else (0.55 + 0.3 * sin(tempo * 2.1) if stato in ["scarico", "controllo", "installo"] else 0.35)
		for i in 10:
			var bx := smeter.position.x + 12.0 + float(i) * 17.5
			var bh := 8.0 + float(i) * 2.6
			var accesa := float(i) / 10.0 < livello
			var col := (Color(0.55, 0.85, 0.38) if i < 7 else OTTONE) if accesa else Color(0.16, 0.17, 0.12)
			draw_rect(Rect2(bx, smeter.position.y + 52.0 - bh, 12.0, bh), col)
		var batteria := Rect2(1084, 282, 128, 62)
		_piastra(batteria, Color(0.08, 0.09, 0.055))
		draw_string(font_t, batteria.position + Vector2(10, 16), "BATTERIA",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(SABBIA, 0.85))
		for i in 5:
			var bx2 := batteria.position.x + 12.0 + float(i) * 21.0
			draw_rect(Rect2(bx2, batteria.position.y + 26.0, 16.0, 24.0),
				Color(0.55, 0.85, 0.38) if i < 4 else Color(0.16, 0.17, 0.12))
		draw_rect(Rect2(batteria.position.x + 117.0, batteria.position.y + 33.0, 5.0, 10.0), KAKI)
		# Registro trasmissioni: cornice display sotto le righe telegrafiche.
		var registro_rect := Rect2(868, 366, 344, 62)
		draw_rect(registro_rect, Color(LCD, 0.14))
		draw_rect(registro_rect, Color(KAKI, 0.45), false, 1.2)
		draw_line(registro_rect.position + Vector2(14, registro_rect.size.y - 4),
			registro_rect.position + Vector2(registro_rect.size.x * 0.36, 4), Color(1, 1, 1, 0.06), 10.0)
		_targhetta(Rect2(1096, 370, 104, 20), "REGISTRO TX", SABBIA)
		# Pannello stato: quadrante, manopole, levetta, LED.
		_quadrante(Rect2(946, 560, 266, 62))
		_manopola(Vector2(982, 650), 16.0, -1.4 + progresso / 100.0 * 2.2)
		_manopola(Vector2(1036, 650), 12.0, 2.0)
		_levetta(Rect2(1070, 636, 46, 30), stato in ["aggiornato", "scarico", "installo"])
		_led(Vector2(1140, 651), 7.0)
		_targhetta(Rect2(1158, 640, 50, 22), "RX", SABBIA)
		# LED di stato tondo sopra il quadratino UI.
		_led(Vector2(77, 581), 7.0)
		# Segmenti segnale sopra la barra di scarico.
		if stato in ["scarico", "installo"]:
			var barra := Rect2(70, 637, 848, 18)
			draw_rect(barra.grow(3.0), Color(KAKI, 0.5), false, 1.5)
			for i in 31:
				var x := barra.position.x + float(i) * barra.size.x / 30.0
				draw_line(Vector2(x, barra.position.y), Vector2(x, barra.position.y + barra.size.y),
					Color(0.03, 0.035, 0.025, 0.85), 3.0)
		# GIOCA come tasto di trasmissione PTT: cornice, viti, targhetta TX.
		var ptt := Rect2(44, 422, 376, 108)
		draw_rect(ptt, Color(0, 0, 0, 0.35), false, 7.0)
		draw_rect(ptt, Color(KAKI, 0.75), false, 2.0)
		_vite(ptt.position + Vector2(11, 11), 0.5)
		_vite(ptt.position + Vector2(ptt.size.x - 11, 11), 2.0)
		_vite(ptt.position + Vector2(11, ptt.size.y - 11), 1.4)
		_vite(ptt.position + Vector2(ptt.size.x - 11, ptt.size.y - 11), 2.7)
		_targhetta(Rect2(322, 410, 92, 22), "PTT ▸ TX")
		_led(Vector2(74, 452), 5.5)
		# Tasto secondario come pulsante radio: cornice e LED.
		var secondario := Rect2(426, 442, 292, 68)
		draw_rect(secondario, Color(KAKI, 0.55), false, 1.5)
		_led(Vector2(448, 476), 4.5)
		# Viti vere agli angoli dei pannelli, sopra i quadratini UI.
		_viti_pannello(note)
		_viti_pannello(stato_rect)


func _mostra_demo() -> void:
	_lbl_installata.text = "Installata:  build-20261221-2330"
	_lbl_disponibile.text = "Ultima build:  build-20261222-0108"
	_aggiorna_registro("BUILD RILEVATA")
	_btn_aggiorna.visible = true
	_imposta_stato("scarico", "Scarico la nuova build...", "build-20261222-0108  -  non chiudere il launcher.")
	_barra.value = 62
	_lbl_progresso.text = "62%  -  23.4 MB di 37.8 MB  -  6.2 MB/s"
	_btn_gioca.disabled = true


func _gestisci_screenshot() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			var percorso := arg.substr(13)
			await get_tree().create_timer(1.6).timeout
			var img := get_viewport().get_texture().get_image()
			img.save_png(percorso)
			get_tree().quit()


# ------------------------------------------------------------------ sfondo vivo
# Variante A «Squadra nella nebbia» (scelta di Nicholas, 22/12/2026):
# artwork cinematografico a tutto schermo con respiro lento (Ken Burns),
# velo scuro dove vive la UI, nebbia bassa alla deriva, polvere, vignetta.
# Niente gru, niente cantiere.

func _draw() -> void:
	var dim := size
	if dim.x < 10:
		dim = Vector2(1280, 720)
	# Artwork cover-fit con zoom/pan lentissimi: la scena respira.
	var tex_dim := SFONDO.get_size()
	var scala := maxf(dim.x / tex_dim.x, dim.y / tex_dim.y)
	scala *= 1.045 + 0.012 * sin(_tempo * 0.07)
	var disegnata := tex_dim * scala
	var origine := (dim - disegnata) / 2.0
	origine.x += sin(_tempo * 0.05) * 10.0
	origine.y += cos(_tempo * 0.04) * 5.0
	draw_texture_rect(SFONDO, Rect2(origine, disegnata), false)
	# Velo fumo-oliva generale: unifica artwork e pannelli.
	draw_rect(Rect2(Vector2.ZERO, dim), Color(0.03, 0.04, 0.02, 0.20))
	# Sfumatura sinistra: titolo e pulsante GIOCA sempre leggibili.
	for i in 40:
		var t := float(i) / 39.0
		draw_rect(Rect2(dim.x * 0.62 * t, 0, dim.x * 0.62 / 39.0 + 1, dim.y),
			Color(0.025, 0.03, 0.015, 0.55 * pow(1.0 - t, 1.6)))
	# Sfumatura destra: pannello note leggibile.
	for i in 24:
		var t := float(i) / 23.0
		draw_rect(Rect2(dim.x - dim.x * 0.36 * (1.0 - t), 0, dim.x * 0.36 / 23.0 + 1, dim.y),
			Color(0.025, 0.03, 0.015, 0.42 * pow(t, 1.5)))
	# Sfumatura basso: pannello stato e barra leggibili.
	for i in 24:
		var t := float(i) / 23.0
		draw_rect(Rect2(0, dim.y - dim.y * 0.34 * (1.0 - t), dim.x, dim.y * 0.34 / 23.0 + 1),
			Color(0.025, 0.03, 0.015, 0.62 * pow(t, 1.4)))
	# Linea d'orizzonte ambra tenue sopra il pannello stato.
	draw_rect(Rect2(0, dim.y - 176, dim.x, 1), Color(0.85, 0.57, 0.15, 0.28))
	# Nebbia bassa alla deriva: bande morbide che scorrono piano.
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	for i in 26:
		var base_x := rng.randf() * (dim.x + 520.0)
		var velocita := rng.randf_range(7.0, 20.0)
		var px := fmod(base_x + _tempo * velocita, dim.x + 520.0) - 260.0
		var py := dim.y * rng.randf_range(0.52, 0.86) + sin(_tempo * 0.25 + float(i) * 1.7) * 7.0
		var raggio := rng.randf_range(90.0, 210.0)
		var alfa := rng.randf_range(0.016, 0.042)
		for anello in 4:
			var f := 1.0 - float(anello) * 0.22
			draw_circle(Vector2(px, py), raggio * f, Color(0.74, 0.73, 0.62, alfa))
	# Polvere / cenere alla deriva nel cono delle lampade.
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 1234
	for i in 90:
		var px: float = fmod(rng2.randf() * dim.x + _tempo * rng2.randf_range(6, 20), dim.x)
		var py: float = rng2.randf() * dim.y * 0.85 + sin(_tempo + float(i)) * 6.0
		draw_circle(Vector2(px, py), rng2.randf_range(1.0, 2.4), Color(0.92, 0.88, 0.74, 0.15))
	# Vignetta cinematografica.
	for i in 14:
		var a := 0.03 * float(14 - i)
		draw_rect(Rect2(0, i * 6, dim.x, 6), Color(0, 0, 0, a))
		draw_rect(Rect2(0, dim.y - (i + 1) * 6, dim.x, 6), Color(0, 0, 0, a))
	for i in 10:
		var a := 0.022 * float(10 - i)
		draw_rect(Rect2(i * 7, 0, 7, dim.y), Color(0, 0, 0, a))
		draw_rect(Rect2(dim.x - (i + 1) * 7, 0, 7, dim.y), Color(0, 0, 0, a))

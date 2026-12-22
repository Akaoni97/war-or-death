extends Control
## WAR OR DEATH - Launcher premium autoaggiornante.
## Controlla GitHub Releases, scarica l'ultima build se e' cambiata,
## poi lancia il gioco. Offline: se il gioco c'e' gia', si gioca lo stesso.

const Agg := preload("res://scripts/aggiornamento.gd")
const URL_RELEASE := "https://api.github.com/repos/Akaoni97/war-or-death/releases/latest"

const BLU_NOTTE := Color(0.016, 0.031, 0.055)
const BLU_PANNELLO := Color(0.035, 0.075, 0.13, 0.88)
const ARANCIO := Color(0.96, 0.51, 0.12)
const ARANCIO_CHIARO := Color(1.0, 0.65, 0.25)
const TESTO := Color(0.92, 0.95, 1.0)
const TESTO_FIOCO := Color(0.62, 0.72, 0.86)
const VERDE := Color(0.35, 0.9, 0.55)
const ROSSO := Color(1.0, 0.45, 0.4)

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
var _note: RichTextLabel
var _btn_gioca: Button
var _btn_aggiorna: Button
var _barra: ProgressBar
var _lbl_progresso: Label
var _punto_stato: ColorRect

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
	_note.text = String(release.get("note", ""))
	if _note.text.strip_edges() == "":
		_note.text = "Nessuna nota per questa build."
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
			_punto_stato.color = ARANCIO_CHIARO
		"offline":
			_punto_stato.color = Color(0.95, 0.8, 0.3)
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


func _etichetta(testo: String, dimensione: int, colore := TESTO) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_size_override("font_size", dimensione)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _pannello(pos: Vector2, dim: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.size = dim
	p.add_theme_stylebox_override("panel", _stile(BLU_PANNELLO, Color(0.35, 0.55, 0.85, 0.35), 16))
	add_child(p)
	return p


func _pulsante(testo: String, pos: Vector2, dim: Vector2, primario: bool) -> Button:
	var b := Button.new()
	b.text = testo
	b.position = pos
	b.size = dim
	b.add_theme_font_size_override("font_size", 34 if primario else 19)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	if primario:
		b.add_theme_stylebox_override("normal", _stile(Color(0.85, 0.42, 0.08), ARANCIO_CHIARO, 14, 2))
		b.add_theme_stylebox_override("hover", _stile(Color(0.98, 0.52, 0.12), Color(1, 0.8, 0.45), 14, 2))
		b.add_theme_stylebox_override("pressed", _stile(Color(0.7, 0.34, 0.06), ARANCIO, 14, 2))
		b.add_theme_stylebox_override("disabled", _stile(Color(0.3, 0.22, 0.16, 0.8), Color(0.5, 0.4, 0.3, 0.5), 14, 1))
	else:
		b.add_theme_stylebox_override("normal", _stile(Color(0.06, 0.13, 0.24, 0.92), Color(0.4, 0.62, 0.95, 0.6), 12, 1))
		b.add_theme_stylebox_override("hover", _stile(Color(0.1, 0.2, 0.36, 0.95), ARANCIO_CHIARO, 12, 1))
		b.add_theme_stylebox_override("pressed", _stile(Color(0.04, 0.09, 0.18, 0.95), ARANCIO, 12, 1))
		b.add_theme_stylebox_override("disabled", _stile(Color(0.05, 0.08, 0.13, 0.7), Color(0.3, 0.4, 0.55, 0.4), 12, 1))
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
	var sopratitolo := _etichetta("TACTICAL  SQUAD  WARFARE", 17, ARANCIO_CHIARO)
	sopratitolo.position = Vector2(52, 44)
	add_child(sopratitolo)
	var titolo := _etichetta("WAR OR DEATH", 84)
	titolo.position = Vector2(46, 66)
	titolo.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1))
	titolo.add_theme_constant_override("outline_size", 10)
	add_child(titolo)
	var linea := ColorRect.new()
	linea.color = ARANCIO
	linea.position = Vector2(52, 168)
	linea.size = Vector2(300, 4)
	add_child(linea)
	var firma := _etichetta("Un gioco di Nicholas & Luca", 18, TESTO_FIOCO)
	firma.position = Vector2(52, 182)
	add_child(firma)

	# Pannello note versione (destra)
	var pannello_note := _pannello(Vector2(852, 44), Vector2(376, 400))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pannello_note.add_child(vb)
	vb.add_child(_etichetta("NOTE DELLA BUILD", 16, ARANCIO_CHIARO))
	_lbl_installata = _etichetta("Installata:  %s" % String(_versione_locale.get("tag", "nessuna")), 17)
	vb.add_child(_lbl_installata)
	_lbl_disponibile = _etichetta("Ultima build:  controllo...", 17, TESTO_FIOCO)
	vb.add_child(_lbl_disponibile)
	var sep := ColorRect.new()
	sep.color = Color(0.35, 0.55, 0.85, 0.4)
	sep.custom_minimum_size = Vector2(330, 2)
	vb.add_child(sep)
	_note = RichTextLabel.new()
	_note.bbcode_enabled = false
	_note.fit_content = false
	_note.scroll_active = true
	_note.custom_minimum_size = Vector2(330, 250)
	_note.add_theme_font_size_override("normal_font_size", 16)
	_note.add_theme_color_override("default_color", TESTO)
	_note.add_theme_stylebox_override("normal", _stile(Color(0, 0, 0, 0), Color.TRANSPARENT, 0))
	_note.text = "Controllo in corso..."
	vb.add_child(_note)

	# Pannello stato (basso, largo)
	var pannello_stato := _pannello(Vector2(48, 548), Vector2(1184, 128))
	var vs := VBoxContainer.new()
	vs.add_theme_constant_override("separation", 6)
	pannello_stato.add_child(vs)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	vs.add_child(riga)
	_punto_stato = ColorRect.new()
	_punto_stato.color = ARANCIO_CHIARO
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
	_barra.custom_minimum_size = Vector2(1140, 16)
	_barra.add_theme_stylebox_override("background", _stile(Color(0.03, 0.07, 0.13), Color(0.35, 0.55, 0.85, 0.4), 8))
	_barra.add_theme_stylebox_override("fill", _stile(ARANCIO, ARANCIO_CHIARO, 8))
	vs.add_child(_barra)
	_lbl_progresso = _etichetta("", 16, ARANCIO_CHIARO)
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


func _mostra_demo() -> void:
	_lbl_installata.text = "Installata:  build-20261221-2330"
	_lbl_disponibile.text = "Ultima build:  build-20261222-0108"
	_note.text = "Menù principale degno di Steam con la canzone di Nicholas, operatori riconoscibili per ruolo e base di Luca: magazzino notturno, uffici, nebbia di guerra.\n\nIl launcher scarica e installa da solo ogni nuova build: niente più zip a mano."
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

func _draw() -> void:
	var dim := size
	if dim.x < 10:
		dim = Vector2(1280, 720)
	# Cielo notturno a bande (gradiente freddo).
	for i in 48:
		var t := float(i) / 47.0
		var c := BLU_NOTTE.lerp(Color(0.05, 0.11, 0.2), t)
		if t > 0.72:
			c = c.lerp(Color(0.16, 0.11, 0.08), (t - 0.72) / 0.28 * 0.55)
		draw_rect(Rect2(0, dim.y * t, dim.x, dim.y / 47.0 + 1), c)
	# Luna / alone freddo.
	draw_circle(Vector2(dim.x * 0.635, 72), 58, Color(0.55, 0.72, 0.95, 0.05))
	draw_circle(Vector2(dim.x * 0.635, 72), 30, Color(0.75, 0.85, 1.0, 0.10))
	draw_circle(Vector2(dim.x * 0.635, 72), 18, Color(0.88, 0.93, 1.0, 0.85))
	# Sagome magazzino/container (deterministiche).
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	var base_y := dim.y - 190.0
	var x := -30.0
	while x < dim.x + 40:
		var w := rng.randf_range(90, 210)
		var h := rng.randf_range(90, 260)
		var scuro := Color(0.025, 0.05, 0.09, 0.96)
		draw_rect(Rect2(x, base_y - h, w, h + 190), scuro)
		draw_rect(Rect2(x, base_y - h, w, 3), Color(0.4, 0.6, 0.9, 0.25))
		# Finestre accese arancioni.
		for fx in range(int(x) + 14, int(x + w) - 14, 26):
			for fy in range(int(base_y - h) + 18, int(base_y) - 10, 34):
				if rng.randf() < 0.34:
					var tremolio := 0.75 + 0.25 * sin(_tempo * 2.0 + float(fx * 7 + fy))
					draw_rect(Rect2(fx, fy, 11, 15), Color(1.0, 0.62, 0.22, 0.75 * tremolio))
		x += w + rng.randf_range(6, 34)
	# Gru da cantiere in silhouette.
	var gx := dim.x * 0.40
	draw_rect(Rect2(gx, base_y - 235, 8, 235), Color(0.02, 0.04, 0.07, 0.95))
	draw_rect(Rect2(gx - 40, base_y - 243, 300, 7), Color(0.02, 0.04, 0.07, 0.95))
	draw_line(Vector2(gx + 4, base_y - 278), Vector2(gx + 250, base_y - 243), Color(0.02, 0.04, 0.07, 0.9), 3)
	draw_line(Vector2(gx + 4, base_y - 278), Vector2(gx - 36, base_y - 243), Color(0.02, 0.04, 0.07, 0.9), 3)
	draw_rect(Rect2(gx, base_y - 282, 8, 42), Color(0.02, 0.04, 0.07, 0.95))
	draw_line(Vector2(gx + 225, base_y - 243), Vector2(gx + 225, base_y - 262), Color(0.5, 0.65, 0.9, 0.35), 2)
	draw_rect(Rect2(gx + 192, base_y - 262, 66, 30), Color(0.05, 0.09, 0.15, 0.97))
	draw_rect(Rect2(gx + 192, base_y - 262, 66, 3), Color(0.96, 0.51, 0.12, 0.65))
	var lampeggio := 0.5 + 0.5 * sin(_tempo * 2.4)
	draw_circle(Vector2(gx + 4, base_y - 286), 5, Color(1, 0.3, 0.25, 0.35 + 0.65 * lampeggio))
	# Container impilati in primo piano.
	var colori_container := [Color(0.10, 0.16, 0.26), Color(0.16, 0.10, 0.07), Color(0.07, 0.13, 0.20)]
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = 55
	var cx := -20.0
	while cx < dim.x:
		var cw := rng3.randf_range(120, 190)
		var livelli := rng3.randi_range(1, 3)
		for lv in livelli:
			var cy := base_y + 58 - 34.0 * float(lv + 1)
			var cc: Color = colori_container[rng3.randi_range(0, 2)]
			draw_rect(Rect2(cx, cy, cw, 32), Color(cc, 0.97))
			draw_rect(Rect2(cx, cy, cw, 2), Color(0.55, 0.7, 0.95, 0.28))
			for nervo in range(int(cx) + 10, int(cx + cw) - 6, 16):
				draw_rect(Rect2(nervo, cy + 4, 3, 24), Color(0, 0, 0, 0.28))
		cx += cw + rng3.randf_range(14, 60)
	# Lampioni con cono di luce.
	for lx in [0.16, 0.46, 0.68, 0.93]:
		var px: float = dim.x * float(lx)
		var py := base_y - 150.0
		var flicker := 0.9 + 0.1 * sin(_tempo * 13.0 + lx * 40.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(px, py), Vector2(px - 95, base_y + 60), Vector2(px + 95, base_y + 60)]),
			Color(1.0, 0.6, 0.2, 0.07 * flicker))
		draw_circle(Vector2(px, py), 26, Color(1.0, 0.62, 0.22, 0.14 * flicker))
		draw_circle(Vector2(px, py), 7, Color(1.0, 0.78, 0.42, 0.95))
		draw_rect(Rect2(px - 2, py, 4, 150), Color(0.02, 0.04, 0.07))
	# Terreno / piazzale.
	draw_rect(Rect2(0, base_y + 58, dim.x, dim.y - base_y), Color(0.02, 0.035, 0.06, 0.98))
	draw_rect(Rect2(0, base_y + 58, dim.x, 2), Color(0.96, 0.51, 0.12, 0.5))
	# Polvere alla deriva.
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 1234
	for i in 90:
		var px: float = fmod(rng2.randf() * dim.x + _tempo * rng2.randf_range(6, 20), dim.x)
		var py: float = rng2.randf() * dim.y * 0.85 + sin(_tempo + float(i)) * 6.0
		draw_circle(Vector2(px, py), rng2.randf_range(1.0, 2.4), Color(0.8, 0.88, 1.0, 0.16))
	# Vignetta.
	for i in 14:
		var a := 0.028 * float(14 - i)
		draw_rect(Rect2(0, i * 6, dim.x, 6), Color(0, 0, 0, a))
		draw_rect(Rect2(0, dim.y - (i + 1) * 6, dim.x, 6), Color(0, 0, 0, a))

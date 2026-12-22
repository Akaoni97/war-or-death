extends Control
## WAR OR DEATH - Launcher premium autoaggiornante.
## Controlla GitHub Releases, scarica l'ultima build se e' cambiata,
## poi lancia il gioco. Offline: se il gioco c'e' gia', si gioca lo stesso.

const Agg := preload("res://scripts/aggiornamento.gd")
## Immagine interattiva approvata da Nicholas (22/12/2026 15:31, montaggio
## 16:51): immagine INTERA a tutto schermo, niente ritagli; zone cliccabili
## invisibili esattamente su GIOCA e AGGIORNA ORA disegnati, testi veri nel
## pannello note, barra vera sopra i numeri finti disegnati.
const SFONDO: Texture2D = preload("res://assets/launcher-interattivo.jpg")
# Coordinate zone nell'immagine (design 1280x720, immagine 2048x1152):
const ZONA_GIOCA := Rect2(37, 511, 465, 161)
const ZONA_AGGIORNA := Rect2(865, 41, 374, 87)
const PANNELLO_NOTE := Rect2(785, 150, 457, 425)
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
var _lbl_note: Label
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
			_lbl_progresso.text = "%d%% · %s/%s · %s/s" % [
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
	_lbl_note.text = String(release.get("note", "Nessuna nota per questa build."))
	_aggiorna_registro("BUILD RILEVATA")
	var tag_locale := String(_versione_locale.get("tag", ""))
	if Agg.e_piu_nuova(String(release["tag"]), tag_locale):
		if Agg.gioco_presente(_cartella_gioco):
			_imposta_stato("disponibile", "Nuova build disponibile!",
				"Premi AGGIORNA ORA, oppure gioca subito con la build attuale.")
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
	_btn_aggiorna.tooltip_text = "Scarica la nuova build" if stato == "disponibile" else "Controlla se c'e' una build nuova"
	# Barra sempre visibile: copre i numeri finti disegnati nell'immagine.
	_barra.visible = true
	_lbl_progresso.visible = true
	match stato:
		"aggiornato":
			_barra.value = 100
			_lbl_progresso.text = "PRONTO"
		"disponibile":
			_barra.value = 0
			_lbl_progresso.text = "AGGIORNAMENTO"
		"controllo":
			_barra.value = 0
			_lbl_progresso.text = "CONTROLLO..."
		"offline":
			_barra.value = 100
			_lbl_progresso.text = "OFFLINE"
		"errore":
			_barra.value = 0
			_lbl_progresso.text = "ERRORE"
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
# Immagine interattiva: l'arte approvata copre tutto lo schermo; sopra
# vivono solo testi veri nel pannello note disegnato, barra vera sulla
# placca progresso disegnata e zone cliccabili invisibili sui pulsanti
# disegnati. Hover = luce calda sulla placca, disabilitato = placca spenta.

func _stile(bg: Color, bordo: Color, raggio: int, spessore := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(raggio)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 3)
	return s


func _aggiorna_registro(evento: String) -> void:
	if _registro:
		_registro.text = "> CANALE APERTO  ·  %s  ·  IN ATTESA ORDINI" % evento


func _etichetta(testo: String, pos: Vector2, dim: Vector2, dimensione: int,
		colore := TESTO, stencil := false) -> Label:
	var l := Label.new()
	l.text = testo
	l.position = pos
	l.size = dim
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", FONT_STENCIL if stencil else FONT_TECNICO)
	l.add_theme_font_size_override("font_size", dimensione)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	add_child(l)
	return l


func _zona(rect: Rect2, tooltip: String) -> Button:
	# Zona cliccabile invisibile esattamente sulla placca disegnata.
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = tooltip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_ALL
	var vuoto := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", vuoto)
	b.add_theme_stylebox_override("hover",
		_stile(Color(1.0, 0.62, 0.16, 0.16), Color(1.0, 0.72, 0.30, 0.85), 10, 2))
	b.add_theme_stylebox_override("pressed",
		_stile(Color(1.0, 0.62, 0.16, 0.30), Color(1.0, 0.78, 0.38, 0.95), 10, 2))
	b.add_theme_stylebox_override("focus",
		_stile(Color(1.0, 0.62, 0.16, 0.10), Color(1.0, 0.72, 0.30, 0.55), 10, 2))
	b.add_theme_stylebox_override("disabled",
		_stile(Color(0.02, 0.02, 0.02, 0.48), Color(0, 0, 0, 0), 10, 0))
	add_child(b)
	return b


func _costruisci_ui() -> void:
	# Arte approvata intera, tutto schermo, nessun ritaglio.
	var arte := TextureRect.new()
	arte.texture = SFONDO
	arte.set_anchors_preset(Control.PRESET_FULL_RECT)
	arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arte.stretch_mode = TextureRect.STRETCH_SCALE
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arte)

	# Testi veri dentro il pannello note disegnato (destra).
	var x := PANNELLO_NOTE.position.x + 34.0
	var larghezza := PANNELLO_NOTE.size.x - 68.0
	_etichetta("NOTE DELLA BUILD", Vector2(x, 176), Vector2(larghezza, 30), 21, OTTONE, true)
	_lbl_installata = _etichetta(
		"Installata:  %s" % String(_versione_locale.get("tag", "nessuna")),
		Vector2(x, 214), Vector2(larghezza, 26), 17)
	_lbl_disponibile = _etichetta("Ultima build:  controllo...",
		Vector2(x, 242), Vector2(larghezza, 26), 17, SABBIA)
	_punto_stato = ColorRect.new()
	_punto_stato.color = OTTONE
	_punto_stato.position = Vector2(x, 288)
	_punto_stato.size = Vector2(13, 13)
	_punto_stato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_punto_stato)
	_lbl_stato = _etichetta("Avvio...", Vector2(x + 24, 278), Vector2(larghezza - 24, 58), 21)
	_lbl_dettaglio = _etichetta("", Vector2(x, 338), Vector2(larghezza, 52), 16, TESTO_FIOCO)
	_lbl_note = _etichetta("Le note della build compaiono qui dopo il controllo.",
		Vector2(x, 396), Vector2(larghezza, 118), 15, Color(0.88, 0.87, 0.78))
	_registro = _etichetta("> CANALE APERTO  ·  IN ATTESA ORDINI",
		Vector2(x, 528), Vector2(larghezza, 24), 13, Color(0.62, 0.85, 0.42))

	# Placca progresso vera sopra barra e numeri finti disegnati.
	var placca := Panel.new()
	placca.position = Vector2(688, 610)
	placca.size = Vector2(558, 56)
	placca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placca.add_theme_stylebox_override("panel",
		_stile(Color(0.055, 0.055, 0.045, 0.97), Color(0.85, 0.57, 0.15, 0.45), 8, 1))
	add_child(placca)
	_barra = ProgressBar.new()
	_barra.min_value = 0
	_barra.max_value = 100
	_barra.value = 0
	_barra.show_percentage = false
	_barra.position = Vector2(706, 630)
	_barra.size = Vector2(296, 16)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_theme_stylebox_override("background",
		_stile(NERO_FUMO, Color(0.62, 0.58, 0.42, 0.5), 4))
	_barra.add_theme_stylebox_override("fill",
		_stile(Color(0.92, 0.60, 0.16), OTTONE, 4))
	add_child(_barra)
	_lbl_progresso = _etichetta("CONTROLLO...", Vector2(1012, 627), Vector2(228, 28), 13, OTTONE)
	_lbl_progresso.autowrap_mode = TextServer.AUTOWRAP_OFF

	# Zone cliccabili sui pulsanti disegnati.
	_btn_gioca = _zona(ZONA_GIOCA, "Avvia WAR OR DEATH")
	_btn_gioca.pressed.connect(_gioca)
	_btn_aggiorna = _zona(ZONA_AGGIORNA, "Controlla se c'e' una build nuova")
	_btn_aggiorna.pressed.connect(func() -> void:
		if _stato == "disponibile":
			_scarica()
		elif _stato not in ["scarico", "installo", "controllo"]:
			_controlla_aggiornamenti())


func _mostra_demo() -> void:
	_lbl_installata.text = "Installata:  build-20261222-1256"
	_lbl_disponibile.text = "Ultima build:  build-20261222-1404"
	_lbl_note.text = "Audio di gioco completo: spari reali differenziati per operatore, impatti, passi, radio, medico con dardi e rianimazione, casse e carte, ambiente magazzino notturno."
	_aggiorna_registro("BUILD RILEVATA")
	if "--demo-pronto" in OS.get_cmdline_user_args():
		_imposta_stato("aggiornato", "Sei aggiornato. Buona caccia, operatore.",
			"Build build-20261222-1404 pronta. Premi GIOCA.")
		_btn_gioca.disabled = false
	else:
		_imposta_stato("scarico", "Scarico la nuova build...",
			"build-20261222-1404  -  non chiudere il launcher.")
		_barra.value = 62
		_lbl_progresso.text = "62% · 31.0/50.0 MB · 6.2 MB/s"
		_btn_gioca.disabled = true


func _gestisci_screenshot() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			var percorso := arg.substr(13)
			await get_tree().create_timer(1.6).timeout
			var img := get_viewport().get_texture().get_image()
			img.save_png(percorso)
			get_tree().quit()


func _draw() -> void:
	# Solo cenere leggera sopra l'arte: niente veli, le zone restano esatte.
	var dim := size
	if dim.x < 10:
		dim = Vector2(1280, 720)
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	for i in 46:
		var px: float = fmod(rng.randf() * dim.x + _tempo * rng.randf_range(5, 16), dim.x)
		var py: float = rng.randf() * dim.y * 0.8 + sin(_tempo + float(i)) * 6.0
		draw_circle(Vector2(px, py), rng.randf_range(1.0, 2.2), Color(1.0, 0.72, 0.36, 0.16))

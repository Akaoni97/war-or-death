extends Control
## WAR OR DEATH - Launcher premium autoaggiornante.
## Concept A scelto da Nicholas (26/12/2026): radio da campo gigante,
## dettagli esplosi disegnati in codice (viti, griglia, manopole, LED,
## cavo a spirale, display frequenza). Funzioni vere: GIOCA, AGGIORNA ORA,
## NOVITA, versioni, progresso. Aggiornamenti delta: scarica solo i
## componenti cambiati (hash in versione.json), fallback zip completo.

const Agg := preload("res://scripts/aggiornamento.gd")
const SCENA: Texture2D = preload("res://assets/sfondo-a.jpg")
const FONT_STENCIL: Font = preload("res://assets/font/BlackOpsOne-Regular.ttf")
const FONT_TECNICO: Font = preload("res://assets/font/ShareTechMono-Regular.ttf")
const URL_RELEASE := "https://api.github.com/repos/Akaoni97/war-or-death/releases/latest"

const OLIVA := Color(0.16, 0.17, 0.11)
const OLIVA_SCURO := Color(0.09, 0.10, 0.06)
const GUNMETAL := Color(0.13, 0.14, 0.12)
const NERO_FUMO := Color(0.045, 0.05, 0.04)
const KAKI := Color(0.62, 0.58, 0.42)
const SABBIA := Color(0.84, 0.77, 0.59)
const AMBRA := Color(0.92, 0.60, 0.16)
const OTTONE := Color(0.96, 0.73, 0.31)
const TESTO := Color(0.94, 0.93, 0.86)
const TESTO_FIOCO := Color(0.69, 0.69, 0.58)
const VERDE := Color(0.58, 0.78, 0.34)
const ROSSO := Color(0.87, 0.27, 0.19)

const ZONA_GIOCA := Rect2(120, 402, 560, 92)
const ZONA_AGGIORNA := Rect2(120, 510, 302, 52)
const PANNELLO_NOVITA := Rect2(720, 402, 440, 252)
const PANNELLO_BASSO := Rect2(120, 578, 560, 82)

var _cartella_base := ""
var _cartella_gioco := ""
var _versione_locale: Dictionary = {}
var _release: Dictionary = {}
var _manifest: Array = []
var _piano: Dictionary = {}
var _stato := "avvio"
var _tempo := 0.0
var _demo := false

var _lbl_stato: Label
var _lbl_dettaglio: Label
var _lbl_installata: Label
var _lbl_disponibile: Label
var _lbl_note: Label
var _lbl_freq: Label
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
var _coda: Array = []
var _coda_indice := 0
var _byte_fatti := 0
var _byte_totali := 0
var _fallback_usato := false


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
		_punto_stato.modulate.a = 0.75 + 0.25 * sin(_tempo * 3.0)
	if _stato == "scarico" and _http_download:
		var scaricati := _byte_fatti + _http_download.get_downloaded_bytes()
		var totale := _byte_totali
		if totale <= 0:
			totale = int(_release.get("zip_size", 0))
			scaricati = _http_download.get_downloaded_bytes()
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
	if _stato == "manifest":
		_manifest = []
		_piano = {}
		if risultato == HTTPRequest.RESULT_SUCCESS and codice == 200:
			_manifest = Agg.analizza_manifest(corpo.get_string_from_utf8())
			if not _manifest.is_empty():
				_piano = Agg.piano_delta(_manifest, _cartella_gioco)
		_mostra_disponibile()
		return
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
	_lbl_disponibile.text = "ULTIMA BUILD\n%s" % release["tag"]
	_lbl_note.text = String(release.get("note", "Nessuna nota per questa build."))
	var tag_locale := String(_versione_locale.get("tag", ""))
	if Agg.e_piu_nuova(String(release["tag"]), tag_locale):
		var versione_url := String(release.get("versione_url", ""))
		if versione_url != "":
			_stato = "manifest"
			if _http_check.request(versione_url, ["User-Agent: WarOrDeath-Launcher"]) == OK:
				return
		_mostra_disponibile()
	else:
		_imposta_stato("aggiornato", "Sei aggiornato. Buona caccia, operatore.",
			"Build %s pronta." % String(release["tag"]))


func _mostra_disponibile() -> void:
	if not Agg.gioco_presente(_cartella_gioco):
		_scarica()
		return
	var dettaglio := "Premi AGGIORNA ORA, oppure gioca subito con la build attuale."
	if not _piano.is_empty():
		var byte := int(_piano.get("byte", 0))
		var totali := int(_piano.get("byte_totali", 0))
		if byte < totali:
			dettaglio = "Aggiornamento leggero: scarico solo %s invece di %s." % [
				Agg.formatta_mb(byte), Agg.formatta_mb(totali)]
	_imposta_stato("disponibile", "Nuova build disponibile!", dettaglio)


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
	_fallback_usato = false
	DirAccess.make_dir_recursive_absolute(_cartella_gioco)
	var da_scaricare: Array = _piano.get("da_scaricare", [])
	var asset_url: Dictionary = _release.get("asset_url", {})
	var delta_possibile := not da_scaricare.is_empty()
	for c in da_scaricare:
		var via_asset := String(asset_url.get(String(c["nome"]), "")) != ""
		var via_range := int(c.get("zip_offset", -1)) >= 0 and int(c.get("zip_dimensione", 0)) > 0
		if not via_asset and not via_range:
			delta_possibile = false
	if delta_possibile:
		_coda = da_scaricare.duplicate()
		_coda_indice = 0
		_byte_fatti = 0
		_byte_totali = int(_piano.get("byte", 0))
		var staging := _cartella_gioco.path_join(".staging-delta")
		Agg._rimuovi_ricorsivo(staging)
		DirAccess.make_dir_recursive_absolute(staging)
		_prepara_scarico("Scarico solo le parti cambiate...")
		_scarica_prossimo()
	else:
		_scarica_zip_completo()


func _prepara_scarico(titolo: String) -> void:
	_scaricati_prec = 0
	_tempo_prec = _tempo
	_velocita = 0.0
	_barra.value = 0
	_imposta_stato("scarico", titolo,
		"%s  -  non chiudere il launcher." % String(_release.get("tag", "")))


func _scarica_prossimo() -> void:
	var c: Dictionary = _coda[_coda_indice]
	var staging := _cartella_gioco.path_join(".staging-delta")
	_http_download.download_file = staging.path_join(String(c["nome"]) + ".parte")
	var asset_url: Dictionary = _release.get("asset_url", {})
	var url := String(asset_url.get(String(c["nome"]), ""))
	var intestazioni := ["User-Agent: WarOrDeath-Launcher"]
	if url == "":
		# Niente asset separato: si scarica solo l'intervallo dentro lo zip.
		url = String(_release["zip_url"])
		var inizio := int(c["zip_offset"])
		var fine := inizio + int(c["zip_dimensione"]) - 1
		intestazioni.append("Range: bytes=%d-%d" % [inizio, fine])
	if _http_download.request(url, intestazioni) != OK:
		_delta_fallito("Download non partito.")


func _scarica_zip_completo() -> void:
	_coda = []
	_byte_fatti = 0
	_byte_totali = 0
	_http_download.download_file = _cartella_gioco.path_join(".download.zip")
	_prepara_scarico("Scarico la nuova build...")
	if _http_download.request(String(_release["zip_url"]),
			["User-Agent: WarOrDeath-Launcher"]) != OK:
		_offline("Download non partito. Riprova tra un attimo.")


func _delta_fallito(motivo: String) -> void:
	Agg._rimuovi_ricorsivo(_cartella_gioco.path_join(".staging-delta"))
	if _fallback_usato:
		_offline(motivo + " La build precedente e' intatta.")
		return
	_fallback_usato = true
	_lbl_dettaglio.text = motivo + " Passo al download completo."
	_scarica_zip_completo()


func _on_download_finito(risultato: int, codice: int, _h: PackedStringArray, _c: PackedByteArray) -> void:
	if not _coda.is_empty():
		_on_componente_finito(risultato, codice)
		return
	var zip := _cartella_gioco.path_join(".download.zip")
	if risultato != HTTPRequest.RESULT_SUCCESS or codice != 200:
		DirAccess.remove_absolute(zip)
		_offline("Download interrotto (codice %d). La build precedente e' intatta." % codice)
		return
	_imposta_stato("installo", "Installo la nuova build...", "Un attimo, quasi fatto.")
	_barra.value = 100
	_lbl_progresso.text = "Installazione..."
	await get_tree().process_frame
	var esito: Dictionary = Agg.installa_zip(zip, _cartella_gioco, _versione_nuova())
	DirAccess.remove_absolute(zip)
	_installazione_finita(esito)


func _on_componente_finito(risultato: int, codice: int) -> void:
	var c: Dictionary = _coda[_coda_indice]
	var staging := _cartella_gioco.path_join(".staging-delta")
	var percorso := staging.path_join(String(c["nome"]))
	var parte := percorso + ".parte"
	if risultato != HTTPRequest.RESULT_SUCCESS or codice not in [200, 206]:
		_delta_fallito("Download interrotto (codice %d)." % codice)
		return
	# Se il server ignora Range e manda tutto lo zip, lo usiamo come zip completo.
	var asset_url: Dictionary = _release.get("asset_url", {})
	if codice == 200 and String(asset_url.get(String(c["nome"]), "")) == "" \
			and int(c.get("zip_offset", -1)) >= 0:
		Agg._rimuovi_ricorsivo(staging)
		_coda = []
		_imposta_stato("installo", "Installo la nuova build...", "Un attimo, quasi fatto.")
		await get_tree().process_frame
		var esito_zip: Dictionary = Agg.installa_zip(parte, _cartella_gioco, _versione_nuova())
		DirAccess.remove_absolute(parte)
		_installazione_finita(esito_zip)
		return
	# Intervallo zip: decomprimi (deflate) o copia (stored), poi verifica hash.
	var grezzi := FileAccess.get_file_as_bytes(parte)
	var dati := grezzi
	if int(c.get("zip_metodo", 8)) == 8 and codice == 206:
		dati = grezzi.decompress(int(c["dimensione"]), FileAccess.COMPRESSION_DEFLATE)
	var f := FileAccess.open(percorso, FileAccess.WRITE)
	if f == null:
		_delta_fallito("Non riesco a scrivere il pezzo scaricato.")
		return
	f.store_buffer(dati)
	f.close()
	DirAccess.remove_absolute(parte)
	if Agg.sha256_file(percorso) != String(c["sha256"]):
		_delta_fallito("Un pezzo scaricato non torna col controllo.")
		return
	var scarico := int(c.get("zip_dimensione", 0))
	_byte_fatti += scarico if scarico > 0 else int(c["dimensione"])
	_coda_indice += 1
	if _coda_indice < _coda.size():
		_scarica_prossimo()
		return
	_imposta_stato("installo", "Installo le parti nuove...", "Un attimo, quasi fatto.")
	_barra.value = 100
	_lbl_progresso.text = "Installazione..."
	await get_tree().process_frame
	var nomi: Array = []
	for comp in _coda:
		nomi.append(String(comp["nome"]))
	_coda = []
	var esito: Dictionary = Agg.installa_componenti(
		staging, _cartella_gioco, nomi, _versione_nuova())
	Agg._rimuovi_ricorsivo(staging)
	if esito.get("ok", false):
		_installazione_finita(esito)
	else:
		_delta_fallito(String(esito.get("errore", "Installazione fallita.")))


func _versione_nuova() -> Dictionary:
	var versione := {
		"tag": String(_release.get("tag", "")),
		"nome": String(_release.get("nome", "")),
		"data": String(_release.get("data", "")),
		"note": String(_release.get("note", "")),
	}
	if not _manifest.is_empty():
		versione["componenti"] = _manifest
	return versione


func _installazione_finita(esito: Dictionary) -> void:
	if esito.get("ok", false):
		_versione_locale = _versione_nuova()
		_lbl_installata.text = "INSTALLATA\n%s" % _versione_locale["tag"]
		_imposta_stato("aggiornato", "Aggiornato! Buona caccia, operatore.",
			"Build %s pronta. Premi GIOCA." % String(_versione_locale["tag"]))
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
	_lbl_freq.text = {
		"aggiornato": "142.7", "disponibile": "143.1", "scarico": "143.1",
		"installo": "143.1", "controllo": "142.7", "offline": "---.-",
	}.get(stato, "142.7")
	var presente := Agg.gioco_presente(_cartella_gioco)
	_btn_gioca.disabled = not presente or stato in ["scarico", "installo"]
	_btn_aggiorna.disabled = stato in ["scarico", "installo", "controllo", "manifest"]
	_btn_aggiorna.tooltip_text = "Scarica solo le parti cambiate" if stato == "disponibile" else "Controlla se c'e' una build nuova"
	match stato:
		"aggiornato":
			_barra.value = 100
			_lbl_progresso.text = "PRONTO"
		"disponibile":
			_barra.value = 0
			_lbl_progresso.text = "AGGIORNAMENTO"
		"controllo", "manifest":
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
		"disponibile", "scarico", "installo", "controllo", "manifest":
			_punto_stato.color = OTTONE
		"offline":
			_punto_stato.color = SABBIA
		_:
			_punto_stato.color = ROSSO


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
	_etichetta("WAR OR DEATH", Vector2(330, 64), Vector2(420, 56), 42, TESTO, true)
	_etichetta("TACTICAL GAME · INDIE TATTICO // PC", Vector2(332, 140), Vector2(360, 22), 13, KAKI)
	_etichetta("FREQ", Vector2(778, 66), Vector2(60, 20), 13, OTTONE)
	_lbl_freq = _etichetta("142.7", Vector2(778, 84), Vector2(150, 48), 40, AMBRA)
	_etichetta("MHz  CH-07\nSEGNALE", Vector2(936, 72), Vector2(120, 52), 15, OTTONE)
	_etichetta("ALTOPARLANTE\nMODELLO FR-87", Vector2(118, 348), Vector2(180, 44), 13, KAKI)
	_etichetta("SETTORE 07 — SQUADRA ALFA", Vector2(346, 348), Vector2(320, 22), 13, SABBIA)
	_etichetta("GIOCA", ZONA_GIOCA.position + Vector2(90, 12), Vector2(420, 72), 52, TESTO, true)
	_etichetta("⬇ AGGIORNA ORA", ZONA_AGGIORNA.position + Vector2(22, 11), Vector2(270, 34), 24, OTTONE, true)

	var nx := PANNELLO_NOVITA.position.x + 24.0
	var nw := PANNELLO_NOVITA.size.x - 48.0
	_etichetta("NOVITA", Vector2(nx, 410), Vector2(nw, 42), 26, TESTO, true)
	_punto_stato = ColorRect.new()
	_punto_stato.color = OTTONE
	_punto_stato.position = Vector2(nx, 460)
	_punto_stato.size = Vector2(13, 13)
	_punto_stato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_punto_stato)
	_lbl_stato = _etichetta("Avvio...", Vector2(nx + 24, 450), Vector2(nw - 24, 58), 20)
	_lbl_dettaglio = _etichetta("", Vector2(nx, 508), Vector2(nw, 50), 15, TESTO_FIOCO)
	_lbl_note = _etichetta("Le note della build compaiono qui dopo il controllo.",
		Vector2(nx, 556), Vector2(nw, 66), 14, Color(0.88, 0.87, 0.78))

	_lbl_installata = _etichetta("INSTALLATA\n%s" % String(_versione_locale.get("tag", "nessuna")),
		Vector2(140, 588), Vector2(170, 44), 14, TESTO)
	_lbl_disponibile = _etichetta("ULTIMA BUILD\ncontrollo...",
		Vector2(322, 588), Vector2(180, 44), 14, SABBIA)
	_lbl_progresso = _etichetta("CONTROLLO...", Vector2(512, 594), Vector2(152, 28), 14, OTTONE)
	_lbl_progresso.autowrap_mode = TextServer.AUTOWRAP_OFF
	_barra = ProgressBar.new()
	_barra.min_value = 0
	_barra.max_value = 100
	_barra.value = 0
	_barra.show_percentage = false
	_barra.position = Vector2(140, 636)
	_barra.size = Vector2(520, 14)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_theme_stylebox_override("background", _stile(NERO_FUMO, Color(0.62, 0.58, 0.42, 0.5), 4))
	_barra.add_theme_stylebox_override("fill", _stile(AMBRA, OTTONE, 4))
	add_child(_barra)

	_btn_gioca = _zona(ZONA_GIOCA, "Avvia WAR OR DEATH")
	_btn_gioca.pressed.connect(_gioca)
	_btn_aggiorna = _zona(ZONA_AGGIORNA, "Controlla se c'e' una build nuova")
	_btn_aggiorna.pressed.connect(func() -> void:
		if _stato == "disponibile":
			_scarica()
		elif _stato not in ["scarico", "installo", "controllo", "manifest"]:
			_controlla_aggiornamenti())


func _mostra_demo() -> void:
	_lbl_installata.text = "INSTALLATA\nbuild-20261225-1757"
	_lbl_disponibile.text = "ULTIMA BUILD\nbuild-20261226-0127"
	_lbl_note.text = "HUD B militare compatta, coda ordini leggibile, fine turno lampante. Launcher radio nuovo, aggiornamenti leggeri."
	if "--demo-pronto" in OS.get_cmdline_user_args():
		_imposta_stato("aggiornato", "Sei aggiornato. Buona caccia, operatore.",
			"Build build-20261226-0127 pronta. Premi GIOCA.")
		_btn_gioca.disabled = false
	else:
		_imposta_stato("disponibile", "Nuova build disponibile!",
			"Aggiornamento leggero: scarico solo 3.1 MB invece di 262.0 MB.")
		_btn_gioca.disabled = false


func _gestisci_screenshot() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			var percorso := arg.substr(13)
			await get_tree().create_timer(1.6).timeout
			var img := get_viewport().get_texture().get_image()
			img.save_png(percorso)
			get_tree().quit()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.035, 0.025))
	draw_line(Vector2(300, 34), Vector2(980, 34), GUNMETAL, 16.0)
	draw_line(Vector2(300, 34), Vector2(300, 58), GUNMETAL, 14.0)
	draw_line(Vector2(980, 34), Vector2(980, 58), GUNMETAL, 14.0)
	draw_line(Vector2(58, 660), Vector2(58, 90), Color(0.08, 0.08, 0.07), 7.0)
	draw_circle(Vector2(58, 84), 7.0, KAKI)
	var corpo := Rect2(84, 48, 1112, 624)
	draw_rect(corpo, OLIVA)
	draw_rect(corpo, Color(0.32, 0.33, 0.22), false, 3.0)
	draw_rect(Rect2(96, 60, 1088, 600), OLIVA_SCURO, false, 2.0)
	for p in [Vector2(112, 76), Vector2(1168, 76), Vector2(112, 644), Vector2(1168, 644),
			Vector2(640, 76), Vector2(640, 644)]:
		_vite(p)
	var griglia := Rect2(112, 84, 188, 252)
	draw_rect(griglia, NERO_FUMO)
	draw_rect(griglia, KAKI, false, 2.0)
	for riga in range(13):
		for col in range(9):
			draw_circle(Vector2(132 + col * 19, 104 + riga * 18), 5.0, Color(0.0, 0.0, 0.0))
			draw_arc(Vector2(132 + col * 19, 104 + riga * 18), 5.0, 0, TAU, 12, Color(0.35, 0.34, 0.24), 1.0)
	var display := Rect2(760, 60, 320, 80)
	draw_rect(display, Color(0.10, 0.06, 0.02))
	draw_rect(display, OTTONE, false, 2.0)
	for i in range(6):
		var acceso := sin(_tempo * 2.0 + float(i)) > -0.4 or i < 3
		draw_rect(Rect2(1104, 128 - i * 13, 34, 8),
			AMBRA if acceso else Color(0.25, 0.20, 0.10))
	for i in range(4):
		var c := AMBRA if int(_tempo * 2.0 + i) % 4 == 0 else Color(0.30, 0.22, 0.08)
		draw_circle(Vector2(668 + i * 22, 76), 5.0, c)
	var dim_scena := SCENA.get_size()
	var rapporto := 830.0 / 208.0
	var src_h := dim_scena.x / rapporto
	draw_texture_rect_region(SCENA, Rect2(330, 172, 830, 208),
		Rect2(0, (dim_scena.y - src_h) * 0.5, dim_scena.x, src_h))
	draw_rect(Rect2(322, 164, 846, 224), NERO_FUMO, false, 8.0)
	draw_rect(Rect2(322, 164, 846, 224), KAKI, false, 2.0)
	_placca(ZONA_GIOCA, Color(0.20, 0.21, 0.13))
	_placca(ZONA_AGGIORNA, Color(0.14, 0.13, 0.08))
	_placca(PANNELLO_NOVITA, Color(0.07, 0.075, 0.05))
	_placca(PANNELLO_BASSO, Color(0.07, 0.075, 0.05))
	draw_line(Vector2(744, 446), Vector2(1136, 446), AMBRA, 2.0)
	for centro in [Vector2(800, 640), Vector2(880, 640), Vector2(960, 640)]:
		draw_circle(centro, 17.0, GUNMETAL)
		draw_arc(centro, 17.0, 0, TAU, 32, KAKI, 2.5)
		var ang := -2.2 + 0.5 * sin(_tempo * 0.7 + centro.x)
		draw_line(centro, centro + Vector2(cos(ang), sin(ang)) * 13.0, OTTONE, 3.0)
	# Triangolo play sulla placca GIOCA.
	draw_colored_polygon(PackedVector2Array([
		Vector2(152, 424), Vector2(152, 472), Vector2(192, 448)]), AMBRA)
	var punti := PackedVector2Array()
	for i in range(90):
		var t := float(i) / 89.0
		punti.append(Vector2(1224 + sin(t * 40.0) * 16.0, 90 + t * 430.0))
	draw_polyline(punti, Color(0.05, 0.05, 0.045), 7.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	for i in range(40):
		var px: float = fmod(rng.randf() * 1280.0 + _tempo * rng.randf_range(5, 16), 1280.0)
		var py := rng.randf() * 576.0 + sin(_tempo + float(i)) * 6.0
		draw_circle(Vector2(px, py), rng.randf_range(1.0, 2.2), Color(1.0, 0.72, 0.36, 0.14))


func _vite(centro: Vector2) -> void:
	draw_circle(centro, 10.0, Color(0.22, 0.22, 0.18))
	draw_arc(centro, 10.0, 0, TAU, 20, KAKI, 2.0)
	draw_line(centro + Vector2(-6, -6), centro + Vector2(6, 6), NERO_FUMO, 3.0)


func _placca(rect: Rect2, colore: Color) -> void:
	draw_rect(rect, colore)
	draw_rect(rect, KAKI, false, 2.0)
	draw_rect(rect.grow(-5), Color(1, 1, 1, 0.06), false, 1.0)
	for p in [rect.position + Vector2(14, 14),
			rect.position + Vector2(rect.size.x - 14, 14),
			rect.position + Vector2(14, rect.size.y - 14),
			rect.position + Vector2(rect.size.x - 14, rect.size.y - 14)]:
		draw_circle(p, 5.0, Color(0.22, 0.22, 0.18))
		draw_arc(p, 5.0, 0, TAU, 14, KAKI, 1.5)

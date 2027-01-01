extends Node3D

## Autoload audio via nodo: i test caricano questo script prima degli autoload.
func _ag() -> Node: return get_node_or_null("/root/AudioGioco")
## Menu principale 3D vivo nel Magazzino (Nicholas, 23/12/2026): diorama
## vero dietro, camera cinematografica, operatori che recitano scene di gioco (menu_vivo.gd).
## A sinistra la radio da campo in 3D (radio_menu.gd): cinque tasti veri, volumi, sintonia
## che cambia la scena dietro, levetta della musica, microfono. Mouse, frecce + Invio.
## GIOCA (Luca, 25/12/2026) apre le modalita: DeathMatch, Sopravvivenza zombie,
## Cooperativa, Incursione ed Estrazione. Poi aiuto, opzioni, crediti, esci. Musica dall'autoload Musica.
const AMBRA := Color(1.0, 0.62, 0.25)
const KHAKI := Color(0.87, 0.80, 0.62)
const CHIARO := Color(0.93, 0.91, 0.84)
var vivo := MenuVivo.new()
var placche: Array[Button] = []
var radio := RadioMenu.new()
var _ultimo_vp := Vector2.ZERO
var piede: Label
var versione: Label
var fascia: ColorRect
var panel: PanelContainer
var panel_title: Label
var panel_subtitle: Label
var banda := FinestraTematica.new() ## tema della finestra a destra, radio intoccabile
var close_btn: Button
var _accento := AMBRA
var panel_body: VBoxContainer
var first_btn: Button
var nomi := FinestraNomi.new() ## chiede i nomi prima della cooperativa
var notte := SelezioneNotte.new()      ## dove si passa la notte: dopo in quanti si e, prima della squadra
var selezione := SelezioneMappa.new() ## scelta mappa prima di DeathMatch e Cooperativa Locale
var avversario := SelezioneAvversario.new() ## poi contro chi
var squadra := SelezioneSquadra.new() ## poi la squadra
var spedizione := PreparazioneEstrazione.new() ## Estrazione: armadio ed equipaggiamento
var covo := PreparazioneBottino.new() ## Bottino: lo stesso, nel covo
const CON_CASA := ["estrazione", "bottino"] ## le modalita con una casa dove tornare
var _modo_partenza := "" ## "deathmatch" o "coop": cosa parte dopo la carta mappa
var _nomi_coop: Array[String] = []
var _persone := 2 ## quante si e, quando non si e da soli
var _blu := [] ## DeathMatch fra voi: la squadra gia scelta dai blu, intanto che scelgono i rossi
var impostazioni := Impostazioni.new()
var giocatori := SceltaGiocatori.new()
var divisione := Divisione.new()
var _coppia := "" ## come si gioca la modalita scelta: "", "locale" o "online"
var stanza := StanzaOnline.new() ## stanza online coop/DeathMatch
var schermata_amici := SchermataAmici.new()
var targa := TargaAmici.new()         ## in alto a destra: gli amici in linea, o la stanza che mi aspetta
var progressi := SchermataProgressi.new()
var livello := TargaLivello.new()     ## accanto agli amici: livello e XP
var novita := Novita.new()            ## tutti gli aggiornamenti
var targa_novita := TargaNovita.new() ## la apre, accanto al livello
var intro: IntroAvvio = null          ## intro di avvio saltabile prima del menu
var _online_crea := true
var _ritorno_gioca := false ## INDIETRO dai pannelli modalita torna a GIOCA

func _ready() -> void:
	Sviluppatori.carica()
	_ag().ambiente_ferma()
	_build_ui()
	Musica.in_menu()
	first_btn.grab_focus()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--focus="):
			placche[clampi(int(a.trim_prefix("--focus=")), 0, placche.size() - 1)].grab_focus()
		if a == "--stanza-online":
			_apri_stanza("coop", true)
		if a == "--selezione-mappa":
			_apri_selezione("deathmatch")
		if a.begins_with("--pannello="):
			match a.trim_prefix("--pannello="):
				"gioca": _show_gioca()
				"deathmatch": _show_deathmatch()
				"incursione": _show_incursione()
				"zombie": _show_zombie()
				"difendi": _show_difendi()
				"estrazione": _show_estrazione()
				"bottino": _show_bottino()
				"covo": _modo_partenza = "bottino"; _apri_armadio()
				"armadio": _apri_armadio()
				"coop": _show_coop()
				"aiuto": _show_help()
				"opzioni": _show_options()
				"sviluppatori": _show_sviluppatori()
				"amici": schermata_amici.apri.call_deferred()
				"crediti": _show_credits()
				"progressi": _apri_progressi.call_deferred()
				"novita": _apri_novita.call_deferred()
		if a.begins_with("--screenshot="):
			await get_tree().create_timer(1.2).timeout
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--screenshot="))
			get_tree().quit()

func _style(bg: Color, border: Color, bw := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(14)
	return s

func _label(t: String, size: int, col: Color, parent: Node) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(l)
	return l

func _button(t: String, parent: Node, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(380, 47)
	b.add_theme_font_override("font", Stile.TITOLI)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", KHAKI)
	b.add_theme_color_override("font_hover_color", Color(1, 0.86, 0.5))
	b.add_theme_color_override("font_focus_color", Color(1, 0.86, 0.5))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.45))
	_veste(b)
	b.mouse_entered.connect(func() -> void: _ag().ui_hover())
	b.focus_entered.connect(func() -> void: _ag().ui_hover())
	b.pressed.connect(func() -> void: _ag().ui_click(); f.call())
	parent.add_child(b)
	return b

func _veste(b: Button) -> void:
	var normale := _style(Color(0.07, 0.065, 0.05, 0.96), Color(_accento, 0.75))
	normale.border_width_left = 7
	b.add_theme_stylebox_override("normal", normale)
	b.add_theme_stylebox_override("hover", _style(Color(_accento, 0.22), _accento, 2))
	b.add_theme_stylebox_override("focus", _style(Color(_accento, 0.22), _accento, 2))
	b.add_theme_stylebox_override("pressed", _style(Color(_accento, 0.38), _accento, 2))
	b.add_theme_stylebox_override("disabled", _style(Color(0.05, 0.05, 0.045, 0.85), Color(0.28, 0.26, 0.22, 0.8)))

func _build_ui() -> void:
	add_child(vivo)
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(radio)
	first_btn = radio.aggiungi("GIOCA", "DeathMatch, zombie, estrazione, bottino", _show_gioca)
	radio.aggiungi("Come si gioca", "Regole, carte e comandi", _show_help)
	radio.aggiungi("Opzioni", "Volumi, grafica e FPS", _show_options)
	radio.aggiungi("Crediti", "Chi ha fatto il gioco", _show_credits)
	radio.aggiungi("Sviluppatori", "Le cose in prova, ON e OFF", _show_sviluppatori)
	radio.aggiungi("Esci", "Si torna a casa", func() -> void: get_tree().quit())
	placche = radio.placche
	radio.sintonizzata.connect(vivo.scene.chiedi); radio.segui(vivo.scene.scena)
	vivo.scene.cominciata.connect(func(_quale: Dictionary) -> void: radio.segui(vivo.scene.scena))
	fascia = ColorRect.new()
	fascia.color = Color(0.01, 0.008, 0.006, 0.72)
	fascia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fascia)
	piede = _label("Un gioco di Nicholas & Luca  •  Musica menu: “Before the Iron Gates”  •  Prototipo", 15, Color(KHAKI, 0.95), ui)
	versione = _label(Carte.VERSIONE, 15, Color(KHAKI, 0.95), ui)
	versione.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.075, 0.075, 0.045, 0.97), Color(0.72, 0.55, 0.28), 3))
	panel.visible = false
	ui.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	panel.add_child(pv)
	banda.custom_minimum_size = Vector2(0, 62)
	banda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(banda)
	panel_title = _label("", 38, AMBRA, pv)
	panel_title.add_theme_font_override("font", Stile.TITOLI)
	panel_subtitle = _label("", 18, KHAKI, pv)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(scroll)
	panel_body = VBoxContainer.new()
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_body.add_theme_constant_override("separation", 10)
	scroll.add_child(panel_body)
	close_btn = _button("←   INDIETRO", pv, func() -> void: _show_gioca() if _ritorno_gioca else _chiudi_panel())
	close_btn.custom_minimum_size = Vector2(240, 48)
	ui.add_child(nomi)
	nomi.pronti.connect(func(due: Array[String]) -> void: _nomi_coop = due; _apri_selezione("coop") if _coppia == "" else _prepara())
	nomi.annullata.connect(func() -> void: if _coppia != "": _torna_ai_giocatori())
	ui.add_child(giocatori); giocatori.scelta.connect(_quanti); giocatori.indietro.connect(func() -> void: radio.visible = true; {"zombie": _show_zombie, "difendi": _show_difendi, "incursione": _show_incursione, "estrazione": _show_estrazione, "bottino": _show_bottino}[_modo_partenza].call())
	ui.add_child(notte); notte.visibility_changed.connect(func() -> void: radio.visible = not notte.visible); notte.indietro.connect(_torna_ai_giocatori); notte.scelta.connect(_notte_scelta)
	ui.add_child(selezione)
	selezione.visibility_changed.connect(func() -> void: radio.visible = not selezione.visible)
	selezione.scelta.connect(func(_id: String) -> void: _apri_squadra(_titolo_squadra(0) if _modo_partenza == "deathmatch_locale" else selezione._modo.text) if _dm_fra_persone() else avversario.apri(selezione._modo.text))
	selezione.indietro.connect(_torna_da_selezione)
	ui.add_child(avversario)
	avversario.scelta.connect(func(_id: String) -> void: _apri_squadra(_titolo_partenza()))
	avversario.indietro.connect(func() -> void: _torna_ai_giocatori() if _modo_partenza == "incursione" else selezione.apri(selezione._modo.text))
	ui.add_child(squadra)
	squadra.pronta.connect(_parti)
	squadra.indietro.connect(_indietro_da_squadra)
	ui.add_child(divisione); divisione.pronta.connect(_divisa); divisione.indietro.connect(func() -> void: _torna_ai_giocatori() if _modo_partenza in CON_CASA and not _in_lobby() else (_torna_in_lobby() if _modo_partenza in CON_CASA else _apri_squadra(_titolo_squadra(0)) if _modo_partenza == "deathmatch_locale" else _apri_squadra(squadra._modo.text, squadra._con_armi)))
	for casa: PreparazioneEstrazione in [spedizione, covo]:
		ui.add_child(casa)
		casa.pronta.connect(func() -> void: Musica.vai_estrazione())
		casa.indietro.connect(func() -> void: radio.visible = true; _torna_in_lobby() if _in_lobby() else ((_show_bottino() if casa == covo else _show_estrazione()) if _coppia == "" else _torna_ai_giocatori()))
		casa.scelta.connect(func(id: String) -> void: _storia_online = id; _parti())   # chi ospita: scelta la missione, si decide chi comanda chi
	ui.add_child(stanza)
	squadra.indietro.connect(_torna_da_squadra)
	stanza.avvia_richiesta.connect(_avvia_online)
	stanza.chiusa.connect(func() -> void: radio.visible = true; first_btn.grab_focus())
	var rete := get_node_or_null("/root/ReteOnline")
	if rete != null:
		rete.partita_da_avviare.connect(func(_c: Dictionary) -> void: Musica.vai_online())
		rete.snapshot_ricevuto.connect(func(_s: Dictionary) -> void: if rete.avviata and is_inside_tree(): Musica.vai_online())
	_amici_nel_menu(ui, rete)
	ui.add_child(livello); ui.add_child(progressi); livello.pressed.connect(_apri_progressi)
	ui.add_child(targa_novita); ui.add_child(novita); targa_novita.pressed.connect(_apri_novita)
	for f: Control in [stanza, schermata_amici]: f.visibility_changed.connect(func() -> void: livello.visible = not stanza.visible and not schermata_amici.visible; targa_novita.visible = livello.visible)
	ui.add_child(impostazioni) ## per ultimo: copre tutto
	impostazioni.visibility_changed.connect(func() -> void: if not impostazioni.visible and panel.visible: _show_options())
	ModoVideo.aggancia(get_tree()); Montaggio.controlla(ui)
	if IntroAvvio.da_mostrare():
		intro = IntroAvvio.new()
		ui.add_child(intro)
		intro.finita.connect(func() -> void: intro = null; first_btn.grab_focus())
	get_viewport().size_changed.connect(_layout)
	_layout()

func _process(_dt: float) -> void:
	radio.buio = vivo.scene.oscuro
	# Sotto queste schermate piene (quasi tutte opache) il diorama non si vede
	# piu: si spegne, cosi non si disegna due volte lo stesso Magazzino.
	var coperto := intro != null and intro.opaca()
	for s: Control in [giocatori, nomi, notte, selezione, avversario, squadra, spedizione, covo, impostazioni]:
		if s.visible: coperto = true; break
	vivo.coperto = coperto
	if get_viewport().get_visible_rect().size != _ultimo_vp: _layout()

func _layout() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_ultimo_vp = vp
	var k := minf(vp.x / 1920.0, vp.y / 1080.0)
	radio.disponi(vp, 52.0 * k)
	var radio_w := radio.size.x
	fascia.position = Vector2(0, vp.y - 52 * k)
	fascia.size = Vector2(vp.x, 52 * k)
	piede.position = Vector2(radio_w + 14.0 * k, vp.y - 40 * k)
	piede.size = Vector2(maxf(vp.x - radio_w - 340.0 * k, 200.0), 30)
	versione.position = Vector2(vp.x - 260 * k, vp.y - 40 * k)
	versione.size = Vector2(204 * k, 30)
	panel.position = Vector2(radio_w + 24.0 * k, 64 * k)
	panel.size = Vector2(vp.x - radio_w - 88.0 * k, vp.y - 150 * k)

func _open_panel(t: String, tema := "coop", sottotitolo := "") -> void:
	_persone = 2; Giocatori.imposta()   # da una modalita all'altra si ricomincia da capo
	banda.imposta(tema); banda.visible = tema != "sviluppatori"
	_accento = banda.colore("accento")
	panel.add_theme_stylebox_override("panel", _style(banda.colore("fondo"), banda.colore("bordo"), 3))
	panel_title.add_theme_color_override("font_color", banda.colore("titolo"))
	panel_subtitle.text = sottotitolo
	panel_subtitle.add_theme_color_override("font_color", Color(_accento, 0.95))
	if close_btn: _veste(close_btn)
	panel_title.text = t
	for c in panel_body.get_children():
		c.queue_free()
	panel.visible = true
	panel.modulate.a = 0.0
	var meta := panel.position.x
	panel.position.x = meta + 46.0
	var tw := create_tween().set_parallel()
	tw.tween_property(panel, "modulate:a", 1.0, 0.25)
	tw.tween_property(panel, "position:x", meta, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _body_text(t: String) -> void:
	var l := _label(t, 18, CHIARO, panel_body)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _chiudi_panel() -> void:
	panel.visible = false
	first_btn.grab_focus()


## GIOCA (Luca, 25/12/2026): una placca sola, dentro tutte le modalita,
## tastini grossi uguali. La radio non diventa lunga un chilometro.
func _show_gioca() -> void:
	_ritorno_gioca = false
	_open_panel("GIOCA", "gioca", "Scegli la modalita")
	_button("DeathMatch", panel_body, _show_deathmatch)
	_button("Sopravvivenza zombie", panel_body, _show_zombie)
	_button("Difendi o Muori", panel_body, _show_difendi)
	_button("Cooperativa", panel_body, _show_coop)
	_button("Incursione", panel_body, _show_incursione)
	_button("Estrazione", panel_body, _show_estrazione)
	_button("Bottino", panel_body, _show_bottino)


## Incursione (Luca, 25/12/2026): quattro operatori, due stanze crude e una
## porta da sfondare in mezzo. Pannello predisposto: la partita giocabile
## aggancia i file partita quando si libera la prenotazione di Claude di Luca.
func _show_incursione() -> void:
	_ritorno_gioca = true
	_open_panel("INCURSIONE", "incursione", "Quattro operatori  ·  due stanze  ·  una porta da sfondare")
	_body_text("Due stanze crude, niente arredamento: la tua squadra da una parte, l'altra dall'altra, e in mezzo una porta da sfondare. Come entri decide la partita: fumogeno e granate ce li ha gia ogni operatore.")
	_body_text("La porta si apre in tre modi. PIANO: in silenzio, e se non la guardano non lo sanno. A CALCI: fa rumore, ma chi ci sta attaccato dietro perde un'azione. Con una GRANATA: salta, e ferisce chi e vicino da tutte e due le parti.")
	_body_text("Si gioca al meglio di tre: la manche e di chi fa fuori tutta l'altra squadra, poi si cambia stanza e si riparte con vite e carte intere. Dopo %d round la manche va a chi ha piu vita." % Incursione.ROUND)
	_button("Scegli la squadra", panel_body, func() -> void: _chiedi_quanti("incursione", _titolo_modo("incursione")))


## Un campo solo: dalla spiegazione si va dritti a scegliere contro chi.
func _titolo_partenza() -> String: return "INCURSIONE  ·  tu contro il computer, al meglio di tre" if _modo_partenza == "incursione" else selezione._modo.text


func _apri_squadra(titolo: String, con_armi := true) -> void:
	squadra.quanti = Incursione.posti() if _modo_partenza == "incursione" else Battle.IN_SQUADRA; squadra.apri(titolo, con_armi)


## Estrazione (Luca, 25/12/2026): si entra, si fruga, si trova la chiave e si esce. Chi torna vivo tiene quello che ha addosso.
func _show_estrazione() -> void:
	_ritorno_gioca = true
	_open_panel("ESTRAZIONE", "estrazione", "Uffici di notte  ·  si entra, si prende, si esce")
	_body_text("Cinque operatori senza specialità: li fai tu con quello che trovi. Si parte con le pistole di servizio, si fruga, si trova la chiave e si esce. Quello che un operatore ha addosso quando esce vivo finisce nel tuo armadio, e lo riusi la volta dopo.")
	_body_text("Il rischio è vero: chi non torna perde tutto quello che aveva, fucile buono compreso. Le armi lunghe stanno dietro le porte chiuse, e dietro le porte chiuse c'è qualcuno che aspetta.")
	_button("Prepara la spedizione", panel_body, func() -> void: _chiedi_quanti("estrazione", _titolo_modo("estrazione")))


## Bottino (Luca, 29/12/2026): le rapine fuori dall'Estrazione. Il covo con i soldi e il mercato nero, tre colpi in fila.
func _show_bottino() -> void:
	_ritorno_gioca = true
	_open_panel("BOTTINO", "bottino", "Tre colpi in fila  ·  i soldi restano, i potenziamenti pure")
	_body_text("Si entra, si apre la cassaforte, si esce coi sacchi. Al primo sacco suona l'allarme e arrivano i rinforzi. I soldi si accumulano nel covo e si spendono al mercato nero: potenziamenti per ognuno dei cinque, armi, giubbotti e medicine.")
	_body_text("Si comincia da un negozietto con poche guardie. Portate fuori almeno un sacco e si apre il colpo dopo, più ricco e più difficile. Quelli già fatti si rifanno quando volete.")
	_body_text("Chi non torna perde il sacco e la roba che aveva addosso. I potenziamenti e i soldi già al covo non si toccano.")
	_button("Entra nel covo", panel_body, func() -> void: _chiedi_quanti("bottino", _titolo_modo("bottino")))


## Il Comando. In due sullo stesso PC l'armadio e quello di casa, e sotto ogni operatore c'e chi lo comanda.
func _apri_armadio() -> void:
	panel.visible = false; radio.visible = false
	_casa_di_adesso().apri(_armadio_di_adesso(), false, {divisi = Musica.divisi, nomi = _nomi_coop} if _in_coppia() == "locale" else {})


## Online la missione si sceglie prima di aprire la stanza; a vestirsi si va dopo, tutti insieme (partita/partita_spedizione.gd).
var _storia_online := ""
func _scegli_missione() -> void: panel.visible = false; radio.visible = false; _casa_di_adesso().apri(_armadio_di_adesso(), false, {}, true)
func _casa_di_adesso() -> PreparazioneEstrazione: return covo if _modo_partenza == "bottino" else spedizione
func _armadio_di_adesso() -> Armadio: return Covo.entra() if _modo_partenza == "bottino" else Armadio.apri()


func _show_deathmatch() -> void:
	_ritorno_gioca = true
	_open_panel("DEATHMATCH", "deathmatch", "Cinque contro cinque  ·  computer o amico online")
	_body_text("Cinque contro cinque. Contro il computer, oppure online uno contro l'altro con codice stanza.")
	_body_text("In tre: uno ha una squadra intera, gli altri due si dividono l'altra. In quattro: due contro due. Chi si divide la squadra ha due operatori a testa, il quinto è del computer.")
	_button("DeathMatch vs CPU", panel_body, func() -> void: _apri_selezione("deathmatch"))
	_button("DeathMatch in 3 o in 4", panel_body, func() -> void: _chiedi_quanti("deathmatch_locale", _titolo_modo("deathmatch_locale")))
	_button("DeathMatch Online · CREA STANZA", panel_body, func() -> void: _online_crea = true; _apri_selezione("deathmatch_online"))
	_button("DeathMatch Online · UNISCITI", panel_body, func() -> void: _apri_stanza("deathmatch", false))


## Un solo campo e un solo nemico: dalla spiegazione si va dritti alla squadra.
func _show_zombie() -> void:
	_ritorno_gioca = true
	_open_panel("SOPRAVVIVENZA ZOMBIE", "zombie", "Pacchetti di tre mappe  ·  quindici ondate, una storia, un boss in fondo")
	_body_text("Tre mappe in fila, cinque ondate l'una. Pulita l'ultima si apre un'uscita: chi esce si porta dietro tutto, chi cade perde la roba. Se non esce nessuno si ricomincia dalla prima mappa.")
	_body_text("In mezzo c'è il mercato: ognuno spende i soldi dei morti che ha ammazzato lui. Le carte forti sono tre a mercato, per chi ha ucciso di più. Gli altri si comprano scudo, vita e medicine.")
	_body_text("In tre si va in sei operatori, due a testa. Online, per ora, si gioca una notte sola da dieci orde.")
	_body_text("Partite tutti con la pistola. Armi, giubbotti, bende e gadget si trovano frugando: casse, scrivanie, scaffali, cadaveri. Gli spari chiamano i morti, il coltello no.")
	_button("Scegli la squadra", panel_body, func() -> void: _chiedi_quanti("zombie", _titolo_modo()))


## Difendi o Muori (Nicholas, 26/12/2026): tower defense all'Avamposto.
func _show_difendi() -> void:
	_ritorno_gioca = true
	_open_panel("DIFENDI O MUORI", "difendi", "Avamposto  ·  dieci orde  ·  un generatore da tenere vivo")
	_body_text("Di giorno costruite le difese con rottami ed energia, dove volete. Poi PRONTI: viene notte e i morti entrano dalle brecce.")
	_body_text("Barricate, sacchi, filo spinato e mine coi rottami; torretta, faro e recinzione elettrica con l'energia del generatore, che i ripetitori portano lontano. I morti rompono tutto. Se il generatore cade, l'avamposto cade.")
	_button("Scegli la squadra", panel_body, func() -> void: _chiedi_quanti("difendi", "DIFENDI O MUORI  ·  Avamposto"))


func _show_coop() -> void:
	_ritorno_gioca = true
	_open_panel("COOPERATIVA", "coop", "In due o in tre, stessa squadra  ·  locale o online col codice")
	_body_text("In due nella stessa squadra: due operatori a testa, il quinto lo guida il computer. Ci si alterna, poi tocca al nemico.")
	_body_text("In tre: sei operatori, due a testa, niente computer.")
	_button("Cooperativa Locale", panel_body, func() -> void: _coppia = ""; nomi.apri())
	_button("Cooperativa Locale in tre", panel_body, func() -> void: _coppia = ""; _siamo(3); nomi.apri(3))
	_button("Cooperativa Online · CREA STANZA", panel_body, func() -> void: _online_crea = true; _apri_selezione("coop_online"))
	_button("Cooperativa Online in tre · CREA STANZA", panel_body, func() -> void: _online_crea = true; _siamo(3); _apri_selezione("coop_online"))
	_button("Cooperativa Online · UNISCITI", panel_body, func() -> void: _modo_partenza = "coop_online"; _apri_stanza("coop", false))


## Amici e lobby (Nicholas, 26/12/2026): la lista, la targa in alto a destra e la stanza che resta aperta mentre si sceglie un altro gioco.
func _amici_nel_menu(ui: Node, rete: Node) -> void:
	var a := Amici.di(rete)
	schermata_amici.amici = a; targa.amici = a; ui.add_child(schermata_amici); ui.add_child(targa)
	targa.stanza = stanza; targa.schermata = schermata_amici
	if a == null: targa.visible = false; return
	a.gioca_solo = false; a._dico_dove_sono()
	targa.amici_richiesti.connect(func() -> void: schermata_amici.apri())
	targa.stanza_richiesta.connect(_torna_in_lobby)
	stanza.amici_richiesti.connect(func() -> void: schermata_amici.apri())
	stanza.gioco_da_cambiare.connect(_scegli_gioco_lobby)
	stanza.lati_da_girare.connect(func() -> void: rete.cambia_gioco(rete.modo, rete.config.merged({lati = Giocatori.lati_dopo(rete.config.lati)}, true)))
	for s: Signal in [targa.entra_da, schermata_amici.entra_da]: s.connect(_entra_da_un_amico)
	schermata_amici.crea_richiesta.connect(_scegli_gioco_lobby)   # prima a che gioco: la stanza nasceva sempre Zombie
	if Musica.in_stanza: Musica.in_stanza = false; if rete.attivo or rete.ultimo_stato != "": _torna_in_lobby.call_deferred()


func _in_lobby() -> bool: var rete := get_node_or_null("/root/ReteOnline"); return rete != null and rete.attivo and rete.host and not rete.avviata
func _pulisci_schermo() -> void:
	for s: CanvasItem in [panel, nomi, giocatori, notte, selezione, avversario, squadra, divisione, spedizione, covo, schermata_amici]: s.visible = false
	radio.visible = true
func _torna_in_lobby() -> void: _pulisci_schermo(); stanza.mostra()
func _entra_da_un_amico(codice: String) -> void: _pulisci_schermo(); stanza.entra_da(codice)


## Dalla stanza, o da AMICI prima di aprirla: si sceglie il gioco, il giro e quello di sempre, e alla fine si torna nella stanza.
func _scegli_gioco_lobby(quante := 0) -> void:
	stanza.visible = false; _pulisci_schermo(); _ritorno_gioca = false
	_open_panel("CHE SI GIOCA?", "coop", "La stanza resta aperta, il compagno ti aspetta lì" if _in_lobby() else "Scegli il gioco, poi si apre la stanza")
	_siamo(quante if quante > 0 else (get_node("/root/ReteOnline").quanti if _in_lobby() else 2))
	_button({2: "Siete in due  ·  cambia", 3: "Siete in tre  ·  cambia", 4: "Siete in quattro  ·  cambia"}[_persone], panel_body, func() -> void: _scegli_gioco_lobby(_persone + 1 if _persone < Giocatori.MASSIMO else 2))
	if _persone < 4:
		for v: Array in [["Sopravvivenza zombie", "zombie"], ["Difendi o Muori", "difendi"], ["Incursione", "incursione"], ["Estrazione", "estrazione"], ["Bottino", "bottino"]]:
			_button(v[0], panel_body, func() -> void: panel.visible = false; _modo_partenza = v[1]; _coppia = "online"; _conta(); _prepara())
		_button("Cooperativa", panel_body, func() -> void: _coppia = ""; _apri_selezione("coop_online"))
	_button({2: "DeathMatch, uno contro l'altro", 3: "DeathMatch, uno contro due", 4: "DeathMatch, due contro due"}[_persone], panel_body, func() -> void: _coppia = ""; _apri_selezione("deathmatch_online"))
	if _in_lobby(): _button("Lascia com'è, torna alla stanza", panel_body, _torna_in_lobby)


func _apri_stanza(modo_online: String, crea: bool) -> void:
	panel.visible = false
	stanza.apri(modo_online, crea, _config_online_base(modo_online))


func _config_online_base(modo_online: String) -> Dictionary:
	return {"modo": modo_online, "persone": _persone, "lati": Giocatori.lati_soliti(_persone) if modo_online == "deathmatch" and _persone > 2 else [], "mappa": Mappa.scelta(), "avversario": Avversari.scelto(), "gioco": _gioco_online(modo_online), "campo": CampiZombie.scelto(), "storia": _storia_online}


## Quale modalita si gioca in due online: "" e la Cooperativa sulle mappe.
func _gioco_online(modo_online: String) -> String: return _modo_partenza if modo_online == "coop" and _modo_partenza in ["zombie", "difendi", "incursione", "estrazione", "bottino"] else ""


func _avvia_online() -> void:
	var rete := get_node_or_null("/root/ReteOnline")
	if rete == null: return
	var gioco := str(rete.config.get("gioco", "")); Giocatori.imposta(rete.quanti, rete.modo == "deathmatch")
	var rng := RandomNumberGenerator.new(); rng.randomize()
	var squadre_online: Array = [Libreria.blu.duplicate(), Battle.SQUAD.duplicate()]
	var armi_online := [Libreria.armamenti(squadre_online)[0], []]   # chi si unisce non sceglie ancora la squadra: ha le armi di serie
	if rete.modo == "coop":
		squadre_online = Libreria.squadre(); if gioco == "incursione": squadre_online = [Libreria.mia(Incursione.posti()).duplicate(), (Libreria.a_caso() if Libreria.sorteggio else Battle.schiera()).slice(0, Incursione.posti())]
		armi_online = Libreria.armamenti(squadre_online)
	elif rete.config.get("lati", []).size() > 2 and rete.config.lati[0] == 1: squadre_online.reverse(); armi_online.reverse()   # la squadra scelta da chi ospita va con lui
	var sbloccate: Array = []
	for id in Carriera.sbloccate(): sbloccate.append(id)
	rete.avvia_partita({
		"modo": rete.modo, "mappa": str(rete.config.get("mappa", Mappa.scelta())), "avversario": str(rete.config.get("avversario", Avversari.scelto())),   # quello scritto nella stanza
		"seme": rng.randi(), "primo": rng.randi_range(0, 1), "squadre": squadre_online, "armi": armi_online,
		"sbloccate": sbloccate, "trovabili": Carriera.trovabili(), "versione": Carte.VERSIONE,
		"campo": str(rete.config.get("campo", CampiZombie.scelto())), "gioco": gioco, "storia": str(rete.config.get("storia", "")), "persone": rete.quanti, "lati": rete.config.get("lati", []),
		"divisi": Musica.divisi.duplicate() if rete.modo == "coop" and Giocatori.valida(Musica.divisi, squadre_online[0].size(), rete.quanti) else Giocatori.solita(squadre_online[0].size(), rete.quanti if rete.modo == "coop" else 2),
	})

func _apri_progressi() -> void: _ag().ui_click(); progressi.apri()
func _apri_novita() -> void: _ag().ui_click(); novita.apri(); targa_novita.aggiorna()


func _show_help() -> void:
	_ritorno_gioca = false
	_open_panel("COME SI GIOCA", "aiuto", "Regole, carte e comandi  ·  manuale da campo")
	_body_text("Comandi la tua squadra di %d operatori, scelti dalla libreria prima della partita. L'avversario lo scegli tu: cinque squadre, dalla piu facile alla piu dura, ognuna con le sue tattiche. Ogni operatore ha 2 azioni a turno: muoversi e sparare (un solo tiro a turno)." % Battle.IN_SQUADRA)
	_body_text("PRIMO ROUND: ogni soldato ha una sola azione, per tutte e due le squadre e in ogni modalita. Dal secondo sono due.")
	_body_text("ARMI: sotto ogni operatore c'è la sua. Cliccala per aprire l'ARMERIA: danno, mira, gittata e passo cambiano, e ogni ruolo porta solo alcune armi. Le silenziate non si sentono da lontano. Anche il nemico arriva armato a modo suo: passaci sopra il mouse per vedere cosa ha in mano.")
	_body_text("LIVELLI: ogni partita finita dà XP, vinta o persa, in tutte le modalità. In più: la vittoria, le uccisioni, e la prima volta che provi o vinci una modalità. Una partita lasciata a metà non conta. La targa col livello, in alto nel menu, apre partite, vittorie e uccisioni.")
	_body_text("DA SBLOCCARE: ogni livello apre una cosa. Prima le mosse, GUARDIA, SOPPRESSIONE e REAZIONE, poi le armi: al livello %d hai tutto. Quelle di serie ci sono da subito, quelle col lucchetto le puoi già provare nell'ARMERIA, e il nemico usa solo quello che hai aperto tu." % (Carriera.SCALA.size() + 1))
	_body_text("ARMI NELLE CASSE: quelle che hai sbloccato si trovano anche in partita: circa una volta su %d le due casse normali ne hanno una a testa. Chi la trova la impugna subito e la sua gli resta sulla schiena: N le scambia, gratis, una volta a turno. Due fucili a testa, non di più: una pistola trovata va nella fondina. Le trova anche il nemico." % roundi(100.0 / BattagliaArmi.TROVA))
	_body_text("COLPI CONTATI: la pistola non finisce mai, il fucile sì. In DeathMatch si comincia col fucile e %d colpi, gli altri stanno nelle casse armi. Contro gli zombie si comincia con la pistola, e ogni arma trovata ha da 4 a 6 colpi. I proiettili sopra ogni operatore dicono quanti ne restano. N, o un clic sulla targa delle armi, tira fuori la pistola: gratis." % Munizioni.FUCILE)
	_body_text("PUNTI STRATEGICI: in DeathMatch le casse normali sono due in tutta la mappa, sempre allo stesso posto, a metà strada tra le due squadre. Dentro c'è la stessa cosa, uguale per tutti e due: una carta, a volte un'arma, più %d colpi. Poi cade solo la cassa speciale, anche quella in un punto alla pari." % Munizioni.CASSA)
	_body_text("SIMBOLI DEL BOTTINO: il simbolo sopra una cassa o un mobile dice cosa c'è dentro. Croce: cure. Proiettili: armi e colpi. Gilet: giubbotti, caschi, scarponi. Mela: da mangiare. Chiave inglese: ferri e nastro. Cassa: un po' di tutto. Il nome esce passandoci sopra col puntatore.")
	_body_text("POTENZIARE IL TIRO: Mira stabile +%d e Occhio di falco +%d di probabilità, anche oltre 100. Colpo pesante +%d danno, Canna lunga +%d caselle di gittata, Silenziatore niente rumore. Restano pronti fino al prossimo tiro, anche nei turni dopo. Le due mire non si sommano." % [Carte.MIRA_PIU, Carte.MIRA_FINE_PIU, Carte.COLPO_FORTE_PIU, Carte.CANNA_LUNGA_CASELLE])
	_body_text("Le coperture riducono il danno: di quanto, dipende dall'arma. Vedi solo cio che vede la tua squadra: il resto e nebbia di guerra.")
	_body_text("VISTA: un soldato vede solo davanti, nella direzione in cui ha camminato, piu chi gli e addosso. Il ventaglio a terra mostra dove guarda. GUARDATI ATTORNO (V, 1 azione) gli fa vedere tutto intorno finche resta li. Se ti sparano dal buio, un ? segna da dove.")
	_body_text("TELECAMERA (T, 1 azione, solo l'Esploratore): si mette nella casella accanto e si sceglie da che parte guarda. Vede a 90 gradi fino a 8 caselle, non attraverso muri e fumo, e non spara. Ne ha una sola: da accanto la riprende con 1 azione, se il nemico la distrugge e persa. Si distrugge con un tiro o con un'esplosione.")
	_body_text("CINOFILO: mette a terra accanto a sé un CANE ROBOT (T, %d azione). A fine turno il cane corre da solo dal nemico a cui il Cinofilo ha sparato, o dal più vicino che vedete, e morde: %d%%, %d danni. Se lo distruggono ne ha un altro dopo %d round." % [Cane.COSTO, Cane.PERCENTO, Cane.MORSO, Cane.TORNA])
	_body_text("FERRI: il Pesante e l'Assalto portano l'ASCIA al posto del coltello: fa più male e spacca i mobili di legno (K). Il Guastatore e l'Esploratore il PIEDE DI PORCO: porte a chiave, barricate e vetri con un'azione sola. Gli altri hanno il coltello, e i ferri li possono trovare nelle casse. Nell'Estrazione si entra senza niente.")
	_body_text("GRANATIERE: LANCIAGRANATE (T, 1 azione, al posto del tiro), gittata %d. Tre colpi: esplosivo, incendiario, stordente che toglie 1 azione. T passa da uno all'altro. Comincia con %d granate, ne porta %d. Altre dalle carte COLPO SPECIALE e dalle casse." % [Lanciagranate.GITTATA, Lanciagranate.INIZIO * 3, Lanciagranate.MASSIMO])
	_body_text("OMBRA: SPARISCE (T, %d azione) e il nemico non la vede fino al suo turno dopo, nemmeno con la telecamera. La tradiscono un attacco, una ferita, un nemico accanto e il drone. Non può sparire nel turno in cui ha attaccato. Col coltello fa %d danni invece di %d." % [Ombra.COSTO, Coltello.DANNO + Ombra.LAMA, Coltello.DANNO])
	_body_text("COMANDANTE: DÀ UN ORDINE (T, %d azione) e un compagno entro %d caselle ha un'azione in più in questo turno, anche dietro un muro. Una volta per turno. Chi ha già sparato non spara due volte." % [Comando.COSTO, Comando.ENTRO])
	_body_text("MEDICO TATTICO: APRE IL KIT (T, %d azione), si inginocchia e resta lì. A ogni vostro turno chi gli sta attaccato riprende %d vita, non attraverso i muri. Lui non si cura, non spara e non si muove finché non si RIALZA (T, %d azione). Fa rumore; scoppi, spinte e prese lo interrompono. Se arriva di corsa comincia un turno dopo. Niente dardi, non rianima." % [Soccorso.COSTO, Soccorso.VITA, Soccorso.COSTO])
	_body_text("CASSA SPECIALE: arriva al round %d, con una luce verde. Chi le va accanto la apre con 1 azione: ricarica tutta la squadra (colpi del Granatiere, dardi del Medico, C4 del Guastatore, telecamera, cane), dà %d colpi a ogni fucile e una carta forte. La può prendere anche il nemico. Ce n'è una alla volta: la prossima la chiama il rumore, quando la barra dell'ALLARME è piena." % [CasseDM.ROUND, CasseDM.COLPI])
	_body_text("CARTE: ogni operatore ha la sua mano, al massimo %d. Se ne trovano altre nelle casse armi, quelle di metallo segnate in giallo, nella cassa speciale e negli zaini di chi cade. Le casse di legno non si aprono: sono riparo, e si rompono." % Carte.MANO_MASSIMA)
	_body_text("COSTO DELLE CARTE: mira e danno non costano azioni. Granate, cure, protezioni e trappole costano 1 azione. Gratis anche scatto, bibita, canna lunga, silenziatore, adrenalina e colpo speciale.")
	_body_text("TRAPPOLE: la claymore (%d danni) ferma chi ci passa. Il filo a strappo esplode come una granata (%d danni) attorno a tutto il filo, e prende anche i tuoi: allontanati. Quelle nemiche le scopri solo finendo il movimento li accanto: chi corre non le vede. Disinnescarle costa 1 azione, al Genio niente." % [Carte.CLAYMORE_DANNO, Carte.FILO_DANNO])
	_body_text("AL POSTO DEL TIRO: GUARDIA (G) spara al primo nemico che gli spunta davanti nel turno avversario, al %d%% (di più o di meno secondo l'arma). SOPPRIMI (R) non fa danni ma toglie 1 azione al bersaglio; il Pesante ne prende due vicini." % Carte.GUARDIA_PERCENTO)
	_body_text("FUOCO INCROCIATO: se due compagni sparano allo stesso nemico da lati opposti, il secondo ignora la copertura.")
	_body_text("FERITE: un colpo pieno puo far sanguinare: -1 vita a turno per %d turni. Si chiude con BENDA (B, 1 azione), un kit o un dardo." % Carte.SANGUE_TURNI)
	_body_text("BARILI: sparaci e scoppiano, %d danni in 3x3. FUOCO: brucia chi ci entra o ci resta. BARRICATE: chiudono un passaggio; %d azioni o un'esplosione per buttarle giu." % [Carte.BARILE_DANNO, Carte.SFONDA_COSTO])
	_body_text("PASSO VERO: la casella decide come ti muovi. Tondo verde: vai cauto, zitto e con mira +10. Senza segno: passo normale. Frecce arancio: corri, più lontano ma con mira -10, rumore, niente guardia e più facile da colpire. Chi corre o fa due passi pieni si affanna, poi è sfiancato: passa stando fermo o andando cauto.")
	_body_text("RUMORE: chi si muove due volte nello stesso turno si fa sentire entro %d caselle. Cecchino, Esploratore e Ombra hanno il passo felpato: due mosse in silenzio, si sentono dalla terza. ZAINI: chi cade lascia le sue carte, 1 azione per prenderne una." % Carte.RUMORE_RAGGIO)
	_body_text("ARMA SPECIALE: arriva al round %d, una sola, al centro e alla pari. %d colpi da %d danni; se chi la porta cade, resta a terra." % [Carte.ARMA_ROUND, Carte.ARMA_COLPI, Carte.ARMA_DANNO])
	_body_text("SOCCORRITORE: cura chi gli sta accanto, +%d vita con 1 azione, una volta per turno, e ferma il sangue. Rialza chi è a terra come il Medico. Niente dardi e niente aura." % Soccorso.MANI)
	_body_text("MEDICO: %d dardi curativi da lontano, e rialza chi e a terra entro %d turni." % [Carte.DARDI, Carte.A_TERRA_TURNI])
	_body_text("I PACCHETTI ZOMBIE: tre mappe in fila, cinque ondate l'una. Pulita l'ultima si apre un'uscita: chi esce si porta dietro tutto, chi cade perde la roba. Se non esce nessuno si ricomincia dalla prima mappa.")
	_body_text("IL MERCATO: tra una mappa e l'altra ognuno spende i soldi dei morti che ha ammazzato lui. Le carte forti sono tre a mercato, per chi ha ucciso di più. Gli altri si comprano scudo, vita e medicine.")
	_body_text("SOPRAVVIVENZA ZOMBIE: %d orde, un round di pausa tra una e l'altra. Si parte con la pistola: armi, giubbotti e gadget (H e J) si trovano frugando (C), e tante cose si passano al compagno accanto (F). Ogni sparo chiama i morti; se il rumore si riempie arriva l'orda. Un morso sanguina finché non lo si fascia, e chi cade per un morso si rialza dopo %d turni dall'altra parte. Respinta l'ultima orda si scappa." % [Ondate.QUANTE, Zombie.RIALZA])
	_body_text("GUARDIA CONTRO I MORTI: nella SOPRAVVIVENZA chi è in guardia (G) spara al primo morto che si avvicina a tiro davanti a lui, anche se lo vedeva già. Un colpo solo, poi la guardia è finita.")
	_body_text("I MORTI ADDOSSO: chi arriva di corsa spesso ti manca, chi ti è già accanto quasi mai. Un graffio fa solo male; un MORSO infetta, ed è più facile più resti lì. Con PRESA 2 o 3 sei AFFERRATO: 2 caselle in meno e niente corsa, finché non lo abbatti o ti liberi (C, 1 azione).")
	_body_text("INCURSIONE: quattro contro quattro, due stanze e una porta chiusa in mezzo, al meglio di tre manche. Davanti alla porta si apre PIANO (Z, %d azione): chi non la guarda non lo sa. A CALCI (X, %d azione): la sentono tutti, e chi ci sta attaccato dietro ha un'azione in meno. Con una GRANATA: salta, %d danni anche a chi sta dietro. Ognuno ha una granata e un fumogeno. Dopo %d round la manche va a chi ha piu vita." % [Incursione.COSTO, Incursione.COSTO, Incursione.SCOPPIO, Incursione.ROUND])
	_body_text("ESTRAZIONE: da soli o in due, negli Uffici di notte. Cinque operatori uguali con la pistola di servizio: si fruga nei mobili (1 azione), si trova la chiave o il codice vicino al centro, si aprono le quattro uscite e si esce (X, 1 azione). Chi esce vivo porta nell'armadio due armi e tre oggetti, chi resta dentro perde tutto. Le armi lunghe stanno dietro le porte chiuse, col nemico che aspetta. Un fucile ha %d colpi, gli altri si trovano nelle casse militari." % Estrazione.COLPI)
	_body_text("BOTTINO: tre colpi in fila, dal negozietto alla banca. Si cerca la chiave, il codice o la combinazione, oppure si sfonda la porta di dietro, e si esce coi sacchi: al primo sacco suona l'allarme, si aprono le uscite e arrivano i rinforzi. Ne basta uno fuori per aprire il colpo dopo. I soldi restano nel covo: al mercato nero si comprano potenziamenti per operatore, armi e roba. Chi cade perde il sacco e quello che ha addosso, mai i potenziamenti.")
	_body_text("COOPERATIVA: in due nella stessa squadra, sullo stesso computer o online, in ogni modalità. Due operatori a testa e il quinto al computer: ci si alterna, poi tocca al nemico. Il primo che perde un operatore prende il quinto. Nell'Incursione siete in quattro: due e due.")
	_body_text("IN TRE E IN QUATTRO: in tre, in ogni modalità, la squadra va in sei: due operatori a testa e niente computer, e nell'Incursione sono sei anche loro. Nel DEATHMATCH si resta in cinque e ci si sfida fra di voi: in tre uno ha una squadra intera e gli altri due si dividono l'altra, in quattro si gioca due contro due. Chi si divide la squadra ha due operatori a testa, il quinto è del computer. Sullo stesso computer o online, con un codice solo per tutti.")
	_body_text("Vince chi elimina la squadra avversaria, oppure chi ha piu vita totale dopo %d round." % BattagliaCarte.ROUND_MASSIMI)
	_body_text("CONTROLLI\nClic: scegli, muovi, spara, gioca una carta, apri una cassa\nTieni premuto su una casella e trascina: arrivi e guardi da quella parte\nLo stesso partendo dall'operatore scelto: si gira da fermo, 1 azione\nTab o 1-5: cambia operatore\nSpazio: finito con questo soldato, poi fine turno  •  Maiusc+Spazio: finito con tutti\nV: guardati attorno  •  G: guardia  •  R: sopprimi  •  B: benda  •  N: cambia arma\nM: attacca la C4  •  Y: falla saltare  •  K: coltello, o ascia sul legno\nWASD / frecce: sposta la camera\nQ/E o tasto destro: ruota  •  Rotella: zoom\nEsc: pausa")

## Le cose in prova (sviluppatori.gd): finestra semplice, senza disegno proprio.
func _show_sviluppatori() -> void:
	_ritorno_gioca = false
	_open_panel("SVILUPPATORI", "sviluppatori", "Le cose in prova di Luca e Nicholas. Si accendono e si spengono qui")
	var s := Sviluppatori.new(); panel_body.add_child(s); s.cambiata.connect(func(_v: String) -> void: livello.aggiorna())


func _show_options() -> void:
	_ritorno_gioca = false
	_open_panel("OPZIONI", "opzioni", "Volumi, voci, grafica e FPS")
	_button("FPS E GRAFICA", panel_body, impostazioni.apri)
	_body_text("Volume musica")
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.value = Musica.volume * 100.0
	slider.custom_minimum_size = Vector2(460, 36)
	slider.value_changed.connect(func(v: float) -> void: Musica.set_volume(v / 100.0))
	panel_body.add_child(slider)
	_body_text("Volume effetti (spari, passi, radio) — tasto M in partita per mutarli")
	var slider_fx := HSlider.new()
	slider_fx.min_value = 0
	slider_fx.max_value = 100
	slider_fx.value = _ag().volume * 100.0
	slider_fx.custom_minimum_size = Vector2(460, 36)
	slider_fx.value_changed.connect(func(v: float) -> void: _ag().set_volume(v / 100.0))
	slider_fx.drag_ended.connect(func(_c: bool) -> void: _ag().suona("selezione"))
	panel_body.add_child(slider_fx)
	var mute_fx := CheckBox.new()
	mute_fx.text = "Effetti muti"
	mute_fx.button_pressed = _ag().muto
	mute_fx.add_theme_font_size_override("font_size", 20)
	mute_fx.add_theme_color_override("font_color", CHIARO)
	mute_fx.toggled.connect(func(on: bool) -> void: _ag().set_muto(on))
	panel_body.add_child(mute_fx)
	_scelta_voci()
	var mute := CheckBox.new()
	mute.text = "Musica muta"
	mute.button_pressed = Musica.muto
	mute.add_theme_font_size_override("font_size", 20)
	mute.add_theme_color_override("font_color", CHIARO)
	mute.toggled.connect(func(on: bool) -> void: Musica.set_muto(on))
	panel_body.add_child(mute)
	var full := CheckBox.new()
	full.text = "Schermo intero"
	full.button_pressed = Musica.schermo_intero()
	full.add_theme_font_size_override("font_size", 20)
	full.add_theme_color_override("font_color", CHIARO)
	full.toggled.connect(func(on: bool) -> void: Musica.set_schermo_intero(on))
	panel_body.add_child(full)
	_body_text("La canzone del menu sfuma a inizio partita e riprende tornando nel menu. Le scelte restano salvate.")

## In che lingua parlano gli operatori. Appena si sceglie se ne sente uno.
func _scelta_voci() -> void:
	var riga := HBoxContainer.new(); riga.add_theme_constant_override("separation", 14); panel_body.add_child(riga)
	var l := _label("Voci degli operatori", 20, CHIARO, riga); l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var scelta := OptionButton.new(); scelta.name = "Voci"; scelta.add_theme_font_size_override("font_size", 20); scelta.size_flags_horizontal = Control.SIZE_EXPAND_FILL; riga.add_child(scelta)
	var lingue := VociOperatori.LINGUE.keys()
	for k: String in lingue: scelta.add_item(VociOperatori.LINGUE[k])
	scelta.selected = lingue.find(_ag().voci.lingua)
	scelta.item_selected.connect(func(i: int) -> void: _ag().set_voci(lingue[i]); _ag().voci.a_caso())

func _show_credits() -> void:
	_ritorno_gioca = false
	_open_panel("CREDITI", "crediti", "Chi ha fatto il gioco")
	_body_text("WAR OR DEATH\nUn gioco di Nicholas & Luca.")
	_body_text("Design e decisioni: Nicholas e Luca.\nPrototipo e mappa: Luca.\nRegole, vista e integrazione: squadra IA (Claude, Kael) con Nicholas e Luca.")
	_body_text("Musica menu: “Before the Iron Gates”\nSopravvivenza Zombie: “Under the Weight of Concrete” e “Cold Steel Corridors”, in rotazione.\nCanzoni di Nicholas.")
	for t in CreditiAudio.testi(): _body_text(t)
	_body_text("Fatto con Godot. Obiettivo: Steam.")


## DeathMatch e Cooperativa Locale passano dalla scelta della mappa:
## click su una carta (o CASUALE), poi si sceglie la squadra e si parte.
func _apri_selezione(modo: String) -> void:
	_modo_partenza = modo; _conta()
	panel.visible = false
	selezione.apri({"deathmatch": "DEATHMATCH  ·  tu contro il computer", "deathmatch_online": "DEATHMATCH ONLINE  ·  uno contro l'altro" if _persone < 3 else "DEATHMATCH ONLINE  ·  a squadre", "deathmatch_locale": "DEATHMATCH FRA VOI  ·  a squadre", "coop_online": "COOPERATIVA ONLINE  ·  insieme contro il computer"}.get(modo, "COOPERATIVA LOCALE  ·  in due contro il computer" if _persone < 3 else "COOPERATIVA LOCALE  ·  in tre contro il computer"))


## In due, prima di partire si decide chi comanda chi. Online lo fa chi ospita.
func _parti() -> void:
	if _modo_partenza == "deathmatch_locale": _parti_squadre(); return
	if _in_coppia() == "": _via(); return
	var due: Array[String] = ["Tu", "Compagno"]; if _persone > 2: due = ["Tu", "Compagno 1", "Compagno 2"]   # dentro un "if ... else" la lista perde il tipo e la finestra non si apre
	if _in_coppia() == "locale": due = _nomi_coop
	divisione.spedizione = _modo_partenza in CON_CASA; divisione.di_chi = ""; divisione.colori = []
	divisione.apri(Libreria.mia(Incursione.posti()) if _modo_partenza == "incursione" else (Estrazione.ASPETTI.slice(0, Battle.IN_SQUADRA) if divisione.spedizione else Libreria.mia()), due, Musica.divisi, ("VESTITE LA SQUADRA" if divisione.spedizione else "INIZIA") if _in_coppia() == "locale" else ("TORNA ALLA STANZA" if _in_lobby() else "APRI LA STANZA"))


## DeathMatch fra voi, sullo stesso computer: la squadra dei blu, quella dei rossi, e poi chi comanda chi dove si e in due.
func _parti_squadre() -> void:
	if _blu.is_empty(): _blu = Libreria.blu.duplicate(); _apri_squadra(_titolo_squadra(1)); return
	Musica.rossi = Libreria.blu.duplicate(); Libreria.scegli(_blu); _blu = []
	_dividi(0 if _persone > 3 else 1)
func _dividi(t: int) -> void:
	var chi := Giocatori.di_squadra(Giocatori.lati_soliti(_persone), t); var due: Array[String] = []
	for i: int in chi: due.append(_nomi_coop[i])
	divisione.spedizione = false; divisione.di_chi = ["SQUADRA BLU", "SQUADRA ROSSA"][t]; divisione.colori = chi.map(Giocatori.colore)
	divisione.apri([Libreria.blu, Musica.rossi][t], due, [Musica.divisi, Musica.divisi_rossi][t], "AVANTI" if t == 0 else "INIZIA")
func _divisa(d: Array) -> void:
	if divisione.di_chi == "SQUADRA BLU": Musica.divisi = d; _dividi(1); return
	if divisione.di_chi == "SQUADRA ROSSA": Musica.divisi_rossi = d
	else: Musica.divisi = d
	_via()
func _titolo_squadra(t: int) -> String: return "DEATHMATCH FRA VOI  ·  " + Lingua.t(["SQUADRA BLU", "SQUADRA ROSSA"][t]) + "  ·  " + " e ".join(Giocatori.di_squadra(Giocatori.lati_soliti(_persone), t).map(func(i: int) -> String: return _nomi_coop[i]))
## Dall'altra parte ci sono persone: l'avversario non si sceglie.
func _dm_fra_persone() -> bool: return _modo_partenza in ["deathmatch_online", "deathmatch_locale"]
func _siamo(n: int) -> void: _persone = n; _conta()
## Quanti operatori porta la squadra, per quanti si e e per quello che si gioca.
func _conta() -> void: Giocatori.imposta(_persone, _modo_partenza.begins_with("deathmatch"))


func _via() -> void:
	if _modo_partenza == "deathmatch_online": _apri_stanza("deathmatch", true); return
	if _in_coppia() == "online": _apri_stanza("coop", true); return
	var rete := get_node_or_null("/root/ReteOnline")
	if rete != null: rete.chiudi(); Amici.di(rete).gioca_solo = true; Amici.di(rete)._dico_dove_sono()
	Musica.in_due = _in_coppia() != ""; Musica.nomi = _nomi_coop; Musica.a_squadre = false; Giocatori.imposta(_persone if Musica.in_due else 1)
	match _modo_partenza:
		"deathmatch_locale": Musica.vai_squadre(_nomi_coop)
		"coop": Musica.vai_coop(_nomi_coop)
		"zombie": Musica.vai_zombie()
		"difendi": Musica.vai_difendi()
		"incursione": Musica.vai_incursione()
		"estrazione", "bottino": _apri_armadio()
		_: Musica.vai_partita(true)


## "" da soli, "locale" sullo stesso computer, "online".
func _in_coppia() -> String: return {"coop": "locale", "coop_online": "online", "deathmatch": "", "deathmatch_online": "", "deathmatch_locale": "locale"}.get(_modo_partenza, _coppia)


## Zombie, Difendi o Muori e Incursione: prima in quanti si e, poi il giro di sempre (interfaccia/scelta_giocatori.gd).
func _chiedi_quanti(modo: String, titolo: String) -> void:
	_modo_partenza = modo; _coppia = ""; panel.visible = false; radio.visible = false; giocatori.apri(titolo, _persone, modo == "deathmatch_locale")


func _quanti(come: String) -> void:
	_coppia = {"locale": "locale", "crea": "online"}.get(come, ""); var fra_voi := _modo_partenza == "deathmatch_locale"; _siamo(1 if come == "solo" else giocatori.persone)
	match come:
		"locale": nomi.apri(_persone, fra_voi)
		"unisciti": radio.visible = true; _apri_stanza("deathmatch" if fra_voi else "coop", false)
		"crea" when fra_voi: _online_crea = true; _apri_selezione("deathmatch_online")
		_: _prepara()


func _apri_notte() -> void: notte.online = _coppia == "online"; notte.apri(_titolo_modo())


## Il viaggio ripreso ha gia la sua squadra.
func _notte_scelta(id: String) -> void:
	Campagna.corrente = Campagna.lasciato() if id == "ripresa" else {}
	if id == "ripresa": _parti()
	else: _apri_squadra("SOPRAVVIVENZA ZOMBIE  ·  " + CampiZombie.nome(id), false)


func _indietro_da_squadra() -> void:
	if _modo_partenza in ["zombie", "difendi"]: return
	if _modo_partenza == "deathmatch_locale" and not _blu.is_empty(): Libreria.scegli(_blu); _blu = []; _apri_squadra(_titolo_squadra(0))
	elif _dm_fra_persone(): selezione.apri(selezione._modo.text)
	else: avversario.apri(_titolo_partenza())


func _torna_da_squadra() -> void:
	if _modo_partenza == "zombie": _apri_notte()
	elif _modo_partenza == "difendi": _torna_ai_giocatori()


func _torna_ai_giocatori() -> void: giocatori.apri(_titolo_modo(), maxi(2, _persone), _modo_partenza == "deathmatch_locale")
func _titolo_modo(modo := _modo_partenza) -> String: return {"zombie": "SOPRAVVIVENZA ZOMBIE  ·  " + ("una notte, dieci orde" if _coppia == "online" else "tre mappe in fila"), "difendi": "DIFENDI O MUORI  ·  Avamposto", "deathmatch_locale": "DEATHMATCH  ·  in tre o in quattro, fra di voi", "incursione": "INCURSIONE  ·  quattro contro quattro" if _persone < 3 else "INCURSIONE  ·  sei contro sei", "estrazione": "ESTRAZIONE  ·  Uffici di notte", "bottino": "BOTTINO  ·  il covo e tre colpi in fila"}.get(modo, "")
func _prepara() -> void:
	if _modo_partenza in CON_CASA:
		if _coppia == "online": _scegli_missione()
		else: _parti()
	elif _modo_partenza == "incursione": avversario.apri(_titolo_partenza())
	elif _modo_partenza == "zombie": _apri_notte()
	elif _modo_partenza == "deathmatch_locale": _blu = []; _apri_selezione(_modo_partenza)
	else: _apri_squadra(_titolo_modo(), false)


func _torna_da_selezione() -> void:
	first_btn.grab_focus()

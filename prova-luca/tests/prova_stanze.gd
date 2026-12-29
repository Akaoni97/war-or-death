extends SceneTree
## Ogni stanza online porta nel suo gioco (Nicholas, 28/12/2026: l'Estrazione finiva in Sopravvivenza Zombie). Si preme come chi gioca, dal menu vero:
## stanza nuova, stanza aperta da AMICI, gioco cambiato in stanza, chi si unisce, e la scena che si apre alla fine.
const SCENE := {"zombie": "partita_zombie", "difendi": "partita_difendi", "incursione": "partita_incursione", "estrazione": "partita_estrazione", "bottino": "partita_banca", "coop": "partita_coop", "dm": "partita"}
const VOCI := {"zombie": "Sopravvivenza zombie", "difendi": "Difendi o Muori", "incursione": "Incursione", "estrazione": "Estrazione", "bottino": "Bottino", "coop": "Cooperativa", "dm": "DeathMatch, uno contro l'altro"}
var bad := 0; var menu: Node; var rete: Node; var musica: Node


func _init() -> void: _run()
func ok(n: String, b: bool) -> void:
	print(("OK      " if b else "ERRORE  ") + n); if not b: bad += 1
func premi(testo: String) -> void:
	for n: Button in menu.panel_body.find_children("*", "Button", true, false): if n.text == testo and not n.is_queued_for_deletion(): n.pressed.emit(); return
	ok("manca il tasto " + testo, false)


## Dalla modalita scelta fino alla stanza, passando dalle finestre che si aprono davvero.
func fino_alla_stanza(come: String) -> void:
	for k in 8:
		await process_frame
		if menu.stanza.visible:
			for i in 60:   # nella build girano tre prove insieme: se un'altra tiene la porta si aspetta che la lasci
				if rete.attivo: return
				await create_timer(0.5).timeout; menu.stanza._crea()
			return
		if menu.notte.visible: menu.notte._scegli("presidio")
		elif menu.selezione.visible: menu.selezione.visible = false; Mappa.imposta_scelta("uffici"); menu.selezione.scelta.emit("uffici")
		elif menu.avversario.visible: menu.avversario.visible = false; menu.avversario.scelta.emit("swat")
		elif menu.squadra.visible: menu.squadra.visible = false; menu.squadra.pronta.emit()
		elif menu.divisione.visible: menu.divisione.inizia.pressed.emit()
		elif menu.spedizione.visible: menu.spedizione._storia(0); menu.spedizione.inizia.pressed.emit()
		elif menu.covo.visible: menu.covo._storia(0); menu.covo.inizia.pressed.emit()


func controlla(come: String, da: String) -> void:
	var c: Dictionary = rete.config; var gioco: String = {"coop": "", "dm": ""}.get(come, come)
	ok("%s, %s: la stanza e sua" % [come, da], menu.stanza.visible and rete.host and rete.modo == ("deathmatch" if come == "dm" else "coop") and c.get("gioco") == gioco)
	ok("   il titolo lo dice", StanzaOnline.TITOLI.get(menu.stanza._gioco(), "COOPERATIVA") == {"zombie": "SOPRAVVIVENZA ZOMBIE", "difendi": "DIFENDI O MUORI", "incursione": "INCURSIONE", "estrazione": "ESTRAZIONE", "bottino": "BOTTINO"}.get(come, "COOPERATIVA") and menu.stanza.modo == rete.modo)
	if come in ["estrazione", "bottino"]: ok("   e la missione e quella scelta", Rapine.e_un_colpo(Estrazione.dove(c.get("storia", ""))) == (come == "bottino") and c.get("storia", "") != "")
	# chi si unisce la vede uguale, anche se era partito da un altro gioco
	var suo := StanzaOnline.new(); var r: Node = load("res://online/rete.gd").new(); r.relay_url = ""; root.add_child(r); suo.rete = r; root.add_child(suo); suo.apri("coop", false, {"gioco": "zombie", "campo": "presidio"})
	r.attivo = true; r.host = false; r.giocatore = 1; r._rpc_benvenuto({"modo": rete.modo, "nomi": ["Anna", "Bruno"], "config": c.duplicate(true)}); await process_frame
	ok("   chi si unisce da Zombie vede lo stesso gioco", suo.modo == rete.modo and suo._gioco() == gioco); suo.free(); r.free()


## La scena che si apre col tasto AVVIA, con la configurazione vera che parte.
func parte(come: String) -> void:
	Mappa.imposta_scelta("favela")   # guardata dopo e mai confermata: non deve contare
	var c := {}; var prendi := func(d: Dictionary) -> void: c.merge(d, true)
	rete.partita_da_avviare.connect(prendi); rete.connesso = true; rete._pronti = [true, true]; menu._avvia_online(); rete.partita_da_avviare.disconnect(prendi)
	for k in 200:
		await process_frame
		if current_scene != null and current_scene != menu and current_scene.is_node_ready(): break
	var file := current_scene.scene_file_path.get_file().get_basename() if current_scene != null else "?"
	ok("   AVVIA apre %s (%s)" % [SCENE[come], file], file == SCENE[come] and not c.is_empty())
	if come == "coop": ok("   sulla mappa scritta nella stanza", c.get("mappa") == "uffici")


func nuovo_menu() -> void:
	if rete.attivo: rete.chiudi()
	rete.connesso = false; rete.avviata = false; musica.in_stanza = false; Porte.spente = false
	change_scene_to_file("res://interfaccia/menu.tscn")
	for k in 200:
		await process_frame
		if current_scene != null and current_scene.scene_file_path.ends_with("menu.tscn") and current_scene.is_node_ready(): break
	menu = current_scene; rete.relay_url = ""; await process_frame


func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_stanze.cfg"; Mappa.file = "user://prova_stanze.cfg"; IntroAvvio.gia_vista = true
	rete = root.get_node("ReteOnline"); musica = root.get_node("Musica"); rete.relay_url = ""
	var a := OS.get_cmdline_user_args(); var quali: Array = SCENE.keys() if a.is_empty() else a
	for come: String in quali:
		await nuovo_menu()
		# 1. aperta da AMICI: prima si sceglie il gioco, e intanto si stava guardando un'altra modalita
		menu._modo_partenza = "zombie" if come != "zombie" else "estrazione"
		menu.schermata_amici.crea_richiesta.emit(); await process_frame; ok("%s: da AMICI si chiede a che gioco" % come, menu.panel.visible and not menu.stanza.visible and not rete.attivo)
		premi(VOCI[come]); await fino_alla_stanza(come); await controlla(come, "da AMICI")
		# 2. in stanza si passa a un altro gioco e poi si torna a questo
		var altro := "difendi" if come != "difendi" else "zombie"
		menu.stanza.gioco_da_cambiare.emit(); await process_frame; premi(VOCI[altro]); await fino_alla_stanza(altro); await controlla(altro, "gioco cambiato")
		menu.stanza.gioco_da_cambiare.emit(); await process_frame; premi(VOCI[come]); await fino_alla_stanza(come); await controlla(come, "tornati a questo")
		await parte(come)
		# 3. dalla sua voce del menu: CREA STANZA
		await nuovo_menu()
		if come in ["coop", "dm"]: menu._apri_selezione("coop_online" if come == "coop" else "deathmatch_online")
		else: menu._chiedi_quanti(come, ""); menu.giocatori.tasti.crea.pressed.emit()
		await fino_alla_stanza(come); await controlla(come, "dal menu"); await parte(come)
	if rete.attivo: rete.chiudi()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_stanze.cfg")); print("ERRORI %d" % bad); quit(bad)

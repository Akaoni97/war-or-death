extends "res://partita/partita_spedizione.gd"
## ESTRAZIONE (idea di Luca, 25/12/2026), la partita. Regole: carte/battaglia_estrazione.gd. Numeri e posti: carte/estrazione.gd. Armadio: carte/armadio.gd.
## Sotto c'e il gioco di sempre: qui cambiano nomi, bottino, porte, chiave, uscite, fine partita. L'equipaggiamento lo prepara interfaccia/preparazione_estrazione.gd. In due: partita_spedizione.gd.

var MIEI_E: Array = ["chiave", "estratto", "sveglia", "pulito"]
const ESCE := Color(0.35, 1.0, 0.55)

static var prossima := {}                    # {armadio, equip, storia}: lo lascia pronto la preparazione. Vuoto = si parte con le pistole di servizio e niente armadio
var vista_e := EstrazioneVista.new()
var preparazione := _nuova_preparazione()
var esci := Button.new()
var armadio: Armadio                         # null nelle prove: allora non si salva niente
var _uscito := {}                            # operatore -> nome dell'uscita, quando si e visto uscire
var _storia_scelta := ""
var _portato: Array = []                     # com'erano vestiti alla partenza, per il riepilogo


func _es() -> BattagliaEstrazione: return battle as BattagliaEstrazione


func _init() -> void:
	NAMES = Estrazione.NOMI; modo = "Estrazione"
	map.free(); Estrazione.usa(_luogo()); map = Estrazione.mappa(_luogo())


## Che posto e questa scena: la Banca ha la sua (partita_banca.gd).
func _luogo() -> String: return "uffici"
func _storie() -> Array: return (Estrazione.STORIE + Rapine.FILA).filter(func(s: Dictionary) -> bool: return s.get("luogo", "uffici") == _luogo())


func _ready() -> void:
	add_child(vista_e)
	var musica := get_node_or_null("/root/Musica")
	if musica != null: musica.mappa_fissa = _luogo()
	super()
	if battle == null: _torna_armadio()   # scena aperta da sola, senza passare dal menu


func _online_squadre() -> Array: return [Estrazione.ASPETTI.slice(0, Battle.IN_SQUADRA), [Unit.Role.ASSAULT, Unit.Role.SHADOW, Unit.Role.SNIPER, Unit.Role.HEAVY, Unit.Role.ASSAULT, Unit.Role.HEAVY].slice(0, Battle.IN_SQUADRA)]
func _online_armi() -> Array: return range(2).map(func(_t: int) -> Array: return range(Battle.IN_SQUADRA).map(func(_i: int) -> String: return ""))
func _trovabili() -> Array[String]: return Estrazione.bottino_armi()


## Come la Sopravvivenza zombie: la partita normale prepara la scena, poi si rifanno battaglia e pezzi.
func start(_vs_cpu: bool) -> void:
	_in_campo = false; var prima := Sorteggio.attivo; Sorteggio.attivo = false; super(true); Sorteggio.attivo = prima; busy = true
	armadio = prossima.get("armadio"); var equip: Array = prossima.get("equip", []); _storia_scelta = prossima.get("storia", _storie().pick_random().id); prossima = {}
	if _online(): armadio = _casa(); _storia_scelta = str(_online_config().get("storia", ""))
	if Estrazione.dove(_storia_scelta) != _luogo(): _storia_scelta = _storie()[0].id if _online() else _storie().pick_random().id
	if _online(): await _vestizione(); return
	_schiera(randi(), equip); _si_entra()


## Mette in campo battaglia e pezzi. Senza guardare niente: la usa anche chi rientra online.
func _schiera(seme: int, equip: Array) -> void:
	for p in pieces: p.queue_free()
	pieces.clear(); scudi.clear(); _uscito.clear(); _indietro.clear(); _portato = equip; _in_campo = true
	battle = BattagliaEstrazione.crea(tavola_pulita, map.partenze[0], seme, _storia_scelta, _portato); map.board = battle.board; Inizio.corto(_b()); cpu = CpuEstrazione.new()
	_es().trovabili = _trovabili(); round_max = 0; cronaca = Cronaca.new(battle.units.size())
	var mats := [map.make_material(Mappa.BLUE, 0.16), map.make_material(Mappa.RED, 0.30, true)]
	for u: UnitaCarte in battle.units:
		var p := _nuova_pedina(); add_child(p); p.setup(u, mats[u.team], [Mappa.BLUE, Mappa.RED][u.team]); p.rest(map.board); p.espelle.connect(_bossoli.bind(p)); p.hp = u.hp; p.visible = u.arrivato; pieces.append(p); scudi.append(0)
	_ag().armi.carica(pieces.map(func(p: Pedina) -> String: return p.voce.suono)); FotoArma.prepara(Estrazione.bottino_armi())
	_svelati.clear(); _aprendo = BattagliaTattica.NESSUNA; _cassette(); vista_e.prepara(_es().storia); terreno.pulisci()
	for c in segni: segni[c].visible = true; apertura.colora(c, _anello(c))


func _si_entra() -> void:
	cover.visible = false; busy = false; selected = -1; _show_side(true); _allinea(); _select_next(); _si_parte()
	_avvisa(_es().storia.titolo + ": " + _compito())
	if in_due: _tocca_a()


## Il Bottino (partita_banca.gd) ha il Covo: un altro armadio, coi soldi e i potenziamenti.
func _nuova_preparazione() -> PreparazioneEstrazione: return PreparazioneEstrazione.new()
func _casa() -> Armadio: return Armadio.apri(armadio.proprietario if armadio != null else "casa")
func _nome_casa() -> String: return "Il Comando"
func _torna_a_casa() -> String: return "Abbandona e torna al Comando"
func _armadio_di_casa() -> Armadio: return armadio
func _comando() -> PreparazioneEstrazione: return preparazione


## Chi rientra trova le uscite, chi e fuori e la chiave come stanno adesso.
func _segna_tutto() -> void:
	for u: UnitaEstrazione in _es().usciti(): pieces[u.id].visible = false; pieces[u.id].hp = 0; _uscito[u.id] = Estrazione.USCITE[maxi(0, BattagliaEstrazione.uscita_su(u.cell))].nome
	if _es().chiave: vista_e.presa()
	if _es().aperte(): vista_e.apri()
	_terreno()


func _compito() -> String: return "trovate " + ("i codici" if _es().storia.codici else "la chiave") + " e uscite"


## Sui mobili del pronto soccorso c'e la cassetta vera, come nelle altre modalita: la cornice a terra ce l'hanno gia.
func _cassette() -> void:
	var dove := {}
	for c: Vector2i in Estrazione.POSTI: if Estrazione.POSTI[c] == Estrazione.Genere.CURA: dove[c] = Punti.BENDE
	punti_vista.posa(map, dove, _modello)
	for c in punti_vista.cose: punti_vista.cose[c].get_node("anello").visible = false


## I dieci pezzi della partita di sotto bastano: il cane qui non esiste.
func _altri_pezzi() -> void: _ar().trovabili = _trovabili()


# --- comandi

func _mio_speciale() -> bool: return false
func _puo_uscire() -> bool: return _es() != null and _my_turn() and _scelto() != null and _es().puo_estrarre(_scelto())


func _esce() -> void:
	if not _puo_uscire(): return
	_annulla(); in_uso = -1; sopprime = false; _scelta_aperta = false; _ag().ui_click(); await _act({type = "estrai", unit = selected})


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_X and not cover.visible: _esce(); return
	super(ev)


func _gesto(a: Dictionary) -> void: if a.type != "estrai": super(a)


# --- cosa succede

func _play(events: Array[Dictionary]) -> void:
	var g := game; var resto: Array[Dictionary] = []
	for e in events:
		if e.type not in MIEI_E: resto.append(e); continue
		if not resto.is_empty(): await super(resto); resto = []
		if g != game: return
		await _succede(e)
		if g != game: return
	if not resto.is_empty() or events.is_empty(): await super(resto)
	elif g == game: _versi(); _fog(); _ricorda(); _terreno()


func _succede(e: Dictionary) -> void:
	match e.type:
		"chiave":
			var d := Mappa.at(e.to); _ag().suona("equipaggiamento", d, rig.goal); vista_e.apri(); effetti.onda(d, ESCE, 2.4, 0.6); _pop(d, _es().storia.cosa, EstrazioneVista.ORO); _avvisa(_es().storia.trovato); await _aspetta(1.0)
		"estratto":
			var p := pieces[e.unit]; var nome: String = Estrazione.USCITE[e.uscita].nome; _uscito[e.unit] = nome; rig.look(p.position); _ag().suona("radio_click"); effetti.aura(p.position, ESCE); effetti.onda(p.position, ESCE, 1.4, 0.5); _pop(p.position, "È FUORI", ESCE)
			_avvisa("%s è uscito da: %s" % [NAMES[p.ruolo], nome.to_lower()]); await _aspetta(0.8); p.visible = false; p.hp = 0; _fog()
		"sveglia":
			var visti: Array = e.chi.filter(func(id: int) -> bool: return pieces[id].visible)
			if not visti.is_empty(): _pop(pieces[visti[0]].position + Vector3(0, 0.4, 0), "VI HANNO SENTITI", ROSSO); await _aspetta(0.35)
		"pulito": if not e.ancora: _avvisa("Nemici finiti. Adesso prendete il resto e uscite"); await _aspetta(0.6)


func _nuovo(e: Dictionary, seen: bool) -> void:
	_porta_giu = e.type in ["force", "broken"]; await super(e, seen); _porta_giu = false

var _porta_giu := false
func _pop(p: Vector3, s: String, c: Color) -> void: super(p, "PORTA SFONDATA" if _porta_giu and s == "BARRICATA GIÙ" else s, c)


## Distributore, chiave e roba da mangiare non hanno un coperchio: ci si fruga dentro e basta.
func _apri_cassa(e: Dictionary) -> void:
	if e.to != _es().storia.cella and _es().genere_di(e.to) != Estrazione.Genere.SPUNTINO: await super(e); return
	rig.look(Mappa.at(e.to)); pieces[e.unit].fruga(); _ag().suona("cassa", Mappa.at(e.to), rig.goal); await _aspetta(0.55)


## Le carte e le armi che girano sono solo quelle che quel mobile puo dare.
func _possibili(id: int) -> Array: var v := _voce(_aprendo).get("carte", []) as Array; return v if not v.is_empty() else [id]
func _armi_possibili() -> Array: return _voce(_aprendo).get("armi", []).map(CartaVista.di_arma)
func _applica(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a)
	if a.get("type") == "search": _in_giro = _armi_possibili()
	return ev


func _voce(c: Vector2i) -> Dictionary: return Estrazione.GENERI[Estrazione.POSTI[c]] if Estrazione.POSTI.has(c) else {}


## Quella che lascia il posto in mano, e cosa farsene di quella trovata.
func _con_cosa(e: Dictionary, u: UnitaCarte) -> String:
	if e.fondina: return ""
	return u.altra if u.altra != "" else (u.pistola if _es().ha_fucile(u) else Estrazione.SERVIZIO)


func _nota_trovata(e: Dictionary, u: UnitaCarte, sua: String) -> String:
	if e.fondina: return "Nella fondina, al posto di quella di servizio. N la tira fuori: non finisce mai i colpi."
	var chi: String = NAMES[u.role].to_upper()
	if Munizioni.lunga(e.quale): return "In mano a %s, con %d colpi in più. %s resta addosso: N cambia arma, gratis." % [chi, Estrazione.COLPI, Armeria.ARMI[sua].nome]
	return "In mano a %s. Non finisce mai i colpi." % chi + ("" if u.altra == "" else " %s resta addosso: N cambia arma, gratis." % Armeria.ARMI[sua].nome)


# --- cosa si vede

static var _anelli := {}
static func _anello(c: Vector2i) -> StandardMaterial3D:
	var g: int = Estrazione.POSTI.get(c, 0)
	if not _anelli.has(g): _anelli[g] = Pedina.glow(Estrazione.GENERI[g].colore, 0.85)
	return _anelli[g]


## Le porte chiuse hanno il loro modello al posto della barricata.
func _altre_cose(v: Dictionary) -> void:
	super(v)
	for k: Array in v.keys(): if k[0] == "barricata": v[k][0] = vista_e.porta


func _refresh() -> void:
	super(); var b := _es()
	if b == null: return
	if tasti.size() > TELECAMERA: tasti[TELECAMERA].visible = false
	esci.visible = b.aperte() and not cover.visible; esci.disabled = not _puo_uscire(); esci.queue_redraw()
	for c in segni: if not b.vuote_note[viewer].has(c): segni[c].material_override = _anello(c)
	for c in punti_vista.cose: punti_vista.mostra(c, not b.vuote_note[viewer].has(c))
	var u := _scelto(); stato_mano.text = "TASCHE DI %s  %d/%d" % [NAMES[u.role].to_upper(), u.mano.size(), (u as UnitaEstrazione).tasche()] if u != null and u.team == viewer else ""
	if u == null or u.team != viewer or not _my_turn() or in_uso >= 0 or sopprime: return
	var a := _azione(hover)
	if a.get("type", "") == "force": info.text = "SFONDA LA PORTA: %d azione. Dietro può esserci qualcuno che aspetta" % Estrazione.SFONDA
	elif _foe(hover) != null: return
	elif b.casse.has(hover) and hover == b.storia.cella: info.text = "%s: %s" % [b.storia.cosa, "fatto, %s" % _dice_apre(true) if b.chiave else ("1 azione, %s" % _dice_apre(false) if a.get("type", "") == "search" else "vai accanto: %s" % _dice_apre(false))]
	elif b.casse.has(hover): info.text = _spiega_mobile(b, u, hover, a)
	elif BattagliaEstrazione.uscita_su(hover) >= 0: info.text = "%s: %s" % [Estrazione.USCITE[BattagliaEstrazione.uscita_su(hover)].nome, "aperta. Arrivaci e premi ESCI, 1 azione" if b.aperte() else "chiusa. " + _cosa_serve()]


func _cosa_serve() -> String: return "Prima serve " + ("il codice" if _es().storia.codici else "la chiave")
func _dice_apre(fatto: bool) -> String: return "le uscite sono aperte" if fatto else "apre tutte le uscite"


func _spiega_mobile(b: BattagliaEstrazione, u: UnitaCarte, c: Vector2i, a: Dictionary) -> String:
	var v := _voce(c); var tav := map.board as TavolaCarte; var coda := "   " + _riparo(tav.rompibili[c]) if tav.rompibili.has(c) else ""
	if b.vuote_note[viewer].has(c): return "%s: vuoto%s" % [v.nome, coda]
	var piene := b.genere_di(c) == Estrazione.Genere.MUNIZIONI and b.pieno(u)
	if a.get("type", "") == "search": return "FRUGA, 1 azione   ·   %s: %s" % [v.nome, "tasche piene, prende solo i colpi di fucile (%d)" % mini(Munizioni.CASSA, Munizioni.MASSIMO - u.caricatore) if piene else v.dentro]
	var no := b.perche_no(u, c); return "%s: %s   ·   %s%s" % [v.nome, v.dentro, no if no != "" else "vai accanto", coda]


func _spiega_punto(_b: BattagliaPunti, _c: Vector2i) -> void: pass


func _cartello(c: Vector2i, vuota: bool) -> void:
	var b := _es()
	if b == null or (c == b.storia.cella and b.chiave): return
	var dove := Mappa.at(c) + Vector3(0, 1.0, 0)
	if rig.cam.is_position_behind(dove): return
	if c == b.storia.cella: _scritta(b.storia.cosa, rig.cam.unproject_position(dove + Vector3(0, 0.55, 0)), EstrazioneVista.SCHERMO if b.storia.codici else EstrazioneVista.ORO, 15)
	elif Estrazione.POSTI.has(c): _scritta("VUOTO" if vuota else _voce(c).nome, rig.cam.unproject_position(dove), Color(0.55, 0.57, 0.6) if vuota else _voce(c).colore, 12)


func _draw_over() -> void:
	super(); var b := _es()
	if b == null or cover.visible or decisivo.attivo or apertura.attiva or scudi.size() < pieces.size(): return
	for x in Estrazione.USCITE:
		var d: Vector3 = (Mappa.at(x.celle[0]) + Mappa.at(x.celle[1])) / 2 + Vector3(0, 0.9, 0)
		if not rig.cam.is_position_behind(d): _scritta(x.nome + ("" if b.aperte() else " · CHIUSO"), rig.cam.unproject_position(d), ESCE if b.aperte() else EstrazioneVista.CHIUSA, 14 if b.aperte() else 12)
	for p in Estrazione.PORTE:
		var d: Vector3 = (Mappa.at(p[0]) + Mappa.at(p[1])) / 2 + Vector3(0, 1.1, 0)
		if b.board.has_wall(p[0], p[1]) and not rig.cam.is_position_behind(d): _scritta("PORTA CHIUSA", rig.cam.unproject_position(d), GIALLO, 11)


func _scheda(x: Unit) -> Dictionary:
	var d := super(x); var u := x as UnitaEstrazione
	if u == null: return d
	d.vita_max = u.max_hp
	if u.uscito: d.nota = "FUORI"; d.nota_colore = ESCE; d.velo = true; return d
	if not u.is_alive(): d.nota = "PERSO"; d.nota_colore = Stile.POCA; return d
	d.nota = ""   # niente dardi, telecamere e ordini: solo quello che gli sta succedendo
	if u.sangue > 0: d.nota = "SANGUINA %d" % u.sangue; d.nota_colore = Stile.POCA
	elif u.guardia: d.nota = "GUARDIA"; d.nota_colore = GIALLO
	elif u.reazione != Reazione.NIENTE: d.nota = "PRONTO: " + MODI[u.reazione][0]; d.nota_colore = RIFLESSI
	elif u.scudo > 0: d.nota = "SCUDO %d" % u.scudo; d.nota_colore = Stile.AZIONE
	elif u.giubbotto > 0: d.nota = "GIUBBOTTO %d" % _giubbotto(u); d.nota_colore = Stile.AZIONE
	return d


## In coda chi e uscito e a posto, non e un morto.
func _dati_turno() -> Dictionary:
	var d := super()
	if _es() != null: for i in d.coda.size(): if (battle.units[i] as UnitaEstrazione).uscito: d.coda[i].stato = "fatto"
	return d


func _testo_turno() -> Array:
	var t := super()
	if _es() != null: t[1] = "uscite aperte: %d fuori" % _es().usciti().size() if _es().chiave else ("trovate i codici" if _es().storia.codici else "trovate la chiave")
	return t


# --- interfaccia

func _build_ui() -> void:
	super(); barra.visible = false
	var r := _posto_tasto(5); _bottone(esci, r, _esce, func() -> void: _targa(esci, "ESCI", "X", ESCE, false), _spiega_esci); esci.visible = false
	cover.add_child(preparazione); preparazione.pronta.connect(_riparte); preparazione.pronto.connect(_sono_pronto); preparazione.indietro.connect(_dall_armadio); ui.move_child(cover, -1)


## Un'altra spedizione: nello stesso posto si ricomincia, se no si cambia scena.
func _riparte() -> void:
	if _online(): return   # ci pensa partita_spedizione.gd
	if Estrazione.dove(prossima.get("storia", "")) == _luogo(): start(true)
	else: get_node("/root/Musica").vai_estrazione()


func _spiega_esci() -> void:
	_ag().ui_hover(); info.visible = true; info.text = "ESCI: 1 azione, da un'uscita aperta. L'operatore è salvo e tiene tutto quello che ha addosso"


# --- fine

## Se si lascia a meta, quello che era in spedizione e perso: lo si dice prima.
func _abbandona() -> void:
	if _online() and not _rete().connesso: return   # e l'altro che se n'e andato: al prossimo Comando quello che era partito torna a casa
	if armadio != null and _es() != null and not battle.is_over: armadio.rientra(_es().esiti())


func _finish() -> void:
	busy = true; _refresh(); _ag().ambiente_ferma(); var fuori := _es().usciti().size(); _ag().suona("vittoria" if fuori > 0 else "sconfitta"); _annuncia_fine(1 if fuori > 0 else 2)
	if armadio != null: armadio.rientra(_es().esiti())
	if get_node_or_null("/root/Musica"): get_node("/root/Musica").in_menu()
	_registra(1 if fuori > 0 else -1)
	_menu("SIETE FUORI" if fuori == Battle.IN_SQUADRA else ("FUORI IN %d" % fuori if fuori > 1 else ("NE È USCITO UNO" if fuori == 1 else "NESSUNO È TORNATO")), "Chi è uscito tiene quello che ha addosso. Il resto è rimasto dentro." if fuori > 0 else "Tutto quello che avevate portato è perso. Le pistole di servizio ci sono sempre.")
	_poi_lo_sblocco()


func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	super(head, "Se esci adesso, quello che i tuoi hanno addosso è perso. Si salva solo chi è già fuori." if resume and sub == "" else sub, resume, swap)


## I pulsanti delle altre modalita che qui non hanno senso spariscono; quelli che chiudono la partita prima fanno i conti con l'armadio.
func _button(t: String, f: Callable) -> void:
	if t.begins_with("Mappa:") or t.begins_with("Cambia"): return
	if t.begins_with("Ricomincia"): super(_torna_a_casa(), func() -> void: _abbandona(); _torna_armadio()); return
	if t == "Rigioca" or t == modo: super(_nome_casa(), _torna_armadio); return
	super(t, func() -> void: _abbandona(); f.call()) if t in ["Menu", "Menu principale", "Esci"] else super(t, f)


## A spedizione finita si vede chi scende dal mezzo; se la si e abbandonata no.
func _torna_armadio() -> void: preparazione.apri(_casa(), armadio != null and battle != null and battle.is_over, _due())


## INDIETRO dall'armadio: a partita finita si torna al riepilogo; se la si e abbandonata non c'e piu niente da riprendere.
func _dall_armadio() -> void: if battle != null and (not battle.is_over or not _in_campo): get_node("/root/Musica").torna_menu()


## Uno per uno: chi e uscito, da dove, e con che cosa.
func _riepilogo() -> void:
	var fila := HBoxContainer.new(); fila.alignment = BoxContainer.ALIGNMENT_CENTER; fila.add_theme_constant_override("separation", 16); cover_box.add_child(fila); var esiti := _es().esiti()
	for i in Battle.IN_SQUADRA:
		var c := Control.new(); c.custom_minimum_size = Vector2(236, 424); c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.draw.connect(_disegna_esito.bind(c, i, esiti[i])); fila.add_child(c)


func _disegna_esito(c: Control, i: int, e: Dictionary) -> void:
	var u := battle.units[i] as UnitaEstrazione; var larga := 130.0; var x := c.size.x / 2; var d := _scheda(u); d.merge({senza_ecg = false, azioni = 0, scelto = false, sopra = false, velo = false, carte = [], carte_max = 0}, true)
	c.draw_set_transform(Vector2(x - larga / 2, 0)); Stile.operatore(c, Vector2(larga, larga * 424.0 / 300.0), d); c.draw_set_transform(Vector2.ZERO)
	var y := 208.0; Stile.centro(c, Stile.PIANO, _uscito.get(i, Estrazione.USCITE[0].nome).to_lower() if e.vivo else "rimasto dentro", Vector2(x, y), 15, ESCE if e.vivo else Stile.POCA)
	if in_due and _divisi_prima().size() > i: var chi: int = _divisi_prima()[i]; Stile.centro(c, Stile.TITOLI, _nome_di(chi).to_upper(), Vector2(x, y + 25), 14, _colore_di(chi)); y += 22
	var q := Rect2(0, y + 10, c.size.x, c.size.y - y - 10); var col := ESCE if e.vivo else Stile.POCA; c.draw_rect(q, Color(Stile.FONDO, 0.92)); c.draw_rect(q, Color(col, 0.5), false, 1.0); c.draw_rect(Rect2(q.position, Vector2(q.size.x, 2)), col)
	var cose: Dictionary = e if e.vivo else (_portato[i] if i < _portato.size() else {arma = "", altra = "", roba = []}); y += 34
	Stile.centro(c, Stile.TITOLI, "PORTA A CASA" if e.vivo else "PERSO", Vector2(x, y), 15, col); var niente := true
	for n: String in [cose.arma, cose.altra]:
		if not Armadio.si_tiene(n): continue
		niente = false; y += 34; FotoArma.disegna(c, n, Vector2(x, y - 6), Vector2(120, 32), 0.0, Color.WHITE if e.vivo else Color(0.55, 0.45, 0.45)); y += 24; Stile.centro(c, Stile.PIANO, Armeria.ARMI[n].nome, Vector2(x, y), 13, Stile.CHIARO)
	for id: int in cose.roba: niente = false; y += 20; Stile.centro(c, Stile.PIANO, Carte.ELENCO[id].nome, Vector2(x, y), 14, CartaVista.colore(id))
	if niente: Stile.centro(c, Stile.PIANO, "solo la pistola di servizio", Vector2(x, y + 30), 14, Stile.GRIGIO)

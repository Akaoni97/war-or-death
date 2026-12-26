extends "res://partita/partita_infezione.gd"
## SOPRAVVIVENZA A ORDE (scelte di Luca, 25/12/2026), la schermata: conto delle orde, pausa, cassa, giubbotti, gadget e uscita.
## Regole: BattagliaOndate, numeri: Ondate. In alto a destra: AvvisoOrde. Accanto allo zaino: TascaOndate. Sulla mappa: GadgetVista.

const CORAZZA := Color(0.55, 0.78, 1.0)
const TASTI_GADGET := [KEY_H, KEY_J]
var orde := AvvisoOrde.new()
var tasca := TascaOndate.new()
var oggetti := GadgetVista.new()
var pronti_btn := Button.new()
var posa := -1                     # posto del gadget che aspetta una casella
var _chiudo := false               # il fine turno che sta partendo chiude anche la pausa


func _bw() -> BattagliaOndate: return battle as BattagliaOndate
func _ready() -> void: super(); add_child(oggetti); oggetti.materiale = map.mats[0]


func start(vs_cpu: bool) -> void:
	posa = -1; _chiudo = false; oggetti.pulisci(); orde.ricomincia(); super(vs_cpu); orde.aggiorna(_bw())


func _notte(seme: int) -> void: battle = BattagliaOndate.crea(map, map.board, seme, squadre[0]); cpu = CpuOndate.new(seme)
func _arma_tutti() -> void: pass   # la pistola la mette gia BattagliaOndate
func _saluto() -> String: return "Dieci orde. Avete un round per sistemarvi"


# --- comandi

func _annulla() -> void: super(); posa = -1


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if ev.keycode == KEY_ESCAPE and posa >= 0: posa = -1; _refresh(); return
		if ev.keycode in TASTI_GADGET: _premi_gadget(TASTI_GADGET.find(ev.keycode)); return
		if ev.keycode == KEY_P: _pronti(); return
	super(ev)


func _gadget(posto_: int) -> int: return _bw().gadget[selected][posto_] if _pronto() and posto_ >= 0 and posto_ < _bw().gadget[selected].size() else -1
func _dove() -> Array[Vector2i]: return _bw().usabili(_scelto(), _gadget(posa)) if _gadget(posa) >= 0 else [] as Array[Vector2i]


## L'adrenalina va subito. Sveglia e torretta aspettano il clic su una casella.
func _premi_gadget(posto_: int) -> void:
	var q := _gadget(posto_)
	if q < 0: return
	if _bw().usabili(_scelto(), q).is_empty(): _avvisa("%s: serve un'azione, e un posto libero" % Ondate.GADGET[q].nome); return
	var era := posa; _annulla(); in_uso = -1; sopprime = false; _ag().ui_click()
	if q == Ondate.Gadget.ADRENALINA: await _act({type = "gadget", unit = selected, quale = q}); return
	posa = -1 if era == posto_ else posto_; _refresh()


func _click(c: Vector2i) -> void:
	if posa < 0 or not _my_turn(): await super(c); return
	var q := _gadget(posa); var ok := c in _dove(); posa = -1
	if ok: await _act({type = "gadget", unit = selected, quale = q, to = c})
	else: _refresh()


func _pronti() -> void:
	if not _my_turn() or _bw() == null or not _bw().puo_chiudere(): return
	await _tutti_insieme({type = "pronti"})   # in due chi dice PRONTI chiude il giro per tutti


func _chiude_insieme(a: Dictionary) -> void: _chiudo = a.type == "pronti"; await _chiude_giro()


func _applica(a: Dictionary) -> Array[Dictionary]:
	if _chiudo and a.type == "end_turn": a = {type = "pronti"}
	_chiudo = false; return super(a)


func _gesto(a: Dictionary) -> void: if a.type != "gadget": super(a)   # si muove insieme all'evento


# --- eventi

func _dei_morti(e: Dictionary, seen: bool) -> void:
	var g := game
	match e.type:
		"wave":
			orde.aggiorna(_bw()); orde.annuncia("ORDA %d" % e.numero, "L'ULTIMA" if e.numero == Ondate.QUANTE else "%d morti" % e.quanti, AvvisoOrde.VIOLA); _suona("orde_inizio", Vector3.INF, 1.0); rig.scossa(0.4); await _aspetta(2.0)
		"cleared":
			for i in Battle.IN_SQUADRA: if battle.get_unit(i).is_alive(): var p := pieces[i]; p.hp = mini(battle.get_unit(i).max_hp, p.hp + Ondate.RESPIRO); effetti.aura(p.position, VERDE)
			orde.aggiorna(_bw()); orde.annuncia("ORDA RESPINTA", ("È finita: adesso fuori di qui" if e.numero == Ondate.QUANTE else "%d di %d. Riprendete fiato: +%d vita a tutti" % [e.numero, Ondate.QUANTE, Ondate.RESPIRO]), AvvisoOrde.VERDE)
			_suona("orde_respinta", Vector3.INF, 1.0); await _aspetta(2.2)
		"crate":
			var d := Mappa.at(e.cell); rig.look(d); await _aspetta(0.35)
			if g != game: return
			_suona("orde_cassa", d, 2.0); _arrivi(); oggetti.faro(e.cell); await _aspetta(0.5)
			if g != game: return
			effetti.polvere(d, 1.4); effetti.onda(d + Vector3(0, 0.05, 0), OTTONE, 2.2, 0.8); rig.scossa(0.35); await _aspetta(0.7)
		"found_item":
			if e.get("compagno", false): _al_compagno(e, pieces[e.unit], seen)
			else: await super(e, seen)
		"horde":
			_suona("orda", Vector3.INF, 2.0); rig.scossa(0.6); _avvisa("TROPPO RUMORE: entrano tutti, e non sono soli")
			if e.cell != BattagliaTattica.NESSUNA: effetti.onda(Mappa.at(e.cell), ROSSO, 3.0, 1.0)
			orde.aggiorna(_bw()); await _aspetta(1.2)
		"gadget": await _usa_gadget(e)
		"turret": await _raffica(e)
		"turret_out": _suona("orde_torretta_giu", Mappa.at(e.to), -2.0); oggetti.via_torretta(e.to); await _aspetta(0.35)
		"alarm_out": oggetti.via_sveglia(e.to)
		"spenta":
			if not e.get("resta", false): await super(e, seen); return
			var p := pieces[e.unit]; _suona("mat_lamiera", p.position, -8.0); _pop(p.position + Vector3(0, 0.3, 0), "%s SCARICA" % Arsenale.voce(e.quale).nome.to_upper(), ROSSO); (p as PedinaSuperstite).imbraccia(-1); await _aspetta(0.4)
		"para":
			if not e.get("giubbotto", false): await super(e, seen); return
			var p := pieces[e.unit]; _suona("mat_sacco", p.position, 0.0); _pop(p.position + Vector3(0, 0.35, 0), "IL GIUBBOTTO REGGE", CORAZZA); zaino.lampo(e.unit, e.parte); await _aspetta(0.6)
		_: await super(e, seen)


## Quello che ha in mano adesso secondo le regole.
func _in_mano(p: PedinaSuperstite) -> void: var u := _scelta(p.unit_id); p.allinea_arma(Arsenale.quale_di(_bw().in_uso(u)), _bw().pistole[u.id])
func _scelta(id: int) -> UnitaCarte: return battle.get_unit(id) as UnitaCarte


func _trovato(e: Dictionary, p: Pedina, seen: bool) -> void:
	if e.cosa == "arma" and e.quale >= Arsenale.ROSTER:
		if e.vecchia: conti.trovate += 1; _ag().suona("equipaggiamento", p.position, rig.goal, 2.0); _pop(p.position, "+%d COLPI" % e.quanti, OTTONE); await _aspetta(0.5); return
		_ag().armi.carica([Armeria.ARMI[Arsenale.nome_roster(e.quale)].suono]); orde.trovata(Arsenale.nome_roster(e.quale), _scelta(e.unit).role)
	if e.cosa not in ["giubbotto", "gadget"]: await super(e, p, seen); return
	var roba: Dictionary = Ondate.GIUBBOTTI[e.quale] if e.cosa == "giubbotto" else Ondate.GADGET[e.quale]; var c: Color = CORAZZA if e.cosa == "giubbotto" else IconeGadget.COLORI[e.quale]
	conti.trovate += 1; _ag().suona("equipaggiamento", p.position, rig.goal, 2.0); effetti.aura(p.position, c); effetti.onda(p.position, c, 1.4, 0.6); _pop(p.position, roba.nome.to_upper(), c); _avvisa("%s: %s" % [roba.nome, roba.dice])
	if e.cosa == "giubbotto": scudi[e.unit] = roba.punti; zaino.lampo(e.unit, Ferite.Parte.BUSTO)
	tasca.mostra(_bw(), selected, posa); await _aspetta(0.7)


## La cassa l'ha aperta un altro: la sua parte si legge sulla sua testa, senza aspettare. Suoni e riquadri restano a chi ha aperto.
func _al_compagno(e: Dictionary, p: Pedina, seen: bool) -> void:
	if not seen: return
	var s := ""; var c := OTTONE
	match e.cosa:
		"colpi": s = "+%d COLPI" % e.quanti
		"benda": s = "+%d BEND%s" % [e.quanti, "A" if e.quanti == 1 else "E"]; c = VERDE
		"arma": s = "+%d COLPI" % e.quanti if e.vecchia else Arsenale.voce(e.quale).nome.to_upper()
		"giubbotto": s = Ondate.GIUBBOTTI[e.quale].nome.to_upper(); c = CORAZZA; scudi[e.unit] = Ondate.GIUBBOTTI[e.quale].punti
		"gadget": s = Ondate.GADGET[e.quale].nome.to_upper(); c = IconeGadget.COLORI[e.quale]
		"carta": s = Carte.ELENCO[e.quale].nome.to_upper()
		"carica": s = "+1 %s" % Mana.ELENCO[e.quale].corto; c = IconePoteri.COLORI[e.quale]
	_pop(p.position, s, c)
	if e.cosa in ["colpi", "benda"]: return
	conti.trovate += 1; effetti.aura(p.position, c)
	if e.cosa == "arma" and not e.vecchia: (p as PedinaSuperstite).ammira(e.quale)


func _usa_gadget(e: Dictionary) -> void:
	var g := game; var p := pieces[e.unit]; var d := Mappa.at(e.to)
	if e.to != p.cell: p.face(e.to - p.cell)
	match e.quale:
		Ondate.Gadget.ADRENALINA: p.fruga(); _suona("orde_adrenalina", p.position, 0.0); effetti.aura(p.position, IconeGadget.COLORI[e.quale]); effetti.onda(p.position + Vector3(0, 0.1, 0), IconeGadget.COLORI[e.quale], 1.6, 0.5); _pop(p.position, "+1 AZIONE", IconeGadget.COLORI[e.quale]); await _aspetta(0.7)
		Ondate.Gadget.SVEGLIA:
			rig.look((p.position + d) / 2); p.fruga(); await _aspetta(0.25)
			if g != game: return
			oggetti.sveglia(e.to, p.position); await _aspetta(0.55)
			if g != game: return
			_suona("mat_scatola", d, -4.0); _suona("orde_sveglia", d, 0.0); effetti.onda(d + Vector3(0, 0.1, 0), GadgetVista.ROSSA, 3.4, 0.9); await _aspetta(0.6)
		Ondate.Gadget.TORRETTA: rig.look(d); p.fruga(); _suona("orde_torretta_su", d, 1.0); oggetti.torretta(e.to, e.to - p.cell); await _aspetta(1.2)


func _raffica(e: Dictionary) -> void:
	var g := game; var t := pieces[e.target]; var mira := t.position + Vector3(0, 0.95 if t.visible else 0.7, 0); oggetti.torretta(e.to, Vector2i(0, 1), true); oggetti.punta(e.to, t.position); _guarda((Mappa.at(e.to) + t.position) / 2); await _aspetta(0.2)
	if g != game or not oggetti._torrette.has(e.to): return
	var da := oggetti.bocca(e.to); var dir := (mira - da).normalized(); _suona("orde_torretta", Mappa.at(e.to), 0.0); effetti.sparo(da, dir, 0.8); oggetti.rinculo(e.to)
	if not e.hit: _pop(t.position, "MANCATO", OSSA); await _aspetta(0.35); return
	_colpito_da(e.target, "leggera", dir, e.damage)
	if t.visible: sangue.colpo(mira, dir, "leggera", 1.0, e.damage / 3.0, true, _chi_vede(e.target)); _pop(t.position, "-%d" % e.damage, MARCIO)
	if t.hp > 0 and t.hp <= e.damage: _muore_ora(e.target)
	t.hp -= e.damage; await _aspetta(0.35)


func _casse_piene() -> Array: return _bw().posti.keys().filter(func(c: Vector2i) -> bool: return _bw().posti[c] == Ondate.CASSA and _bw().casse.get(c, false) and rifornite.has(c))


## La cassa della pausa cade dall'alto, come i rifornimenti del DeathMatch.
func _arrivi() -> void:
	super()
	if _bw() == null: return
	for c in _bw().posti:
		if _bw().posti[c] != Ondate.CASSA or rifornite.has(c): continue
		var m := map.put("p_militare_m", Mappa.at(c), 25.0 * (c.x % 3) - 20.0, map.mats[0]); rifornite[c] = m; _segna(c); segni[c].scale = Vector3.ONE * 0.5
		m.position.y = 6.0; var tw := m.create_tween(); tw.tween_property(m, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); _pop(Mappa.at(c), "RIFORNIMENTI", OTTONE)


func _allinea() -> void:
	super()
	if _bw() != null: orde.aggiorna(_bw()); oggetti.allinea(_bw().torrette.keys(), _bw().sveglie.keys(), _casse_piene())


# --- interfaccia

func _build_ui() -> void:
	super(); ui.add_child(orde); ui.move_child(orde, over.get_index() + 1)
	tasca.premuto.connect(_premi_gadget); tasca.guardato.connect(_spiega_tasca); _place(tasca, 0, 1, Rect2(24 + ZainoZombie.MISURA.x, -582, TascaOndate.LATO, TascaOndate.PASSO * 3))
	for b in tasca.posti: b.mouse_exited.connect(_refresh)
	var r := _posto_tasto(5); r.position.y -= 186; _bottone(pronti_btn, r, _pronti, _disegna_pronti, _spiega_pronti); pronti_btn.visible = false; ui.move_child(cover, -1)


func _process(dt: float) -> void: super(dt); orde.visible = not cover.visible and not decisivo.attivo and not apertura.attiva


func _disegna_pronti() -> void: _targa(pronti_btn, "PRONTI", "P", AvvisoOrde.VERDE, false)
func _spiega_pronti() -> void: _dice_nota("PRONTI: finite il turno e saltate la pausa. L'orda entra subito")


func _spiega_tasca(posto_: int) -> void:
	if not _pronto(): return
	if posto_ >= 0:
		var q := _gadget(posto_); _dice_nota("GADGET: si trovano frugando e nelle casse, %d a testa" % Ondate.GADGET_MASSIMI if q < 0 else "%s: %s" % [Ondate.GADGET[q].nome.to_upper(), Ondate.GADGET[q].dice]); return
	var v: int = _bw().giubbotti[selected]; _dice_nota("GIUBBOTTO: si trova frugando e nelle casse" if v < 1 or _scelto().scudo < 1 else "%s: %s" % [Ondate.GIUBBOTTI[v].nome.to_upper(), Ondate.GIUBBOTTI[v].dice])


func _regole() -> Array:
	return [["DIECI ORDE", 27, MARCIO],
		["Entrano a ondate contate, sempre più dure. Finita una avete un round per respirare: ognuno riprende %d di vita e cade una cassa di rifornimenti." % Ondate.RESPIRO, 17, Stile.CHIARO],
		["Respinta la decima si apre l'uscita: basta che ne esca uno, ma chi resta indietro è cena.", 17, VIA],
		["Partite tutti con la pistola, che non finisce mai i colpi. Il resto si trova frugando (C): armi sempre migliori ma coi colpi contati (N per cambiare), giubbotti, bende, gadget.", 17, OTTONE],
		["Il giubbotto assorbe i colpi prima della vita e ferma i morsi al busto. I gadget stanno accanto allo zaino (H e J): radiosveglia, torretta, adrenalina.", 17, CORAZZA],
		["Ogni sparo riempie il rumore. Pieno: chi manca entra tutto insieme, e in compagnia. Il coltello è muto.", 17, SIRENA],
		["Sono viola, e non tutti uguali: lo stemma accanto al nome dice chi è. Guardate bene i cadaveri: qualcuno respira. Vetrine: si rompono e si puliscono (X), si scavalcano (Z).", 17, MARCIO],
		["Le ferite contano. Taglio: benda. Morso: benda, poi disinfettante, o viene la febbre. Osso rotto: stecca. Chi cade per un morso si rialza dopo %d turni, e non è più dei vostri." % Zombie.RIALZA, 17, ROSSO]]


func _chiave_regole() -> String: return "zombie_orde_spiegate"
func _dice_rumore() -> String: return "TROPPO RUMORE: a fine turno entrano tutti" if _bw().fase == BattagliaOndate.Fase.ORDA else "TROPPO RUMORE: la prossima orda sarà più grossa"


func _testo_turno() -> Array:
	var t := super()
	match _bw().fase:
		BattagliaOndate.Fase.FUGA: t[1] = "l'uscita è aperta"
		BattagliaOndate.Fase.ORDA: t[1] = "ne restano %d" % _bw().rimasti() if _bw().rimasti() != 1 else "ne resta uno"
		_: t[1] = "un round di pausa" if _bw().riposo > 1 else "l'orda entra a fine turno"
	return t


## Al posto del numero del turno, qui conta l'orda.
func _draw_title() -> void:
	super()
	if _bw() == null: return
	var k := title.size.x / 940.0; title.draw_set_transform(Vector2.ZERO, 0, Vector2(k, k)); title.draw_rect(Rect2(112, 2, 114, 76), Color(0.07, 0.08, 0.06, 1.0)); var n := str(maxi(1, _bw().ondata))
	Stile.scrivi(title, Stile.PIANO, "ORDA", Vector2(126, 26), 16, Stile.KAKI, 3); Stile.scrivi(title, Stile.TITOLI, n, Vector2(126, 64), 42, Stile.CHIARO); Stile.scrivi(title, Stile.PIANO, "/ %d" % Ondate.QUANTE, Vector2(126 + Stile.largo(Stile.TITOLI, n, 42) + 6, 62), 17, Stile.GRIGIO, 3); title.draw_set_transform(Vector2.ZERO)


func _dice_posto(c: Vector2i) -> String: return "APRI I RIFORNIMENTI: 1 azione, colpi, una benda e qualcosa di buono (×%d)" % _bw().living(0).size() if _bw().posti.get(c, "") == Ondate.CASSA and _bw().casse[c] else super(c)


func _refresh() -> void:
	if posa >= 0 and _dove().is_empty(): posa = -1
	super()
	if _bw() == null: return
	pronti_btn.visible = _my_turn() and _bw().puo_chiudere() and not cover.visible; pronti_btn.queue_redraw(); orde.aggiorna(_bw())
	tasca.mostra(_bw(), selected if selected >= 0 and selected < Battle.IN_SQUADRA else -1, posa); tasca.visible = tasca.visible and not cover.visible
	if not _pronto() or in_uso >= 0 or sopprime or fase != Fase.NIENTE or passa: return
	if posa >= 0:
		var m := {}; for c in _dove(): m[c] = 2
		reach = {}; map.set_marks(m); info.visible = true; info.text = "%s: scegli la casella. Esc annulla" % Ondate.GADGET[_gadget(posa)].nome.to_upper()
	elif _bw().torrette.has(hover): info.visible = true; info.text = "TORRETTA: %d colpi, spara a chi arriva a %d caselle" % [_bw().torrette[hover], Ondate.TORRETTA_GITTATA]
	elif _bw().sveglie.has(hover): info.visible = true; info.text = "RADIOSVEGLIA: i morti vanno da lei ancora per %d turn%s" % [_bw().sveglie[hover], "o" if _bw().sveglie[hover] == 1 else "i"]


func _draw_over() -> void:
	super()
	if _bw() == null or cover.visible or decisivo.attivo or apertura.attiva: return
	for c in _casse_piene(): _scritta("RIFORNIMENTI", _su(Mappa.at(c) + Vector3(0, 1.0, 0)), OTTONE, 15)   # anche al buio
	for c in _bw().torrette: _scritta("TORRETTA  %d" % _bw().torrette[c], _su(Mappa.at(c) + Vector3(0, 1.25, 0)), IconeGadget.COLORI[Ondate.Gadget.TORRETTA], 13)
	for c in _bw().sveglie: _scritta("RADIOSVEGLIA", _su(Mappa.at(c) + Vector3(0, 0.85, 0)), IconeGadget.COLORI[Ondate.Gadget.SVEGLIA], 13)


# --- fine

func _dice_modo() -> String: return "Dieci orde, poi l'uscita. Si parte con la pistola."
func _dice_fine(salvi_: int) -> String: return "Orde respinte: %d su %d. " % [_bw().pulite, Ondate.QUANTE] + ("Serviva arrivare all'uscita." if salvi_ < 1 else "E siete fuori.")


func _numeri() -> Array:
	var n := super().filter(func(x: Array) -> bool: return x[0] != "ORDE"); n[0] = ["ORDE RESPINTE", _bw().pulite]; return n

extends "res://partita/partita_mana.gd"
## DIFENDI O MUORI (Nicholas, 26/12/2026): tower defense all'Avamposto.
## Regole: BattagliaDifendi, numeri: Difendi, mappa: MappaAvamposto.
## Di giorno si costruiscono le difese col pannello a sinistra, poi PRONTI (P) e viene notte.

var pannello := PreparazioneDifendi.new()
var vista_difese := DifeseVista.new()
var cavi := CaviCorrente.new()
var albero := SchermataAlbero.new()
var in_mano := -1   # difesa scelta dal pannello, in attesa di casella
var scelte: Array[Button] = [Button.new(), Button.new()]   # sopra la difesa che si puo usare
var _voci: Array[Dictionary] = []                          # {nome, dice, colore, azione}
var mortaio := BattagliaTattica.NESSUNA   # il mortaio che aspetta dove tirare


func _init() -> void:
	modo = "Difendi o Muori"; map.free(); map = MappaAvamposto.new()


func _bd() -> BattagliaFortezza: return battle as BattagliaFortezza
func _notte(seme: int) -> void: battle = BattagliaFortezza.crea(map, map.board, seme, squadre[0]); cpu = CpuDifendi.new(seme)
func _passo_a_passo() -> bool: return super() and not _giro_fermo()
func _giro_fermo() -> bool: return _bd() != null and _bd().preparazione()   # di giorno si costruisce insieme
func _saluto() -> String: return "È giorno: costruite le difese"


func start(vs_cpu: bool) -> void:
	in_mano = -1; mortaio = BattagliaTattica.NESSUNA; albero.chiudi(); vista_difese.pulisci(); cavi.pulisci()
	super(vs_cpu)
	_mostra_difese()


func _build_ui() -> void:
	super()
	add_child(cavi); add_child(vista_difese); vista_difese.materiale = map.mats[0] if not map.mats.is_empty() else null
	ui.add_child(pannello)
	pannello.position = Vector2(18, 212)   # sotto l'elenco dei comandi
	orde.pausa = "GIORNO"; orde.pausa_dice = "costruite le difese, poi PRONTI"
	pannello.scelta.connect(_scegli_difesa)
	pannello.pronti.connect(_pronti); pannello.albero.connect(_apri_albero); pannello.usa.connect(_usa_da_pannello)
	ui.add_child(albero); albero.sblocca.connect(func(q: int) -> void: await _act({type = "sblocca", quale = q}))
	for i in 2: _bottone(scelte[i], Rect2(0, 0, 138, 54), _scegli.bind(i), _disegna_scelta.bind(i), _spiega_scelta.bind(i)); scelte[i].set_anchors_preset(Control.PRESET_TOP_LEFT); scelte[i].size = Vector2(138, 54); scelte[i].visible = false
	ui.move_child(regole, -1); ui.move_child(cover, -1)


func _online_hash() -> int: return [super(), _bd().rottami, _bd().energia, _bd().progetti, _bd().generatore_vita, _bd().difese.keys()].hash()
func _online_azioni() -> Array: return super() + ["usa_difesa"]
## Di giorno costruisce chi vuole, e chiunque dei due puo dire che si va a dormire.
func _online_liberi() -> Array: return super() + (["sblocca", "difesa", "end_turn"] if _giro_fermo() else [])
func _online_sincronizza_pedine() -> void: super(); _mostra_difese()


func _apri_albero() -> void:
	if _bd() == null or cover.visible or busy: return
	_annulla(); _refresh(); albero.apri(_bd())


func _unhandled_input(ev: InputEvent) -> void:
	if albero.visible: return
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if _aperta():
			_chiudi_scelta(); _refresh(); if ev.keycode == KEY_ESCAPE: return
		if ev.keycode == KEY_U and _my_turn(): _apri_albero(); return
		if ev.keycode == KEY_ESCAPE and (in_mano >= 0 or mortaio != BattagliaTattica.NESSUNA): _annulla(); _refresh(); return
	if ev is InputEventMouseMotion and _aperta(): return
	super(ev)


## Di notte, dal pannello: la camera ci va, e si sceglie li sopra.
func _usa_da_pannello(c: Vector2i) -> void:
	if not _my_turn() or selected < 0: return
	var m := _bd().usabile(_scelto(), c)
	if m != "": _avvisa("%s: %s" % [Difendi.voce(_bd().difese[c].tipo).nome, m]); return
	rig.look(Mappa.at(c)); rig.position = rig.goal; _apri_scelta(c)


const FAI := {Difendi.Difesa.SIRENA: ["SUONALA", "Per due turni chi vi dà la caccia va da lei"], Difendi.Difesa.CARICA: ["FAI SALTARE", "Esplode subito: 5 danni in 3x3, amici e difese compresi"], Difendi.Difesa.MORTAIO: ["CARICA", "Poi scegliete dove: la bomba cade al prossimo turno"],
	Difendi.Difesa.TORRE: ["SALI", "Da sopra si tira più lontano e non vi mordono"], Difendi.Difesa.MUNIZIONI: ["RIFORNISCITI", "Colpi per l'arma lunga, una volta a notte"], Difendi.Difesa.CANCELLO: ["APRI", "Aperto, passa chiunque"]}


## Clic su una difesa che il soldato scelto puo usare: i tasti sopra la casella. Falso: li si clicca come sempre.
func _apri_scelta(c: Vector2i) -> bool:
	if _bd() == null or not _my_turn() or selected < 0 or not _bd().difese.has(c) or _foe(c) != null or _bd().usabile(_scelto(), c) != "": return false
	var d: Dictionary = _bd().difese[c]; var f: Array = FAI[d.tipo]; var chiudi: bool = d.get("aperto", false)
	_voci.clear(); _voci.append({nome = "CHIUDI" if chiudi else f[0], dice = "Chiuso ferma i morti, e anche voi" if chiudi else f[1], colore = VERDE if d.tipo != Difendi.Difesa.CARICA else ROSSO, azione = {type = "usa_difesa", unit = selected, to = c}})
	if chiudi and reach.has(c): _voci.append({nome = "VAI QUI", dice = "Passa dal cancello", colore = AZZURRO, azione = {type = "move", unit = selected, to = c}})
	_ag().ui_click(); hover = c; _refresh(); var p := rig.cam.unproject_position(Mappa.at(c) + Vector3(0, 0.6, 0)); var s := get_viewport().get_visible_rect().size; var largo := 146.0 * _voci.size() - 8.0
	for i in 2: var b := scelte[i]; b.visible = i < _voci.size(); b.position = Vector2(clampf(p.x - largo / 2.0, 8, s.x - largo - 8) + i * 146, clampf(p.y - 96, 60, s.y - 170)); b.queue_redraw()
	info.visible = true; info.text = _voci[0].nome + ": " + _voci[0].dice + ". Esc annulla"; return true


func _aperta() -> bool: return scelte[0].visible
func _chiudi_scelta() -> void: for b in scelte: b.visible = false
func _disegna_scelta(i: int) -> void: if i < _voci.size(): _targa(scelte[i], _voci[i].nome, "1 azione", _voci[i].colore, false)
func _spiega_scelta(i: int) -> void: if i < _voci.size(): _ag().ui_hover(); info.visible = true; info.text = _voci[i].nome + ": " + _voci[i].dice


func _scegli(i: int) -> void:
	if not _aperta() or i >= _voci.size() or not _my_turn(): return
	var a: Dictionary = _voci[i].azione; _chiudi_scelta(); _ag().ui_click()
	if a.type == "usa_difesa" and _bd().difese[a.to].tipo == Difendi.Difesa.MORTAIO: mortaio = a.to; _refresh(); return
	await _act(a)


func _act(a: Dictionary) -> void: _chiudi_scelta(); _posando = _giro_fermo() and _online(); await super(a)
## Di giorno online si costruisce insieme: se il compagno ha appena preso la casella, speso i rottami o detto PRONTI, la mia non passa. Non e un errore.
var _posando := false
func _online_rifiuto(motivo: String) -> void:
	if not _posando: super(motivo); return
	busy = false; _refresh(); _avvisa("IL COMPAGNO HA FATTO PRIMA")
func end_turn() -> void: _chiudi_scelta(); mortaio = BattagliaTattica.NESSUNA; await super()
func _play(events: Array[Dictionary]) -> void: await super(events); _mostra_difese()


func _scegli_difesa(q: int) -> void:
	in_mano = -1 if in_mano == q else q
	_ag().ui_click(); _refresh()


func _annulla() -> void: super(); in_mano = -1; mortaio = BattagliaTattica.NESSUNA


func _click(c: Vector2i) -> void:
	if _aperta(): _chiudi_scelta(); _refresh(); return
	if in_mano < 0 and mortaio == BattagliaTattica.NESSUNA and _apri_scelta(c): return
	if mortaio != BattagliaTattica.NESSUNA:
		var da := mortaio; mortaio = BattagliaTattica.NESSUNA
		if c in _bd().bersagli_mortaio(da): await _act({type = "usa_difesa", unit = selected, to = da, dove = c})
		else: _refresh()
		return
	if in_mano < 0 or _bd() == null or not _bd().preparazione():
		await super(c); return
	var q := in_mano; in_mano = -1
	if c in _bd().dove_difesa(q):
		await _act({type = "difesa", unit = selected, quale = q, to = c})
	else:
		_refresh()


func _mostra_difese() -> void:
	if _bd() == null: return
	vista_difese.mostra(_bd().difese)
	vista_difese.corrente(_bd().rete()); cavi.mostra(_bd().rete(), _bd().generatore, _bd().ripetitori(), _bd().utenze())
	vista_difese.generatore(_bd().generatore, _bd().generatore_vita, Difendi.GENERATORE_VITA)


func _applica(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a)
	if a.get("type") == "difesa": _mostra_difese()
	return ev


## Chi sta sulla torre sta in alto: si vede, e ci resta finche non scende o la torre cade.
func _process(dt: float) -> void:
	super(dt)
	if _bd() == null: return
	for u in battle.living(0):
		var p := pieces[u.id]; var base := Mappa.at(p.cell); var su := DifeseVista.TORRE_ALTA if battle.board.vedette.has(p.cell) else 0.0
		if (su > 0 or _in_alto.has(u.id)) and Vector2(p.position.x - base.x, p.position.z - base.z).length() < 0.08:
			p.position.y = move_toward(p.position.y, base.y + su, dt * 3.2); _in_alto[u.id] = true; if su == 0.0 and is_equal_approx(p.position.y, base.y): _in_alto.erase(u.id)
var _in_alto := {}


func _dei_morti(e: Dictionary, seen: bool) -> void:
	match e.type:
		"difesa":
			_ag().suona("equipaggiamento", Mappa.at(e.to), rig.goal, 1.0)
			_pop(Mappa.at(e.to), Difendi.voce(e.quale).nome.to_upper(), AvvisoOrde.VERDE)
			_mostra_difese(); await _aspetta(0.4)
		"sbloccata":
			albero.aggiorna(_bd()); albero.festeggia(e.quale); pannello.aggiorna(_bd(), in_mano, _scelto())
		"progetto":
			_avvisa("+%d PROGETTO: l'albero delle difese vi aspetta (U)" % e.piu); await _aspetta(0.3)
		"usa_difesa": await _si_usa(e)
		"crollo":
			var p := pieces[e.unit]; _pop(p.position, "GIÙ DALLA TORRE", ROSSO); await _aspetta(0.35)
		"fiammata": await _brucia_la_fila(e)
		"bomba":
			var d := Mappa.at(e.to); _guarda(d); _suona("difese_fischio", d, 0.0); await _cade_bomba(d)
		"riparate":
			var d := Mappa.at(e.to); _guarda(d); _suona("equipaggiamento", d, 0.0); _mostra_difese(); _pop(d, "BANCO: %d RIPARAT%s" % [e.celle.size(), "A" if e.celle.size() == 1 else "E"], VERDE)
			for c in e.celle: vista_difese.lampo(c, Color(0.4, 1.0, 0.5))
			await _aspetta(0.6)
		"scorte_finite": _pop(Mappa.at(e.to), "%s: SCORTE FINITE" % Difendi.voce(e.quale).nome.to_upper(), ROSSO); _mostra_difese(); await _aspetta(0.4)
		"trappola":
			vista_difese.lampo(e.to, Color(1.0, 0.45, 0.2)); rig.scossa(0.3)
			_pop(Mappa.at(e.to), Difendi.voce(e.quale).nome.to_upper() + "!", Color(1.0, 0.55, 0.25))
			_mostra_difese(); await _aspetta(0.5)
		"colpo_difesa":
			var d := Mappa.at(e.to)
			if e.unit >= 0:   # -1: e stato uno scoppio
				var p := pieces[e.unit]; p.face(e.to - p.cell)
				if p.visible: _guarda(d); (p as PedinaZombie).morde(); await _aspetta(PedinaZombie.MORSO)
			_suona({Difendi.Difesa.BARRICATA: "mat_crepa", Difendi.Difesa.SACCHI: "mat_sacco", Difendi.Difesa.RIPETITORE: "mat_crepa"}.get(e.quale, "mat_lamiera"), d, 0.0)
			vista_difese.trema(e.to); effetti.polvere(d, 0.6); rig.scossa(0.2)
			if e.vita > 0: _pop(d, "%s %d/%d" % [Difendi.voce(e.quale).nome.to_upper(), e.vita, Difendi.voce(e.quale).vita], Color(1.0, 0.55, 0.25)); _mostra_difese()
			await _aspetta(0.25)
		"difesa_giu":
			var d := Mappa.at(e.to); _guarda(d); _suona("mat_asse_1", d, 1.0); _suona("mat_sacco" if e.quale == Difendi.Difesa.SACCHI else "mat_lamiera", d, 0.0)
			effetti.polvere(d, 1.6); rig.scossa(0.45); oggetti.via_torretta(e.to); _mostra_difese()
			_pop(d, Difendi.voce(e.quale).nome.to_upper() + " GIÙ", ROSSO)
			if e.spente > 0: _avvisa("%s GIÙ: %s senza corrente" % [Difendi.voce(e.quale).nome.to_upper(), "una difesa" if e.spente == 1 else "%d difese" % e.spente])
			await _aspetta(0.5)
		"generatore":
			rig.scossa(0.45); vestito.striscione("GENERATORE COLPITO", "%d su %d" % [e.vita, Difendi.GENERATORE_VITA], true, "generatore")
			_mostra_difese(); await _aspetta(0.5)
		"generatore_giu":
			rig.scossa(0.8); _avvisa("GENERATORE DISTRUTTO. L'AVAMPOSTO E CADUTO")
			_mostra_difese(); await _aspetta(1.2)
		"rottami":
			_pop(Mappa.at(_bd().generatore) + Vector3(0, 1.2, 0), "+%d ROTTAMI" % e.piu, OTTONE)
			await _aspetta(0.3)
		_: await super(e, seen)


func _si_usa(e: Dictionary) -> void:
	var p := pieces[e.unit]; var d := Mappa.at(e.to)
	if e.quale != Difendi.Difesa.TORRE: p.face(e.to - p.cell)
	_guarda(d)
	match e.quale:
		Difendi.Difesa.SIRENA: p.comanda(); _suona("difese_sirena", d, 3.0); for i in 3: vista_difese.lampo(e.to, Color(1.0, 0.35, 0.2)); await _aspetta(0.35)
		Difendi.Difesa.CANCELLO: p.fruga(); _suona("difese_cancello", d, 1.0); await _aspetta(0.35); _mostra_difese(); _pop(d, "APERTO" if e.aperto else "CHIUSO", GIALLO); await _aspetta(0.3)
		Difendi.Difesa.TORRE: _suona("scavalca", d, 0.0); p.step(e.to, true); await _aspetta(0.7)
		Difendi.Difesa.MUNIZIONI: p.fruga(); _suona("equipaggiamento", d, 0.0); await _aspetta(0.4)
		Difendi.Difesa.CARICA: p.comanda(); _suona("mat_bip", d, 2.0); await _aspetta(0.45)
		Difendi.Difesa.MORTAIO:
			p.fruga(); _suona("difese_mortaio", d, 2.0); await _aspetta(0.2); effetti.sparo(d + Vector3(0, 0.95, 0), Vector3(0, 1, 0), 1.6); rig.scossa(0.3); _mostra_difese(); await _aspetta(0.4)
			_pop(Mappa.at(e.dove), "CADE AL PROSSIMO TURNO", ROSSO); await _aspetta(0.3)


func _cade_bomba(d: Vector3) -> void:
	var m := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = 0.07; c.height = 0.34; m.mesh = c; m.material_override = vista_difese._mat.metallo_scuro; add_child(m); m.position = d + Vector3(0, 9, 0)
	var tw := m.create_tween(); tw.tween_interval(0.35); tw.tween_property(m, "position:y", d.y + 0.2, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); await _aspetta(0.86); m.queue_free()


## La testa si gira, la fiamma corre lungo la fila. Il fuoco per terra lo mette il terreno.
func _brucia_la_fila(e: Dictionary) -> void:
	var d := Mappa.at(e.to); var ultimo := Mappa.at(e.celle[-1]); _guarda((d + ultimo) / 2); vista_difese.punta(e.to, ultimo); await _aspetta(0.25)
	var da := vista_difese.bocca(e.to); _suona("difese_fiammata", d, 1.0); vista_difese.getto(da, ultimo + Vector3(0, 0.25, 0)); rig.scossa(0.2); await _aspetta(0.45); _terreno(); await _aspetta(0.25)


func _refresh() -> void:
	super()
	if _bd() == null: return
	pannello.aggiorna(_bd(), in_mano, _scelto() as UnitaCarte)
	pannello.visible = pannello.visible and not cover.visible and not busy
	info.position.x = 490.0 if pannello.visible and _bd().preparazione() else 18.0   # di giorno a sinistra c'e il pannello
	vista_difese.mirini(_bd().in_volo.map(func(b: Dictionary) -> Vector2i: return b.to)); if albero.visible: albero.aggiorna(_bd())
	cavi.togli_prova()
	if mortaio != BattagliaTattica.NESSUNA:
		var m := {}; for c in _bd().bersagli_mortaio(mortaio): m[c] = 2
		if m.has(hover): for c in Carte.area(hover, Difendi.MORTAIO_RAGGIO, battle.board): m[c] = 4
		reach = {}; map.set_marks(m); info.visible = true; info.text = "MORTAIO: scegli dove. Cade al prossimo turno, %d danni in 3x3 anche ai vostri. Esc annulla" % Difendi.MORTAIO_DANNO; return
	if in_mano >= 0 and _bd().preparazione():
		var m := {}
		for c in _bd().dove_difesa(in_mano): m[c] = 2
		reach = {}; map.set_marks(m)
		info.visible = true
		info.text = "%s: scegli la casella. Esc annulla" % Difendi.voce(in_mano).nome.to_upper()
		var ripete := in_mano == Difendi.Difesa.RIPETITORE
		if m.has(hover) and (ripete or in_mano in Difendi.ELETTRICHE):
			var accese := _bd().rete(); var fonti: Array = [_bd().generatore] if _bd().generatore_vivo() else []
			fonti += _bd().ripetitori().filter(func(c: Vector2i) -> bool: return accese.has(c))
			var da := ReteCorrente.sorgente(hover, fonti); cavi.prova(hover, da, _bd().generatore, ripete)
			info.text += "   " + ("CORRENTE OK" if da != hover else "QUI NON ARRIVA CORRENTE: SERVE UN RIPETITORE")
	elif _bd().difese.has(hover):
		var d: Dictionary = _bd().difese[hover]
		info.visible = true
		info.text = "%s%s: %s" % [Difendi.voce(d.tipo).nome.to_upper(), " %d/%d" % [d.vita, Difendi.voce(d.tipo).vita] if Difendi.voce(d.tipo).vita > 0 else "", Difendi.voce(d.tipo).dice]
		if d.tipo in Difendi.ELETTRICHE + [Difendi.Difesa.RIPETITORE] and not _bd().rete().has(hover): info.text += "   SENZA CORRENTE"
		elif d.has("scorte"): info.text += "   NE RESTANO %d" % d.scorte
		elif d.tipo in Difendi.COMANDI and _bd().notte() and _scelto() != null: var perche := _bd().usabile(_scelto(), hover); info.text += "   CLIC PER USARLA" if perche == "" else "   " + perche.to_upper()
		if d.tipo == Difendi.Difesa.BARILE and _azione(hover).get("type", "") == "barrel": info.text = "SPARA AL BARILE: " + info.text
	elif hover == _bd().generatore:
		info.visible = true
		info.text = "GENERATORE: %d/%d. Se cade, l'avamposto cade" % [_bd().generatore_vita, Difendi.GENERATORE_VITA]


func _testo_turno() -> Array:
	var t := super()
	if _bd() != null and _bd().preparazione(): t[1] = "giorno: costruite le difese"
	return t


func _tema_regole() -> String: return "dif"
func _regole() -> Dictionary:
	return {titolo = "DIFENDI O MUORI", sotto = "se cade il generatore avete perso",
		passi = [["sole", "DI GIORNO COSTRUITE", "dove volete voi"], ["luna", "DI NOTTE COMBATTETE", "dieci orde, una per notte"], ["passa", "POI SI SCAPPA", "respinta la decima, al pickup"]],
		voci = [["rottami", "ROTTAMI", "", "Per barricate, sacchi, filo e mine. Li lasciano i morti abbattuti, e l'orda respinta paga.", OTTONE],
			["energia", "ENERGIA", "", "Per torretta, faro e recinzione elettrica. Si ricarica quando respingete l'orda.", LUCE],
			["luna", "PRONTI", "P", "Finito di costruire viene notte e si combatte. Le torrette restano tra le orde finché hanno colpi.", MARCIO],
			["albero", "PROGETTI", "U", "Ogni orda respinta ne vale uno: aprite difese nuove, ma non tutte. Col cerchio verde le usate voi: clic, 1 azione.", VIA],
			["generatore", "GENERATORE", "", "I grossi vanno dritti lì. La sua corrente arriva vicino: più lontano la portano i ripetitori.", Stile.ORO],
			["scoppio", "TRAPPOLE", "", "Il filo ferisce e rallenta. La mina esplode 3x3. La recinzione scarica chi la tocca. Il faro rivela nel buio.", SIRENA],
			["blocco", "SI ROMPE TUTTO", "", "I morti buttano giù le difese. Se cade un ripetitore, chi sta dopo resta senza corrente.", ROSSO], _v_ferite()]}


func _chiave_regole() -> String: return "foglio_difendi"
func _dice_modo() -> String: return "Difendi o Muori: dieci orde, un generatore, le tue difese."
func _dice_fine(salvi_: int) -> String:
	return "Orde respinte: %d su %d. Generatore: %d/%d. " % [_bd().pulite, Difendi.ORDE, _bd().generatore_vita, Difendi.GENERATORE_VITA] + ("L'avamposto è caduto." if not _bd().generatore_vivo() else ("Serviva arrivare al pickup." if salvi_ < 1 else "E siete fuori."))

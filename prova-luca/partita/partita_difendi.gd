extends "res://partita/partita_mana.gd"
## DIFENDI O MUORI (Nicholas, 26/12/2026): tower defense all'Avamposto.
## Regole: BattagliaDifendi, numeri: Difendi, mappa: MappaAvamposto.
## Di giorno si costruiscono le difese col pannello a sinistra, poi PRONTI (P) e viene notte.

var pannello := PreparazioneDifendi.new()
var vista_difese := DifeseVista.new()
var cavi := CaviCorrente.new()
var in_mano := -1   # difesa scelta dal pannello, in attesa di casella


func _init() -> void:
	modo = "Difendi o Muori"; map.free(); map = MappaAvamposto.new()


func _bd() -> BattagliaDifendi: return battle as BattagliaDifendi
func _notte(seme: int) -> void: battle = BattagliaDifendi.crea(map, map.board, seme, squadre[0]); cpu = CpuDifendi.new(seme)
func _saluto() -> String: return "È giorno: costruite le difese"


func start(vs_cpu: bool) -> void:
	in_mano = -1; vista_difese.pulisci(); cavi.pulisci()
	super(vs_cpu)
	_mostra_difese()


func _build_ui() -> void:
	super()
	add_child(cavi); add_child(vista_difese); vista_difese.materiale = map.mats[0] if not map.mats.is_empty() else null
	ui.add_child(pannello)
	pannello.position = Vector2(18, 212)   # sotto l'elenco dei comandi
	orde.pausa = "GIORNO"; orde.pausa_dice = "costruite le difese, poi PRONTI"
	pannello.scelta.connect(_scegli_difesa)
	pannello.pronti.connect(_pronti)


func _scegli_difesa(q: int) -> void:
	in_mano = -1 if in_mano == q else q
	_ag().ui_click(); _refresh()


func _annulla() -> void: super(); in_mano = -1


func _click(c: Vector2i) -> void:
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


func _dei_morti(e: Dictionary, seen: bool) -> void:
	match e.type:
		"difesa":
			_ag().suona("equipaggiamento", Mappa.at(e.to), rig.goal, 1.0)
			_pop(Mappa.at(e.to), Difendi.voce(e.quale).nome.to_upper(), AvvisoOrde.VERDE)
			_mostra_difese(); await _aspetta(0.4)
		"trappola":
			vista_difese.lampo(e.to, Color(1.0, 0.45, 0.2)); rig.scossa(0.3)
			_pop(Mappa.at(e.to), Difendi.voce(e.quale).nome.to_upper() + "!", Color(1.0, 0.55, 0.25))
			_mostra_difese(); await _aspetta(0.5)
		"colpo_difesa":
			var p := pieces[e.unit]; var d := Mappa.at(e.to); p.face(e.to - p.cell)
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
			rig.scossa(0.45); _avvisa("GENERATORE COLPITO: %d/%d" % [e.vita, Difendi.GENERATORE_VITA])
			_mostra_difese(); await _aspetta(0.5)
		"generatore_giu":
			rig.scossa(0.8); _avvisa("GENERATORE DISTRUTTO. L'AVAMPOSTO E CADUTO")
			_mostra_difese(); await _aspetta(1.2)
		"rottami":
			_pop(Mappa.at(_bd().generatore) + Vector3(0, 1.2, 0), "+%d ROTTAMI" % e.piu, OTTONE)
			await _aspetta(0.3)
		_: await super(e, seen)


func _refresh() -> void:
	super()
	if _bd() == null: return
	pannello.aggiorna(_bd(), in_mano)
	pannello.visible = pannello.visible and not cover.visible
	cavi.togli_prova()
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
	elif hover == _bd().generatore:
		info.visible = true
		info.text = "GENERATORE: %d/%d. Se cade, l'avamposto cade" % [_bd().generatore_vita, Difendi.GENERATORE_VITA]


func _testo_turno() -> Array:
	var t := super()
	if _bd() != null and _bd().preparazione(): t[1] = "giorno: costruite le difese"
	return t


func _regole() -> Array:
	return [["DIFENDI O MUORI", 27, AvvisoOrde.VERDE],
		["Dieci orde all'Avamposto. In mezzo c'è il generatore: se i morti lo buttano giù, avete perso.", 17, Stile.CHIARO],
		["Di GIORNO si costruisce, dove volete: rottami per barricate, sacchi, filo e mine; energia per torretta, faro e recinzione elettrica. Con PRONTI (P) viene NOTTE e si combatte.", 17, OTTONE],
		["I morti abbattuti lasciano rottami, l'orda respinta paga e ricarica l'energia. Le torrette restano tra le orde finché hanno colpi.", 17, Stile.CHIARO],
		["I grossi vanno dritti al generatore. Torretta, faro e recinzione vogliono la corrente del generatore: più lontano la portano i ripetitori. Le difese si rompono: se cade un ripetitore, chi sta dopo resta senza corrente. Il filo ferisce e rallenta, la mina esplode 3x3, la recinzione scarica chi la tocca, il faro rivela nel buio.", 17, MARCIO],
		["Respinta la decima orda si scappa col pickup. O si difende, o si muore.", 17, VIA]]


func _chiave_regole() -> String: return "difendi_o_muori_spiegate"
func _dice_modo() -> String: return "Difendi o Muori: dieci orde, un generatore, le tue difese."
func _dice_fine(salvi_: int) -> String:
	return "Orde respinte: %d su %d. Generatore: %d/%d. " % [_bd().pulite, Difendi.ORDE, _bd().generatore_vita, Difendi.GENERATORE_VITA] + ("L'avamposto è caduto." if not _bd().generatore_vivo() else ("Serviva arrivare al pickup." if salvi_ < 1 else "E siete fuori."))

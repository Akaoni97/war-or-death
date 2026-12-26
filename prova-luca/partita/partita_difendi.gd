extends "res://partita/partita_mana.gd"
## DIFENDI O MUORI (Nicholas, 26/12/2026): tower defense all'Avamposto.
## Regole: BattagliaDifendi, numeri: Difendi, mappa: MappaAvamposto.
## In preparazione si piazzano le difese col pannello a sinistra, poi PRONTI (P).

var pannello := PreparazioneDifendi.new()
var vista_difese := DifeseVista.new()
var in_mano := -1   # difesa scelta dal pannello, in attesa di casella


func _init() -> void:
	modo = "Difendi o Muori"; map.free(); map = MappaAvamposto.new()


func _bd() -> BattagliaDifendi: return battle as BattagliaDifendi
func _notte(seme: int) -> void: battle = BattagliaDifendi.crea(map, map.board, seme, squadre[0]); cpu = CpuDifendi.new(seme)
func _saluto() -> String: return "Difendi o Muori: piazzate le difese, poi PRONTI. Il generatore deve vivere"


func start(vs_cpu: bool) -> void:
	in_mano = -1; vista_difese.pulisci()
	super(vs_cpu)
	_mostra_difese()


func _build_ui() -> void:
	super()
	add_child(vista_difese); vista_difese.materiale = map.mats[0] if not map.mats.is_empty() else null
	ui.add_child(pannello)
	pannello.position = Vector2(18, 120)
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
	if in_mano >= 0 and _bd().preparazione():
		var m := {}
		for c in _bd().dove_difesa(in_mano): m[c] = 2
		reach = {}; map.set_marks(m)
		info.visible = true
		info.text = "%s: scegli la casella intorno alla base. Esc annulla" % Difendi.voce(in_mano).nome.to_upper()
	elif _bd().difese.has(hover):
		var d: Dictionary = _bd().difese[hover]
		info.visible = true
		info.text = "%s: %s" % [Difendi.voce(d.tipo).nome.to_upper(), Difendi.voce(d.tipo).dice]
	elif hover == _bd().generatore:
		info.visible = true
		info.text = "GENERATORE: %d/%d. Se cade, l'avamposto cade" % [_bd().generatore_vita, Difendi.GENERATORE_VITA]


func _testo_turno() -> Array:
	var t := super()
	if _bd() != null and _bd().preparazione(): t[1] = "preparazione: piazzate le difese"
	return t


func _regole() -> Array:
	return [["DIFENDI O MUORI", 27, AvvisoOrde.VERDE],
		["Dieci orde all'Avamposto. In mezzo c'e il generatore: se i morti lo buttano giu, avete perso.", 17, Stile.CHIARO],
		["Prima di ogni orda, PREPARAZIONE: rottami per barricate, sacchi, filo e mine; energia per torretta, faro e recinzione elettrica. Poi PRONTI (P).", 17, OTTONE],
		["I morti abbattuti lasciano rottami, l'orda respinta paga e ricarica l'energia. Le torrette restano tra le orde finche hanno colpi.", 17, Stile.CHIARO],
		["I grossi vanno dritti al generatore. Il filo ferisce e rallenta, la mina esplode 3x3, la recinzione scarica chi la tocca, il faro rivela nel buio.", 17, MARCIO],
		["Respinta la decima orda si scappa col pickup. O si difende, o si muore.", 17, VIA]]


func _chiave_regole() -> String: return "difendi_o_muori_spiegate"
func _dice_modo() -> String: return "Difendi o Muori: dieci orde, un generatore, le tue difese."
func _dice_fine(salvi_: int) -> String:
	return "Orde respinte: %d su %d. Generatore: %d/%d. " % [_bd().pulite, Difendi.ORDE, _bd().generatore_vita, Difendi.GENERATORE_VITA] + ("L'avamposto e caduto." if not _bd().generatore_vivo() else ("Serviva arrivare al pickup." if salvi_ < 1 else "E siete fuori."))

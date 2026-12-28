extends "res://partita/partita_colosso.gd"
## UN PACCHETTO ZOMBIE: la storia, la mappa della tappa, le sue cinque ondate, e tra una mappa e l'altra il mercato. Regole: BattagliaCampagna; mappe, ondate e prezzi: Campagna.
## Il viaggio sta in Campagna.corrente e su file: chi smette riprende dall'ultimo mercato. Chi perde ricomincia dalla prima mappa.

var mercato := Mercato.new()
var storia := StoriaPacchetto.new()


func _init() -> void: super(); map.free(); map = Campagna.mappa(Campagna.corrente) if not Campagna.corrente.is_empty() else Campagna.mappa({blocco = Campagna.BLOCCHI[0].id, tappa = 0})


func _bc() -> BattagliaCampagna: return battle as BattagliaCampagna
func _tappa() -> Dictionary: return Campagna.tappa(_bc().viaggio)
func _saluto() -> String: return Campagna.tappa(Campagna.corrente).dice


## Rifare la partita vuol dire rifare la campagna da capo.
func start(vs_cpu: bool) -> void:
	if battle != null:
		Campagna.butta(); Campagna.corrente = {}; get_node("/root/Musica").vai_zombie(); return
	if Campagna.corrente.has("al_mercato"): cover.visible = false; mercato.apri(Campagna.corrente); return   # ripresa: si era fermato qui
	await super(vs_cpu)


## Prima di tutto la storia: sta sopra la partita, che sotto e gia pronta.
func _presenta() -> void: super(); storia.apri(_bc().viaggio)


func _notte(seme: int) -> void:
	if Campagna.corrente.is_empty(): Campagna.corrente = Campagna.nuovo(Campagna.BLOCCHI[0].id, squadre[0], seme % 1000000)
	battle = BattagliaCampagna.parti(map, map.board, Campagna.corrente.duplicate(true)); cpu = CpuColosso.new(seme)


## Il mercato sta su un piano suo: a partita finita la regia puo nascondere il resto dell'HUD.
func _build_ui() -> void:
	super(); round_max = 0; var piano := CanvasLayer.new(); piano.layer = ui.layer + 1; add_child(piano); mercato.visible = false; piano.add_child(mercato); mercato.avanti.connect(_prossima); storia.visible = false; piano.add_child(storia)


## Qui contano le ondate, non i round: niente "turno 1 di 15".
func _refresh() -> void: super(); round_max = 0


func _dei_morti(e: Dictionary, seen: bool) -> void:
	if e.type != "soldi": await super(e, seen); return
	title.queue_redraw()
	if e.perche == "ondata" and e.unit == _bc().living(0)[0].id: _suona("equipaggiamento", Vector3.INF, 0.0); _avvisa("Ondata pulita: +%d soldi a testa" % e.piu)   # uno a soldato: si dice una volta


## La targhetta accanto al tabellone (interfaccia/hud/vestito_hud.gd la chiama): che mappa e, quanti soldi.
func _targa_viaggio(su: Control) -> void:
	if _bc() == null: return
	var r := Rect2(-256, 12, 226, 62); TemaHud.piastra(su, "zombie_piastra", r)
	TemaHud.scrivi(su, TemaHud.FORTE, _tappa().nome, r.position + Vector2(16, 25), 20, Color("efe6d0")); TemaHud.destra(su, TemaHud.TESTO, "mappa %d di 3" % (int(_bc().viaggio.tappa) + 1), r.position + Vector2(210, 25), 17, Color("b9b19e"))
	TemaHud.scrivi(su, TemaHud.TESTO, _di_chi(), r.position + Vector2(16, 50), 17, Color("b9b19e")); TemaHud.destra(su, TemaHud.FORTE, str(_bc().soldi.get(maxi(0, selected), 0)), r.position + Vector2(210, 51), 24, Color("f0c44c"))


## Di chi sono i soldi della targhetta: del soldato scelto, coi suoi morti.
func _di_chi() -> String: var i := maxi(0, selected); return Lingua.t("%s, uccisioni %d") % [Lingua.t(Libreria.NOMI[int(_bc().units[i].role)]), _bc().morti.get(i, 0)]


# --- fine

func _dice_modo() -> String: return "Tre mappe in fila, cinque ondate l'una, il mercato in mezzo."
func _dice_fine(salvi_: int) -> String:
	if salvi_ < 1: return Lingua.t("%s, ondata %d. Si ricomincia dalla prima mappa.") % [Lingua.t(_tappa().nome.capitalize()), Campagna.contata(_bc().viaggio, _bc().ondata)]
	return Lingua.t(Campagna.blocco(_bc().viaggio.blocco).fine) if Campagna.ultima(_bc().viaggio) else Lingua.t("%s è alle spalle. Adesso il mercato.") % Lingua.t(_tappa().nome.capitalize())


func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	super(head, sub, resume, swap); var fine := battle != null and battle.is_over and not resume
	if battle == null: return
	var passa_ := fine and battle.winner == 0 and not Campagna.ultima(_bc().viaggio)
	if fine: if passa_: Campagna.corrente = _bc().esce(); Campagna.salva(Campagna.corrente) 
	if fine and not passa_: Campagna.butta(); Campagna.corrente = {}
	for n in cover_box.find_children("*", "Button", true, false):
		if n.text == "Rigioca" and passa_: n.queue_free()
		elif n.text in ["Rigioca", "Ricomincia " + modo]: n.text = "Ricomincia dalla prima mappa"; n.custom_minimum_size.x = maxf(n.custom_minimum_size.x, 320)
		elif n.text == "Cambia squadra": n.queue_free()
	if passa_: _button("Al mercato", func() -> void: cover.visible = false; mercato.apri(Campagna.corrente)); var b := _fila.get_child(-1); _fila.move_child(b, 0); (b as Button).custom_minimum_size.x = 260; (b as Button).grab_focus()


func _prossima() -> void:
	Campagna.avanti(Campagna.corrente); Campagna.salva(Campagna.corrente); get_node("/root/Musica").vai_zombie()


func _regole() -> Dictionary:
	var r := super(); r.titolo = Campagna.blocco(Campagna.corrente.get("blocco", "")).nome; r.sotto = "tre mappe, quindici ondate"
	r.passi = [["orda", "CINQUE ONDATE A MAPPA", "il morto paga chi lo ammazza"], ["porta", "POI SI ESCE", "chi esce si porta dietro tutto"], ["cassa", "AL MERCATO", "tre carte forti, per chi uccide di più"]]
	return r
func _chiave_regole() -> String: return "foglio_pacchetto"

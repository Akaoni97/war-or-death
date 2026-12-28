extends "res://partita/partita_notte.gd"
## LA CAMPAGNA ZOMBIE: la mappa della tappa, le sue cinque ondate, e tra una mappa e l'altra il mercato. Regole: BattagliaCampagna; mappe, ondate e prezzi: Campagna.
## Il viaggio sta in Campagna.corrente e su file: chi smette riprende dall'ultimo mercato. Chi perde ricomincia dalla prima mappa.

var mercato := Mercato.new()


func _init() -> void: super(); modo = "Campagna zombie"; map.free(); map = Campagna.mappa(Campagna.corrente) if not Campagna.corrente.is_empty() else Campagna.mappa({blocco = Campagna.BLOCCHI[0].id, tappa = 0})


func _bc() -> BattagliaCampagna: return battle as BattagliaCampagna
func _tappa() -> Dictionary: return Campagna.tappa(_bc().viaggio)
func _in_quale() -> String: return "%s  ·  %d di 3" % [_tappa().nome, _bc().viaggio.tappa + 1]
func _saluto() -> String: return Campagna.tappa(Campagna.corrente).dice


## Rifare la partita vuol dire rifare la campagna da capo.
func start(vs_cpu: bool) -> void:
	if battle != null:
		Campagna.butta(); Campagna.corrente = {}; get_node("/root/Musica").vai_zombie(); return
	if Campagna.corrente.has("al_mercato"): cover.visible = false; mercato.apri(Campagna.corrente); return   # ripresa: si era fermato qui
	super(vs_cpu)


func _notte(seme: int) -> void:
	if Campagna.corrente.is_empty(): Campagna.corrente = Campagna.nuovo(Campagna.BLOCCHI[0].id, squadre[0], seme % 1000000)
	battle = BattagliaCampagna.parti(map, map.board, Campagna.corrente.duplicate(true)); cpu = CpuOndate.new(seme)


## Il mercato sta su un piano suo: a partita finita la regia puo nascondere il resto dell'HUD.
func _build_ui() -> void:
	super(); var piano := CanvasLayer.new(); piano.layer = ui.layer + 1; add_child(piano); mercato.visible = false; piano.add_child(mercato); mercato.avanti.connect(_prossima)


func _dei_morti(e: Dictionary, seen: bool) -> void:
	if e.type != "soldi": await super(e, seen); return
	title.queue_redraw(); if e.perche == "ondata": _suona("equipaggiamento", Vector3.INF, 0.0); _avvisa("+%d soldi per il mercato" % e.piu)


## La targhetta accanto al tabellone (interfaccia/hud/vestito_hud.gd la chiama): che mappa e, quanti soldi.
func _targa_viaggio(su: Control) -> void:
	if _bc() == null: return
	var r := Rect2(-256, 12, 226, 62); TemaHud.piastra(su, "zombie_piastra", r)
	TemaHud.scrivi(su, TemaHud.FORTE, _tappa().nome, r.position + Vector2(16, 25), 20, Color("efe6d0")); TemaHud.destra(su, TemaHud.TESTO, "mappa %d di 3" % (int(_bc().viaggio.tappa) + 1), r.position + Vector2(210, 25), 17, Color("b9b19e"))
	TemaHud.scrivi(su, TemaHud.TESTO, "soldi per il mercato", r.position + Vector2(16, 50), 17, Color("b9b19e")); TemaHud.destra(su, TemaHud.FORTE, str(_bc().soldi), r.position + Vector2(210, 51), 24, Color("f0c44c"))


# --- fine

func _dice_modo() -> String: return "Tre mappe in fila, cinque ondate l'una, il mercato in mezzo."
func _dice_fine(salvi_: int) -> String:
	if salvi_ < 1: return "%s, ondata %d. Si ricomincia dalla prima mappa." % [_in_quale(), Campagna.contata(_bc().viaggio, _bc().ondata)]
	return "Quindici ondate, tre mappe: la campagna è vinta." if Campagna.ultima(_bc().viaggio) else "%s è alle spalle. Soldi per il mercato: %d." % [_tappa().nome.capitalize(), _bc().soldi]


func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	super(head, sub, resume, swap); var fine := battle != null and battle.is_over and not resume
	if battle == null: return
	var passa_ := fine and battle.winner == 0 and not Campagna.ultima(_bc().viaggio)
	if fine: if passa_: Campagna.corrente = _bc().esce(); Campagna.salva(Campagna.corrente) 
	if fine and not passa_: Campagna.butta(); Campagna.corrente = {}
	for n in cover_box.find_children("*", "Button", true, false):
		if n.text == "Rigioca" and passa_: n.queue_free()
		elif n.text in ["Rigioca", "Ricomincia " + modo]: n.text = "Ricomincia la campagna"; n.custom_minimum_size.x = maxf(n.custom_minimum_size.x, 260)
		elif n.text == "Cambia squadra": n.queue_free()
	if passa_: _button("Al mercato", func() -> void: cover.visible = false; mercato.apri(Campagna.corrente)); var b := _fila.get_child(-1); _fila.move_child(b, 0); (b as Button).custom_minimum_size.x = 260; (b as Button).grab_focus()


func _prossima() -> void:
	Campagna.avanti(Campagna.corrente); Campagna.salva(Campagna.corrente); get_node("/root/Musica").vai_zombie()


func _regole() -> Dictionary:
	var r := super(); r.titolo = "CAMPAGNA"; r.sotto = "tre mappe, quindici ondate"
	r.passi = [["orda", "CINQUE ONDATE A MAPPA", "ogni morto e ogni ondata danno soldi"], ["porta", "POI SI ESCE", "chi esce si porta dietro tutto"], ["cassa", "AL MERCATO", "potenziamenti che restano, carte e roba"]]
	return r
func _chiave_regole() -> String: return "foglio_campagna"

extends "res://partita/partita_colosso.gd"
## UN PACCHETTO ZOMBIE: la storia, la mappa della tappa, le sue cinque ondate, e tra una mappa e l'altra il mercato. Regole: BattagliaCampagna; mappe, ondate e prezzi: Campagna.
## Il viaggio sta in Campagna.corrente e su file: chi smette riprende dall'ultima ondata cominciata, dall'inizio della mappa o dal mercato. Chi perde ricomincia dalla prima mappa.

var mercato := Mercato.new()
var storia := StoriaPacchetto.new()
var _ripresa := false                  # si sta rimettendo una partita lasciata a meta: niente storia
var _salvato := 0                      # l'ultimo punto salvato: 1-5 le ondate, 6 l'uscita aperta
var _in_targa := ""                    # partita salvata, partita ripresa
var _salvato_ora := -9999              # millesimi: la targhetta lo dice per un po'
var _giu: Array[Dictionary] = []       # ripari caduti e muri sfondati finora: per rimetterli giu alla ripresa


func _init() -> void: super(); map.free(); map = Campagna.mappa(Campagna.corrente) if not Campagna.corrente.is_empty() else Campagna.mappa({blocco = Campagna.BLOCCHI[0].id, tappa = 0})


func _bc() -> BattagliaCampagna: return battle as BattagliaCampagna
func _tappa() -> Dictionary: return Campagna.tappa(_bc().viaggio)
func _saluto() -> String: return Campagna.tappa(Campagna.corrente).dice
func _avvisa(t: String) -> void: if not _ripresa: super(t)   # chi riprende il saluto l'ha gia avuto


## Rifare la partita vuol dire rifare la campagna da capo.
func start(vs_cpu: bool) -> void:
	if battle != null:
		Campagna.butta(); Campagna.corrente = {}; get_node("/root/Musica").vai_zombie(); return
	if Campagna.corrente.has("al_mercato"): cover.visible = false; mercato.apri(Campagna.corrente); return   # ripresa: si era fermato qui
	var a_meta: Dictionary = Campagna.corrente.get("in_corso", {}); Campagna.corrente.erase("in_corso"); _ripresa = not a_meta.is_empty(); _salvato = 0; _giu.clear()
	await super(vs_cpu)
	if _ripresa: await _riprendi(a_meta)


## Prima di tutto la storia: sta sopra la partita, che sotto e gia pronta. Chi riprende l'ha gia letta.
func _presenta() -> void:
	super(); if not _ripresa: storia.apri(_bc().viaggio)


# --- si salva da sola quando comincia un'ondata, e quando si apre l'uscita (Luca, 29/12/2026)

## I morti hanno finito e tocca alla squadra: se e cominciata un'ondata nuova, il punto e questo.
func _chiude_giro() -> void:
	var g := game; await super()
	if g == game: _fotografa()


func _fotografa() -> void:
	var b := _bc()
	if b == null or _online() or b.is_over or b.current_team != 0 or b.fase == BattagliaOndate.Fase.PAUSA: return
	var fuga := b.fase == BattagliaOndate.Fase.FUGA; var n := b.ondata + int(fuga)
	if n <= _salvato: return
	_salvato = n; var v := b.viaggio.duplicate(true)
	v.in_corso = {ondata = b.ondata, fuga = fuga, foto = Campagna.stringi(Fotografia.scatta(b, [cpu, cronaca])), scena = {salvato = n, conti = conti.duplicate(), salvi_vita = salvi_vita.duplicate(), visti = _visti.keys(), divisi = divisi.duplicate() if in_due else [], giu = _giu.duplicate(true)}}
	Campagna.salva(v); _dice_targa("partita salvata")


## Una riga nella targhetta della mappa, per quattro secondi: non copre niente.
func _dice_targa(t: String) -> void: _in_targa = t; _salvato_ora = Time.get_ticks_msec(); title.queue_redraw(); get_tree().create_timer(4.1).timeout.connect(title.queue_redraw)


## La partita e appena nata sulla stessa mappa: diventa quella lasciata, senza rivedere niente.
func _riprendi(a_meta: Dictionary) -> void:
	var g := game; var foto := Campagna.allarga(a_meta.get("foto", {})); _ripresa = false
	if not Fotografia.rimetti(battle, foto, [cpu, cronaca]):   # un salvataggio rovinato, o di una mappa che intanto e cambiata: si rifa la mappa dall'inizio
		storia.apri(_bc().viaggio); return
	var sc: Dictionary = a_meta.scena; busy = true; selected = -1
	_salvato = sc.salvato; conti.merge(sc.conti, true); salvi_vita = sc.salvi_vita; _giu.assign(sc.giu)
	if in_due and sc.divisi.size() == divisi.size(): divisi = sc.divisi.map(func(x: int) -> int: return COMPUTER if x >= nomi.size() else x)   # nei salvataggi di prima il computer era il 2
	for p in pieces.slice(Battle.IN_SQUADRA): p.queue_free()
	pieces.resize(Battle.IN_SQUADRA); scudi.resize(Battle.IN_SQUADRA); _ante_di = null; _nuovi()
	for c in _z().posti:
		if not segni.has(c): _segna(c); segni[c].scale = Vector3.ONE * 0.5
	for e in _giu: _rimetti_giu(e)
	for u in battle.units: pieces[u.id].hp = u.hp; pieces[u.id].cell = u.cell; pieces[u.id].position = Mappa.at(u.cell)
	for z in _bc().attaccati(): if _grosso() != null: (pieces[z.id] as PedinaMozzato).attacca(_grosso(), maxi(0, z.attacco), z.maturo, true)
	for z in _bc().living(1): if pieces[z.id] is PedinaMozzato and not BattagliaColosso.attaccato(z): (pieces[z.id] as PedinaMozzato).stato = PedinaMozzato.LIBERO
	for id: int in sc.visti: if id < pieces.size() and pieces[id].hp <= 0: _visti[id] = true; pieces[id].steso([])
	if not _z().uscita.is_empty(): _apri_porta(_z().uscita)
	await _online_sincronizza_pedine()
	if g != game: return
	barra_mana.mostra(_bm().mana, 0, false, true); busy = false; _select_next(); _refresh(); _dice_targa("partita ripresa")
	if in_due: _tocca_detto = []; await _tocca_a()


func _applica(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a)
	for e in ev: if e.type in ["cover", "colosso_sfonda"]: _giu.append(e.duplicate(true))
	return ev


## I muri li apre gia _terreno, qui le cose: com'erano dopo il colpo, senza rumore.
func _rimetti_giu(e: Dictionary) -> void:
	if effetti.danni == null: return
	if e.type == "cover":
		if e.has("cade"): effetti.danni.cade(e.celle, e.cade, e.verso, e.a_piedi, Mappa.at(e.da))
		else: effetti.danni.rovina(e.celle, 3 if e.giu else mini(e.colpi, 2), Mappa.at(e.da))
		return
	for x: Array in e.cose:
		effetti.danni.rovina(x[1], 3, Mappa.at(e.celle[4]))
		for c: Vector2i in x[1]: _schiaccia(c, Mappa.at(e.celle[4]))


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
	var r := Rect2(-326, 12, 296, 62); TemaHud.piastra(su, "zombie_piastra", r)
	TemaHud.scrivi(su, TemaHud.FORTE, _tappa().nome, r.position + Vector2(16, 25), 20, Color("efe6d0")); TemaHud.destra(su, TemaHud.TESTO, _in_targa if Time.get_ticks_msec() - _salvato_ora < 4000 else "mappa %d di 3" % (int(_bc().viaggio.tappa) + 1), r.position + Vector2(280, 25), 17, Color("b9b19e"))
	TemaHud.scrivi(su, TemaHud.TESTO, _di_chi(), r.position + Vector2(16, 50), 17, Color("b9b19e")); TemaHud.destra(su, TemaHud.FORTE, str(_bc().soldi.get(maxi(0, selected), 0)), r.position + Vector2(280, 51), 24, Color("f0c44c"))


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

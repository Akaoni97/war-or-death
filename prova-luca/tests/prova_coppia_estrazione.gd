extends "res://tests/coppia_gioca.gd"
## Estrazione in due sullo stesso computer, Uffici e Banca (Bottino): due operatori a testa, il quinto al computer. I due vanno alla chiave e all'uscita coi bot di prova; la roba torna nell'armadio di casa. Senza schermo.
var guida: CpuTattica

func _init() -> void: _run()


func _run() -> void:
	Armadio.cartella = "user://prova_coppia_estr/"; DirAccess.make_dir_recursive_absolute(Armadio.cartella)
	# regole piccole: armadio diviso, chi e uscito non e perso
	var a := Armadio.new(); a.proprietario = "prova"; a.posti[0].arma = "mulo"; a.posti[1].arma = "tasso"; a.posti[4].arma = "volpe"; a.parte([0, 4], 77)
	ok("partono solo i suoi, la pistola dell'altro resta a casa", a.posti[0].arma == "" and a.posti[4].arma == "" and a.posti[1].arma == "tasso" and Armadio.apri("prova").partiti == [0, 4] and Armadio.apri("prova").partita == 77)
	var e := range(5).map(func(i: int) -> Dictionary: return {vivo = i != 4, arma = "calabrone", altra = "", roba = [], sacco = i < 3}); a.rientra(e)
	ok("tornano solo i suoi, i sacchi valgono per tutti", a.posti[0].arma == "calabrone" and a.posti[1].arma == "tasso" and a.posti[4].arma == "" and a.soldi == 3 and a.conti.usciti == 1 and a.conti.caduti == 1 and a.ultimi == [true, true, true, true, false])
	a.parte([1], 78); a = Armadio.apri("prova"); ok("se salta tutto torna quello che era partito", a.recupera() and a.posti[1].arma == "tasso" and a.posti[0].arma == "calabrone")
	Estrazione.usa("uffici"); var m := MappaEstrazione.new(); m.build_rules(); var b := BattagliaEstrazione.crea(m.board, m.partenze[0], 5, "codici"); b.units[0].uscito = true
	ok("chi e uscito non fa passare il quinto", Eredita.passa(b, [0, 1, 0, 1, 9], 9).is_empty()); b.units[1].hp = 0; ok("chi perde un uomo lo prende", Eredita.passa(b, [0, 1, 0, 1, 9], 9) == {a = 1, chi = 4, posto = 4}); m.free()
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
	await una("estrazione", "tesserino", BotEstrazione.new(false, false)); await una("banca", "banca", BotBanca.new("tutti"))
	print("ERRORI %d" % bad); quit(bad)


func casa(scena: String) -> Armadio: return Covo.entra() if scena == "banca" else Armadio.apri()


func una(scena: String, storia: String, bot: CpuTattica) -> void:
	storti.clear(); turni = {0: 0, 1: 0, 9: 0}; mosse = 0; guida = bot; load("res://partita/partita_estrazione.gd").prossima = {storia = storia}   # come dal menu: il colpo si sa prima di aprire la scena
	await prepara("res://partita/partita_%s.tscn" % scena, [1, 0, 9, 0, 1], 11)
	var a := casa(scena); a.posti[0].arma = "mulo"; load("res://partita/partita_estrazione.gd").prossima = {armadio = a, equip = a.parte(), storia = storia}
	root.get_node("Musica").pending = 1; root.add_child(g); await attesa(pronto); print("--- ", scena)
	ok("parte in due, coi nomi, comincia il primo", g.in_due and g.nomi == ["Luca", "Nicholas"] and g.tocca == 0 and g.selected in [1, 3] and g._es().storia.id == storia); g._select(2); ok("il quinto non si comanda", g.selected != 2)
	var fine := Time.get_ticks_msec() + 60000; var quinto := 0; var u: Unit = g.battle.units[2]; var prima := u.cell; var round_ := 0; var ultimo := -1
	while not g.battle.is_over and Time.get_ticks_msec() < fine:
		if not await attesa(pronto): storti.append("fermo al round %d, tocca %d" % [g.battle.round_number, g.tocca]); break
		if g.battle.is_over: break
		if g.battle.round_number == round_ and ultimo in [0, 1] and g.tocca != ultimo and not g.liberi(ultimo).is_empty(): storti.append("%d interrotto al round %d" % [ultimo, round_])
		round_ = g.battle.round_number; ultimo = g.tocca; await turno()
		if u.cell != prima: quinto += 1; prima = u.cell
	print("round %d, turni %s, mosse %d, quinto %d, usciti %s, vince %d, storti %s" % [g.battle.round_number, turni, mosse, quinto, g._es().usciti().map(func(x: Unit) -> int: return x.id), g.battle.winner, storti.slice(0, 5)])
	ok("ognuno finisce i suoi prima dell'altro e nessuno tocca gli altri", storti.is_empty() and turni[0] > 2 and turni[1] > 2); ok("il quinto fa la sua parte", quinto > 2); ok("la spedizione arriva alla fine", g.battle.is_over)
	await attesa(func() -> bool: return g.cover.visible); a = casa(scena); ok("la roba e tornata a casa, quella di chi e uscito", a.fuori.is_empty() and a.ultimi.count(true) == g._es().usciti().size() and a.conti.usciti == g._es().usciti().size())
	g._torna_armadio(); await process_frame; ok("al Comando c'e scritto chi comanda chi", g.preparazione._di_chi(0)[0] == "NICHOLAS" and g.preparazione._di_chi(2)[0] == "COMPUTER" and g.preparazione._mio(0))
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
	g.queue_free(); await process_frame; await process_frame


## Come un_turno, ma con la testa dei bot di prova dell'Estrazione.
func turno() -> void:
	var chi: int = g.tocca; var suoi: Array[Unit] = g.liberi(chi).filter(g._da_fare)
	if suoi.is_empty() and g._finito(): await g.end_turn(); return
	if suoi.is_empty(): storti.append("tocca a %d ma non ha nessuno" % chi); g.end_turn(); return
	var altri: Array = g.battle.living(0).filter(func(x: Unit) -> bool: return g._di(x.id) != chi)
	if not altri.is_empty(): g._select(altri[0].id); if g.selected == altri[0].id: storti.append("%d ha preso il soldato di un altro" % chi)
	turni[chi] += 1; var u := suoi[randi() % suoi.size()]; g._select(u.id); var giro: int = g._giri; var n := 0
	while giro == g._giri and not g.battle.is_over and n < 8:
		var a: Dictionary = guida._pensa(g.battle, u); n += 1; mosse += 1
		if a.is_empty(): break
		await g._act(a)
	if giro == g._giri and not g.battle.is_over: g._posa(u.id); if g._finito(): await g.end_turn()

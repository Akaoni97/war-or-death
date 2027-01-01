extends "res://tests/prova_coppia_estrazione.gd"
## Estrazione e Bottino in tre: sei operatori vestiti dal Comando, due a testa. Coi bot di prova fino all'uscita. Senza schermo.
func _run() -> void:
	Armadio.cartella = "user://prova_tre_estr/"; DirAccess.make_dir_recursive_absolute(Armadio.cartella)
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
	await tre("estrazione", "tesserino", BotEstrazione.new(false, false)); await tre("banca", "banca", BotBanca.new("tutti"))
	print("ERRORI %d" % bad); quit(bad)


func tre(scena: String, storia: String, bot: CpuTattica) -> void:
	guida = bot; var P = load("res://partita/partita_estrazione.gd"); P.prossima = {storia = storia}; Giocatori.imposta(3)
	var a := casa(scena); a.posti[5].arma = "mulo"; P.prossima = {armadio = a, equip = a.parte(), storia = storia}
	await in_tre("partita_" + scena, 11, 40, turno)
	ok("il sesto ha la sua arma", g._es().storia.id == storia and g.battle.units[5].armamento == "mulo" or g.battle.units[5].altra == "mulo")
	if g.battle.is_over: a = casa(scena); ok("a casa torna la roba di chi e uscito, anche del sesto", a.fuori.is_empty() and a.ultimi.size() == 6 and a.ultimi.count(true) == g._es().usciti().size())
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
	await via()

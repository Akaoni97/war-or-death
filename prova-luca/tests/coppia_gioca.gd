extends SceneTree
## Aiuto per prova_coppia_*.gd: una modalita giocata in due sullo stesso computer, passando dai comandi veri della scena. Non e una prova: non comincia per prova_.
var bad := 0; var g: Node; var turni := {0: 0, 1: 0, 2: 0}; var storti: Array[String] = []; var mosse := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1


func prepara(scena: String, d: Array, seme: int) -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Carriera.file = "user://prova_carriera_coppia.cfg"; await process_frame; seed(seme); Engine.time_scale = 60.0
	var m := root.get_node("Musica"); m.nomi = ["Luca", "Nicholas"] as Array[String]; m.in_due = true; m.divisi = d
	g = load(scena).instantiate()


func attesa(quando: Callable, giri := 40000) -> bool:
	var t := 0
	while not quando.call() and t < giri: t += 1; await process_frame
	return t < giri


## Tocca a uno dei due, il mondo e fermo e nessuno sta gia muovendo.
func pronto() -> bool: return g.battle.is_over or not g.busy and g._my_turn()


## Un turno di un giocatore: sceglie un suo soldato libero, lo usa come farebbe il computer, poi passa.
func un_turno() -> void:
	var chi: int = g.tocca; var suoi: Array[Unit] = g.liberi(chi).filter(g._da_fare); var altri: Array = g.battle.living(0).filter(func(u: Unit) -> bool: return g._di(u.id) != chi)
	if suoi.is_empty() and g._finito(): await g.end_turn(); return
	if suoi.is_empty(): storti.append("tocca a %d ma non ha nessuno" % chi); g.end_turn(); return
	if not altri.is_empty(): g._select(altri[0].id); if g.selected == altri[0].id: storti.append("%d ha preso il soldato di un altro" % chi)
	turni[chi] += 1; var u := suoi[randi() % suoi.size()]; g._select(u.id)
	if g.selected != u.id: storti.append("non si sceglie %d" % u.id)
	var giro: int = g._giri; var n := 0
	while giro == g._giri and not g.battle.is_over and n < 8:
		var a: Dictionary = g._mossa_bot(u); n += 1; mosse += 1
		if a.is_empty(): break
		await g._act(a)
	if giro == g._giri and not g.battle.is_over: g._posa(u.id); if g._finito(): await g.end_turn()

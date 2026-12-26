extends SceneTree
## godot --headless --path . -s res://tests/prova_porte_partite.gd
## Partite intere del computer con le porte (Porte): DeathMatch sulle tre mappe e notti nel Supermercato con le stanze. Nessuno resta murato, nessuna mossa rifiutata.
const P := preload("res://partita/partita_tattica.gd")
var bad := 0


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)


func _init() -> void:
	await process_frame; _mappe(); _notti()
	print("PROVA PORTE PARTITE: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _mappa(quale: String) -> Mappa: var m: Mappa = {"Uffici": MappaUffici, "Ospedale": MappaOspedale, "Supermercato": MappaSupermercato}[quale].new(); m.build_rules(); return m
func _super() -> MappaSupermercatoZombie: Sviluppatori.imposta("porte", true, false); var m := MappaSupermercatoZombie.new(); m.build_rules(); Sviluppatori.imposta("porte", false, false); return m


## Il computer apre, e nelle partite intere nessuno resta fermo e nessuna mossa e rifiutata.
func _mappe() -> void:
	for nome: String in Porte.MAPPE:
		var m := _mappa(nome); var finite := 0; var aperte := 0; var rifiutate := 0; var round_ := 0
		for sd in 4:
			seed(sd); var t := TavolaCarte.da(m.board); Porte.sorteggia(m, t, sd); var b := P.crea(t, sd, m.partenze, m.casse_carte); Inizio.applica(b, m.nome, sd % 2); var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var k := 0
			while not b.is_over and k < 6000:
				k += 1; var a: Dictionary = ai[b.current_team].choose(b); var ev := b.apply(a); if ev.is_empty(): rifiutate += 1; print("rifiutata ", a); break
				aperte += int(a.type == "apre")
			finite += int(b.is_over); round_ += b.round_number
		ok("%s: 4 partite, %d porte aperte dal computer, %.1f round" % [nome, aperte, round_ / 4.0], finite == 4 and rifiutate == 0); m.free()


func _notti() -> void:
	var m := _super(); var finite := 0; var rifiutate := 0; var aperte := [0, 0]; var pulite := 0
	for sd in 3:
		seed(sd); var b := BattagliaMana.crea(m, m.tavola(m.board), 60 + sd, Battle.SQUAD); var c := [CpuSuperstite.new(), CpuOndate.new(sd)]; var k := 0
		while not b.is_over and k < 4000:
			k += 1; var chi := b.current_team; var a: Dictionary = c[chi].choose(b)
			if b.apply(a).is_empty(): rifiutate += 1; print("rifiutata ", a); break
			aperte[chi] += int(a.type == "apre")
		finite += int(b.is_over); pulite += b.pulite
	ok("tre notti con le porte: %d aperte dai soldati, %d dai morti, %d orde respinte" % [aperte[0], aperte[1], pulite], finite == 3 and rifiutate == 0 and aperte[0] > 0); m.free()

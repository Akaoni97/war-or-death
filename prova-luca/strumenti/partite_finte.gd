extends SceneTree
## Partite computer contro computer su una mappa, per misurare durata, mira e quanto vale cominciare. Non entra nel gioco.
##   MAPPA=trincee DA=1000 N=100 SECONDI=80 godot --headless --path prova-luca -s res://strumenti/partite_finte.gd
## Comincia una volta la squadra 0 e una la 1, cosi la meta della mappa non conta. Per numeri buoni servono almeno 300 partite: piu copie insieme, con DA diversi.
const P := preload("res://partita/partita_tattica.gd")


func _init() -> void:
	var nome := OS.get_environment("MAPPA"); var da := int(OS.get_environment("DA")); var n := maxi(1, int(OS.get_environment("N"))); var secondi := maxi(10, int(OS.get_environment("SECONDI"))); var t0 := Time.get_ticks_msec()
	var mappe := {magazzino = Mappa, uffici = MappaUffici, favela = MappaFavela, trincee = MappaTrincee, ospedale = MappaOspedale, supermercato = MappaSupermercato}
	if not mappe.has(nome): print("MAPPA: una di ", mappe.keys()); quit(1); return
	var m: Mappa = mappe[nome].new(); m.build_rules(); var q := {partite = 0, vince_chi_comincia = 0, vince_squadra_0 = 0, pari = 0, round = 0, tiri = 0, presi = 0, tiri_al_riparo = 0, presi_al_riparo = 0}
	for s in range(da, da + n):
		if Time.get_ticks_msec() - t0 > secondi * 1000: break
		seed(s); var primo := s % 2; var b := P.crea(TavolaCarte.da(m.board), s, m.partenze, m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE); Inizio.applica(b, m.nome, primo)
		var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var k := 0
		while not b.is_over and k < 6000:
			k += 1; var ev: Array[Dictionary] = b.apply(ai[b.current_team].choose(b)); if ev.is_empty(): print("MOSSA RIFIUTATA, seme ", s); break
			for e in ev:
				if e.type != "shot" or e.get("guardia", false) or e.get("reazione", false): continue
				q.tiri += 1; q.presi += int(e.hit)
				if b.board.is_covered(b.units[e.target].cell, b.units[e.unit].cell): q.tiri_al_riparo += 1; q.presi_al_riparo += int(e.hit)
		q.partite += 1; q.round += b.round_number; q.vince_chi_comincia += int(b.winner == primo); q.vince_squadra_0 += int(b.winner == 0); q.pari += int(b.winner != 0 and b.winner != 1)
	print("%s: %d partite, vince chi comincia %.0f%%, squadra 0 %.0f%%, %.1f round, a segno %.0f%%, contro chi e al riparo %.0f%%" % [nome, q.partite, 100.0 * q.vince_chi_comincia / q.partite, 100.0 * q.vince_squadra_0 / q.partite, float(q.round) / q.partite, 100.0 * q.presi / maxi(1, q.tiri), 100.0 * q.presi_al_riparo / maxi(1, q.tiri_al_riparo)])
	print(JSON.stringify(q)); m.free(); quit()

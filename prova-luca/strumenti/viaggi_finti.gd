extends SceneTree
## Pacchetti zombie interi, computer contro computer, col mercato in mezzo: quanto sono duri, quanti soldi girano e chi arriva alle carte forti. Non entra nel gioco.
##   DA=1000 N=20 SECONDI=55 godot --headless --path prova-luca -s res://strumenti/viaggi_finti.gd
## SPESA=no: nessuno compra niente, per vedere quanto pesa il mercato. TAPPA=2: si parte da quella mappa, con la squadra nuova.

func _init() -> void:
	var da := int(OS.get_environment("DA")); var n := maxi(1, int(OS.get_environment("N"))); var secondi := maxi(10, int(OS.get_environment("SECONDI"))); var t0 := Time.get_ticks_msec(); var spesa := OS.get_environment("SPESA") != "no"
	var mappe := []; for i in 3: var m := Campagna.mappa({blocco = Campagna.BLOCCHI[0].id, tappa = i}); m.build_rules(); mappe.append(m)
	for s in range(da, da + n):
		if Time.get_ticks_msec() - t0 > secondi * 1000: break
		seed(s); var v := Campagna.nuovo(Campagna.BLOCCHI[0].id, Battle.SQUAD, s); var riga := "VIAGGIO %d" % s; v.tappa = int(OS.get_environment("TAPPA"))
		while true:
			var m: Mappa = mappe[v.tappa]; var b := BattagliaCampagna.parti(m, m.call("tavola", m.board), v); var ai := [CpuSuperstite.new(), CpuColosso.new(s)]; var k := 0; var boss := 0
			while not b.is_over and k < 6000:
				k += 1; var a: Dictionary = ai[b.current_team].choose(b); var ev := b.apply(a)
				if ev.is_empty(): print("RIFIUTATA ", s, " ", a); break
				for e in ev: boss += int(e.type == "boss")
			riga += " | %d: %s ondate %d boss %d salvi %d round %d morti %s soldi %s" % [v.tappa + 1, "ok" if b.winner == 0 else ("PERSA" if b.is_over else "FERMA"), b.pulite, boss, b.salvi.size(), b.round_number, b.morti.values(), b.soldi.values()]
			if b.winner != 0 or Campagna.ultima(v): break
			v = b.esce(); var prese := []
			if spesa:
				for i in v.squadra.size():   # prima le forti, poi la base
					for d: String in ["danno", "azione", "mira", "muto", "scudo", "vita", "benda"]: if Campagna.compra(v, i, d): prese.append("%d%s" % [i, d])
			riga += " podio %s compra %s" % [Campagna.podio(v), " ".join(prese)]; Campagna.avanti(v)
		print(riga)
	for m: Mappa in mappe: m.free()
	quit()

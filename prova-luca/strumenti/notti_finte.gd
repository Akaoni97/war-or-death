extends SceneTree
## Notti intere contro i morti, computer contro computer: quattro soldati alla buona (CpuSuperstite) e il quinto operatore (CpuCompagno), che muove per ultimo come nel gioco.
## Serve a vedere se il quinto aiuta e quanto sono dure le orde. Non entra nel gioco.
##   MAPPA=supermercato DA=1000 N=20 SECONDI=50 godot --headless --path prova-luca -s res://strumenti/notti_finte.gd
## DILLO=1 racconta chi fa male al quinto, e quando.
## TESTA=percorso di un altro script per il quinto, per confrontare. Piu copie insieme con DA diversi: per numeri buoni almeno 60 notti.

func _init() -> void:
	Andatura.spenta = OS.get_environment("SENZA_PASSO") != ""   # SENZA_PASSO=1: come si giocava prima di Andatura, per confrontare
	Presa.spenta = OS.get_environment("SENZA_PRESA") != ""      # SENZA_PRESA=1: ogni attacco morde, come prima di Presa
	var nome := OS.get_environment("MAPPA"); var da := int(OS.get_environment("DA")); var n := maxi(1, int(OS.get_environment("N"))); var secondi := maxi(10, int(OS.get_environment("SECONDI"))); var t0 := Time.get_ticks_msec()
	var dillo := OS.get_environment("DILLO") != ""; var testa := OS.get_environment("TESTA"); var dove := {supermercato = MappaSupermercatoZombie, presidio = MappaPresidio}
	if not dove.has(nome): print("MAPPA: una di ", dove.keys()); quit(1); return
	var m: Mappa = dove[nome].new(); m.build_rules(); var script: GDScript = load(testa) if testa != "" else CpuCompagno
	var q := {notti = 0, orde = 0, vinte = 0, rifiutate = 0, turni = 0, scotta = 0, solo = 0, accanto = 0, lontano = 0.0, caduto = 0, casse_sue = 0, casse = 0, mosse = {}, orda_fine = {}, ms = 0, round = 0, cauto = 0, normale = 0, corsa = 0, sfiancati = 0, mancati = 0, graffi = 0, morsi = 0, morsi_primi = 0, colpi_primi = 0, afferrati = 0}
	for s in range(da, da + n):
		if Time.get_ticks_msec() - t0 > secondi * 1000: break
		seed(s); var b: BattagliaMana = BattagliaPresidio.crea(m, m.tavola(m.board), s, Battle.SQUAD); var quinto := s % 5
		var ai := [CpuSuperstite.new(), CpuOndate.new(s)]; var bot: Cpu = script.new(); var k := 0
		while not b.is_over and k < 5000:
			k += 1
			if b.current_team == 1:
				var ev := b.apply(ai[1].choose(b)); var lui := b.units[quinto] as UnitaCarte
				if ev.is_empty(): q.rifiutate += 1; print("RIFIUTATA (morti), seme ", s); break
				for e in ev:
					if e.type == "lunge": q.mancati += 1
					elif e.type == "bite": var g: int = b.presa.get(e.target, 0); q["morsi" if e.vero else "graffi"] += 1; q.colpi_primi += int(g == 1); q.morsi_primi += int(g == 1 and e.vero); q.afferrati += int(g >= Presa.TIENE)
				for e in ev: if dillo and e.get("target", e.get("unit", -1)) == quinto and e.type in ["bite", "lash", "vomit", "hook", "hurt", "trample"]: print("  seme %d orda %d fase %d round %d: %s da %s, %d danni, resta %d, ruolo %d, lui %s amici %s" % [s, b.ondata, b.fase, b.round_number, e.type, Zombie.TIPI[b.zombie(e.unit).tipo].nome if e.has("target") else e.get("causa", ""), e.get("damage", 0), lui.hp, lui.role, lui.cell, b.living(0).filter(func(x: Unit) -> bool: return x != lui).map(func(x: Unit) -> Vector2i: return x.cell)])
				continue
			var u := b.units[quinto] as UnitaCarte; var suo := u.ap; u.ap = 0
			var a: Dictionary = ai[0].choose(b); u.ap = suo
			if a.type != "end_turn":
				if a.type == "search" and b.posti.get(a.to, "") == Ondate.CASSA: q.casse += 1
				var fatta := b.apply(a); if a.type == "move" and Andatura.vale(b.units[a.unit]): var x := b.units[a.unit] as UnitaCarte; q[["", "cauto", "normale", "corsa"][x.andatura]] += 1; q.sfiancati += int(x.fiato == 2)
				if fatta.is_empty(): q.rifiutate += 1; print("RIFIUTATA (squadra), seme ", s, " ", a); break
				continue
			for i in 8:
				if not u.is_alive() or b.is_over or b.current_team != 0: break
				var altri := {}
				for x in b.living(0): if x != u: altri[x] = x.ap; x.ap = 0
				var t := Time.get_ticks_usec(); a = bot.choose(b); q.ms = maxi(q.ms, (Time.get_ticks_usec() - t) / 1000)
				for x: Unit in altri: x.ap = altri[x]
				if a.get("unit", -1) != u.id: break
				q.mosse[a.type] = q.mosse.get(a.type, 0) + 1
				if a.type == "search" and b.posti.get(a.to, "") == Ondate.CASSA: q.casse += 1; q.casse_sue += 1
				if b.apply(a).is_empty(): q.rifiutate += 1; print("RIFIUTATA (quinto), seme ", s, " ", a); break
			if b.is_over: break
			if u.is_alive():
				q.turni += 1; q.scotta += int(b._tav().fuoco.has(u.cell) or b.acido.has(u.cell) or b.spore.has(u.cell))
				var amici := b.living(0).filter(func(x: Unit) -> bool: return x != u)
				if not amici.is_empty(): var d: float = amici.map(func(x: Unit) -> float: return Vector2(x.cell - u.cell).length()).min(); q.lontano += d; q.solo += int(d > 6.0)
				q.accanto += int(b.living(1).any(func(z: Unit) -> bool: return b._accanto(z.cell, u.cell)))
			if b.current_team == 0: b.apply({type = "end_turn"})
		q.notti += 1; q.round += b.round_number; q.orde += b.pulite; q.vinte += int(b.winner == 0); q.caduto += int(not b.units[quinto].is_alive() and quinto not in b.salvi); q.orda_fine[b.ondata] = q.orda_fine.get(b.ondata, 0) + 1
	print(JSON.stringify(q)); m.free(); quit()

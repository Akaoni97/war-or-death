extends SceneTree
## La partita fotografata a ogni ondata e quella vera: rimessa su una partita nuova, passando dal file, le due vanno avanti uguali mossa per mossa. Su tutte e tre le mappe del pacchetto.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()


func _nuova(v: Dictionary) -> BattagliaCampagna:
	var m := Campagna.mappa(v); var t: Board = m.tavola(TavolaCarte.da(m.board)) if m.has_method("tavola") else TavolaZombie.nuova(TavolaCarte.da(m.board), []); m.free.call_deferred()
	return BattagliaCampagna.parti(m, t, v.duplicate(true))


func _impronta(b: Battle, altri: Array) -> int: return var_to_bytes(Fotografia.scatta(b, altri)).hex_encode().hash()


## Una mossa, di chiunque sia il turno. Quello che e successo.
func _mossa(b: BattagliaCampagna, io: Cpu, loro: Cpu) -> Array:
	var a := io.choose(b) if b.current_team == 0 else loro.choose(b); var ev := b.apply(a)
	if ev.is_empty():
		if b.current_team == 1 and a.get("unit", -1) >= 0: b.zombie(a.unit).fermo = true
		elif b.current_team == 0: ev = b.apply({type = "end_turn"})
	return [a, ev]


func _run() -> void:
	await process_frame; Presa.spenta = true
	for tappa in 3:
		var v := Campagna.nuovo("via_di_casa", Battle.SQUAD, 40 + tappa); v.tappa = tappa
		var b := _nuova(v); var io := CpuSuperstite.new(); var loro := CpuColosso.new(9); var foto := {}; var viste := []; var saltati := {}; var diverse := []; var mosse := 0; var piu_lento := 0; var peso := 0; var fine := Time.get_ticks_msec() + 10000
		while not b.is_over and Time.get_ticks_msec() < fine and viste.size() < 5:
			for u: UnitaCarte in b.living(0): u.hp = u.max_hp
			_mossa(b, io, loro)
			if b.current_team != 0 or b.ondata < 1 or b.ondata in viste: continue
			viste.append(b.ondata); var t := Time.get_ticks_msec(); foto = Fotografia.scatta(b, [io, loro]); for s: String in foto.saltati: saltati[s] = true
			var byte := var_to_bytes(foto).compress(FileAccess.COMPRESSION_ZSTD); piu_lento = maxi(piu_lento, Time.get_ticks_msec() - t); peso = maxi(peso, byte.size())
			var b2 := _nuova(v); var io2 := CpuSuperstite.new(); var loro2 := CpuColosso.new(1)
			if not Fotografia.rimetti(b2, bytes_to_var(byte.decompress(var_to_bytes(foto).size(), FileAccess.COMPRESSION_ZSTD)), [io2, loro2]): diverse.append("ondata %d: non si rimette" % b.ondata); continue
			if _impronta(b, [io, loro]) != _impronta(b2, [io2, loro2]): diverse.append("ondata %d: parte diversa" % b.ondata); continue
			var da := b.ondata; var k := 0
			while k < 60 and not b.is_over and diverse.is_empty():   # le due insieme, dallo stesso punto
				for x: BattagliaCampagna in [b, b2]: for u: UnitaCarte in x.living(0): u.hp = u.max_hp
				var m1 := _mossa(b, io, loro); var m2 := _mossa(b2, io2, loro2); k += 1; mosse += 1
				if var_to_str(m1) != var_to_str(m2): diverse.append("ondata %d, mossa %d: %s invece di %s" % [da, k, m2[0], m1[0]])
			if diverse.is_empty() and _impronta(b, [io, loro]) != _impronta(b2, [io2, loro2]): diverse.append("ondata %d: dopo %d mosse non sono piu uguali" % [da, k])
		print("mappa %d: ondate %s, mosse insieme %d, foto in %d ms, %d byte" % [tappa + 1, viste, mosse, piu_lento, peso])
		ok("mappa %d: niente resta fuori dalla foto %s" % [tappa + 1, saltati.keys()], saltati.is_empty() and not foto.is_empty()); ok("mappa %d: la partita rimessa va avanti uguale %s" % [tappa + 1, diverse.slice(0, 3)], diverse.is_empty() and mosse > 60)
		if foto.is_empty(): continue
		var c := _nuova(v); Fotografia.rimetti(c, foto, []); var stesse := range(5).filter(func(i: int) -> bool: return not b.armi[i].is_empty() and is_same(b.armi[i][0], b.fianco.get(i))); print("armi condivise ", stesse)
		var altra := foto.duplicate(true); altra.formato = 99; ok("mappa %d: una foto di un altro formato o rovinata non si usa" % (tappa + 1), not Fotografia.rimetti(c, altra) and not Fotografia.rimetti(c, {}))
	var h := {}; var u := _nuova(Campagna.nuovo("via_di_casa", Battle.SQUAD, 3)); u.armi[0] = [{quale = "x", colpi = 5}]; u.fianco[0] = u.armi[0][0]; h = Fotografia.scatta(u); var w := _nuova(Campagna.nuovo("via_di_casa", Battle.SQUAD, 4)); Fotografia.rimetti(w, h)
	w.fianco[0].colpi = 2; ok("l'arma in mano e quella nello zaino restano la stessa", w.armi[0][0].colpi == 2 and u.armi[0][0].colpi == 5)
	print("ERRORI: ", bad); quit(1 if bad else 0)

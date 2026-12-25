extends "res://tests/prova_fisica_scena.gd"
## I crolli visti in partita, al Supermercato e negli Uffici: anteprima, caduta, mucchio, partita nuova. Le regole le guarda prova_crolli.gd. Argomento facoltativo: cartella per le immagini.


func apri(mappa: String) -> void:
	if g != null: g.free()
	Mappa.imposta_scelta(mappa); g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); await process_frame


## Il modello di una cosa, dal suo centro.
func modello(o: Dictionary) -> MeshInstance3D:
	var qui := Vector3.ZERO; var cc := Crolli.caselle(o); for c in cc: qui += Mappa.at(c) / cc.size()
	for n in g.effetti.danni.ripari: if g.effetti.danni.ripari[n].centro.distance_to(qui) < 0.2: return n
	return null


## Tutti lontani in un angolo tranne quelli che servono.
func scena(posti: Dictionary, sd := 1) -> void:
	await metti(posti, sd); var liberi := []
	for y in g.map.board.size.y: for x in 2: var c := Vector2i(x, y); if g.map.board.is_walkable(c) and c not in posti.values(): liberi.append(c)
	for u in g.battle.units: if not posti.has(u.id): u.cell = liberi.pop_back(); g.pieces[u.id].cell = u.cell; g.pieces[u.id].position = Mappa.at(u.cell)
	g.battle._refresh_sight(); for p in g.pieces: p.visible = un(p.unit_id).team == 0 or g.battle._visible[0].has(p.unit_id)
	g._fog(); g._select(0); await process_frame


func _fai(ev: Array[Dictionary], nome: String) -> void:
	g.busy = true; ev.push_front({type = "boom", to = Vector2i(ev[0].da), seen_by = [0, 1]})   # nelle partite vere prima c'e sempre l'attacco
	if out != "" and nome != "": _foto_durante(nome, func() -> bool: return is_instance_valid(g) and not g.effetti.danni._cadono.is_empty() and g.effetti.danni._cadono.values()[0].get_total_elapsed_time() > 0.27)
	await g._play(ev); g.busy = false


func _run() -> void:
	var a := OS.get_cmdline_user_args(); if not a.is_empty(): out = a[0]; DirAccess.make_dir_recursive_absolute(out)
	Carriera.attiva = false; Sorteggio.attivo = false; Mappa.file = "user://prova_crolli_mappa.cfg"; load("res://partita/partita_tattica.gd").file = "user://prova_crolli.cfg"
	await apri("supermercato"); g.start(false); var io := Vector2i(9, 7); var lui := Vector2i(9, 9)
	await scena({0: io, 5: lui, 6: Vector2i(8, 9), 1: Vector2i(11, 9)}); var b: BattagliaFisica = g.battle; var o := b.board.corsia(Vector2i(9, 8), lui); var n := modello(o)
	ok("la corsia ha il suo modello, con i cartellini attaccati", not o.is_empty() and n != null and n.get_child_count() == 1)
	un(0).cell = Vector2i(9, 8); g.pieces[0].cell = un(0).cell; g.pieces[0].position = Mappa.at(un(0).cell); un(0).mano.append(Carte.Id.GRANATA); g.in_uso = 0; await guarda(Vector2i(9, 7) if Vector2i(9, 7) in g._bersagli() else Vector2i(9, 8))
	ok("anteprima della granata: cosa crolla e su chi", g.cadute.any(func(c: Dictionary) -> bool: return c.o == b.board.corsia(Vector2i(9, 8), lui)) and "CROLLA" in g.info.text); print("        ", g.info.text); await snap("1_anteprima"); g.in_uso = -1
	un(0).cell = Vector2i(9, 4); g.pieces[0].cell = Vector2i(9, 4); g.pieces[0].position = Mappa.at(Vector2i(9, 4)); var ev := b._esplode(Vector2i(9, 7)); for e in ev: e.seen_by = [0, 1]
	print("        ", ev.map(func(e: Dictionary) -> String: return e.type)); await _fai(ev, "2_cade"); ok("la corsia e a terra, sdraiata", n.visible and n.mesh.get_aabb().size.y > 0.9 and (n.transform * n.mesh.get_aabb()).size.y < 0.75 and g.effetti.danni.ripari[n].centro.z > 9.4)
	ok("chi stava sotto e accanto, al suo posto", in_scena(5) and in_scena(6) and un(5).cell != lui); await guarda(lui); ok("il mucchio si legge: " + g.info.text, "A terra" in g.info.text); await snap("3_mucchio")
	ev = [b._cede(b.board.rompibili[lui], Vector2i(9, 7), true)] as Array[Dictionary]; b._crollano(ev); await _fai(ev, ""); ok("il mucchio si rompe e sparisce", not n.visible and g.effetti.danni.ripari[n].resti.visible); await snap("4_rotto")
	g.start(false); await process_frame; ok("partita nuova: corsia in piedi", n.visible and n.transform == g.effetti.danni.ripari[n].base and absf(g.effetti.danni.ripari[n].centro.z - 9.0) < 0.1 and g.map.board.corsie.size() == 36)
	# negli uffici: il tiro che butta giu una libreria addosso a chi ci si nasconde
	await apri("uffici"); g.start(false); b = g.battle; var trovato := {}
	for c in b.board.rompibili:
		var x := b.board.rompibili[c]
		if x.nome != "p_libreria_m" or not trovato.is_empty(): continue
		for d in Board.DIRS:
			var k := Crolli.caduta(b.board, x, c - d); if k.get("verso") == d and c + d in k.celle and b.board.is_walkable(c - d) and not b.board.has_wall(c - d, c): trovato = {c = c, d = d}; break
	ok("c'e una libreria da buttare giu", not trovato.is_empty())
	if not trovato.is_empty():
		var c: Vector2i = trovato.c; var d: Vector2i = trovato.d; await scena({0: c - d, 5: c + d}); b = g.battle; b.board.rompibili[c].colpi = 2; b._visible[0][5] = true; g.pieces[5].visible = true; await guarda(c + d)
		print("        ", g.info.text); ok("anteprima del tiro", g.cadute.size() >= 1 and c + d in g.cadute[0].celle or b.tiro_noto(un(0), un(5)).is_empty()); await snap("5_libreria")
		ev = [b._cede(b.board.rompibili[c], c - d, true)] as Array[Dictionary]; b._crollano(ev); await _fai(ev, "6_libreria_cade"); ok("presa in pieno", un(5).hp == 6 - Crolli.DANNO and in_scena(5)); await snap("7_libreria_a_terra")
	g.free(); DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file)); print("TUTTO OK" if bad == 0 else "ERRORI: %d" % bad); quit(bad)

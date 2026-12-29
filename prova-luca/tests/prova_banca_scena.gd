extends SceneTree
## godot --headless --path . -s res://tests/prova_banca_scena.gd
## La Banca a schermo: dalla bacheca del Covo alla sua scena, combinazione, porta del caveau, sacchi in spalla e a terra, allarme, rinforzi, riepilogo, e i soldi in cassa. Regole: prova_banca.gd.
var bad := 0
var g: Node
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func _init() -> void: _run()
func fermo() -> void:
	for i in 3: await process_frame
	while g.busy and not g.battle.is_over: await process_frame
func metti(i: int, c: Vector2i) -> UnitaEstrazione:
	var u: UnitaEstrazione = g.battle.units[i]; u.cell = c; u.ap = 2; u.has_shot = false; g.pieces[i].cell = c; g.pieces[i].position = Mappa.at(c); g.battle._refresh_sight(); g._show_side(true); g._select(i); return u
func accanto(c: Vector2i) -> Vector2i:
	for d in Board.DIRS: if g.battle.board.is_walkable(c + d) and not g.battle.board.has_wall(c, c + d) and not g.battle._is_occupied(c + d): return c + d
	return c
func guarda(c: Vector2i) -> String: g.hover = c; g._refresh(); return g.info.text

func _run() -> void:
	Impostazioni.percorso = "user://prova_banca_imp.cfg"; Mappa.file = "user://prova_banca_mappa.cfg"; Armadio.cartella = "user://prova_banca_scena/"; DirAccess.make_dir_recursive_absolute(Armadio.cartella); Engine.time_scale = 4.0; await process_frame
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
	# dal Covo
	var casa := Covo.entra(); casa.colpi = {negozietto = 1, supercolpo = 1}; casa.salva()
	var p := PreparazioneBottino.new(); root.add_child(p); await process_frame; p.apri(Covo.entra()); ok("si propone l'ultimo aperto", p.storia.id == "banca"); p._storia(2)
	ok("in bacheca c'e il colpo in banca", p.fogli.size() == 3 and p.scena.fogli.size() == 3 and p.storia.id == "banca"); p._via(); p.queue_free()
	var musica := root.get_node("Musica"); musica.pending = 1; g = load("res://partita/partita_banca.tscn").instantiate(); root.add_child(g); await fermo()
	var b := g.battle as BattagliaBanca; ok("la scena della Banca, con le sue regole e la sua canzone", b != null and g.map is MappaBanca and musica.mappa_corrente == "banca" and g.pieces.size() == b.units.size())
	ok("niente fumi e luci del Magazzino", root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Ambiente and n.is_processing()).is_empty())
	ok("i rinforzi non si vedono", b.units.filter(func(u: UnitaEstrazione) -> bool: return u.ondata >= 0).all(func(u: UnitaEstrazione) -> bool: return not g.pieces[u.id].visible))
	ok("cinque sacchi in vista e la porta chiusa", g.map.sacchi.size() == 5 and g.map.sacchi.values().all(func(n: Node3D) -> bool: return n.visible))
	for u: UnitaCarte in b.living(1): u.hp = 0; g.pieces[u.id].hp = 0; g.pieces[u.id].visible = false
	# le finestre: si rompono e si vede (fino alla v0.161 il turno restava bloccato)
	var rotte := 0
	for k: Vector3i in b.board.finestre.keys().slice(0, 2):
		var l := TavolaCarte.lati(k); if not b.board.is_walkable(l[0]) or b._is_occupied(l[0]): l.reverse()
		metti(4, l[0]); await g._act({type = "smash", unit = 4, to = l[1]}); await fermo(); rotte += int(g.map.vetrate.stato(l[0], l[1]) >= Finestre.Stato.SCHEGGE and not g.busy)
	ok("le finestre si rompono e si va avanti", rotte == 2)
	var fuori: Array = b.scavalcabili(b.units[4]); b.units[4].ap = 2
	if not fuori.is_empty(): await g._act({type = "climb", unit = 4, to = fuori[0]}); await fermo(); ok("e si scavalcano", b.units[4].cell == fuori[0] and g.pieces[4].cell == fuori[0] and not g.busy)
	b.units[4].hp = Estrazione.VITA; b.units[4].sangue = 0
	# la combinazione e la porta
	metti(0, Vector2i(15, 10)); ok("si legge: " + guarda(Vector2i(16, 10)), "Serve la combinazione" in g.info.text); var gira: float = g.map.porta.rotation.y
	metti(3, accanto(b.storia.cella)); ok("si legge: " + guarda(b.storia.cella), "apre il caveau" in g.info.text); await g._click(b.storia.cella); await fermo()
	ok("trovata: il biglietto sparisce, le uscite restano chiuse", b.chiave and not g.vista_e._chiave.visible and not b.aperte() and not g.vista_e._uscite[1].visible and not g.esci.visible)
	metti(0, Vector2i(15, 10)); ok("si legge: " + guarda(Vector2i(16, 10)), "APRI IL CAVEAU" in g.info.text); await g._click(Vector2i(16, 10)); await fermo()
	ok("la porta gira davvero", absf(g.map.porta.rotation.y - gira) > 1.0 and not b.caveau_chiuso() and not b.sirena)
	# sacchi e allarme
	metti(0, Vector2i(17, 10)); await g._click(Vector2i(17, 9)); await fermo()
	ok("sacco in spalla e via dal carrello", g.pieces[0].ossa.get_node_or_null("sacco") != null and not g.map.sacchi[Vector2i(17, 9)].visible and g._scheda(b.units[0]).nota == "HA UN SACCO")
	ok("suona: luci rosse e uscite verdi", g.ambiente._suona and g.ambiente._rosse.all(func(l: OmniLight3D) -> bool: return l.visible) and g.vista_e._uscite[1].visible)
	var c := Vector2i(12, 12); var u := metti(0, c); u.hp = 0; g.pieces[0].hp = 0; b._cade(u); await g._play(b._arrivi.duplicate()); b._arrivi.clear(); await fermo()
	ok("chi cade lascia il sacco a terra", g._a_terra.has(c) and g.pieces[0].ossa.get_node_or_null("sacco") == null); metti(1, c + Vector2i(1, 0)); ok("si legge: " + guarda(c), "passaci sopra" in g.info.text); await g._click(c); await fermo()
	ok("ci si passa sopra e si riprende", b.units[1].cell == c and b.units[1].sacco and not g._a_terra.has(c) and g.pieces[1].ossa.get_node_or_null("sacco") != null)
	# rinforzi
	for k in Banca.ONDATE[0].dopo: await g.end_turn(); await fermo()
	var chi := b.units.filter(func(x: UnitaEstrazione) -> bool: return x.ondata == 0); ok("arriva la prima ondata", chi.all(func(x: UnitaEstrazione) -> bool: return x.arrivato and g.pieces[x.id].cell == x.cell))
	for x: UnitaEstrazione in chi: x.hp = 0; g.pieces[x.id].hp = 0; g.pieces[x.id].visible = false
	# si torna a casa
	for i in [2, 3, 4]: b.units[i].hp = 0; b._cade(b.units[i]); g.pieces[i].hp = 0
	b.units[1].hp = 6; b.units[1].sacco = true; metti(1, Estrazione.USCITE[0].celle[0]); ok("ESCI si accende", not g.esci.disabled); await g._esce(); for i in 20: await process_frame
	var a := Covo.entra(); ok("finita: un sacco al Covo", b.is_over and g.cover.visible and a.dollari == Covo.INIZIO + 600 and a.colpi.get("banca") == 1)
	p = PreparazioneBottino.new(); root.add_child(p); await process_frame; p.apri(a); await process_frame; ok("e la cassa lo dice", p.scena._pila.multimesh.visible_instance_count > 0); p.queue_free()
	# si rifa, da capo
	load("res://partita/partita_estrazione.gd").prossima = {storia = "banca"}; g.start(true); await fermo()
	ok("di nuovo da capo: porta chiusa, sacchi al loro posto, niente allarme", (g.battle as BattagliaBanca).caveau_chiuso() and absf(g.map.porta.rotation.y - gira) < 0.01 and g.map.sacchi.values().all(func(n: Node3D) -> bool: return n.visible) and not g.ambiente._suona and g._a_terra.is_empty())
	for k in 3: await g.end_turn(); await fermo()
	ok("tre turni di fila senza intoppi", g.battle.round_number == 4 or g.battle.is_over)
	print("BANCA A SCHERMO: %s" % ("TUTTO OK" if bad == 0 else "%d ERRORI" % bad)); g.queue_free(); await process_frame; Estrazione.usa("uffici"); quit(mini(bad, 1))

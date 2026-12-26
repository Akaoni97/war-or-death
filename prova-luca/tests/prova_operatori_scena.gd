extends "res://tests/prova_fisica_scena.gd"
## Cane robot, lanciagranate, cassa speciale, Ombra e Comandante visti in partita. Le regole le guarda prova_operatori.gd. Argomento facoltativo: cartella per le immagini.
const CIN := 0
const GRA := 1
const MED := 2


func b() -> BattagliaOperatori: return g.battle
func prepara(posti: Dictionary, sd := 1) -> void:
	await metti(posti, sd)
	for u: UnitaCarte in b().units:
		g.scudi[u.id] = u.scudo
		if u is UnitaCane: u.hp = 0; g.pieces[u.id].hp = 0; g.pieces[u.id].visible = false
func gioca(a: Dictionary) -> void: await g._act(a); g._fog()


## Una zona aperta: le prime caselle libere in fila, con altre due file sotto.
func campo() -> Vector2i:
	var t: Board = g.map.board
	for y in range(2, t.size.y - 3): for x in range(2, t.size.x - 8):
		if range(7).all(func(i: int) -> bool: return range(3).all(func(j: int) -> bool: return t.is_walkable(Vector2i(x + i, y + j)) and t.has_line_of_sight(Vector2i(x, y), Vector2i(x + i, y + j)))): return Vector2i(x, y)
	return Vector2i(-1, -1)


func _run() -> void:
	var a := OS.get_cmdline_user_args(); if not a.is_empty(): out = a[0]; DirAccess.make_dir_recursive_absolute(out)
	Engine.time_scale = 4.0 if out == "" else 1.0   # le animazioni vere, piu svelte
	Carriera.attiva = false; Sorteggio.attivo = false; Mappa.file = "user://prova_ops_mappa.cfg"; Libreria.file = "user://prova_ops.cfg"; load("res://partita/partita_tattica.gd").file = "user://prova_ops_b.cfg"
	var R := Unit.Role; Libreria.blu = [R.HANDLER, R.GRENADIER, R.MEDIC, R.SCOUT, R.HEAVY]; Mappa.imposta_scelta("supermercato")
	g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); await process_frame; g.start(false); await process_frame; var o := campo(); print("        spazio ", o)
	ok("c'e uno spazio aperto", o.x >= 0); ok("dodici pezzi, i cani spenti e nascosti", g.pieces.size() == 12 and g.pieces[10] is PedinaCane and not g.pieces[10].visible and not g.pieces[11].visible and g.scudi.size() == 12)
	# il cane
	await prepara({CIN: o, GRA: o + Vector2i(0, 1), MED: o + Vector2i(0, 2), 5: o + Vector2i(5, 0)}); g._select(CIN); g._refresh()
	ok("il tasto cambia col soldato", g.speciale.visible and not g.speciale.disabled and not g.tasti[g.TELECAMERA].visible); g._select(MED); g._refresh(); ok("il Medico non ce l'ha", not g.speciale.visible and g.tasti[g.TELECAMERA].visible); g._select(3); g._refresh(); ok("l'Esploratore tiene la telecamera", not g.speciale.visible and g.tasti[g.TELECAMERA].visible)
	g._select(CIN); g._usa_speciale(); ok("si sceglie dove metterlo", g.mette_cane); g._annulla(); ok("Esc annulla", not g.mette_cane); g._usa_speciale(); await guarda(o + Vector2i(1, 0)); await snap("1_posa")
	await g._click(o + Vector2i(1, 0)); var k: PedinaCane = g.pieces[10]
	ok("acceso, visibile, al suo posto", un(10).hp == un(10).max_hp and k.visible and k.hp == un(10).hp and k.cell == o + Vector2i(1, 0) and un(CIN).ap == 1); ok("non si seleziona", g._mine(k.cell) < 0); await guarda(k.cell); ok("si legge: " + g.info.text, "CANE ROBOT" in g.info.text); ok("scheda", "CANE" in g._scheda(un(CIN)).nota); await snap("2_acceso")
	var ev: Array[Dictionary] = b().apply({type = "end_turn"}); g.busy = true; await g._play(ev); g.busy = false; var m := di(ev, "morso")
	ok("corre e morde", m.size() == 1 and di(ev, "step").any(func(e: Dictionary) -> bool: return e.unit == 10) and k.cell == un(10).cell); ok("la vita in scena e quella vera", range(12).all(func(i: int) -> bool: return g.pieces[i].hp == un(i).hp and g.scudi[i] == un(i).scudo)); await snap("3_morso")
	# il morso che chiude la partita si vede, e il conto va al Cinofilo
	await prepara({CIN: o, 5: o + Vector2i(3, 0)}); for i in range(6, 10): un(i).hp = 0; g.pieces[i].hp = 0; g.pieces[i].visible = false
	k = g.pieces[10]; un(5).hp = 1; g.pieces[5].hp = 1; un(10).accendi(o + Vector2i(1, 0), Vector2i(1, 0)); k.hp = 4; k.cell = o + Vector2i(1, 0); k.position = Mappa.at(k.cell); k.visible = true; b()._refresh_sight()
	for s in 40:   # un seme con cui prende
		b()._rng.seed = s; if b()._rng.randi_range(1, 100) <= Cane.PERCENTO: b()._rng.seed = s; break
	await g.end_turn(); ok("il morso chiude la partita e poi c'e il riepilogo", b().is_over and b().winner == 0 and k.cell == un(10).cell and g.cover.visible); ok("il merito e del Cinofilo", g.cronaca.soldati[CIN].giu == 1 and g.cronaca.caduta[5].da.u == CIN)
	# il cane si rompe senza sangue
	await prepara({CIN: o, 5: o + Vector2i(4, 0)}); k = g.pieces[10]; un(10).accendi(o + Vector2i(1, 0), Vector2i(1, 0)); k.hp = 1; un(10).hp = 1; k.cell = un(10).cell; k.position = Mappa.at(k.cell); k.visible = true; ok("niente macchie sul cane", g._chi_vede(10) == 0)
	ev = b()._esplode(o + Vector2i(1, 1)); g.busy = true; await g._play(ev); g.busy = false; ok("distrutto", not un(10).is_alive() and k.hp <= 0 and "FRA" in g._scheda(un(CIN)).nota); await snap("4_rotto")
	# il lanciagranate
	await prepara({GRA: o, CIN: o + Vector2i(0, 2), 5: o + Vector2i(5, 1), 6: o + Vector2i(6, 1)}); un(GRA).colpi = [1, 1, 1] as Array[int]; g._select(GRA); g._usa_speciale(); ok("primo colpo", g.tipo_scelto == 0 and g.tipi.all(func(x: Button) -> bool: return x.visible)); await guarda(o + Vector2i(5, 1)); ok("chi prende: " + g.info.text, "," in g.info.text or ":" in g.info.text); await snap("5_mira")
	g._usa_speciale(); g._usa_speciale(); ok("T cambia colpo", g.tipo_scelto == 2); g._usa_speciale(); ok("e ricomincia", g.tipo_scelto == 0); g._scegli_tipo(2)
	await g._click(o + Vector2i(5, 1)); ok("stordente: via il colpo e il tiro", Array(un(GRA).colpi) == [1, 1, 0] and un(GRA).has_shot and un(5).soppresso and un(6).soppresso and g.tipo_scelto == -1 and g.pieces[GRA]._dorso.visible)
	for t in 2:
		await prepara({GRA: o, CIN: o + Vector2i(0, 2), 5: o + Vector2i(5, 1)}, 3); un(GRA).colpi = [1, 1, 0] as Array[int]; g._select(GRA); await g._act({type = "lancia", unit = GRA, to = o + Vector2i(5, 1), tipo = t})
		ok(["esplosivo: ferisce", "incendiario: resta il fuoco"][t], un(5).hp < 6 and g.pieces[5].hp == un(5).hp if t == 0 else b()._tav().fuoco.has(o + Vector2i(5, 1))); await snap("6_colpo_%d" % t)
	ok("il lanciagranate torna sulla schiena", g.pieces[GRA].visible and g.vista.get_child_count() == 0)
	# la carta e la cassa
	await prepara({GRA: o, MED: o + Vector2i(0, 1), CIN: o + Vector2i(0, 2)}); un(MED).mano.append(Carte.Id.COLPO); un(GRA).colpi = [0, 0, 0] as Array[int]; g._select(MED); await g._act({type = "card", unit = MED, card = 0, to = un(MED).cell}); ok("la carta del Medico carica il Granatiere", un(GRA).colpi.reduce(func(s: int, x: int) -> int: return s + x) == 1)
	var c := o + Vector2i(1, 1); b().speciale = c; b().board.add_crate(c); ev = [{type = "cassa_speciale", to = c, seen_by = [0, 1]}] as Array[Dictionary]; g.busy = true; await g._play(ev); g.busy = false; un(MED).dardi = 0; g._select(MED); await guarda(c); ok("cassa: " + g.info.text, "CASSA SPECIALE" in g.info.text and "dardi" in g.info.text and g._azione(c).type == "ricarica"); await snap("7_cassa")
	await g._click(c); ok("ricarica tutti", un(MED).dardi == Scorte.DARDI_CASSA and un(GRA).colpi.min() == 1 and b().speciale == b().NESSUNA and c in b().speciali_vuote and g._cassa_nota == b().NESSUNA); await snap("8_aperta")
	g.start(false); await process_frame; ok("partita nuova: niente cassa, cani spenti", g._cassa_nota == b().NESSUNA and g.pieces.size() == 12 and not g.pieces[10].visible)
	# senza Cinofilo non ci sono cani e niente cambia
	Libreria.blu = Battle.SQUAD.duplicate(); g.start(false); await process_frame; ok("squadra di serie: dieci pezzi", g.pieces.size() == 10 and g.battle.units.size() == 10 and g.speciale != null and not g.speciale.visible)
	await _ombra_e_comandante()
	g.free(); for f in [Mappa.file, Libreria.file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("TUTTO OK" if bad == 0 else "ERRORI: %d" % bad); quit(bad)


## 0 l'Ombra, 1 il Comandante, 2 il Medico.
func _ombra_e_comandante() -> void:
	var R := Unit.Role; Libreria.blu = [R.SHADOW, R.COMMANDER, R.MEDIC, R.SCOUT, R.HEAVY]; g.start(false); await process_frame; var o := campo()
	await prepara({0: o, 1: o + Vector2i(0, 1), 2: o + Vector2i(1, 1), 5: o + Vector2i(5, 0)}); var p: Pedina = g.pieces[0]; var vero: Material = p.fig.material_override; g._select(0); g._refresh(); ok("tasto dell'Ombra", g.speciale.visible and not g.speciale.disabled); await snap("9_prima")
	await g._usa_speciale(); ok("sparisce: per chi gioca resta un velo", un(0).nascosto and p.visible and p.fig.material_override != vero and p.arma.material_override == p.fig.material_override and un(0).ap == 1 and g._scheda(un(0)).nota == "NASCOSTA" and g.speciale.disabled); await guarda(o); await snap("10_sparita")
	g._select(0); await g._act({type = "shoot", unit = 0, target = 5}); ok("spara e torna com'era", not un(0).nascosto and p.fig.material_override == vero and p.arma.material_override == vero)
	# quella nemica: sparisce dalla vista, e se cade nascosta il corpo si vede
	await prepara({0: o, 5: o + Vector2i(4, 0)}); un(5).role = R.SHADOW; var x: Pedina = g.pieces[5]; b().current_team = 1; un(5).ap = 2; ok("prima si vede", x.visible); var ev: Array[Dictionary] = b().apply({type = "sparisce", unit = 5}); g.busy = true; await g._play(ev); g.busy = false; g._fog()
	ok("l'Ombra nemica sparisce anche dallo schermo", un(5).nascosto and not x.visible); un(5).cell = o + Vector2i(1, 0); x.cell = un(5).cell; x.position = Mappa.at(x.cell); ev = b()._refresh_sight(); g.busy = true; await g._play(ev); g.busy = false; ok("accanto si rivede, velata", x.visible and x._sotto != null)
	await prepara({0: o, 5: o + Vector2i(4, 0)}); b().current_team = 0; p = g.pieces[0]; vero = p.fig.material_override; un(0).nascosto = true; un(0).hp = 1; un(0).scudo = 0; p.hp = 1; g._veli(); ok("velo", p._sotto != null); ev = b()._esplode(o + Vector2i(1, 0)); g.busy = true; await g._play(ev); g.busy = false; ok("chi cade nascosto cade in carne e ossa", p.hp <= 0 and p._sotto == null and p.fig.material_override == vero)
	# il Comandante
	g.start(false); await process_frame; await prepara({0: o, 1: o + Vector2i(0, 1), 2: o + Vector2i(1, 1), 5: o + Vector2i(6, 0)}); un(2).ap = 0; g._select(1); g._usa_speciale(); ok("sceglie a chi", g.ordina); await guarda(o + Vector2i(1, 1)); ok("si legge: " + g.info.text, "ORDINE A MEDICO" in g.info.text and "1 azione" in g.info.text); await snap("11_ordine")
	g._annulla(); ok("Esc annulla", not g.ordina); g._usa_speciale(); await g._click(o + Vector2i(1, 1)); ok("il Medico riparte", un(2).ap == 1 and un(1).ap == 1 and not g.ordina and g.speciale.disabled and "DATO" in g._scheda(un(1)).nota)
	un(0).ap = 3; ok("tre azioni si vedono tutte", g._scheda(un(0)).azioni == 3); g._refresh(); await snap("12_tre")

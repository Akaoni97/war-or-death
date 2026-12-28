extends SceneTree
## IL MANA DI SQUADRA nella scena vera: barra, tasto, clic, scarto, i dieci poteri, il cane. Alla fine di ogni azione pezzi e regole devono coincidere.
var g: Node; var b: BattagliaMana; var bad := 0; var scritte: Array[String] = []
const T := Zombie.Tipo
const R := Unit.Role
const P := Mana.Potere
const LONTANI := [Vector2i(4, 8), Vector2i(4, 9), Vector2i(4, 10), Vector2i(4, 11)]
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func uguali() -> bool:
	var male: Array = g.pieces.filter(func(p: Pedina) -> bool:
		var u := b.get_unit(p.unit_id); return maxi(p.hp, 0) != u.hp or u.is_alive() and (p.cell != u.cell or p.position.distance_to(Mappa.at(u.cell)) > 0.1) or g.scudi[p.unit_id] != (u as UnitaCarte).scudo)
	for p: Pedina in male: print("   diverso: ", p.unit_id, " vita ", p.hp, "/", b.get_unit(p.unit_id).hp, " casella ", p.cell, "/", b.get_unit(p.unit_id).cell, " a ", p.position)
	return male.is_empty() and b.cane.is_empty() == (g.poteri.cane == null) and (b.cane.is_empty() or g.poteri.cane.cell == b.cane.cell)
func di(ev: Array, t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func morto(t: T, c: Vector2i, vita := 0) -> UnitaZombie:
	var z := b._nuovo(t, c); z.verso = Vector2i(-1, 0)
	if vita > 0: z.max_hp = vita; z.hp = vita
	g._nuovi(); b._refresh_sight(); g._allinea(); return z
func campo(ruolo: int, altri := LONTANI) -> void:
	var tutti := [ruolo]; for r in [R.ASSAULT, R.MEDIC, R.HEAVY, R.SNIPER, R.SCOUT]: if r != ruolo and tutti.size() < 5: tutti.append(r)
	seed(4); Libreria.blu = tutti; g.start(true); g._letto(); b = g.battle
	b.primo_turno = 0; for u in b.living(0): u.ap = 2   # il primo round corto si prova in prova_primo_turno
	for i in 5: var c: Vector2i = Vector2i(5, 5) if i == 0 else altri[i - 1]; b.units[i].cell = c; b.units[i].verso = Vector2i(1, 0); g.pieces[i].cell = c; g.pieces[i].position = Mappa.at(c)
	b.fase = b.Fase.ORDA; b.ondata = 1; b.in_arrivo.clear(); b.mana = Mana.MASSIMO; morto(T.VAGANTE, Vector2i(20, 1), 99); b._refresh_sight(); g._allinea(); g._select(0); scritte.clear()
## Il posto scelto da Luca: BENDA, SUPER MOSSA, FINE TURNO, e il mana steso sopra. Con la mano piena non si tocca niente.
func _posti() -> void:
	b.units[0].mano = [Carte.Id.SCATTO, Carte.Id.FUMOGENO, Carte.Id.GRANATA] as Array[int]; b.mana = 5; g._refresh(); await process_frame; await process_frame; var r := func(c: Control) -> Rect2: return c.get_global_rect()
	var benda: Rect2 = r.call(g.tasti[2]); var mossa: Rect2 = r.call(g.potere_btn); var fine: Rect2 = r.call(g.end_btn); var barra: Rect2 = r.call(g.barra_mana); var plancia: Rect2 = r.call(g.vestito.plancia.fondo)
	ok("in fila: benda, super mossa, fine turno", plancia.encloses(benda) and plancia.end.x - benda.end.x < 12 and plancia.end.x < mossa.position.x and mossa.position.x - plancia.end.x < 12 and mossa.end.x < fine.position.x and fine.position.x - mossa.end.x < 12)
	ok("il mana sta sopra a tutti e due", barra.position.x <= mossa.position.x and barra.end.x >= fine.end.x - 1 and barra.end.y < mossa.position.y and mossa.position.y - barra.end.y < 12)
	var pezzi: Array = [g.potere_btn, g.barra_mana, g.end_btn, g.fruga_btn, g.reagisci, g.taglio] + g.tasti + g.mano + g.scarta_btn + g.cards; var urti := []
	for i in pezzi.size(): for j in i: if pezzi[i].is_visible_in_tree() and pezzi[j].is_visible_in_tree() and r.call(pezzi[i]).grow(-1).intersects(r.call(pezzi[j]).grow(-1)): urti.append([pezzi[i], pezzi[j]])
	ok("carte, tasti e schede non si sovrappongono %s" % [urti], urti.is_empty() and g.scarta_btn[2].visible); ok("la super mossa dice prezzo e cariche", g.potere_btn.quale == Mana.di(b.units[0].role) and g.potere_btn.cariche == b.cariche[0])
	b.units[0].mano.clear(); b.mana = 0; g._refresh()
func foto(n: String) -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty(): return
	var t := Engine.time_scale; Engine.time_scale = 1.0; g.rig.dist = 11.0; g.rig.look(Mappa.at(Vector2i(6, 6)))
	for i in 20: await process_frame
	g._fog(); g.map._fog_now = g.map._fog_goal.duplicate(); g.map.fog_tex.update(g.map._fog_image()); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/mana_%s.png" % [a[0], n]); Engine.time_scale = t


func _run() -> void:
	await process_frame; Libreria.file = "user://prova_opzioni_mana.cfg"; Mappa.file = "user://prova_mappa_mana.cfg"; Impostazioni.percorso = "user://prova_impostazioni_mana.cfg"
	if not OS.get_cmdline_user_args().is_empty(): root.size = Vector2i(1600, 900)
	g = load("res://partita/partita_zombie.tscn").instantiate(); g.file = "user://prova_mana_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file)); root.add_child(g)
	for i in 3: await process_frame
	g.child_entered_tree.connect(func(n: Node) -> void: if n is Label3D: scritte.append(n.text))
	seed(4); g.start(true); ok("la partita usa il mana", g.battle is BattagliaMana); ok("le regole si rileggono, e ne parlano", g.regole.visible and g._regole().voci.any(func(r: Array) -> bool: return "mana" in r[3])); g._letto(); Engine.time_scale = 12.0
	b = g.battle; ok("si parte da zero", g.barra_mana.ora == 0 and g.barra_mana.visible); g._select(0); await _posti(); g._premi_potere(); ok("premuto a vuoto dice quanto manca", "mancano" in g._avviso.text and not g.mira_potere)
	await g.end_turn(); ok("fatto il giro la barra sale", b.mana == Mana.A_ROUND and g.barra_mana.ora == b.mana and uguali())
	# granata
	campo(R.ASSAULT); var a := morto(T.VAGANTE, Vector2i(8, 5), 9); var c := morto(T.VAGANTE, Vector2i(9, 5), 1); g._premi_potere(); ok("T aspetta una casella", g.mira_potere and g.info.text.begins_with("GRANATA")); g._premi_potere(); ok("premuto di nuovo annulla", not g.mira_potere)
	g._premi_potere(); g.hover = Vector2i(9, 5); g._refresh(); await foto("granata"); await g._click(Vector2i(9, 5)); ok("granata: via, e i conti tornano", uguali() and a.hp < 9 and not c.is_alive() and g.barra_mana.ora == Mana.MASSIMO - 6 and "GRANATA" in scritte)
	ok("chi l'ha tirata ne ha il merito", g.cronaca.soldati[0].giu == 1 and g.cronaca.soldati[0].danni >= 2); ok("le cariche sulla scheda", g._scheda(b.units[0]).nota == "GRANATA 1/3")
	# scarto
	b.mana = 3; b.units[0].mano = [Carte.Id.SCATTO, Carte.Id.FUMOGENO] as Array[int]; g._refresh(); ok("sotto ogni carta c'e SCARTA", g.scarta_btn[0].visible and g.scarta_btn[1].visible and not g.scarta_btn[2].visible)
	await g._butta(0); ok("scartata: +%d" % Mana.SCARTO, b.mana == 3 + Mana.SCARTO and g.barra_mana.ora == b.mana and b.units[0].mano == ([Carte.Id.FUMOGENO] as Array[int]) and "+%d MANA" % Mana.SCARTO in scritte and g.selected == 0)
	b.mana = Mana.MASSIMO; g._refresh(); ok("a barra piena non si scarta", not g.scarta_btn[0].visible)
	# lanciagranate, torretta, sveglia
	campo(R.GRENADIER); a = morto(T.VAGANTE, Vector2i(10, 5), 9); g._premi_potere(); g.hover = Vector2i(10, 5); g._refresh(); await foto("lancia"); await g._click(Vector2i(10, 5)); ok("lanciagranate: scoppia lontano, niente fuoco, e lo rimette sulla schiena", a.hp == 9 - Carte.GRANATA_DANNO and b._tav().fuoco.is_empty() and uguali() and g._in_volo != null and g._scheda(b.units[0]).nota == "GRANATA 2/5")
	campo(R.ENGINEER); g._premi_potere(); var d: Vector2i = b.bersagli_potere(b.units[0])[0]; await g._click(d); ok("torretta: sta dove dicono le regole", b.torrette.has(d) and g.oggetti._torrette.has(d) and uguali())
	campo(R.SCOUT); g._premi_potere(); d = b.bersagli_potere(b.units[0])[-1]; await g._click(d); ok("radiosveglia lanciata", b.sveglie.has(d) and g.oggetti._sveglie.has(d) and uguali())
	# cura e ordine
	campo(R.MEDIC, [Vector2i(5, 7), Vector2i(4, 5), Vector2i(4, 10), Vector2i(4, 11)]); await g._premi_potere(); ok("cura: se nessuno ne ha bisogno lo dice", "bisogno" in g._avviso.text and b.mana == Mana.MASSIMO)
	for i in 3: b.units[i].hp = 2; g.pieces[i].hp = 2
	await g._premi_potere(); ok("cura: subito, senza scegliere", b.units[0].hp == 4 and b.units[1].hp == 4 and uguali() and not g.mira_potere)
	campo(R.COMMANDER, [Vector2i(7, 5), Vector2i(4, 9), Vector2i(4, 10), Vector2i(4, 11)]); g._premi_potere(); await g._click(Vector2i(7, 5)); ok("ordine: il compagno ha un'azione in piu", b.units[1].ap == 3 and "+1 AZIONE" in scritte and uguali())
	# spallata e trapasso
	campo(R.HEAVY); a = morto(T.VAGANTE, Vector2i(6, 5), 9); c = morto(T.VAGANTE, Vector2i(6, 4), 1); g._premi_potere(); g.hover = Vector2i(6, 5); g._refresh(); await foto("spallata"); await g._click(Vector2i(6, 5)); ok("spallata: volano, e atterrano dove dicono le regole", a.cell != Vector2i(6, 5) and a.hp < 9 and uguali())
	campo(R.SNIPER); a = morto(T.VAGANTE, Vector2i(7, 5), 9); c = morto(T.VAGANTE, Vector2i(9, 5), 2); g._premi_potere(); g.hover = Vector2i(7, 5); g._refresh(); await foto("trapassa"); await g._click(Vector2i(7, 5)); ok("trapassa: chi cade, cade", a.hp == 9 - Mana.TRAPASSO_DANNO and not c.is_alive() and uguali())
	# ombra
	campo(R.SHADOW); a = morto(T.VAGANTE, Vector2i(7, 5), 9); await g._premi_potere(); ok("sparita: resta il velo, e la scheda lo dice", b.units[0].nascosto and g.pieces[0]._sotto != null and g._scheda(b.units[0]).nota == "SPARITO"); await foto("ombra")
	await g._act({type = "shoot", unit = 0, target = a.id}); ok("spara e torna com'era", not b.units[0].nascosto and g.pieces[0]._sotto == null and uguali())
	# cane
	campo(R.HANDLER); a = morto(T.VAGANTE, Vector2i(9, 5), 9); a.soppresso = true; g._premi_potere(); d = b.bersagli_potere(b.units[0])[0]; await g._click(d); ok("cane: in piedi accanto al suo", g.poteri.cane != null and g.poteri.cane.cell == d and uguali()); g.hover = d; g._refresh(); ok("sopra il cane si legge cos'e", g.info.text.begins_with("CANE ROBOT")); await foto("cane")
	var prima := a.hp; await g.end_turn(); ok("a fine turno corre e morde, pezzo e regole insieme", a.hp < prima and g.cronaca.soldati[0].danni >= Mana.CANE_MORSO and uguali())
	if not b.cane.is_empty(): var ev: Array[Dictionary] = []; b._ferisce_il_cane(99, a.id, ev); g.busy = true; await g._play(ev); g.busy = false; g._refresh()
	ok("distrutto: sparisce anche dal tavolo", b.cane.is_empty() and g.poteri.cane == null and ("CANE DISTRUTTO" in scritte))
	# carica trovata
	b.cariche[0] = 0; var ev2: Array[Dictionary] = []; b._ricarica(b.units[0], 1, b.units[0].cell, ev2); g.busy = true; await g._play(ev2); g.busy = false; ok("carica trovata: scritta", "+1 CANE" in scritte)
	# qualche turno vero, tutto insieme
	campo(R.HANDLER); g._premi_potere(); await g._click(b.bersagli_potere(b.units[0])[0]); b.in_arrivo.clear()
	for x in b.living(0): x.hp = 99; x.max_hp = 99; g.pieces[x.id].hp = 99
	for i in 4: morto(T.VAGANTE, Vector2i(9, 4 + i), 4)
	for i in 3: if not b.is_over: await g.end_turn(); ok("turno %d: pezzi e regole uguali" % (i + 1), uguali())
	g.free(); print("ERRORI: ", bad); quit(1 if bad else 0)

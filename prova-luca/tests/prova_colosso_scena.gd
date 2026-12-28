extends SceneTree
## Il Colosso nella partita vera: arrivo, passi che sfondano, bozzi, mutanti tirati, schianto, mouse, caduta.
var bad := 0; var g: Node; var b: BattagliaCampagna; var z: UnitaZombie
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n); if not v: bad += 1
func mostra(ev: Array[Dictionary]) -> void: g._nuovi(ev); await g._play(ev)
func evento(f: Callable) -> Array[Dictionary]: var ev: Array[Dictionary] = []; f.call(ev); await mostra(ev); return ev
func pz(id: int) -> Pedina: return g.pieces[id]
func suoi() -> Array: return b.attaccati().map(func(u: UnitaZombie) -> Pedina: return pz(u.id))


func _run() -> void:
	await process_frame; Engine.time_scale = 6.0; Campagna.FILE = "user://prova_col.cfg"; Impostazioni.percorso = "user://prova_coli.cfg"; AudioServer.set_bus_mute(0, true)
	var v := Campagna.nuovo("via_di_casa", Battle.SQUAD, 5); v.tappa = 2; Campagna.corrente = v
	g = load("res://partita/partita_campagna.tscn").instantiate(); g.file = "user://prova_colp.cfg"; root.add_child(g); await process_frame; g.start(true); await create_timer(0.3).timeout; g._letto(); b = g.battle
	for x in b.living(1): x.hp = 0; pz(x.id).hp = 0; pz(x.id).visible = false
	b.corpi.clear(); b.dormono.clear(); b.ondata = 5; b._capi.assign([Zombie.Tipo.COLOSSO]); b._rng.seed = 11
	for i in 5: b.units[i].max_hp = 12; b.units[i].hp = 12; pz(i).hp = 12
	var lontano: float = g.rig.dist; await evento(func(ev: Array[Dictionary]) -> void: b._fermi = false; b._arriva_il_capo(ev); b._fermi = true); z = b.colosso(); var p := pz(z.id) as PedinaColosso
	ok("entra col suo corpo, alto e grosso", p != null and p.fig.mesh != null and p.position.distance_to(Mappa.at(z.cell)) < 0.1 and p.alto() > 3.0); ok("stemmi, uno per ciascuno dei tre", IconeMorti.di(z) != null and IconeMorti.di(b.attaccati()[0]) != null and IconeMorti.di(z) != IconeMorti.di(b.attaccati()[0]))
	ok("tre bozzi addosso, ognuno al suo posto", suoi().size() == 3 and suoi().all(func(q: Pedina) -> bool: return q is PedinaMozzato and (q as PedinaMozzato).stato == PedinaMozzato.SACCA and q.position.distance_to(p.position) < 3.6))
	await create_timer(1.2).timeout; ok("la vista torna dov'era", absf(g.rig.dist - lontano) < 0.5)

	# --- cammina e sfonda
	var meta := b._il_piu_vicino(z.cell); var sfondati := 0
	for i in 3:
		z.start_turn(); z.ap = 2; z.corsi = 0; b.current_team = 1; var ev: Array[Dictionary] = b._applica({type = "incede", unit = z.id, to = Colosso.prossimo(b._tav(), z.cell, meta)}); await mostra(ev); b.current_team = 0; sfondati += ev.filter(func(e: Dictionary) -> bool: return e.type == "colosso_sfonda").size()
	await create_timer(0.3).timeout; ok("i bozzi restano appesi a lui anche quando cammina", suoi().all(func(q: Pedina) -> bool: var u := q as PedinaMozzato; return q.position.distance_to(p.culla(u.quale).origin + p.culla(u.quale).basis.y * 0.30 - Vector3(0, 0.8, 0)) < 0.35))
	ok("passo dopo passo il pezzo sta dove dicono le regole", p.position.distance_to(Mappa.at(z.cell)) < 0.1 and p.cell == z.cell); ok("strada facendo sfonda", sfondati > 0)
	var dritti := 0
	for n: MeshInstance3D in g.effetti.danni.ripari:
		var c: Vector3 = g.effetti.danni.ripari[n].centro; if n.visible and c.y < 2.0 and Colosso.corpo(z.cell).any(func(q: Vector2i) -> bool: return Vector2(Mappa.at(q).x - c.x, Mappa.at(q).z - c.z).length() < 0.3): dritti += 1
	ok("sotto di lui non resta in piedi niente", dritti == 0)

	# --- mouse
	p.visible = true; for q: Pedina in suoi(): q.visible = true
	g.rig.look(p.position); await create_timer(1.5).timeout; await process_frame
	var s: Vector2 = g.rig.cam.unproject_position(p.position + Vector3(0, 1.3, 0)); var preso: Vector2i = g._pick(s); ok("cliccando la pancia si prende lui o chi ha davanti", preso == z.cell or suoi().any(func(q: Pedina) -> bool: return q.cell == preso))
	var visti := 0; for q: Pedina in suoi(): if g._pick(g.rig.cam.unproject_position(q.position + Vector3(0, 0.8, 0))) == q.cell: visti += 1
	ok("i bozzi si cliccano uno per uno", visti >= 2)

	# --- nascono, li tira, ricrescono
	await evento(func(ev: Array[Dictionary]) -> void: b._ciclo(z, ev)); ok("dopo un turno sono mutanti, ancora attaccati", suoi().all(func(q: Pedina) -> bool: return (q as PedinaMozzato).stato == PedinaMozzato.ATTACCATO) and suoi().size() == 3)
	var prima := b.attaccati(); await evento(func(ev: Array[Dictionary]) -> void: b._ciclo(z, ev)); var volati := prima.filter(func(u: UnitaZombie) -> bool: return u.tipo == Zombie.Tipo.MOZZATO)
	ok("li tira, e lo stesso pezzo che aveva addosso atterra dove dicono le regole", volati.size() > 0 and volati.all(func(u: UnitaZombie) -> bool: return (pz(u.id) as PedinaMozzato).stato == PedinaMozzato.LIBERO and pz(u.id).position.distance_to(Mappa.at(u.cell)) < 0.1))
	ok("ne ricrescono fino a tre", suoi().size() == 3)

	# --- scoppia un bozzo
	var x: UnitaZombie = b.attaccati().filter(func(u: UnitaZombie) -> bool: return (pz(u.id) as PedinaMozzato).stato == PedinaMozzato.SACCA)[0]; x.hp = 0; await evento(func(ev: Array[Dictionary]) -> void: b._muoiono([x], ev)); ok("il bozzo scoppia e non resta niente", pz(x.id).posa == "morto" and not (pz(x.id) as PedinaMozzato).sacca.visible)

	# --- schianto
	var u0 := b.units[0]; u0.cell = NAN_CELLA
	for c: Vector2i in Colosso.corpo(z.cell):
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if u0.cell == NAN_CELLA and c + d not in Colosso.corpo(z.cell) and b.board.is_walkable(c + d) and not b._is_occupied(c + d) and b.tocca(z, c + d): u0.cell = c + d
	pz(0).cell = u0.cell; pz(0).position = Mappa.at(u0.cell); b._refresh_sight(); z.start_turn(); z.ap = 2; z.accoltellato = false; b.current_team = 1; var hp := u0.hp; var botta: Array[Dictionary] = b._applica({type = "schianto", unit = z.id, target = 0}); await mostra(botta); b.current_team = 0
	ok("lo schianto toglie vita, e chi lo prende finisce dove dicono le regole", not botta.is_empty() and u0.hp < hp and pz(0).position.distance_to(Mappa.at(u0.cell)) < 0.1)

	# --- la fine
	p.visible = false; await evento(func(ev: Array[Dictionary]) -> void: z.hp = 0; b._muoiono([z], ev)); ok("la sua fine si vede sempre", p.visible and p.posa == "morto"); ok("chi aveva addosso muore con lui", b.attaccati().is_empty())
	await create_timer(12.0).timeout; ok("poi il pavimento se lo prende", p.sparito and not p.visible)
	for f in ["prova_col.cfg", "prova_coli.cfg", "prova_colp.cfg"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	print("ERRORI: ", bad); quit(bad)
const NAN_CELLA := Vector2i(-99, -99)

extends SceneTree
## AVAMPOSTO: la pianta regge? Ogni ingresso porta al generatore, le tre linee ci sono, in alto si arriva, niente caselle murate.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1


func _init() -> void:
	var m := MappaAvamposto.new(); m.build_rules(); var b := m.board; var g := MappaAvamposto.GENERATORE
	ok("28x20, a piani, con la trincea scavata", b.size == Vector2i(28, 20) and b.suolo == 2 and b.quote.values().has(1) and b.quote.values().has(6))
	var t := m.tavola(b); var vicino: Array[Vector2i] = []
	for d in Board.DIRS: if b.is_walkable(g + d): vicino.append(g + d)
	ok("il generatore e un ostacolo e si raggiunge da tutti i lati", b.is_crate(g) and vicino.size() == 4)
	var passi := Cpu.distances(b, vicino); var libere := 0; var chiuse := []
	for y in b.size.y: for x in b.size.x:
		var c := Vector2i(x, y)
		if b.is_walkable(c): libere += 1; if not passi.has(c): chiuse.append(c)
	ok("da ogni casella libera si arriva al generatore %s" % [chiuse], chiuse.is_empty() and libere > 380)
	for x in m.partenze: ok("le partenze sono libere", x.all(func(c: Vector2i) -> bool: return b.is_walkable(c)))
	for c: Vector2i in m.casse_carte: ok("la cassa in %s sta su una casella chiusa e ci si arriva accanto" % c, b.is_crate(c) and Board.DIRS.any(func(d: Vector2i) -> bool: return passi.has(c + d) and not b.has_wall(c, c + d)))
	for r in m.giri[0] + m.pattuglia: ok("le tappe del giro sono libere", r.all(func(c: Vector2i) -> bool: return b.is_walkable(c)))
	# le mura: si entra solo dagli ingressi della tavola
	var varchi := []; var f := MappaAvamposto.FORTE
	for y in b.size.y: for x in b.size.x: for d in Board.DIRS:
		var c := Vector2i(x, y); var q: Vector2i = c + d
		if not f.has_point(c) and f.has_point(q) and not b.has_wall(c, q) and b.is_walkable(q): varchi.append([c, q])
	ok("si entra solo da cancello, breccia, fienile e trincea: %s" % [varchi], varchi.size() == MappaAvamposto.BRECCHE.size() and varchi.all(func(v: Array) -> bool: return v in MappaAvamposto.BRECCHE))
	# un ingresso solo aperto alla volta: ognuno basta da se
	for gruppo in [["il cancello", 0, 2], ["la breccia a ovest", 2, 4], ["il fienile", 4, 6], ["la trincea", 6, 9]]:
		var solo := m.tavola(b)
		for i in MappaAvamposto.BRECCHE.size(): if i < gruppo[1] or i >= gruppo[2]: solo.add_wall(MappaAvamposto.BRECCHE[i][0], MappaAvamposto.BRECCHE[i][1])
		var p := Cpu.distances(solo, vicino); ok("%s porta al generatore, in %d passi" % [gruppo[0], p.get(MappaAvamposto.BRECCHE[gruppo[1]][0], 999)], p.has(MappaAvamposto.BRECCHE[gruppo[1]][0]))
	# in alto si vede fuori
	ok("dalla torre si vede oltre le mura", b.has_line_of_sight(Vector2i(3, 3), Vector2i(0, 5)) and b.has_line_of_sight(Vector2i(24, 16), Vector2i(20, 19)))
	ok("da terra le mura tolgono la vista, dalle feritoie no", not b.has_line_of_sight(Vector2i(6, 16), Vector2i(6, 18)) and b.has_line_of_sight(Vector2i(4, 16), Vector2i(4, 18)))
	ok("dal camminamento si spara fuori", b.has_line_of_sight(Vector2i(8, 2), Vector2i(8, 0)) and b.has_line_of_sight(Vector2i(8, 0), Vector2i(8, 2)))
	ok("la trincea ripara", b.copre(Vector2i(24, 8), Vector2i.RIGHT, Vector2i(27, 8)) and b.has_line_of_sight(Vector2i(24, 8), Vector2i(27, 8)))
	ok("dalle finestre di casa si vede il cortile", t.has_line_of_sight(Vector2i(13, 12), Vector2i(16, 11)))
	ok("dove si e", m.dove(Vector2i(3, 3)) == "SULLA TORRE" and m.dove(Vector2i(24, 8)) == "IN TRINCEA" and m.dove(Vector2i(12, 8)) == "IN CASA, AL PIANO DI SOPRA" and m.dove(Vector2i(12, 18)) == "FUORI DALLE MURA")
	for n: String in b.cose.values(): if not Tiro.COSE.has(n): ok("manca la misura di %s in Tiro.COSE" % n, false)
	m.free(); _vista(); print("ERRORI: ", bad); quit(1 if bad else 0)


## La grafica: oggetti fatti apposta, dettagli, luci, atmosfera e suoni.
func _vista() -> void:
	var m := MappaAvamposto.new(); root.add_child(m); m.build_rules(); m.build_view(); m.set_process(false); var nomi: Array = m.board.cose.values()
	ok("oggetti fatti per la fattoria", ["p_pickup_m", "p_officina_m", "p_fieno_m", "p_antenna_m", "p_cucina_m", "p_tavola_m", "p_letto_legno_m", "p_cassapanca_m", "p_riflettore_m", "p_albero_spoglio_m", "p_spaventapasseri_m"].all(func(n: String) -> bool: return n in nomi))
	ok("i mobili di casa si rompono", ["p_officina_m", "p_tavola_m", "p_letto_legno_m", "p_cassapanca_m", "p_fieno_m"].all(func(n: String) -> bool: return Ripari.PEZZO.has(n) and Ripari.UFFICIO.has(n)) and m.board.rompibili.has(Vector2i(7, 12)))
	var a := AmbienteAvamposto.new(); root.add_child(a); a.prepara(m); var d: DettagliAvamposto = m.get_node("DettagliAvamposto")
	ok("la fattoria e vissuta: %d pezzi" % d.pezzi_vissuti, d.pezzi_vissuti > 1000 and d.get_child_count() > 20)
	var omni: Array = m.find_children("*", "OmniLight3D", true, false); var troppe := []
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null: continue
		var q := n.transform * n.get_aabb(); if q.size.x > 20.0 and q.size.z > 15.0: continue   # il basamento nero del diorama
		var quante := omni.filter(func(l: OmniLight3D) -> bool: return l.position.distance_to(l.position.clamp(q.position, q.end)) < l.omni_range).size()
		if quante > 8: troppe.append([n.name, quante])
	ok("nessun oggetto prende piu di 8 luci %s" % [troppe], troppe.is_empty() and omni.size() == DettagliAvamposto.LUCI.size() + MappaAvamposto.RIFLETTORI.size())
	a._tra = 0.0; a._process(0.01); a._process(0.05); ok("ogni tanto il generatore perde un colpo", a.cali == 1 and omni[0].light_energy < DettagliAvamposto.LUCI[0][1])
	Ambiente.attiva = false; a.aggiorna(); ok("con l'atmosfera spenta le lampade stanno ferme e i dettagli restano", not a.visible and is_equal_approx(omni[0].light_energy, DettagliAvamposto.LUCI[0][1]) and d.visible); Ambiente.attiva = true
	var sole: DirectionalLight3D = m.find_children("*", "DirectionalLight3D", true, false)[0]; var luna := sole.light_energy
	a.fase(true, true); ok("di giorno il sole e alto e le lampade quasi spente", sole.light_energy > luna and omni[0].light_energy < 0.2 * DettagliAvamposto.LUCI[0][1])
	a.fase(false); for i in 30: a._process(0.1)
	ok("in mezzo c'e il tramonto", a.giorno > 0.0 and a.giorno < 1.0); for i in 30: a._process(0.1)
	ok("di notte tornano luna e lampade", a.giorno == 0.0 and is_equal_approx(sole.light_energy, luna) and omni[0].light_energy > 0.5 * DettagliAvamposto.LUCI[0][1])
	var finta := Partita.new(); root.add_child(finta); a.reparent(finta, false); a._process(0.01); var di_giorno := a.giorno == 1.0
	finta.battle.pausa = false; a._process(0.01); ok("la luce segue la fase: pausa giorno, orda notte", di_giorno and a.meta == 0.0)
	var tinta: Color = omni[0].light_color; var n := NotteZombie.new(); root.add_child(n); n.prepara(m); ok("la notte del supermercato non spegne le lampade", omni[0].light_color == tinta)
	ok("suoni nuovi", ["amb_avamposto", "amb_civetta", "amb_lamiera"].all(func(x: String) -> bool: return ResourceLoader.exists("res://audio/effetti/%s.ogg" % x)))
	ok("i passi: legno in casa, terra nei campi", MappaAvamposto.superficie(Vector3(8, 2.4, 8)) == "legno" and MappaAvamposto.superficie(Vector3(1, 1.2, 1)) == "terra")
	n.free(); finta.free(); m.free()



class Fase extends RefCounted:
	var pausa := true
	var is_over := false
	func preparazione() -> bool: return pausa


class Partita extends Node3D:
	var battle := Fase.new()

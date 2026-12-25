extends SceneTree
## Le armi che si sbloccano vincendo contro il computer (interfaccia/carriera.gd): la scala, cosa puo scegliere chi gioca, cosa pesca il nemico, l'ARMERIA coi lucchetti e la finestra dell'arma nuova.
## Le mosse e la vittoria in una partita vera le prova prova_mosse.gd. Uso: godot --headless --path . -s tests/prova_carriera.gd
const R := Unit.Role
var bad := 0


func ok(nome: String, cond: bool) -> void: bad += int(not cond); print("OK " if cond else "ERRORE ", nome)
func via(f: String) -> void: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
func tasto(k: int) -> void: var e := InputEventKey.new(); e.keycode = k; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame


## Vero se il nemico si presenta con tutte le armi aperte da chi gioca e con nessun'altra. Un po' di partite a caso, poi ogni pescata possibile.
func nemico() -> bool:
	var tutti := Libreria.ELENCO.map(func(v: Dictionary) -> int: return v.ruolo)
	for i in 20:
		var a: Array = Libreria.armamenti([tutti, tutti])[1]
		if not range(tutti.size()).all(func(k: int) -> bool: return Armeria.puo(tutti[k], a[k]) and Carriera.aperta(a[k])): return false
	for r: int in tutti:
		var giuste := Armeria.di(r).filter(func(n: String) -> bool: return Carriera.aperta(n)); var uscite := {}; for d in giuste.size() + 2: uscite[Armeria.a_caso(r, d, Carriera.chiuse())] = true
		if uscite.size() != giuste.size() or not giuste.all(func(n: String) -> bool: return uscite.has(n)): return false
	return true


func _init() -> void:
	await process_frame
	Carriera.file = "user://prova_carriera_armi.cfg"; Libreria.file = "user://prova_carriera_opzioni.cfg"; for f: String in [Carriera.file, Libreria.file]: via(f)
	var serie: Array = Armeria.DI_SERIE.values(); var scala: Array = Carriera.ARMI.reduce(func(t: Array, x: Array) -> Array: return t + x, [])
	# la scala
	ok("ogni arma non di serie si apre una volta sola: %d in %d vittorie" % [scala.size(), Carriera.ARMI.size()], Armeria.ARMI.keys().all(func(n: String) -> bool: return scala.count(n) == (0 if n in serie or Armeria.nascosta(n) else 1)) and scala.all(func(n: String) -> bool: return Armeria.ARMI.has(n)))
	ok("ogni vittoria apre due cose, mosse comprese", range(Carriera.ARMI.size()).all(func(i: int) -> bool: return Carriera.ARMI[i].size() + Carriera.MOSSE.filter(func(m: Dictionary) -> bool: return m.vittorie == i + 1).size() == 2))
	ok("con le prime quattro vittorie ogni operatore ha almeno due armi nuove", Libreria.ELENCO.all(func(v: Dictionary) -> bool: return Carriera.ARMI.slice(0, 4).reduce(func(t: Array, x: Array) -> Array: return t + x, []).filter(func(n: String) -> bool: return Armeria.puo(v.ruolo, n)).size() >= 2))
	ok("nelle altre prove tutto e aperto", not Carriera.attiva and Carriera.chiuse().is_empty() and Carriera.aperta("talpa") and Carriera.prossime().is_empty())
	# si comincia: solo quelle di serie
	Carriera.attiva = true; Libreria.sorteggio = true; Libreria.armi = {}
	ok("all'inizio sono chiuse tutte e solo quelle da sbloccare", Carriera.chiuse().keys() == scala and Carriera.chiuse().grillo == 1 and Carriera.chiuse().nibbio == Carriera.ARMI.size() and serie.all(func(n: String) -> bool: return Carriera.aperta(n)))
	Libreria.impugna(R.ENGINEER, "talpa"); ok("un'arma chiusa non si impugna", Libreria.armi.is_empty())
	var c := ConfigFile.new(); c.set_value("squadra", "armi", {"Genio": "talpa", "Assalto": "grillo", "Cecchino": "airone"}); c.save(Libreria.file); Libreria.ricorda_armi(); ok("le scelte di prima ancora chiuse tornano di serie", Libreria.armi == {R.SNIPER: "airone"})
	ok("il nemico ha solo armi di serie", nemico() and Libreria.armamenti([Battle.SQUAD, Battle.SQUAD])[1] == Battle.SQUAD.map(func(r: int) -> String: return Armeria.DI_SERIE[r]))
	# si vince, e si apre
	for v in range(1, Carriera.ARMI.size() + 3):
		var cose := Carriera.vince(); var armi := cose.filter(func(x: Dictionary) -> bool: return x.has("arma")).map(func(x: Dictionary) -> String: return x.arma); var attese: Array = Carriera.ARMI[v - 1] if v <= Carriera.ARMI.size() else []
		var aperte: Array = scala.filter(func(n: String) -> bool: return Carriera.aperta(n)); ok("vittoria %d: %s" % [v, "apre " + Carriera.elenco(armi) if not armi.is_empty() else "non c'e piu niente da aprire"], Carriera.vittorie() == v and armi == attese and Carriera.nuove() == attese and aperte.size() == Carriera.ARMI.slice(0, v).reduce(func(t: Array, x: Array) -> Array: return t + x, []).size() and Carriera.prossime() == (Carriera.ARMI[v] if v < Carriera.ARMI.size() else []))
		ok("  il nemico usa quelle, tutte quelle e nient'altro", nemico())
		Carriera.viste(attese); ok("  guardate, non sono piu nuove", Carriera.nuove().is_empty() and Carriera.vittorie() == v)
	Libreria.ricorda_armi(); ok("aperte, tornano le scelte di prima", Libreria.armi == {R.ASSAULT: "grillo", R.ENGINEER: "talpa", R.SNIPER: "airone"})
	c = ConfigFile.new(); c.set_value("carriera", "vittorie", "tante"); c.set_value("carriera", "nuove", ["bazooka", 3, "grillo"]); c.save(Carriera.file); ok("file rovinato: si riparte da zero senza errori", Carriera.vittorie() == 0 and Carriera.nuove() == ["grillo"])
	await _armeria(); await _finestra()
	for f: String in [Carriera.file, Libreria.file]: via(f)
	print("PROVA CARRIERA: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


## SCEGLI LA SQUADRA e ARMERIA con due vittorie: GRILLO vista, CALABRONE nuova, il resto col lucchetto.
func _armeria() -> void:
	via(Carriera.file); via(Libreria.file); Libreria.armi = {}; Carriera.vince(); Carriera.vince(); Carriera.viste(["grillo"])
	var s := SelezioneSquadra.new(); root.add_child(s); await process_frame; s.apri("PROVA"); await process_frame; ok("il segno di arma nuova", s._nuove == ["calabrone"])
	var a := s.armeria; a.apri(R.ASSAULT); await process_frame; ok("ARMERIA: chiuse quelle giuste", a._chiuse.has("istrice") and a._chiuse.istrice == 1 and not a._chiuse.has("calabrone") and not a._chiuse.has("mastino") and a._vinte == 2)
	a._sceglie("istrice"); await process_frame; ok("una chiusa si prova soltanto: " + a._chi.text, a.in_mano == "istrice" and a.soldato.arma.nome == "istrice" and a.sua() == "mastino" and Libreria.armi.is_empty() and "MASTINO" in a._chi.text)
	a._mostra("istrice"); a._scala.queue_redraw(); await process_frame
	a._sceglie("calabrone"); await process_frame; ok("una aperta si impugna", a.sua() == "calabrone" and Libreria.armi == {R.ASSAULT: "calabrone"} and a.in_mano == "calabrone")
	a._sceglie("istrice"); a._chiudi(); await process_frame; ok("si chiude con una di prova in mano: resta quella scelta, e la nuova e vista", Libreria.armi == {R.ASSAULT: "calabrone"} and s._nuove.is_empty() and Carriera.nuove().is_empty())
	ok("in partita ci va quella scelta", Libreria.armamenti([[R.ASSAULT], [R.MEDIC]])[0] == ["calabrone"]); s.queue_free(); await process_frame


## Dopo la vittoria: una finestra per arma, in ordine.
func _finestra() -> void:
	var s := Sblocco.new(); root.add_child(s); await process_frame; var chiusa := [false]; s.chiuso.connect(func() -> void: chiusa[0] = true)
	s.mostra(Carriera.vince()); await process_frame; ok("si apre la prima: " + s.arma, s.visible and s.arma == "istrice" and s.vetrina.nome == "istrice" and s._quante == 2 and s._poi.is_empty())
	for i in 4: s._process(0.5); s.vetrina._process(0.5); await process_frame
	s.prova.pressed.emit(); ok("PROVALA spara", s.vetrina.occupata() and s.vetrina._colpo > 0.0)
	await tasto(KEY_ENTER); ok("Invio passa alla seconda", s.visible and s.arma == "gheppio" and s.vetrina.nome == "gheppio" and not s.vetrina.occupata() and s._poi == Carriera.ARMI[3] and not chiusa[0])
	await tasto(KEY_ENTER); ok("poi si chiude, e non resta niente in memoria", not s.visible and chiusa[0] and s.vetrina == null and s._box.get_child_count() == 0)
	# le scritte ci stanno, qualunque cosa apra la prossima vittoria
	ok("le righe della finestra ci stanno", Carriera.ARMI.all(func(x: Array) -> bool: return Stile.largo(Stile.PIANO, Sblocco.DOVE + " La prossima vittoria apre %s." % Carriera.elenco(x), 15) < Sblocco.FOGLIO.x) and Armeria.ARMI.values().all(func(a: Dictionary) -> bool: return Stile.largo(Stile.PIANO, a.dice, 18) < Sblocco.FOGLIO.x))
	# tutte stanno nel loro spazio fra le scritte, da ogni lato in cui girano: i vertici veri, senza i guanti
	var misure := []
	for n: String in Armeria.ARMI:
		s.mostra([{arma = n}] as Array[Dictionary]); await process_frame; var v := s.vetrina; var peggio := Vector2.ZERO; var punti: Array[Vector3] = []
		for i in v._arma.mesh.get_surface_count():
			var arr := v._arma.mesh.surface_get_arrays(i); var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var ossa: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			for k in range(0, pos.size(), 11): if not ossa[k * 4] in [Scheletro.MANO_S, Scheletro.MANO_D]: punti.append(pos[k])
		for q in 9:
			v._ora = VetrinaArma.ARRIVO * 0.6 + q * PI / 4 / 0.75; v._ora = maxf(v._ora, VetrinaArma.ARRIVO); v._posa(); var da := v._cam.global_transform.affine_inverse() * v._ossa.global_transform
			for x: Vector3 in punti: var p := da * x; var alto := tan(deg_to_rad(VetrinaArma.VISTA / 2.0)) * -p.z; peggio = peggio.max(Vector2(absf(p.x) / (alto * v.size.x / v.size.y), absf(p.y) / alto) * v.size / Sblocco.MOSTRA.size)
		misure.append([n, peggio]); await tasto(KEY_ESCAPE)
	var male := misure.filter(func(m: Array) -> bool: return m[1].x > 1.04 or m[1].y > 1.04 or maxf(m[1].x, m[1].y) < 0.7); ok("tutte grandi e dentro il loro spazio: larghe al massimo %.2f, alte %.2f %s" % [misure.map(func(m: Array) -> float: return m[1].x).max(), misure.map(func(m: Array) -> float: return m[1].y).max(), male], male.is_empty())
	s.queue_free(); await process_frame

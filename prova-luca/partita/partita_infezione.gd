extends "res://partita/partita_razze.gd"
## SOPRAVVIVENZA ZOMBIE, l'infezione vista da chi gioca: l'Ospite che si riapre, il Cieco che ascolta, la nube dello Sporoso.
## Regole: BattagliaInfezione, numeri: Bestiario. Corpi: PedinaInfetta. Nube: SporeVista.

const SPORA := Color(0.93, 0.83, 0.52)
var spore := SporeVista.new()
var _nubi_note := {}             # caselle di nube che la squadra ha visto
var _infette: Array = []         # gli altri pezzi, tenuti in memoria


func _ready() -> void: super(); add_child(spore)
func _bi() -> BattagliaInfezione: return battle as BattagliaInfezione


func start(vs_cpu: bool) -> void:
	spore.pulisci(); _nubi_note.clear(); if _infette.is_empty(): for f in ["ospite_aperto", "gola", "vertebra", "uncino"]: _infette.append(load("res://operatori/modelli/zombie_%s_m.res" % f))
	super(vs_cpu)


func _pezzo(u: UnitaZombie) -> PedinaZombie:
	if u.era >= 0 or u.tipo not in PedinaInfetta.SUE: return super(u)
	if not _materiali.has(int(u.tipo)): _materiali[int(u.tipo)] = PedinaZombie.materiale(map, PedinaMorto.sguardo(u.tipo), false)
	var p := PedinaInfetta.new(); add_child(p); p.setup(u, _materiali[int(u.tipo)], PedinaMorto.VIOLA); return p


# --- eventi

func _gesto(a: Dictionary) -> void: if a.type != "lash": super(a)


func _play(events: Array[Dictionary]) -> void:
	var g := game; await super(events)
	if g != game or _bi() == null: return
	_nebbia()
	for e in events:   # chi e cieco si gira verso quello che ha appena sentito
		if e.type not in ["shot", "smash", "boom", "cough", "scream", "step"] or not e.has("unit") or e.unit < 0 or not _bi().sentiti.has(e.unit): continue
		for p in pieces: if p is PedinaInfetta and p.visible and p.hp > 0 and (p as PedinaInfetta).razza == Zombie.Tipo.CIECO and _z().zombie(p.unit_id).meta == battle.get_unit(e.unit).cell: (p as PedinaInfetta).ascolta(pieces[e.unit].position)


## La nube c'e per chi l'ha vista: quella nata al buio si scopre andandoci.
func _nebbia() -> void:
	var q := {}
	for c: Vector2i in _bi().spore:
		if _nubi_note.has(c) or _bi()._vede(viewer, c): _nubi_note[c] = true; q[c] = _bi().spore[c]
	for c: Vector2i in _nubi_note.keys(): if not _bi().spore.has(c): _nubi_note.erase(c)
	spore.mostra(q)


func _dei_morti(e: Dictionary, seen: bool) -> void:
	match e.type:
		"hatch": await _si_apre(e, seen)
		"lash": await _frustata(e)
		"spores": await _scoppia_in_polvere(e)
		"cough": await _tossisce(e)
		_: await super(e, seen)


func _si_apre(e: Dictionary, seen: bool) -> void:
	var g := game; var p := pieces[e.unit]; var z := pieces[e.nuovo] as PedinaInfetta; _noti.erase(e.nuovo); var d := Mappa.at(e.to); z.position = d
	if not seen: _visti.erase(e.unit); p.visible = false; _suona("morti_schiude", d, -8.0); return
	_guarda(d); p.visible = true; if p is PedinaInfetta: (p as PedinaInfetta).schiudi()
	_suona("morti_schiude", d, 2.0); await _aspetta(PedinaInfetta.ESCE)
	if g != game: return
	var collo := p.position + Vector3(0, 0.25, 0); if p.corpo != null: collo = p.fig.global_transform * p.ossa.get_bone_global_pose(Scheletro.HEAD).origin
	z.visible = true; z.rialzati(p); smembra.copia(p, z); z.cresce(); p.visible = false; _visti.erase(e.unit); z.create_tween().tween_property(z, "position", d, 0.5).from(p.position)
	orda.schizzo(collo, 2.2); sangue.colpo(collo, Vector3.UP, "leggera", 1.0, 0.9, true, 1 << viewer); rig.scossa(0.5); _pop(d, "NON È FINITA", ROSSO)
	if not _detto("ospite_spiegato"): _avvisa("Dal collo è uscito qualcosa: ha poca vita, ma frusta a due caselle. Allontanatevi e sparate")
	await _aspetta(1.15)


func _frustata(e: Dictionary) -> void:
	var g := game; var z := pieces[e.unit] as PedinaInfetta; var t := pieces[e.target]; var dir := (t.position - z.position).normalized(); z.visible = true; set(&"_autore", e.unit); z.face(t.cell - z.cell); rig.look((z.position + t.position) / 2)
	var petto := t.position + Vector3(0, 0.80, 0); z.frusta(petto); _suona("morti_frusta", z.position, 1.0); await _aspetta(PedinaInfetta.FRUSTATA)
	if g != game: return
	rig.scossa(0.35); if e.damage > 0: sangue.colpo(petto, dir.rotated(Vector3.UP, 0.7), "leggera", 1.0, 0.5, true, _chi_vede(e.target))
	_suona("taglio", t.position, 1.0); _prende(e, dir); await _aspetta(0.55)
	if g == game and t.hp > 0: t.rest(map.board)


func _scoppia_in_polvere(e: Dictionary) -> void:
	var d := Mappa.at(e.to); var visto: bool = e.cells.any(func(c: Vector2i) -> bool: return _bi()._vede(viewer, c)); _suona("morti_spore", d, 2.0 if visto else -7.0)
	if not visto: return
	for c: Vector2i in e.cells: _nubi_note[c] = true
	_guarda(d); spore.sbuffo(d); _nebbia(); _pop(d, "SPORE", SPORA); if not _detto("spore_spiegate"): _avvisa("Nella nube si tossisce e si mira peggio: uscite prima di finire il turno. Il fuoco la mangia")
	await _aspetta(0.6)


func _tossisce(e: Dictionary) -> void:
	var g := game; var p := pieces[e.unit]; rig.look(p.position)
	for k in 2:
		_suona("tosse_%d" % (1 + (e.unit + k) % 3), p.position, 1.0); for _i in 2: p.accusa(_davanti(p), "leggera", [] as Array[AABB])
		spore.tosse(p.position + Vector3(0, 1.05, 0) + _davanti(p) * 0.16, _davanti(p)); if k == 0: _pop(p.position, "TOSSISCE", SPORA)
		await _aspetta(0.55)
		if g != game: return
	effetti.onda(p.position + Vector3(0, 0.1, 0), SPORA, Bestiario.SENTE_TOSSE * 0.6, 0.7); if not _detto("tosse_spiegata"): _avvisa("Quella tosse l'hanno sentita tutti")
	if p.hp > 0: p.rest(map.board)


func _davanti(p: Pedina) -> Vector3: return Vector3(sin(p._yaw), 0, cos(p._yaw))


# --- voci

func _lamento_di(p: Pedina) -> String:
	if not p is PedinaInfetta: return super(p)
	match (p as PedinaInfetta).razza:
		Zombie.Tipo.CIECO: return "morti_cieco"
		Zombie.Tipo.OSPITE: return "morti_spina" if (p as PedinaInfetta).aperto else "morti_ospite"
	return super(p)


# --- cosa si legge

func _effetti(u: UnitaCarte, prima := "") -> String:
	var t := super(u, prima); if BattagliaInfezione.cieco(u) and u.is_alive(): t += prima + "NON VI VEDE"
	return t


func _refresh() -> void:
	super()
	if _bi() == null or not _pronto() or in_uso >= 0 or sopprime or fase != Fase.NIENTE or passa or _foe(hover) != null or not _nubi_note.has(hover) or not _bi().spore.has(hover): return
	info.visible = true; info.text = "SPORE: mira -%d, e chi ci finisce il turno tossisce" % Bestiario.SPORE_MIRA

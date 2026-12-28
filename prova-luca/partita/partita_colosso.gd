extends "res://partita/partita_notte.gd"
## IL COLOSSO, la schermata: arrivo, passi, muri che vengono giu, bozzi che crescono, mutanti strappati di dosso e tirati. Regole: BattagliaColosso; pezzi: PedinaColosso e PedinaMozzato.
## Serve a chi lo mette in campo (oggi la Campagna, ondata 15). Dove non c'e, non cambia niente.

const AMBRA_VIVA := Color(1.0, 0.62, 0.20)   # i bozzi e quello che ne nasce
const SUOI := ["colosso_cresce", "colosso_nasce", "colosso_lancia", "colosso_sfonda", "colosso_schianto"]
var _suoi_modelli: Array = []


func _bcol() -> BattagliaColosso: return battle as BattagliaColosso
func _grosso() -> PedinaColosso:
	for p in pieces: if p is PedinaColosso and p.hp > 0: return p
	return null


func start(vs_cpu: bool) -> void:
	if _suoi_modelli.is_empty(): for f in ["bozzo", "colosso", "mozzato", "mozzato_due"]: _suoi_modelli.append(load("res://operatori/modelli/zombie_%s_m.res" % f))
	await super(vs_cpu)


func _pezzo(u: UnitaZombie) -> PedinaZombie:
	if u.era >= 0 or u.tipo not in [Zombie.Tipo.COLOSSO, Zombie.Tipo.BOZZO, Zombie.Tipo.MOZZATO]: return super(u)
	var chiave := int(Zombie.Tipo.COLOSSO)
	if not _materiali.has(chiave): _materiali[chiave] = PedinaZombie.materiale(map, PedinaMorto.sguardo(Zombie.Tipo.COLOSSO))
	var p: PedinaMorto = PedinaColosso.new() if u.tipo == Zombie.Tipo.COLOSSO else PedinaMozzato.new(); add_child(p); p.setup(u, _materiali[chiave], PedinaMorto.VIOLA)
	if p is PedinaColosso: (p as PedinaColosso).tonfo.connect(_trema)
	return p


## Un piede, o tutto lui, tocca terra: si sente anche se non lo si vede.
func _trema(dove: Vector3, forte: float) -> void:
	var caduto := forte > 1.0; if not caduto: _suona("colosso_passo_%d" % randi_range(1, 2), dove, 1.0)
	rig.scossa(forte * (1.0 if _in_vista(dove) else 0.5))
	if not _in_vista(dove): return
	effetti.polvere(dove, 2.6 if caduto else 1.1)
	if caduto: for i in 6: effetti.polvere(dove + Vector3(randf_range(-1.4, 1.4), 0.1, randf_range(-1.4, 1.4)), 1.8)
func _in_vista(_d: Vector3) -> bool: var p := _pezzo_grosso(); return p != null and p.visible
func _pezzo_grosso() -> PedinaColosso:
	for p in pieces: if p is PedinaColosso: return p
	return null


# --- il mouse: lui copre nove caselle, e quelli che ha addosso stanno in alto

func _pick(m: Vector2) -> Vector2i:
	var b := _grosso()
	if b == null or not b.visible: return super(m)
	var meno := 1e9; var out := Vector2i(-1, -1)
	for p in pieces:
		if not p is PedinaMozzato or not p.visible or p.hp <= 0 or not (p as PedinaMozzato).addosso_a_lui(): continue
		var o := p.position + Vector3(0, 0.8, 0); var c := rig.cam.unproject_position(o); var r := c.distance_to(rig.cam.unproject_position(o + rig.cam.global_basis.y * 0.42)); var d := m.distance_to(c)
		if d < r and d < meno: meno = d; out = p.cell
	if out.x >= 0: return out
	var sotto := super(m)
	for u in battle.living(viewer): if u.cell == sotto: return sotto   # un soldato davanti a lui vince
	var piede := rig.cam.unproject_position(b.position + Vector3(0, 0.5, 0)); var cima := rig.cam.unproject_position(b.position + Vector3(0, 2.9, 0)); var largo := rig.cam.unproject_position(b.position + Vector3(0, 1.6, 0)).distance_to(rig.cam.unproject_position(b.position + Vector3(0, 1.6, 0) + rig.cam.global_basis.x * 0.95))
	if m.distance_to(Geometry2D.get_closest_point_to_segment(m, piede, cima)) < largo: return b.cell
	return b.cell if sotto in Colosso.corpo(b.cell) and _foe(sotto) == null else sotto


# --- eventi

func _gesto(a: Dictionary) -> void: if a.type not in ["incede", "schianto"]: super(a)


## I suoi eventi prendono la strada di quelli degli altri morti, uno alla volta e nell'ordine giusto.
func _play(events: Array[Dictionary]) -> void:
	var g := game; var fila: Array[Dictionary] = []
	for e in events:
		if e.type not in SUOI: fila.append(e); continue
		if not fila.is_empty(): await super(fila); fila = []
		if g != game: return
		await _del_colosso(e, viewer in e.seen_by)
		if g != game: return
	await super(fila)


func _dei_morti(e: Dictionary, seen: bool) -> void:
	if e.type != "boss" or e.get("tipo", -1) != Zombie.Tipo.COLOSSO: await super(e, seen); return
	var g := game; var p := pieces[e.unit] as PedinaColosso; var z := _z().zombie(e.unit); p.visible = true; p.face(z.verso); rig.look(p.position); p.urla(); await _aspetta(0.48)
	if g != game: return
	avviso.entra(z); _suona("colosso_ruggito", Vector3.INF, 3.0); rig.scossa(1.2); effetti.onda(p.position + Vector3(0, 0.1, 0), PedinaMorto.ANELLO, 5.0, 1.4); await _aspetta(2.7)
	if g == game: _avvisa("Gli crescono addosso tre bozzi. Un turno e sono mutanti, il turno dopo ve li tira: scoppiateli prima")


func _del_colosso(e: Dictionary, seen: bool) -> void:
	var g := game; var p := pieces[e.unit] as PedinaColosso
	match e.type:
		"colosso_cresce":
			for id: int in e.chi: var z := pieces[id] as PedinaMozzato; z.attacca(p, maxi(0, _z().zombie(id).attacco), false); z.cell = battle.get_unit(id).cell; z.visible = seen
			if seen: _suona("bozzo_cresce", p.position, 0.0); await _aspetta(1.0)
		"colosso_nasce":
			for id: int in e.chi: (pieces[id] as PedinaMozzato).nasce(); pieces[id].hp = _z().zombie(id).hp; if seen: orda.schizzo(pieces[id].position + Vector3(0, 0.9, 0), 0.7)
			if not seen: return
			rig.look(p.position); _suona("morti_schiude", p.position, 1.0); _suona("ringhio", p.position, 1.0); _avvisa("I mutanti sono pronti: al prossimo turno ve li tira addosso"); await _aspetta(1.1)
		"colosso_lancia": await _tira(e, p)
		"colosso_sfonda": await _butta_giu(e, p)
		"colosso_schianto":
			var t := pieces[e.target]; set(&"_autore", e.unit); p.visible = true; p.face(_z().zombie(e.unit).verso); rig.look((p.position + t.position) / 2); p.schianta(); await _aspetta(PedinaColosso.COLPO)
			if g != game: return
			var dir := (t.position - p.position).normalized(); _suona("colosso_schianto", t.position, 3.0); rig.scossa(1.1); effetti.onda(t.position + Vector3(0, 0.08, 0), OSSA, 1.8, 0.45); effetti.polvere(t.position, 2.0); sangue.colpo(t.position + Vector3(0, 0.9, 0), dir, "pesante", 1.0, 1.0, true, _chi_vede(e.target)); _prende(e, dir, "pesante"); await _aspetta(0.40)


## Si gira verso chi vuole, se lo strappa di dosso, lo tira. Chi vola lo si segue con la vista.
func _tira(e: Dictionary, p: PedinaColosso) -> void:
	var g := game; var z := pieces[e.chi] as PedinaMozzato; var t := pieces[e.target]; var prima := p.verso; p.visible = true; z.visible = true; rig.look(p.position); p.face(e.to - p.cell)
	_suona("grosso", p.position, 1.0); await _aspetta(0.30); if g != game: return
	p.strappa(e.posto); await _aspetta(PedinaColosso.presa(e.posto)); if g != game: return
	z.afferrato_da_lui(); _suona("colosso_strappo", p.position, 2.0); orda.schizzo(z.position + Vector3(0, 0.7, 0), 1.5); rig.scossa(0.3); await _aspetta(PedinaColosso.tiro(e.posto)); if g != game: return
	_suona("colosso_tiro", p.position, 3.0); rig.look((Mappa.at(e.to) + t.position) / 2); z.vola(e.to); await _aspetta(PedinaMozzato.VOLO); if g != game: return
	var d := Mappa.at(e.to); effetti.polvere(d, 1.8); effetti.onda(d + Vector3(0, 0.08, 0), AMBRA_VIVA, 1.3, 0.4); orda.schizzo(d + Vector3(0, 0.25, 0), 1.2); _suona("mat_sacco", d, 3.0); _suona("osso", d, 0.0); rig.scossa(0.55); _pop(d, "ARRIVA!", AMBRA_VIVA); _fog()
	if not _detto("mozzato_spiegato"): _avvisa("Atterra stordito: si muove dal prossimo turno, e lento. 2 di vita")
	await _aspetta(0.55); if g == game and p.hp > 0: p.face(prima)


## Muri, vetri, scaffali e macchine: passa e non restano. Lui ci mette la spalla, poi il passo.
func _butta_giu(e: Dictionary, p: PedinaColosso) -> void:
	var g := game; var d := Vector3.ZERO; for c: Vector2i in e.celle: d += Mappa.at(c) / e.celle.size()
	if p.position.distance_to(d) > 0.3: p.face(Vector2i(signi(roundi(d.x - p.position.x)), signi(roundi(d.z - p.position.z))))
	p.visible = true; rig.look(d); p.sfonda(); await _aspetta(PedinaColosso.SPALLATA)
	if g != game: return
	var da := p.position; _suona("colosso_muro", d, 3.0); rig.scossa(1.4)
	for l: Array in e.bordi: var m := _sul_muro(l[0], l[1]); _apre(l[0], l[1]); _calcinacci(m, l[1] - l[0]); effetti.polvere(m, 2.0)
	for x: Array in e.cose:
		if effetti.danni != null: effetti.danni.rovina(x[1], 3, da)
		for c: Vector2i in x[1]: effetti.polvere(Mappa.at(c), 1.5)
	_terreno(); _scoppiato(); _fog(); _pop(d + Vector3(0, 1.0, 0), "SFONDA", OSSA); await _aspetta(0.35)


# --- come se ne vanno

func _abbatti(id: int) -> void:
	var p := pieces[id]; var b := p as PedinaMozzato
	if p.posa != "morto" and b != null and b.stato == PedinaMozzato.SACCA and p.visible:
		var su := p.position + Vector3(0, 0.8, 0); _suona("bozzo_scoppia", su, 3.0); orda.schizzo(su, 1.8); effetti.onda(su, AMBRA_VIVA, 0.9, 0.3)
		if _grosso() != null and _grosso().posa != "morto": _pop(su, "SCOPPIATO", AMBRA_VIVA)
	elif p.posa != "morto" and p is PedinaColosso: _suona("colosso_cade", Vector3.INF, 3.0)
	await super(id)


func _lamento_di(p: Pedina) -> String: return "grosso" if p is PedinaColosso else super(p)


## I bozzi non hanno il nome: solo lo stemma e la vita, vicino alla sacca. Quelli dentro una scena aspettano.
func _targhetta(p: Pedina) -> void:
	if p is PedinaMozzato and (p as PedinaMozzato).stato in [PedinaMozzato.PRESO, PedinaMozzato.VOLA]: return
	super(p)

extends "res://partita/partita_superstiti.gd"
## SOPRAVVIVENZA ZOMBIE, i mostri (Luca, 25/12/2026): undici razze viola sulla mappa, lo stemma accanto al nome, i mestieri e i boss, visti da chi gioca.
## Regole: BattagliaOrda, numeri: Bestiario e Zombie.TIPI. Corpi: PedinaMorto. Acido, getti e catena: OrdaVista. Stemmi: IconeMorti. Schede e boss: AvvisoMorti.

const TOSSICO := Color(0.62, 1.0, 0.30)
const CAPO := PedinaMorto.CAPO
const PARTI_VIA := ["ELMETTO SCIOLTO", "GUANTI SCIOLTI", "GIACCA SCIOLTA", "STIVALI SCIOLTI"]
const NOMI_CAUSA := {"acido": "ACIDO", "scoppio": "SCOPPIO", "pallini": "PALLINI"}
const LAMENTI := {Zombie.Tipo.CANE: "morti_cane_1", Zombie.Tipo.VEDOVA: "morti_vedova", Zombie.Tipo.BESTIONE: "grosso", Zombie.Tipo.GONFIO: "grosso", Zombie.Tipo.CORAZZATO: "grosso", Zombie.Tipo.MACELLAIO: "grosso"}
var orda := OrdaVista.new()
var avviso := AvvisoMorti.new()
var _aspetta_scoppio := false      # un gonfio si sta gonfiando: il resto aspetta
var _richiama := false             # la vedova ha appena alzato le braccia
var _cause: Array[Dictionary] = [] # i danni di questi eventi che hanno un nome loro
var _razze: Array = []             # i modelli restano caricati


func _ready() -> void: super(); add_child(orda)
func _bo() -> BattagliaOrda: return battle as BattagliaOrda


func start(vs_cpu: bool) -> void:
	_aspetta_scoppio = false; _richiama = false; orda.pulisci(); avviso.ricomincia()
	if _razze.is_empty(): for l: Array in PedinaMorto.FILE.values(): for f: String in l: _razze.append(load("res://operatori/modelli/zombie_%s_m.res" % f))
	super(vs_cpu); _presenta_razze()


func _notte(seme: int) -> void: battle = BattagliaOrda.crea(map, map.board, seme, squadre[0]); cpu = CpuOrda.new(seme)


func _pezzo(u: UnitaZombie) -> PedinaZombie:
	var infetto := u.era >= 0; var chiave := 99 if infetto else int(u.tipo)
	if not _materiali.has(chiave): _materiali[chiave] = PedinaZombie.materiale(map, Color(0.55, 0.05, 0.30) if infetto else PedinaMorto.sguardo(u.tipo), infetto)
	var p: PedinaMorto = PedinaRazza.new() if u.tipo in PedinaRazza.SUE and not infetto else PedinaMorto.new(); add_child(p); p.setup(u, _materiali[chiave], PedinaMorto.VIOLA); return p


# --- eventi

func _gesto(a: Dictionary) -> void:
	match a.type:
		"vomit": var p := pieces[a.unit] as PedinaMorto; _in_scena(p, pieces[a.target]); p.vomita()
		"hook": var p := pieces[a.unit] as PedinaMorto; _in_scena(p, pieces[a.target]); p.aggancia()
		"raise": var p := pieces[a.unit] as PedinaMorto; p.visible = true; rig.look(p.position); p.evoca(); _richiama = true; _suona("morti_vedova", p.position, 3.0)
		"burst": var p := pieces[a.unit] as PedinaMorto; p.visible = true; rig.look(p.position); _aspetta_scoppio = true; _suona("morti_acido", p.position, 0.0); _pop(p.position + Vector3(0, 0.3, 0), "STA PER SCOPPIARE", OTTONE); p.si_tende(0.8)
		_: super(a)


func _in_scena(p: Pedina, t: Pedina) -> void: p.visible = true; p.face(t.cell - p.cell); rig.look((p.position + t.position) / 2)


func _play(events: Array[Dictionary]) -> void:
	var g := game
	if _aspetta_scoppio: _aspetta_scoppio = false; await _aspetta(0.8)
	if g != game: return
	_cause = events.filter(func(e: Dictionary) -> bool: return e.type == "hurt" and e.has("causa"))
	await super(events)
	if g == game and _bo() != null: orda.mostra_acido(_bo().acido); _presenta_razze()


## Le altre modalita chiamano FUOCO ogni danno che non e sangue: qui si dice cosa e stato davvero.
func _pop(p: Vector3, s: String, c: Color) -> void:
	if s == "FUOCO":
		for i in _cause.size():
			if not (pieces[_cause[i].unit].position + Vector3(0, 0.35, 0)).is_equal_approx(p): continue
			s = NOMI_CAUSA.get(_cause[i].causa, s); _cause.remove_at(i); break
		if s == "ACIDO": c = TOSSICO
	super(p, s, c)


func _dei_morti(e: Dictionary, seen: bool) -> void:
	match e.type:
		"vomit": await _getto(e)
		"hook": await _gancio(e)
		"push": await _spinta(e)
		"burst": await _bum(e)
		"crawls": await _striscia(e, seen)
		"risen": await _risorge(e)
		"boss":
			var z := _z().zombie(e.unit); avviso.entra(z); _suona("morti_capo", Vector3.INF, 3.0); rig.scossa(0.7); rig.look(Mappa.at(z.cell)); effetti.onda(Mappa.at(z.cell) + Vector3(0, 0.1, 0), PedinaMorto.ANELLO, 3.6, 1.2); await _aspetta(2.6)
		_: await super(e, seen)


## Toglie la vita sul tavolo quando il colpo arriva, come fa il morso.
func _prende(e: Dictionary, dir: Vector3, arma := "leggera") -> void:
	var t := pieces[e.target]; _colpito_da(e.target, arma, dir, e.damage)
	if t.hp > 0 and t.hp <= e.damage: _muore_ora(e.target)
	t.hp -= e.damage; scudi[e.target] -= e.absorbed; _parato = e.absorbed; _pop(t.position, "-%d" % e.damage, ROSSO); _parato = 0
	if t.hp > 0: _parla("grave" if t.hp <= 1 else "ferito", e.target)


func _getto(e: Dictionary) -> void:
	var g := game; var z := pieces[e.unit] as PedinaMorto; var t := pieces[e.target]; set(&"_autore", e.unit); await _aspetta(PedinaMorto.VOMITO)
	if g != game: return
	_suona("morti_vomito", z.position, 2.0); var dir := (t.position - z.position).normalized(); orda.getto(z.position + dir * 0.22 + Vector3(0, 1.08, 0), t.position + Vector3(0, 0.55, 0)); await _aspetta(0.42)
	if g != game: return
	_suona("morti_acido", t.position, 0.0); _prende(e, dir); orda.mostra_acido(_bo().acido); _pop(t.position + Vector3(0, 0.4, 0), "ACIDO", TOSSICO)
	if e.sciolto >= 0: await _aspetta(0.35); _pop(t.position + Vector3(0, 0.7, 0), PARTI_VIA[e.sciolto], FERRO); zaino.lampo(e.target, e.sciolto)
	if g != game: return
	if not _detto("acido_spiegato"): _avvisa("L'acido resta a terra %d round: chi ci passa o ci resta perde 1 di vita" % Bestiario.ACIDO)
	await _aspetta(0.6)
	if g == game and t.hp > 0: t.rest(map.board)


func _gancio(e: Dictionary) -> void:
	var g := game; var z := pieces[e.unit] as PedinaMorto; var t := pieces[e.target]; set(&"_autore", e.unit); await _aspetta(PedinaMorto.GANCIO)
	if g != game: return
	_suona("morti_gancio", z.position, 2.0); var x := orda.catena(); var dir := (t.position - z.position).normalized(); var su := Vector3(0, 0.95, 0); var mano := z.position + dir * 0.45 + su; var da := t.position; var a := Mappa.at(e.to)
	var tw := create_tween(); tw.tween_method(func(k: float) -> void: if is_instance_valid(x): orda.tendi(x, mano, mano.lerp(da + su, k), 0.12 * (1.0 - k)), 0.0, 1.0, 0.16); await tw.finished
	if g != game: return
	rig.scossa(0.4); sangue.colpo(t.position + su, dir, "leggera", 1.0, 0.4, true, _chi_vede(e.target)); _suona("morso", t.position, 0.0); _prende(e, dir); _pop(t.position + Vector3(0, 0.4, 0), "AGGANCIATO", CAPO); await _aspetta(0.22)
	if g != game: return
	t.cell = e.to; t.face(z.cell - e.to); tw = create_tween(); tw.tween_method(func(k: float) -> void:
		t.position = da.lerp(a, k) + Vector3(0, 0.16 * sin(k * PI), 0)
		if is_instance_valid(x): orda.tendi(x, mano, t.position + su), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if is_instance_valid(x): x.queue_free()
	if g != game: return
	effetti.polvere(t.position, 0.8); rig.scossa(0.3); _suona("mat_sacco", t.position, 0.0); rig.look(t.position); _fog(); await _aspetta(0.4)
	if g == game and t.hp > 0: t.rest(map.board)


func _spinta(e: Dictionary) -> void:
	var g := game; var t := pieces[e.target]; var da := t.position; var dir := (da - pieces[e.unit].position).normalized()
	if e.muro:
		var tw := create_tween(); tw.tween_property(t, "position", da + dir * 0.18, 0.07); tw.tween_property(t, "position", da, 0.16); _suona("osso", da, 0.0); _pop(da + Vector3(0, 0.5, 0), "CONTRO IL MURO", ROSSO); rig.scossa(0.4); await _aspetta(0.35); return
	t.cell = e.to; var a := Mappa.at(e.to); var v := create_tween(); v.tween_method(func(k: float) -> void: t.position = da.lerp(a, k) + Vector3(0, 0.22 * sin(k * PI), 0), 0.0, 1.0, 0.30).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); await v.finished
	if g != game: return
	effetti.polvere(a, 0.7); _suona("mat_sacco", a, 0.0); _pop(a + Vector3(0, 0.5, 0), "SCARAVENTATO", ROSSO); _fog(); await _aspetta(0.3)
	if g == game and t.hp > 0: t.rest(map.board)


func _bum(e: Dictionary) -> void:
	var p := pieces[e.unit]; var d := Mappa.at(e.to); p.hp = 0; p.visible = false; _visti.erase(e.unit); _guarda(d); orda.scoppio(d); effetti.onda(d + Vector3(0, 0.1, 0), OTTONE, 1.9, 0.5); rig.scossa(0.8); _suona("morti_scoppio", d, 3.0); _pop(d + Vector3(0, 0.5, 0), "SCOPPIA", OTTONE); await _aspetta(0.30)


func _striscia(e: Dictionary, seen: bool) -> void:
	var p := pieces[e.unit]; var z := pieces[e.nuovo] as PedinaMorto; _visti.erase(e.unit); z.position = Mappa.at(e.to); p.visible = false; z.visible = seen
	if not seen: return
	z.rialzati(p); smembra.copia(p, z); orda.schizzo(z.position + Vector3(0, 0.3, 0)); _suona("taglio", z.position, 0.0); _suona("ringhio", z.position, 0.0); _pop(z.position, "STRISCIA ANCORA", PedinaMorto.VIOLA); await _aspetta(0.7)


func _risorge(e: Dictionary) -> void:
	var g := game
	if _richiama: _richiama = false; await _aspetta(PedinaMorto.EVOCA)
	if g != game: return
	var p := pieces[e.da]; var z := pieces[e.nuovo] as PedinaMorto; _visti.erase(e.da); z.position = Mappa.at(e.to); orda.richiamo(pieces[e.unit].position + Vector3(0, 1.2, 0), z.position); await _aspetta(0.45)
	if g != game: return
	p.visible = false; z.visible = true; z.rialzati(p); smembra.copia(p, z); _suona("ringhio", z.position, 1.0); _pop(z.position, "RICHIAMATO", CAPO); await _aspetta(0.5)


func _voce_morso(e: Dictionary) -> String: return {pugno = "morti_pugno", mannaia = "morti_mannaia"}.get(e.get("modo", ""), "morti_cane_2" if _z().zombie(e.unit).tipo == Zombie.Tipo.CANE and _z().zombie(e.unit).era < 0 else "morso")
func _lamento_di(p: Pedina) -> String: return LAMENTI.get((p as PedinaMorto).razza, "lamento") if not (p as PedinaMorto).infetto else "lamento"


func _causa(e: Dictionary) -> String:
	match e.get("causa", ""):
		"acido": return "ACIDO -%d" % (e.damage + e.absorbed)
		"scoppio": return "SCOPPIO -%d" % (e.damage + e.absorbed)
	return super(e)


# --- chi si vede

func _presenta_razze() -> void:
	avviso.capo_in_vista = null
	if battle == null: return
	for p in pieces:
		if not p is PedinaMorto or not p.visible or p.hp <= 0: continue
		var z := _z().zombie(p.unit_id); avviso.visto(z)
		if z.boss() and (avviso.capo_in_vista == null or p.hp < avviso.capo_vita): avviso.capo_in_vista = z; avviso.capo_vita = p.hp


func _build_ui() -> void: super(); ui.add_child(avviso); ui.move_child(avviso, over.get_index() + 1); ui.move_child(cover, -1)


func _process(dt: float) -> void: super(dt); avviso.visible = not cover.visible and not decisivo.attivo and not apertura.attiva; if avviso.visible: _presenta_razze()


## Lo stemma sta a sinistra del nome, dove gli operatori hanno i pallini delle azioni.
func _targhetta(p: Pedina) -> void:
	var u := battle.get_unit(p.unit_id) as UnitaZombie; var capo := u.boss(); var s := _su(p.position + Vector3(0, (p as PedinaMorto).alto(), 0)); var c := IconeMorti.colore(u)
	if vestito != null: vestito.etichetta_morto(p, u, s); return
	var t := Lingua.t(u.nome() + _effetti(u, "  ")); var corpo := 17 if capo else 14; var f := ThemeDB.fallback_font; var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x; var passo := 13.0 if capo else 11.0; var lato := 40.0 if capo else 30.0
	var largo := maxf(l, u.max_hp * passo); var x := s.x - (lato + 4 + largo) / 2; IconeMorti.disegna(over, u, Vector2(x + lato / 2, s.y - 7), lato); x += lato + 4
	over.draw_string_outline(f, Vector2(x, s.y - 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, 6, Color(0.05, 0.0, 0.09, 0.9)); over.draw_string(f, Vector2(x, s.y - 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, c); IconeMorti.vita(over, Vector2(x + 1, s.y), passo, 6 if capo else 5, p.hp, u.max_hp, c)


## Anche dove lo si ricorda soltanto: il suo stemma.
func _soldato(p: Vector2, c: Color) -> void: IconeMorti.disegna(over, _z().zombie(_segnato), p, 34, c.a) if _segnato >= Battle.IN_SQUADRA else super(p, c)


func _refresh() -> void:
	super()
	if not _pronto() or in_uso >= 0 or sopprime or fase != Fase.NIENTE or passa: return
	var foe := _foe(hover)
	if foe != null and "%" in info.text and _z().tiro_noto(_scelto(), foe).get("scudato", false): info.text += "   LO SCUDO NE FERMA %d" % Bestiario.SCUDO
	elif foe == null and _mine(hover) < 0 and _bo().acido.has(hover): info.visible = true; info.text = "ACIDO: 1 danno a chi ci passa o ci resta"


func _numeri() -> Array:
	var n := super(); n.insert(2, ["BOSS ABBATTUTI", battle.units.slice(Battle.IN_SQUADRA).filter(func(u: UnitaZombie) -> bool: return u.boss() and not u.is_alive()).size()]); return n

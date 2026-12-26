extends "res://partita/partita_reazione.gd"
## IL GIOCO, con la C4 del Guastatore e l'ascia che spacca i mobili di legno. Regole: carte/battaglia_varchi.gd. Il muro che si taglia: effetti/varchi_vista.gd.
## M: attacca la C4 al muro, o stacca quella nemica. Y: fa saltare la propria, da dove si vuole. K: spacca il mobile accanto, se non c'e un nemico da colpire (o un clic sul mobile).

const PANNA := Color(1.0, 0.86, 0.52)
const ASSI := Color(0.93, 0.68, 0.40)
var varchi := VarchiVista.new()
var c4_btn := Button.new()
var salta_btn := Button.new()
var spacca_btn := Button.new()


func _bv() -> BattagliaVarchi: return battle as BattagliaVarchi
func _miei_comandi() -> bool: return _bv() != null and _my_turn() and selected >= 0 and _scelto() != null and _scelto().team == viewer
func _ready() -> void: add_child(varchi); super(); varchi.prepara(map)
func start(vs_cpu: bool) -> void: varchi.pulisci(); super(vs_cpu)
func _arma_tutti() -> void: super(); _dai_asce()
func _online_azioni() -> Array: return super() + ["c4", "salta", "spacca"]
func _online_hash() -> int: return super() if _bv() == null else [super(), _bv().c4_poste.size(), _bv().varchi.size()].hash()


## L'ascia scelta prima della partita, al posto del coltello: una per squadra. Nel DeathMatch online si combatte alla pari: niente ascia, solo quelle che si trovano.
func _dai_asce() -> void:
	if _bv() == null: return
	var chi := _asce(); var lame: Dictionary = battle.get("lame"); var dura: int = (Arsenale.ARMI if battle is BattagliaZombie else Arsenale.IN_PARTITA)[Arsenale.Arma.ASCIA].dura
	for u in battle.units: if u is UnitaCarte and not u is UnitaCane and Battle.posto(u.id) < Battle.IN_SQUADRA and Battle.lato(u.id) < 2 and chi[Battle.lato(u.id)] == Battle.posto(u.id) and (u.id < Battle.IN_SQUADRA or not battle is BattagliaZombie): lame[u.id] = {quale = Arsenale.Arma.ASCIA, dura = dura}


## Online le decide chi crea la stanza, come le armi.
func _asce() -> Array:
	if not _online(): return Libreria.asce(squadre)
	var v: Variant = _online_config().get("asce", []); return v.map(func(x: Variant) -> int: return int(x)) if _rete().modo != "deathmatch" and v is Array and v.size() == 2 else [-1, -1]


# --- comandi

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if ev.keycode == KEY_M and not _la_c4().is_empty(): _esegui_varchi(_la_c4()); return
		if ev.keycode == KEY_Y and _da_far_saltare() >= 0: _esegui_varchi(_scoppio()); return
		if ev.keycode == KEY_K and not taglio.visible and _da_spaccare() != BattagliaTattica.NESSUNA: _esegui_varchi(_colpo_d_ascia()); return
	super(ev)


func _esegui_varchi(a: Dictionary) -> void:
	if busy or a.is_empty(): return
	_annulla(); in_uso = -1; sopprime = false; _scelta_aperta = false; _ag().ui_click(); await _act(a)


## Fra piu caselle: quella sotto il mouse, se no quella davanti, se no la prima.
func _preferita(celle: Array[Vector2i]) -> Vector2i:
	if celle.is_empty() or hover in celle: return BattagliaTattica.NESSUNA if celle.is_empty() else hover
	var davanti := _scelto().cell + _scelto().verso; return davanti if davanti in celle else celle[0]


## Il tasto M: staccare quella nemica viene prima.
func _la_c4() -> Dictionary:
	if not _miei_comandi(): return {}
	var u := _scelto(); var nemiche: Array[Vector2i] = []; nemiche.assign(_bv().disinnescabili(u).filter(func(c: Vector2i) -> bool: return not _bv().carica_da_togliere(u, c).is_empty()))
	if not nemiche.is_empty(): return {type = "disarm", unit = u.id, to = _preferita(nemiche)}
	var m := _bv().minabili(u); return {} if m.is_empty() else {type = "c4", unit = u.id, to = _preferita(m)}


## Quale delle sue: quella col mouse sopra, se no la prima messa. -1: nessuna.
func _da_far_saltare() -> int:
	if not _miei_comandi() or not _bv().puo_far_saltare(_scelto()): return -1
	var mie := _bv().mie_cariche(_scelto())
	for i in mie.size(): if hover in [mie[i].a, mie[i].b]: return i
	return 0


func _scoppio() -> Dictionary: return {type = "salta", unit = selected, quale = _da_far_saltare()}
func _da_spaccare() -> Vector2i: return _preferita(_bv().spaccabili(_scelto())) if _miei_comandi() else BattagliaTattica.NESSUNA
func _colpo_d_ascia() -> Dictionary: return {type = "spacca", unit = selected, to = _da_spaccare()}


func _azione(c: Vector2i) -> Dictionary:
	var a := super(c)
	if not a.is_empty() or not _miei_comandi() or _foe(c) != null: return a
	return {type = "spacca", unit = selected, to = c} if c in _bv().spaccabili(_scelto()) else a


func _altri_segni(u: UnitaCarte, segni_mappa: Dictionary) -> void:
	super(u, segni_mappa)
	if _bv() != null: for c in _bv().spaccabili(u): if not segni_mappa.has(c): segni_mappa[c] = 2


func _gesto(a: Dictionary) -> void:
	if a.type == "spacca": return   # si muove insieme all'evento
	super(a)
	if a.type == "c4": pieces[a.unit].face(a.to - pieces[a.unit].cell); pieces[a.unit].fruga()


# --- cosa si vede

func _altre_cose(v: Dictionary) -> void:
	super(v)
	if _bv() == null: return
	for x in _bv().c4_poste: if x.squadra == viewer or x.nota: v[["c4", x.a, x.b, x.squadra == viewer]] = [varchi.carica, [x.a, x.b, x.squadra == viewer]]


## I muri come stanno per le regole: chi rientra online o si siede dopo li trova gia aperti.
func _terreno() -> void:
	super()
	if _bv() != null: for k in _bv().varchi: if not varchi.aperti.has(k): var l := TavolaCarte.lati(k); _apre(l[0], l[1])


func _apre(a: Vector2i, b: Vector2i) -> void:
	if not varchi.apri(map.board._edge(a, b), a, b): return
	var v := VarchiVista.volume(a, b); sangue.apri_muro(v)
	if effetti.danni != null: effetti.danni.apri_muro(v)


func _nuovo(e: Dictionary, seen: bool) -> void:
	match e.type:
		"c4":
			if seen: rig.look(Mappa.at(e.from)); _ag().suona("equipaggiamento", Mappa.at(e.from), rig.goal); await _aspetta(0.35); _ag().suona("radio_click", Mappa.at(e.from), rig.goal); _pop(_sul_muro(e.from, e.to), "C4 PIAZZATA", PANNA if Battle.lato(e.unit) == viewer else ROSSO); await _aspetta(0.45)
		"varco": await _boato(e)
		"ascia": await _spaccato(e, seen)
		"disarm":
			await super(e, seen)
			if seen and e.get("c4", false): _avvisa("C4 staccata dal muro")
		_: await super(e, seen)


func _sul_muro(a: Vector2i, b: Vector2i) -> Vector3: return (Mappa.at(a) + Mappa.at(b)) / 2


func _boato(e: Dictionary) -> void:
	var g := game; var d := _sul_muro(e.from, e.to); var p := pieces[e.unit]; rig.look(d); _autore = e.unit
	if Battle.lato(e.unit) == viewer: if p.visible: p.fruga()
	for i in 3: _ag().suona("radio_click", d, rig.goal); await _aspetta(0.14)
	if g != game: return
	_ag().armi.granata(d, rig.goal); suoni.suona("mat_crepa", d, 2.0); _centro_scoppio = d; effetti.esplosione(d); _apre(e.from, e.to); _calcinacci(d, e.to - e.from); _scoppiato(); rig.scossa(1.3); _fog(); _pop(d, "VARCO", PANNA)
	await _aspetta(0.7)


## Mattoni veri che volano da tutte e due le parti.
func _calcinacci(d: Vector3, verso: Vector2i) -> void:
	if effetti.danni == null: return
	var z := Vector3(verso.x, 0, verso.y); var x := Vector3.UP.cross(z)
	for i in 34:
		var g := Vector3(randf_range(0.06, 0.15), randf_range(0.05, 0.09), randf_range(0.06, 0.12)); var s := signf(randf() - 0.5)
		effetti.danni.rottami.lancia("sasso", g, VarchiVista.MATTONI.pick_random(), Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), d + x * randf_range(-0.35, 0.35) + Vector3(0, randf_range(0.15, 0.85), 0) + z * s * 0.12), z * s * randf_range(0.8, 3.6) + x * randf_range(-1.0, 1.0) + Vector3(0, randf_range(0.6, 3.0), 0), Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)))


## Un colpo solo, e il mobile va in pezzi.
func _spaccato(e: Dictionary, seen: bool) -> void:
	var g := game; var p := pieces[e.unit]; var d := Mappa.at(e.to)
	if seen and p.visible:
		p.face(Vector2i(e.to) - p.cell); rig.look((p.position + d) / 2)
		if p is PedinaSuperstite: p.colpisci(Arsenale.Arma.ASCIA); await _aspetta(GestiZombie.COLPO)
		else: p.fruga(); await _aspetta(0.3)
		if g != game: return
	_ag().suona("ferro_ascia", d, rig.goal, 1.0); suoni.suona("mat_crepa", d); suoni.suona("mat_asse_1", d); _ag().suona_ritardato("mat_asse_3", 0.3, d, rig.goal); _scoppiato(); await _aspetta(0.45)
	if g == game and p.visible: p.rest(map.board)


# --- interfaccia

func _build_ui() -> void:
	super()
	var r := _posto_tasto(5); r.position.y -= 186; _bottone(c4_btn, r, func() -> void: _esegui_varchi(_la_c4()), _disegna_c4, _spiega_c4)
	r = _posto_tasto(4); r.position.y -= 186; _bottone(salta_btn, r, func() -> void: if _da_far_saltare() >= 0: _esegui_varchi(_scoppio()), _disegna_salta, _spiega_salta)
	r = _posto_tasto(3); r.position.y -= 186; _bottone(spacca_btn, r, func() -> void: if _da_spaccare() != BattagliaTattica.NESSUNA: _esegui_varchi(_colpo_d_ascia()), _disegna_spacca, _spiega_spacca)
	for b: Button in [c4_btn, salta_btn, spacca_btn]: b.visible = false
	ui.move_child(cover, -1)


func _nome_c4() -> String: return "STACCA LA C4" if _la_c4().get("type", "") == "disarm" else "C4 x%d" % (_bv().cariche_di(_scelto()) if _bv() != null and _scelto() != null else 0)
func _disegna_c4() -> void: _targa(c4_btn, _nome_c4(), "M", PANNA, false)
func _disegna_salta() -> void: _targa(salta_btn, "FAI SALTARE", "Y", ROSSO, false)
func _disegna_spacca() -> void: _targa(spacca_btn, "SPACCA", "K", ASSI, false)


func _spiega_c4() -> void:
	var a := _la_c4()
	if a.is_empty(): return
	_ag().ui_hover(); info.visible = true
	if a.type == "disarm": info.text = "STACCA LA C4 NEMICA: " + ("gratis per il Genio" if _scelto().role == Unit.Role.ENGINEER else "1 azione"); return
	info.text = "C4 AL MURO: 1 azione, in silenzio. Poi la fai saltare quando vuoi, da dove vuoi, e lì si passa"


func _spiega_salta() -> void:
	if _da_far_saltare() < 0: return
	_ag().ui_hover(); info.visible = true; var x := _bv().mie_cariche(_scelto())[_da_far_saltare()]; var presi := _bv().presi_da(x); var miei := presi.filter(func(u: Unit) -> bool: return u.team == viewer).size()
	info.text = "FAI SALTARE LA C4: 1 azione. Apre il muro, %d danni a chi ci sta attaccato. La sentono tutti" % Cariche.DANNO + (". ATTENTO: C'È UNO DEI TUOI" if miei == 1 else (". ATTENTO: CI SONO %d DEI TUOI" % miei if miei > 1 else ""))


func _dice_legno() -> String: return "SPACCA IL MOBILE CON L'ASCIA: 1 azione, fa rumore. Poi si passa, e il riparo non c'è più"
func _spiega_spacca() -> void: if _da_spaccare() != BattagliaTattica.NESSUNA: _ag().ui_hover(); info.visible = true; info.text = _dice_legno()


func _refresh() -> void:
	super()
	var libero := _miei_comandi() and not cover.visible and not busy
	c4_btn.visible = libero and not _la_c4().is_empty(); salta_btn.visible = libero and _da_far_saltare() >= 0; spacca_btn.visible = libero and not taglio.visible and _da_spaccare() != BattagliaTattica.NESSUNA
	for b: Button in [c4_btn, salta_btn, spacca_btn]: b.queue_redraw()
	if libero and in_uso < 0 and not sopprime and _azione(hover).get("type", "") == "spacca": info.visible = true; info.text = _dice_legno()


## Sul muro scelto si legge cosa fa il tasto.
func _draw_over() -> void:
	super()
	if not _miei_comandi() or cover.visible or decisivo.attivo or apertura.attiva or busy: return
	var a := _la_c4()
	if not a.is_empty():
		var x := _bv().carica_da_togliere(_scelto(), a.to) if a.type == "disarm" else {}
		_dice_muro(_sul_muro(_scelto().cell, a.to) if x.is_empty() else _sul_muro(x.a, x.b), "STACCA  •  M" if a.type == "disarm" else "C4  •  M", PANNA)
	var mie := _bv().mie_cariche(_scelto()); var scelta := _da_far_saltare()
	for i in mie.size(): _dice_muro(_sul_muro(mie[i].a, mie[i].b), "FAI SALTARE  •  Y" if i == scelta else "C4", ROSSO if i == scelta else PANNA)


func _dice_muro(d: Vector3, t: String, c: Color) -> void:
	var qui := d + Vector3(0, 1.1, 0); if not rig.cam.is_position_behind(qui): _scritta(t, rig.cam.unproject_position(qui), c, 13)

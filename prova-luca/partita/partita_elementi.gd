extends "res://partita/partita_carriera.gd"
## IL GIOCO, con fuoco vivo, benzina, acqua e corrente. Regole: carte/battaglia_elementi.gd. Da vedere: effetti/liquidi.gd.
## Sta sotto a partita_fisica.gd. Un barile si puo far saltare o bucare: cliccandolo si sceglie.

const BRACE := Color(1.0, 0.5, 0.16)
const PETROLIO := Color(0.95, 0.74, 0.30)
const BLU := Color(0.40, 0.70, 1.0)
const SCARICA := Color(0.62, 0.92, 1.0)
const SCRITTE := {vampata = "VAMPATA", scossa = "SCOSSA: -1 AZIONE"}
var liquidi := Liquidi.new()
var scelte: Array[Button] = []            # la finestrella accanto al mouse
var segnate: Array[Array] = []            # anteprima: [casella, colore, scritta]
var _voci: Array[Dictionary] = []         # {nome, dice, colore, azione}
var _mat_rogo: Material
var _da: Array = []                       # da dove sta uscendo il liquido nuovo


func _e() -> BattagliaFisica: return battle as BattagliaFisica


func start(vs_cpu: bool) -> void:
	_chiudi_scelta(); liquidi.pulisci(); super(vs_cpu)


func _atmosfera() -> void: super(); add_child(liquidi); liquidi.prepara(map)


# --- comandi

## Oltre a quello che c'era: sparare a una scia di benzina, se li non si puo andare.
func _azione(c: Vector2i) -> Dictionary:
	var a := super(c)
	if not a.is_empty() or _e() == null or not _my_turn() or selected < 0 or reach.has(c) or _foe(c) != null or _mine(c) >= 0: return a
	return _accendi(c) if not _e().tiro_scia(_scelto(), c).is_empty() else {}


func _accendi(c: Vector2i) -> Dictionary: return {type = "barrel", unit = selected, to = c, come = "scia"}


func _click(c: Vector2i) -> void:
	if _aperta(): _chiudi_scelta(); _refresh(); return
	if in_uso < 0 and not sopprime and _e() != null and _my_turn() and selected >= 0 and _apri_scelta(c): return
	await super(c)


## Che cosa si puo fare li, quando si puo fare piu di una cosa.
func _apri_scelta(c: Vector2i) -> bool:
	var a := _azione(c); var u := _scelto(); _voci.clear()
	if a.get("type", "") == "barrel" and not a.has("come"):
		if _e().bucabile(u, c).is_empty(): return false
		_voci = [{nome = "FAI SALTARE", dice = "Esplode subito: %d danni in 3x3, amici compresi" % Carte.BARILE_DANNO, colore = ROSSO, azione = a},
			{nome = "BUCALO", dice = "Cola una scia di %d caselle. Uno sparo, una molotov o una fiamma la accende tutta e fa saltare il barile" % _e().bucabile(u, c).size(), colore = PETROLIO, azione = a.merged({come = "buca"})}]
	elif a.is_empty() and not _e().tiro_scia(u, c).is_empty():
		var foe := _foe(c)
		if foe != null and not battle.preview_shot(u, foe).is_empty(): _voci.append({nome = "SPARAGLI", dice = "Il tiro normale", colore = ROSSO, azione = {type = "shoot", unit = u.id, target = foe.id}})
		elif foe == null and reach.has(c): _voci.append({nome = "VAI QUI", dice = "Cammina sulla benzina", colore = AZZURRO, azione = {type = "move", unit = u.id, to = c}})
		else: return false
		_voci.append({nome = "DAI FUOCO", dice = "Accende tutta la scia: %d danno a chi ci sta sopra, poi salta il barile" % Carte.MOLOTOV_DANNO, colore = BRACE, azione = _accendi(c)})
	if _voci.is_empty(): return false
	_ag().ui_click(); hover = c; _refresh()
	var p := rig.cam.unproject_position(Mappa.at(c) + Vector3(0, 0.6, 0)); var s := get_viewport().get_visible_rect().size
	for i in scelte.size(): var b := scelte[i]; b.visible = true; b.position = Vector2(clampf(p.x - 134 + i * 138, 8, s.x - 142 - (1 - i) * 138), clampf(p.y - 96, 60, s.y - 170)); b.queue_redraw()
	info.visible = true; info.text = "SCEGLI COSA FARE. Esc annulla"; return true


func _aperta() -> bool: return not scelte.is_empty() and scelte[0].visible
func _chiudi_scelta() -> void: for b in scelte: b.visible = false


func _scegli(i: int) -> void:
	if not _aperta() or i >= _voci.size() or not _my_turn(): return
	var a: Dictionary = _voci[i].azione; _chiudi_scelta(); _ag().ui_click(); await _act(a)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and _aperta() and not cover.visible:
		if ev.keycode == KEY_ESCAPE: _chiudi_scelta(); _refresh(); return
		_chiudi_scelta()
	if ev is InputEventMouseMotion and _aperta(): return   # resta puntato su quello che si sta scegliendo
	super(ev)


func _act(a: Dictionary) -> void: _chiudi_scelta(); await super(a)
func end_turn() -> void: _chiudi_scelta(); await super()


func _build_ui() -> void:
	super()
	for i in 2:
		var b := Button.new(); scelte.append(b); _bottone(b, Rect2(0, 0, 130, 54), _scegli.bind(i), _disegna_scelta.bind(i), _spiega_scelta.bind(i)); b.set_anchors_preset(Control.PRESET_TOP_LEFT); b.size = Vector2(130, 54); b.visible = false
	ui.move_child(cover, -1)


func _disegna_scelta(i: int) -> void: if i < _voci.size(): _targa(scelte[i], _voci[i].nome, "", _voci[i].colore, false)
func _spiega_scelta(i: int) -> void: if i < _voci.size(): _ag().ui_hover(); info.visible = true; info.text = _voci[i].nome + ": " + _voci[i].dice


# --- cosa si vede

func _altre_cose(v: Dictionary) -> void:
	super(v); var b := _e()
	if b == null: return
	for i in b.incendi: for c: Vector2i in i.o.celle: v[["rogo", c]] = [_rogo, [c, i.o.nome]]
	var benzina := []; for k in b.bucati: benzina.append_array(b.bucati[k])
	liquidi.mostra(b._tav().acqua.keys(), benzina, b._tav().corrente.keys(), _da); effetti.mostra_fumo(b._tav().fumo.keys())


func _terreno() -> void:
	super()
	if _e() != null and suoni != null: for i in _e().incendi: suoni.fiamme.append_array(i.o.celle)


## Le stesse fiamme della molotov, ma sull'oggetto: partono da mezza altezza e lo avvolgono.
func _rogo(c: Vector2i, nome: String) -> Node3D:
	var alto := 1.3 if Crolli.LUNGHE.has(nome) else 0.85; var n := terreno.fuoco(c); n.position.y += 0.05
	var p := n.get_child(0) as CPUParticles3D; p.amount = 20; p.emission_box_extents = Vector3(0.46, alto * 0.5, 0.46); p.position.y = alto * 0.55; p.scale_amount_max = 1.25; p.material_override = _fiamme(p.material_override)
	if not n.get_children().any(func(x: Node) -> bool: return x is OmniLight3D): var l := OmniLight3D.new(); l.light_color = Color(1, 0.45, 0.12); l.light_energy = 2.4; l.omni_range = 3.6; l.position.y = alto + 0.5; n.add_child(l)
	return n


## Davanti al fumo, senno non si vedono.
func _fiamme(m: Material) -> Material:
	if _mat_rogo == null: _mat_rogo = m.duplicate(); _mat_rogo.render_priority = 2
	return _mat_rogo


func _nuovo(e: Dictionary, seen: bool) -> void:
	match e.type:
		"prende":
			var d := _centro(e); rig.look(d); suoni.suona("mat_vampata", d, -4.0); _fog(); _pop(d + Vector3(0, 0.5, 0), "PRENDE FUOCO", BRACE); await _aspetta(0.6)
		"spento":
			var d := _centro(e); suoni.suona("el_sfrigola", d); effetti.polvere(d, 1.5); _pop(d + Vector3(0, 0.5, 0), "SPENTO", BLU); await _aspetta(0.4)
		"scia":
			var d := Mappa.at(e.to); _da = [e.to]; rig.look(Mappa.at(e.celle[e.celle.size() / 2])); suoni.suona("el_benzina", d); _terreno(); _da = []; _pop(d + Vector3(0, 0.6, 0), "PERDE BENZINA", PETROLIO); await _aspetta(1.1)
		"vampa": await _vampata(e)
		"allaga":
			var d := Mappa.at(e.to); _da = [e.to]; rig.look(d); suoni.suona("el_acqua", d); effetti.polvere(d, 0.7); _terreno(); _da = []; _pop(d + Vector3(0, 0.6, 0), "SI ALLAGA", BLU); await _aspetta(0.9)
		"scossa":
			var d := _centro(e); rig.look(d); suoni.suona("el_scossa", d, 2.0); suoni.suona("mat_scintilla", d); _terreno(); rig.scossa(0.3); _pop(d + Vector3(0, 0.6, 0), "CORRENTE!", SCARICA)
			for c: Vector2i in e.celle: effetti._luce(Mappa.at(c) + Vector3(0, 0.3, 0), SCARICA, 2.5, 2.0, 0.35)
			await _aspetta(0.6)
		_: await super(e, seen)


## Corre lungo la scia, dalla punta al barile.
func _vampata(e: Dictionary) -> void:
	rig.look(_centro(e)); suoni.suona("mat_vampata", Mappa.at(e.celle[-1]), 2.0); var g := game
	for i in range(e.celle.size() - 1, -1, -1):
		var d := Mappa.at(e.celle[i]); effetti._luce(d + Vector3(0, 0.6, 0), BRACE, 5.0, 3.5, 0.5); effetti.polvere(d, 0.5); terreno.add_child(_lampata(e.celle[i])); await _aspetta(0.09)
		if g != game: return
	_pop(_centro(e) + Vector3(0, 0.5, 0), "VAMPATA", BRACE); _terreno(); await _aspetta(0.25)


## Una fiammata che dura il tempo della corsa: poi ci pensa _terreno.
func _lampata(c: Vector2i) -> Node3D:
	var n := terreno.fuoco(c); n.ready.connect(func() -> void: n.get_tree().create_timer(0.6).timeout.connect(n.queue_free)); return n


func _causa(e: Dictionary) -> String: return "%s -%d" % [SCRITTE[e.causa], e.damage + e.absorbed] if SCRITTE.has(e.get("causa", "")) else super(e)


# --- anteprime

func _refresh() -> void:
	super(); segnate.clear(); var b := _e(); var u := _scelto() if b != null else null
	if b == null or cover.visible: return
	if u != null and u.team == viewer and _my_turn() and not sopprime:
		if in_uso >= 0:
			if in_uso < u.mano.size() and u.mano[in_uso] == Carte.Id.GRANATA and hover in _bersagli(): _segna_scoppio(b, hover, b.area_granata(hover))
			elif in_uso < u.mano.size() and u.mano[in_uso] == Carte.Id.MOLOTOV and hover in _bersagli(): _segna_vampa(b, b.caselle_fuoco(hover))
			return
		var a := _azione(hover)
		if a.get("type", "") == "barrel":
			if a.get("come", "") == "scia":
				var k := b.scia_di(hover); info.text = "DAI FUOCO ALLA BENZINA: %d%%" % b.tiro_scia(u, hover).chance; _segna_vampa(b, [hover] as Array[Vector2i])
				if map.board.barili.has(k): _segna_scoppio(b, k, b.area_granata(k))
				return
			_segna_scoppio(b, hover, b.area_granata(hover))
			var scia := b.bucabile(u, hover)
			if not scia.is_empty(): info.text += "   Oppure BUCALO"; for c in scia: segnate.append([c, PETROLIO, ""])
			return
	if hover.x >= 0 and _foe(hover) == null: _racconta(b, hover)


## Che cosa c'e in quella casella.
func _racconta(b: BattagliaFisica, c: Vector2i) -> void:
	var tav := b._tav(); var t := ""
	for i in b.incendi: if c in i.o.celle: t = "BRUCIA: cenere tra %d round. %d danno a chi comincia il turno accanto" % [ceili(i.turni / 2.0), Incendio.DANNO]
	if tav.corrente.has(c): t = "ACQUA SOTTO TENSIONE: %d danno e un'azione in meno, ancora %d round" % [Corrente.DANNO, ceili(tav.corrente[c] / 2.0)]
	elif tav.acqua.has(c): t = "Acqua: spegne il fuoco. Se vicino si rompe qualcosa di elettrico, dà la scossa"
	elif b.scia_di(c) != BattagliaTattica.NESSUNA: t = "Benzina: uno sparo o una fiamma la accende tutta"
	if t != "": info.visible = true; info.text = t


## Dove arriverebbero acqua e corrente, e la benzina che prenderebbe fuoco.
func _segna_scoppio(b: BattagliaFisica, _centro_z: Vector2i, zona: Array[Vector2i]) -> void:
	var p := b.prevista(zona)
	for c: Vector2i in p.acqua: if c not in p.scossa: segnate.append([c, BLU, ""])
	for c: Vector2i in p.scossa: segnate.append([c, SCARICA, "-%d" % Corrente.DANNO])
	_segna_vampa(b, zona)
	var chi := b.posizioni(viewer); var miei := 0; var loro := 0
	for c: Vector2i in p.scossa:
		if not chi.has(c): continue
		if Battle.lato(chi[c]) == viewer: miei += 1
		else: loro += 1
	if miei + loro > 0: info.text += "   SCOSSA A %d%s" % [miei + loro, " (%d DEI TUOI)" % miei if miei > 0 else ""]
	elif not p.acqua.is_empty(): info.text += "   ALLAGA"


func _segna_vampa(b: BattagliaFisica, zona: Array[Vector2i]) -> void:
	for k in b.bucati: if b.bucati[k].any(func(c: Vector2i) -> bool: return c in zona or Board.DIRS.any(func(d: Vector2i) -> bool: return c + d in zona and Incendio.tocca(b.board, c + d, c))): for c: Vector2i in b.bucati[k]: segnate.append([c, BRACE, "-%d" % Carte.MOLOTOV_DANNO])


func _draw_over() -> void:
	super()
	if battle == null or cover.visible or decisivo.attivo or not _my_turn(): return
	for s in segnate:
		var m := Mappa.at(s[0]) + Vector3(0, 0.07, 0); var a := PackedVector2Array(); var c: Color = s[1]
		for v in [Vector3(-0.45, 0, -0.45), Vector3(0.45, 0, -0.45), Vector3(0.45, 0, 0.45), Vector3(-0.45, 0, 0.45)]:
			if rig.cam.is_position_behind(m + v): return
			a.append(rig.cam.unproject_position(m + v))
		over.draw_colored_polygon(a, Color(c, 0.22)); a.append(a[0]); over.draw_polyline(a, Color(0, 0, 0, 0.45), 4, true); over.draw_polyline(a, c, 2, true)
		if s[2] != "": _scritta(s[2], rig.cam.unproject_position(m), c, 17)

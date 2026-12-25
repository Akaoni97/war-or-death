extends "res://partita/partita_elementi.gd"
## IL GIOCO, con la fisica che conta: colpi mancati che proseguono, soldati spinti dagli scoppi, cose alte che cadono addosso. Regole: carte/battaglia_fisica.gd.
## Prima di sparare o lanciare si vede cosa puo succedere, contando solo i nemici che si vedono.

const PETTO := 0.95            # a che altezza vola il colpo
const ARANCIO := Color(1, 0.55, 0.2)
const VOLO := 0.3              # quanto dura una spinta
const DOVE_SBATTE := {muro = "CONTRO IL MURO", riparo = "ADDOSSO AL RIPARO", soldato = "UNO ADDOSSO ALL'ALTRO", cade = "CADUTA"}
const MATERIA := {solido = "muro", muro = "muro", riparo = "legno", quadro = "metallo", barile = "metallo"}   # che scintille fa in fondo
var oltre := {}                # anteprima del tiro: {punti, passi, presi, y}. presi: [soldato, quanto rischia], in ordine
var spinte: Array[Dictionary] = []   # anteprima dello scoppio: {id, da, esito}
var cadute: Array[Dictionary] = []   # anteprima dei crolli: {celle, verso, urta, o}
var _vagante := Vector3.ZERO   # da dove arrivava l'ultimo colpo andato oltre


# --- eventi

func _nuovo(e: Dictionary, seen: bool) -> void:
	match e.type:
		"prosegue": await _va_oltre(e)
		"push": await _spinto(e, seen)
		_: await super(e, seen)


## Chi non vede il soldato preso vede il colpo tirare dritto: una linea che si ferma a mezz'aria lo svelerebbe.
func _va_oltre(e: Dictionary) -> void:
	var visto: bool = e.chi >= 0 and pieces[e.chi].visible; var fine: String = e.fine if visto or e.chi < 0 else e.tutta.fine
	var via := TraiettoriaVista.mondo(e.punti if visto or e.chi < 0 else e.tutta.punti, Mappa.at(e.da).y + PETTO)
	var g := game; var scia := TraiettoriaVista.new(); add_child(scia); scia.rimbalza.connect(_scintille.bind("metallo"))
	await scia.vola(via)
	if g != game: return
	_vagante = (via[-1] - via[-2]).normalized() if via.size() > 1 else Vector3.ZERO
	if visto: rig.look(pieces[e.chi].position); _pop(pieces[e.chi].position + Vector3(0, 0.4, 0), "COLPO VAGANTE", GIALLO)
	elif MATERIA.has(fine): _scintille(via[-1], -_vagante, MATERIA[fine])
	await _aspetta(0.15)


func _scintille(dove: Vector3, normale: Vector3, cosa: String) -> void:
	effetti._scheggia({pos = dove, normale = normale, cosa = cosa}); suoni.suona(SuoniMateriali.COLPI[cosa], dove)


## Le cose alte non spariscono: si piegano da una parte e restano a terra.
func _crolla(e: Dictionary) -> void:
	if not e.has("cade") or effetti.danni == null: super(e); return
	_crolli.erase(e); effetti.danni.cade(e.celle, e.cade, e.verso, e.a_piedi, Mappa.at(e.da)); effetti.polvere(_centro(e), 0.8); rig.scossa(0.2)
	var g := game; await _aspetta(Danni.CADUTA)
	if g != game: return
	rig.scossa(0.6); for c in e.cade: effetti.polvere(Mappa.at(c), 1.6)


## Chi stava sotto a un crollo finisce li accanto, in fretta e senza volare.
func _scansa(e: Dictionary, seen: bool) -> void:
	var p := pieces[e.unit]; var giu := p.hp <= 0 or p.posa == "morto"; p.cell = e.to
	if seen and p.visible and not giu: var tw := create_tween(); tw.tween_property(p, "position", Mappa.at(e.to), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); await tw.finished
	p.position = Mappa.at(e.to); if not giu: p.rest(map.board)
	if Battle.lato(p.unit_id) == viewer: _fog()


func _spinto(e: Dictionary, seen: bool) -> void:
	if e.esito == "crollo": await _scansa(e, seen); return
	var p := pieces[e.unit]
	if not seen or not p.visible: p.step(e.to, false); return
	var va: bool = e.esito in ["libero", "cade"]; var da := p.position; var verso := (p.position - _centro_scoppio) * Vector3(1, 0, 1) if _centro_scoppio.is_finite() else Vector3.ZERO
	var fine := Mappa.at(e.to) if va else da + verso.sign() * 0.32
	if e.esito == "fermo": return
	p.cell = e.to; var tw := create_tween(); var alto := 0.45 if va else 0.12
	tw.tween_method(func(t: float) -> void: p.position = da.lerp(fine, t) + Vector3(0, sin(t * PI) * alto, 0), 0.0, 1.0, VOLO if va else VOLO / 2).set_ease(Tween.EASE_OUT if e.esito != "cade" else Tween.EASE_IN)
	await tw.finished
	suoni.suona("mat_sacco", fine, -2.0); effetti.polvere(fine, 1.1 if e.esito == "cade" else 0.6)
	if DOVE_SBATTE.has(e.esito): _pop(fine + Vector3(0, 0.4, 0), DOVE_SBATTE[e.esito], GIALLO); rig.scossa(0.25)
	if not va: tw = create_tween(); tw.tween_property(p, "position", da, 0.12); await tw.finished
	p.position = Mappa.at(e.to); p.rest(map.board)
	if Battle.lato(p.unit_id) == viewer: _fog()


## Un colpo vagante non arriva dall'ultimo scoppio: viaggia come la sua scia.
func _sentito(e: Dictionary) -> void:
	if e.has("vagante"): _colpito_da(e.unit, "leggera", _vagante, e.damage)
	elif e.get("urto", "") == "crollo": _pop(pieces[e.unit].position + Vector3(0, 0.4, 0), "SCHIACCIATO", GIALLO); _colpito_da(e.unit, "sfinito", Vector3.ZERO, e.damage)
	else: super(e)


func _sanguina(e: Dictionary) -> void:
	if not e.has("vagante"): super(e); return
	sangue.colpo(pieces[e.unit].position + Vector3(0, 0.85, 0), _vagante, "leggera", 1.0, e.damage / 3.0, true, _chi_vede(e.unit)); sangue.ferite[e.unit] = 1.0


# --- anteprime

func _refresh() -> void:
	super(); oltre = {}; spinte.clear(); cadute.clear()
	var b := battle as BattagliaFisica; var u := _scelto() if b != null else null
	if u == null or u.team != viewer or not _my_turn() or sopprime or fase != Fase.NIENTE: return
	if in_uso >= 0:
		if in_uso < u.mano.size() and u.mano[in_uso] == Carte.Id.GRANATA and hover in _bersagli(): _conta_scoppio(b, hover, Carte.GRANATA_DANNO)
		return
	var a := _azione(hover)
	if a.get("type", "") == "barrel":
		var k := b.scia_di(hover) if a.has("come") else hover   # la benzina accesa finisce al suo barile
		if b.board.barili.has(k): _conta_scoppio(b, k, Carte.BARILE_DANNO)
		return
	var foe := _foe(hover) as UnitaCarte
	if foe != null and not b.board.is_covered(foe.cell, u.cell):   # cartone e stoffa prendono i colpi ma non riparano
		for x in ["SARÀ DISTRUTTO", "REGGE"]: info.text = info.text.replace("IL RIPARO " + x, "LÌ DIETRO NON È RIPARATO")
	if foe != null and _azione(hover).is_empty() and not b.tiro_noto(u, foe).is_empty():
		for o in b.board.ripari(foe.cell, u.cell): if o.colpi >= Carte.RIPARO_REGGE - 1: cadute.append_array(Crolli.catena(b.board, o, u.cell))
		_scrivi_crollo(b)
	if foe == null or not _azione(hover).is_empty() or Traiettoria.OLTRE < 1 or b.tiro_noto(u, foe).is_empty() or b.board.is_covered(foe.cell, u.cell): return
	oltre = Traiettoria.segui(b.board, u.cell, foe.cell); oltre.y = Mappa.at(foe.cell).y + PETTO; oltre.presi = []; var chi := b.posizioni(viewer)
	var resta := 100.0; var gia := []   # chi sta piu avanti lo prende solo se passano tutti quelli prima
	for p: Dictionary in oltre.passi:
		if p.tipo != "passa" or not chi.has(p.cella) or chi[p.cella] in gia: continue
		gia.append(chi[p.cella]); oltre.presi.append([chi[p.cella], roundi(resta * Traiettoria.PERCENTO / 100.0)]); resta *= 1.0 - Traiettoria.PERCENTO / 100.0
	var se := _se_manca(b)
	if se != "": info.text += "   SE MANCA: " + se


func _riparo(o: Dictionary) -> String:
	if Materiali.morbido(o.nome): return "%s: nasconde ma non ripara" % RIPARI[o.nome]
	return ("A terra. " if o.has("mucchio") else "") + super(o) + (". Poi CADE: %d danni a chi c'è sotto" % Crolli.DANNO if Crolli.alto(o) else "")


## Che cosa viene giu, e addosso a chi. Solo chi si vede.
func _scrivi_crollo(b: BattagliaFisica) -> void:
	if cadute.all(func(c: Dictionary) -> bool: return c.celle.is_empty()): return
	var chi := b.posizioni(viewer); var nomi: Array[String] = []
	for c in cadute: for q: Vector2i in c.celle: if chi.has(q): var x := b.units[chi[q]]; var n: String = NAMES[x.role].to_upper() + (" (DEI TUOI)" if x.team == viewer else ""); if n not in nomi: nomi.append(n)
	info.text += "   CROLLA" + (" ADDOSSO A: " + ", ".join(nomi) if not nomi.is_empty() else "")


func _conta_scoppio(b: BattagliaFisica, centro: Vector2i, danno: int) -> void:
	_conta_spinte(b, centro, danno)
	for o in CpuFisica._alti(b.board, b.area_granata(centro)): cadute.append_array(Crolli.catena(b.board, o, centro))
	_scrivi_crollo(b)


func _se_manca(b: BattagliaFisica) -> String:
	var parti: Array[String] = []
	for x: Array in oltre.presi: parti.append("%d%% %s%s" % [x[1], NAMES[b.units[x[0]].role].to_upper(), "" if b.units[x[0]].team != viewer else (" (SEI TU)" if x[0] == selected else " (DEI TUOI)")])
	for p: Dictionary in oltre.passi:
		match p.tipo:
			"rimbalzo": parti.append("RIMBALZA")
			"barile": parti.append("SALTA IL BARILE")
			"riparo": parti.append("COLPISCE IL RIPARO DIETRO")
			"muro": if range(b.board.quadri.size()).any(func(i: int) -> bool: return b.board.quadri[i].cella == p.cella and b.board.quadri[i].su == p.verso and not b._tav().spenti.has(i)): parti.append("SALTANO LE LUCI")
	return ", ".join(parti)


func _conta_spinte(b: BattagliaFisica, centro: Vector2i, danno: int) -> void:
	var chi := b.posizioni(viewer)
	for c in b.area_granata(centro):
		if not chi.has(c): continue
		var x := b.units[chi[c]] as UnitaCarte; var e := Urto.esito(b.board, centro, c, chi)
		if x.hp + x.scudo > danno and not e.is_empty() and e.esito != "fermo": spinte.append({id = x.id, da = c, esito = e})


func _draw_over() -> void:
	super()
	if battle == null or cover.visible or decisivo.attivo or scudi.size() < pieces.size() or not _my_turn(): return
	if not oltre.is_empty(): _disegna_oltre()
	for c in cadute: _ombra(c)
	for s in spinte: _freccia(s)


func _disegna_oltre() -> void:
	var via := TraiettoriaVista.mondo(oltre.punti, oltre.y); var c := Color(1, 0.72, 0.3, 0.9)
	for i in range(1, via.size()):
		if rig.cam.is_position_behind(via[i]) or rig.cam.is_position_behind(via[i - 1]): return
		var a := rig.cam.unproject_position(via[i - 1]); var b := rig.cam.unproject_position(via[i])
		over.draw_dashed_line(a, b, Color(0, 0, 0, 0.55), 5, 6); over.draw_dashed_line(a, b, c, 2.5, 6)
		if i < via.size() - 1: over.draw_circle(b, 5, c, true, -1, true)
		elif oltre.passi.is_empty() or oltre.passi[-1].tipo in ["passa", "sopra", "vuoto"]:   # si perde: punta di freccia
			var d := (b - a).normalized(); over.draw_colored_polygon(PackedVector2Array([b + d * 9, b + d.orthogonal() * 5, b - d.orthogonal() * 5]), c)
		else: over.draw_line(b + Vector2(-6, -6), b + Vector2(6, 6), c, 3, true); over.draw_line(b + Vector2(-6, 6), b + Vector2(6, -6), c, 3, true)
	for x: Array in oltre.presi:
		var id: int = x[0]; var p := rig.cam.unproject_position(pieces[id].position + Vector3(0, PETTO, 0)); var tinta := ROSSO if Battle.lato(id) != viewer else GIALLO
		over.draw_arc(p, 19, 0, TAU, 32, Color(0, 0, 0, 0.6), 5, true); over.draw_arc(p, 19, 0, TAU, 32, tinta, 2.5, true); _scritta("%d%%" % x[1], p + Vector2(0, 36), tinta, 15)


## Dove finisce chi viene spinto; se sbatte o cade, quanto gli costa.
func _freccia(s: Dictionary) -> void:
	var e: Dictionary = s.esito; var mio := Battle.lato(s.id) == viewer; var c := GIALLO if mio else ROSSO; var va: bool = e.esito in ["libero", "cade"]; var su := Vector3(0, 0.12, 0)
	var da := Mappa.at(s.da) + su; var a := Mappa.at(e.to) + su if va else da + Vector3(e.to.x - s.da.x, 0, e.to.y - s.da.y) * 0.5
	if rig.cam.is_position_behind(da) or rig.cam.is_position_behind(a): return
	var p := rig.cam.unproject_position(da); var q := rig.cam.unproject_position(a); var d := (q - p).normalized()
	over.draw_line(p, q, Color(0, 0, 0, 0.6), 8, true); over.draw_line(p, q, c, 4, true); over.draw_colored_polygon(PackedVector2Array([q + d * 13, q + d.orthogonal() * 9, q - d.orthogonal() * 9]), c)
	if e.danno > 0: _scritta("-%d" % e.danno, q + Vector2(0, -12), c, 18)


## Dove finisce quello che cade: caselle a righe, e quanto fa male a chi ci sta.
func _ombra(c: Dictionary) -> void:
	for q: Vector2i in c.celle:
		var m := Mappa.at(q) + Vector3(0, 0.08, 0); var a: Array[Vector2] = []
		for v in [Vector3(-0.44, 0, -0.44), Vector3(0.44, 0, -0.44), Vector3(0.44, 0, 0.44), Vector3(-0.44, 0, 0.44)]:
			if rig.cam.is_position_behind(m + v): return
			a.append(rig.cam.unproject_position(m + v))
		over.draw_colored_polygon(PackedVector2Array(a), Color(ARANCIO, 0.18))
		for i in 4: over.draw_line(a[i], a[(i + 1) % 4], Color(0, 0, 0, 0.5), 4, true); over.draw_line(a[i], a[(i + 1) % 4], ARANCIO, 2, true)
		for i in 4: var k := (i + 0.5) / 4.0; over.draw_line(a[0].lerp(a[1], k), a[0].lerp(a[3], k), Color(ARANCIO, 0.6), 1.5, true); over.draw_line(a[2].lerp(a[3], k), a[2].lerp(a[1], k), Color(ARANCIO, 0.6), 1.5, true)
		_scritta("-%d" % Crolli.DANNO, rig.cam.unproject_position(m), ARANCIO, 17)

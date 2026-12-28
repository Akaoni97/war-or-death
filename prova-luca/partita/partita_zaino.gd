extends "res://partita/partita_coppia.gd"
## IL GIOCO, con lo zaino da raccogliere: in spalla a chi ce l'ha, a terra quando cade, e le sue caselle accanto alla valigetta. Regole: carte/battaglia_zaino.gd, numeri: carte/zaino.gd.
## Dove non ci sono zaini (DeathMatch, Incursione) non si vede niente.

const SABBIA := Color(0.96, 0.78, 0.46)
var striscia: ZainoHud


func _bz() -> BattagliaZaino: return battle as BattagliaZaino
func _borsa_li(c: Vector2i) -> bool: return _bz() != null and _bz().borse.has(c) and _bz().borse_note.has(c)


func _azione(c: Vector2i) -> Dictionary:
	if _bz() != null and _my_turn() and selected >= 0 and c in _bz().borse_vicine(_scelto()): return {type = "borsa", unit = selected, to = c}
	return super(c)


func _gesto(a: Dictionary) -> void:
	if a.type != "borsa": super(a); return
	var p := pieces[a.unit]; if a.to != p.cell: p.face(a.to - p.cell)
	p.fruga()


# --- cosa si vede

func _terreno() -> void:
	super()
	if _bz() == null or pieces.size() < battle.units.size(): return
	for u: UnitaCarte in battle.units: if not u is UnitaCane: ZainoAddosso.metti(pieces[u.id], u.ha_zaino, map.mats[0])


func _altri_segni(u: UnitaCarte, segni_mappa: Dictionary) -> void:
	super(u, segni_mappa)
	if _bz() != null: for c in _bz().borse_vicine(u): segni_mappa[c] = 2


func _altre_cose(v: Dictionary) -> void:
	super(v)
	if _bz() == null: return
	for c in _bz().borse: if _borsa_li(c) and not _in_piedi(c): v[["borsa", c]] = [_borsa_a_terra, [c]]


func _borsa_a_terra(c: Vector2i) -> Node3D:
	var n := Node3D.new(); n.position = Mappa.at(c) + Vector3(-0.18, 0, 0.16); n.rotation.y = 0.5
	var z := ZainoAddosso.modello(); z.material_override = map.mats[0]; z.rotation.x = -0.12; z.scale = Vector3.ONE * 1.1; n.add_child(z); return n


func _nuovo(e: Dictionary, seen: bool) -> void:
	if e.type not in ["zaino_trovato", "zaino_a_terra", "zaino_preso"]: await super(e, seen); return
	if not seen: return
	var d := Mappa.at(e.to); var p := pieces[e.unit]; rig.look(d)
	match e.type:
		"zaino_a_terra": _terreno(); _ag().suona("mat_sacco_1", d, rig.goal); _pop(d, "ZAINO A TERRA", SABBIA)
		_:
			_ag().suona("equipaggiamento", d, rig.goal); if (battle.get_unit(e.unit) as UnitaCarte).ha_zaino: ZainoAddosso.metti(p, true, map.mats[0])
			effetti.aura(p.position, SABBIA); _pop(p.position, "ZAINO TROVATO" if e.type == "zaino_trovato" else "ZAINO PRESO", SABBIA)
			if Battle.lato(e.unit) == viewer: _avvisa("Cibo e cure vanno nello zaino da soli: in mano restano le carte per combattere")
	await _aspetta(0.6)


func _refresh() -> void:
	super()
	if _bz() == null or vestito == null: return
	if striscia == null: striscia = ZainoHud.new(); striscia.vesti(self)
	striscia.aggiorna()
	if in_uso < 0 and hover in _bz().borse_vicine(_scelto()) and _my_turn(): info.visible = true; info.text = "RACCOGLI LO ZAINO: %d azione" % Zaino.COSTO
	elif in_uso < 0 and _borsa_li(hover) and not _in_piedi(hover): info.visible = true; info.text = "Zaino a terra: vai accanto per raccoglierlo, uno a testa"

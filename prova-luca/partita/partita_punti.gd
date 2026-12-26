extends "res://partita/partita_munizioni.gd"
## IL GIOCO, coi punti strategici (idea di Luca, 25/12/2026). Regole: carte/battaglia_punti.gd, dove stanno: carte/punti.gd.
## Qui si vede: il colore e il simbolo di ogni genere di cassa, le cassette del pronto soccorso, il nascondiglio quando qualcuno gli passa accanto.

var punti_vista := PuntiVista.new()
var _aprendo := BattagliaTattica.NESSUNA      # la cassa o il mobile che si sta aprendo
var _svelati := {}                            # nascondigli gia annunciati a chi guarda: [squadra, casella]


func _pu() -> BattagliaPunti: return battle as BattagliaPunti


func _ready() -> void:
	add_child(punti_vista); super()
	if effetti != null and effetti.danni != null: effetti.danni.ceduto.connect(func(_n: String, dove: Vector3, giu: bool) -> void: if giu: punti_vista.cade.call_deferred(dove))


func _altri_pezzi() -> void:
	super(); _svelati.clear(); _aprendo = BattagliaTattica.NESSUNA; punti_vista.posa(map, _pu().sparsi, _modello)
	for c in segni: apertura.colora(c, PuntiVista.anello(_pu().genere(c)) if _pu().genere(c) != "" else null)
	if Punti.NASCOSTO in _pu().sparsi.values(): FotoArma.prepara([Punti.ORO] as Array[String])


func _scena(aperta: bool) -> void: super(aperta); punti_vista.visible = not aperta


# --- aprire

func _applica(a: Dictionary) -> Array[Dictionary]:
	var g := ""; var lunghe := []
	if a.get("type") == "search" and _pu() != null: _aprendo = a.to; g = _pu().genere(a.to); lunghe = _pu().lunghe_per(_pu().get_unit(a.unit) as UnitaCarte).map(CartaVista.di_arma)   # prima: dopo ha gia le mani piene
	var ev := super(a)
	match g:   # le carte che girano sono solo quelle che possono uscire davvero
		Punti.ARMERIA: _in_giro = lunghe
		Punti.NASCOSTO: _in_giro = [CartaVista.di_arma(Punti.ORO)]
		Punti.INFERMERIA, Punti.VESTIARIO: _in_giro = []
	return ev


func _possibili(id: int) -> Array:
	match _pu().genere(_aprendo) if _pu() != null else "":
		Punti.INFERMERIA: return [Carte.Id.KIT, Carte.Id.CHIRURGICO]
		Punti.VESTIARIO: return Punti.VESTI
		Punti.ARMERIA: return Punti.ATTACCO
	return super(id)


func _armi_possibili() -> Array: return _in_giro if _pu() != null and _pu().genere(_aprendo) in [Punti.ARMERIA, Punti.NASCOSTO] else super()


func _apri_cassa(e: Dictionary) -> void:
	var genere := _pu().genere(e.to)
	if genere == Punti.NASCOSTO: _avvisa(str(_pu().punti.motivi[e.to]) + "...")
	if genere != Punti.BENDE: await super(e); return
	var p := pieces[e.unit]; rig.look(Mappa.at(e.to)); p.fruga(); _ag().suona("cassa", Mappa.at(e.to), rig.goal); await _aspetta(0.55); punti_vista.mostra(e.to, false)


func _play(events: Array[Dictionary]) -> void:
	var g := game; var resto: Array[Dictionary] = []
	for e in events:
		if e.type != "bende": resto.append(e); continue
		if not resto.is_empty(): await super(resto); resto = []
		if g != game: return
		var p := pieces[e.unit]; p.hp += e.amount; sangue.ferite.erase(e.unit)
		if viewer in e.seen_by and p.visible:
			p.soccorre(); _ag().suona("cura", p.position, rig.goal); _parla("curato", e.unit); effetti.aura(p.position, VERDE); _pop(p.position, "+%d" % e.amount if e.amount > 0 else "SANGUE FERMO", VERDE); await _aspetta(0.5)
		if g != game: return
	if not resto.is_empty() or events.is_empty(): await super(resto)
	elif g == game: _versi(); _fog(); _ricorda()
	if g == game: _annuncia_punti()


## La prima volta che uno dei propri passa accanto a un nascondiglio.
func _annuncia_punti() -> void:
	if _pu() == null or battle.is_over: return
	for c: Vector2i in _pu().svelati[viewer]:
		if _svelati.has([viewer, c]): continue
		_svelati[[viewer, c]] = true
		if _pu().pieni[c]: _ag().suona("equipaggiamento", Mappa.at(c), rig.goal); _pop(Mappa.at(c), "QUI C'È QUALCOSA", Punti.colore(Punti.NASCOSTO)); _refresh()


# --- cosa si vede

func _refresh() -> void:
	super()
	var b := _pu()
	if b == null: return
	for c in segni: if b.genere(c) != "" and not b.vuote_note[viewer].has(c): segni[c].material_override = PuntiVista.anello(b.genere(c))
	for c in b.sparsi: punti_vista.mostra(c, b.noto(viewer, c) and not b.vuote_note[viewer].has(c))
	if in_uso < 0 and _my_turn() and selected >= 0 and _foe(hover) == null: _spiega_punto(b, hover)


func _spiega_punto(b: BattagliaPunti, c: Vector2i) -> void:
	var g := b.genere(c); var u := _scelto()
	if g == "" or b.vuote_note[viewer].has(c) or (b.sparsi.has(c) and not b.noto(viewer, c)): return
	if b.incendi.any(func(i: Dictionary) -> bool: return c in i.o.celle): info.text += "   ·   " + Punti.VOCI[g].nome; return   # prima il pericolo
	var a := _azione(c); var t := "%s: %s" % [Punti.VOCI[g].nome, Punti.VOCI[g].dentro]
	if a.get("type", "") == "search": t = "CERCA, 1 azione   ·   " + t + ("   ·   mano piena: solo i colpi" if _solo_per_i_colpi(u, c) and not b.sparsi.has(c) else "")
	elif not a.is_empty(): return
	elif b.sparsi.has(c) and not b.serve(u, c): t += "   ·   " + ("%s sta bene, non serve" % NAMES[u.role] if g == Punti.BENDE else "ha già la pistola d'oro")
	elif g != Punti.ARMERIA and not b.sparsi.has(c) and u.mano.size() >= Carte.MANO_MASSIMA: t += "   ·   mano piena: %s" % ("solo i colpi, vai accanto" if _solo_per_i_colpi(u, c) else "gioca una carta")
	else: t += "   ·   vai accanto"
	var tav := map.board as TavolaCarte; info.text = t + ("   " + _riparo(tav.rompibili[c]) if tav.rompibili.has(c) else "")


func _cartello(c: Vector2i, vuota: bool) -> void:
	var g := _pu().genere(c) if _pu() != null else ""
	if vuota or _pu() == null or _pu().rifornimenti.has(c): super(c, vuota); return
	if g == "": g = Punti.MISTO
	_simbolo(g, Mappa.at(c) + Vector3(0, 1.0, 0), Punti.VOCI[g].nome if c == hover else "")


func _draw_over() -> void:
	super(); var b := _pu()
	if b == null or cover.visible or decisivo.attivo or apertura.attiva or scudi.size() < pieces.size(): return
	for c in b.sparsi: if b.noto(viewer, c) and not b.vuote_note[viewer].has(c): _simbolo(b.sparsi[c], Mappa.at(c) + Vector3(0, 1.2, 0), ("BENDE" if b.sparsi[c] == Punti.BENDE else "QUALCOSA") if c == hover else "")


## Il disco col simbolo. Il nome solo col puntatore sopra (richiesta di Luca, 26/12/2026).
func _simbolo(genere: String, dove: Vector3, nome: String) -> void:
	if rig.cam.is_position_behind(dove): return
	var p := rig.cam.unproject_position(dove); var c := Punti.colore(genere); var q := p - Vector2(0, 22)
	if not Rect2(Vector2.ZERO, over.size).grow(40).has_point(p): return
	over.draw_circle(q, 15, Color(0.03, 0.04, 0.05, 0.88), true, -1, true); over.draw_circle(q, 15, c, false, 1.5, true); Punti.disegna(over, genere, q, 9.0, c)
	if nome != "": _scritta(nome, p + Vector2(0, 6), c, 11)

extends "res://partita/partita_operatori.gd"
## IL GIOCO, con le armi da trovare nelle casse (idea di Nicholas, 25/12/2026). Regole: carte/battaglia_armi.gd.
## Qui si vede: l'arma che esce dalla cassa, quella di riserva addosso al soldato (operatori/arma_addosso.gd), la targa delle due armi sopra le carte. N le scambia.

const TROVATE := ["arma_trovata", "scambio"]
const TARGA := Rect2(-392, -442, 374, 72)      # quello che uno ha sta tutto li: carte e, sopra, armi
const CAMBIA := 0.40                            # quanto ci mette a cambiare
var cambio := Button.new()
var _indietro := {}            # operatore -> vero: per le regole ha gia un'altra arma, sulla scena non ancora
var _in_giro := []             # le armi che poteva trovare chi sta aprendo la cassa: passano insieme alle carte


func _ar() -> BattagliaArmi: return battle as BattagliaArmi


func start(vs_cpu: bool) -> void: _indietro.clear(); _in_giro = []; super(vs_cpu)


func _altri_pezzi() -> void: super(); _ar().trovabili = _trovabili(); FotoArma.prepara(_ar().trovabili)


## Quelle aperte vincendo, uguali per le due squadre. Online le decide chi crea la stanza: devono essere le stesse, e nello stesso ordine, sui due computer.
func _trovabili() -> Array[String]:
	if not _online(): return Carriera.trovabili()
	var out: Array[String] = []
	for n in _online_config().get("trovabili", []): if n is String and Armeria.ARMI.has(n): out.append(n)
	return out


## DeathMatch fra persone, in tre o in quattro: lo sa partita_coppia.gd.
func _fra_persone() -> bool: return false
## DeathMatch online alla pari (scelta di Luca, 26/12/2026): armi di serie per tutti e due. In cooperativa restano quelle di chi crea la stanza.
func _online_armi() -> Array:
	if _online() and _rete().modo == "deathmatch" or _fra_persone(): return squadre.map(func(s: Array) -> Array: return s.map(func(_r: int) -> String: return ""))
	return super()


# --- comandi

func _puo_cambiare() -> bool: return _ar() != null and _my_turn() and _ar().puo_scambiare(_scelto())


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_N and not cover.visible: _cambia_arma(); return
	super(ev)


## Non costa azioni: chi le ha finite resta scelto (_act in partita.gd).
func _cambia_arma() -> void:
	if not _puo_cambiare(): return
	_annulla(); in_uso = -1; sopprime = false; _scelta_aperta = false; await _act({type = "scambia", unit = selected})


# --- cosa si vede

func _applica(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "search" and _ar() != null: _in_giro = _ar().armi_per(_ar().get_unit(a.unit) as UnitaCarte).map(CartaVista.di_arma)
	var ev := super(a)
	for e in ev:
		if e.type in TROVATE: _indietro[e.unit] = true
		if e.type == "arma_trovata": _con_carta = true   # la cassa non era vuota
	return ev


func _armi_in_giro() -> Array: return _in_giro
## Le carte che passano prima di un'arma.
func _armi_possibili() -> Array: return Carte.comuni()


## Ognuno con quello che ha davvero in mano e addosso. Chi lo sta ancora mostrando aspetta.
func _allinea() -> void:
	for p in pieces:
		var u := battle.get_unit(p.unit_id) as UnitaCarte
		if u == null or u is UnitaCane or _indietro.has(p.unit_id) or p.arma.nome == "lancia": continue
		if p.arma.nome != u.arma_nome(): p.prendi(u.arma_nome())
		p.porta(_indosso(u))


## Quella che gli si vede addosso.
func _indosso(u: UnitaCarte) -> String: return u.altra


func _fog(instant := false) -> void: super(instant); _allinea()


func _online_sincronizza_pedine() -> void: _indietro.clear(); super()


func _play(events: Array[Dictionary]) -> void:
	var g := game; var resto: Array[Dictionary] = []
	for e in events:   # la sua arma: si prepara mentre la cassa si apre
		if e.type == "arma_trovata" and Battle.lato(e.unit) == viewer: apertura.prepara(e.quale); _ag().armi.carica([Armeria.ARMI[e.quale].suono])
	for e in events:
		if e.type not in TROVATE: resto.append(e); continue
		if not resto.is_empty(): await super(resto); resto = []
		if g != game: return
		if e.type == "scambio": await _si_scambia(e, viewer in e.seen_by)
		else: await _dalla_cassa_un_arma(e, viewer in e.seen_by)
		if g != game: return
		_indietro.erase(e.unit)
	if not resto.is_empty() or events.is_empty(): await super(resto)
	elif g == game: _versi(); _fog(); _ricorda()


## La propria si guarda bene, coi numeri. Del nemico passa una carta coperta: poi si vede cosa ha in mano, e si sa.
func _dalla_cassa_un_arma(e: Dictionary, seen: bool) -> void:
	var g := game; var p := pieces[e.unit]; var u := battle.get_unit(e.unit) as UnitaCarte; var a: Dictionary = Armeria.ARMI[e.quale]; var mia := Battle.lato(e.unit) == viewer
	var prende := func() -> void:
		_indietro.erase(e.unit); _allinea()
		if seen and p.visible: _ag().armi.imbraccia(p.position, rig.goal); effetti.aura(p.position, AMBRA if mia else ROSSO); _pop(p.position, a.nome, AMBRA if mia else ROSSO)
	if not mia:
		if apertura.attiva: await apertura.coperta(p.position)
		if g != game: return
		prende.call()
		if seen and p.visible: _avvisa("Il nemico ha trovato un'arma: " + a.nome); await _aspetta(0.6)
		return
	if not apertura.attiva: prende.call(); await _aspetta(0.4); return
	var sua := _con_cosa(e, u); var nota := _nota_trovata(e, u, sua)
	await apertura.gira_arma({quale = e.quale, contro = sua, ruolo = u.role, nota = nota, chi = p, possibili = _armi_possibili(), armi = _in_giro, esce = _ag().armi.ricarica.bind(a.suono, Vector3.INF, Vector3.INF), presa = prende})
	if g == game: await _aspetta(0.35)


## L'arma con cui si confronta quella trovata.
func _con_cosa(e: Dictionary, u: UnitaCarte) -> String: return u.arma_nome() if e.dietro else u.altra


func _nota_trovata(e: Dictionary, u: UnitaCarte, sua: String) -> String:
	return "Ha in mano l'ARMA SPECIALE: questa va addosso. Quando avrà finito i colpi, N la mette in mano." if e.dietro else "In mano a %s. Il suo %s resta addosso: N cambia arma, gratis, una volta a turno." % [NAMES[u.role].to_upper(), Armeria.ARMI[sua].nome]


func _si_scambia(e: Dictionary, seen: bool) -> void:
	var p := pieces[e.unit]; var u := battle.get_unit(e.unit) as UnitaCarte; var mia := Battle.lato(e.unit) == viewer
	if not seen or not p.visible: return
	if not mia: rig.look(p.position)
	p.scambia(u.arma_nome(), _indosso(u)); _ag().armi.imbraccia(p.position, rig.goal); await _aspetta(CAMBIA); _pop(p.position, e.get("nome", Armeria.ARMI[e.quale].nome), AMBRA if mia else ROSSO)
	if not mia: await _aspetta(0.4)


# --- interfaccia

func _premuta_targa() -> void: _cambia_arma()

func _build_ui() -> void: super(); _bottone(cambio, TARGA, _premuta_targa, _disegna_cambio, _spiega_cambio); cambio.visible = false; ui.move_child(cover, -1)


## A sinistra quella in mano, a destra quella addosso, in mezzo il tasto.
func _disegna_cambio() -> void:
	var u := _scelto(); var b := cambio; var m := b.size / 2
	if u == null or u.altra == "": return
	var si := not b.disabled; var sopra := si and b.is_hovered(); var c := AMBRA if si else Color(0.45, 0.42, 0.36)
	Stile.fascia(b, Rect2(Vector2.ZERO, b.size), c, 12.0, Stile.FONDO.lerp(Color(AMBRA, 1), 0.20 if sopra else 0.03))
	for i in 2:
		var quale := u.arma_nome() if i == 0 else u.altra; var x := m.x + (-108.0 if i == 0 else 108.0); var viva := i == 0 or sopra
		FotoArma.disegna(b, quale, Vector2(x, 28), Vector2(122, 40), 0.0, Color.WHITE if viva else Color(0.58, 0.60, 0.64))
		Stile.centro(b, Stile.PIANO, ("IN MANO  " if i == 0 else "ADDOSSO  ") + Armeria.ARMI[quale].nome, Vector2(x, 62), 12, Stile.CHIARO if viva else Stile.GRIGIO, 3)
	for k: float in [-1.0, 1.0]:   # due frecce, una per verso
		var y := 17.0 + 5.0 * k; b.draw_line(Vector2(m.x - 11, y), Vector2(m.x + 11, y), c, 2.0); b.draw_colored_polygon(PackedVector2Array([Vector2(m.x + 17 * k, y), Vector2(m.x + 9 * k, y - 5), Vector2(m.x + 9 * k, y + 5)]), c)
	var q := Rect2(m.x - 12, 33, 24, 24); b.draw_rect(q, Color(0.02, 0.025, 0.03)); b.draw_rect(q, c, false, 1.5); Stile.centro(b, Stile.PIANO, "N", Vector2(m.x, 51), 16, c, 0)


func _spiega_cambio() -> void:
	var u := _scelto(); _ag().ui_hover(); info.visible = true
	if u == null or u.altra == "": return
	var a: Dictionary = Armeria.ARMI[u.altra]; var numeri := "%s: danno %d, ai ripari %d, mira %d%%, gittata %d, movimento %d" % [a.nome, a.danno, a.coperto, a.mira, a.gittata, Unit.MOVE[u.role] + a.passo]
	info.text = "CAMBIA ARMA: " + ("già fatto in questo turno. " if u.scambiato else ("non mentre ha in mano l'ARMA SPECIALE. " if u.arma > 0 else "gratis, una volta a turno. ")) + numeri


func _cosa_cerca(u: UnitaCarte) -> String: return super(u) if _ar() == null or _ar().armi_per(u).is_empty() else "una carta, a volte un'arma"


func _refresh() -> void:
	super()
	if _ar() == null: return
	var u := _scelto(); cambio.visible = u != null and u.team == viewer and u.altra != "" and not _indietro.has(u.id); cambio.disabled = not _puo_cambiare(); cambio.queue_redraw()
	if u == null or not _my_turn(): return
	var f := _foe(hover) as UnitaCarte
	if f != null and f.altra != "" and " imbraccia " in info.text: info.text += ", addosso " + Armeria.ARMI[f.altra].nome

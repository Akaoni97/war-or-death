extends "res://partita/partita_ondate.gd"
## Il bottino con un senso nella SOPRAVVIVENZA ZOMBIE (Luca, 25/12/2026), la schermata: casse militari, scaffale dei farmaci, equipaggiamento delle armi a sinistra.
## Regole: BattagliaBottino, numeri: Bottino. La cassa: CassaMilitare. Il riquadro: ArmiZombie.

var rastrelliera := ArmiZombie.new()


func _bo() -> BattagliaBottino: return battle as BattagliaBottino
func _notte(seme: int) -> void: battle = BattagliaBottino.crea(map, map.board, seme, squadre[0]); cpu = CpuOndate.new(seme)


func start(vs_cpu: bool) -> void:
	super(vs_cpu); if _bo() == null: return
	for c in _bo().posti: if _bo().posti[c] == Bottino.MILITARE and not rifornite.has(c): rifornite[c] = CassaMilitare.posa(map, c)   # se ne vanno con i rifornimenti, quando si ricomincia


# --- comandi

func _cambia_con(posto_: int) -> void:
	if not _pronto() or _bo() == null or _bo().posto_in_mano(_scelto()) == posto_: return
	if posto_ not in _bo().impugnabili(_scelto()): _spiega_arma(posto_); return
	await _agisci({type = "swap", unit = selected, posto = posto_})


# --- eventi

func _apri_cassa(e: Dictionary) -> void:
	if e.posto != Bottino.MILITARE or not rifornite.has(e.to): await super(e); return
	var g := game; var q := rifornite[e.to] as CassaMilitare; var dove := q.position; rig.look(dove); await _aspetta(0.25)
	if g != game: return
	_suona("mat_cassa_gancio_1", dove, 0.0); await _aspetta(0.22)
	if g != game: return
	_suona("mat_cassa_gancio_2", dove, 0.0); await _aspetta(0.20)
	if g != game: return
	_suona("mat_cassa_plastica", dove, 0.0); q.apri(); effetti.polvere(dove + Vector3(0, 0.2, 0), 0.5); await _aspetta(0.35)


func _trovato(e: Dictionary, p: Pedina, seen: bool) -> void:
	if e.cosa != "arma" or not seen or _bo() == null: await super(e, p, seen); return
	var g := game; var q := rifornite.get(e.to) as CassaMilitare; var fuoco: bool = e.quale >= Arsenale.ROSTER
	if q != null and fuoco and not e.vecchia: q.mostra(Arsenale.nome_roster(e.quale)); await _aspetta(1.0)
	if g != game: return
	await super(e, p, seen)
	if g != game: return
	if not fuoco: rastrelliera.lampo(2)
	elif Arsenale.nome_roster(e.quale) == Punti.ORO: rastrelliera.lampo(-1); _avvisa("GAZZA, la pistola d'oro del capo. Nel cassetto chiuso a chiave, che novità")
	elif Arsenale.nome_roster(e.quale) == _bo().pistole[e.unit]: rastrelliera.lampo(-1)
	else:
		for i in _bo().armi[e.unit].size(): if _bo().armi[e.unit][i].quale == e.quale: rastrelliera.lampo(i)
		if not e.vecchia: _avvisa("%s nell'equipaggiamento. Per imbracciare: clic a sinistra, o N" % Arsenale.voce(e.quale).nome)


func _allinea() -> void:
	super(); if _bo() == null: return
	for c in rifornite: if rifornite[c] is CassaMilitare and not _bo().casse[c] and not rifornite[c].aperta: rifornite[c].subito_aperta()


# --- interfaccia

func _build_ui() -> void:
	super(); rastrelliera.premuto.connect(_cambia_con); rastrelliera.guardato.connect(_spiega_arma)
	_place(rastrelliera, 0, 1, Rect2(18, -298 - ZainoZombie.MISURA.y - ArmiZombie.MISURA.y, ArmiZombie.MISURA.x, ArmiZombie.MISURA.y)); ui.move_child(rastrelliera, zaino.get_index() + 1); ui.move_child(cover, -1)
	for b in rastrelliera.posti: b.mouse_exited.connect(_refresh)


func _spiega_cambia() -> void: if _pronto() and _bo() != null: _spiega_arma(_bo().quella_giusta(_scelto()))


func _costo() -> String: return "%d azion%s" % [Bottino.CAMBIO, "e" if Bottino.CAMBIO == 1 else "i"]


## posto: -1 la pistola, 0 e 1 le trovate, 2 il ferro.
func _spiega_arma(posto_: int) -> void:
	if not _pronto() or _bo() == null: return
	var u := _scelto(); var sue: Array = _bo().armi[selected]; var l: Dictionary = _bo().lame[selected]
	if posto_ == 2: _dice_nota("COLTELLO: il ferro migliore si trova nei furgoni e tra gli attrezzi" if l.is_empty() else "%s (K): %s" % [Arsenale.ARMI[l.quale].nome.to_upper(), Arsenale.ARMI[l.quale].dice]); return
	if posto_ >= sue.size(): _dice_nota("POSTO LIBERO: le armi stanno nelle casse militari, quelle basse e verdi"); return
	var q: Dictionary = Arsenale.voce(Arsenale.dal_roster(_bo().pistole[selected]) if posto_ < 0 else sue[posto_].quale); var t := "%s: %s. " % [q.nome.to_upper(), q.dice]
	if _bo().posto_in_mano(u) == posto_: t += "È in mano"
	elif posto_ >= 0 and sue[posto_].colpi < 1: t += "Scarica: servono colpi"
	elif posto_ not in _bo().impugnabili(u): t += "Imbracciarla costa %s, e non ne ha" % _costo()
	else: t += "Imbracciala: %s" % _costo()
	_dice_nota(t)


func _refresh() -> void:
	super(); if _bo() == null: return
	for c in segni: if Bottino.GENERI.has(_bo().posti.get(c, "")): segni[c].material_override = PuntiVista.anello(Bottino.GENERI[_bo().posti[c]])
	rastrelliera.mostra(_bo(), selected if selected >= 0 and selected < Battle.IN_SQUADRA else -1); rastrelliera.visible = rastrelliera.visible and (zaino.visible or vestito != null and not cover.visible)


## Da lontano si capisce gia cosa vale la strada: ogni posto ha il simbolo di quello che c'e dentro (Bottino.GENERI).
func _segno_posto(tipo: String, s: Vector2) -> void:
	if Bottino.GENERI.has(tipo): _simbolo(Bottino.GENERI[tipo], s)
	else: super(tipo, s)


## Gli stessi simboli del DeathMatch (carte/punti.gd).
func _simbolo(genere: String, s: Vector2) -> void:
	if not over.get_rect().grow(20).has_point(s): return
	var c := Punti.colore(genere); over.draw_circle(s, 13.0, Color(0.03, 0.04, 0.05, 0.88), true, -1, true); over.draw_circle(s, 13.0, c, false, 1.5, true); Punti.disegna(over, genere, s, 7.8, c)


func _indizio(posto_: String) -> String:
	match posto_:
		Bottino.MILITARE: return "un'arma adatta a chi la apre, oppure un bel po' di colpi"
		Bottino.FARMACIA: return "bende, stecche, antidolorifici o un kit. Mai vuoto. L'antidoto, se c'è, di solito è qui"
		Bottino.VESTIARIO: return "sempre un giubbotto antiproiettile, a volte anche altro da mettersi"
		Bottino.CAPO: return "un cassetto è chiuso a chiave. Chissà perché"
	match Bottino.GENERI.get(posto_, ""):
		Punti.CIBO: return "da mangiare e da bere: +1 vita, o due caselle in più"
		Punti.ATTREZZI: return "ferri, nastro, stecche, colpi, a volte un silenziatore"
		Punti.MISTO: return "un po' di tutto, a sorpresa"
	return super(posto_)


func _v_colpi() -> Array: return ["colpo", "ARMI", "N", "Partite con la pistola, che non finisce mai i colpi. Le altre stanno nelle casse militari, basse e verdi. Imbracciarle costa %s." % _costo(), OTTONE]
func _v_fruga() -> Array: return ["fruga", "FRUGATE", "C", "Il simbolo dice cosa c'è: croce i farmaci, proiettili le armi, gilet i giubbotti, mela il cibo, chiave gli attrezzi, cassa un po' di tutto. Chi trova uno zaino ci mette cibo e cure.", VERDE]

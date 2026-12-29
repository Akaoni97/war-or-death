extends "res://partita/partita_estrazione.gd"
## UN COLPO DEL BOTTINO: l'Estrazione di sempre, con una porta chiusa, sacchi e allarme. Regole: carte/battaglia_banca.gd. Quale colpo: Rapine.qui, coi suoi testi in PAROLE. Una scena per tutti.

const SOLDI := Color(0.62, 0.95, 0.42)
var ambiente: Node3D                                # AmbienteBanca o AmbienteRapina
var _a_terra: Dictionary[Vector2i, Node3D] = {}      # i sacchi di chi e caduto


func _ba() -> BattagliaBanca: return battle as BattagliaBanca
func _mb() -> Mappa: return map                      # una delle tre: centro_porta, spalanca, richiudi, sacchi
var _dove_siamo := ""                               # quale colpo: lo decide la preparazione, e finche dura la scena non cambia
func _luogo() -> String:
	if _dove_siamo == "": var l := Estrazione.dove(prossima.get("storia", "negozietto")); _dove_siamo = l if Rapine.e_un_colpo(l) else "negozietto"
	return _dove_siamo
func _pa() -> Dictionary: return Rapine.qui.PAROLE
func _compito() -> String: return _pa().compito
func _cosa_serve() -> String: return "Si sblocca quando suona l'allarme, al primo sacco"
func _dice_apre(fatto: bool) -> String: return _pa().apre_fatto if fatto else _pa().apre


func _init() -> void: super(); modo = "Bottino"; MIEI_E = MIEI_E + ["caveau", "breccia", "sacco", "sacco_giu", "sirena", "rinforzi"]


func _atmosfera() -> void: ambiente = AmbienteBanca.new() if map is MappaBanca else AmbienteRapina.new(); add_child(ambiente); ambiente.prepara(map); super()      # prima i danni della mappa, poi il sangue che li usa


func start(vs_cpu: bool) -> void:
	_mb().richiudi(); ambiente.allarme(false); for c in _a_terra: _a_terra[c].queue_free()
	_a_terra.clear(); super(vs_cpu); var v: Array = _mb().call("vista_inizio"); rig.goal = v[0]; rig.dist = v[1]      # si vede subito l'ingresso, non il vuoto oltre la strada


# --- cosa succede

func _succede(e: Dictionary) -> void:
	match e.type:
		"chiave":
			var d := Mappa.at(e.to); _ag().suona("equipaggiamento", d, rig.goal); vista_e.presa(); effetti.onda(d, EstrazioneVista.ORO, 2.4, 0.6); _pop(d, _es().storia.cosa, EstrazioneVista.ORO); _avvisa(_es().storia.trovato); await _aspetta(1.0)
		"caveau":
			var d: Vector3 = _mb().centro_porta(); rig.look(d); pieces[e.unit].fruga(); await _aspetta(0.45); _ag().suona("banca_caveau", d, rig.goal); _mb().spalanca(); _pop(d, "SI APRE", EstrazioneVista.ORO); await _aspetta(_mb().apre_in())
			rig.scossa(0.10); effetti.polvere(d + Vector3(-0.3, -0.5, 0.6), 1.2); await _aspetta(0.5); _avvisa(_pa().aperto)
		"breccia":
			var d := (Mappa.at(Rapine.qui.BRECCIA[0][0]) + Mappa.at(Rapine.qui.BRECCIA[0][1])) / 2; rig.look(d); rig.scossa(0.14); for i in 3: effetti.polvere(d + Vector3(0.2 * i - 0.2, 0.2 * i, 0.2 - 0.2 * i), 1.4)
			await _aspetta(0.5)
		"sirena":
			_ag().suona("banca_allarme"); ambiente.allarme(true); vista_e.apri(); _avvisa("ALLARME! Le uscite si sbloccano, arrivano i rinforzi"); await _aspetta(1.4)
		"sacco":
			var d := Mappa.at(e.to); var p := pieces[e.unit]; rig.look(d)
			if not e.da_terra: p.fruga(); await _aspetta(0.35)
			_ag().suona("banca_sacco", d, rig.goal); SaccoAddosso.metti(p, true); _via_sacco(e.to, e.da_terra); effetti.onda(p.position, SOLDI, 1.3, 0.5); _pop(p.position, "SACCO PRESO", SOLDI); await _aspetta(0.7)
		"sacco_giu":
			for p in pieces: if p.cell == e.to and p.hp <= 0: SaccoAddosso.metti(p, false)
			_posa_sacco(e.to); _ag().suona("banca_sacco_giu", Mappa.at(e.to), rig.goal); _pop(Mappa.at(e.to), "SACCO A TERRA", SOLDI); await _aspetta(0.5)
		"rinforzi":
			for id: int in e.chi: var p := pieces[id]; var u := battle.get_unit(id); p.cell = u.cell; p.position = Mappa.at(u.cell); p.hp = u.hp; p.rest(map.board)
			_ag().suona("banca_allarme_corto"); _avvisa("RINFORZI da %s: sono in %d" % [_LATO[e.lato], e.chi.size()]); _fog(); await _aspetta(0.9)
		_: await super(e)

const _LATO := {"NORD": "nord", "SUD": "sud", "OVEST": "ovest", "EST": "est"}


func _via_sacco(c: Vector2i, da_terra: bool) -> void:
	if not da_terra: _mb().sacchi[c].visible = false
	elif not _ba().a_terra_sacchi.has(c) and _a_terra.has(c): _a_terra[c].queue_free(); _a_terra.erase(c)


func _posa_sacco(c: Vector2i) -> void:
	if _a_terra.has(c): return
	var n := Node3D.new(); n.position = Mappa.at(c); map.add_child(n); var s := SaccoSoldi.nuovo(1.15); s.position = Vector3(0.24, 0.0, 0.20); s.rotation = Vector3(0, -0.4, 0.25); n.add_child(s); _a_terra[c] = n
	var t := TorusMesh.new(); t.inner_radius = 0.30; t.outer_radius = 0.34; t.rings = 28; t.ring_segments = 4; var a := MeshInstance3D.new(); a.mesh = t; a.material_override = Pedina.glow(SOLDI, 1.0); a.position = Vector3(0.24, 0.02, 0.20); a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(a)


## Il sacco si prende al volo: niente cassa che si apre e niente carte che girano.
func _apri_cassa(e: Dictionary) -> void:
	if _es().genere_di(e.to) == Estrazione.Genere.SACCO: return
	await super(e)


func _segna_tutto() -> void:
	super(); var b := _ba()
	if b.chiave and not b.sirena: vista_e.presa()
	if not b.caveau_chiuso(): _mb().spalanca(true)
	if b.sirena: ambiente.allarme(true)
	for c in _mb().sacchi: _mb().sacchi[c].visible = b.casse.get(c, false)
	for c in b.a_terra_sacchi: _posa_sacco(c)
	for u: UnitaEstrazione in b.units: if u.sacco and not u.uscito: SaccoAddosso.metti(pieces[u.id], true)


# --- cosa si vede

## Il caveau ha la sua porta, che fa parte della mappa; la breccia e un mucchio di macerie. Le altre sono porte di legno.
func _altre_cose(v: Dictionary) -> void:
	super(v)
	for k: Array in v.keys():
		if k[0] != "barricata": continue
		if BattagliaBanca._e(k[1][0], k[1][1], Rapine.qui.CAVEAU): v[k][0] = func(_b: Array) -> Node3D: return Node3D.new()
		elif BattagliaBanca._e(k[1][0], k[1][1], Rapine.qui.BRECCIA): v[k][0] = vista_e.breccia if map is MappaBanca else vista_e.porta


func _refresh() -> void:
	super(); var b := _ba()
	if b == null: return
	for i in pieces.size(): if i < b.units.size() and (b.units[i] as UnitaEstrazione).ondata >= 0 and not (b.units[i] as UnitaEstrazione).arrivato: pieces[i].visible = false
	var u := _scelto()
	if u == null or u.team != viewer or not _my_turn() or in_uso >= 0 or sopprime or _foe(hover) != null: return
	var a := _azione(hover); var suo := u as UnitaEstrazione
	if a.get("type", "") == "force" and b.e_caveau(u.cell, hover): info.text = _pa().apri % Banca.APRE
	elif a.get("type", "") == "force" and b.e_breccia(u.cell, hover): info.text = _pa().breccia % Banca.FORZA
	elif b.caveau_chiuso() and Rapine.qui.CAVEAU.any(func(x: Array) -> bool: return hover == x[1]) and a.is_empty(): info.text = _pa().chiuso_si if b.chiave else _pa().chiuso_no
	elif b.breccia_chiusa() and hover == Rapine.qui.BRECCIA[0][1] and a.is_empty(): info.text = _pa().murata % Banca.FORZA
	elif b.a_terra_sacchi.has(hover): info.text = "SACCO A TERRA: " + ("ne porta già uno" if suo.sacco else ("tasche piene, prima usa qualcosa" if not b._ci_sta_sacco(suo) else "passaci sopra e lo prendi, gratis"))


func _draw_over() -> void:
	super(); var b := _ba()
	if b == null or cover.visible or decisivo.attivo or apertura.attiva or scudi.size() < pieces.size(): return
	for q in [[b.caveau_chiuso(), _mb().centro_porta() + Vector3(-0.3, 1.15 if map is MappaBanca else 0.75, 0), _pa().segno if b.chiave else _pa().segno_chiuso], [b.breccia_chiusa(), (Mappa.at(Rapine.qui.BRECCIA[0][0]) + Mappa.at(Rapine.qui.BRECCIA[0][1])) / 2 + Vector3(0.3, 1.2, 0), _pa().segno_breccia]]:
		if q[0] and not rig.cam.is_position_behind(q[1]): _scritta(q[2], rig.cam.unproject_position(q[1]), EstrazioneVista.ORO if b.chiave else GIALLO, 12)
	for c in b.a_terra_sacchi: var d := Mappa.at(c) + Vector3(0, 0.8, 0); if not rig.cam.is_position_behind(d): _scritta("SACCO DI SOLDI" if b.a_terra_sacchi[c] < 2 else "%d SACCHI" % b.a_terra_sacchi[c], rig.cam.unproject_position(d), SOLDI, 13)


func _scheda(x: Unit) -> Dictionary:
	var d := super(x); var u := x as UnitaEstrazione
	if u != null and u.sacco: d.nota = "FUORI COL SACCO" if u.uscito else "HA UN SACCO"; d.nota_colore = SOLDI
	return d


func _testo_turno() -> Array:
	var t := super(); var b := _ba()
	if b != null: t[1] = "%s: %s" % [(b.passo_hud()[0] as String).to_lower(), (b.passo_hud()[1] as String).to_lower()]
	return t


# --- il Covo al posto del Comando

func _nuova_preparazione() -> PreparazioneEstrazione: return PreparazioneBottino.new()
func _casa() -> Armadio: return Covo.entra(armadio.proprietario if armadio != null else "casa")
func _pulisci(e: Dictionary) -> Dictionary: var out := Armadio._pulito(e); out.doti = Covo.doti_pulite(e.get("doti")); return out
func _incasso(sacchi: int) -> int: return sacchi * int(Rapine.quale(_es().storia.id).valore)
func _nome_casa() -> String: return "Il Covo"
func _torna_a_casa() -> String: return "Abbandona e torna al Covo"


# --- fine

func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	var b := _ba()
	if b != null and b.is_over and not resume and not swap: var n := b.sacchi_fuori(); sub = (Lingua.t("%d sacchi: %s in cassa.\n") % [n, Covo.scritti(_incasso(n))] if n > 1 else (Lingua.t("Un sacco: %s in cassa.\n") % Covo.scritti(_incasso(n)) if n == 1 else "Niente soldi stavolta.\n")) + sub
	super(head, sub, resume, swap)


func _disegna_esito(c: Control, i: int, e: Dictionary) -> void:
	super(c, i, e)
	if e.vivo and e.get("sacco", false): c.draw_rect(Rect2(0, c.size.y - 34, c.size.x, 34), Color(0.10, 0.24, 0.10, 0.95)); Stile.centro(c, Stile.TITOLI, "+ " + Covo.scritti(_incasso(1)), Vector2(c.size.x / 2, c.size.y - 11), 15, SOLDI)

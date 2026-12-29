class_name BattagliaZombie
extends BattagliaSoccorso
## SOPRAVVIVENZA ZOMBIE: cinque soldati contro i morti. Numeri in Zombie, il resto e quello del DeathMatch.
## Cambia questo: i colpi sono contati, la benda e un oggetto, si fruga nei mobili e nei cadaveri, il rumore attira i morti,
## l'allarme pieno chiama un'orda, il morso sanguina finche non lo si chiude, chi cade si rialza dalla parte sbagliata.
## Si vince uscendo: dopo Zombie.ROUND_USCITA round si apre un'uscita. Basta che esca uno.
##
## Azioni nuove, 1 azione:
##   {type = "give", unit, target}      passa colpi al compagno accanto
##   {type = "bandage", unit, target}   target si puo tacere: la benda e per se
##                                      con = "benda", "antidoto" o "stecca" (vedi Ferite); senza, la piu urgente
##   {type = "bite", unit, target}      solo gli zombie. Puo mancare (Presa): evento "lunge" {unit, target}. "bite" dice vero = morso, falso = graffio
##   {type = "wrest", unit}             chi e afferrato si divincola: la presa torna a zero
##   {type = "smash", unit, to}         rompe la finestra verso quella casella (vedi Finestre)
##   {type = "clear", unit, to}         toglie le schegge col fucile
##   {type = "climb", unit, to}         scavalca una finestra rotta; sulle schegge ci si taglia
##   {type = "swap", unit}              gratis: passa dalla sua arma a quella trovata, e indietro (vedi Arsenale)
## "give" accetta cosa = "colpi" (di serie), "benda", "antidoto", "stecca"
##   {type = "scream", unit}            solo l'urlatore
## Eventi nuovi:
##   give {unit, target, cosa, quanti}   found_item {unit, cosa, quanti, to}; cosa "arma" o "vestito": quale, vecchia
##   bite {unit, target, damage, absorbed, parte, para, rotto}   para = l'ha fermato l'equipaggiamento
##   wound {unit, parte, tipo}   fever {unit}   swap {unit, quale}   spenta {unit, quale}  l'arma trovata e finita
##   smash {unit, from, to, stato, colpo}   clear {unit, from, to}   climb {unit, from, to}
##   scream {unit, cell}   horde {quanti, cell}   rises {unit, nuovo, to}   exit {cells}   escaped {unit, to}   calma {}

var colpi: Dictionary[int, int] = {}       # soldato -> colpi rimasti
var bende: Dictionary[int, int] = {}
var posti: Dictionary[Vector2i, String] = {}        # dove si fruga -> che posto e (Zombie.POSTI). Pieno o vuoto lo dice `casse`
var corpi: Dictionary[Vector2i, Array] = {}         # casella -> zombie a terra non ancora frugati
var antidoti: Dictionary[int, int] = {}
var nascosti: Array[Vector2i] = []                      # dove stanno gli antidoti da trovare. Nessuno lo sa finche non ci fruga
var stecche: Dictionary[int, int] = {}
var ferite: Dictionary[int, Dictionary] = {}        # soldato -> {parte: {tipo, chiusa, da, febbre}}. chiusa = fasciata; da = turni passati
var vesti: Dictionary[int, Dictionary] = {}         # soldato -> {parte: quante volte tiene ancora}
var lame: Dictionary[int, Dictionary] = {}          # soldato -> {quale, dura}. Vuoto = coltello
var fianco: Dictionary[int, Dictionary] = {}        # soldato -> {quale, colpi}: la seconda arma da fuoco
var seconda: Dictionary[int, bool] = {}             # vero = usa quella
var infetti: Dictionary[int, bool] = {}             # soldati caduti che si rialzeranno
var presa: Dictionary[int, int] = {}          # operatore -> quanto lo tengono, 1-3 (Presa)
var _stretti := {}                           # a chi e gia salita in questo turno
var salvi: Array[int] = []
var uscita: Array[Vector2i] = []
var abbattuti := 0
var ultimo_rumore := NESSUNA
var mobili: Dictionary[Vector2i, bool] = {}         # posti che riempiono la casella: non ci si puo stare sopra
var dormono: Dictionary[int, Vector3i] = {}          # morti che aspettano dietro una porta chiusa (Porte) -> quale


func _init(b: TavolaCarte, us: Array[Unit], sd: int, casse_mappa: Array, altri_posti: Dictionary) -> void:
	Battle.cani = false
	for u in us: if u.team == 0: colpi[u.id] = Zombie.COLPI; bende[u.id] = Scorte.bende(u.role); antidoti[u.id] = Scorte.antidoti(u.role); stecche[u.id] = 0; ferite[u.id] = {}; vesti[u.id] = {}; lame[u.id] = {}; fianco[u.id] = {}; seconda[u.id] = false
	super(b, us, sd, 0, casse_mappa); soglia = Zombie.ALLARME
	for c in casse_mappa: posti[c] = "cassa"
	for c: Vector2i in altri_posti: casse[c] = true; posti[c] = altri_posti[c]; if not b.is_walkable(c): mobili[c] = true
	_nasconde(); _metti_zaini(sd, posti.keys().filter(func(c: Vector2i) -> bool: return posti[c] == Bottino.VESTIARIO), posti.keys())
	mazzi[0] = mazzi[0].filter(func(id: int) -> bool: return id not in Zombie.CARTE_VIA)
	for u: UnitaCarte in living(0): u.mano.assign(u.mano.filter(func(id: int) -> bool: return id not in Zombie.CARTE_VIA))
	for i in Zombie.ALL_INIZIO: _entra(Zombie.quale(1, _rng.randi_range(1, 100)))
	_refresh_sight()


## Una partita nuova: la squadra parte dal centro della mappa, i morti sono gia fuori.
static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaZombie:
	var us: Array[Unit] = []; var via := partenza(tavola)
	for i in IN_SQUADRA: us.append(UnitaCarte.new(i, 0, ruoli[i], via[i]))
	var centro := tavola.size / 2
	for u: UnitaCarte in us: var d := u.cell - centro; u.verso = Vector2i(signi(d.x) if absi(d.x) >= absi(d.y) else 0, signi(d.y) if absi(d.y) > absi(d.x) else 0); if u.verso == Vector2i.ZERO: u.verso = Vector2i.RIGHT
	return BattagliaZombie.new(tavola, us, sd, m.casse_carte, Zombie.DOVE.get(m.nome, {}))


## Le cinque caselle libere piu vicine al centro, tutte collegate.
static func partenza(t: Board) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var passi := Cpu.distances(t, [t.size / 2] as Array[Vector2i])
	for c: Vector2i in passi: if t.is_walkable(c) and out.size() < IN_SQUADRA: out.append(c)
	return out


# --- chi e chi

func zombie(id: int) -> UnitaZombie: return get_unit(id) as UnitaZombie
func ha_colpi(u: UnitaCarte) -> bool: return u is UnitaZombie or u.arma > 0 or carica(u) > 0
func _pesca(u: UnitaCarte) -> Array[Dictionary]: return [] if u is UnitaZombie else super(u)


func apply(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a)
	for e in ev: if e.type == "shot_muto": e.type = "shot"   # con un altro nome non riempie la barra (Allarme)
	_ascoltano(ev); return ev


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	var u := _ready_unit(a.get("unit")) as UnitaCarte
	match a.get("type"):
		"give": return _passa(u, a.get("target"), a.get("cosa", "colpi"))
		"bandage": return _fascia(u, a.get("target", a.get("unit")), a.get("con", ""))
		"smash": return _sfascia(u, a.get("to"))
		"clear": return _ripulisci(u, a.get("to"))
		"climb": return _scavalca(u, a.get("to"))
		"swap": return _cambia(u)
		"bite": return _morde(u as UnitaZombie, a.get("target"))
		"wrest": return _divincola(u)
		"scream": return _urla(u as UnitaZombie)
	return super(a)


# --- colpi contati

## L'arma trovata, se e quella che ha in mano. Vuoto = usa la sua.
func in_uso(u: Unit) -> Dictionary: return Arsenale.voce(fianco[u.id].quale) if seconda.get(u.id, false) and not fianco[u.id].is_empty() and (u as UnitaCarte).arma < 1 else {}
func senza_seconda(_u: UnitaCarte) -> String: return "Nessuna seconda arma"   # scritto nello zaino
func carica(u: Unit) -> int: return fianco[u.id].colpi if not in_uso(u).is_empty() else colpi.get(u.id, 0)
func gittata(u: Unit) -> int: var a := in_uso(u); return a.gittata if not a.is_empty() else u.gittata()
func arma_in_mano(u: Unit) -> Dictionary: var a := in_uso(u); return u.imbracciata() if a.is_empty() else a


func tiro_noto(unit: Unit, target: Unit) -> Dictionary:
	if unit == null or not ha_colpi(unit as UnitaCarte): return {}
	var p := super(unit, target); var a := in_uso(unit)
	if p.is_empty() or (not a.is_empty() and not board.a_gittata(unit.cell, target.cell, a.gittata)): return {}
	p.chance = maxi(Tiro.MINIMO, p.chance - meno_mira(unit)); return p


func motivi_tiro(u: Unit, t: Unit) -> Array:
	var out := super(u, t); if meno_mira(u) > 0: out.append(["MANO CHE TREMA", -meno_mira(u)])
	return out
func percento_da(u: Unit, da: Vector2i, t: Unit) -> int: return maxi(Tiro.MINIMO, super(u, da, t) - meno_mira(u))


func _danno(u: UnitaCarte, pieno: bool) -> int: var a := in_uso(u); return super(u, pieno) if a.is_empty() else (a.danno if pieno else a.coperto)
func _a_tiro(u: Unit, c: Vector2i) -> bool: return super(u, c) and (in_uso(u).is_empty() or board.a_gittata(u.cell, c, gittata(u)))
func tiro_barile(u: UnitaCarte, c: Vector2i) -> Dictionary: return super(u, c) if u != null and carica(u) > 0 else {}
func puo_guardia(u: UnitaCarte) -> bool: return super(u) and ha_colpi(u)
func sopprimibili(u: UnitaCarte) -> Array[Unit]: return super(u) if u != null and carica(u) > 0 else [] as Array[Unit]


## Un colpo in meno. Vuota, l'arma trovata si butta e si torna alla propria.
func _consuma(u: Unit, ev: Array[Dictionary]) -> void:
	if in_uso(u).is_empty(): colpi[u.id] = maxi(0, colpi.get(u.id, 0) - 1); return
	fianco[u.id].colpi -= 1
	if fianco[u.id].colpi < 1: ev.append({type = "spenta", unit = u.id, quale = fianco[u.id].quale, seen_by = [0]}); fianco[u.id] = {}; seconda[u.id] = false


func _shoot(unit: Unit, target_id: Variant) -> Array[Dictionary]:
	var speciale := unit != null and (unit as UnitaCarte).arma > 0; var a := in_uso(unit) if unit != null else {}; var ev := super(unit, target_id)
	if ev.is_empty() or speciale: _vetri_del_tiro(ev); return ev
	var t := get_unit(target_id); _vetri_del_tiro(ev, a)
	if not a.is_empty() and a.rosa > 0: _rosa(unit, t.cell, a.rosa, ev, target_id)
	_consuma(unit, ev); return ev


func _sopprimi(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var ev := super(u, id)
	if ev.is_empty(): return ev
	_vetri(u, get_unit(id).cell, ev); _consuma(u, ev); return ev


func _spara_barile(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	var ev := super(u, to)
	if ev.is_empty(): return ev
	_vetri(u, to, ev); _consuma(u, ev); return ev


## In guardia ci si difende anche da un morto che si vedeva gia a tiro, appena fa un passo verso chi guarda (Luca, 29/12/2026).
func guardia_larga() -> bool: return true
func _fa_scattare(g: UnitaCarte, u: UnitaCarte, from: Vector2i) -> bool: return super(g, u, from) or guardia_larga() and (u.cell - g.cell).length_squared() < (from - g.cell).length_squared()


func _colpo_di_guardia(g: UnitaCarte, t: UnitaCarte, ev: Array[Dictionary], percento := Carte.GUARDIA_PERCENTO, modo := "guardia") -> void:
	if not ha_colpi(g): g.guardia = false; return
	var speciale := g.arma > 0; var a := in_uso(g); var tiro: Array[Dictionary] = []
	super(g, t, tiro, maxi(5, percento - meno_mira(g)), modo); _vetri_del_tiro(tiro, a)
	if not a.is_empty() and a.rosa > 0 and not is_over: _rosa(g, t.cell, a.rosa, tiro, t.id)
	if not speciale: _consuma(g, tiro)
	ev.append_array(tiro)


## I pallini che non sono finiti nel bersaglio: chi gli sta attaccato, se chi spara lo vede.
func _rosa(u: Unit, c: Vector2i, danno: int, ev: Array[Dictionary], preso: int) -> void:
	var morti := []
	for x: UnitaCarte in living(1):
		var d := (x.cell - c).abs()
		if x.id == preso or maxi(d.x, d.y) > 1 or x.cell == u.cell or not board.has_line_of_sight(u.cell, x.cell): continue
		var p := x.subisci(danno); ev.append({type = "hurt", unit = x.id, damage = p.vita, absorbed = p.scudo, causa = "pallini", seen_by = _chi_vede(x)})
		if not x.is_alive(): morti.append(x)
	_muoiono(morti, ev)


## Gratis, quante volte si vuole.
func puo_cambiare(u: UnitaCarte) -> bool: return _puo(u) and u.team == 0 and not fianco[u.id].is_empty()


func _cambia(u: UnitaCarte) -> Array[Dictionary]:
	if not puo_cambiare(u): return []
	seconda[u.id] = not seconda[u.id]
	return [{type = "swap", unit = u.id, quale = fianco[u.id].quale if seconda[u.id] else -1, seen_by = [0]}]


# --- da vicino

func ha_ascia(u: Unit) -> bool: return u.team == 0 and lame[u.id].get("quale", -1) == Arsenale.Arma.ASCIA
func ha_piede(u: Unit) -> bool: return u.team == 0 and lame[u.id].get("quale", -1) == Arsenale.Arma.PIEDE


func danno_lama(u: UnitaCarte, t: UnitaCarte) -> int:
	var d := Coltello.danno(u, t)
	if u.team == 0 and not lame[u.id].is_empty(): d += Arsenale.ARMI[lame[u.id].quale].danno - Coltello.DANNO
	return maxi(1, d - (Ferite.LAMA if ferite.get(u.id, {}).has(Ferite.Parte.BRACCIA) else 0))


func _coltellata(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in accoltellabili(u): return []
	var lama: Dictionary = lame.get(u.id, {}); var quale: int = lama.get("quale", -1)
	u.ap -= Coltello.COSTO; u.accoltellato = true
	var spalle := Coltello.di_sorpresa(u, t); var d := t.subisci(danno_lama(u, t))
	var ev: Array[Dictionary] = [{type = "knife", unit = u.id, target = t.id, damage = d.vita, absorbed = d.scudo, spalle = spalle, quale = quale, seen_by = [0, 1]}]
	if quale == Arsenale.Arma.MAZZA and t.is_alive(): t.soppresso = true; ev[0].stordito = true
	if lama.get("dura", 0) > 0:
		lama.dura -= 1
		if lama.dura < 1: lame[u.id] = {}; ev.append({type = "spenta", unit = u.id, quale = quale, seen_by = [0]})
	_gira(u, t.cell); _gira(t, u.cell)
	if t.is_alive(): ev.append_array(_refresh_sight())
	else: _muoiono([t], ev)
	return ev


# --- passarsi le cose

func _sacca(cosa: String) -> Dictionary[int, int]: return {colpi = colpi, benda = bende, antidoto = antidoti, stecca = stecche}[cosa]


func passabili(u: UnitaCarte, cosa := "colpi") -> Array[Unit]:
	if not _puo(u) or _sacca(cosa).get(u.id, 0) < 1: return []
	return living(0).filter(func(x: Unit) -> bool: return x != u and _accanto(u.cell, x.cell) and _posto_per(x, cosa) > 0)


## Quante altre ne puo portare: i colpi non hanno limite, bende e simili si (Scorte).
func _posto_per(x: Unit, cosa: String) -> int: return 99 if cosa == "colpi" else maxi(0, Scorte.medicine(x.role) - _sacca(cosa).get(x.id, 0))


func _passa(u: UnitaCarte, id: Variant, cosa: Variant) -> Array[Dictionary]:
	if u == null or not id is int or cosa not in ["colpi", "benda", "antidoto", "stecca"]: return []
	var x := get_unit(id)
	if x == null or x not in passabili(u, cosa): return []
	var s := _sacca(cosa); var n := mini(Zombie.COLPI_PASSATI if cosa == "colpi" else 1, s[u.id]); u.ap -= 1; s[u.id] -= n; s[x.id] += n
	return [{type = "give", unit = u.id, target = x.id, cosa = cosa, quanti = n, seen_by = [0]}]


# --- ferite e cure (Ferite)

## I morti non sanguinano.
func _ferisce(t: UnitaCarte, danno: int, ev: Array[Dictionary], dove: int) -> void: if not t is UnitaZombie: super(t, danno, ev, dove)


func meno_mira(u: Unit) -> int:
	var n := 0
	for p: int in ferite.get(u.id, {}): n += Ferite.MIRA[p]
	return n


## Caselle in meno al prossimo movimento.
func meno_passo(u: UnitaCarte) -> int:
	var f: Dictionary = ferite.get(u.id, {}); var n := 0
	if f.has(Ferite.Parte.GAMBE): n += Ferite.PASSO_ROTTA if f[Ferite.Parte.GAMBE].tipo == Ferite.Tipo.FRATTURA else Ferite.PASSO
	if f.has(Ferite.Parte.BUSTO) and u.mosse > 0: n += Ferite.FIATO
	return n


## Apre una ferita. Se quella parte e gia messa male, ci va di mezzo un'altra.
func _apre(x: UnitaCarte, parte: int, tipo: int, ev: Array[Dictionary]) -> void:
	var f := ferite[x.id]
	for k in 4: if f.has(parte): parte = (parte + 1) % 4
	f[parte] = {tipo = tipo, chiusa = false, da = 0, febbre = false}; _sangue(x)
	ev.append({type = "wound", unit = x.id, parte = parte, tipo = tipo, seen_by = [0, 1]})


## Sanguina finche ha una ferita aperta che non sia un osso.
func _sangue(x: UnitaCarte) -> void: x.sangue = Zombie.SANGUE if ferite[x.id].values().any(func(f: Dictionary) -> bool: return not f.chiusa and f.tipo != Ferite.Tipo.FRATTURA) else 0


## Le cure guariscono tutto, tranne un morso con la febbre: per quello serve l'antidoto. Il sangue lo fermano.
func _guarisce(x: UnitaCarte) -> void:
	var f := ferite[x.id]
	for p: int in f.keys(): if f[p].febbre: f[p].chiusa = true
	else: f.erase(p)
	_sangue(x)


func febbre(u: Unit) -> bool: return ferite.get(u.id, {}).values().any(func(f: Dictionary) -> bool: return f.febbre)


## Cosa puo fare u per x adesso, dalla cosa piu urgente.
func rimedi(u: UnitaCarte, x: UnitaCarte) -> Array[String]:
	var out: Array[String] = []
	if not _puo(u) or u is UnitaZombie or x == null or x is UnitaZombie or not x.is_alive() or (x != u and not _accanto(u.cell, x.cell)): return out
	var f: Array = ferite[x.id].values()
	if x.sangue > 0 and bende[u.id] > 0: out.append("benda")
	if antidoti[u.id] > 0 and f.any(func(q: Dictionary) -> bool: return q.chiusa or q.febbre): out.append("antidoto")
	if stecche[u.id] > 0 and f.any(func(q: Dictionary) -> bool: return q.tipo == Ferite.Tipo.FRATTURA): out.append("stecca")
	return out


## Chi puo aiutare adesso: se stesso, o un compagno accanto.
func fasciabili(u: UnitaCarte) -> Array[Unit]: return living(0).filter(func(x: UnitaCarte) -> bool: return not rimedi(u, x).is_empty())


func _fascia(u: UnitaCarte, id: Variant, con: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var x := get_unit(id) as UnitaCarte; var cosa := rimedi(u, x)
	if cosa.is_empty() or (con != "" and con not in cosa): return []
	if con == "": con = cosa[0]
	u.ap -= 1; _sacca(con)[u.id] -= 1; var f := ferite[x.id]; var parte := -1
	match con:
		"benda":
			for tipo in [Ferite.Tipo.MORSO, Ferite.Tipo.TAGLIO]: for p: int in f: if parte < 0 and not f[p].chiusa and f[p].tipo == tipo: parte = p
			if parte >= 0:
				if f[parte].tipo == Ferite.Tipo.TAGLIO or u.role == Unit.Role.MEDIC and not f[parte].febbre: f.erase(parte)
				else: f[parte].chiusa = true
		"antidoto":
			for p: int in f.keys(): if f[p].tipo == Ferite.Tipo.MORSO: parte = p; f.erase(p)   # tutti i morsi insieme
		"stecca":
			for p: int in f: if parte < 0 and f[p].tipo == Ferite.Tipo.FRATTURA: parte = p
			f.erase(parte)
	_sangue(x); return [{type = "bandage", unit = x.id, da = u.id, con = con, parte = parte, sporco = f.has(parte), seen_by = _chi_vede(x)}]


## Le mani del Medico ridanno vita ma non chiudono un morso: serve una benda, un kit o un dardo.
func medicabili(u: UnitaCarte) -> Array[Unit]: return super(u).filter(func(x: UnitaCarte) -> bool: return x.hp < x.max_hp)


func _medica(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var x := get_unit(id) as UnitaCarte if id is int else null; var ferita := x.sangue if x != null else 0; var ev := super(u, id)
	if not ev.is_empty(): x.sangue = ferita
	return ev


## Il dardo ferma il sangue: tagli via, morsi chiusi.
func _dardo(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var ev := super(u, id)
	if ev.is_empty(): return ev
	var f := ferite[id]
	for p: int in f.keys():
		if f[p].tipo == Ferite.Tipo.TAGLIO: f.erase(p)
		elif f[p].tipo == Ferite.Tipo.MORSO: f[p].chiusa = true
	return ev


## Il kit serve anche a chi ha la vita piena ma le ossa rotte.
func bersagli(u: UnitaCarte, id: int) -> Array[Vector2i]:
	var out := super(u, id)
	if id == Carte.Id.KIT and _puo(u): for x: UnitaCarte in living(0): if not ferite[x.id].is_empty() and x.cell not in out and _vicina(u.cell, x.cell): out.append(x.cell)
	return out


func _gioca(unit_id: Variant, pos: Variant, to: Variant) -> Array[Dictionary]:
	var ev := super(unit_id, pos, to)
	if ev.is_empty(): return ev
	for e in ev: if e.type == "heal": _guarisce(units[e.unit])
	if ev[0].type == "card" and ev[0].id in [Carte.Id.GRANATA, Carte.Id.MOLOTOV, Carte.Id.FUMOGENO]: _vetri(units[unit_id], to, ev, 1)
	return ev


# --- finestre (Finestre)

func _tz() -> TavolaZombie: return board as TavolaZombie


## Le finestre che ha accanto: casella oltre il vetro -> stato. Quelle sbarrate no: quelle si sfondano.
func finestre_vicine(u: UnitaCarte) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	if _tz() == null or not _puo(u): return out
	for d in Board.DIRS: var s := _tz().finestra(u.cell, u.cell + d); if s >= 0 and _tz().barricata(u.cell, u.cell + d).is_empty(): out[u.cell + d] = s
	return out


func fragili(u: UnitaCarte) -> Array[Vector2i]: return _con_stato(u, func(s: int) -> bool: return not Finestre.aperta(s))
func ripulibili(u: UnitaCarte) -> Array[Vector2i]: return [] as Array[Vector2i] if u is UnitaZombie else _con_stato(u, func(s: int) -> bool: return s == Finestre.Stato.SCHEGGE)


func scavalcabili(u: UnitaCarte) -> Array[Vector2i]:
	var f: Dictionary = ferite.get(u.id, {}).get(Ferite.Parte.GAMBE, {}) if u != null else {}
	if f.get("tipo", -1) == Ferite.Tipo.FRATTURA: return []
	return _con_stato(u, Finestre.aperta).filter(func(c: Vector2i) -> bool: return board.is_walkable(c) and not _is_occupied(c))


func _con_stato(u: UnitaCarte, buono: Callable) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var f := finestre_vicine(u)
	for c in f: if buono.call(f[c]): out.append(c)
	return out


## Il soldato la sfonda col calcio del fucile in un colpo, i morti a manate in due. Il piede di porco si porta via anche le schegge.
func _sfascia(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in fragili(u): return []
	u.ap -= 1; var k := _tz()._edge(u.cell, to); var s: int = Finestre.Stato.SCHEGGE
	if u is UnitaZombie: s = _tz().finestre[k] + 1
	elif lame[u.id].get("quale", -1) == Arsenale.Arma.PIEDE: s = Finestre.Stato.PULITA
	_tz().finestre[k] = s; var ev: Array[Dictionary] = [{type = "smash", unit = u.id, from = u.cell, to = to, stato = s, seen_by = [0, 1]}]
	if u.team == 0: _baccano(Finestre.ALLARME, ev)
	return ev


func _ripulisci(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in ripulibili(u): return []
	u.ap -= 1; _tz().finestre[_tz()._edge(u.cell, to)] = Finestre.Stato.PULITA
	return [{type = "clear", unit = u.id, from = u.cell, to = to, seen_by = [0, 1]}]


## Dall'altra parte. Un morto che striscia sulle schegge se le porta via con la pancia, e finisce li il suo turno; i corridori no, loro saltano.
func _scavalca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in scavalcabili(u): return []
	var k := _tz()._edge(u.cell, to); var schegge: bool = _tz().finestre[k] == Finestre.Stato.SCHEGGE; var from := u.cell
	u.ap -= 1; u.attorno = false; _gira_passo(u, from, to); u.cell = to; var visto := _chi_vede(u); var vista := _refresh_sight()
	for t in _chi_vede(u): if t not in visto: visto.append(t)
	var ev: Array[Dictionary] = [{type = "climb", unit = u.id, from = from, to = to, seen_by = visto}]; ev.append_array(vista)
	if u is UnitaZombie:
		if schegge: _tz().finestre[k] = Finestre.Stato.PULITA
		if (u as UnitaZombie).tipo != Zombie.Tipo.CORRIDORE: u.ap = 0
	elif schegge and _rng.randi_range(1, 100) <= Finestre.TAGLIO:
		if _para(u, Ferite.Parte.BRACCIA, ev).is_empty(): _apre(u, Ferite.Parte.BRACCIA, Ferite.Tipo.TAGLIO, ev)
	_passo(u, from, ev)
	if u.is_alive() and not is_over: ev.append_array(_scopri(u))
	return ev


## Un colpo che passa da una finestra intera la rompe. Il vetro si vede cadere prima del tiro.
func _vetri(u: Unit, c: Vector2i, ev: Array[Dictionary], dove := 0) -> void:
	if _tz() == null: return
	for k in _tz().finestre_tra(u.cell, c):
		if Finestre.aperta(_tz().finestre[k]): continue
		var l := TavolaZombie.lati(k); _tz().finestre[k] = Finestre.Stato.SCHEGGE
		if (l[0] - u.cell).length_squared() > (l[1] - u.cell).length_squared(): l.reverse()
		ev.insert(dove, {type = "smash", unit = u.id, from = l[0], to = l[1], stato = Finestre.Stato.SCHEGGE, colpo = true, seen_by = [0, 1]})


## Lo stesso, per chi ha appena sparato: a = l'arma trovata che ha usato. Quella muta non riempie la barra.
func _vetri_del_tiro(ev: Array[Dictionary], a := {}) -> void:
	for i in range(ev.size() - 1, -1, -1):
		if ev[i].type != "shot": continue
		var e := ev[i]
		if not a.is_empty():
			e.quale = Arsenale.quale_di(a)
			if a.get("muta", e.quale == Arsenale.Arma.SILENZIATA): e.type = "shot_muto"; e.muto = true
		_vetri(units[e.unit], units[e.target].cell, ev, i)


func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var zona := area_granata(centro); var ev := super(centro)
	if _tz() == null: return ev
	for k in _tz().finestre:
		var l := TavolaZombie.lati(k)
		if Finestre.aperta(_tz().finestre[k]) or not (l[0] in zona or l[1] in zona): continue
		_tz().finestre[k] = Finestre.Stato.SCHEGGE; ev.append({type = "smash", unit = -1, from = l[0], to = l[1], stato = Finestre.Stato.SCHEGGE, colpo = true, seen_by = [0, 1]})
	return ev


# --- porte (Porte)

## Aspetta fermo dietro la sua porta: non lo svegliano i rumori, solo la porta che si apre, una ferita o qualcuno che vede dal vetro.
func addormenta(c: Vector2i, porta: Vector3i) -> void: if board.is_walkable(c) and not _is_occupied(c): dormono[_nuovo(Zombie.Tipo.VAGANTE, c).id] = porta


func dorme(z: UnitaZombie) -> bool:
	if not dormono.has(z.id): return false
	if Porte.chiusa(_tav().porte[dormono[z.id]].stato) and z.hp == z.max_hp and vede_chi(z) == null: return true
	dormono.erase(z.id); return false


func svegli() -> int: return living(1).size() if dormono.is_empty() else living(1).filter(func(z: UnitaZombie) -> bool: return not dorme(z)).size()


## A calci si riempie la barra dell'allarme. Chi dormiva di la sa subito dove andare.
func _apre_porta(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	var ev := super(u, to)
	if ev.is_empty(): return ev
	for id: int in dormono.keys(): if dormono[id] == board._edge(u.cell, to): dormono.erase(id); zombie(id).meta = u.cell
	if ev[0].calcio and u.team == 0: _baccano(Porte.ALLARME, ev)
	return ev


## Un buco in una delle stanze vale una porta aperta: chi dormiva dentro si sveglia.
func _muro_giu(x: Dictionary) -> void:
	for id: int in dormono.keys(): if Porte.stanza(zombie(id).cell) in [Porte.stanza(x.a), Porte.stanza(x.b)]: dormono.erase(id); zombie(id).meta = x.a


# --- frugare

## Scaffali e farmaci delle corsie stanno sul bordo della casella: si frugano stando li. Se invece il mobile la riempie (Presidio), si apre da accanto come una cassa.
func _scaffale(c: Vector2i) -> bool: return posti.get(c, "") == "scaffale" and not mobili.has(c)


## Tutto quello che si puo aprire da qui. La mano piena non ferma nessuno: si cercano anche colpi e bende.
func casse_vicine(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not _puo(u) or u is UnitaZombie: return out
	for c in casse:
		if not casse[c]: continue
		if c == u.cell or (not _scaffale(c) and _accanto(u.cell, c) and not _is_occupied(c)): out.append(c)
	return out


## Gli antidoti della partita: il primo tra i farmaci, se ci sono, gli altri dove capita. Mai due nello stesso posto.
func _nasconde() -> void:
	var medici := posti.keys().filter(func(c: Vector2i) -> bool: return posti[c] == "farmacia"); var altri := posti.keys().filter(func(c: Vector2i) -> bool: return posti[c] != "farmacia")
	var q: Array = Scorte.ANTIDOTI_TANTI if medici.size() >= Scorte.MAPPA_MEDICA else Scorte.ANTIDOTI_POCHI
	for i in _rng.randi_range(q[0], q[1]):
		var da_: Array = medici if (i == 0 or altri.is_empty()) and not medici.is_empty() else altri
		if da_.is_empty(): return
		nascosti.append(da_.pop_at(_rng.randi_range(0, da_.size() - 1)))


func _cerca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in casse_vicine(u): return []
	u.ap -= 1; casse[to] = false; vuote_note[0][to] = true   # chi ci ha messo le mani lo sa, anche nel fumo
	var ev: Array[Dictionary] = [{type = "search", unit = u.id, to = to, posto = posti[to], seen_by = _chi_vede(u)}]
	if to in nascosti: nascosti.erase(to); _prende(u, "antidoto", 1, to, ev)
	else: _trova(u, posti[to], to, ev)
	ev.append_array(_refresh_sight()); return ev


func _trova(u: UnitaCarte, posto_: String, to: Vector2i, ev: Array[Dictionary]) -> void:
	var r := Zombie.pesca(posto_, _rng.randi_range(1, 100))
	if r == Zombie.Roba.VESTITO and vesti[u.id].size() == 4 and vesti[u.id].values().min() == Arsenale.TIENE: r = Zombie.Roba.BENDA   # ha gia tutto, e nuovo
	if (r == Zombie.Roba.CARTA and u.mano.size() >= Carte.MANO_MASSIMA) or (r == Zombie.Roba.CURA and u.mano.size() >= Carte.MANO_MASSIMA and not Zaino.ci_sta(u, Carte.Id.KIT)): r = Zombie.Roba.BENDA   # non ci sta: prende una benda
	match r:
		Zombie.Roba.COLPI: _prende(u, "colpi", Zombie.COLPI_TROVATI, to, ev)
		Zombie.Roba.BENDA: _prende(u, "benda", 1, to, ev)
		Zombie.Roba.STECCA: _prende(u, "stecca", 1, to, ev)
		Zombie.Roba.VESTITO: _veste(u, to, ev)
		Zombie.Roba.ARMA: _arma(u, to, ev)
		Zombie.Roba.CURA: u.mano.append(Carte.Id.KIT); ev.append({type = "drew", team = 0, unit = u.id, id = Carte.Id.KIT, seen_by = [0]})
		Zombie.Roba.CARTA:
			var c := _pesca(u); ev.append_array(c)
			if c.is_empty(): _prende(u, "benda", 1, to, ev)
		_: ev.append({type = "found_item", unit = u.id, cosa = "niente", quanti = 0, to = to, seen_by = [0]})


## Quello che non gli sta in tasca va al compagno che ne ha meno. Se sono tutti pieni, al suo posto ci sono colpi.
func _prende(u: UnitaCarte, cosa: String, n: int, to: Vector2i, ev: Array[Dictionary]) -> void:
	var suoi := mini(n, _posto_per(u, cosa))
	if suoi > 0: _sacca(cosa)[u.id] += suoi; ev.append({type = "found_item", unit = u.id, cosa = cosa, quanti = suoi, to = to, seen_by = [0]})
	if suoi == n: return
	var x: UnitaCarte = null
	for y: UnitaCarte in living(0): if _posto_per(y, cosa) > 0 and (x == null or _sacca(cosa)[y.id] < _sacca(cosa)[x.id]): x = y
	if x != null: _prende(x, cosa, n - suoi, to, ev)
	else: _prende(u, "colpi", n - suoi, to, ev)


## Un pezzo che gli manca, a caso. Se li ha tutti, cambia il piu consumato.
func _veste(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var v := vesti[u.id]; var manca := range(4).filter(func(p: int) -> bool: return not v.has(p)); var parte := 0
	if not manca.is_empty(): parte = manca[_rng.randi_range(0, manca.size() - 1)]
	else: for p: int in v: if v[p] < v[parte]: parte = p
	v[parte] = Arsenale.TIENE; ev.append({type = "found_item", unit = u.id, cosa = "vestito", quale = parte, quanti = 1, to = to, seen_by = [0]})


## Prima il genere che gli manca. Se ha gia tutte e due, colpi per quella da fuoco.
func _arma(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var scelte := []
	if lame[u.id].is_empty(): scelte.append_array(Arsenale.di(true))
	if fianco[u.id].is_empty(): scelte.append_array(Arsenale.di(false))
	var q: int = fianco[u.id].quale if scelte.is_empty() else Arsenale.pesca(_rng.randi_range(0, 9999), scelte)
	if scelte.is_empty(): fianco[u.id].colpi += Arsenale.COLPI_IN_PIU
	elif Arsenale.ARMI[q].vicino: lame[u.id] = {quale = q, dura = Arsenale.ARMI[q].dura}
	else: fianco[u.id] = {quale = q, colpi = Arsenale.ARMI[q].colpi}
	ev.append({type = "found_item", unit = u.id, cosa = "arma", quale = q, vecchia = scelte.is_empty(), quanti = Arsenale.COLPI_IN_PIU if scelte.is_empty() else 1, to = to, seen_by = [0]})


## Zaini dei compagni e cadaveri.
func frugabili(u: UnitaCarte) -> Array[Vector2i]:
	var out := super(u)
	if not _puo(u) or u is UnitaZombie: return out
	for c in corpi: if c not in out and _vicina(u.cell, c) and (c == u.cell or not _is_occupied(c)): out.append(c)
	return out


func _fruga(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in frugabili(u): return []
	if not corpi.has(to): return super(u, to)
	u.ap -= 1; var z := zombie(corpi[to].pop_back())
	if corpi[to].is_empty(): corpi.erase(to)
	var ev: Array[Dictionary] = [{type = "loot", unit = u.id, to = to, corpo = z.id, seen_by = _chi_vede(u)}]
	if z.tasche.is_empty(): _trova(u, "corpo", to, ev)
	else:
		for cosa: String in z.tasche: if z.tasche[cosa] > 0: _prende(u, cosa, z.tasche[cosa], to, ev)
		if ev.size() < 2: ev.append({type = "found_item", unit = u.id, cosa = "niente", quanti = 0, to = to, seen_by = [0]})
	return ev


## Qui nessuno paracaduta niente: l'allarme pieno chiama i morti (_end_turn), e a tempo non arriva piu nulla.
func _rifornisci() -> Array[Dictionary]: return []


# --- i morti

func passo_di(u: UnitaCarte) -> int: return maxi(1, u.passo() - meno_passo(u) - (Presa.FRENO if afferrato(u) else 0))
func corsa_di(u: UnitaCarte) -> int: return 0 if ferite.get(u.id, {}).has(Ferite.Parte.GAMBE) or afferrato(u) else super(u)   # con la gamba andata, o con un morto attaccato, non si corre
func fatica_di(u: UnitaCarte) -> int: return 2 if febbre(u) or ferite.get(u.id, {}).has(Ferite.Parte.BUSTO) else 1   # col busto aperto o la febbre il fiato finisce subito


func reachable(unit: Unit) -> Dictionary[Vector2i, Vector2i]:
	if not unit is UnitaZombie:
		return super(unit)
	var chiuse: Dictionary[Vector2i, bool] = {}
	for x in living(1) + visible_enemies(1): if x != unit: chiuse[x.cell] = true
	return board.reachable(unit.cell, Zombie.TIPI[(unit as UnitaZombie).tipo].passo, chiuse)


func _move(unit: Unit, to: Variant) -> Array[Dictionary]:
	if unit is UnitaZombie and not Zombie.TIPI[(unit as UnitaZombie).tipo].baccano: (unit as UnitaCarte).mosse = 0   # i vaganti non li senti arrivare
	var z := unit as UnitaZombie; var vita := z.hp if z != null else 0; var via: Dictionary[Vector2i, Vector2i] = {}
	if z != null: via = reachable(z)
	var ev := super(unit, to)
	if z != null and not ev.is_empty() and via.has(to): var q := Andatura.curve_di(via, to); z.corsi += q[0]; z.curve += q[1]; z.scomposto = z.scomposto or z.hp < vita
	return ev if unit == null or unit.team != 0 or not vesti[unit.id].has(Ferite.Parte.GAMBE) else ev.filter(func(e: Dictionary) -> bool: return e.type != "noise" or e.unit != unit.id or e.get("sparo", false))   # con gli stivali buoni si corre zitti


## I morti non guardano dove mettono i piedi, e l'arma speciale non sanno cosa sia.
func _scopri(u: UnitaCarte) -> Array[Dictionary]: return [] if u is UnitaZombie else super(u)
func _raccogli(u: UnitaCarte, ev: Array[Dictionary]) -> void: if not u is UnitaZombie: super(u, ev)


func mordibili(z: UnitaZombie) -> Array[Unit]:
	if z == null or not _puo(z) or z.accoltellato or Zombie.TIPI[z.tipo].morso < 1: return []
	return living(0).filter(func(x: Unit) -> bool: return _vicina(z.cell, x.cell))


func _morde(z: UnitaZombie, id: Variant) -> Array[Dictionary]:
	if z == null or not id is int: return []
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in mordibili(z): return []
	z.ap -= 1; z.accoltellato = true
	if _manca(z, t): return _a_vuoto(z, t)
	var parte := Ferite.dove(_rng.randi_range(1, 100)); var coda: Array[Dictionary] = []
	var para := _para(t, parte, coda); var d := t.subisci(maxi(0, Zombie.TIPI[z.tipo].morso - (Arsenale.DIFESA if not para.is_empty() else 0)))
	var ev: Array[Dictionary] = [{type = "bite", unit = z.id, target = t.id, damage = d.vita, absorbed = d.scudo, parte = parte, para = not para.is_empty(), vero = false, seen_by = [0, 1]}]
	if para.is_empty():
		var vero := _affonda(t)
		var travolge := z.tipo == Zombie.Tipo.CORRIDORE and (Presa.spenta or (not vero and Presa.lanciato(z))) and _rng.randi_range(1, 100) <= Ferite.TRAVOLGE
		ev[0].travolge = travolge; ev[0].vero = vero and not travolge
		if travolge or vero: _apre(t, parte, Ferite.Tipo.FRATTURA if travolge else Ferite.Tipo.MORSO, ev)
	ev.append_array(coda); _gira(z, t.cell); _gira(t, z.cell)
	if t.is_alive(): ev.append_array(_refresh_sight())
	else: infetti[t.id] = true; _muoiono([t], ev)
	return ev



# --- la presa (Presa): chi ti resta addosso ti morde davvero

## Chi lo sta tenendo: un morto accanto che morde e non e stordito.
func addosso_a(u: Unit) -> Array[UnitaZombie]:
	var out: Array[UnitaZombie] = []
	for x in living(1):
		var z := x as UnitaZombie
		if z != null and Zombie.TIPI[z.tipo].morso > 0 and not z.finge and not z.stordito and not z.soppresso and _vicina(z.cell, u.cell) and not dorme(z): out.append(z)
	return out


func _bloccato(u: Unit) -> bool: return afferrato(u)
func afferrato(u: Unit) -> bool: return presa.get(u.id, 0) >= Presa.TIENE and u.is_alive() and not addosso_a(u).is_empty()


## Quanto ha da cento di prenderlo, se ci prova adesso.
func contatto(z: UnitaZombie, t: Unit) -> int: return Presa.contatto(z, _vicina(z.inizio, t.cell), addosso_a(t).filter(func(x: UnitaZombie) -> bool: return x != z).size())


func _manca(z: UnitaZombie, t: UnitaCarte) -> bool: return not Presa.spenta and _rng.randi_range(1, 100) > contatto(z, t)


func _a_vuoto(z: UnitaZombie, t: UnitaCarte) -> Array[Dictionary]:
	_gira(z, t.cell); _gira(t, z.cell)
	var ev: Array[Dictionary] = [{type = "lunge", unit = z.id, target = t.id, seen_by = [0, 1]}]; ev.append_array(_refresh_sight()); return ev


## Un colpo passato: la presa sale, una volta sola a turno.
func _stringe(t: UnitaCarte) -> void:
	if not Presa.spenta and not _stretti.has(t.id): _stretti[t.id] = true; presa[t.id] = mini(Presa.PIENA, presa.get(t.id, 0) + 1)


## E poi il dado: true = morso vero, false = graffio.
func _affonda(t: UnitaCarte) -> bool:
	if Presa.spenta: return true
	_stringe(t); return _rng.randi_range(1, 100) <= Presa.MORSO[presa[t.id]]


func _divincola(u: UnitaCarte) -> Array[Dictionary]:
	if u == null or u is UnitaZombie or not _puo(u) or not afferrato(u): return []
	u.ap -= 1; presa.erase(u.id); return [{type = "wrest", unit = u.id, seen_by = [0, 1]}]


## Comincia il turno dei morti: chi non ha piu nessuno addosso si libera, un po' alla volta o tutto insieme se e lontano.
func _allenta() -> void:
	_stretti.clear()
	for id: int in presa.keys():
		var u := get_unit(id)
		if not u.is_alive(): presa.erase(id); continue
		if not addosso_a(u).is_empty(): continue
		var vicino := living(1).any(func(z: Unit) -> bool: return maxi(absi(z.cell.x - u.cell.x), absi(z.cell.y - u.cell.y)) < Presa.LONTANO)
		if vicino and presa[id] > 1: presa[id] -= 1
		else: presa.erase(id)


## L'equipaggiamento su quella parte ferma il colpo e si consuma. Vuoto = non c'era niente.
func _para(x: UnitaCarte, parte: int, ev: Array[Dictionary]) -> Dictionary:
	var v := vesti[x.id]
	if not v.has(parte): return {}
	v[parte] -= 1; var rotto: bool = v[parte] < 1
	if rotto: v.erase(parte)
	var e := {type = "para", unit = x.id, parte = parte, rotto = rotto, seen_by = [0]}; ev.append(e); return e


## Il soldato piu vicino che questo zombie ha davanti agli occhi. null = non vede nessuno.
func vede_chi(z: UnitaZombie) -> Unit:
	var meglio: Unit = null
	for x in living(0): if vede(z, x.cell) and (meglio == null or (x.cell - z.cell).length_squared() < (meglio.cell - z.cell).length_squared()): meglio = x
	return meglio


func _urla(z: UnitaZombie) -> Array[Dictionary]:
	if z == null or z.tipo != Zombie.Tipo.URLATORE or z.has_shot: return []
	var chi := vede_chi(z)
	if chi == null: return []
	z.ap -= 1; z.has_shot = true; var ev: Array[Dictionary] = [{type = "scream", unit = z.id, cell = chi.cell, seen_by = [0, 1]}]
	_baccano(Zombie.URLO_ALLARME, ev); return ev


## Riempie la barra di quello che Allarme non conosce.
func _baccano(n: int, ev: Array[Dictionary]) -> void:
	var piena := allarme >= soglia; allarme = mini(soglia, allarme + n)
	if not piena and allarme >= soglia: ev.append({type = "alarm", seen_by = [0, 1]})


## Ogni rumore di questa azione arriva a chi e abbastanza vicino. Vale l'ultimo.
func _ascoltano(ev: Array[Dictionary]) -> void:
	for e in ev:
		var c := NESSUNA; var raggio := 0
		match e.type:
			"shot", "suppress", "barrel": if not e.get("muto", false): c = units[e.unit].cell; raggio = Zombie.SENTE_SPARO
			"smash": c = e.to; raggio = Finestre.SENTE
			"battente": if e.calcio: c = e.from; raggio = Porte.SENTE
			"boom": c = e.to; raggio = Zombie.SENTE_SCOPPIO
			"varco": c = e.from; raggio = Cariche.SENTE
			"ascia": c = e.to; raggio = Legno.SENTE
			"card": if e.id == Carte.Id.GRANATA: c = e.to; raggio = Zombie.SENTE_SCOPPIO
			"trap": if e.tipo == Carte.Id.CLAYMORE: c = e.to; raggio = Zombie.SENTE_SCOPPIO
			"noise": if units[e.unit].team == 0 and not e.get("sparo", false): c = e.cell; raggio = Zombie.SENTE_PASSI
			"scream": c = e.cell; raggio = Zombie.SENTE_URLO
		if raggio < 1: continue
		ultimo_rumore = c
		for z: UnitaZombie in living(1): if (z.cell - c).length_squared() <= raggio * raggio: z.meta = c


# --- entrano, cadono, si rialzano

## Bordi della mappa da cui possono entrare: lontani dai soldati e non sotto i loro occhi. Sorvegliarli tutti non basta a fermarli.
func ingressi() -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var visti: Array[Vector2i] = []; var miei := living(0)
	for y in board.size.y: for x in board.size.x:
		var c := Vector2i(x, y)
		if (x > 0 and y > 0 and x < board.size.x - 1 and y < board.size.y - 1) or not board.is_walkable(c) or _is_occupied(c) or Porte.in_stanza(_tav(), c): continue
		var d := 9999
		for u in miei: d = mini(d, (u.cell - c).length_squared())
		if d < Zombie.LONTANI ** 2: continue
		if not _vede(0, c): out.append(c)
		elif d >= Zombie.LONTANI_VISTI ** 2: visti.append(c)
	return visti if out.is_empty() else out


func _nuovo(tipo: Zombie.Tipo, c: Vector2i) -> UnitaZombie:
	var z := UnitaZombie.new(units.size(), tipo, c); units.append(z); var d := board.size / 2 - c
	z.verso = Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	if z.verso == Vector2i.ZERO: z.verso = Vector2i.RIGHT
	return z


## verso: dove si dirige appena entrato. Senza, va a curiosare in un posto a caso.
func _entra(tipo: Zombie.Tipo, meta := NESSUNA) -> bool:
	var dove := ingressi()
	if dove.is_empty() or svegli() >= Zombie.MASSIMI: return false
	var z := _nuovo(tipo, dove[_rng.randi_range(0, dove.size() - 1)]); z.meta = meta if meta != NESSUNA else _fiuta(); return true


## Chi entra senza un rumore da seguire: o sente l'odore di qualcuno, o va a curiosare.
func _fiuta() -> Vector2i:
	var miei := living(0)
	return posto_a_caso() if miei.is_empty() or _rng.randi_range(1, 100) > Zombie.FIUTO else miei[_rng.randi_range(0, miei.size() - 1)].cell


func posto_a_caso() -> Vector2i:
	var p := posti.keys().filter(func(c: Vector2i) -> bool: return not Porte.in_stanza(_tav(), c)); return board.size / 2 if p.is_empty() else p[_rng.randi_range(0, p.size() - 1)]


func _cade(x: UnitaCarte) -> void:
	if x is UnitaZombie:
		super(x); x.a_terra = 0; abbattuti += 1
		if not corpi.has(x.cell): corpi[x.cell] = []
		corpi[x.cell].append(x.id); return
	var morso := infetti.has(x.id) or ferite[x.id].values().any(func(f: Dictionary) -> bool: return f.tipo == Ferite.Tipo.MORSO); super(x); _guarisce(x)
	if morso: infetti[x.id] = true; x.a_terra = Zombie.RIALZA + (1 if current_team == 0 else 0)   # anche l'ultimo medico, che nessuno puo salvare


func _rianima(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var ev := super(u, id)
	if not ev.is_empty(): infetti.erase(id)
	return ev


## Il suo tempo e finito: si rialza, ma non e piu lui. In tasca ha ancora le sue cose.
func _rialza(x: UnitaCarte, ev: Array[Dictionary]) -> void:
	infetti.erase(x.id); var c := x.cell
	if _is_occupied(c):
		for q: Vector2i in Cpu.distances(board, [c] as Array[Vector2i]): if not _is_occupied(q): c = q; break
	var z := _nuovo(Zombie.Tipo.VAGANTE, c); z.era = x.role; z.verso = x.verso; z.tasche = {}
	for cosa in ["colpi", "benda", "antidoto", "stecca"]: z.tasche[cosa] = _sacca(cosa)[x.id]; _sacca(cosa)[x.id] = 0
	ev.append({type = "rises", unit = x.id, nuovo = z.id, to = c, seen_by = [0, 1]})


# --- turno, uscita, fine

func _end_turn() -> Array[Dictionary]:
	var piena := allarme >= soglia; var ev := super()
	if is_over: return ev
	for id: int in infetti.keys(): if not units[id].is_alive() and (units[id] as UnitaCarte).a_terra < 1: _rialza(units[id], ev)
	if current_team == 1:
		_allenta(); var prima := units.size()
		if piena:
			for t in 2: for i in Zombie.ORDA[t]: _entra([Zombie.Tipo.VAGANTE, Zombie.Tipo.CORRIDORE][t], ultimo_rumore)
			ev.append({type = "horde", quanti = units.size() - prima, cell = ultimo_rumore, seen_by = [0, 1]})
		for i in Zombie.arrivi(round_number): _entra(Zombie.quale(round_number, _rng.randi_range(1, 100)))
		for i in range(prima, units.size()): _entra_in_turno(units[i])
	else:
		for u: UnitaCarte in living(0): _infetta(u, ev)
		if round_number == Zombie.ROUND_USCITA + 1: _apri(ev)
	ev.append_array(_refresh_sight()); return ev


## Un morso non curato, turno dopo turno. Con la febbre si ha un'azione in meno, finche non arriva l'antidoto.
func _infetta(u: UnitaCarte, ev: Array[Dictionary]) -> void:
	for f: Dictionary in ferite[u.id].values():
		if f.tipo != Ferite.Tipo.MORSO: continue
		f.da += 1
		if f.da >= Ferite.FEBBRE_DOPO and not f.febbre: f.febbre = true; ev.append({type = "fever", unit = u.id, seen_by = [0]})
	if febbre(u): u.ap = maxi(0, u.ap - 1)


## L'uscita si apre lontano: bisogna attraversare la mappa. Tre caselle in fila sul bordo.
func _apri(ev: Array[Dictionary]) -> void:
	var miei: Array[Vector2i] = []; for u in living(0): miei.append(u.cell)
	var passi := Cpu.distances(board, miei); var buone := []; var lontane := 0; var da_: int = Zombie.USCITA_PASSI[0]; var a_: int = Zombie.USCITA_PASSI[1]
	for lato_ in 4:
		var su := Vector2i.DOWN if lato_ < 2 else Vector2i.RIGHT; var da: Vector2i = [Vector2i.ZERO, Vector2i(board.size.x - 1, 0), Vector2i.ZERO, Vector2i(0, board.size.y - 1)][lato_]
		for i in (board.size.y if lato_ < 2 else board.size.x) - Zombie.USCITA_LARGA + 1:
			var fila: Array[Vector2i] = []
			for k in Zombie.USCITA_LARGA: var c := da + su * (i + k); if passi.has(c) and board.is_walkable(c) and not Porte.in_stanza(_tav(), c): fila.append(c)
			if fila.size() < Zombie.USCITA_LARGA: continue
			var d: int = fila.map(func(c: Vector2i) -> int: return passi[c]).min(); lontane = maxi(lontane, d); buone.append([d, fila])
	if buone.is_empty(): return
	var giuste := buone.filter(func(b: Array) -> bool: return b[0] >= da_ and b[0] <= a_)
	buone = giuste if not giuste.is_empty() else buone.filter(func(b: Array) -> bool: return b[0] == lontane)
	uscita.assign(buone[_rng.randi_range(0, buone.size() - 1)][1]); ev.append({type = "exit", cells = uscita.duplicate(), seen_by = [0, 1]})


## Chi mette piede sull'uscita e salvo e non si tocca piu.
func _passo(u: UnitaCarte, from: Vector2i, ev: Array[Dictionary]) -> bool:
	var avanti := super(u, from, ev)
	if u.team != 0 or not u.is_alive() or u.cell not in uscita: return avanti
	salvi.append(u.id); ev.append({type = "escaped", unit = u.id, to = u.cell, vita = u.hp, seen_by = [0, 1]})
	u.hp = 0; u.a_terra = 0; u.sangue = 0; u.guardia = false; u.cell = NESSUNA
	ev.append_array(_refresh_sight())
	if living(0).is_empty(): ev.append(_finish(0))
	return false


## Finire i morti non chiude la notte: ne arrivano altri. Finisce quando in mappa non c'e piu nessuno dei nostri.
func _finish(t: int) -> Dictionary:
	if not living(0).is_empty() and round_number < ROUND_MASSIMI: return {type = "calma", seen_by = []}
	return super(0 if not salvi.is_empty() else 1)

class_name BattagliaEstrazione
extends BattagliaVetri
## Le regole dell'ESTRAZIONE, sopra a quelle di sempre: tiri, ripari, ferite, barili e porte sbarrate non cambiano. Dati e numeri: Estrazione.
## Qui: operatori senza mosse speciali, zaini che partono vuoti o con la roba dell'armadio, bottino deciso dal mobile, chiave, uscite, nemici che aspettano.
## Azioni nuove, 1 azione dell'operatore:
##   {type = "search", unit, to}     come sempre; sul mobile della storia prende la chiave e apre le uscite
##   {type = "estrai", unit}         su un'uscita aperta: esce, vivo, con quello che ha addosso
## Eventi nuovi:
##   chiave {unit, to}   estratto {unit, uscita}   sveglia {chi}   pulito {}
## Colpi contati come nelle altre modalita: la pistola non finisce mai, il fucile parte con Estrazione.COLPI e gli altri si trovano nelle casse militari. I colpi si raccolgono anche senza fucile.
## Due armi buone a testa: i fucili stanno in armamento e altra, la pistola nella fondina (pistola). Chi non ha fucili ha le pistole al loro posto.
## La partita finisce quando dentro non c'e piu nessuno dei nostri: vinta se almeno uno e uscito.

var storia := {}
var chiave := false                                     # presa: le uscite sono aperte per tutti
var svegli: Dictionary[int, bool] = {}                  # nemici che hanno smesso di aspettare
var _dado_e := RandomNumberGenerator.new()
var _vuoto := false                                     # nemici finiti, gia detto


## equip: uno per operatore, {arma, altra, roba} come li prepara l'Armadio; dal Covo del Bottino anche doti, i potenziamenti del mercato nero (Covo.MODIFICHE). Vuoto = pistola di servizio e basta.
static func crea(b: Board, partenze: Array, seme: int, quale_storia: String, equip: Array = []) -> BattagliaEstrazione:
	var st := Estrazione.storia(quale_storia); Estrazione.usa(st.get("luogo", "uffici")); var us: Array[Unit] = []
	for i in Battle.IN_SQUADRA:
		var u := UnitaEstrazione.new(i, 0, Estrazione.ASPETTI[i], partenze[i]); var e: Dictionary = equip[i] if i < equip.size() else {}
		_veste(u, [e.get("arma", ""), e.get("altra", "")]); u.mano.assign(e.get("roba", [])); u.doti = (e.get("doti", {}) as Dictionary).duplicate(); u.max_hp += u.doti.get("vita", 0); u.hp = u.max_hp; us.append(u)
	for n in Estrazione.NEMICI:
		var u := UnitaEstrazione.new(us.size(), 1, n.ruolo, n.cella, Rapine.qui.VITA_NEMICO if Rapine.e_un_colpo(Estrazione.luogo) else Estrazione.NEMICO_VITA); _veste(u, [n.arma]); u.modo = n.modo; u.gruppo = n.gruppo; u.mano.assign(n.tasche); us.append(u)
	if Rapine.e_un_colpo(Estrazione.luogo): us.append_array(BattagliaBanca.rinforzi(us.size()))
	Vista.schiera(us)
	for i in Estrazione.NEMICI.size(): (us[Battle.IN_SQUADRA + i] as UnitaCarte).verso = Estrazione.NEMICI[i].verso
	var t := MappaEstrazione.chiudi(b)
	return BattagliaBanca.new(t, us, seme, BattagliaBanca.scegli(st, seme)) if Rapine.e_un_colpo(Estrazione.luogo) else BattagliaEstrazione.new(t, us, seme, st)


## Torretta e adrenalina delle altre modalita finiscono nel mazzo o al posto di una carta in mano. Qui il mazzo non c'e e le tasche vengono dall'armadio: non si tocca niente.
func _mescola_dentro(_t: int, _id: int) -> void: pass


## Le armi al posto giusto: in mano il primo fucile, l'altro sulla schiena, la pistola nella fondina.
static func _veste(u: UnitaCarte, armi: Array) -> void:
	var buone := armi.filter(Armadio.si_tiene); var lunghe := buone.filter(Munizioni.lunga); var corte := buone.filter(func(n: String) -> bool: return not Munizioni.lunga(n)); var prime := lunghe if not lunghe.is_empty() else corte
	u.armamento = prime[0] if not prime.is_empty() else Estrazione.SERVIZIO; u.altra = prime[1] if prime.size() > 1 else ""
	u.pistola = "" if lunghe.is_empty() else (corte[0] if not corte.is_empty() else Estrazione.SERVIZIO)


## Quelle che valgono qualcosa, prima quella che porta in mano. La pistola di servizio non conta.
static func armi_buone(u: UnitaCarte) -> Array: return [u.armamento, u.altra, u.pistola].filter(Armadio.si_tiene)


func _init(b: TavolaCarte, us: Array[Unit], sd: int, s: Dictionary) -> void:
	storia = s; _dado_e.seed = hash([sd, "bottino"]); soglia = 0   # niente barra dell'allarme e niente rifornimenti: il rumore sveglia chi e vicino
	super(b, us, sd, 0, Estrazione.POSTI.keys() + [s.cella])
	for u: UnitaCarte in units: u.colpi.fill(0); u.caricatore = Estrazione.COLPI if ha_fucile(u) else 0
	for u: UnitaEstrazione in units: if u.modo == Estrazione.Modo.CACCIATORE: svegli[u.id] = true
	for k in _tav().barricate: sbarre_note[0][k] = true   # le porte chiuse si vedono sulla pianta del palazzo
	_apposta(); _zaini(sd, s.cella)


## Uno negli armadietti, l'altro in spalla a un nemico: se cade resta a terra con lui.
func _zaini(sd: int, segreta: Vector2i) -> void:
	_metti_zaini(sd, casse.keys().filter(func(c: Vector2i) -> bool: return c != segreta and genere_di(c) == Estrazione.Genere.PROTEZIONE), casse.keys().filter(func(c: Vector2i) -> bool: return c != segreta))
	var loro := living(1)
	while zaini_fuori > 0 and not loro.is_empty(): (loro.pop_at(_dado_z.randi_range(0, loro.size() - 1)) as UnitaCarte).ha_zaino = true; zaini_fuori -= 1


# --- quello che qui non esiste: mazzi, rifornimenti, arma speciale, mosse dei ruoli

func _pesca(_u: UnitaCarte) -> Array[Dictionary]: return []
func _in_dote() -> void: pass
func _scorta(_u: UnitaCarte, _to: Vector2i, _ev: Array[Dictionary]) -> void: pass
func _rifornisci() -> Array[Dictionary]: return []
func _posa_arma() -> Array[Dictionary]: return []
func _posa_speciale() -> Array[Dictionary]: return []
func curabili(_u: UnitaCarte) -> Array[Unit]: return []
func medicabili(_u: UnitaCarte) -> Array[Unit]: return []
func a_terra(_t: int) -> Array[Unit]: return []
func ha_camera(_u: UnitaCarte) -> bool: return false
func puo_sparire(_u: UnitaCarte) -> bool: return false
func comandabili(_u: UnitaCarte) -> Array[Unit]: return []
func soppressi(_u: UnitaCarte, t: UnitaCarte) -> Array[Unit]: return [t] as Array[Unit]


## Chi cade e perso: nessuno lo rialza. Le sue tasche restano a terra, e un compagno le puo svuotare; l'arma no.
func _cade(x: UnitaCarte) -> void: super(x); x.a_terra = 0


# --- i potenziamenti del mercato nero (Bottino). Azione, passo, mira e danno li leggono gia le regole di sotto

func _muto(u: UnitaCarte) -> bool: return u.doti.has("muto") or super(u)
func motivi_tiro(u: Unit, t: Unit) -> Array:
	var out := super(u, t); var piu: int = (u as UnitaCarte).doti.get("mira", 0); if piu > 0: out.append(["MIRINO TARATO", piu])
	return out


# --- azioni

func _fa(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "estrai": return _estrai(_ready_unit(a.get("unit")) as UnitaEstrazione)
	return super(a)


func apply(a: Dictionary) -> Array[Dictionary]:
	var vite := {}
	for u: UnitaCarte in units: if u.team == 1: vite[u.id] = u.hp
	var ev := super(a)
	if not ev.is_empty() and not is_over: _ascoltano(ev, vite)
	return ev


# --- nemici che aspettano

func aspetta(u: UnitaEstrazione) -> bool: return u.team == 1 and not svegli.has(u.id)


## Chi vede uno dei nostri, prende un colpo, sente sparare vicino o si ritrova la porta sfondata smette di aspettare, e con lui il suo gruppo. Gli altri restano dove sono.
func _ascoltano(ev: Array[Dictionary], vite: Dictionary) -> void:
	var gruppi := {}; var nostri := living(0); var spari: Array[Vector2i] = []
	for e in ev:
		match e.type:
			"shot", "barrel", "suppress": if not e.get("muto", false): spari.append(units[e.unit].cell)
			"boom": spari.append(e.to)
			"caveau": spari.append(e.to)   # la porta blindata non e silenziosa
			"card": if e.id == Carte.Id.GRANATA: spari.append(e.to)
			"force", "broken": for p in Estrazione.PORTE: if not board.has_wall(p[0], p[1]) and (e.to in [p[0], p[1]] or (e.has("unit") and units[e.unit].cell in [p[0], p[1]])): gruppi[p[2]] = true
	var passi := Cpu.distances(board, spari) if not spari.is_empty() else {}
	for u: UnitaEstrazione in living(1):
		if not aspetta(u): continue
		if u.hp < vite.get(u.id, u.hp) or passi.get(u.cell, 99) <= Estrazione.UDITO or nostri.any(func(x: Unit) -> bool: return vede(u, x.cell)): gruppi[u.gruppo] = true
	var nuovi: Array[int] = []
	for u: UnitaEstrazione in living(1): if gruppi.has(u.gruppo) and aspetta(u): svegli[u.id] = true; nuovi.append(u.id)
	if not nuovi.is_empty(): ev.append({type = "sveglia", chi = nuovi, seen_by = [0, 1]})


## Le imboscate: finche nessuno le ha scoperte restano col fucile puntato sul corridoio.
func _apposta() -> void:
	for u: UnitaEstrazione in living(1): if u.modo == Estrazione.Modo.IMBOSCATA and aspetta(u): u.guardia = true


func _start_team_turn() -> void: super(); if current_team == 1: _apposta()


# --- porte: facili, una azione

func sfondabili(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if _puo(u) and u.ap >= Estrazione.SFONDA: for d in Board.DIRS: if not _tav().barricata(u.cell, u.cell + d).is_empty(): out.append(u.cell + d)
	return out


func _sfonda(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in sfondabili(u): return []
	u.ap -= Estrazione.SFONDA; _tav().libera(_tav().barricata(u.cell, to)); u.verso = to - u.cell
	var ev: Array[Dictionary] = [{type = "force", unit = u.id, to = to, seen_by = [0, 1]}]; ev.append_array(_refresh_sight()); return ev


# --- frugare

## Quante cose puo tenere ancora: chi porta un sacco ha una tasca in meno.
func pieno(u: UnitaCarte) -> bool: return u.mano.size() >= (u as UnitaEstrazione).tasche()
func frugabili(u: UnitaCarte) -> Array[Vector2i]: return super(u) if u != null and not pieno(u) else ([] as Array[Vector2i])


func genere_di(c: Vector2i) -> int: return Estrazione.POSTI.get(c, -1)


func casse_vicine(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not _puo(u) or u.team != 0: return out
	for c in casse: if casse[c] and _ci_arriva(u, c) and perche_no(u, c) == "": out.append(c)
	return out


## Perche a lui quel mobile adesso non serve. Vuoto = si apre.
func perche_no(u: UnitaCarte, c: Vector2i) -> String:
	if c == storia.cella: return ""
	match genere_di(c):
		Estrazione.Genere.ARMA, Estrazione.Genere.PISTOLA: return "" if posto_arma(u) else "ha già due armi buone"
		Estrazione.Genere.MUNIZIONI: if u.caricatore < Munizioni.MASSIMO: return ""   # a tasche piene si prendono solo i colpi
		Estrazione.Genere.SPUNTINO: return "" if u.hp < u.max_hp or u.sangue > 0 else "sta bene, non ha fame"
	return "tasche piene: usa qualcosa" if pieno(u) and not Estrazione.GENERI[genere_di(c)].get("carte", [-1]).all(func(id: int) -> bool: return Zaino.ci_sta(u, id)) else ""


func posto_arma(u: UnitaCarte) -> bool: return armi_buone(u).size() < 2
func quanti_colpi(to: Vector2i) -> int: return Munizioni.CASSA if genere_di(to) == Estrazione.Genere.MUNIZIONI else 0


## Qui si mettono via anche senza fucile: servono quando se ne trova uno.
func _ricarica_fucile(u: UnitaCarte, n: int, to: Vector2i, ev: Array[Dictionary]) -> void:
	var piu := mini(n, Munizioni.MASSIMO - u.caricatore)
	if piu < 1: return
	if u.caricatore < 1: u.in_pugno = false
	u.caricatore += piu; ev.append({type = "colpi", unit = u.id, amount = piu, to = to, seen_by = [u.team]})


func armi_per(u: UnitaCarte) -> Array[String]:
	var out: Array[String] = []
	if u != null and u.team == 0 and posto_arma(u): out.assign(Estrazione.bottino_armi())
	return out


func _cerca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in casse_vicine(u): return []
	u.ap -= 1; casse[to] = false; vuote_note[0][to] = true
	var ev: Array[Dictionary] = [{type = "search", unit = u.id, to = to, seen_by = _chi_vede(u)}]
	if to == storia.cella: chiave = true; ev.append({type = "chiave", unit = u.id, to = to, seen_by = [0, 1]})
	else:
		if genere_di(to) != Estrazione.Genere.MUNIZIONI or not pieno(u): ev.append_array(_dentro(u, to))
		_ricarica_fucile(u, quanti_colpi(to), to, ev)
	ev.append_array(_refresh_sight()); return ev


func _dentro(u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	var g := genere_di(to); var v: Dictionary = Estrazione.GENERI[g]
	if v.has("armi"):   # non quella che ha gia, se si puo
		var nuove: Array = v.armi.filter(func(n: String) -> bool: return n not in [u.armamento, u.altra, u.pistola]); return _da_arma(u, nuove[_dado_e.randi_range(0, nuove.size() - 1)], to)
	if v.has("carte"): return _in_mano(u, v.carte[_dado_e.randi_range(0, v.carte.size() - 1)])
	var cura := mini(Estrazione.SPUNTINO_VITA, u.max_hp - u.hp); u.hp += cura; u.sangue = 0
	return [{type = "bende", unit = u.id, amount = cura, seen_by = _chi_vede(u)}]


func _da_arma(u: UnitaCarte, quale: String, to: Vector2i) -> Array[Dictionary]:
	var fondina := ha_fucile(u) and not Munizioni.lunga(quale)
	_veste(u, armi_buone(u) + [quale] if fondina else [quale] + armi_buone(u))
	var ev: Array[Dictionary] = [{type = "arma_trovata", unit = u.id, quale = quale, to = to, dietro = fondina, fondina = fondina, seen_by = _chi_vede(u)}]
	if Munizioni.lunga(quale): u.in_pugno = false; _ricarica_fucile(u, Estrazione.COLPI, to, ev)
	return ev


# --- uscite

## Il numero dell'uscita su quella casella, -1 se non ce n'e.
static func uscita_su(c: Vector2i) -> int:
	for i in Estrazione.USCITE.size(): if c in Estrazione.USCITE[i].celle: return i
	return -1


# quello che l'insegna in alto scrive: [a che punto si e, cosa], una coda accanto al turno, e il titolo quando si aprono le uscite
func passo_hud() -> Array: return ["DA TROVARE" if not chiave else ("TROVATI" if storia.codici else "TROVATO"), storia.cosa]
func coda_hud() -> String: return ""
func annuncio_hud() -> String: return "USCITE APERTE"


## Le uscite sono aperte?
func aperte() -> bool: return chiave


func puo_estrarre(u: UnitaCarte) -> bool: return _puo(u) and u.team == 0 and aperte() and uscita_su(u.cell) >= 0


func _estrai(u: UnitaEstrazione) -> Array[Dictionary]:
	if not puo_estrarre(u): return []
	u.ap = 0; u.uscito = true; u.sangue = 0; u.guardia = false; u.reazione = 0
	var ev: Array[Dictionary] = [{type = "estratto", unit = u.id, uscita = uscita_su(u.cell), seen_by = [0, 1]}]; ev.append_array(_refresh_sight())
	if living(0).is_empty(): ev.append(_finish(0))
	return ev


func usciti() -> Array: return units.filter(func(u: UnitaEstrazione) -> bool: return u.uscito)


## Come e andata a ognuno, per l'Armadio: {vivo, arma, altra, roba}. A meta partita chi e ancora dentro non e salvo.
func esiti() -> Array:
	var out := []
	for i in Battle.IN_SQUADRA: var u := units[i] as UnitaEstrazione; var a := armi_buone(u) + ["", ""]; out.append({vivo = u.uscito, arma = a[0], altra = a[1], roba = u.mano.duplicate(), zaino = u.zaino.duplicate()} if u.uscito else {vivo = false, arma = "", altra = "", roba = []})
	return out


# --- fine e turni

## Finire i nemici non chiude niente: bisogna uscire.
func _finish(squadra: int) -> Dictionary:
	if not living(0).is_empty():
		var gia := _vuoto; _vuoto = true
		return {type = "pulito", ancora = gia, seen_by = [0, 1]}
	return super(0 if not usciti().is_empty() else 1)


## Non c'e un limite di round: a quello delle altre modalita si passa oltre.
func _end_turn() -> Array[Dictionary]:
	var oltre := current_team != _first_team and round_number == ROUND_MASSIMI
	if oltre: round_number += 1
	var ev := super()
	if oltre:
		round_number -= 1
		for e in ev: if e.type == "turn": e.round = round_number
	return ev

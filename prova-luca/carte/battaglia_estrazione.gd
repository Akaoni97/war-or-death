class_name BattagliaEstrazione
extends BattagliaPunti
## Le regole dell'ESTRAZIONE, sopra a quelle di sempre: tiri, ripari, ferite, barili e porte sbarrate non cambiano. Dati e numeri: Estrazione.
## Qui: operatori senza mosse speciali, zaini che partono vuoti o con la roba dell'armadio, bottino deciso dal mobile, chiave, uscite, nemici che aspettano.
## Azioni nuove, 1 azione dell'operatore:
##   {type = "search", unit, to}     come sempre; sul mobile della storia prende la chiave e apre le uscite
##   {type = "estrai", unit}         su un'uscita aperta: esce, vivo, con quello che ha addosso
## Eventi nuovi:
##   chiave {unit, to}   estratto {unit, uscita}   sveglia {chi}   pulito {}
## La partita finisce quando dentro non c'e piu nessuno dei nostri: vinta se almeno uno e uscito.

var storia := {}
var chiave := false                                     # presa: le uscite sono aperte per tutti
var svegli: Dictionary[int, bool] = {}                  # nemici che hanno smesso di aspettare
var _dado_e := RandomNumberGenerator.new()
var _vuoto := false                                     # nemici finiti, gia detto


## equip: uno per operatore, {arma, altra, roba} come li prepara l'Armadio. Vuoto = pistola di servizio e basta.
static func crea(b: Board, partenze: Array, seme: int, quale_storia: String, equip: Array = []) -> BattagliaEstrazione:
	var us: Array[Unit] = []
	for i in Battle.IN_SQUADRA:
		var u := UnitaEstrazione.new(i, 0, Estrazione.ASPETTI[i], partenze[i]); var e: Dictionary = equip[i] if i < equip.size() else {}
		u.armamento = e.get("arma", ""); u.altra = e.get("altra", "")
		if u.armamento == "": u.armamento = Estrazione.SERVIZIO
		u.mano.assign(e.get("roba", [])); us.append(u)
	for n in Estrazione.NEMICI:
		var u := UnitaEstrazione.new(us.size(), 1, n.ruolo, n.cella, Estrazione.NEMICO_VITA); u.armamento = n.arma; u.modo = n.modo; u.gruppo = n.gruppo; u.mano.assign(n.tasche); us.append(u)
	Vista.schiera(us)
	for i in Estrazione.NEMICI.size(): (us[Battle.IN_SQUADRA + i] as UnitaCarte).verso = Estrazione.NEMICI[i].verso
	return BattagliaEstrazione.new(MappaEstrazione.chiudi(b), us, seme, Estrazione.storia(quale_storia))


func _init(b: TavolaCarte, us: Array[Unit], sd: int, s: Dictionary) -> void:
	storia = s; _dado_e.seed = hash([sd, "bottino"]); soglia = 0   # niente barra dell'allarme e niente rifornimenti: il rumore sveglia chi e vicino
	super(b, us, sd, 0, Estrazione.POSTI.keys() + [s.cella])
	for u: UnitaCarte in units: u.colpi.fill(0)
	for u: UnitaEstrazione in units: if u.modo == Estrazione.Modo.CACCIATORE: svegli[u.id] = true
	for k in _tav().barricate: sbarre_note[0][k] = true   # le porte chiuse si vedono sulla pianta del palazzo
	_apposta()


# --- quello che qui non esiste: mazzi, rifornimenti, arma speciale, mosse dei ruoli

func _pesca(_u: UnitaCarte) -> Array[Dictionary]: return []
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
		Estrazione.Genere.SPUNTINO: return "" if u.hp < u.max_hp or u.sangue > 0 else "sta bene, non ha fame"
	return "" if u.mano.size() < Estrazione.TASCHE else "tasche piene: usa qualcosa"


## La pistola di servizio si butta volentieri per un'arma vera.
func posto_arma(u: UnitaCarte) -> bool: return u.altra in ["", Estrazione.SERVIZIO] or u.armamento == Estrazione.SERVIZIO


func armi_per(u: UnitaCarte) -> Array[String]:
	var out: Array[String] = []
	if u != null and u.team == 0 and posto_arma(u): out.assign(Estrazione.bottino_armi())
	return out


func _cerca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in casse_vicine(u): return []
	u.ap -= 1; casse[to] = false; vuote_note[0][to] = true
	var ev: Array[Dictionary] = [{type = "search", unit = u.id, to = to, seen_by = _chi_vede(u)}]
	if to == storia.cella: chiave = true; ev.append({type = "chiave", unit = u.id, to = to, seen_by = [0, 1]})
	else: ev.append_array(_dentro(u, to))
	ev.append_array(_refresh_sight()); return ev


func _dentro(u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	var g := genere_di(to); var v: Dictionary = Estrazione.GENERI[g]
	if v.has("armi"):   # non quella che ha gia, se si puo
		var nuove: Array = v.armi.filter(func(n: String) -> bool: return n not in [u.armamento, u.altra]); return _da_arma(u, nuove[_dado_e.randi_range(0, nuove.size() - 1)], to)
	if v.has("carte"): return _in_mano(u, v.carte[_dado_e.randi_range(0, v.carte.size() - 1)])
	var cura := mini(Estrazione.SPUNTINO_VITA, u.max_hp - u.hp); u.hp += cura; u.sangue = 0
	return [{type = "bende", unit = u.id, amount = cura, seen_by = _chi_vede(u)}]


func _da_arma(u: UnitaCarte, quale: String, to: Vector2i) -> Array[Dictionary]:
	if u.armamento != Estrazione.SERVIZIO or u.altra == "": u.altra = u.armamento
	u.armamento = quale
	return [{type = "arma_trovata", unit = u.id, quale = quale, to = to, dietro = false, seen_by = _chi_vede(u)}]


# --- uscite

## Il numero dell'uscita su quella casella, -1 se non ce n'e.
static func uscita_su(c: Vector2i) -> int:
	for i in Estrazione.USCITE.size(): if c in Estrazione.USCITE[i].celle: return i
	return -1


func puo_estrarre(u: UnitaCarte) -> bool: return _puo(u) and u.team == 0 and chiave and uscita_su(u.cell) >= 0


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
	for i in Battle.IN_SQUADRA: var u := units[i] as UnitaEstrazione; out.append({vivo = u.uscito, arma = u.armamento, altra = u.altra, roba = u.mano.duplicate()} if u.uscito else {vivo = false, arma = "", altra = "", roba = []})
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

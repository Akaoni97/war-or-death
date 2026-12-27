class_name MappaSupermercatoZombie
extends MappaSupermercato
## Il Supermercato della SOPRAVVIVENZA ZOMBIE: la stessa pianta e le stesse vetrine, con altre cose sugli scaffali.

## Qui si fruga in dieci casse come prima: nel DeathMatch ne sono rimaste due (CasseDM).
func _init() -> void:
	super(); casse_carte.clear()
	for c in [Vector2i(9, 1), Vector2i(8, 4), Vector2i(8, 7), Vector2i(8, 15), Vector2i(11, 10)]: casse_carte.append_array([c, _specchio(c)])


## La tavola di una partita nuova, con i vetri interi.
func tavola(pulita: Board) -> TavolaZombie:
	var t := TavolaZombie.nuova(pulita, finestre)
	if stanze: Porte.monta(t)
	return t


# --- il reparto farmaci (Luca, 25/12/2026): due pezzi di corsia, uno lo specchio dell'altro, sono lo scaffale con la croce verde

const FARMACI := "p_farmaci_m"
const REPARTO := Vector2i(9, 5)      # la prima casella del pezzo; l'altro e lo specchio. Dove si fruga: Zombie.DOVE


func pezzi() -> Array:
	var out := super()
	if stanze: out = out.filter(func(p: Array) -> bool: return p[0][0][0] not in VIA)   # li adesso c'e il muro di una stanza
	for p in out: if p[0][0][0] in [REPARTO, _specchio(REPARTO)]: p[1] = FARMACI
	return out


## Il modello dell'Ospedale e lungo da nord a sud, le corsie da ovest a est.
func put(mesh: String, pos: Vector3, rot: float, mat: Material, s := 1.0) -> MeshInstance3D: return super(mesh, pos, rot + (90.0 if mesh == FARMACI else 0.0), mat, s)


## Qui il posto dice cosa contiene: legno e frutta stanno solo dove si fruga davvero, il resto sono bancali di sacchi. Niente casse armi di metallo: le armi stanno nelle casse militari (CassaMilitare).
func _props() -> Array:
	var out: Array = []; var dove := dove_si_fruga()
	for p in super():
		if stanze and Porte.stanza(Vector2i(floori(p[1].x), floori(p[1].z))) >= 0: continue
		if p[0] not in [CassaArmi.NOME, "p_cassa_m", "p_frutta_m", "p_scatoloni_m"]: out.append(p); continue
		var c := Vector2i(floori(p[1].x), floori(p[1].z)); var n := "p_pallet_m"
		var posto: String = dove.get(c, "")
		if posto in [Bottino.MILITARE, Bottino.VESTIARIO]: board.add_crate(c, CassaArmi.NOME); board.rompibili.erase(c)   # metallo: riparo buono, non si rompe
		if posto == Bottino.MILITARE: continue   # l'armeria: il modello e CassaMilitare
		if posto == Bottino.VESTIARIO: p[0] = "p_armadietti_m"; out.append(p); continue
		if posto == "cibo": n = "p_frutta_m"
		elif c in casse_carte: n = "p_cassa_m"
		p[0] = n; board.add_crate(c, n); board.rompibili[c] = {celle = [c], nome = n, colpi = 0}; out.append(p)   # il metallo non si rompe, questi si
	if stanze: _arreda(out)
	return out


# --- le quattro stanze (Luca, 26/12/2026), solo con le porte accese in Sviluppatori: gli angoli si chiudono, e ognuno ha la sua roba e i suoi mobili. Porte e sorteggi: Porte.STANZE

var stanze := Porte.attive()
const VIA := [Vector2i(7, 14), Vector2i(9, 14), Vector2i(16, 3), Vector2i(14, 3)]   # i pezzi di corsia dove adesso passa un muro
## Dove si fruga nelle stanze, al posto di quello che c'era negli angoli. Come prima: una cassa militare, due armadietti, la scrivania del capo, tre cose da mangiare. La seconda cassa militare si aggiunge a quelle sparse.
const ROBA := {
	Vector2i(5, 0): Bottino.CAPO, Vector2i(7, 0): "ufficio", Vector2i(9, 1): "ufficio",
	Vector2i(15, 2): Bottino.VESTIARIO, Vector2i(18, 0): Bottino.VESTIARIO,
	Vector2i(8, 15): Bottino.MILITARE,
	Vector2i(14, 16): "cibo", Vector2i(16, 17): "cibo", Vector2i(18, 17): "cibo"}
## [modello, caselle, rotazione]. Contro i muri: in mezzo si cammina, e davanti alla porta non c'e niente.
const MOBILI := [
	["p_libreria_m", [Vector2i(4, 0)], 0], ["p_scrivania_m", [Vector2i(5, 0)], 0], ["p_scrivania_m", [Vector2i(7, 0)], 0], ["p_schedario_m", [Vector2i(8, 0)], 0], ["p_scrivania_m", [Vector2i(9, 1)], -90], ["p_divano_m", [Vector2i(4, 2)], 180], ["p_vaso_m", [Vector2i(9, 2)], 0],
	["p_distributore_m", [Vector2i(14, 0)], 0], ["p_divano_m", [Vector2i(15, 0)], 0], ["p_divano_m", [Vector2i(16, 0)], 0], ["p_armadietti_m", [Vector2i(18, 0)], 0], ["p_armadietti_m", [Vector2i(15, 2)], 180], ["p_tavolo_m", [Vector2i(19, 2)], 0],
	["p_scaffale_m", [Vector2i(4, 17), Vector2i(5, 17)], 180], ["p_pallet_m", [Vector2i(7, 17)], 4], ["p_scatoloni_m", [Vector2i(8, 17)], -8], ["p_muletto_m", [Vector2i(9, 16)], 0], ["p_scatoloni_m", [Vector2i(4, 15)], 12],
	["p_frigo_m", [Vector2i(14, 17), Vector2i(15, 17)], 180], ["p_frutta_m", [Vector2i(16, 17)], 180], ["p_frutta_m", [Vector2i(18, 17)], 180], ["p_frutta_m", [Vector2i(14, 16)], 90], ["p_frigo_rotto_m", [Vector2i(19, 15)], 180], ["p_pallet_m", [Vector2i(19, 17)], -5]]


func dove_si_fruga() -> Dictionary:
	var out := Bottino.dove(self)
	if not stanze: return out
	for c: Vector2i in out.keys(): if Porte.stanza(c) >= 0 or c in VIA: out.erase(c)
	out.merge(ROBA, true); return out


func _layout() -> void:
	super()
	if not stanze: return
	for y in 3: _due(Vector2i(13, y), Vector2i(14, y))
	_chiudi(Vector2i(9, 1), Vector2i(10, 1)); _chiudi(Vector2i(3, 1), Vector2i(4, 1)); _chiudi(Vector2i(3, 16), Vector2i(4, 16)); _chiudi(Vector2i(8, 2), Vector2i(8, 3))
	for x in range(4, 10): _due(Vector2i(x, 14), Vector2i(x, 15), x == 6)


## Dove c'erano un varco o un vetro, muro pieno. Da tutte e due le parti della mappa.
func _chiudi(a: Vector2i, b: Vector2i) -> void:
	for d: Array in [[a, b], [_specchio(a), _specchio(b)]]:
		doors = doors.filter(func(p: Array) -> bool: return board._edge(p[0], p[1]) != board._edge(d[0], d[1])); finestre = finestre.filter(func(p: Array) -> bool: return board._edge(p[0], p[1]) != board._edge(d[0], d[1]))
		board.finestre.erase(board._edge(d[0], d[1])); _wall(d[0], d[1])


func _arreda(out: Array) -> void:
	for s in Porte.STANZE:
		for x in s.dove.size.x: for y in s.dove.size.y: var c: Vector2i = s.dove.position + Vector2i(x, y); board._crates.erase(c); board.cose.erase(c); board.rompibili.erase(c)
	for c: Vector2i in ROBA: if ROBA[c] == Bottino.MILITARE: board.add_crate(c)   # il modello e CassaMilitare
	for m in MOBILI:
		var centro := Vector3.ZERO; var o := {celle = m[1], nome = m[0], colpi = 0}
		for c: Vector2i in m[1]:
			board.add_crate(c, m[0]); centro += at(c) / m[1].size()
			if Ripari.PEZZO.has(m[0]): board.rompibili[c] = o
		out.append([m[0], centro, m[2]])

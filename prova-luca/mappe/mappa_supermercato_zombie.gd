class_name MappaSupermercatoZombie
extends MappaSupermercato
## Il Supermercato della SOPRAVVIVENZA ZOMBIE: la stessa pianta, con le vetrine e due vetri degli uffici al posto di pezzi di muro.
## Per le regole il bordo resta un muro (TavolaZombie sa quali sono finestre). A disegnarle e FinestreVista: qui escono solo da `walls`.

## Bordi con la finestra, meta mappa: l'altra meta e lo specchio.
const VETRI := [[Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(3, 5), Vector2i(4, 5)], [Vector2i(3, 6), Vector2i(4, 6)], [Vector2i(3, 11), Vector2i(4, 11)],
	[Vector2i(3, 12), Vector2i(4, 12)], [Vector2i(3, 16), Vector2i(4, 16)], [Vector2i(8, 2), Vector2i(8, 3)]]

var finestre := []       # tutti i bordi: [casella, casella]


func _layout() -> void:
	super(); finestre.clear()
	for v in VETRI: finestre.append(v); finestre.append([_specchio(v[1]), _specchio(v[0])])
	walls = walls.filter(func(w: Array) -> bool: return not finestre.has([w[0], w[1]]) and not finestre.has([w[1], w[0]]))


## La tavola di una partita nuova, con i vetri interi.
func tavola(pulita: Board) -> TavolaZombie: return TavolaZombie.nuova(pulita, finestre)


# --- il reparto farmaci (Luca, 25/12/2026): due pezzi di corsia, uno lo specchio dell'altro, sono lo scaffale con la croce verde

const FARMACI := "p_farmaci_m"
const REPARTO := Vector2i(9, 5)      # la prima casella del pezzo; l'altro e lo specchio. Dove si fruga: Zombie.DOVE


func pezzi() -> Array:
	var out := super()
	for p in out: if p[0][0][0] in [REPARTO, _specchio(REPARTO)]: p[1] = FARMACI
	return out


## Il modello dell'Ospedale e lungo da nord a sud, le corsie da ovest a est.
func put(mesh: String, pos: Vector3, rot: float, mat: Material, s := 1.0) -> MeshInstance3D: return super(mesh, pos, rot + (90.0 if mesh == FARMACI else 0.0), mat, s)


## Qui il posto dice cosa contiene: legno e frutta stanno solo dove si fruga davvero, il resto sono bancali di sacchi. Niente casse armi di metallo: le armi stanno nelle casse militari (CassaMilitare).
func _props() -> Array:
	var out: Array = []; var dove := Bottino.dove(self)
	for p in super():
		if p[0] not in [CassaArmi.NOME, "p_cassa_m", "p_frutta_m"]: out.append(p); continue
		var c := Vector2i(floori(p[1].x), floori(p[1].z)); var n := "p_pallet_m"
		var posto: String = dove.get(c, "")
		if posto == Bottino.MILITARE: board.add_crate(c); continue   # l'armeria: il modello e CassaMilitare
		if posto == Bottino.VESTIARIO: p[0] = "p_armadietti_m"; board.add_crate(c); out.append(p); continue
		if posto == "cibo": n = "p_frutta_m"
		elif c in casse_carte: n = "p_cassa_m"
		p[0] = n; board.add_crate(c, n); board.rompibili[c] = {celle = [c], nome = n, colpi = 0}; out.append(p)   # il metallo non si rompe, questi si
	return out

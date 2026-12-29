class_name MappaSupercolpo
extends MappaSupermercato
## IL SUPERMERCATO DEL COLPO (Bottino, 29/12/2026): la mappa di sempre con la cella frigo chiusa a chiave e l'incasso dentro. Regole e posti: carte/supercolpo.gd.

const MODELLI := {Vector2i(16, 17): "p_cassa_armi_m", Vector2i(18, 17): "p_cassa_armi_m", Vector2i(18, 1): "p_cassa_armi_m", Vector2i(8, 15): "p_cassa_armi_m", Vector2i(15, 2): "p_banconeA_m", Vector2i(10, 4): "p_banconeA_m",
	Vector2i(18, 3): "p_tavolo_m", Vector2i(5, 14): "p_tavolo_m", Vector2i(15, 13): "p_distributore_m", Vector2i(5, 16): "p_distributore_m"}
const VIA: Array[Vector2i] = [Vector2i(14, 16)]      # davanti alla porta di servizio
var porta: PortaRapina
var sacchi: Dictionary[Vector2i, Node3D] = {}


func _init() -> void:
	super(); nome = "Supercolpo"; casse_carte.assign(Supercolpo.POSTI.keys()); pattuglia = []


func dove(c: Vector2i) -> String:
	if Supercolpo.DENTRO.has_point(c): return "NELLA CELLA FRIGO"
	if c.x in range(4, 10) and c.y < 3: return "IN UFFICIO"
	return "SUL PIAZZALE" if c.x < 4 else ("ALLO SCARICO MERCI" if c.x > 19 else ("NELLA NAVATA" if c.x in [11, 12] else "TRA LE CORSIE"))


func _props() -> Array:
	var out := []
	for p: Array in super():
		var c := Vector2i(floori(p[1].x), floori(p[1].z))
		if MODELLI.has(c) or c in VIA: continue
		out.append(p)
	for c: Vector2i in MODELLI.keys() + VIA: board._crates.erase(c); board.cose.erase(c); board.rompibili.erase(c)
	for c: Vector2i in MODELLI: board.add_crate(c, MODELLI[c]); out.append([MODELLI[c], at(c), 90 if c.x in [5, 18] else 0])
	for c: Vector2i in Supercolpo.POSTI: if Supercolpo.POSTI[c] == Estrazione.Genere.SACCO: board.add_crate(c, "banca_sacco")
	return out


func build_view() -> void:
	super(); porta = PortaRapina.nuova(Supercolpo.CAVEAU, 0.0, true); add_child(porta); sacchi = PortaRapina.sacchi(self, Supercolpo.POSTI, 0.0, {})


func centro_porta() -> Vector3: return porta.centro + Vector3(0, 0.6, 0)
func apre_in() -> float: return PortaRapina.APRE_IN
func spalanca(subito := false) -> void: porta.apri(subito)
func richiudi() -> void: porta.chiudi(); for c in sacchi: sacchi[c].visible = true
func vista_inizio() -> Array: return [Vector3(6.0, 0, 9.0), 32.0]
func rosse() -> Array: return [Vector3(12.0, 2.2, 9.0), Vector3(17.0, 1.7, 16.4), Vector3(6.8, 1.7, 1.4)]

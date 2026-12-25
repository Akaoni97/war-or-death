class_name BattagliaArmi
extends BattagliaOperatori
## Le armi da trovare nelle casse (idea di Nicholas, 25/12/2026), sopra a tutte le altre regole: a volte una cassa armi da un'arma del roster invece di una carta.
## Escono solo quelle in `trovabili`: la partita vera ci mette quelle gia aperte vincendo (Carriera.trovabili). Vuoto = solo carte, e tutti i dadi restano quelli di prima.
## Chi la trova la impugna subito, e la sua finisce sulla schiena. Due armi a testa al massimo, per tutta la partita: chi le ha gia trova carte.
## I rifornimenti danno sempre carte. La Sopravvivenza zombie non passa di qui. I numeri sono IN PROVA (SOSPESI.md).
## Azione nuova, gratis, una volta per turno:
##   {type = "scambia", unit}            l'arma sulla schiena passa in mano e viceversa. Non mentre si ha in mano l'ARMA SPECIALE
## Eventi nuovi:
##   arma_trovata {unit, quale, to, dietro}   dietro: le mani erano gia prese dall'ARMA SPECIALE, e finita sulla schiena
##   scambio {unit, quale}                    quale: quella che ha in mano adesso

const TROVA := 33                             # per cento: quante casse armi danno un'arma a chi ne puo portare una nuova

var trovabili: Array[String] = []             # le stesse per le due squadre
var _dado := RandomNumberGenerator.new()      # suo: carte e colpi escono come se le armi non ci fossero


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = Carte.CASSE) -> void:
	_dado.seed = hash([sd, "armi"]); super(b, us, sd, first, casse_mappa)


func _fa(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "scambia": return _scambia(get_unit(a.unit) as UnitaCarte if a.get("unit") is int else null)
	return super(a)


## Le armi che quel soldato potrebbe trovare adesso.
func armi_per(u: UnitaCarte) -> Array[String]:
	var out: Array[String] = []
	if u == null or u is UnitaCane or u.altra != "": return out
	for n in trovabili: if Armeria.puo(u.role, n) and n != u.arma_nome(): out.append(n)
	return out


func _dentro(u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	var v := armi_per(u)
	if v.is_empty() or _dado.randi_range(1, 100) > TROVA: return super(u, to)
	return _da_arma(u, v[_dado.randi_range(0, v.size() - 1)], to)


func _da_arma(u: UnitaCarte, quale: String, to: Vector2i) -> Array[Dictionary]:
	var dietro := u.arma > 0
	if dietro: u.altra = quale
	else: u.altra = u.arma_nome(); u.armamento = quale
	return [{type = "arma_trovata", unit = u.id, quale = quale, to = to, dietro = dietro, seen_by = _chi_vede(u)}]


## Non serve avere azioni: e gratis.
func puo_scambiare(u: UnitaCarte) -> bool: return u != null and not is_over and u.is_alive() and u.team == current_team and u.altra != "" and u.arma < 1 and not u.scambiato


func _scambia(u: UnitaCarte) -> Array[Dictionary]:
	if not puo_scambiare(u): return []
	var via := u.arma_nome(); u.armamento = u.altra; u.altra = via; u.scambiato = true
	return [{type = "scambio", unit = u.id, quale = u.armamento, seen_by = _chi_vede(u)}]

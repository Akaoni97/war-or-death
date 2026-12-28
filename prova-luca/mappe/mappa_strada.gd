class_name MappaStrada
extends MappaCampagna
## LA STRADA 28x16 (campagna zombie, seconda mappa): si arriva da sinistra, il supermercato e in fondo a destra. In mezzo la coda di macchine abbandonate; ai lati tre negozi da frugare e i vicoli da cui arrivano i morti.

const PIANTA: Array[String] = [
	"ccccpppppppcccllllllllcccccc",
	"ccccpppppppcccllllllllcccccc",
	"ccccpppppppcccllllllllcccccc",
	"ccccpppppppcccllllllllcccccc",
	"mmmmmmmmmmmmmmmmmmmmmmmmmmmm",
	"ssssssssssssssssssssssssssss",
	"ssssssssssssssssssssssssssss",
	"ssssssssssssssssssssssssssss",
	"ssssssssssssssssssssssssssss",
	"ssssssssssssssssssssssssssss",
	"ssssssssssssssssssssssssssss",
	"mmmmmmmmmmmmmmmmmmmmmmmmmmmm",
	"eevveeeeecccppppppppeeeeeeee",
	"eevveeeeecccppppppppevveeeee",
	"eevvveeeecccppppppppevveeeee",
	"eeevveeeecccppppppppevveeeee"]
func pianta() -> Array[String]: return PIANTA


func _init() -> void:
	super(); nome = "Strada"; dimensione = Vector2i(28, 16); corsia = Vector2(5, 11)
	partenze = [[Vector2i(1, 7), Vector2i(1, 5), Vector2i(2, 8), Vector2i(1, 9), Vector2i(2, 6), Vector2i(3, 7)], [Vector2i(27, 6), Vector2i(27, 9), Vector2i(24, 0), Vector2i(10, 15), Vector2i(12, 0), Vector2i(23, 15)]]
	casse_carte = [Vector2i(12, 1), Vector2i(25, 2), Vector2i(7, 13), Vector2i(27, 13)]
	pattuglia = [[Vector2i(14, 5), Vector2i(25, 8)], [Vector2i(14, 5), Vector2i(3, 8)]]
	ingressi_ = [[Vector2i(0, 5), Vector2i(0, 6), Vector2i(0, 9), Vector2i(0, 10)], [Vector2i(27, 5), Vector2i(27, 6), Vector2i(27, 9), Vector2i(27, 10)], [Vector2i(1, 0), Vector2i(2, 0), Vector2i(11, 0), Vector2i(12, 0), Vector2i(23, 0), Vector2i(24, 0)], [Vector2i(3, 15), Vector2i(4, 15), Vector2i(9, 15), Vector2i(10, 15), Vector2i(21, 15), Vector2i(22, 15)]]
	uscita_ = [Vector2i(27, 7), Vector2i(27, 8), Vector2i(27, 9)]


func dove(c: Vector2i) -> String:
	if c.y < 4: return "AL BAR" if c.x in range(4, 11) else ("IN FERRAMENTA" if c.x in range(14, 22) else ("AL PARCHEGGIO" if c.x > 21 else "NEL VICOLO"))
	if c.y > 11: return "IN LAVANDERIA" if c.x in range(12, 20) else ("NEL VICOLO" if c.x in range(9, 12) else "AL PARCO")
	return "SUL MARCIAPIEDE" if c.y in [4, 11] else "SULLA STRADA"


func muri_() -> void:
	_riga(-1, 4, "#######", "negozio"); _colonna(3, 0, "####", "negozio"); _colonna(10, 0, "#PP#", "negozio"); _riga(3, 4, "VVPPVV#", "negozio")          # il bar
	_riga(-1, 14, "########", "casa"); _colonna(13, 0, "#PP#", "casa"); _colonna(21, 0, "#PP#", "casa"); _riga(3, 14, "#VVPPVV#", "casa")                      # la ferramenta
	_riga(11, 12, "#VPPVVV#", "negozio"); _colonna(11, 12, "#PP#", "negozio"); _colonna(19, 12, "#PP#", "negozio"); _riga(15, 12, "########", "negozio")     # la lavanderia


func cose_() -> Array:
	return [
		# il bar
		["p_bancone_m", [Vector2i(5, 1)], 0], ["p_banconeA_m", [Vector2i(6, 1)], 0], ["p_distributore_m", [Vector2i(4, 0)], 0], ["p_tavolo_m", [Vector2i(9, 3)], 10], ["p_ribaltata_m", [Vector2i(4, 3)], 30],
		# la ferramenta
		["p_scaffale_m", [Vector2i(16, 0), Vector2i(17, 0)], 0], ["p_scaffale_m", [Vector2i(18, 0), Vector2i(19, 0)], 0], ["p_banco_m", [Vector2i(17, 2), Vector2i(18, 2)], 0], ["p_scaffale_corto_m", [Vector2i(14, 0)], 0], ["p_scatoloni_m", [Vector2i(21, 3)], 12], ["p_scatoloni_m", [Vector2i(14, 3)], -20],
		# la lavanderia
		["p_lavatrice_m", [Vector2i(14, 15)], 180], ["p_lavatrice_m", [Vector2i(15, 15)], 180], ["p_lavatrice_m", [Vector2i(16, 15)], 180], ["p_lavatrice_m", [Vector2i(17, 15)], 180], ["p_sedie_m", [Vector2i(15, 13), Vector2i(16, 13)], 0], ["p_distributore_m", [Vector2i(12, 15)], 180], ["p_scatoloni_m", [Vector2i(19, 15)], 0],
		# la coda
		["p_pickup_m", [Vector2i(5, 8), Vector2i(6, 8), Vector2i(7, 8)], -90], ["p_fusca_m", [Vector2i(8, 5), Vector2i(9, 5)], 4], ["p_fusca_m", [Vector2i(10, 10), Vector2i(11, 10)], -6], ["p_furgone_m", [Vector2i(12, 7), Vector2i(13, 7), Vector2i(14, 7)], 90],
		["p_ambulanza_m", [Vector2i(17, 8), Vector2i(18, 8), Vector2i(19, 8), Vector2i(17, 9), Vector2i(18, 9), Vector2i(19, 9)], 0], ["p_fusca_m", [Vector2i(18, 5), Vector2i(19, 5)], 8], ["p_motrice_m", [Vector2i(22, 7), Vector2i(23, 7), Vector2i(24, 7)], -90], ["p_moto_m", [Vector2i(16, 6)], 40],
		["p_jersey_m", [Vector2i(25, 10)], 90], ["p_jersey_m", [Vector2i(3, 10)], 84], ["p_frisia_m", [Vector2i(21, 4)], 15], ["p_macerie_m", [Vector2i(9, 7)], 0], ["p_gomme_m", [Vector2i(15, 11)], 0], ["p_barile_m", [Vector2i(23, 10)], 0],
		# marciapiedi, vicoli, parco
		["p_lampione_m", [Vector2i(6, 11)], 180], ["p_lampione_m", [Vector2i(22, 11)], 180], ["p_lampione_m", [Vector2i(12, 4)], 0], ["p_cassa_m", [Vector2i(12, 1)], 6], ["p_cassa_m", [Vector2i(25, 2)], -8], ["p_cassa_m", [Vector2i(7, 13)], 10], ["p_cassa_m", [Vector2i(27, 13)], 0],
		["p_containerB_m", [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)], 0], ["p_carrelli_m", [Vector2i(26, 0)], 30], ["p_albero_m", [Vector2i(1, 13)], 0], ["p_albero_spoglio_m", [Vector2i(6, 15)], 90], ["p_albero_m", [Vector2i(24, 13)], 0]]


func lampade() -> Array:
	return [[Vector3(6.4, G + 1.9, 10.8), CALDA, 2.4, 4.4], [Vector3(22.4, G + 1.9, 10.8), CALDA, 2.4, 4.4], [Vector3(12.5, G + 1.9, 4.9), CALDA, 2.2, 4.6], [Vector3(7.4, G + 1.6, 2.2), ROSSA, 2.0, 4.0], [Vector3(17.9, G + 1.6, 1.6), CALDA, 2.2, 4.2], [Vector3(15.8, G + 1.6, 13.8), FREDDA, 2.2, 4.4],
		[Vector3(16.6, G + 0.7, 8.8), ROSSA, 1.4, 3.0], [Vector3(25.8, G + 1.6, 7.5), VERDE, 1.7, 3.2], [Vector3(1.6, G + 1.3, 6.8), FREDDA, 1.0, 3.4], [Vector3(21.5, G + 0.6, 7.6), CALDA, 1.4, 2.7]]

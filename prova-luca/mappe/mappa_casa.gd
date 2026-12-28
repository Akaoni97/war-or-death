class_name MappaCasa
extends MappaCampagna
## LA CASA 24x16 (campagna zombie, prima mappa): si comincia in salotto. Cinque stanze in tondo, il giardino intorno, davanti la strada. Finita la quinta ondata si esce dal vialetto a destra.
## Nessuna stanza ha una sola via d'uscita, e le porte tra le stanze sono larghe due.

const CASA := Rect2i(6, 3, 12, 9)


const PIANTA: Array[String] = [
	"eeeeeeeeeeeeeevveeeeeeee",
	"eeeeeeeeeeeeeevveeeeeeee",
	"eeeeeeeeeeeeccccceeeeeee",
	"eeeeeellllppppppppeeeeee",
	"eeeeeellllppppppppeeeeee",
	"eeeeeellllppppppppeeeeee",
	"eeeeeellllppppppppeeeeee",
	"eeeeeelllllllgggggcccccc",
	"eeeeeelllllllgggggcccccc",
	"eeeeeelllllllgggggcccccc",
	"eeeeeelllllllgggggcccccc",
	"eeeeeelllllllgggggeecccc",
	"eeeeeeeevvveeeeeeeeecccc",
	"mmmmmmmmmmmmmmmmmmmmmmmm",
	"ssssssssssssssssssssssss",
	"ssssssssssssssssssssssss"]
func pianta() -> Array[String]: return PIANTA


func _init() -> void:
	super(); nome = "Casa"; dimensione = Vector2i(24, 16); corsia = Vector2(14, 20)
	partenze = [[Vector2i(8, 9), Vector2i(10, 9), Vector2i(9, 8), Vector2i(8, 10), Vector2i(11, 8), Vector2i(10, 10)], [Vector2i(0, 5), Vector2i(23, 5), Vector2i(3, 0), Vector2i(2, 15), Vector2i(0, 9), Vector2i(23, 9)]]
	casse_carte = [Vector2i(3, 5), Vector2i(21, 4), Vector2i(4, 12), Vector2i(16, 10)]
	pattuglia = [[Vector2i(9, 9), Vector2i(15, 5)], [Vector2i(9, 9), Vector2i(15, 5)]]
	ingressi_ = [[Vector2i(0, 4), Vector2i(0, 5), Vector2i(0, 9), Vector2i(0, 10)], [Vector2i(23, 4), Vector2i(23, 5), Vector2i(23, 9), Vector2i(23, 10)], [Vector2i(3, 0), Vector2i(4, 0), Vector2i(14, 0), Vector2i(15, 0)], [Vector2i(3, 15), Vector2i(4, 15), Vector2i(14, 15), Vector2i(15, 15)]]
	uscita_ = [Vector2i(23, 13), Vector2i(23, 14), Vector2i(23, 15)]


func dove(c: Vector2i) -> String:
	if c.x in range(6, 10) and c.y in range(3, 7): return "IN CAMERA"
	if c.x in range(10, 13) and c.y in range(3, 7): return "IN BAGNO"
	if c.x in range(13, 18) and c.y in range(3, 7): return "IN CUCINA"
	if c.x in range(6, 13) and c.y in range(7, 12): return "IN SALOTTO"
	if c.x in range(13, 18) and c.y in range(7, 12): return "IN GARAGE"
	return "SULLA STRADA" if c.y > 13 else ("SUL VIALETTO" if _zona(c) == Z.PIAZZALE else "IN GIARDINO")


func muri_() -> void:
	# fuori
	_riga(2, 6, "#VV##V##PP##", "casa"); _riga(11, 6, "#VPPV#V#####", "casa")
	_colonna(5, 3, "#V###VV##", "casa"); _colonna(17, 3, "#VV##PP##", "casa")
	# dentro: camera, bagno, cucina, salotto, garage
	_colonna(9, 3, "##P#", "interno"); _colonna(12, 3, "##P#", "interno"); _riga(6, 6, "#PP##P##PP##", "interno"); _colonna(12, 7, "#PP##", "interno")
	# la staccionata: davanti, col cancello e il vialetto della macchina, e un pezzo dietro
	_riga(12, 0, "####..##", "siepe"); _colonna(18, 0, "###", "siepe"); _riga(3, 0, "..###", "siepe")


func cose_() -> Array:
	return [
		# camera
		["p_letto_legno_m", [Vector2i(6, 3), Vector2i(6, 4)], 0], ["p_armadio_m", [Vector2i(9, 3)], 0], ["p_cassapanca_m", [Vector2i(6, 6)], 90],
		# bagno
		["p_armadietti_m", [Vector2i(10, 3)], 0], ["p_scaffale_corto_m", [Vector2i(12, 3)], 0],
		# cucina
		["p_cucina_m", [Vector2i(13, 3)], 0], ["p_stufa_m", [Vector2i(17, 3)], 0], ["p_tavolo_m", [Vector2i(17, 6)], 8], ["p_libreria_m", [Vector2i(13, 6)], 180],
		# salotto
		["p_divano_m", [Vector2i(6, 9)], 90], ["p_tavolo_m", [Vector2i(7, 11)], 0], ["p_libreria_m", [Vector2i(9, 7)], 0], ["p_ribaltata_m", [Vector2i(11, 11)], 0], ["p_vaso_m", [Vector2i(12, 11)], 0],
		# garage
		["p_officina_m", [Vector2i(15, 11), Vector2i(16, 11)], 180], ["p_scaffale_corto_m", [Vector2i(13, 11)], 180], ["p_gomme_m", [Vector2i(17, 11)], 20], ["p_generatore_m", [Vector2i(13, 7)], 0], ["p_taniche_m", [Vector2i(17, 7)], 0], ["p_cassa_m", [Vector2i(16, 10)], 5],
		# il giardino e il vialetto
		["p_albero_m", [Vector2i(2, 7)], 0], ["p_albero_spoglio_m", [Vector2i(20, 1)], 60], ["p_albero_spoglio_m", [Vector2i(8, 0)], 200], ["p_cassa_m", [Vector2i(3, 5)], -8], ["p_deposito_m", [Vector2i(1, 1), Vector2i(2, 1)], 0], ["p_tronco_m", [Vector2i(3, 9), Vector2i(4, 9)], 0], ["p_masso_m", [Vector2i(1, 11)], 40],
		["p_cassa_m", [Vector2i(4, 12)], 12], ["p_cassa_m", [Vector2i(21, 4)], -5], ["p_barile_m", [Vector2i(19, 6)], 0], ["p_pickup_m", [Vector2i(19, 11), Vector2i(20, 11), Vector2i(21, 11)], -90], ["p_sacchi_m", [Vector2i(12, 1)], 0],
		# la strada
		["p_lampione_m", [Vector2i(6, 13)], 180], ["p_fusca_m", [Vector2i(9, 15), Vector2i(10, 15)], 6], ["p_moto_m", [Vector2i(18, 14)], 70], ["p_jersey_m", [Vector2i(0, 14)], 90], ["p_macerie_m", [Vector2i(13, 13)], 0]]


func lampade() -> Array:
	return [[Vector3(9.0, G + 1.7, 9.2), CALDA, 2.8, 4.6], [Vector3(15.4, G + 1.7, 5.0), CALDA, 2.4, 3.8], [Vector3(15.5, G + 1.6, 9.2), FREDDA, 2.0, 3.8], [Vector3(7.8, G + 1.5, 5.0), CALDA, 1.3, 3.0], [Vector3(11.5, G + 1.5, 4.8), FREDDA, 1.2, 2.6],
		[Vector3(6.4, G + 1.9, 13.9), CALDA, 2.4, 4.6], [Vector3(19.5, G + 1.4, 7.5), CALDA, 1.4, 3.4], [Vector3(15.0, G + 1.4, 1.8), CALDA, 1.2, 3.0], [Vector3(3.4, G + 1.0, 5.6), FREDDA, 0.9, 3.0], [Vector3(22.0, G + 1.2, 13.4), VERDE, 1.0, 3.0]]

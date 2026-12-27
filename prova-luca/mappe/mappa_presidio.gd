class_name MappaPresidio
extends MappaCostruita
## Presidio 28x20 (tavola di Nicholas LD-ZMB-MAP01, 26/12/2026): la seconda mappa della SOPRAVVIVENZA ZOMBIE. Regole dei piani: mappe/quota.gd. Regole sue: carte/battaglia_presidio.gd.
## In alto la collina: sicura, ma ci si trova poco. La roba sta giu, ai lati opposti della strada.
## I moduli della tavola: A casa-fortezza, B farmacia, C blocco stradale con l'autobus, D torre, E officina e benzinaio, F ponte crollato, G metropolitana, H campo.

## 0 metropolitana, 1 le sue scale, 2 strada, 3 salita, 4 collina e ponte, 5 scala, 6 tetto e torre, = passerella alta, - assi del ponte (sotto si vede, ma non si passa)
const PIANTA := [
	"2222222444444444444422444422",
	"2222222466666644466422444422",
	"22222224666666===665--444422",
	"2222222454444444444422444422",
	"2222222444444444444422444422",
	"2222222444444444444422-22222",
	"2222222444444444444422444422",
	"2222222444444444444422444422",
	"2222222223322222332222333322",
	"2222222222222222222222222222",
	"2222222222222222222222222222",
	"2222222222222222222222222222",
	"2222222222222222222222222222",
	"2222222222222222222222222222",
	"2222222222222222222222222222",
	"2222222222222222222222222222",
	"2222222222221112222222222222",
	"2222222222220002222222222222",
	"2222222222220002222222222222",
	"2222222222220002222222222222"]
const SU := 4
const TETTO := 6
const COLLINA := Rect2i(7, 0, 13, 8)
const CASA := Rect2i(8, 1, 6, 5)
const CAMPO := Rect2i(14, 3, 6, 5)
const TORRE := Rect2i(17, 1, 2, 2)
const OFFICINA := Rect2i(0, 2, 6, 4)
const BENZINA := Rect2i(0, 6, 6, 4)
const PONTE := Rect2i(22, 0, 4, 9)
const STRADA := Rect2i(0, 10, 28, 4)
const AUTOBUS := Rect2i(11, 11, 5, 1)
const METRO := Rect2i(12, 16, 3, 4)
const FARMACIA := Rect2i(20, 15, 7, 4)
## Da dove entrano i morti, per lato (0 sinistra, 1 destra, 2 alto, 3 basso): il benzinaio e la strada, la strada, il ponte, il cortile.
const INGRESSI: Array = [[Vector2i(0, 7), Vector2i(0, 8), Vector2i(0, 11), Vector2i(0, 12)], [Vector2i(27, 11), Vector2i(27, 12)], [Vector2i(23, 0), Vector2i(24, 0)], [Vector2i(5, 19), Vector2i(6, 19)]]
## In fondo alla galleria: si apre dopo la decima orda.
const USCITA: Array[Vector2i] = [Vector2i(12, 19), Vector2i(13, 19), Vector2i(14, 19)]
## Pezzi grossi disegnati qui sotto (_mezzi), non modelli: [caselle, com'e coperto chi ci sta dietro]. "" = piccolo.
const JEEP: Array[Vector2i] = [Vector2i(18, 12), Vector2i(19, 12)]
const CISTERNA: Array[Vector2i] = [Vector2i(1, 9), Vector2i(2, 9), Vector2i(3, 9), Vector2i(4, 9)]
const POMPE: Array[Vector2i] = [Vector2i(2, 7), Vector2i(4, 7)]
const FALO := Vector2i(18, 6)            # a destra, davanti alla tenda: a sinistra resta un passaggio largo due (Nicholas, 27/12/2026)
const PANNELLI: Array[Vector2i] = [Vector2i(9, 1), Vector2i(10, 1)]


func _init() -> void:
	nome = "Presidio"; stipiti = Color(0.17, 0.18, 0.19); dimensione = Vector2i(28, 20); lastra = 4; base = TERRA; spessore = 0.16
	partenze = [[Vector2i(14, 5), Vector2i(12, 6), Vector2i(17, 6), Vector2i(10, 6), Vector2i(14, 3), Vector2i(18, 7)], [Vector2i(0, 11), Vector2i(27, 11), Vector2i(23, 0), Vector2i(5, 19), Vector2i(0, 7), Vector2i(27, 12)]]
	casse_carte = [Vector2i(15, 1), Vector2i(24, 5), Vector2i(0, 15), Vector2i(10, 19), Vector2i(27, 14), Vector2i(16, 14)]
	pattuglia = [[Vector2i(14, 9), Vector2i(8, 10), Vector2i(5, 8)], [Vector2i(14, 9), Vector2i(12, 7), Vector2i(14, 5)]]


func _shader() -> Shader: return load("res://mappe/presidio.gdshader")
func tavola(pulita: Board) -> TavolaZombie: return TavolaZombie.nuova(pulita, finestre)


func dove(c: Vector2i) -> String:
	if METRO.has_point(c): return "NELLA METROPOLITANA"
	if board.ponti.has(c): return "SULLA PASSERELLA"
	if board.quota(c) in [3, 5]: return "SULLA SALITA"
	if CASA.has_point(c): return "SUL TETTO" if board.quota(c) == TETTO else "IN CASA"
	if TORRE.has_point(c): return "SULLA TORRE"
	if CAMPO.has_point(c): return "AL CAMPO"
	if COLLINA.has_point(c): return "SULLA COLLINA"
	if PONTE.has_point(c): return "SUL PONTE" if board.quota(c) == SU else "SOTTO IL PONTE"
	if OFFICINA.has_point(c): return "IN OFFICINA"
	if BENZINA.has_point(c): return "AL BENZINAIO"
	if FARMACIA.has_point(c): return "IN FARMACIA"
	if AUTOBUS.has_point(c): return "NELL'AUTOBUS"
	return "SULLA STRADA" if STRADA.has_point(c) else ""


## Su cosa si cammina, per i passi (AudioGioco).
static func superficie(p: Vector3) -> String:
	var c := Vector2i(clampi(floori(p.x), 0, 27), clampi(floori(p.z), 0, 19)); var s: String = PIANTA[c.y][c.x]
	if METRO.has_point(c) or PONTE.has_point(c) or OFFICINA.has_point(c) or BENZINA.has_point(c) or FARMACIA.has_point(c): return "legno" if s == "-" else "cemento"
	if s in "=-56" or CASA.has_point(c): return "legno"
	if COLLINA.has_point(c) or s == "3": return "terra"
	return "asfalto" if STRADA.has_point(c) else ("erba" if c.x < 9 or c.x > 19 else "cemento")


func _layout() -> void:
	walls.clear(); doors.clear(); finestre.clear(); fessure.clear(); muri.clear()
	board.suolo = TERRA; board.quote.clear(); board.ponti.clear(); board.muri_su.clear()
	for y in dimensione.y: for x in dimensione.x:
		var c := Vector2i(x, y); var s: String = PIANTA[y][x]; board.quote[c] = {"=": TETTO, "-": SU}.get(s, int(s))
		if s in "=-": board.ponti[c] = true
	for x in dimensione.x: board.add_wall(Vector2i(x, -1), Vector2i(x, 0)); board.add_wall(Vector2i(x, dimensione.y - 1), Vector2i(x, dimensione.y))   # il bordo del diorama
	for y in dimensione.y: board.add_wall(Vector2i(-1, y), Vector2i(0, y)); board.add_wall(Vector2i(dimensione.x - 1, y), Vector2i(dimensione.x, y))
	# A, la casa: dietro il tetto, davanti le stanze aperte
	_colonna(7, 3, "#V#", "casa"); _colonna(13, 3, "#P#", "casa"); _riga(5, 8, "#V#PV#", "casa")
	# E, l'officina: il portone verso il cortile, una porta verso le pompe
	_riga(1, 0, "######", "officina"); _colonna(5, 2, "#PP#", "officina"); _riga(5, 0, "#V#PV#", "officina")
	# C, l'autobus di traverso: una porta davanti, dietro e sfondato
	_riga(10, 11, "V#VVV", "autobus"); _riga(11, 11, "#PVV#", "autobus"); _colonna(10, 11, "#", "autobus"); _colonna(15, 11, "P", "autobus")
	# B, la farmacia: vetrina sulla strada, l'angolo in fondo e crollato
	_riga(14, 20, "VPVVPV#", "farmacia"); _colonna(19, 15, "#V##", "farmacia"); _colonna(26, 15, "#RR", "farmacia"); _riga(18, 20, "#####RR", "farmacia")
	# i muretti del cortile
	_riga(13, 0, "###..###", "muretto"); _colonna(3, 16, "##", "muretto")
	# scale: di fianco non si scende
	for f in [[11, 16], [14, 16], [8, 8], [10, 8], [15, 8], [17, 8], [21, 8], [25, 8], [8, 3]]: board.add_salto(Vector2i(f[0], f[1]), Vector2i(f[0] + 1, f[1]))
	board.add_salto(Vector2i(19, 1), Vector2i(19, 2))
	board.chiudi_salti()


func _props() -> Array:
	# modello, caselle, rotazione. Libere le caselle davanti a porte, scale, finestre e ingressi
	var out := _posa([
		# A, la casa: cucina e dispensa; sul tetto acqua e sacchi
		["p_cucina_m", [Vector2i(10, 3)], 0], ["p_libreria_m", [Vector2i(12, 3)], 0], ["p_tavolo_m", [Vector2i(10, 5)], 8], ["p_cassapanca_m", [Vector2i(13, 5)], 180], ["p_stufa_m", [Vector2i(8, 5)], 180],
		["p_serbatoio_m", [Vector2i(8, 1)], 0], ["p_sacchi_m", [Vector2i(12, 1)], 0], ["p_munizioni_m", [Vector2i(13, 1)], 6],
		# H, il campo
		["p_cassa_m", [Vector2i(15, 1)], -6], ["p_tenda_m", [Vector2i(16, 4), Vector2i(17, 4), Vector2i(18, 4), Vector2i(16, 5), Vector2i(17, 5), Vector2i(18, 5)], 0], ["p_taniche_m", [Vector2i(19, 1)], 70], ["p_sacchi_m", [Vector2i(13, 7)], 0], ["p_sacchi_m", [Vector2i(8, 7)], 0], ["p_sacchi_m", [Vector2i(7, 7)], 0],
		# E, l'officina
		["p_scrivania_m", [Vector2i(0, 2)], 0], ["p_officina_m", [Vector2i(2, 2), Vector2i(3, 2)], 0], ["p_scaffale_m", [Vector2i(4, 2), Vector2i(5, 2)], 0], ["p_armadietti_m", [Vector2i(0, 5)], 90], ["p_gomme_m", [Vector2i(5, 5)], 20], ["p_barile_m", [Vector2i(2, 5)], 0],
		["p_barile_m", [Vector2i(5, 8)], 0], ["p_gomme_m", [Vector2i(5, 0)], 0], ["p_masso_m", [Vector2i(3, 0)], 0], ["p_albero_spoglio_m", [Vector2i(1, 0)], 40],
		# C, il blocco stradale
		["p_jersey_m", [Vector2i(9, 11)], 90], ["p_jersey_m", [Vector2i(9, 12)], 84], ["p_jersey_m", [Vector2i(17, 10)], 90], ["p_frisia_m", [Vector2i(7, 13)], 20], ["p_frisia_m", [Vector2i(22, 10)], -15], ["p_sacchi_m", [Vector2i(13, 13)], 0], ["p_sacchi_m", [Vector2i(14, 13)], 0],
		["p_furgone_m", [Vector2i(23, 13), Vector2i(24, 13), Vector2i(25, 13)], 90], ["p_fusca_m", [Vector2i(3, 13), Vector2i(4, 13)], 0], ["p_lampione_m", [Vector2i(18, 14)], 180], ["p_cassa_m", [Vector2i(16, 14)], 5],
		# F, il ponte, e quello che c'e sotto
		["p_fusca_m", [Vector2i(24, 2), Vector2i(25, 2)], 8], ["p_jersey_m", [Vector2i(23, 4)], 0], ["p_macerie_m", [Vector2i(25, 6)], 0], ["p_cassa_m", [Vector2i(24, 5)], 12], ["p_macerie_m", [Vector2i(23, 5)], 80],
		["p_masso_m", [Vector2i(20, 0)], 30], ["p_masso_m", [Vector2i(21, 0)], 200], ["p_tronco_m", [Vector2i(20, 1), Vector2i(21, 1)], 0], ["p_albero_spoglio_m", [Vector2i(27, 2)], 90], ["p_masso_m", [Vector2i(26, 0)], 0], ["p_gomme_m", [Vector2i(27, 7)], 0],
		# B, la farmacia
		["p_farmaci_m", [Vector2i(20, 17), Vector2i(20, 18)], 0], ["p_farmaci_m", [Vector2i(24, 16), Vector2i(24, 17)], 0], ["p_scaffale_m", [Vector2i(22, 16), Vector2i(22, 17)], 90], ["p_banco_farmacia_m", [Vector2i(22, 18), Vector2i(23, 18)], 180], ["p_macerie_m", [Vector2i(26, 18)], 30], ["p_armadietti_m", [Vector2i(26, 15)], -90],
		["p_cassa_m", [Vector2i(27, 14)], -8], ["p_mattoni_m", [Vector2i(27, 18)], 40], ["p_albero_m", [Vector2i(18, 18)], 0],
		# il cortile
		["p_cassa_m", [Vector2i(0, 15)], 4], ["p_cassa_m", [Vector2i(10, 19)], -4], ["p_moto_m", [Vector2i(2, 17)], 60], ["p_albero_spoglio_m", [Vector2i(1, 18)], 200], ["p_containerB_m", [Vector2i(8, 15), Vector2i(9, 15), Vector2i(8, 16), Vector2i(9, 16), Vector2i(8, 17), Vector2i(9, 17), Vector2i(8, 18), Vector2i(9, 18)], 0], ["p_pallet_m", [Vector2i(6, 15)], 5], ["p_gomme_m", [Vector2i(4, 18)], 0], ["p_macerie_m", [Vector2i(16, 18)], 0]])
	for c in JEEP + CISTERNA: board.add_crate(c, "terra")
	for c in POMPE + PANNELLI + ([FALO] as Array[Vector2i]): board.add_crate(c, "basso")
	var fissi: Dictionary = Bottino.FISSI[nome]; for c: Vector2i in fissi: if fissi[c] == Bottino.MILITARE: board.add_crate(c, "basso")   # il modello e CassaMilitare
	return out


# --- vista

enum Z {ERBA, STRADA, METRO, PIAZZALE, CASA, OFFICINA, CAMPO, FARMACIA, MARCIAPIEDE, PONTE, TETTO, BUS}   # le zone di presidio.gdshader
enum P {VERNICE = 12, CEMENTO, VETRO, GOMMA}      # COLOR.r * 16, dopo quelli di MappaCostruita.T
enum V {ACCIAIO, GIALLO, OLIVA, BIANCO, ROSSO, ACQUA, BLU, NERO, STRISCE}   # la vernice (_tinta)
const H2 := SU * M                # la collina e il ponte
const H3 := TETTO * M             # il tetto e la torre
## Le lampade: dove, che colore, forza, raggio. Fuori e freddo e buio: si legge dove c'e una luce.
const FUOCO := Color(1.0, 0.56, 0.18); const CALDA := Color(1.0, 0.62, 0.30); const VERDE := Color(0.32, 1.0, 0.58); const ROSSA := Color(1.0, 0.20, 0.10); const FREDDA := Color(0.72, 0.86, 1.0)
const LUCI := [
	[Vector3(FALO.x + 0.5, H2 + 0.75, FALO.y + 0.5), CALDA, 2.6, 4.2], [Vector3(9.3, H2 + 1.7, 5.7), Color(1.0, 0.76, 0.48), 3.3, 5.2], [Vector3(18.0, H3 + 0.9, 2.0), FREDDA, 1.2, 2.8],
	[Vector3(3.0, G + 1.25, 3.9), FREDDA, 1.4, 3.6], [Vector3(3.0, G + 1.7, 7.4), FREDDA, 1.6, 3.8],
	[Vector3(13.4, G + 0.9, 11.6), CALDA, 1.0, 2.6], [Vector3(18.4, G + 1.9, 13.6), CALDA, 2.0, 4.0], [Vector3(9.6, G + 0.25, 13.0), ROSSA, 1.7, 2.8], [Vector3(21.5, G + 0.25, 11.2), ROSSA, 1.7, 2.8],
	[Vector3(24.7, H2 + 1.25, 2.9), FUOCO, 4.4, 5.6], [Vector3(23.6, G + 1.1, 16.6), VERDE, 1.2, 3.6], [Vector3(20.6, G + 1.4, 14.4), VERDE, 1.6, 2.8],
	[Vector3(13.5, G + 0.7, 16.2), CALDA, 1.5, 3.0], [Vector3(13.5, 0.95, 18.6), VERDE, 0.75, 2.6], [Vector3(4.6, G + 1.3, 17.2), CALDA, 1.4, 3.4],
	[Vector3(12.4, H2 + 1.7, 5.5), Color(1.0, 0.76, 0.48), 2.8, 4.8]]

const BLU := Vector3(24.6, G + 1.42, 13.5)      # il lampeggiante sul furgone (AmbientePresidio)
## Le luci che si specchiano nell'asfalto bagnato: dove, che colore, quanto. Dieci: tante quante ne legge presidio.gdshader.
const SPECCHI := [[Vector3(18.4, G + 1.7, 13.9), CALDA, 1.1], [Vector3(20.35, G + 1.42, 14.8), VERDE, 0.9], [Vector3(9.6, G + 0.2, 13.0), ROSSA, 1.3], [Vector3(21.5, G + 0.2, 11.2), ROSSA, 1.3], [Vector3(24.9, H2 + 0.7, 2.6), FUOCO, 1.5],
	[Vector3(3.5, G + 1.8, 7.0), FREDDA, 0.9], [Vector3(11.6, G + 1.6, 15.75), FREDDA, 0.75], [Vector3(10.9, G + 0.4, 11.9), CALDA, 0.8], [Vector3(18.0, G + 0.5, 12.3), CALDA, 0.9], [BLU, Color(0.16, 0.38, 1.0), 0.8]]


func _arch(w: bool) -> ShaderMaterial:
	var m := super(w); m.set_shader_parameter("specchi", SPECCHI.map(func(s: Array) -> Vector4: return Vector4(s[0].x, s[0].y, s[0].z, s[2]))); m.set_shader_parameter("specchi_tinta", SPECCHI.map(func(s: Array) -> Vector3: return Vector3(s[1].r, s[1].g, s[1].b))); return m


func _zona(c: Vector2i) -> int:
	if METRO.has_point(c): return Z.METRO
	if AUTOBUS.has_point(c): return Z.BUS
	if CASA.has_point(c): return Z.CASA
	if PONTE.has_point(c) and board.quota(c) > TERRA: return Z.PONTE
	if CAMPO.has_point(c) or (COLLINA.has_point(c) and c.y >= 6): return Z.CAMPO
	if OFFICINA.has_point(c): return Z.OFFICINA
	if BENZINA.has_point(c): return Z.PIAZZALE
	if STRADA.has_point(c): return Z.STRADA
	if FARMACIA.has_point(c): return Z.FARMACIA
	return Z.MARCIAPIEDE if (c.y in [9, 14] or (c.y >= 14 and c.x in range(10, 20))) and not c.x in range(9, 11) else Z.ERBA


## Quanto manca al rettangolo, in caselle.
static func _fuori(r: Rect2i, p: Vector2) -> float: return (Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0))).length()


func _altezza(p: Vector2) -> float:
	var c := Vector2i(clampi(floori(p.x), 0, dimensione.x - 1), clampi(floori(p.y), 0, dimensione.y - 1)); var z := _zona(c); var gr := _rumore.get_noise_2d(p.x * 14.0, p.y * 14.0)
	if z == Z.METRO: return 0.0
	var h := G - 0.01 + (minf(gr, 0.0) * 0.05 if z in [Z.ERBA, Z.CAMPO] else 0.0)
	var su := 1.0 - smoothstep(0.0, 0.42, _fuori(COLLINA, p) + 0.10 * gr)
	for x in [9, 16]: if p.x > x + 0.02 and p.x < x + 1.98 and p.y > 7.0: su = 1.0 - clampf((p.y - 7.75) / 1.5, 0.0, 1.0)   # le due salite
	return h + su * (H2 - G)


## La terra tagliata sul bordo: segue la collina e la galleria.
func _taglio() -> void:
	for x in dimensione.x: for y in [0, dimensione.y - 1]:
		var c := Vector2i(x, y); var h: float = (H2 if COLLINA.has_point(c) else (0.0 if METRO.has_point(c) else G)) - 0.03
		if h > 0.0: _blocco(Vector3(x + 0.5, h / 2, 0.02 if y == 0 else dimensione.y - 0.02), Vector3(1, h, 0.05), T.TAGLIO)
	for y in dimensione.y: for x in [0.02, dimensione.x - 0.02]: _blocco(Vector3(x, (G - 0.03) / 2, y + 0.5), Vector3(0.05, G - 0.03, 1), T.TAGLIO)


func _vernice(centro: Vector3, g: Vector3, quale: int, b := Basis.IDENTITY, tipo: int = P.VERNICE) -> void: _tinta = quale; _blocco(centro, g, tipo, b); _tinta = 0


func _costruzioni() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 12
	for w in muri: _parete(w, r)
	_casa(r); _torre(); _passerelle(r); _ponte(r); _officina(r); _benzinaio(); _autobus(); _mezzi(); _farmacia(r); _metro(); _campo(r)
	for k in _pezzi: _nodo(_pezzi[k])
	_pezzi.clear()


func _parete(w: Array, r: RandomNumberGenerator) -> void:
	var a: Vector2i = w[0]; var z: Vector2i = w[1]; var stile: String = w[2]; var come: String = w[3]
	if stile == "autobus": return   # tutto in _autobus
	var p := (Vector3(a.x, 0, a.y) + Vector3(z.x, 0, z.y)) / 2 + Vector3(0.5, mini(board.quota(a), board.quota(z)) * M, 0.5); if stile == "casa": p.y = H2
	var l := Vector3(0, 0, 1) if a.y == z.y else Vector3(1, 0, 0); var s := Vector3(1, 0, 1) - l; var h := WALL_H
	if come == "porta":
		for k in [-1, 1]: if not _porta_accanto(w, a, k): _vernice(p + l * 0.46 * k + Vector3(0, h / 2, 0), l * 0.09 + s * 0.20 + Vector3(0, h + 0.03, 0), V.NERO if stile != "farmacia" else V.ACQUA)
		return
	match stile:
		"casa":
			if come == "muro": _blocco(p + Vector3(0, h / 2, 0), l * 1.0 + s * 0.17 + Vector3(0, h, 0), T.MATTONI); _blocco(p + Vector3(0, h + 0.02, 0), l * 1.04 + s * 0.23 + Vector3(0, 0.05, 0), P.CEMENTO)
			rivestimenti[a + z + Vector2i.ONE] = "sassi"
		"officina":
			rivestimenti[a + z + Vector2i.ONE] = "lamiera"
			if come == "muro":
				_blocco(p + Vector3(0, 0.15, 0), l + s * 0.18 + Vector3(0, 0.30, 0), P.CEMENTO); _blocco(p + Vector3(0, 0.64, 0), l * 0.99 + s * 0.10 + Vector3(0, 0.68, 0), T.LAMIERA)
				_vernice(p + Vector3(0, 0.99, 0), l + s * 0.16 + Vector3(0, 0.05, 0), V.BLU); _vernice(p + l * 0.5 + Vector3(0, 0.5, 0), l * 0.08 + s * 0.17 + Vector3(0, 1.0, 0), V.BLU)
		"farmacia":
			rivestimenti[a + z + Vector2i.ONE] = "cemento"
			if come == "muro": _tinta = V.ACQUA; _blocco(p + Vector3(0, 0.25, 0), l + s * 0.17 + Vector3(0, 0.50, 0), P.CEMENTO); _tinta = V.BIANCO; _blocco(p + Vector3(0, 0.71, 0), l + s * 0.15 + Vector3(0, 0.42, 0), P.CEMENTO); _tinta = 0
			elif come == "rotto": for i in 4: var q := r.randf_range(0.06, 0.30); _blocco(p + l * (-0.38 + 0.25 * i) + Vector3(0, q / 2, 0), l * 0.24 + s * 0.16 + Vector3(0, q, 0), P.CEMENTO)
		"muretto":
			rivestimenti[a + z + Vector2i.ONE] = "cemento"; _blocco(p + Vector3(0, h / 2 - 0.02, 0), l + s * 0.14 + Vector3(0, h - 0.04, 0), P.CEMENTO); _blocco(p + Vector3(0, h, 0), l * 1.02 + s * 0.22 + Vector3(0, 0.06, 0), P.CEMENTO)


## Il cornicione di un piano alto dove sotto si cade: basso, ci si spara sopra.
func _bordi(area: Rect2i, y: float, disegna: Callable) -> void:
	for cx in range(area.position.x, area.end.x): for cy in range(area.position.y, area.end.y): for d in Board.DIRS:
		var c := Vector2i(cx, cy)
		if roundi(y / M) == board.quota(c) and board._salti.has(board._edge(c, c + d)) or (roundi(y / M) == board.quota(c) and not board.in_bounds(c + d)): var n := Vector3(d.x, 0, d.y); disegna.call(Vector3(cx + 0.5, y, cy + 0.5) + n * 0.45, Vector3(absf(n.z), 0, absf(n.x)), n)


## A: mattoni, il tetto piano dove si sta di guardia, davanti le stanze aperte.
func _casa(r: RandomNumberGenerator) -> void:
	var dietro := Rect2i(8, 1, 6, 2)
	_blocco(Vector3(11, (H2 + H3) / 2 - 0.06, 2), Vector3(6, H3 - H2 - 0.12, 2), T.MATTONI); _tinta = V.NERO; _blocco(Vector3(11, H3 - 0.06, 2), Vector3(6.06, 0.12, 2.06), P.CEMENTO); _tinta = 0
	_bordi(dietro, H3, func(p: Vector3, l: Vector3, n: Vector3) -> void: _blocco(p + Vector3(0, 0.13, 0), l + n.abs() * 0.12 + Vector3(0, 0.26, 0), T.MATTONI); _blocco(p + Vector3(0, 0.28, 0), l * 1.02 + n.abs() * 0.18 + Vector3(0, 0.05, 0), P.CEMENTO))
	for x in 5: for f in 2: _sacco(Vector3(9.4 + x * 0.93 + 0.18 * f, H3 + 0.36 + 0.11 * f, 2.94), r.randf_range(-0.15, 0.15))
	# le finestre della facciata interna: una accesa, le altre sbarrate
	for i in 3:
		var p := Vector3(9.6 + i * 1.7, H2 + 0.70, 3.01); _vernice(p, Vector3(0.62, 0.46, 0.04), 1 if i == 1 else 0, Basis.IDENTITY, P.VETRO); _blocco(p + Vector3(0, -0.27, 0.03), Vector3(0.76, 0.06, 0.12), P.CEMENTO)
		if i != 1: for k in 3: _blocco(p + Vector3(0, 0.15 - 0.15 * k, 0.05), Vector3(0.80, 0.10, 0.035), T.GRIGIO, Basis(Vector3.BACK, r.randf_range(-0.12, 0.12)))
	_scala(Vector2i(8, 3))
	# i pannelli solari, inclinati verso la strada
	for c in PANNELLI:
		var p := Vector3(c.x + 0.5, H3 + 0.36, c.y + 0.5); var b := Basis(Vector3.RIGHT, 0.55); _vernice(p, Vector3(0.90, 0.05, 0.80), V.BIANCO, b); _vernice(p + b.y * 0.03, Vector3(0.84, 0.02, 0.74), V.BLU, b)
		for k in [-1, 1]: _trave(Vector3(p.x + 0.35 * k, H3, p.z - 0.25), Vector3(p.x + 0.35 * k, H3 + 0.52, p.z - 0.28), 0.05, T.FERRO); for q in [-0.14, 0.14]: _vernice(p + b * Vector3(q * 3 * (1 if k > 0 else 0.0), 0.045, 0), Vector3(0.015, 0.005, 0.74), V.BIANCO, b)
	for k in 3: _trave(Vector3(13.7, H3 + 0.02, 1.3), Vector3(13.7, H3 + 1.5, 1.3), 0.05, T.FERRO); _trave(Vector3(13.4, H3 + 0.95 + 0.2 * k, 1.3), Vector3(14.0, H3 + 0.95 + 0.2 * k, 1.3), 0.03, T.FERRO)   # l'antenna


## D: quattro gambe di ferro, il ripiano, il faro.
func _torre() -> void:
	var a := Vector3(17, H2, 1); var b := Vector3(19, H3, 3)
	for x in [a.x + 0.08, b.x - 0.08]: for z in [a.z + 0.08, b.z - 0.08]: _blocco(Vector3(x, (H2 + H3) / 2, z), Vector3(0.13, H3 - H2, 0.13), T.FERRO)
	for z in [a.z + 0.08, b.z - 0.08]: _trave(Vector3(a.x + 0.1, H2 + 0.05, z), Vector3(b.x - 0.1, H3 - 0.1, z), 0.06, T.FERRO); _trave(Vector3(b.x - 0.1, H2 + 0.05, z), Vector3(a.x + 0.1, H3 - 0.1, z), 0.06, T.FERRO)
	for x in [a.x + 0.08, b.x - 0.08]: _trave(Vector3(x, H2 + 0.05, a.z + 0.1), Vector3(x, H3 - 0.1, b.z - 0.1), 0.06, T.FERRO)
	for i in 8: _blocco(Vector3(18, H3 - 0.03, 1.125 + 0.25 * i), Vector3(2.0, 0.06, 0.235), T.GRIGIO)
	_vernice(Vector3(18, H2 + 0.45, 2.96), Vector3(1.5, 0.75, 0.03), V.STRISCE)
	_bordi(TORRE, H3, func(p: Vector3, l: Vector3, n: Vector3) -> void:
		for k in [-1, 1]: _blocco(p + l * 0.46 * k + Vector3(0, 0.22, 0), Vector3(0.06, 0.44, 0.06), T.FERRO)
		_blocco(p + Vector3(0, 0.20, 0), l * 0.98 + n.abs() * 0.03 + Vector3(0, 0.36, 0), T.LAMIERA))
	_scala(Vector2i(19, 2))


func _passerelle(r: RandomNumberGenerator) -> void:
	for c: Vector2i in board.ponti:
		var y := board.quota(c) * M; var lungo := Vector3(0, 0, 1) if c.y == 5 else Vector3(1, 0, 0); var lato := Vector3(1, 0, 1) - lungo; var o := Vector3(c.x + 0.5, y, c.y + 0.5)
		for i in 5: _blocco(o + lungo * (-0.4 + 0.2 * i) + Vector3(0, -0.03 + r.randf_range(-0.012, 0.004), 0), lungo * 0.18 + lato * r.randf_range(0.80, 0.92) + Vector3(0, 0.05, 0), T.GRIGIO, Basis(Vector3.UP, r.randf_range(-0.05, 0.05)))
		for s in [-1, 1]:
			_blocco(o + lato * 0.36 * s + Vector3(0, -0.10, 0), lungo * 1.02 + lato * 0.07 + Vector3(0, 0.09, 0), T.FERRO); _blocco(o + lato * 0.44 * s + Vector3(0, 0.40, 0), lungo * 1.02 + lato * 0.025 + Vector3(0, 0.025, 0), T.FERRO); _blocco(o + lato * 0.44 * s + Vector3(0, 0.19, 0), lungo * 0.04 + lato * 0.04 + Vector3(0, 0.42, 0), T.FERRO)


## F: l'autostrada spezzata. Il moncone a nord, il varco, la lastra caduta che fa da salita.
func _ponte(r: RandomNumberGenerator) -> void:
	for t in [[0.0, 5.0], [6.0, 8.0]]:
		var z0: float = t[0]; var z1: float = t[1]; var m := (z0 + z1) / 2; var g := z1 - z0
		_vernice(Vector3(24, H2 - 0.02, m), Vector3(4, 0.04, g), V.NERO, Basis.IDENTITY, P.CEMENTO); _blocco(Vector3(24, H2 - 0.17, m), Vector3(4.1, 0.26, g), P.CEMENTO)
		for x in [22.7, 25.3]: _blocco(Vector3(x, H2 - 0.42, m), Vector3(0.32, 0.26, g), P.CEMENTO)
	for z in [2.0, 7.0]:
		for x in [22.8, 25.2]: _tondo(Vector3(x, (G + H2) / 2 - 0.25, z), 0.27, H2 - G - 0.5, Vector3.UP, P.CEMENTO)
	for z in [5.0, 6.0]:   # i ferri che escono dalla rottura
		var d := 1.0 if z == 5.0 else -1.0
		for i in 9: var x := 23.15 + 0.32 * i; _trave(Vector3(x, H2 - 0.15, z - 0.05 * d), Vector3(x + r.randf_range(-0.10, 0.10), H2 - 0.15 - r.randf_range(0.0, 0.22), z + d * r.randf_range(0.14, 0.34)), 0.025, T.FERRO)
		for i in 7: var q := r.randf_range(0.16, 0.38); _blocco(Vector3(23.2 + 0.42 * i, H2 - 0.14, z + 0.05 * d), Vector3(q, 0.20, q), P.CEMENTO, Basis(Vector3(r.randf(), 1, r.randf()).normalized(), r.randf() * PI))
	# la lastra inclinata
	var a := Vector3(24, H2 - 0.09, 7.86); var b := Vector3(24, G - 0.07, 9.22); var inc := (b - a).normalized(); var bs := Basis(Vector3.RIGHT, inc.cross(Vector3.RIGHT), inc)
	_vernice((a + b) / 2, Vector3(4.0, 0.16, a.distance_to(b)), V.NERO, bs, P.CEMENTO)
	# i guardrail, ammaccati
	for t in [[0.0, 5.0], [6.0, 8.0]]:
		for x in [22.06, 25.94]:
			for i in int(t[1] - t[0]):
				var z: float = t[0] + i + 0.5
				if x < 23 and z > 2.0 and z < 3.0: continue   # qui arriva la passerella
				_vernice(Vector3(x, H2 + 0.30, z), Vector3(0.05, 0.17, 1.0), V.BIANCO, Basis(Vector3.UP, r.randf_range(-0.05, 0.05))); _blocco(Vector3(x, H2 + 0.17, z), Vector3(0.07, 0.36, 0.07), T.FERRO)


func _officina(r: RandomNumberGenerator) -> void:
	for z in [2.0, 6.0]: for x in [0.1, 5.95]: _vernice(Vector3(x, G + 0.85, z), Vector3(0.15, 1.7, 0.15), V.BLU)
	for z in [2.0, 6.0]: _trave(Vector3(0.1, G + 1.65, z), Vector3(3, G + 2.0, z), 0.10, T.FERRO); _trave(Vector3(3, G + 2.0, z), Vector3(5.95, G + 1.65, z), 0.10, T.FERRO)
	_trave(Vector3(3, G + 2.0, 1.9), Vector3(3, G + 2.0, 6.1), 0.10, T.FERRO)
	for i in 4: _blocco(Vector3(0.75 + i * 0.75, G + 1.77 + i * 0.087, 2.32), Vector3(0.74, 0.03, 0.75), T.LAMIERA, Basis(Vector3.BACK, 0.12))   # quel che resta del tetto
	# la saracinesca, mezza alzata e storta
	for i in 4: _vernice(Vector3(5.97, G + 1.05 + 0.13 * i, 4.0), Vector3(0.05, 0.12, 1.94), V.ACCIAIO, Basis(Vector3.RIGHT, 0.03))
	for x in [1.5]: for k in [-1, 1]: _vernice(Vector3(x, G + 0.012, 4 + 0.62 * k), Vector3(2.2, 0.02, 0.10), V.GIALLO)
	for i in 3: _tondo(Vector3(0.35, G + 0.10 + 0.17 * i, 3.55 + r.randf_range(-0.04, 0.04)), 0.27, 0.16, Vector3.UP, P.GOMMA)


## E: due pompe, la pensilina sfondata e l'autocisterna.
func _benzinaio() -> void:
	for c in POMPE:
		var p := Vector3(c.x + 0.5, G, c.y + 0.5); _blocco(p + Vector3(0, 0.06, 0), Vector3(0.86, 0.12, 0.60), P.CEMENTO); _vernice(p + Vector3(0, 0.52, 0), Vector3(0.42, 0.82, 0.30), V.ROSSO); _vernice(p + Vector3(0, 0.98, 0), Vector3(0.48, 0.13, 0.36), V.BIANCO)
		for k in [-1, 1]: _vernice(p + Vector3(0, 0.70, 0.155 * k), Vector3(0.30, 0.18, 0.02), 1 if c.x == 2 else 0, Basis.IDENTITY, P.VETRO); _blocco(p + Vector3(0.24, 0.55, 0.05 * k), Vector3(0.06, 0.30, 0.05), P.GOMMA)
	for x in [2.5, 4.5]: _vernice(Vector3(x, G + 1.0, 6.42), Vector3(0.14, 2.0, 0.14), V.BIANCO)
	_vernice(Vector3(3.5, G + 2.05, 6.55), Vector3(3.6, 0.22, 0.80), V.ROSSO); _vernice(Vector3(3.5, G + 2.05, 6.96), Vector3(3.6, 0.12, 0.02), 3, Basis.IDENTITY, P.VETRO)
	# l'autocisterna lungo la strada: cabina a est
	var o := Vector3(3, G, 9.5); _blocco(o + Vector3(0, 0.30, 0), Vector3(3.7, 0.10, 0.62), T.FERRO)
	_tinta = V.BIANCO; _tondo(o + Vector3(-0.45, 0.78, 0), 0.44, 2.5, Vector3.RIGHT, P.VERNICE, 18); _tinta = V.ROSSO
	for x in [-1.55, -0.45, 0.65]: _tondo(o + Vector3(x, 0.78, 0), 0.455, 0.07, Vector3.RIGHT, P.VERNICE, 18)
	_tinta = 0; _blocco(o + Vector3(-0.45, 1.24, 0), Vector3(2.0, 0.04, 0.24), T.FERRO)
	_vernice(o + Vector3(1.32, 0.62, 0), Vector3(0.86, 0.66, 0.84), V.ROSSO); _vernice(o + Vector3(1.24, 1.08, 0), Vector3(0.66, 0.32, 0.78), V.ROSSO); _vernice(o + Vector3(1.58, 1.07, 0), Vector3(0.03, 0.26, 0.68), 0, Basis.IDENTITY, P.VETRO); for k in [-1, 1]: _vernice(o + Vector3(1.24, 1.07, 0.395 * k), Vector3(0.40, 0.22, 0.02), 0, Basis.IDENTITY, P.VETRO)
	for x in [-1.45, -1.0, 1.32]: for k in [-1, 1]: _ruota(o + Vector3(x, 0.21, 0.36 * k), 0.21, Vector3.BACK)


func _ruota(p: Vector3, raggio: float, asse: Vector3) -> void: _tondo(p, raggio, 0.17, asse, P.GOMMA, 14); _tinta = V.ACCIAIO; _tondo(p, raggio * 0.55, 0.185, asse, P.VERNICE, 10); _tinta = 0


## C: l'autobus di traverso, senza tetto per vederci dentro. Il muso a ovest, dietro e aperto.
func _autobus() -> void:
	var y := G; var z0 := 10.94; var z1 := 12.06
	_vernice(Vector3(13.5, y + 0.02, 11.5), Vector3(5.0, 0.03, 1.08), V.NERO)
	for w in muri:
		if w[2] != "autobus" or w[3] == "finestra": continue
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; var p := (Vector3(a.x, y, a.y) + Vector3(b.x, y, b.y)) / 2 + Vector3(0.5, 0, 0.5); var l := Vector3(0, 0, 1) if a.y == b.y else Vector3(1, 0, 0); var s := Vector3(1, 0, 1) - l
		if w[3] == "muro": _vernice(p + Vector3(0, 0.50, 0), l * 1.0 + s * 0.12 + Vector3(0, 0.90, 0), V.GIALLO)
	for z in [z0, z1]:
		var f := -1.0 if z == z0 else 1.0; _vernice(Vector3(13.5, y + 0.36, z + 0.02 * f), Vector3(5.02, 0.05, 0.11), V.NERO) if z == z0 else _vernice(Vector3(14.5, y + 0.36, z + 0.02 * f), Vector3(3.0, 0.05, 0.11), V.NERO)
		_vernice(Vector3(13.5, y + 1.00, z), Vector3(5.06, 0.14, 0.13), V.GIALLO); for x in [11.75, 15.15]: _ruota(Vector3(x, y + 0.19, z + 0.05 * f), 0.22, Vector3.BACK)
	for x in [11.06, 12.6, 14.2, 15.94]: _vernice(Vector3(x, y + 1.10, 11.5), Vector3(0.10, 0.07, 1.22), V.GIALLO)
	_vernice(Vector3(14.9, y + 1.12, 11.27), Vector3(1.9, 0.04, 0.60), V.GIALLO, Basis(Vector3.RIGHT, 0.10)); _vernice(Vector3(11.5, y + 1.12, 11.5), Vector3(0.9, 0.04, 1.15), V.BIANCO)
	# il muso
	_vernice(Vector3(10.92, y + 0.72, 11.5), Vector3(0.04, 0.42, 0.90), 0, Basis.IDENTITY, P.VETRO); _vernice(Vector3(10.90, y + 0.18, 11.5), Vector3(0.12, 0.16, 1.16), V.NERO)
	for k in [-1, 1]: _vernice(Vector3(10.90, y + 0.36, 11.5 + 0.38 * k), Vector3(0.05, 0.11, 0.16), 3 if k == 1 else 0, Basis.IDENTITY, P.VETRO)
	for x in [12.5, 13.5, 14.5]: _vernice(Vector3(x + 0.33, y + 0.30, 11.17), Vector3(0.10, 0.40, 0.30), V.BLU); _vernice(Vector3(x + 0.18, y + 0.20, 11.17), Vector3(0.28, 0.07, 0.30), V.BLU)


## La jeep dell'esercito, il muso contro le barriere.
func _mezzi() -> void:
	var o := Vector3(19, G, 12.5); _blocco(o + Vector3(0, 0.28, 0), Vector3(1.8, 0.10, 0.60), T.FERRO)
	_vernice(o + Vector3(0, 0.46, 0), Vector3(1.86, 0.30, 0.80), V.OLIVA); _vernice(o + Vector3(-0.62, 0.66, 0), Vector3(0.62, 0.12, 0.72), V.OLIVA); _vernice(o + Vector3(0.22, 0.80, 0), Vector3(0.90, 0.38, 0.74), V.OLIVA); _vernice(o + Vector3(-0.25, 0.82, 0), Vector3(0.04, 0.26, 0.66), 0, Basis(Vector3.BACK, 0.25), P.VETRO)
	for k in [-1, 1]: _vernice(o + Vector3(0.22, 0.84, 0.375 * k), Vector3(0.62, 0.20, 0.02), 0, Basis.IDENTITY, P.VETRO); _vernice(o + Vector3(-0.95, 0.50, 0.26 * k), Vector3(0.03, 0.11, 0.13), 3 if k == -1 else 0, Basis.IDENTITY, P.VETRO); for x in [-0.58, 0.58]: _ruota(o + Vector3(x, 0.22, 0.38 * k), 0.23, Vector3.BACK)
	_vernice(o + Vector3(-0.98, 0.34, 0), Vector3(0.08, 0.12, 0.84), V.NERO); _tondo(o + Vector3(0.97, 0.62, 0.05), 0.21, 0.13, Vector3.RIGHT, P.GOMMA, 14); _blocco(o + Vector3(0.25, 1.01, 0), Vector3(0.70, 0.04, 0.60), T.FERRO); _trave(o + Vector3(0.62, 0.95, -0.32), o + Vector3(0.70, 1.75, -0.32), 0.025, T.FERRO)


## B: la croce verde accesa e la pensilina sulla vetrina.
func _farmacia(r: RandomNumberGenerator) -> void:
	var p := Vector3(20.35, G + 1.42, 14.86); _vernice(p, Vector3(0.16, 0.56, 0.09), 5, Basis.IDENTITY, P.VETRO); _vernice(p, Vector3(0.56, 0.16, 0.09), 5, Basis.IDENTITY, P.VETRO); _blocco(p + Vector3(0, -0.42, 0.10), Vector3(0.07, 0.85, 0.07), T.FERRO)
	_vernice(Vector3(23.9, G + 1.04, 14.90), Vector3(5.8, 0.24, 0.12), V.ACQUA); _vernice(Vector3(23.9, G + 1.04, 14.83), Vector3(3.6, 0.10, 0.02), 5, Basis.IDENTITY, P.VETRO)
	for i in 26: var g := r.randf_range(0.07, 0.24); _blocco(Vector3(26.6 + r.randf_range(-0.7, 1.0), G + g * 0.3, 18.3 + r.randf_range(-1.0, 1.1)), Vector3(g * 1.4, g * 0.7, g), P.CEMENTO if i % 3 else T.MATTONI, Basis(Vector3(r.randf(), 2, r.randf()).normalized(), r.randf() * PI))
	for i in 5: _trave(Vector3(26.9, G + 0.4, 17.2 + 0.3 * i), Vector3(26.9 + r.randf_range(-0.3, 0.3), G + r.randf_range(0.7, 1.05), 17.2 + 0.3 * i + r.randf_range(-0.2, 0.2)), 0.025, T.FERRO)


## G: la scala, le pareti a piastrelle, la ringhiera e l'imbocco della galleria.
func _metro() -> void:
	for z in 4:
		for x in [11.96, 15.04]: _tinta = V.ACQUA; _blocco(Vector3(x, G / 2, 16.5 + z), Vector3(0.10, G, 1), P.CEMENTO); _tinta = V.BIANCO; _blocco(Vector3(x + (0.06 if x < 13 else -0.06), G * 0.70, 16.5 + z), Vector3(0.02, 0.16, 1), P.VERNICE); _tinta = 0
	for x in 3: _scala_di_cemento(Vector2i(12 + x, 16))
	for x in [11.94, 15.06]:
		_blocco(Vector3(x, G + 0.07, 18), Vector3(0.24, 0.14, 4.0), P.CEMENTO); for i in 5: _blocco(Vector3(x, G + 0.32, 16.05 + 0.97 * i), Vector3(0.05, 0.42, 0.05), T.FERRO)
		for y in [0.30, 0.52]: _blocco(Vector3(x, G + y, 18), Vector3(0.04, 0.04, 3.9), T.FERRO)
	# il portale sul bordo e il cartello
	_vernice(Vector3(13.5, G - 0.09, 19.93), Vector3(3.3, 0.22, 0.16), V.NERO); _vernice(Vector3(13.5, G - 0.09, 19.84), Vector3(1.5, 0.10, 0.02), 5, Basis.IDENTITY, P.VETRO)
	var c := Vector3(11.6, G, 15.75); _blocco(c + Vector3(0, 0.75, 0), Vector3(0.09, 1.5, 0.09), T.FERRO); _vernice(c + Vector3(0, 1.62, 0), Vector3(0.66, 0.62, 0.10), V.BLU)
	for f in [-1, 1]:   # una M
		for k in [-1, 1]: _vernice(c + Vector3(0.19 * k, 1.62, 0.06 * f), Vector3(0.08, 0.42, 0.02), 3, Basis.IDENTITY, P.VETRO); _vernice(c + Vector3(0.09 * k, 1.70, 0.06 * f), Vector3(0.07, 0.27, 0.02), 3, Basis(Vector3.BACK, -0.66 * k), P.VETRO)


func _scala_di_cemento(c: Vector2i) -> void:
	for i in 7: var h := G * (7 - i) / 8.0; _blocco(Vector3(c.x + 0.5, h / 2, c.y + 0.07 + i / 7.0), Vector3(1.0, h, 1 / 7.0 + 0.005), P.CEMENTO); _vernice(Vector3(c.x + 0.5, h + 0.004, c.y + 0.125 + i / 7.0), Vector3(1.0, 0.012, 0.03), V.GIALLO)


## H: il falo coi ceppi attorno, la palizzata bassa sul ciglio, le luci appese.
func _campo(r: RandomNumberGenerator) -> void:
	var f := Vector3(FALO.x + 0.5, H2, FALO.y + 0.5)
	for i in 9: var a := TAU * i / 9; _blocco(f + Vector3(cos(a) * 0.32, 0.05, sin(a) * 0.32), Vector3(0.16, 0.13, 0.13), P.CEMENTO, Basis(Vector3.UP, a + r.randf()))
	for i in 5: var a := TAU * i / 5; _trave(f + Vector3(cos(a) * 0.24, 0.05, sin(a) * 0.24), f + Vector3(0, 0.30, 0), 0.06, T.PALI)
	# il ciglio: pali e filo, dove la collina guarda la strada e i fianchi
	for c: Vector2i in board.quote:
		if not COLLINA.has_point(c) or CASA.has_point(c) or board.quota(c) != SU: continue
		for d in Board.DIRS:
			if COLLINA.has_point(c + d) or not board.in_bounds(c + d) or not board._salti.has(board._edge(c, c + d)): continue
			var n := Vector3(d.x, 0, d.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var p := Vector3(c.x + 0.5, H2, c.y + 0.5) + n * 0.42
			for k in [-0.5, 0.0]: _blocco(p + l * k + Vector3(0, 0.22, 0), Vector3(0.07, 0.48 + r.randf_range(-0.05, 0.08), 0.07), T.PALI, Basis(l, r.randf_range(-0.10, 0.10)))
			for y in [0.18, 0.36]: _blocco(p + Vector3(0, y, 0), l * 1.0 + n.abs() * 0.03 + Vector3(0, 0.07, 0), T.GRIGIO, Basis(n, r.randf_range(-0.05, 0.05)))


## Notte di luna fredda, foschia blu; luci calde dove c'e gente, rosse dove c'e pericolo, verdi dove ci si cura e si scappa.
func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.011, 0.016)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.44, 0.55, 0.74); e.ambient_light_energy = 0.62
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.38; e.glow_enabled = true; e.glow_intensity = 0.7; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.68, 0.80, 1.0); s.light_energy = 1.05; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.shadow_blur = 1.4; add_child(s)
	for d in LUCI: _omni(d[0], d[1], d[2] * 1.4, d[3] * 1.12)

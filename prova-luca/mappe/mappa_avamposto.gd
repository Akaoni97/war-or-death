class_name MappaAvamposto
extends Mappa
## Avamposto 24x18 (concept C, 26/12/2026): casa fortificata centrale-sinistra con interni visibili,
## torre di guardia a quota, garage, orto, parcheggio col pickup, recinzione con tre brecce.
## E la mappa di DIFENDI O MUORI: la squadra parte vicino alla casa, i morti entrano dalle brecce
## (e dalle finestre, come nella Sopravvivenza). Il generatore sta in cortile, in mezzo.
##
## La recinzione e un salto (Board.add_salto): non si passa, ma si vede e si spara attraverso,
## e non ripara. Le brecce sono gli unici varchi a terra. La torre e a quota 2 (un piano, Quota):
## si sale dalla scala a quota 1 a sud, da li si guarda oltre muri e recinzione.

const CASA := Rect2i(4, 6, 6, 6)
const GARAGE := Rect2i(15, 3, 5, 3)
const RECINTO := Rect2i(2, 2, 20, 14)        # dentro la recinzione: x 2..21, y 2..15
const ORTO := Rect2i(3, 13, 7, 3)
const PARCHEGGIO := Rect2i(14, 7, 7, 6)
const GENERATORE: Vector2i = Vector2i(12, 10)   # in cortile, a est della casa: da difendere
const PICKUP: Vector2i = Vector2i(19, 8)        # il furgone nel parcheggio: la via di fuga
const TORRE := Vector2i(11, 5)
const SCALA := Vector2i(11, 6)
## Le tre brecce nella recinzione: [casella fuori, casella dentro]. Nord, est, sud.
const BRECCHE: Array = [[Vector2i(16, 1), Vector2i(16, 2)], [Vector2i(22, 9), Vector2i(21, 9)], [Vector2i(7, 16), Vector2i(7, 15)]]

var finestre := []       # tutti i bordi con la finestra: [casella, casella]
var vetrate: FinestreVista


func _init() -> void:
	nome = "Avamposto"; stipiti = Color(0.32, 0.22, 0.13); dimensione = Vector2i(24, 18)
	# la squadra davanti alla porta est della casa, tra torre e generatore
	partenze = [[Vector2i(10, 7), Vector2i(10, 8), Vector2i(10, 9), Vector2i(11, 8), Vector2i(11, 9), Vector2i(10, 10)], [Vector2i(22, 2), Vector2i(22, 5), Vector2i(22, 8), Vector2i(22, 11), Vector2i(22, 14), Vector2i(1, 16)]]
	# bottino lontano dalla casa: garage, parcheggio, orto, giardino, tenda a sud-est
	casse_carte = [Vector2i(19, 5), Vector2i(20, 12), Vector2i(3, 15), Vector2i(3, 5), Vector2i(20, 14)]
	pattuglia = [[Vector2i(16, 2), Vector2i(16, 6), Vector2i(13, 9), Vector2i(12, 11)], [Vector2i(21, 9), Vector2i(17, 9), Vector2i(14, 10), Vector2i(12, 11)]]
	giri = [[[Vector2i(16, 2), Vector2i(16, 7), Vector2i(13, 9), Vector2i(11, 10)], [Vector2i(21, 9), Vector2i(17, 9), Vector2i(14, 10), Vector2i(12, 11)], [Vector2i(7, 15), Vector2i(8, 12), Vector2i(10, 11), Vector2i(11, 10)]], [[Vector2i(16, 2), Vector2i(13, 9)]]]


## La tavola di una partita nuova, con i vetri interi (come MappaSupermercatoZombie).
func tavola(pulita: Board) -> TavolaZombie: return TavolaZombie.nuova(pulita, finestre)


func dove(c: Vector2i) -> String:
	if c == TORRE: return "SULLA TORRE DI GUARDIA"
	if c == SCALA: return "SULLE SCALE"
	if CASA.has_point(c): return "IN CASA"
	if GARAGE.has_point(c): return "IN GARAGE"
	if ORTO.has_point(c): return "NELL'ORTO"
	if PARCHEGGIO.has_point(c): return "NEL PARCHEGGIO"
	if not RECINTO.has_point(c): return "FUORI DALLA RECINZIONE"
	return "IN GIARDINO" if c.y < 6 and c.x < 10 else ""


func _layout() -> void:
	walls.clear(); doors.clear(); finestre.clear(); board.quote.clear(); board.ponti.clear()
	for x in dimensione.x: board.add_wall(Vector2i(x, -1), Vector2i(x, 0)); board.add_wall(Vector2i(x, dimensione.y - 1), Vector2i(x, dimensione.y))   # il bordo del diorama: tagliato, senza muro
	for y in dimensione.y: board.add_wall(Vector2i(-1, y), Vector2i(0, y)); board.add_wall(Vector2i(dimensione.x - 1, y), Vector2i(dimensione.x, y))
	# la recinzione perimetrale, meno le tre brecce
	for x in range(RECINTO.position.x, RECINTO.end.x): _recinzione(Vector2i(x, 1), Vector2i(x, 2)); _recinzione(Vector2i(x, 15), Vector2i(x, 16))
	for y in range(RECINTO.position.y, RECINTO.end.y): _recinzione(Vector2i(1, y), Vector2i(2, y)); _recinzione(Vector2i(21, y), Vector2i(22, y))
	# la casa: soggiorno a ovest, cucina a nord-est, camera a sud-est. Porte a nord, est e sud
	for x in range(CASA.position.x, CASA.end.x):
		_bordo(Vector2i(x, 5), Vector2i(x, 6), "porta" if x == 5 else "finestra" if x == 8 else "muro")
		_bordo(Vector2i(x, 11), Vector2i(x, 12), "finestra" if x == 5 else "porta" if x == 8 else "muro")
	for y in range(CASA.position.y, CASA.end.y):
		_bordo(Vector2i(3, y), Vector2i(4, y), "finestra" if y in [8, 10] else "muro")
		_bordo(Vector2i(9, y), Vector2i(10, y), "porta" if y == 8 else "finestra" if y in [6, 10] else "muro")
	for y in range(CASA.position.y, CASA.end.y): _bordo(Vector2i(6, y), Vector2i(7, y), "porta" if y == 9 else "muro")
	for x in range(7, 10): _bordo(Vector2i(x, 8), Vector2i(x, 9), "porta" if x == 8 else "muro")
	# il garage: portone largo due caselle a sud, una finestra a nord e una a ovest
	for x in range(GARAGE.position.x, GARAGE.end.x):
		_bordo(Vector2i(x, 2), Vector2i(x, 3), "finestra" if x == 18 else "muro")
		_bordo(Vector2i(x, 5), Vector2i(x, 6), "porta" if x in [16, 17] else "muro")
	for y in range(GARAGE.position.y, GARAGE.end.y):
		_bordo(Vector2i(14, y), Vector2i(15, y), "finestra" if y == 4 else "muro")
		_bordo(Vector2i(19, y), Vector2i(20, y), "muro")
	# la torre di guardia: un piano, con la scala a sud
	board.quote[TORRE] = Quota.PIANO; board.quote[SCALA] = 1
	board.chiudi_salti()


## Un bordo di edificio: muro vero, porta (niente muro, stipiti a vista) o finestra (muro per i passi, vetro per vista e colpi).
func _bordo(a: Vector2i, b: Vector2i, come: String) -> void:
	if come == "porta": _wall(a, b, true)
	elif come == "finestra": finestre.append([a, b]); board.add_finestra(a, b)
	else: _wall(a, b)


func _recinzione(a: Vector2i, b: Vector2i) -> void:
	if [a, b] not in BRECCHE and [b, a] not in BRECCHE: board.add_salto(a, b)


## Il portone del garage non ha lo stipite in mezzo.
func _senza_stipite(d: Array, s: int) -> bool: return (d[0] == Vector2i(16, 5) and s == 1) or (d[0] == Vector2i(17, 5) and s == -1)


func _props() -> Array:
	# modello, caselle, rotazione. Solo modelli esistenti; le caselle davanti a porte e finestre restano libere
	var l := [
		# in casa: soggiorno, cucina, camera
		["p_divano_m", [Vector2i(4, 6)], 90], ["p_tavolo_m", [Vector2i(5, 8)], 0], ["p_libreria_m", [Vector2i(6, 11)], 180],
		["p_frigo_m", [Vector2i(7, 6)], 0], ["p_scatoloni_m", [Vector2i(9, 7)], 5],
		["p_letto_m", [Vector2i(7, 11)], 0], ["p_armadio_m", [Vector2i(9, 11)], 180], ["p_scrivania_m", [Vector2i(9, 9)], -90],
		# giardino a nord-ovest e fianco ovest della casa
		["p_albero_m", [Vector2i(3, 3)], 0], ["p_albero_m", [Vector2i(8, 3)], 70], ["p_tenda_m", [Vector2i(6, 4)], -12],
		["p_vaso_m", [Vector2i(5, 3)], 0], ["p_tronco_m", [Vector2i(6, 5), Vector2i(7, 5)], 0], ["p_cassa_armi_m", [Vector2i(3, 5)], 6],
		["p_jersey_m", [Vector2i(2, 7)], 90], ["p_sacchi_m", [Vector2i(2, 9)], 90], ["p_barile_m", [Vector2i(2, 11)], 20],
		# orto a sud e corridoio sotto la casa
		["p_frutta_m", [Vector2i(3, 13)], 0], ["p_barile_m", [Vector2i(9, 13)], 50], ["p_cassa_armi_m", [Vector2i(3, 15)], -5],
		["p_albero_m", [Vector2i(9, 15)], 130], ["p_sacchi_m", [Vector2i(5, 12)], 90], ["p_jersey_m", [Vector2i(13, 12)], 0],
		# cortile: generatore, torre e le sue difese basse
		["p_generatore_m", [GENERATORE], 30], ["p_munizioni_m", [Vector2i(11, 11)], 8], ["p_barile_m", [Vector2i(13, 9)], 0],
		["p_jersey_m", [Vector2i(13, 7)], 90], ["p_sacchi_m", [Vector2i(10, 5)], 90], ["p_sacchi_m", [Vector2i(12, 5)], 90], ["p_faro_m", [Vector2i(12, 6)], -90],
		["p_sacchi_m", [Vector2i(11, 2)], 0], ["p_albero_m", [Vector2i(2, 2)], 40],
		# garage: auto distrutta, banco, gomme e la cassa in fondo
		["p_fusca_m", [Vector2i(16, 3), Vector2i(16, 4)], 90], ["p_banco_m", [Vector2i(19, 3), Vector2i(19, 4)], 90],
		["p_gomme_m", [Vector2i(15, 3)], 15], ["p_munizioni_m", [Vector2i(15, 5)], -8], ["p_cassa_armi_m", [Vector2i(19, 5)], 4],
		["p_cassa_m", [Vector2i(20, 3)], 7], ["p_barile_m", [Vector2i(20, 5)], 65],
		# parcheggio a est: il pickup, un'auto distrutta e ripari sparsi
		["p_furgone_m", [Vector2i(19, 7), PICKUP, Vector2i(19, 9)], 180], ["p_fusca_m", [Vector2i(15, 11), Vector2i(16, 11)], 0],
		["p_jersey_m", [Vector2i(15, 8)], 90], ["p_gomme_m", [Vector2i(17, 8)], -20], ["p_faro_m", [Vector2i(14, 7)], -55],
		["p_barile_m", [Vector2i(17, 12)], 35], ["p_cassa_armi_m", [Vector2i(20, 12)], -6], ["p_sacchi_m", [Vector2i(14, 10)], 90],
		# sud-est: tenda, sacchi e la cassa lontana
		["p_tenda_m", [Vector2i(18, 14)], 18], ["p_cassa_armi_m", [Vector2i(20, 14)], 5], ["p_sacchi_m", [Vector2i(15, 14)], 0],
		["p_albero_m", [Vector2i(14, 15)], 95], ["p_mattoni_m", [Vector2i(17, 15)], 90],
		# fuori dalla recinzione: quel che resta della strada
		["p_fusca_m", [Vector2i(5, 1), Vector2i(6, 1)], 0], ["p_albero_m", [Vector2i(14, 0)], 20], ["p_macerie_m", [Vector2i(17, 1)], 30],
		["p_albero_m", [Vector2i(21, 1)], 80], ["p_fusca_m", [Vector2i(22, 4), Vector2i(22, 5)], 90], ["p_macerie_m", [Vector2i(22, 12)], 110],
		["p_tronco_m", [Vector2i(22, 15), Vector2i(23, 15)], 0], ["p_fusca_m", [Vector2i(18, 16), Vector2i(19, 16)], 0],
		["p_albero_m", [Vector2i(12, 16)], 55], ["p_macerie_m", [Vector2i(6, 16)], 75],
		["p_albero_m", [Vector2i(1, 4)], 10], ["p_masso_m", [Vector2i(1, 10)], 140], ["p_albero_m", [Vector2i(1, 13)], 65]]
	var out := []
	for p in l:
		var centro := Vector3.ZERO; var o := {celle = p[1], nome = p[0], colpi = 0}
		for q: Vector2i in p[1]:
			board.add_crate(q, p[0]); centro += Vector3(q.x + 0.5, board.quota(q) * Quota.MEZZO, q.y + 0.5)
			if Ripari.PEZZO.has(p[0]): board.rompibili[q] = o   # legno, lamiera sottile, sacchi: si distruggono. Cemento, veicoli e casse militari no
		out.append([p[0], centro / p[1].size(), p[2], p[1]])
	return out


## Zone del pavimento (arch.gdshader): 0 asfalto, 2 piastrelle, 3 tappeto, 5 erba, 6 cemento a lastre.
func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	for y in dimensione.y:
		for x in dimensione.x:
			var c := Vector2i(x, y); img.set_pixel(x, y, Color8(_zona(c), marks.get(c, 0), 0, 255))
	return img


func _zona(c: Vector2i) -> int:
	if CASA.has_point(c): return 3 if c.x >= 7 and c.y >= 9 else 2
	if GARAGE.has_point(c) or c == TORRE or c == SCALA: return 6
	if PARCHEGGIO.has_point(c) or c.x >= 22 or (c.y <= 1 and c.x >= 10): return 0
	if not RECINTO.has_point(c): return 5
	if c.y == 2 or c.y == 12 or c.x == 2 or (c.x >= 10 and c.x <= 13 and c.y <= 12): return 6   # sentieri e cortile
	return 5   # giardino, orto e sud-est


# --- vista: dettagli procedurali leggeri, una mesh sola col materiale dei modelli (nebbia compresa)

var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _k := PackedColorArray()
var _u := PackedVector2Array(); var _u2 := PackedVector2Array(); var _t := PackedInt32Array()
const LEGNO := Color(0.52, 0.38, 0.24)
const LEGNO_SCURO := Color(0.38, 0.27, 0.17)
const FERRO := Color(0.42, 0.45, 0.48)
const FILO := Color(1.0, 0.52, 0.14)      # il filo elettrico in cima alla recinzione, acceso dal generatore


func build_view() -> void:
	super(); vetrate = FinestreVista.new(); add_child(vetrate); vetrate.prepara(self)
	_dettagli()


func _dettagli() -> void:
	_v.clear(); _n.clear(); _k.clear(); _u.clear(); _u2.clear(); _t.clear()
	_recinzione_vista(); _torre_vista(); _orto_vista(); _travi(); _parcheggio_vista(); _cavi(); _cespugli()
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _k
	a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_TEX_UV2] = _u2; a[Mesh.ARRAY_INDEX] = _t
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mats[0]; add_child(mi)


## Pali ogni casella e tre fili: quello in cima e elettrico e brilla (tipo 5 in uber.gdshader). Alle brecce il filo e spezzato e un palo e caduto.
func _recinzione_vista() -> void:
	# [da, a, dove si spezza]: il tratto mancante e la breccia
	var lati := [[Vector2(2, 2), Vector2(22, 2), 16.0], [Vector2(2, 16), Vector2(22, 16), 7.0], [Vector2(2, 2), Vector2(2, 16), -1.0], [Vector2(22, 2), Vector2(22, 16), 9.0]]
	for n in lati.size():
		var lato: Array = lati[n]
		var da: Vector2 = lato[0]; var a: Vector2 = lato[1]; var verso := (a - da).normalized(); var lungo := int((a - da).length())
		for i in lungo + 1:
			if n >= 2 and (i == 0 or i == lungo): continue   # gli angoli li hanno gia messi i lati nord e sud
			var p := da + verso * i
			_cubo(Vector3(p.x, 0.47, p.y), Vector3(0.07, 0.94, 0.07), LEGNO_SCURO if i % 2 else LEGNO)
		for h in [0.32, 0.58, 0.86]:
			var pezzi := [[0.0, float(lungo)]] if lato[2] < 0 else [[0.0, lato[2] - (da.x if verso.x > 0 else da.y)], [lato[2] + 1.0 - (da.x if verso.x > 0 else da.y), float(lungo)]]
			for pezzo in pezzi:
				var p0: Vector2 = da + verso * pezzo[0]; var p1: Vector2 = da + verso * pezzo[1]
				_filo(Vector3(p0.x, h, p0.y), Vector3(p1.x, h, p1.y), FILO if h > 0.8 else FERRO, 5.0 if h > 0.8 else 0.0)
	# pali caduti e macerie sulle tre brecce
	for b in BRECCHE:
		var dentro: Vector2i = b[1]; var fuori: Vector2i = b[0]; var c := Vector3(dentro.x + 0.5, 0.05, dentro.y + 0.5)
		var giro := Basis(Vector3.UP, atan2(float(dentro.x - fuori.x), float(dentro.y - fuori.y)) + 0.5) * Basis(Vector3.RIGHT, 1.35)
		_cubo(c, Vector3(0.07, 0.94, 0.07), LEGNO_SCURO, 0.0, giro)
		for i in 5:
			var s := 0.10 + 0.05 * absf(sin(i * 2.3 + dentro.x))
			_cubo(c + Vector3(sin(i * 1.7) * 0.32, s * 0.3, cos(i * 2.1) * 0.32), Vector3(s * 1.5, s * 0.7, s), Color(0.55, 0.50, 0.45), 0.0, Basis(Vector3.UP, i * 0.9))


## La torre: quattro gambe, piattaforma a un piano, parapetto su tre lati, scala a sud, antenna con la spia.
func _torre_vista() -> void:
	var c := Vector3(TORRE.x + 0.5, 0, TORRE.y + 0.5); var alto := Quota.PIANO * Quota.MEZZO
	for sx in [-1, 1]:
		for sz in [-1, 1]: _cubo(c + Vector3(0.40 * sx, alto / 2, 0.40 * sz), Vector3(0.10, alto, 0.10), LEGNO_SCURO)
	for sx in [-1, 1]:   # i controventi sui fianchi
		_cubo(c + Vector3(0.40 * sx, alto / 2, 0), Vector3(0.05, alto * 1.25, 0.05), LEGNO, 0.0, Basis(Vector3.RIGHT, 0.72))
		_cubo(c + Vector3(0.40 * sx, alto / 2, 0), Vector3(0.05, alto * 1.25, 0.05), LEGNO, 0.0, Basis(Vector3.RIGHT, -0.72))
	_cubo(c + Vector3(0, alto - 0.04, 0), Vector3(1.08, 0.08, 1.08), LEGNO)
	_cubo(c + Vector3(0, alto + 0.19, -0.51), Vector3(1.08, 0.38, 0.06), LEGNO_SCURO)   # parapetto nord
	for sx in [-1, 1]: _cubo(c + Vector3(0.51 * sx, alto + 0.19, 0), Vector3(0.06, 0.38, 1.08), LEGNO_SCURO)
	for sx in [-1, 1]: _cubo(c + Vector3(0.40 * sx, alto + 0.19, 0.51), Vector3(0.28, 0.38, 0.06), LEGNO_SCURO)   # a sud solo gli angoli: si entra dalla scala
	_cubo(c + Vector3(-0.44, alto + 0.55, -0.44), Vector3(0.04, 1.1, 0.04), FERRO)   # antenna
	_cubo(c + Vector3(-0.44, alto + 1.12, -0.44), Vector3(0.09, 0.09, 0.09), Color(1.0, 0.25, 0.12), 5.0)
	var s := Vector3(SCALA.x + 0.5, 0, SCALA.y + 0.5)
	for i in 4:   # i gradini salgono verso nord, fino alla piattaforma
		var h := alto * (i + 1) / 4.0
		_cubo(s + Vector3(0, h / 2, 0.38 - 0.25 * i), Vector3(0.82, h, 0.26), LEGNO if i % 2 else LEGNO_SCURO)


## Le file dell'orto: solchi di terra e ciuffi verdi, qualche zucca. Sulla breccia sud le file si interrompono.
func _orto_vista() -> void:
	for r in 6:
		var z := 13.25 + 0.5 * r; var da := 3.9; var a := 8.85
		if z > 15.0: a = 6.9   # il varco della breccia resta libero
		_cubo(Vector3((da + a) / 2, 0.035, z), Vector3(a - da, 0.07, 0.30), Color(0.36, 0.25, 0.16))
		var x := da + 0.25
		while x < a - 0.1:
			var v := absf(sin(x * 3.1 + r * 1.7))
			if v > 0.88: _cubo(Vector3(x, 0.11, z), Vector3(0.20, 0.16, 0.20), Color(0.95, 0.52, 0.14))
			else: _cubo(Vector3(x, 0.10 + 0.05 * v, z), Vector3(0.20, 0.14 + 0.10 * v, 0.20), Color(0.24, 0.52 + 0.18 * v, 0.20), 0.0, Basis(Vector3.UP, x * 1.3))
			x += 0.46


## Travi sul bordo dei muri senza tetto: la casa e il garage restano aperti, gli interni si vedono.
func _travi() -> void:
	for r: Rect2i in [CASA, GARAGE]:
		var x0 := float(r.position.x); var x1 := float(r.end.x); var z0 := float(r.position.y); var z1 := float(r.end.y)
		_cubo(Vector3((x0 + x1) / 2, WALL_H + 0.05, z0), Vector3(x1 - x0 + 0.16, 0.10, 0.16), LEGNO_SCURO)
		_cubo(Vector3((x0 + x1) / 2, WALL_H + 0.05, z1), Vector3(x1 - x0 + 0.16, 0.10, 0.16), LEGNO_SCURO)
		_cubo(Vector3(x0, WALL_H + 0.05, (z0 + z1) / 2), Vector3(0.16, 0.10, z1 - z0 + 0.16), LEGNO_SCURO)
		_cubo(Vector3(x1, WALL_H + 0.05, (z0 + z1) / 2), Vector3(0.16, 0.10, z1 - z0 + 0.16), LEGNO_SCURO)
		for cx in [x0, x1]:
			for cz in [z0, z1]: _cubo(Vector3(cx, WALL_H / 2, cz), Vector3(0.18, WALL_H + 0.1, 0.18), LEGNO)


## Le righe consumate dei posti auto e il cavo del generatore fino alla casa e alla torre.
func _parcheggio_vista() -> void:
	for x in range(14, 21, 2): _cubo(Vector3(x + 0.02, 0.012, 9.5), Vector3(0.09, 0.024, 5.6), Color(0.72, 0.70, 0.62))
	_cubo(Vector3(17.5, 0.012, 12.9), Vector3(6.8, 0.024, 0.09), Color(0.72, 0.70, 0.62))


func _cavi() -> void:
	var g := Vector3(GENERATORE.x + 0.5, 0.06, GENERATORE.y + 0.5)
	_filo(g, Vector3(10.2, 0.06, g.z), FILO, 5.0); _filo(Vector3(10.2, 0.06, g.z), Vector3(10.2, 0.06, 8.5), FILO, 5.0)   # alla casa
	_filo(g, Vector3(g.x, 0.06, 6.5), FILO, 5.0); _filo(Vector3(g.x, 0.06, 6.5), Vector3(TORRE.x + 0.9, 0.06, 6.5), FILO, 5.0)   # alla torre e al faro


func _cespugli() -> void:
	for p in [Vector3(4.4, 0, 4.6), Vector3(8.6, 0, 4.4), Vector3(2.5, 0, 12.5), Vector3(20.6, 0, 13.4), Vector3(13.6, 0, 14.6), Vector3(3.4, 0, 2.5)]:
		for i in 3:
			var s := 0.30 - 0.06 * i
			_cubo(p + Vector3(sin(i * 2.2 + p.x) * 0.16, s * 0.45, cos(i * 1.9) * 0.16), Vector3(s, s * 0.8, s), Color(0.20, 0.42 + 0.08 * i, 0.18), 0.0, Basis(Vector3.UP, i * 0.7 + p.x))


func _filo(a: Vector3, b: Vector3, colore: Color, tipo: float) -> void:
	_cubo((a + b) / 2, (b - a).abs() + Vector3(0.022, 0.022, 0.022), colore, tipo)


## tipo: 0 materiale vissuto, 5 luce (uber.gdshader).
func _cubo(centro: Vector3, g: Vector3, colore: Color, tipo := 0.0, rot := Basis.IDENTITY) -> void:
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.BACK, Vector3.FORWARD, Vector3.DOWN]:
		var x := Vector3.RIGHT if absf(n.y) > 0.5 else Vector3.UP.cross(n); var y := n.cross(x); var k := _v.size()
		for a in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_v.append(centro + rot * ((n + x * a.x + y * a.y) * g / 2)); _n.append(rot * n)
			_k.append(Color(colore, 0.88)); _u.append(Vector2(0.85, 0.12)); _u2.append(Vector2(tipo, 0.42))
		_t.append_array([k, k + 2, k + 1, k, k + 3, k + 2])


## Notte fredda fuori, calda in casa e sulla torre; il faro del parcheggio e la spia verde del generatore.
func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.016)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.42, 0.52, 0.78); e.ambient_light_energy = 0.36
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.32; e.glow_enabled = true; e.glow_intensity = 0.5; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-54, 36, 0); s.light_color = Color(0.58, 0.70, 1.0); s.light_energy = 0.85; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.shadow_blur = 1.2; add_child(s)
	var caldo := Color(1.0, 0.64, 0.30)
	_omni(Vector3(6.5, 1.9, 8.5), caldo, 2.4, 5.6)                                  # la casa
	_omni(Vector3(TORRE.x + 0.5, 2.1, TORRE.y + 0.5), caldo, 1.2, 3.6)              # la torre
	_omni(Vector3(6.2, 1.5, 4.2), caldo, 0.9, 3.4)                                  # la lanterna della tenda in giardino
	_omni(Vector3(17.5, 1.9, 4.5), Color(0.72, 0.86, 1.0), 1.6, 4.6)                # il garage, freddo
	_omni(Vector3(GENERATORE.x + 0.5, 1.0, GENERATORE.y + 0.5), Color(0.35, 1.0, 0.55), 0.9, 3.0, false, 0.0)   # la spia del generatore
	_spot(Vector3(14.42, 1.32, 7.42), Vector3(18.6, 0, 10.2), Color(1, 0.92, 0.75), 9, 8, 40)   # il faro sul parcheggio e sul pickup
	_spot(Vector3(12.42, 1.32, 6.42), Vector3(15.5, 0, 4.0), Color(1, 0.92, 0.75), 7, 7, 38)    # il faro della torre, verso la breccia nord

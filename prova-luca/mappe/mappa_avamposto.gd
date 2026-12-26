class_name MappaAvamposto
extends MappaCostruita
## Avamposto 28x20 (tavola di Nicholas LD-DEF-OUT01, 26/12/2026): la fattoria fortificata di DIFENDI O MUORI. Regole dei piani: mappe/quota.gd.
## Tre linee: fuori mura, cancello, trincea e breccia; in mezzo cortile col generatore e fienile; dietro la casa a due piani, in spaccato.
## I moduli della tavola: A casa, B cortile, C cancello, D torri, E trincea, F fienile, G nido, H camminamento.
##
## Le due caselle tutto attorno alle mura sono fuori: da li arrivano i morti. Gli ingressi sono in BRECCHE.

## 1 trincea, 2 terra, 3 scala, 4 primo piano, 5 scala, 6 cima della torre
const PIANTA := [
	"2222222222222222222222222222",
	"2222222222222222222222222222",
	"2266544444444444422222222222",
	"2266222222322244432222222222",
	"2222222222222244422222222222",
	"2222222222222222222222222222",
	"2222224444444422222222221222",
	"2222234444444422222222221222",
	"2222224444444422222222221222",
	"2222224443344422222222211222",
	"2222222222222222222222112222",
	"2222222222222222222222212222",
	"2222222222222222222222212222",
	"2222222222222222222222212222",
	"2222222222222222222222222222",
	"2222222222222222222222222222",
	"2222222222222222222222224422",
	"2222222222222222222222234422",
	"2222222222222222222222222222",
	"2222222222222222222222222222"]
const TRINCEA := 1
const SU := 4
const FORTE := Rect2i(2, 2, 24, 16)
const CASA := Rect2i(6, 6, 8, 8)
const FIENILE := Rect2i(14, 2, 8, 4)
const CORTILE := Rect2i(14, 6, 8, 8)
const NIDO := Rect2i(2, 14, 4, 4)
const CANCELLO := Rect2i(10, 14, 8, 4)
const TORRI := [Rect2i(2, 2, 2, 2), Rect2i(24, 16, 2, 2)]
const GENERATORE: Vector2i = Vector2i(17, 10)
const PICKUP: Vector2i = Vector2i(20, 15)
## Da dove si entra: [casella fuori, casella dentro]. Cancello, breccia a ovest, retro del fienile, trincea.
const BRECCHE: Array = [[Vector2i(12, 18), Vector2i(12, 17)], [Vector2i(13, 18), Vector2i(13, 17)], [Vector2i(1, 11), Vector2i(2, 11)], [Vector2i(1, 12), Vector2i(2, 12)],
	[Vector2i(19, 1), Vector2i(19, 2)], [Vector2i(20, 1), Vector2i(20, 2)], [Vector2i(26, 7), Vector2i(25, 7)], [Vector2i(26, 8), Vector2i(25, 8)], [Vector2i(26, 12), Vector2i(25, 12)]]
## Dove si scende e si sale dalla trincea; dal resto si vede e si spara, ma non si passa.
const SCALETTE := [[Vector2i(24, 7), Vector2i(25, 7)], [Vector2i(23, 12), Vector2i(24, 12)], [Vector2i(24, 6), Vector2i(23, 6)], [Vector2i(22, 10), Vector2i(21, 10)], [Vector2i(23, 13), Vector2i(22, 13)]]

var fili := []           # i bordi col filo spinato


func _init() -> void:
	nome = "Avamposto"; stipiti = Color(0.32, 0.22, 0.13); dimensione = Vector2i(28, 20); lastra = 4; base = TERRA; spessore = 0.16
	# la squadra attorno al generatore
	partenze = [[Vector2i(15, 9), Vector2i(15, 10), Vector2i(15, 11), Vector2i(16, 12), Vector2i(18, 12), Vector2i(19, 10)], [Vector2i(12, 19), Vector2i(0, 11), Vector2i(19, 0), Vector2i(27, 7), Vector2i(27, 12), Vector2i(14, 19)]]
	# bottino negli angoli della fortezza: torre, casa di sopra, soppalco, nido, seconda torre
	casse_carte = [Vector2i(2, 2), Vector2i(13, 6), Vector2i(14, 4), Vector2i(2, 17), Vector2i(25, 17)]
	pattuglia = [[Vector2i(12, 16), Vector2i(12, 14), Vector2i(15, 12), Vector2i(17, 11)], [Vector2i(22, 10), Vector2i(20, 10), Vector2i(18, 10), Vector2i(17, 11)]]
	giri = [[[Vector2i(13, 16), Vector2i(14, 13), Vector2i(17, 11)], [Vector2i(3, 11), Vector2i(3, 14), Vector2i(12, 14), Vector2i(17, 11)], [Vector2i(19, 3), Vector2i(18, 7), Vector2i(17, 9)], [Vector2i(22, 10), Vector2i(18, 10)]], [[Vector2i(13, 16), Vector2i(17, 11)]]]


## La tavola di una partita nuova, con i vetri interi (come MappaSupermercatoZombie).
func tavola(pulita: Board) -> TavolaZombie: return TavolaZombie.nuova(pulita, finestre)


func in_trincea(c: Vector2i) -> bool: return board.quota(c) == TRINCEA
func scaletta(a: Vector2i, b: Vector2i) -> bool: return SCALETTE.any(func(s: Array) -> bool: return s in [[a, b], [b, a]])


func dove(c: Vector2i) -> String:
	if not FORTE.has_point(c): return "FUORI DALLE MURA"
	if board.quota(c) in [3, 5]: return "SULLE SCALE"
	if TORRI.any(func(r: Rect2i) -> bool: return r.has_point(c)): return "SULLA TORRE"
	if CASA.has_point(c): return "IN CASA, AL PIANO DI SOPRA" if board.quota(c) == SU else "IN CASA"
	if FIENILE.has_point(c): return "SUL SOPPALCO" if board.quota(c) == SU else "NEL FIENILE"
	if board.quota(c) == SU: return "SUL CAMMINAMENTO"
	if in_trincea(c): return "IN TRINCEA"
	if NIDO.has_point(c): return "NEL NIDO"
	if CANCELLO.has_point(c): return "AL CANCELLO"
	return "IN CORTILE" if CORTILE.has_point(c) else ""


func _layout() -> void:
	walls.clear(); doors.clear(); finestre.clear(); fessure.clear(); muri.clear(); fili.clear()
	board.suolo = TERRA; board.quote.clear(); board.ponti.clear(); board.muri_su.clear()
	for y in dimensione.y: for x in dimensione.x: board.quote[Vector2i(x, y)] = int(PIANTA[y][x]); board.pioggia.erase(Vector2i(x, y))
	for x in dimensione.x: board.add_wall(Vector2i(x, -1), Vector2i(x, 0)); board.add_wall(Vector2i(x, dimensione.y - 1), Vector2i(x, dimensione.y))   # il bordo del diorama: tagliato, senza muro
	for y in dimensione.y: board.add_wall(Vector2i(-1, y), Vector2i(0, y)); board.add_wall(Vector2i(dimensione.x - 1, y), Vector2i(dimensione.x, y))
	# le mura
	_riga(1, 2, "############", "mura"); _riga(1, 14, "#####PP#", "fienile"); _riga(1, 22, "#F##", "mura")
	_colonna(1, 2, "#####F###PP##FF#", "mura"); _riga(17, 2, "#FF#####F#PP", "mura"); _riga(17, 14, "##", "cancello"); _riga(17, 16, "##F##F####", "mura")
	_colonna(25, 2, "##F#", "mura"); _colonna(25, 14, "#F##", "mura")
	# il fienile: dal camminamento si entra sul soppalco
	_colonna(13, 2, "P###", "fienile"); _riga(5, 14, "#F##PP##", "fienile"); _colonna(21, 2, "###P", "fienile")
	# la casa: dietro il piano di sopra, davanti il pian terreno
	_riga(5, 6, "SOSSOSOS", "casa"); _colonna(5, 6, "SPOR", "casa"); _colonna(13, 6, "SORR", "casa")
	_colonna(5, 10, "#V##", "casa"); _colonna(13, 10, "#PV#", "casa"); _riga(13, 6, "#V#P#V##", "casa"); _colonna(9, 12, "P#", "casa")
	# la trincea e il reticolato
	for c: Vector2i in board.quote:
		if in_trincea(c): for d in Board.DIRS: if board.quota(c + d) == TERRA and not scaletta(c, c + d): board.add_salto(c, c + d)
	for y in range(6, 14): if y not in [7, 8, 12]: board.add_salto(Vector2i(25, y), Vector2i(26, y)); fili.append([Vector2i(25, y), Vector2i(26, y)])
	board.chiudi_salti()


func _props() -> Array:
	# modello, caselle, rotazione. Libere le caselle davanti a porte, scale, finestre e ingressi
	var l := [
		["p_generatore_m", [GENERATORE], 0],
		# A, la casa: sopra la camera e il serbatoio, sotto cucina e soggiorno
		["p_cassa_armi_m", [Vector2i(13, 6)], -5], ["p_serbatoio_m", [Vector2i(6, 6)], 0], ["p_letto_legno_m", [Vector2i(8, 6), Vector2i(8, 7)], 0], ["p_cassapanca_m", [Vector2i(11, 6)], 0], ["p_sacchi_m", [Vector2i(13, 9)], 90], ["p_ribaltata_m", [Vector2i(12, 9)], 0],
		["p_scaffale_corto_m", [Vector2i(6, 10)], 0], ["p_tavola_m", [Vector2i(7, 12)], 0], ["p_cucina_m", [Vector2i(8, 10)], 0], ["p_divano_m", [Vector2i(12, 10)], 0], ["p_libreria_m", [Vector2i(10, 13)], 180],
		# il portico
		["p_sacchi_m", [Vector2i(8, 14)], 0], ["p_sacchi_m", [Vector2i(10, 14)], 0], ["p_barile_m", [Vector2i(6, 14)], 0],
		# B, il cortile: officina, scorte e la barriera interna
		["p_officina_m", [Vector2i(21, 7), Vector2i(21, 8)], -90], ["p_munizioni_m", [Vector2i(19, 8)], 12], ["p_taniche_m", [Vector2i(18, 9)], 20], ["p_barile_m", [Vector2i(20, 6)], 0], ["p_sacchi_m", [Vector2i(16, 13)], 0], ["p_sacchi_m", [Vector2i(17, 13)], 0], ["p_sacchi_m", [Vector2i(20, 11)], 90], ["p_sacchi_m", [Vector2i(15, 7)], 0], ["p_cassa_m", [Vector2i(19, 13)], 6],
		# C, il cancello
		["p_frisia_m", [Vector2i(11, 15)], 35], ["p_sacchi_m", [Vector2i(14, 15)], 0], ["p_sacchi_m", [Vector2i(15, 15)], 0], ["p_frisia_m", [Vector2i(10, 18)], 20], ["p_frisia_m", [Vector2i(15, 18)], -15], ["p_gomme_m", [Vector2i(16, 17)], 0], ["p_cassa_m", [Vector2i(9, 16)], -8],
		# il pickup della fuga
		["p_pickup_m", [Vector2i(19, 15), PICKUP, Vector2i(21, 15)], -90],
		# D, le torri
		["p_cassa_armi_m", [Vector2i(2, 2)], 0], ["p_cassa_armi_m", [Vector2i(25, 17)], 90], ["p_riflettore_m", [Vector2i(2, 3)], -20], ["p_riflettore_m", [Vector2i(25, 16)], -78],
		# E, la trincea
		["p_munizioni_m", [Vector2i(22, 8)], 90], ["p_gomme_m", [Vector2i(25, 10)], 30], ["p_cassa_m", [Vector2i(22, 12)], 4], ["p_barile_m", [Vector2i(24, 4)], 0], ["p_pallet_m", [Vector2i(23, 3)], 3], ["p_sacchi_m", [Vector2i(23, 15)], 0],
		# F, il fienile
		["p_cassa_armi_m", [Vector2i(14, 4)], 90], ["p_fieno_m", [Vector2i(21, 2)], 5], ["p_carretto_m", [Vector2i(14, 5), Vector2i(15, 5)], 0], ["p_fieno_m", [Vector2i(18, 2)], -6],
		# G, il nido
		["p_cassa_armi_m", [Vector2i(2, 17)], 45], ["p_antenna_m", [Vector2i(5, 17)], 0], ["p_sacchi_m", [Vector2i(5, 14)], 0], ["p_sacchi_m", [Vector2i(4, 14)], 0],
		# la breccia
		["p_mattoni_m", [Vector2i(3, 13)], 20], ["p_sacchi_m", [Vector2i(4, 10)], 90], ["p_fieno_m", [Vector2i(3, 9)], 80], ["p_barile_m", [Vector2i(2, 5)], 0],
		# fuori
		["p_albero_m", [Vector2i(5, 0)], 0], ["p_albero_spoglio_m", [Vector2i(24, 0)], 70], ["p_spaventapasseri_m", [Vector2i(0, 16)], -40], ["p_albero_spoglio_m", [Vector2i(22, 19)], 200], ["p_albero_spoglio_m", [Vector2i(0, 7)], 130], ["p_albero_m", [Vector2i(27, 15)], 250],
		["p_fusca_m", [Vector2i(5, 19), Vector2i(6, 19)], 0], ["p_tronco_m", [Vector2i(10, 0), Vector2i(11, 0)], 0], ["p_gomme_m", [Vector2i(27, 3)], 200], ["p_frisia_m", [Vector2i(27, 9)], 70]]
	return _posa(l)


# --- vista

## I riflettori delle torri: da dove, verso dove. Il fascio lo disegna AmbienteAvamposto.
const RIFLETTORI := [[Vector3(2.5, 4.42, 3.6), Vector3(1.4, 1.2, 11.5)], [Vector3(25.4, 3.22, 16.55), Vector3(14.0, 1.2, 18.9)]]
enum Z {ERBA, STRADA, TRINCEA, CORTILE, CASA, FIENILE, ASSI}


func _zona(c: Vector2i) -> int:
	if in_trincea(c): return Z.TRINCEA
	if CASA.has_point(c): return Z.CASA
	if board.quota(c) > TERRA: return Z.ASSI
	if FIENILE.has_point(c): return Z.FIENILE
	if c.x in range(12, 14) and c.y >= 14: return Z.STRADA
	return Z.CORTILE if CORTILE.has_point(c) or (FORTE.has_point(c) and c.y >= 14 and c.x in range(6, 22)) else Z.ERBA


func suolo(p: Vector3) -> float: return at(Vector2i(floori(p.x), floori(p.z))).y
func cordolo(c: Vector2i, d: Vector2i) -> float: return 0.17 if in_trincea(c + d) and not scaletta(c, c + d) else 0.08


## Su cosa si cammina: lo chiede l'audio dei passi.
static func superficie(p: Vector3) -> String:
	var c := Vector2i(clampi(floori(p.x), 0, 27), clampi(floori(p.z), 0, 19)); var caso := absi(c.x * 7 + c.y * 13) % 10
	if int(PIANTA[c.y][c.x]) > TERRA or CASA.has_point(c): return "legno"
	if PIANTA[c.y][c.x] == "1": return "legno" if caso < 5 else "terra"
	return "ghiaia" if CORTILE.has_point(c) and caso < 5 else "terra"


# --- il terreno

func _altezza(p: Vector2) -> float:
	var c := Vector2i(clampi(floori(p.x), 0, dimensione.x - 1), clampi(floori(p.y), 0, dimensione.y - 1)); var gr := _rumore.get_noise_2d(p.x * 14.0, p.y * 14.0)
	if in_trincea(c): return TRINCEA * M - 0.03 + 0.03 * gr
	if _zona(c) == Z.CASA or _zona(c) == Z.FIENILE: return G - 0.01
	return G - 0.012 + minf(gr, 0.0) * 0.05


# --- le costruzioni

func _costruzioni() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 5
	for w in muri: _parete(w, r)
	for y in dimensione.y: for x in dimensione.x: var c := Vector2i(x, y); if board.quota(c) > TERRA: _rialzo(c)
	for c: Vector2i in board.quote: if in_trincea(c): for d in Board.DIRS: if not in_trincea(c + d): _sponda(c, d, r)
	_portone(); _tetti(); _ruderi(r)
	for k in _pezzi: _nodo(_pezzi[k])
	_pezzi.clear()


func _parete(w: Array, r: RandomNumberGenerator) -> void:
	var a: Vector2i = w[0]; var z: Vector2i = w[1]; var stile: String = w[2]; var come: String = w[3]
	var alto := maxi(board.quota(a), board.quota(z)); var p := (Vector3(a.x, 0, a.y) + Vector3(z.x, 0, z.y)) / 2 + Vector3(0.5, 0, 0.5)
	p.y = alto * M if come in ["su", "feritoia su", "rotto"] or (come == "porta" and mini(board.quota(a), board.quota(z)) > TERRA) else G
	var l := Vector3(0, 0, 1) if a.y == z.y else Vector3(1, 0, 0); var s := Vector3(1, 0, 1) - l; var gira := Basis(Vector3.UP, PI / 2 if a.y == z.y else 0.0)
	if come == "porta":
		if stile != "mura": for k in [-1, 1]: if not [z, a].any(func(c: Vector2i) -> bool: return _porta_accanto(w, c, k)): _blocco(p + l * 0.46 * k + Vector3(0, 0.47, 0), l * 0.09 + s * 0.20 + Vector3(0, 0.94, 0), T.PALI)
		return
	if stile == "cancello": return
	if stile == "casa":
		var h := WALL_H + (r.randf_range(-0.10, 0.16) if come == "su" else 0.0)
		if come == "rotto":
			for i in 3: var q := r.randf_range(0.10, 0.34); _blocco(p + l * (-0.33 + 0.33 * i) + Vector3(0, q / 2, 0), l * 0.33 + s * 0.16 + Vector3(0, q, 0), T.MATTONI)
		elif come.begins_with("feritoia"):
			_blocco(p + Vector3(0, 0.20, 0), l + s * 0.16 + Vector3(0, 0.40, 0), T.INTONACO); _blocco(p + Vector3(0, 0.83, 0), l + s * 0.16 + Vector3(0, 0.18, 0), T.INTONACO)
			for k in [-1, 1]: _blocco(p + l * 0.36 * k + Vector3(0, 0.57, 0), l * 0.28 + s * 0.16 + Vector3(0, 0.34, 0), T.INTONACO)
			for k in 2: _blocco(p + s * 0.10 + Vector3(0, 0.44 + 0.27 * k, 0), l * 0.62 + s * 0.03 + Vector3(0, 0.09, 0), T.ASSI, Basis(s, 0.06 - 0.12 * k))
		elif come != "finestra": _blocco(p + Vector3(0, h / 2, 0), l * 1.0 + s * 0.16 + Vector3(0, h, 0), T.INTONACO); if come == "su" and r.randf() < 0.6: _blocco(p + l * r.randf_range(-0.3, 0.3) + Vector3(0, h + 0.05, 0), l * 0.34 + s * 0.15 + Vector3(0, 0.12, 0), T.MATTONI)
		return
	# palizzata o fienile: tronchi o assi in piedi, traverse e rattoppi di lamiera
	var dentro := alto == SU and stile == "mura"; var h0 := 1.62 if dentro else (1.98 if alto == SU else (1.70 if stile == "fienile" else 1.22)); if alto == 6 or alto == 5: h0 = 1.30
	var quanti := 5; var tipo := T.PALIZZATA if stile == "mura" else T.ROSSO; var latta := stile == "mura" and r.randf() < 0.42
	rivestimenti[a + z + Vector2i.ONE] = "lamiera" if latta and come == "muro" else "legno"
	for i in quanti:
		var x := -0.4 + 0.2 * i; var h := h0 + r.randf_range(-0.10, 0.10); var spesso := 0.15 if stile == "mura" else 0.07
		if come == "feritoia" and i in [1, 2, 3]:
			_blocco(p + l * x + Vector3(0, 0.20, 0), l * 0.185 + s * spesso + Vector3(0, 0.40, 0), tipo); _blocco(p + l * x + Vector3(0, (h + 0.74) / 2, 0), l * 0.185 + s * spesso + Vector3(0, h - 0.74, 0), tipo)
		else: _blocco(p + l * x + Vector3(0, h / 2, 0), l * 0.185 + s * spesso + Vector3(0, h, 0), tipo, Basis(s, r.randf_range(-0.02, 0.02)))
	for y in [0.30, 0.90]: _blocco(p + s * 0.10 + Vector3(0, y, 0), l + s * 0.05 + Vector3(0, 0.08, 0), T.ASSI); _blocco(p - s * 0.10 + Vector3(0, y, 0), l + s * 0.05 + Vector3(0, 0.08, 0), T.ASSI)
	if latta and come == "muro": for k in [-1, 1]: _blocco(p + s * 0.14 * k + Vector3(0, 0.55, 0), l * 0.94 + s * 0.02 + Vector3(0, 0.90, 0), T.LAMIERA, Basis(s, r.randf_range(-0.05, 0.05)))


func _rialzo(c: Vector2i) -> void:
	var q := board.quota(c); var o := Vector3(c.x + 0.5, 0, c.y + 0.5); var y := q * M
	if q % 2 == 1: _scala(c); return
	var casa := CASA.has_point(c); var fien := FIENILE.has_point(c)
	if casa: _blocco(o + Vector3(0, y - 0.04, 0), Vector3(1, 0.08, 1), T.ASSI)
	else: for i in 4: _blocco(o + Vector3(0, y - 0.03, -0.375 + 0.25 * i), Vector3(1.0, 0.06, 0.235), T.GRIGIO)
	for d in Board.DIRS:
		var g := board.quota(c + d); if g >= q or (g % 2 == 1 and g > TERRA): continue
		var n := Vector3(d.x, 0, d.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var giu := maxi(g, TERRA) * M
		if casa or fien: _blocco(o + n * 0.46 + Vector3(0, (y - 0.08 + giu) / 2, 0), l + n.abs() * 0.08 + Vector3(0, y - 0.08 - giu, 0), T.INTONACO if casa and not CASA.has_point(c + d) else (T.ROSSO if fien else T.ASSI))
		else:   # torre e camminamento: pali, controventi e ombra
			for k in [-1, 1]: _blocco(o + n * 0.45 + l * 0.45 * k + Vector3(0, (y + giu) / 2, 0), Vector3(0.11, y - giu, 0.11), T.PALI)
			if (c.x + c.y) % 2 == 0: _trave(o + n * 0.47 - l * 0.44 + Vector3(0, giu + 0.05, 0), o + n * 0.47 + l * 0.44 + Vector3(0, y - 0.12, 0), 0.06)
			else: _trave(o + n * 0.47 + l * 0.44 + Vector3(0, giu + 0.05, 0), o + n * 0.47 - l * 0.44 + Vector3(0, y - 0.12, 0), 0.06)
			_blocco(o + n * 0.10 + Vector3(0, (y + giu) / 2 - 0.05, 0), l + n.abs() * 0.05 + Vector3(0, y - giu - 0.10, 0), T.TAGLIO)
		if board._salti.has(board._edge(c, c + d)): _parapetto(o + n * 0.46 + Vector3(0, y, 0), l, q == 6 or TORRI[1].has_point(c))


## Il fianco della trincea: assi in piedi, e sopra due file di sacchi. Dove si passa, una scaletta.
func _sponda(c: Vector2i, d: Vector2i, r: RandomNumberGenerator) -> void:
	var n := Vector3(d.x, 0, d.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var o := Vector3(c.x + 0.5, TRINCEA * M, c.y + 0.5) + n * 0.47; var gira := 0.0 if l.x > 0.5 else PI / 2
	if scaletta(c, c + d):
		for k in [-1, 1]: _trave(o - n * 0.16 + l * 0.20 * k, o + l * 0.20 * k + Vector3(0, 0.80, 0), 0.05)
		for i in 4: _blocco(o - n * (0.13 - 0.035 * i) + Vector3(0, 0.12 + 0.16 * i, 0), l * 0.42 + n.abs() * 0.04 + Vector3(0, 0.035, 0), T.ASSI)
		return
	for i in 5: _blocco(o + l * (-0.4 + 0.2 * i) + Vector3(0, 0.29, 0), l * 0.19 + n.abs() * 0.05 + Vector3(0, 0.60 + r.randf_range(-0.03, 0.03), 0), T.ASSI)
	for i in 3: _sacco(o + n * 0.14 + l * (-0.33 + 0.33 * i) + Vector3(0, 0.655, 0), gira + r.randf_range(-0.12, 0.12))
	for i in 2: _sacco(o + n * 0.13 + l * (-0.17 + 0.33 * i) + Vector3(0, 0.765, 0), gira + r.randf_range(-0.15, 0.15))


## Il cancello: due piloni, la trave, e l'anta di legno e lamiera scorsa a meta.
func _portone() -> void:
	for x in [12.0, 16.0]:
		_blocco(Vector3(x, G + 1.05, 18.0), Vector3(0.24, 2.10, 0.24), T.PALI); _blocco(Vector3(x, G + 0.10, 18.0), Vector3(0.44, 0.20, 0.44), T.MATTONI)
	_blocco(Vector3(14, G + 2.08, 18.0), Vector3(4.5, 0.16, 0.20), T.PALI); _blocco(Vector3(14, G + 0.02, 17.86), Vector3(4.0, 0.05, 0.08), T.FERRO)
	var o := Vector3(14.98, G, 17.86)
	for i in 8: _blocco(o + Vector3(-0.875 + 0.25 * i, 0.70, 0), Vector3(0.235, 1.30, 0.06), T.PALIZZATA)
	for q in [[-0.5, 0.95, 0.9, 0.7], [0.45, 0.45, 1.0, 0.65]]: _blocco(o + Vector3(q[0], q[1], 0.05), Vector3(q[2], q[3], 0.02), T.LAMIERA); _blocco(o + Vector3(-q[0], q[1], -0.05), Vector3(q[2], q[3], 0.02), T.LAMIERA)
	for z in [-0.05, 0.05]: _trave(o + Vector3(-0.95, 0.12, z), o + Vector3(0.95, 1.28, z), 0.07, T.FERRO); for y in [0.10, 1.30]: _blocco(o + Vector3(0, y, z), Vector3(2.0, 0.08, 0.05), T.FERRO)


## Quel che resta dei tetti: travi e colmo, aperti per vedere dentro.
func _tetti() -> void:
	var y := SU * M
	for x in [6.0, 14.0]: for z in [6.0, 10.0]: _blocco(Vector3(x, y + 0.55, z), Vector3(0.15, 1.10, 0.15), T.PALI)
	_trave(Vector3(6, y + 1.10, 6), Vector3(14, y + 1.10, 6), 0.12); _trave(Vector3(6, y + 1.55, 7.6), Vector3(11.2, y + 1.52, 7.6), 0.12)
	for i in 6: _trave(Vector3(6 + i * 1.02, y + 1.08, 5.86), Vector3(6 + i * 1.02, y + 1.56, 7.7), 0.08)
	_trave(Vector3(6, y + 1.55, 7.6), Vector3(6, y + 1.05, 9.9), 0.10)
	for x in [14.0, 18.0, 22.0]: for z in [2.0, 6.0]: _blocco(Vector3(x, G + 1.1, z), Vector3(0.17, 2.2, 0.17), T.PALI)
	for x in [14.0, 18.0, 22.0]: _trave(Vector3(x, G + 2.15, 2), Vector3(x, G + 2.85, 4), 0.11); _trave(Vector3(x, G + 2.85, 4), Vector3(x, G + 2.15, 6), 0.11); _trave(Vector3(x, G + 2.15, 2), Vector3(x, G + 2.15, 6), 0.09)
	_trave(Vector3(13.8, G + 2.85, 4), Vector3(22.2, G + 2.85, 4), 0.11)


## La breccia a ovest e quella del fienile: pali caduti, assi e pietre, bassi.
func _ruderi(r: RandomNumberGenerator) -> void:
	for q in [[Vector3(2, G, 12), true], [Vector3(20, G, 2), false]]:
		var p: Vector3 = q[0]; var l := Vector3(0, 0, 1) if q[1] else Vector3(1, 0, 0); var s := Vector3(1, 0, 1) - l
		for k in [-1, 1]: for i in 3: var h := 0.75 - 0.24 * i; _blocco(p + l * k * (1.0 - 0.13 * i) + Vector3(0, h / 2, 0), Vector3(0.14, h, 0.14), T.PALI, Basis(s, 0.10 * k * i))
		for i in 16: var g := r.randf_range(0.06, 0.17); _blocco(p + l * r.randf_range(-0.95, 0.95) + s * r.randf_range(-0.5, 0.5) + Vector3(0, g * 0.25, 0), Vector3(g * 1.6, g * 0.6, g), T.MATTONI if i % 3 == 0 else T.PALI, Basis(Vector3.UP, r.randf() * PI))
		for i in 3: var e := r.randf() * PI; _blocco(p + l * r.randf_range(-0.7, 0.7) + s * r.randf_range(-0.3, 0.3) + Vector3(0, 0.05, 0), Vector3(0.8, 0.05, 0.13), T.ASSI, Basis(Vector3.UP, e))


func _altri_oggetti(m: Material) -> void: for f in fili: put("d_filo_spinato_m", (at(f[0]) + at(f[1])) / 2, 90, m)


## Notte senza luna piena: freddo e buio fuori, lampade calde in casa, nel fienile e in cortile, due riflettori verso gli ingressi.
func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.016)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.50, 0.55, 0.70); e.ambient_light_energy = 0.40
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.32; e.glow_enabled = true; e.glow_intensity = 0.5; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-50, 40, 0); s.light_color = Color(0.66, 0.75, 1.0); s.light_energy = 0.95; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.shadow_blur = 1.4; add_child(s)
	var caldo := Color(1.0, 0.66, 0.33)
	for d in DettagliAvamposto.LUCI: _omni(d[0], caldo, d[1], d[2])
	# dove battono i riflettori: una luce semplice, senza ombra. I fari veri rifacevano le ombre a ogni passo e toglievano il sole ai riquadri accanto
	for p in [Vector3(1.4, 2.6, 11.5), Vector3(14.0, 2.6, 19.5)]: _omni(p, Color(1, 0.94, 0.80), 3.4, 2.95)

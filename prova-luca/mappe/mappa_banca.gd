class_name MappaBanca
extends MappaCostruita
## LA BANCA 24x18 (tavola di Nicholas "Diorama 2D Banca", 28/12/2026): il terzo colpo del Bottino. Regole del colpo: carte/banca.gd. Piani: mappe/quota.gd.
## Fuori la strada (quota 1), dentro il piano terra rialzato (2), in fondo il primo piano (4), da dove si spara giu nell'atrio.
##   ovest: portico con le colonne. Centro: atrio e sportelli. Nord-est: direzione. Sud-est: caveau. Dietro e sull'angolo: muri sfondati.

const PIANTA := [
	"111111111111111111111111",
	"111111111111111111111111",
	"111124444444444422222211",
	"111124444444444422222211",
	"111124444444444422222211",
	"111124444444334422222211",
	"111122332222222222222211",
	"111122222222222222222211",
	"111122222222222222222211",
	"111122222222222222222211",
	"111122222222222222222211",
	"111122222222222222222211",
	"111122222222222222222211",
	"111122222222222222222211",
	"111122222222222222222211",
	"111122222222222222222211",
	"111111111111111111111111",
	"111111111111111111111111"]
const STRADA := 1
const SU := 4
const EDIFICIO := Rect2i(5, 2, 17, 14)
const PRIMO := Rect2i(5, 2, 11, 4)
const DIREZIONE := Rect2i(16, 2, 6, 5)
const CORRIDOIO := Rect2i(16, 7, 6, 2)
const RETRO := Rect2i(16, 14, 6, 2)
const SCALA: Array[Vector2i] = [Vector2i(6, 6), Vector2i(7, 6)]
const FRANA: Array[Vector2i] = [Vector2i(12, 5), Vector2i(13, 5)]      # il pezzo di pavimento caduto: ci si sale
const COLONNE: Array[Vector2i] = [Vector2i(4, 4), Vector2i(4, 7), Vector2i(4, 10), Vector2i(4, 13)]
const PILASTRI: Array[Vector2i] = [Vector2i(8, 12), Vector2i(12, 10)]
const BANCO: Array[Vector2i] = [Vector2i(9, 8), Vector2i(10, 8), Vector2i(11, 8), Vector2i(12, 8), Vector2i(13, 8)]
const LAMPADARIO := Vector2i(10, 11)
const TIMPANO: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1)]
const FURGONE: Array[Vector2i] = [Vector2i(5, 17), Vector2i(6, 17), Vector2i(7, 17)]


func _init() -> void:
	nome = "Banca"; stipiti = Color(0.30, 0.24, 0.16); dimensione = Vector2i(24, 18); lastra = 6; base = STRADA; spessore = 0.18
	partenze = [[Vector2i(1, 8), Vector2i(2, 7), Vector2i(2, 10), Vector2i(1, 6), Vector2i(1, 11), Vector2i(2, 8)], [Vector2i(20, 7), Vector2i(20, 8), Vector2i(19, 7), Vector2i(19, 8), Vector2i(18, 8), Vector2i(18, 7)]]
	casse_carte.assign(Banca.POSTI.keys())


func _shader() -> Shader: return load("res://mappe/banca.gdshader")


func dove(c: Vector2i) -> String:
	if Banca.DENTRO.has_point(c): return "NEL CAVEAU"
	if c in SCALA or c in FRANA: return "SULLE SCALE"
	if PRIMO.has_point(c): return "AL PRIMO PIANO"
	if DIREZIONE.has_point(c): return "IN DIREZIONE"
	if CORRIDOIO.has_point(c) or RETRO.has_point(c): return "NEL CORRIDOIO"
	if EDIFICIO.has_point(c): return "NELL'ATRIO"
	return "SOTTO IL PORTICO" if c.x == 4 and c.y >= 2 and c.y < 16 else "IN STRADA"


## Su cosa si cammina, per i passi (AudioGioco).
static func superficie(p: Vector3) -> String:
	var c := Vector2i(clampi(floori(p.x), 0, 23), clampi(floori(p.z), 0, 17))
	if c in FRANA: return "detriti"
	if PRIMO.has_point(c) or c in SCALA or DIREZIONE.has_point(c): return "legno"
	return "asfalto" if PIANTA[c.y][c.x] == "1" else "cemento"


static func all_aperto(p: Vector3) -> bool: return not EDIFICIO.has_point(Vector2i(floori(p.x), floori(p.z)))


func _layout() -> void:
	walls.clear(); doors.clear(); finestre.clear(); fessure.clear(); muri.clear()
	board.suolo = STRADA; board.quote.clear(); board.ponti.clear(); board.muri_su.clear()
	for y in dimensione.y: for x in dimensione.x: board.quote[Vector2i(x, y)] = int(PIANTA[y][x])
	for x in dimensione.x: board.add_wall(Vector2i(x, -1), Vector2i(x, 0)); board.add_wall(Vector2i(x, dimensione.y - 1), Vector2i(x, dimensione.y))   # il bordo del diorama
	for y in dimensione.y: board.add_wall(Vector2i(-1, y), Vector2i(0, y)); board.add_wall(Vector2i(dimensione.x - 1, y), Vector2i(dimensione.x, y))
	# il primo piano: facciata e fianco verso la direzione, li crollato in un punto
	_riga(1, 5, "SSSSSSSSSSS", "facciata"); _colonna(4, 2, "SSSS", "facciata"); _colonna(15, 2, "SS..", "stucco")
	_riga(4, 5, "#P#####..P#", "stucco"); _colonna(9, 2, "#P#", "stucco")
	# il piano terra: facciata col portone, fianco sud sfondato, retro con l'angolo crollato
	_colonna(4, 6, "##PP######", "facciata"); _riga(15, 5, "#VV#VV#RR#V#V##RR", "facciata"); _colonna(21, 2, "#VV##PP##.##VR", "facciata"); _riga(1, 16, "#VP#V#", "facciata")
	_colonna(15, 6, "#PP#", "stucco"); _riga(6, 16, "#VP#V#", "stucco")
	# il caveau: cemento e acciaio. La porta tonda guarda l'atrio
	_riga(8, 16, "######", "blindato"); _riga(13, 16, "######", "blindato"); _colonna(15, 12, "##", "blindato")
	for w in muri: if board.quota(w[0]) != board.quota(w[1]) and board._walls.has(board._edge(w[0], w[1])): board.muri_su[board._edge(w[0], w[1])] = true
	for f in [[5, 6], [6, 6], [7, 6], [11, 5], [13, 5]]: if board.quota(Vector2i(f[0], f[1])) != board.quota(Vector2i(f[0] + 1, f[1])): board.add_salto(Vector2i(f[0], f[1]), Vector2i(f[0] + 1, f[1]))
	board.chiudi_salti()


func _props() -> Array:
	# modello, caselle, rotazione. Libere le caselle davanti a porte, scale e uscite; passaggi larghi due dove si puo
	var out := _posa([
		# archivio, al primo piano
		["p_tavolo_m", [Vector2i(5, 2)], 0], ["p_schedario_m", [Vector2i(6, 2)], 0], ["p_libreria_m", [Vector2i(8, 2)], 0], ["p_schedario_m", [Vector2i(9, 2)], 0], [CassaArmi.NOME, [Vector2i(8, 4)], 180], ["p_scrivania_m", [Vector2i(9, 4)], 180],
		# l'ufficio col pavimento rotto
		["p_scrivania_m", [Vector2i(11, 2)], 0], ["p_ribaltata_m", [Vector2i(12, 3)], 20], ["p_scrivania_m", [Vector2i(14, 2)], 0], ["p_libreria_m", [Vector2i(15, 2)], 0], [CassaArmi.NOME, [Vector2i(15, 3)], -90], ["p_macerie_m", [Vector2i(10, 4)], 30],
		# la direzione
		["p_libreria_m", [Vector2i(16, 2)], 0], ["p_schedario_m", [Vector2i(20, 2)], 0], [CassaArmi.NOME, [Vector2i(21, 2)], -10], ["p_scrivania_m", [Vector2i(19, 4)], 180], ["p_divano_m", [Vector2i(16, 5)], 90], ["p_vaso_m", [Vector2i(16, 6)], 0], [CassaArmi.NOME, [Vector2i(21, 6)], 190],
		# dietro gli sportelli
		["p_scrivania_m", [Vector2i(9, 6)], 0], ["p_schedario_m", [Vector2i(11, 6)], 0], [CassaArmi.NOME, [Vector2i(13, 6)], 5], ["p_libreria_m", [Vector2i(15, 6)], 0],
		# l'atrio
		["p_sacchi_m", [Vector2i(7, 9)], 90], ["p_sacchi_m", [Vector2i(7, 10)], 84], ["p_scrivania_m", [Vector2i(6, 13)], 25], ["p_tavolo_m", [Vector2i(9, 13)], 0], ["p_ribaltata_m", [Vector2i(11, 13)], -30], ["p_distributore_m", [Vector2i(5, 15)], 90], ["p_vaso_m", [Vector2i(5, 11)], 0], [CassaArmi.NOME, [Vector2i(15, 15)], 96], ["p_macerie_m", [Vector2i(14, 15)], 60], ["p_divano_m", [Vector2i(9, 15)], 180],
		# il retro
		["p_server_m", [Vector2i(18, 15)], 180], ["p_macerie_m", [Vector2i(20, 14)], 10],
		# fuori
		["p_sacchi_m", [Vector2i(3, 3)], 70], ["p_sacchi_m", [Vector2i(2, 3)], 60], ["p_sacchi_m", [Vector2i(3, 14)], 110], ["p_sacchi_m", [Vector2i(2, 14)], 130], ["p_frisia_m", [Vector2i(0, 4)], 20], ["p_frisia_m", [Vector2i(0, 15)], -30], ["p_lampione_m", [Vector2i(3, 5)], 90], ["p_lampione_m", [Vector2i(3, 12)], 90], [CassaArmi.NOME, [Vector2i(3, 2)], 20],
		["p_scatoloni_m", [Vector2i(7, 0)], 0], ["p_pallet_m", [Vector2i(8, 0)], 4], ["p_generatore_m", [Vector2i(14, 0)], 0], ["p_barile_m", [Vector2i(20, 0)], 0], ["p_gomme_m", [Vector2i(22, 0)], 0],
		["p_jersey_m", [Vector2i(23, 4)], 90], ["p_macerie_m", [Vector2i(23, 11)], 0], ["p_mattoni_m", [Vector2i(22, 13)], 20], ["p_frisia_m", [Vector2i(23, 15)], 10], ["p_frisia_m", [Vector2i(19, 17)], 0], ["p_sacchi_m", [Vector2i(16, 17)], 5], ["p_sacchi_m", [Vector2i(17, 17)], -5], [CassaArmi.NOME, [Vector2i(20, 16)], 12], ["p_macerie_m", [Vector2i(11, 16)], 70]])
	for q in [[COLONNE, "banca_colonna"], [PILASTRI, "banca_colonna"], [BANCO, "banca_sportello"], [[LAMPADARIO], "banca_lampadario"], [FURGONE, "banca_furgone"], [TIMPANO, "banca_colonna"]]: for c: Vector2i in q[0]: board.add_crate(c, q[1])
	for c: Vector2i in Banca.POSTI: if Banca.POSTI[c] == Estrazione.Genere.SACCO: board.add_crate(c, "banca_sacco")
	return out


# --- vista

enum Z {STRADA, PORTICO, ATRIO, DIREZIONE, PRIMO, CAVEAU, CORRIDOIO, FRANA}
enum P {MARMO = 9, OTTONE = 10, VERNICE = 12, PIETRA = 13, VETRO = 14, GOMMA = 15}          # COLOR.r * 16, oltre a T
enum V {FERRO, GIALLO, VERDE, PANNA, ROSSO, SOLDI, BLU, NERO, STRISCE, ACCIAIO, TELA, CASSETTE, TEGOLE, BLINDATO}   # COLOR.b * 16

const H1 := 2 * M                 # il piano terra
const H2 := SU * M                # il primo piano
const TONDA := Vector3(16.0, H1 + 0.80, 11.0)      # il centro della porta del caveau
const RAGGIO := 0.92

const CALDA := Color(1.0, 0.66, 0.34); const FREDDA := Color(0.66, 0.80, 1.0); const VERDE := Color(0.30, 1.0, 0.55); const BIANCA := Color(1.0, 0.90, 0.74)
const LUCI := [
	[Vector3(10.5, H1 + 0.95, 11.6), CALDA, 1.5, 4.8], [Vector3(11.0, H1 + 1.25, 7.3), BIANCA, 2.0, 3.8], [Vector3(6.4, H1 + 1.6, 9.0), CALDA, 1.5, 3.8], [Vector3(14.4, H1 + 1.5, 10.8), BIANCA, 1.7, 3.6],
	[Vector3(19.0, H1 + 1.6, 11.0), Color(0.80, 1.0, 0.84), 2.8, 4.2], [Vector3(19.3, H1 + 0.85, 4.4), VERDE, 1.2, 2.4], [Vector3(17.4, H1 + 1.6, 3.4), CALDA, 1.9, 3.6],
	[Vector3(7.2, H2 + 1.3, 3.2), CALDA, 1.9, 3.6], [Vector3(13.0, H2 + 1.5, 3.4), FREDDA, 1.5, 4.0], [Vector3(18.8, H1 + 1.4, 7.8), Color(1.0, 0.38, 0.26), 1.4, 3.2],
	[Vector3(3.4, 2.1, 5.5), CALDA, 2.3, 4.4], [Vector3(3.4, 2.1, 12.5), CALDA, 2.3, 4.4], [Vector3(19.0, H1 + 1.2, 15.0), CALDA, 1.4, 3.0], [Vector3(8.6, 1.7, 17.2), FREDDA, 1.2, 3.2],
	[Vector3(12.0, H1 + 1.4, 14.4), FREDDA, 1.2, 3.2], [Vector3(22.8, 1.9, 7.8), CALDA, 1.3, 3.0]]
## Le luci che si specchiano nel marmo e nelle pozze: dieci, tante quante ne legge banca.gdshader.
const SPECCHI := [[Vector3(10.5, H1 + 0.5, 11.5), CALDA, 1.3], [Vector3(9.6, H1 + 0.75, 8.4), VERDE, 0.7], [Vector3(12.6, H1 + 0.75, 8.4), VERDE, 0.7], [Vector3(6.4, H1 + 1.1, 9.0), CALDA, 0.8], [Vector3(14.6, H1 + 1.1, 10.8), BIANCA, 0.8],
	[Vector3(3.5, 2.1, 5.5), CALDA, 0.9], [Vector3(3.5, 2.1, 12.5), CALDA, 0.9], [Vector3(10.5, H2 - 0.45, 6.1), BIANCA, 0.8], [Vector3(5.2, 1.2, 17.4), Color(1.0, 0.86, 0.62), 0.9], [Vector3(15.7, H1 + 1.7, 11.0), Color(1.0, 0.12, 0.06), 0.0]]

var sacchi: Dictionary[Vector2i, Node3D] = {}      # i sacchi nel caveau: chi ne prende uno lo toglie da qui
var porta: Node3D                                  # la porta tonda, gira sul cardine
var volante: Node3D


func _arch(w: bool) -> ShaderMaterial:
	var m := super(w); m.set_shader_parameter("specchi", SPECCHI.map(func(s: Array) -> Vector4: return Vector4(s[0].x, s[0].y, s[0].z, s[2]))); m.set_shader_parameter("specchi_tinta", SPECCHI.map(func(s: Array) -> Vector3: return Vector3(s[1].r, s[1].g, s[1].b))); return m


func _zona(c: Vector2i) -> int:
	if c in FRANA: return Z.FRANA
	if PRIMO.has_point(c): return Z.PRIMO
	if DIREZIONE.has_point(c): return Z.DIREZIONE
	if Banca.DENTRO.has_point(c): return Z.CAVEAU
	if CORRIDOIO.has_point(c) or RETRO.has_point(c): return Z.CORRIDOIO
	if EDIFICIO.has_point(c): return Z.ATRIO
	return Z.PORTICO if board.quota(c) == 2 else Z.STRADA


func _altezza(p: Vector2) -> float:
	var c := Vector2i(clampi(floori(p.x), 0, dimensione.x - 1), clampi(floori(p.y), 0, dimensione.y - 1)); var gr := _rumore.get_noise_2d(p.x * 14.0, p.y * 14.0)
	if c in SCALA: return H1
	if c.x in [12, 13] and p.y > 4.9 and p.y < 6.12: return lerpf(H2, H1, clampf((p.y - 4.95) / 1.12, 0, 1)) + 0.05 * gr   # il pavimento crollato
	if c.x == 3 and c.y >= 2 and c.y < 16 and p.x > 3.5: return STRADA * M + 0.15 * clampf(floorf((p.x - 3.5) / 0.125), 0, 3)          # i gradini
	return board.quota(c) * M - (0.012 if _zona(c) == Z.STRADA else 0.0) + (minf(gr, 0.0) * 0.03 if _zona(c) == Z.STRADA else 0.0)


## Il diorama tagliato: la strada tutta alla stessa quota.
func _taglio() -> void:
	var h := STRADA * M - 0.03
	for x in dimensione.x: for z in [0.02, dimensione.y - 0.02]: _blocco(Vector3(x + 0.5, h / 2, z), Vector3(1, h, 0.05), T.TAGLIO)
	for y in dimensione.y: for x in [0.02, dimensione.x - 0.02]: _blocco(Vector3(x, h / 2, y + 0.5), Vector3(0.05, h, 1), T.TAGLIO)


func _vernice(centro: Vector3, g: Vector3, quale: int, b := Basis.IDENTITY, tipo: int = P.VERNICE) -> void: _tinta = quale; _blocco(centro, g, tipo, b); _tinta = 0
func _giro(centro: Vector3, raggio: float, lungo: float, asse: Vector3, tipo: int, quale := 0, lati := 14) -> void: _tinta = quale; _tondo(centro, raggio, lungo, asse, tipo, lati); _tinta = 0


## Un pezzo a parte, che si puo muovere: si disegna attorno allo zero e prende lo stesso materiale.
func _a_parte(disegna: Callable) -> MeshInstance3D:
	var prima := _pezzi; _pezzi = {}; disegna.call(); var n: MeshInstance3D = null
	for k in _pezzi:
		var q := _nodo(_pezzi[k])
		if n == null: n = q
		else: q.reparent(n, false)
	_pezzi = prima; return n


## Lettere vere in rilievo, dal carattere dei titoli.
func _scritta(testo: String, p: Vector3, b: Basis, alta: float, tipo: int, quale := 0, spessa := 0.07) -> void:
	var t := TextMesh.new(); t.text = testo; t.font = Stile.TITOLI; t.font_size = 64; t.pixel_size = alta / 46.0; t.depth = spessa
	var a := t.surface_get_arrays(0); var q := _quadro(p); var k: int = q[0].size(); var col := Color(tipo / 16.0, 0.3, quale / 16.0)
	for i in a[Mesh.ARRAY_VERTEX].size(): q[0].append(p + b * a[Mesh.ARRAY_VERTEX][i]); q[1].append((b * a[Mesh.ARRAY_NORMAL][i]).normalized()); q[2].append(col)
	for i: int in a[Mesh.ARRAY_INDEX]: q[3].append(k + i)


func _costruzioni() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 28
	for w in muri: _parete(w, r)
	_facciata(r); _primo(r); _atrio(r); _direzione(); _caveau(r); _strada(r); _macerie(r)
	for k in _pezzi: _nodo(_pezzi[k])
	_pezzi.clear(); _porta_tonda()


func _parete(w: Array, r: RandomNumberGenerator) -> void:
	var a: Vector2i = w[0]; var z: Vector2i = w[1]; var stile: String = w[2]; var come: String = w[3]; var alto: bool = board.muri_su.has(board._edge(a, z)); var qa := board.quota(a); var qz := board.quota(z)
	var p := (Vector3(a.x, 0, a.y) + Vector3(z.x, 0, z.y)) / 2 + Vector3(0.5, (maxi(qa, qz) if alto or come != "porta" else mini(qa, qz)) * M, 0.5); var l := Vector3(0, 0, 1) if a.y == z.y else Vector3(1, 0, 0); var s := Vector3(1, 0, 1) - l; var h := WALL_H
	var crollo := 0.0   # il primo piano verso est e sbrecciato
	if stile == "facciata" and qa + qz >= 5 and a.x >= 10: crollo = r.randf_range(0.10, 0.42)
	if come == "porta":
		p.y = maxi(qa, qz) * M
		for k in [-1, 1]:
			if _porta_accanto(w, a, k): continue
			var t: int = P.MARMO if stile == "facciata" else T.ASSI; _tinta = 0; _blocco(p + l * 0.46 * k + Vector3(0, h / 2 + 0.03, 0), l * 0.10 + s * 0.24 + Vector3(0, h + 0.06, 0), t); _blocco(p + l * 0.46 * k + Vector3(0, h + 0.09, 0), l * 0.14 + s * 0.30 + Vector3(0, 0.06, 0), P.OTTONE)
		_blocco(p + Vector3(0, 0.006, 0), l + s * 0.18 + Vector3(0, 0.02, 0), P.OTTONE)
		if qa != qz:   # due gradini dalla parte bassa
			var giu := (Vector3(z.x - a.x, 0, z.y - a.y)) * (1 if qa > qz else -1)
			for i in 2: _blocco(p + giu * (0.22 + 0.16 * i) + Vector3(0, -0.40 - 0.10 * i, 0), l * 0.98 + s * (0.44 - 0.0 * i) + Vector3(0, 0.40 - 0.20 * i, 0), P.PIETRA)
		return
	match stile:
		"facciata":
			rivestimenti[a + z + Vector2i.ONE] = "sassi"
			if come == "rotto":
				for i in 5: var q := r.randf_range(0.05, 0.42); _blocco(p + l * (-0.4 + 0.2 * i) + Vector3(0, q / 2, 0), l * 0.21 + s * r.randf_range(0.14, 0.20) + Vector3(0, q, 0), P.PIETRA if i % 2 else T.MATTONI)
				return
			if come == "finestra": _blocco(p + l * 0.5 + Vector3(0, h / 2, 0), l * 0.10 + s * 0.24 + Vector3(0, h, 0), P.PIETRA); return
			if crollo > 0.0:
				for i in 4: var q := h * (1.0 - crollo * r.randf_range(0.7, 2.0)); _blocco(p + l * (-0.375 + 0.25 * i) + Vector3(0, q / 2, 0), l * 0.25 + s * 0.19 + Vector3(0, q, 0), P.PIETRA if i % 3 else T.MATTONI)
				return
			_blocco(p + Vector3(0, h / 2, 0), l + s * 0.19 + Vector3(0, h, 0), P.PIETRA); _blocco(p + Vector3(0, 0.08, 0), l + s * 0.25 + Vector3(0, 0.16, 0), P.PIETRA); _blocco(p + Vector3(0, h + 0.02, 0), l * 1.02 + s * 0.30 + Vector3(0, 0.09, 0), P.PIETRA)
		"stucco":
			rivestimenti[a + z + Vector2i.ONE] = "cemento"
			if come == "finestra": _blocco(p + l * 0.5 + Vector3(0, h / 2, 0), l * 0.08 + s * 0.18 + Vector3(0, h, 0), T.ASSI); return
			_blocco(p + Vector3(0, 0.20, 0), l + s * 0.17 + Vector3(0, 0.40, 0), T.ASSI); _vernice(p + Vector3(0, 0.40 + (h - 0.40) / 2, 0), l + s * 0.13 + Vector3(0, h - 0.40, 0), 5, Basis.IDENTITY, P.PIETRA)
			_blocco(p + Vector3(0, 0.41, 0), l + s * 0.19 + Vector3(0, 0.025, 0), P.OTTONE); _blocco(p + Vector3(0, h, 0), l * 1.02 + s * 0.20 + Vector3(0, 0.05, 0), T.ASSI)
		"blindato":
			rivestimenti[a + z + Vector2i.ONE] = "lamiera"; _vernice(p + Vector3(0, h / 2 + 0.05, 0), l * 1.02 + s * 0.30 + Vector3(0, h + 0.10, 0), 9, Basis.IDENTITY, P.PIETRA); _vernice(p + Vector3(0, h + 0.11, 0), l * 1.03 + s * 0.36 + Vector3(0, 0.05, 0), V.BLINDATO)
			for q in [0.16, 0.82]: _vernice(p + Vector3(0, q, 0), l + s * 0.34 + Vector3(0, 0.07, 0), V.BLINDATO)
			for k in [-0.375, -0.125, 0.125, 0.375]: for q in [0.16, 0.82]: for f in [-1, 1]: _giro(p + l * k + s * 0.175 * f + Vector3(0, q, 0), 0.018, 0.02, s, P.VERNICE, V.ACCIAIO, 6)


## Colonna di marmo: base, fusto, capitello. rotta: in cima si vedono i ferri.
func _colonna_di_marmo(p: Vector3, alta: float, raggio: float, rotta: bool, r: RandomNumberGenerator) -> void:
	_blocco(p + Vector3(0, 0.05, 0), Vector3(raggio * 2.9, 0.10, raggio * 2.9), P.MARMO); _giro(p + Vector3(0, 0.14, 0), raggio * 1.25, 0.09, Vector3.UP, P.MARMO, 0, 16); _giro(p + Vector3(0, alta / 2 + 0.1, 0), raggio, alta - 0.2, Vector3.UP, P.MARMO, 0, 18)
	for i in 12: var a := TAU * i / 12; _blocco(p + Vector3(cos(a) * raggio, alta / 2 + 0.1, sin(a) * raggio), Vector3(0.022, alta - 0.24, 0.03), P.MARMO, Basis(Vector3.UP, -a))
	if rotta:
		for i in 6: var a := TAU * i / 6 + 0.3; _blocco(p + Vector3(cos(a) * raggio * 0.55, alta + 0.02, sin(a) * raggio * 0.55), Vector3(raggio, r.randf_range(0.08, 0.30), raggio * 0.8), P.MARMO, Basis(Vector3(r.randf() * 0.5, 1, r.randf() * 0.5).normalized(), a))
		for i in 4: var a := TAU * i / 4 + 0.6; var q := p + Vector3(cos(a) * raggio * 0.5, alta, sin(a) * raggio * 0.5); _trave(q, q + Vector3(r.randf_range(-0.14, 0.14), r.randf_range(0.24, 0.42), r.randf_range(-0.14, 0.14)), 0.022, T.FERRO)
	else: _giro(p + Vector3(0, alta - 0.02, 0), raggio * 1.18, 0.08, Vector3.UP, P.MARMO, 0, 16); _blocco(p + Vector3(0, alta + 0.09, 0), Vector3(raggio * 2.8, 0.13, raggio * 2.8), P.MARMO)


## Fuori: le quattro colonne del portico, il cornicione con le lettere, il timpano venuto giu sulla strada.
func _facciata(r: RandomNumberGenerator) -> void:
	for i in COLONNE.size(): var c := COLONNE[i]; _colonna_di_marmo(Vector3(c.x + 0.5, H1, c.y + 0.5), [1.75, 1.05, 1.85, 0.62][i], 0.21, i in [1, 3], r)
	# il tratto di architrave rimasto su, fra la prima colonna e la parete
	_blocco(Vector3(4.55, H1 + 1.98, 4.15), Vector3(0.34, 0.24, 1.9), P.PIETRA); _blocco(Vector3(4.55, H1 + 2.13, 4.15), Vector3(0.48, 0.07, 2.0), P.PIETRA)
	# le lettere d'ottone sul fianco sud: l'ultima ha ceduto
	var y := H1 + WALL_H + 0.29; _blocco(Vector3(7.45, H1 + WALL_H + 0.075, 16.06), Vector3(4.0, 0.06, 0.24), P.PIETRA)
	for i in 5: var storta := i == 3; _scritta("BANCA"[i], Vector3(5.95 + 0.75 * i, y - (0.10 if storta else 0.0), 16.08), Basis(Vector3.BACK, -0.38 if storta else 0.0), 0.62, P.VETRO, 0 if storta else 8, 0.09)      # la C penzola, spenta
	# il timpano caduto, poggiato di traverso
	var b := Basis(Vector3.UP, 0.16) * Basis(Vector3.RIGHT, -0.96); var o := Vector3(TIMPANO[0].x + 1.05, STRADA * M + 0.34, TIMPANO[0].y + 0.55)
	for i in 9: var x := -1.0 + 0.25 * i; var q := 0.62 * (1.0 - absf(x) / 1.18); _blocco(o + b * Vector3(x, q / 2 - 0.22, 0), Vector3(0.25, q, 0.17), P.PIETRA, b)
	_blocco(o + b * Vector3(0, -0.27, 0.02), Vector3(2.36, 0.13, 0.26), P.PIETRA, b)
	for k in [-1, 1]: var lungo := Vector2(1.18, 0.66).length(); _blocco(o + b * Vector3(0.59 * k, 0.12, 0.02), Vector3(lungo, 0.10, 0.26), P.PIETRA, b * Basis(Vector3.BACK, -0.51 * k))
	_giro(o + b * Vector3(0, 0.05, 0.09), 0.17, 0.05, b.z, P.OTTONE, 0, 18); _scritta("W", o + b * Vector3(0, 0.05, 0.13), b, 0.20, P.MARMO, 2, 0.03)
	for i in 14: var g := r.randf_range(0.06, 0.20); _blocco(o + Vector3(r.randf_range(-1.3, 1.4), -0.30, r.randf_range(0.2, 0.9)), Vector3(g * 1.3, g * 0.8, g), P.PIETRA, Basis(Vector3(r.randf(), 2, r.randf()).normalized(), r.randf() * PI))
	# le lanterne ai lati del portone e il tappeto rosso
	for z in [7.72, 10.28]: _blocco(Vector3(4.84, H1 + 0.72, z), Vector3(0.10, 0.05, 0.05), P.OTTONE); _vernice(Vector3(4.76, H1 + 0.66, z), Vector3(0.12, 0.20, 0.12), 1, Basis.IDENTITY, P.VETRO); _blocco(Vector3(4.76, H1 + 0.79, z), Vector3(0.17, 0.04, 0.17), P.OTTONE)
	_vernice(Vector3(5.6, H1 + 0.008, 9.0), Vector3(3.0, 0.014, 1.1), V.ROSSO); for k in [-1, 1]: _blocco(Vector3(5.6, H1 + 0.010, 9.0 + 0.50 * k), Vector3(3.0, 0.014, 0.05), P.OTTONE)


## Il primo piano: la balaustra sull'atrio, la scala, le capriate del tetto sfondato.
func _primo(r: RandomNumberGenerator) -> void:
	_scala(SCALA[0]); _scala(SCALA[1])
	for x in [5.98, 8.02]: _trave(Vector3(x, H1 + 0.55, 7.0), Vector3(x, H2 + 0.42, 6.0), 0.05, P.OTTONE); for i in 5: _trave(Vector3(x, H1 + 0.10 + 0.24 * i, 6.9 - 0.2 * i), Vector3(x, H1 + 0.62 + 0.22 * i, 6.9 - 0.2 * i), 0.025, T.FERRO)
	_bordi(PRIMO, H2, func(p: Vector3, l: Vector3, n: Vector3) -> void:
		var giu := r.randf() < 0.22 and p.z > 5.5; _blocco(p + Vector3(0, -0.05, 0) + n * 0.05, l + n.abs() * 0.16 + Vector3(0, 0.12, 0), T.ASSI)
		if giu: _trave(p - l * 0.45 + Vector3(0, 0.40, 0), p + l * 0.30 + n * 0.10 + Vector3(0, 0.06, 0), 0.05, P.OTTONE); return
		_blocco(p + Vector3(0, 0.42, 0), l * 1.02 + n.abs() * 0.07 + Vector3(0, 0.045, 0), P.OTTONE); for k in 5: _blocco(p + l * (-0.4 + 0.2 * k) + Vector3(0, 0.20, 0), Vector3(0.03, 0.40, 0.03), T.FERRO))
	# sotto la balaustra: lesene, pannelli e l'orologio della banca
	for x in [5, 8, 9, 10, 11, 14, 15]:
		_blocco(Vector3(x + 0.5, H1 + 0.52, 6.02), Vector3(0.72, 0.74, 0.03), T.ASSI); _blocco(Vector3(x + 0.5, H1 + 0.93, 6.025), Vector3(0.74, 0.025, 0.04), P.OTTONE); _blocco(Vector3(x + 0.02, H1 + 0.55, 6.04), Vector3(0.12, 1.10, 0.08), P.MARMO); _tinta = 0
	_giro(Vector3(11.0, H1 + 0.86, 6.08), 0.29, 0.08, Vector3.BACK, P.OTTONE, 0, 24); _giro(Vector3(11.0, H1 + 0.86, 6.125), 0.245, 0.02, Vector3.BACK, P.VETRO, 6, 24)
	for t in [[0.6, 0.13, 0.03], [-1.9, 0.19, 0.02]]: _vernice(Vector3(11.0, H1 + 0.86, 6.145) + Vector3(sin(t[0]), cos(t[0]), 0) * t[1] / 2, Vector3(t[2], t[1], 0.012), V.NERO, Basis(Vector3.BACK, -t[0]))
	# le capriate: due intere, le altre spezzate
	for i in 4:
		var x: float = [6.0, 8.9, 11.6, 14.4][i]; var o := Vector3(x, H2 + WALL_H + 0.08, 0); var rotta := i in [2]
		_trave(o + Vector3(0, 0, 2.0), o + Vector3(0, 0.62, 3.1), 0.085, T.PALI)
		if not rotta: _trave(o + Vector3(0, 0.62, 3.1), o + Vector3(0, 0.12, 4.15), 0.085, T.PALI); _trave(o + Vector3(0, 0.02, 2.0), o + Vector3(0, 0.02, 4.2), 0.085, T.PALI); _trave(o + Vector3(0, 0.02, 3.1), o + Vector3(0, 0.6, 3.1), 0.06, T.PALI)
		else: _trave(o + Vector3(0, 0.55, 3.0), o + Vector3(0.45, -WALL_H, 3.9), 0.085, T.PALI)
	for t in [[5.1, 9.2, 0.62, 3.1], [5.1, 11.6, 0.31, 2.55], [13.2, 15.9, 0.31, 2.55]]: _trave(Vector3(t[0], H2 + WALL_H + 0.13 + t[2], t[3]), Vector3(t[1], H2 + WALL_H + 0.13 + t[2], t[3]), 0.05, T.PALI)
	for q in [[5.6, 1.1], [6.8, 1.0], [8.0, 1.2], [14.9, 1.0]]: _vernice(Vector3(q[0], H2 + WALL_H + 0.22, 2.12), Vector3(q[1], 0.05, 0.52), V.TEGOLE, Basis(Vector3.RIGHT, -0.52) * Basis(Vector3.BACK, r.randf_range(-0.05, 0.05)))   # le ultime tegole
	# la lastra caduta: ferri e travetti
	for i in 7: var x := 12.1 + 0.3 * i; _trave(Vector3(x, H2 - 0.10, 4.95), Vector3(x + r.randf_range(-0.08, 0.08), H2 - r.randf_range(0.05, 0.30), 5.0 + r.randf_range(0.20, 0.50)), 0.022, T.FERRO)
	for i in 20: var g := r.randf_range(0.07, 0.22); var z := r.randf_range(5.0, 6.9); _blocco(Vector3(r.randf_range(12.0, 14.0), maxf(lerpf(H2, H1, (z - 4.95) / 1.12), H1) + g * 0.2, z), Vector3(g * 1.4, g * 0.6, g), P.PIETRA if i % 3 else T.MATTONI, Basis(Vector3(r.randf(), 2, r.randf()).normalized(), r.randf() * PI))
	for x in [12.0, 13.98]: _trave(Vector3(x, H2 - 0.04, 5.0), Vector3(x, H1 + 0.06, 6.25), 0.10, T.ASSI)


## Gli sportelli, le corde della fila, il lampadario caduto, i pilastri.
func _atrio(r: RandomNumberGenerator) -> void:
	for i in BANCO.size():
		var p := Vector3(BANCO[i].x + 0.5, H1, 8.5)
		_vernice(p + Vector3(0, 0.25, 0), Vector3(1.0, 0.50, 0.56), 1, Basis.IDENTITY, P.MARMO); _blocco(p + Vector3(0, 0.03, 0.02), Vector3(1.0, 0.06, 0.60), P.OTTONE); _blocco(p + Vector3(0, 0.52, 0), Vector3(1.02, 0.05, 0.70), P.MARMO); _blocco(p + Vector3(0, 0.27, 0.285), Vector3(0.74, 0.34, 0.02), T.ASSI)
		for k in [-1, 1]: _blocco(p + Vector3(0.48 * k, 0.76, 0.02), Vector3(0.05, 0.46, 0.07), P.OTTONE)
		_blocco(p + Vector3(0, 1.00, 0.02), Vector3(1.02, 0.07, 0.10), T.ASSI); _vernice(p + Vector3(0, 1.00, 0.08), Vector3(0.22, 0.12, 0.03), 2, Basis.IDENTITY, P.OTTONE); _scritta(str(i + 1), p + Vector3(0, 1.00, 0.10), Basis.IDENTITY, 0.10, P.VERNICE, V.NERO, 0.01)
		for k in 7: if absf(k - 3) > 0.9 or i == 3: if r.randf() > 0.12: _blocco(p + Vector3(-0.39 + 0.13 * k, 0.76, 0.02), Vector3(0.016, 0.44, 0.016), P.OTTONE)   # la grata, col varco in mezzo
		if i in [0, 3]: _giro(p + Vector3(0.24, 0.60, -0.10), 0.012, 0.14, Vector3.UP, P.OTTONE); _vernice(p + Vector3(0.24, 0.69, -0.06), Vector3(0.24, 0.05, 0.10), 5, Basis.IDENTITY, P.VETRO)   # la lampada verde
	for i in PILASTRI.size(): _colonna_di_marmo(Vector3(PILASTRI[i].x + 0.5, H1, PILASTRI[i].y + 0.5), [1.55, 0.95][i], 0.23, i == 1, r)
	# la fila: paletti d'ottone e cordone rosso
	for f in [[Vector3(9.15, H1, 9.35), Vector3(10.05, H1, 9.35)], [Vector3(10.05, H1, 9.35), Vector3(10.95, H1, 9.35)], [Vector3(13.1, H1, 9.4), Vector3(13.95, H1, 9.25)]]:
		for q: Vector3 in f: _giro(q + Vector3(0, 0.02, 0), 0.10, 0.03, Vector3.UP, P.OTTONE, 0, 14); _giro(q + Vector3(0, 0.22, 0), 0.018, 0.42, Vector3.UP, P.OTTONE, 0, 8); _giro(q + Vector3(0, 0.45, 0), 0.034, 0.05, Vector3.UP, P.OTTONE, 0, 10)
		var prima: Vector3 = f[0] + Vector3(0, 0.38, 0); for i in 6: var t := (i + 1) / 6.0; var q: Vector3 = f[0].lerp(f[1], t) + Vector3(0, 0.38 - 0.13 * sin(PI * t), 0); _tinta = V.ROSSO; _trave(prima, q, 0.032, P.VERNICE); _tinta = 0; prima = q
	# il lampadario venuto giu, ancora acceso a meta
	var c := Vector3(LAMPADARIO.x + 0.5, H1 + 0.24, LAMPADARIO.y + 0.5); var b := Basis(Vector3(1, 0, 0.4).normalized(), 0.30); _giro(c, 0.05, 0.55, b.y, P.OTTONE)
	for anello in [[0.40, -0.05, 12], [0.24, 0.16, 8]]:
		for i: int in anello[2]:
			var a := TAU * i / float(anello[2]); var z := TAU * (i + 1) / float(anello[2]); var q := c + b * Vector3(cos(a) * anello[0], anello[1], sin(a) * anello[0]); _trave(q, c + b * Vector3(cos(z) * anello[0], anello[1], sin(z) * anello[0]), 0.035, P.OTTONE)
			if i % 2 == 0: _trave(c + b * Vector3(0, anello[1], 0), q, 0.022, P.OTTONE); _giro(q + b.y * 0.07, 0.028, 0.10, b.y, P.VETRO, 1 if (i / 2) % 3 else 0, 8)
	for i in 5: _trave(c + b.y * 0.27 + Vector3(0.12 * i, 0.02 * i - 0.05 * i * i * 0.4, 0.05 * i), c + b.y * 0.27 + Vector3(0.12 * (i + 1), 0.02 * (i + 1) - 0.05 * (i + 1) * (i + 1) * 0.4, 0.05 * (i + 1)), 0.03, T.FERRO)
	for i in 34: var q := Vector3(c.x + r.randfn(0, 0.62), H1 + 0.012, c.z + r.randfn(0, 0.62)); var g := r.randf_range(0.02, 0.06); _vernice(q, Vector3(g, 0.012, g * 0.7), 7, Basis(Vector3.UP, r.randf() * PI), P.VETRO)


func _direzione() -> void:
	# il quadro storto sulla cassaforte a muro, la lampada verde, la bandierina
	var p := Vector3(18.6, H1 + 0.58, 2.12); _vernice(p, Vector3(0.42, 0.42, 0.06), V.BLINDATO); _giro(p + Vector3(0.07, 0, 0.04), 0.06, 0.03, Vector3.BACK, P.OTTONE); var b := Basis(Vector3.BACK, -0.30); _blocco(p + Vector3(0.42, 0.02, 0.05), Vector3(0.60, 0.44, 0.04), P.OTTONE, b); _vernice(p + Vector3(0.42, 0.02, 0.075), Vector3(0.50, 0.34, 0.01), V.VERDE, b)
	var d := Vector3(19.72, H1 + 0.46, 4.36); _giro(d + Vector3(0, 0.09, 0), 0.014, 0.18, Vector3.UP, P.OTTONE); _vernice(d + Vector3(0, 0.20, 0.03), Vector3(0.24, 0.06, 0.11), 5, Basis.IDENTITY, P.VETRO)


## Le cassette di sicurezza sulle pareti, i carrelli coi sacchi, il lingotto dimenticato, l'arco della porta.
func _caveau(r: RandomNumberGenerator) -> void:
	for x in range(16, 22): _vernice(Vector3(x + 0.5, H1 + 0.48, 9.19), Vector3(0.99, 0.90, 0.10), V.CASSETTE)
	for z in [9, 10, 12, 13]: _vernice(Vector3(21.86, H1 + 0.48, z + 0.5), Vector3(0.10, 0.90, 0.99), V.CASSETTE)
	for i in 9:   # qualcuna scassinata
		var x := r.randf_range(16.3, 21.6); var y := H1 + 0.13 * r.randi_range(1, 6) + 0.05; _vernice(Vector3(x, y, 9.30), Vector3(0.17, 0.10, r.randf_range(0.10, 0.26)), V.ACCIAIO)
	for c: Vector2i in Banca.POSTI:
		if Banca.POSTI[c] != Estrazione.Genere.SACCO: continue
		var p := Vector3(c.x + 0.5, H1, c.y + 0.5); _vernice(p + Vector3(0, 0.19, 0), Vector3(0.74, 0.04, 0.56), V.ACCIAIO); _vernice(p + Vector3(0, 0.08, 0), Vector3(0.70, 0.03, 0.52), V.FERRO)
		for a in [-1, 1]: for z in [-1, 1]: _giro(p + Vector3(0.30 * a, 0.04, 0.21 * z), 0.04, 0.03, Vector3.BACK, P.GOMMA, 0, 8); _vernice(p + Vector3(0.35 * a, 0.14, 0.26 * z), Vector3(0.03, 0.14, 0.03), V.FERRO)
		for z in [-1, 1]: _trave(p + Vector3(0.36, 0.2, 0.24 * z), p + Vector3(0.40, 0.58, 0.24 * z), 0.025, P.VERNICE)
		_trave(p + Vector3(0.40, 0.58, -0.25), p + Vector3(0.40, 0.58, 0.25), 0.028, P.VERNICE)
		var n := SaccoSoldi.nuovo(1.25); n.position = p + Vector3(-0.06, 0.21, 0.0); n.rotation.y = r.randf_range(-0.5, 0.2); add_child(n); sacchi[c] = n
		for i in 5: _mazzetta(p + Vector3(r.randf_range(-0.30, 0.22), 0.225 + 0.035 * (i % 2), r.randf_range(-0.2, 0.2)), r)
	# lungo le pareti, fra un carrello e l'altro: lingotti, mazzette impilate, cassettine aperte per terra. Basse e strette: ci si cammina
	for q in [[16.35, 9.40, 0], [18.5, 9.40, 1], [20.55, 9.42, 0], [21.45, 9.42, 1], [16.4, 13.72, 1], [18.5, 13.74, 0], [20.5, 13.74, 1]]:
		var o := Vector3(q[0], H1, q[1]); _vernice(o + Vector3(0, 0.03, 0), Vector3(0.52, 0.05, 0.26), V.NERO)
		if q[2] == 0:
			for k in 3: for i in 4 - k: for f in 2: _tinta = 9; _blocco(o + Vector3((i - (3 - k) / 2.0) * 0.115, 0.078 + k * 0.048, -0.06 + 0.12 * f), Vector3(0.095, 0.042, 0.105), P.VETRO); _tinta = 0
		else:
			for i in 3: for f in 2: for k in r.randi_range(1, 4): var m := o + Vector3((i - 1) * 0.155, 0.075 + k * 0.037, -0.055 + 0.11 * f); _vernice(m, Vector3(0.14, 0.035, 0.085), V.SOLDI, Basis(Vector3.UP, r.randf_range(-0.12, 0.12))); _vernice(m, Vector3(0.032, 0.0365, 0.088), V.PANNA)
	for i in 5: var c := Vector3(r.randf_range(16.6, 21.3), H1 + 0.05, r.randf_range(9.75, 13.3)); var b := Basis(Vector3.UP, r.randf() * PI); _vernice(c, Vector3(0.20, 0.09, 0.34), V.ACCIAIO, b); _vernice(c + Vector3(0, 0.042, 0), Vector3(0.17, 0.012, 0.31), V.NERO, b)
	for x in [16.12, 21.72]: _vernice(Vector3(x, H1 + 0.006, 11.5), Vector3(0.07, 0.01, 4.6), V.GIALLO)
	for z in [9.68, 13.44]: _vernice(Vector3(18.92, H1 + 0.006, z), Vector3(5.6, 0.01, 0.07), V.GIALLO)
	for i in 16: _mazzetta(Vector3(r.randf_range(16.3, 21.5), H1 + 0.02, r.randf_range(9.4, 13.6)), r)
	# il portale tondo, d'acciaio, con le strisce a terra
	for i in 22:
		var a := PI * 1.18 - (PI * 1.36) * i / 21.0; var q := TONDA + Vector3(0, sin(a), cos(a)) * (RAGGIO + 0.11); if q.y < H1 + 0.04: continue
		_vernice(q, Vector3(0.44, 0.33, 0.16), V.BLINDATO, Basis(Vector3.RIGHT, -a - PI / 2)); if i % 3 == 1: _giro(q + Vector3(-0.23, 0, 0), 0.035, 0.04, Vector3.RIGHT, P.VERNICE, V.ACCIAIO, 8)
	_vernice(Vector3(15.72, H1 + 0.008, 11.0), Vector3(0.20, 0.014, 2.0), V.STRISCE)
	_vernice(Vector3(15.80, H1 + 0.62, 9.52), Vector3(0.06, 0.26, 0.20), V.NERO); _vernice(Vector3(15.765, H1 + 0.68, 9.52), Vector3(0.012, 0.07, 0.14), 4, Basis.IDENTITY, P.VETRO)   # la pulsantiera


func _mazzetta(p: Vector3, r: RandomNumberGenerator) -> void: var b := Basis(Vector3.UP, r.randf() * PI); _vernice(p, Vector3(0.13, 0.035, 0.062), V.SOLDI, b); _vernice(p, Vector3(0.030, 0.038, 0.065), V.PANNA, b)


func _strada(r: RandomNumberGenerator) -> void:
	# il furgone portavalori, il muso a ovest, dietro aperto e vuoto
	var o := Vector3(FURGONE[0].x + 1.5, STRADA * M, FURGONE[0].y + 0.52); _vernice(o + Vector3(0, 0.26, 0), Vector3(2.7, 0.12, 0.66), V.NERO)
	_vernice(o + Vector3(0.42, 0.72, 0), Vector3(1.80, 0.86, 0.84), V.VERDE); _vernice(o + Vector3(0.42, 0.62, 0), Vector3(1.82, 0.12, 0.86), V.GIALLO); _vernice(o + Vector3(-0.86, 0.60, 0), Vector3(0.80, 0.58, 0.80), V.VERDE); _vernice(o + Vector3(-0.74, 0.98, 0), Vector3(0.54, 0.26, 0.78), V.VERDE)
	_vernice(o + Vector3(-1.02, 0.98, 0), Vector3(0.05, 0.22, 0.68), 0, Basis(Vector3.BACK, 0.25), P.VETRO); for k in [-1, 1]: _vernice(o + Vector3(-0.74, 0.98, 0.395 * k), Vector3(0.36, 0.17, 0.02), 0, Basis.IDENTITY, P.VETRO); _vernice(o + Vector3(-1.27, 0.54, 0.28 * k), Vector3(0.03, 0.12, 0.14), 3 if k == 1 else 0, Basis.IDENTITY, P.VETRO)
	for x in [-0.85, 0.75]: for k in [-1, 1]: _giro(o + Vector3(x, 0.22, 0.38 * k), 0.22, 0.17, Vector3.BACK, P.GOMMA, 0, 16); _giro(o + Vector3(x, 0.22, 0.38 * k), 0.11, 0.185, Vector3.BACK, P.VERNICE, V.ACCIAIO, 10)
	_vernice(o + Vector3(-1.31, 0.30, 0), Vector3(0.09, 0.14, 0.86), V.NERO); _vernice(o + Vector3(0.42, 1.17, 0), Vector3(1.4, 0.04, 0.66), V.FERRO); _scritta("VALORI", o + Vector3(0.42, 0.88, 0.43), Basis.IDENTITY, 0.20, P.VERNICE, V.PANNA, 0.02)
	_vernice(o + Vector3(1.48, 0.70, 0.52), Vector3(0.40, 0.78, 0.04), V.VERDE, Basis(Vector3.UP, -0.5)); for i in 9: _mazzetta(o + Vector3(r.randf_range(1.4, 2.4), 0.02, r.randf_range(-0.4, 0.3)), r)
	# nastro della polizia fra i lampioni e tombini
	for t in [Vector3(1.2, 0, 11.3), Vector3(13.2, 0, 17.3), Vector3(5.2, 0, 0.7)]: _giro(Vector3(t.x, STRADA * M + 0.004, t.z), 0.24, 0.016, Vector3.UP, T.FERRO, 0, 18)
	for i in 10: var z := 5.5 + 0.21 * i; _vernice(Vector3(3.42, STRADA * M + 0.62 - 0.10 * sin(PI * i / 9.0), z), Vector3(0.012, 0.06, 0.21), V.STRISCE)


## Dove il muro e venuto giu: mucchi di mattoni e ferri storti. Solo dove non si cammina o rasoterra.
func _macerie(r: RandomNumberGenerator) -> void:
	for d in [[Vector3(12.0, H1, 15.95), 0.9, 0.30, 26], [Vector3(21.6, H1, 15.7), 0.8, 0.5, 34], [Vector3(22.4, STRADA * M, 14.6), 0.7, 0.8, 22], [Vector3(12.2, STRADA * M, 16.4), 0.9, 0.3, 20], [Vector3(14.6, H1, 6.4), 0.5, 0.2, 10], [Vector3(4.6, H1, 13.6), 0.4, 0.5, 12]]:
		for i: int in d[3]:
			var g := r.randf_range(0.05, 0.19); var q: Vector3 = d[0] + Vector3(r.randfn(0, d[1] * 0.6), g * 0.25, r.randfn(0, d[2] * 0.6)); var qz := _altezza(Vector2(q.x, q.z)); if absf(qz - d[0].y) > 0.05: q.y = qz + g * 0.25
			_blocco(q, Vector3(g * 1.5, g * 0.7, g), P.PIETRA if i % 3 else T.MATTONI, Basis(Vector3(r.randf(), 2, r.randf()).normalized(), r.randf() * PI))
	for i in 7: var q := Vector3(20.2 + 0.28 * i, H1 + 0.1, 15.98); _trave(q, q + Vector3(r.randf_range(-0.2, 0.2), r.randf_range(0.25, 0.6), r.randf_range(-0.15, 0.25)), 0.022, T.FERRO)


## La porta tonda del caveau: un disco d'acciaio col volante e i perni. Gira sul cardine a sud e si appoggia al muro.
const APERTA := PI * 0.985   # quasi piatta contro il muro
func _porta_tonda() -> void:
	porta = Node3D.new(); porta.position = Vector3(TONDA.x - 0.24, TONDA.y, TONDA.z + RAGGIO + 0.10); add_child(porta); var c := Vector3(0, 0, -RAGGIO - 0.10)
	var n := _a_parte(func() -> void:
		_giro(c, RAGGIO, 0.20, Vector3.RIGHT, P.VERNICE, V.BLINDATO, 36); _giro(c + Vector3(-0.10, 0, 0), RAGGIO * 0.90, 0.06, Vector3.RIGHT, P.VERNICE, V.ACCIAIO, 36); _giro(c + Vector3(-0.13, 0, 0), RAGGIO * 0.62, 0.05, Vector3.RIGHT, P.VERNICE, V.BLINDATO, 32); _giro(c + Vector3(0.12, 0, 0), RAGGIO * 0.82, 0.08, Vector3.RIGHT, P.VERNICE, V.ACCIAIO, 32)
		for i in 12: var a := TAU * i / 12; var d := Vector3(0, sin(a), cos(a)); _giro(c + d * RAGGIO * 0.77 + Vector3(-0.145, 0, 0), 0.045, 0.05, Vector3.RIGHT, P.OTTONE, 0, 10); _giro(c + d * RAGGIO * 0.92 + Vector3(0.12, 0, 0), 0.05, 0.16, d, P.VERNICE, V.ACCIAIO, 8)
		for y in [-0.5, 0.5]: _vernice(Vector3(-0.04, y, -0.02), Vector3(0.24, 0.20, 0.22), V.FERRO))
	remove_child(n); porta.add_child(n)
	volante = Node3D.new(); volante.position = c + Vector3(-0.24, 0, 0); porta.add_child(volante)
	var v := _a_parte(func() -> void:
		_giro(Vector3.ZERO, 0.075, 0.12, Vector3.RIGHT, P.OTTONE, 0, 14)
		for i in 16: var a := TAU * i / 16; var z := TAU * (i + 1) / 16; _trave(Vector3(0, sin(a), cos(a)) * 0.33, Vector3(0, sin(z), cos(z)) * 0.33, 0.045, P.OTTONE)
		for i in 5: var a := TAU * i / 5; _trave(Vector3.ZERO, Vector3(0, sin(a), cos(a)) * 0.42, 0.04, P.OTTONE))
	remove_child(v); volante.add_child(v)


const APRE_IN := 3.4
func spalanca(subito := false) -> void:
	if subito: porta.rotation.y = APERTA; return
	var t := create_tween(); t.tween_property(volante, "rotation:x", -TAU * 1.25, 1.1).set_trans(Tween.TRANS_SINE); t.tween_interval(0.15); t.tween_property(porta, "rotation:y", APERTA, APRE_IN - 1.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func centro_porta() -> Vector3: return TONDA
func apre_in() -> float: return APRE_IN
func vista_inizio() -> Array: return [Vector3(6.5, 0, 9.5), 32.0]
func richiudi() -> void: porta.rotation.y = 0.0; volante.rotation.x = 0.0; for c in sacchi: sacchi[c].visible = true


## Notte: la luna entra dal tetto sfondato, dentro lampade calde e quelle verdi degli sportelli.
func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.015)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.50, 0.56, 0.70); e.ambient_light_energy = 0.58
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.22; e.glow_enabled = true; e.glow_intensity = 0.65; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-54, 34, 0); s.light_color = Color(0.70, 0.80, 1.0); s.light_energy = 0.95; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.shadow_blur = 1.2; add_child(s)
	for d in LUCI: _omni(d[0], d[1], d[2] * 1.3, d[3] * 1.1)

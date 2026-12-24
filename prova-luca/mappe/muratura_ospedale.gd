class_name MuraturaOspedale
extends RefCounted
## L'ospedale disegnato: muri, solai, scale, macerie, cratere, tunnel e taglio del diorama. Solo forme, un materiale solo (ospedale.gdshader).
## Diviso in quadri da 4x4 caselle, perche ogni oggetto prende al massimo 8 luci. Le regole stanno in MappaOspedale.

## Di che cosa e fatta ogni faccia: lo stesso elenco sta in ospedale.gdshader.
enum {PAV, MURO, TAGLIO, MATTONI, CEMENTO, GRADINI, FACCIATA, TERRA, FERRO, LEGNO, CORTILE, RIGHE, BUIO, LUCE, PIASTRELLE, MACERIE}
const CASELLA := 31               # la stanza si legge dalla casella davanti
const M := Quota.MEZZO
const ALTO := Mappa.WALL_H
const S := 0.06                   # mezzo spessore dei muri
const G := 1.2                    # il piano terra
const P := 2.4                    # il primo piano
const LATO := 4
const FITTO := 8                  # punti del cortile per casella
const FILA := 0.0767              # altezza di una fila di mattoni: 12 fanno un muro

## Finestre nei muri esterni: verticale, linea, casella. A ovest e a sud il muro e mangiato, cosi si vede dentro.
const FINESTRE := [[false, 0, 1], [false, 0, 3], [false, 0, 19], [false, 0, 21], [true, 24, 2], [true, 24, 6], [true, 24, 9], [true, 24, 13], [false, 16, 2], [false, 16, 4], [false, 16, 6], [false, 16, 9], [false, 16, 14], [false, 16, 20], [false, 16, 22], [true, 0, 2], [true, 0, 6], [true, 0, 12]]
## Dove i muri di fuori sono venuti giu: centro, raggio, quanto ne resta.
const CROLLI := [[Vector2(0, 0), 1.6, 0.30], [Vector2(24, 0), 1.2, 0.55], [Vector2(24, 16), 1.8, 0.25], [Vector2(12.6, 0), 1.1, 0.45], [Vector2(24, 4.4), 0.9, 0.40], [Vector2(6.6, 0), 0.7, 0.60]]

class Pezzo:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var k := PackedColorArray(); var t := PackedInt32Array()

	## Un quadro: angolo, i due lati interi, da che parte guarda. ao: luce ai quattro angoli.
	func quadro(p: Vector3, x: Vector3, y: Vector3, nn: Vector3, col: Color, ao := Vector4.ONE) -> void:
		var i := v.size(); v.append(p); v.append(p + x); v.append(p + x + y); v.append(p + y)
		for j in 4: n.append(nn); col.a = ao[j]; k.append(col)
		if x.cross(y).dot(nn) > 0.0: t.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
		else: t.append_array([i, i + 1, i + 2, i, i + 2, i + 3])

var m: MappaOspedale
var b: Board
var vetri: Array = []             # [posto (x largo, y alto, z avanti), rotto in partenza, bordo della vetrata o null]
var _pezzi: Array[Pezzo] = []
var _rumore := FastNoiseLite.new()
var _caso := RandomNumberGenerator.new()


func costruisci(mappa: MappaOspedale) -> void:
	m = mappa; b = m.board; _caso.seed = 505; _rumore.seed = 11; _rumore.frequency = 0.1; _rumore.fractal_octaves = 3
	for i in (m.dimensione.x / LATO) * (m.dimensione.y / LATO): _pezzi.append(Pezzo.new())
	_pavimenti(); _muri(); _vetrate(); _porte(); _facciate(); _bordi(); _scale(); _frane(); _cortile(); _tunnel(); _sezione(); _taglio()
	for q in _pezzi:
		if q.v.is_empty(): continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = q.v; a[Mesh.ARRAY_NORMAL] = q.n; a[Mesh.ARRAY_COLOR] = q.k; a[Mesh.ARRAY_INDEX] = q.t
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = m.floor_mat; m.add_child(mi)


static func tinta(parte: int, piede := G, zona := CASELLA) -> Color: return Color8(parte * 8, roundi(piede / M) * 10, zona * 8)


func _in(p: Vector3) -> Pezzo: return _pezzi[clampi(floori(p.z / LATO), 0, m.dimensione.y / LATO - 1) * (m.dimensione.x / LATO) + clampi(floori(p.x / LATO), 0, m.dimensione.x / LATO - 1)]


func cubo(centro: Vector3, g: Vector3, col: Color, gira := Vector3.ZERO, sotto := false) -> void:
	var q := _in(centro); var r := Basis.from_euler(gira) if gira != Vector3.ZERO else Basis()
	for nn: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.BACK, Vector3.FORWARD, Vector3.DOWN]:
		if nn.y < 0.0 and not sotto and gira == Vector3.ZERO: continue
		var x := Vector3.RIGHT if absf(nn.y) > 0.5 else Vector3.UP.cross(nn); var y := nn.cross(x); var lx := x * g; var ly := y * g
		q.quadro(centro + r * (nn * g / 2 - lx / 2 - ly / 2), r * lx, r * ly, r * nn, col)


# --- pavimenti: piu scuri vicino ai muri

func _pavimenti() -> void:
	for y in m.dimensione.y: for x in m.dimensione.x:
		var c := Vector2i(x, y); var z := m._zona(c)
		if z in [MappaOspedale.Z.CORTILE, MappaOspedale.Z.TUNNEL, MappaOspedale.Z.MACERIE] or c in m.gradinate: continue
		var h := m.livello(c) * M
		var lati := Board.DIRS.map(func(d: Vector2i) -> bool: return b.has_wall(c, c + d) and not b._salti.has(b._edge(c, c + d)) or not b.in_bounds(c + d) or absi(m.livello(c + d) - m.livello(c)) > 1 and m.livello(c + d) > m.livello(c))
		var luce := func(fx: float, fy: float) -> float:
			var d := 1.0; if lati[0]: d = minf(d, fx)
			if lati[1]: d = minf(d, 1.0 - fx)
			if lati[2]: d = minf(d, fy)
			if lati[3]: d = minf(d, 1.0 - fy)
			return lerpf(0.42, 1.0, smoothstep(0.0, 0.42, d))
		var q := _in(Vector3(x + 0.5, 0, y + 0.5)); var col := tinta(PAV, h)
		for i in 4: for j in 4:
			var fx := i / 4.0; var fy := j / 4.0; q.quadro(Vector3(x + fx, h, y + fy), Vector3(0.25, 0, 0), Vector3(0, 0, 0.25), Vector3.UP, col, Vector4(luce.call(fx, fy), luce.call(fx + 0.25, fy), luce.call(fx + 0.25, fy + 0.25), luce.call(fx, fy + 0.25)))


# --- muri

## I bordi di fila diventano un muro solo: [verticale, linea, da, a, piede].
func _file(elenco: Array) -> Array:
	var gruppi := {}; var out := []
	for w in elenco:
		var vert: bool = w[0].y == w[1].y; var k := [vert, maxi(w[0].x, w[1].x) if vert else maxi(w[0].y, w[1].y), m.piede(w)]
		if not gruppi.has(k): gruppi[k] = []
		gruppi[k].append(w[0].y if vert else w[0].x)
	for k in gruppi:
		var pos: Array = gruppi[k]; pos.sort(); var da: int = pos[0]
		for i in pos.size(): if i + 1 == pos.size() or pos[i + 1] != pos[i] + 1: out.append([k[0], k[1], da, pos[i] + 1, k[2]]); if i + 1 < pos.size(): da = pos[i + 1]
	return out


func _esterno(vert: bool, linea: int) -> bool: return linea == 0 or linea == (m.dimensione.x if vert else m.dimensione.y)


## Quanto e alto un muro in un punto. Dentro resta quasi intero: le regole dicono che ferma la vista. Fuori non cambia niente, e puo essere crollato.
func _cima(vert: bool, linea: int, s: float) -> float:
	if not _esterno(vert, linea): return ALTO
	var p := Vector2(linea, s) if vert else Vector2(s, linea); var h := ALTO; var r := _rumore.get_noise_2d(s * 11.0 + linea * 7.0, 40.0 if vert else 0.0)
	if vert == (linea == 0): h = clampf(0.44 + 0.95 * r, 0.16, ALTO)
	for c in CROLLI: h = minf(h, lerpf(c[2], ALTO, smoothstep(0.2, 1.0, (p.distance_to(c[0]) + r * 0.6) / c[1])))
	return ALTO if h > ALTO - 0.03 else maxf(roundf((h + _caso.randf_range(-0.03, 0.03)) / FILA) * FILA, FILA)


func _dove(vert: bool, linea: float, s: float, h: float, fuori := 0.0) -> Vector3: return Vector3(linea + fuori, h, s) if vert else Vector3(s, h, linea + fuori)


## Un tratto di muro dritto: due facce e il taglio in cima. teste: chiude anche i fianchi.
func _tratto(vert: bool, linea: float, s0: float, s1: float, h0: float, h1: float, piede: float, sopra := TAGLIO, teste := Vector2.ZERO, spesso := S, parte := MURO) -> void:
	if s1 - s0 < 0.001 or h1 - h0 < 0.001: return
	var q := _in(_dove(vert, linea, (s0 + s1) / 2, 0)); var l := Vector3(0, 0, s1 - s0) if vert else Vector3(s1 - s0, 0, 0); var fuori := Vector3.RIGHT if vert else Vector3.BACK; var su := Vector3(0, h1 - h0, 0)
	for lato in [-1.0, 1.0]: q.quadro(_dove(vert, linea, s0, h0, spesso * lato), l, su, fuori * lato, tinta(parte, piede))
	if sopra >= 0: q.quadro(_dove(vert, linea, s0, h1 + (0.002 if vert else 0.0), -spesso), l, fuori * spesso * 2, Vector3.UP, tinta(sopra, piede))
	for i in 2: if teste[i] > 0.0: var s := s0 if i == 0 else s1; q.quadro(_dove(vert, linea, s, h0, -spesso), fuori * spesso * 2, su, l.normalized() * (-1.0 if i == 0 else 1.0), tinta(MATTONI if teste[i] > 1.5 else parte, piede))


func _muri() -> void:
	for f in _file(m.walls):
		var vert: bool = f[0]; var linea: int = f[1]; var y0: float = f[4]; var esterno := _esterno(vert, linea)
		for s in range(f[2], f[3]):
			var da := float(s) - (S if s == f[2] else 0.0); var a := s + 1.0 + (S if s + 1 == f[3] else 0.0); var teste := Vector2(1 if s == f[2] else 0, 1 if s + 1 == f[3] else 0)
			var finestra := esterno and [vert, linea, s] in FINESTRE
			if not esterno: _tratto(vert, linea, da, a, y0, y0 + ALTO, y0, TAGLIO, teste); continue
			var n := 8; var prima := 0.0
			for i in n:   # colonne di mattoni: in cima restano i denti
				var x0 := lerpf(da, a, i / float(n)); var x1 := lerpf(da, a, (i + 1) / float(n)); var h := _cima(vert, linea, (x0 + x1) / 2); var intero := h > ALTO - 0.001
				if finestra and i in [1, 2, 3, 4, 5, 6]:
					_tratto(vert, linea, x0, x1, y0, y0 + minf(h, 0.30), y0, TAGLIO if h < 0.30 else -1)
					if intero: _tratto(vert, linea, x0, x1, y0 + 0.84, y0 + ALTO, y0)
				else: _tratto(vert, linea, x0, x1, y0, y0 + h, y0, TAGLIO if intero else MATTONI)
				if i > 0 and absf(h - prima) > 0.01:   # il fianco del dente
					var q := _in(_dove(vert, linea, x0, 0)); var fuori := Vector3.RIGHT if vert else Vector3.BACK; q.quadro(_dove(vert, linea, x0, y0 + minf(h, prima), -S), fuori * S * 2, Vector3(0, absf(h - prima), 0), (Vector3.BACK if vert else Vector3.RIGHT) * (1.0 if h < prima else -1.0), tinta(MATTONI, y0))
				prima = h
			if finestra: _finestra(vert, linea, s, y0)


## Il telaio di una finestra e i suoi vetri: meta sono gia rotti. Dove il muro e basso resta quel che resta.
func _finestra(vert: bool, linea: int, s: int, y0: float) -> void:
	var da := s + 0.125; var a := s + 0.875; var h := minf(_cima(vert, linea, da), _cima(vert, linea, a)); var fuori := Vector3.RIGHT if vert else Vector3.BACK; var lungo := Vector3.BACK if vert else Vector3.RIGHT; var ferro := tinta(FERRO, y0)
	cubo(_dove(vert, linea, s + 0.5, y0 + 0.312), lungo * 0.84 + fuori * 0.20 + Vector3(0, 0.028, 0), tinta(CEMENTO, y0))
	if h < 0.42: return
	var alto := minf(h, 0.84) - 0.326; var q := _in(_dove(vert, linea, s + 0.5, 0))
	for x: float in [da, a]: q.quadro(_dove(vert, linea, x, y0 + 0.30, -S), fuori * S * 2, Vector3(0, minf(h, 0.84) - 0.30, 0), lungo * (1.0 if x == da else -1.0), tinta(MURO, y0, 0))
	for x: float in [da + 0.015, s + 0.5, a - 0.015]: cubo(_dove(vert, linea, x, y0 + 0.326 + alto / 2), lungo * 0.03 + fuori * 0.035 + Vector3(0, alto, 0), ferro)
	for y: float in ([0.34, 0.60, 0.825] if h >= 0.84 else [0.34]): cubo(_dove(vert, linea, s + 0.5, y0 + y), lungo * 0.75 + fuori * 0.035 + Vector3(0, 0.026, 0), ferro)
	if h < 0.80: return
	for i in 2: for j in 2: _vetro(_dove(vert, linea, s + 0.315 + 0.37 * i, y0 + 0.47 + 0.242 * j), lungo, fuori, Vector2(0.33, 0.225), _caso.randf() < 0.55)


func _vetro(centro: Vector3, lungo: Vector3, fuori: Vector3, g: Vector2, rotto: bool, bordo: Variant = null) -> void:
	vetri.append([Transform3D(Basis(lungo * g.x, Vector3.UP * g.y, fuori), centro), rotto, bordo])


## Le vetrate: muretto, telaio bianco di ferro, due lastre per casella. Si vede e si spara attraverso, non si passa.
func _vetrate() -> void:
	for f in _file(m.fessure):
		var vert: bool = f[0]; var linea: int = f[1]; var y0: float = f[4]; var fuori := Vector3.RIGHT if vert else Vector3.BACK; var lungo := Vector3.BACK if vert else Vector3.RIGHT; var ferro := tinta(FERRO, y0)
		for s in range(f[2], f[3]):
			var prima: bool = s == f[2]; var ultima: bool = s + 1 == f[3]
			_tratto(vert, linea, s - (S if prima else 0.0), s + 1.0 + (S if ultima else 0.0), y0, y0 + 0.32, y0, -1, Vector2(1 if prima else 0, 1 if ultima else 0))
			cubo(_dove(vert, linea, s + 0.5, y0 + 0.33), lungo * 1.0 + fuori * 0.17 + Vector3(0, 0.024, 0), tinta(CEMENTO, y0)); cubo(_dove(vert, linea, s + 0.5, y0 + 0.89), lungo * 1.0 + fuori * 0.07 + Vector3(0, 0.06, 0), ferro)
			for x: float in [0.0, 0.5, 1.0]: if x < 0.9 or ultima: cubo(_dove(vert, linea, s + x, y0 + 0.60), lungo * (0.05 if x != 0.5 else 0.028) + fuori * (0.06 if x != 0.5 else 0.04) + Vector3(0, 0.53, 0), ferro)
			var a := Vector2i(linea - 1, s) if vert else Vector2i(s, linea - 1); var bordo := b._edge(a, a + (Vector2i.RIGHT if vert else Vector2i.DOWN))
			for i in 2: _vetro(_dove(vert, linea, s + 0.262 + 0.476 * i, y0 + 0.60), lungo, fuori, Vector2(0.438, 0.512), _caso.randf() < 0.34, bordo)


## Le porte: due stipiti e la soglia. I battenti li mette DettagliOspedale.
func _porte() -> void:
	for d in m.doors:
		var vert: bool = d[0].y == d[1].y; var linea := maxi(d[0].x, d[1].x) if vert else maxi(d[0].y, d[1].y); var s: int = d[0].y if vert else d[0].x; var y0 := maxf(Mappa.at(d[0]).y, Mappa.at(d[1]).y); var fuori := Vector3.RIGHT if vert else Vector3.BACK; var lungo := Vector3.BACK if vert else Vector3.RIGHT
		for x: float in [0.04, 0.96]: cubo(_dove(vert, linea, s + x, y0 + 0.485), lungo * 0.075 + fuori * 0.17 + Vector3(0, 0.97, 0), tinta(FERRO, y0))
		cubo(_dove(vert, linea, s + 0.5, y0 + 0.004), lungo * 0.92 + fuori * 0.13 + Vector3(0, 0.014, 0), tinta(CEMENTO, y0))


# --- quello che c'e sotto il primo piano

## Ogni bordo dal primo piano in giu: [casella alta, verso].
func _salti() -> Array:
	var out := []
	for y in m.dimensione.y: for x in m.dimensione.x:
		var c := Vector2i(x, y); if m.livello(c) != MappaOspedale.SU: continue
		for d in Board.DIRS: if not b.in_bounds(c + d) or m.livello(c + d) < MappaOspedale.SU: out.append([c, d])
	return out


func _facciate() -> void:
	for e in _salti():
		var c: Vector2i = e[0]; var d: Vector2i = e[1]; var n := Vector3(d.x, 0, d.y); var l := Vector3.UP.cross(n); var fuori := not b.in_bounds(c + d); var z := m._zona(c + d) if not fuori else -1
		if fuori and d == Vector2i.DOWN: continue   # il taglio: si vedono le stanze di sotto
		var cortile := z == MappaOspedale.Z.CORTILE or z == MappaOspedale.Z.MACERIE and _al_cortile(c + d); var arretra := 0.10 if cortile else (-S if fuori else 0.0); var o := Vector3(c.x + 0.5, G, c.y + 0.5) + n * (0.5 - arretra) - l * 0.5; var q := _in(o + l * 0.5 - n * 0.3); var parte := FACCIATA if fuori or cortile else MURO
		if cortile: cubo(o + l * 0.5 + n * 0.06 + Vector3(0, 0.02, 0), l.abs() + n.abs() * 0.17 + Vector3(0, 0.13, 0), tinta(CEMENTO))   # lo zoccolo ai piedi
		if z == MappaOspedale.Z.CORTILE or fuori:   # una finestra con le sbarre per casella
			var x0 := 0.20; var x1 := 0.80; var y0 := 0.40; var y1 := 0.86; var col := tinta(parte); var su := Vector3.UP; var accesa := (c.x * 7 + c.y) % 3 == 0
			q.quadro(o, l, su * y0, n, col); q.quadro(o + su * y1, l, su * (P - G - y1), n, col); q.quadro(o + su * y0, l * x0, su * (y1 - y0), n, col); q.quadro(o + su * y0 + l * x1, l * (1 - x1), su * (y1 - y0), n, col)
			var dentro := -n * 0.16; var a := o + l * x0 + su * y0; var lar := l * (x1 - x0); var alt := su * (y1 - y0)
			q.quadro(a + dentro, lar, alt, n, tinta(LUCE if accesa else BUIO)); q.quadro(a, lar, dentro, su, tinta(CEMENTO)); q.quadro(a, dentro, alt, l, tinta(CEMENTO)); q.quadro(a + lar, dentro, alt, -l, tinta(CEMENTO)); q.quadro(a + alt, lar, dentro, -su, tinta(CEMENTO))
			for i in 4: cubo(a + lar * (0.14 + 0.24 * i) + dentro * 0.35 + alt / 2, Vector3(0.022, y1 - y0, 0.022), tinta(FERRO))
			cubo(a + lar / 2 - su * 0.012 + n * 0.03, l.abs() * (x1 - x0 + 0.12) + n.abs() * 0.10 + Vector3(0, 0.035, 0), tinta(CEMENTO))
		else: q.quadro(o, l, Vector3.UP * (P - G), n, tinta(parte), Vector4(1, 1, 1, 1))


## Il ciglio del primo piano: soletta spezzata e un cordolo basso. Dove si sale non c'e.
func _bordi() -> void:
	for e in _salti():
		var c: Vector2i = e[0]; var d: Vector2i = e[1]; var n := Vector3(d.x, 0, d.y); var l := Vector3.UP.cross(n).abs(); var q := c + d
		if not b.in_bounds(q): cubo(Vector3(c.x + 0.5, P - 0.075, c.y + 0.5) + n * 0.52, l + n.abs() * 0.10 + Vector3(0, 0.15, 0), tinta(CEMENTO), Vector3.ZERO, true); continue
		if m.livello(q) == 3: continue
		var largo := 0.14 if m._zona(q) == MappaOspedale.Z.CORTILE else 0.06
		for i in 4:
			var esce := largo * _caso.randf_range(0.55, 1.15); cubo(Vector3(c.x + 0.5, P - 0.075, c.y + 0.5) + n * (0.44 + esce / 2) + l * (-0.375 + i * 0.25), l * 0.25 + n.abs() * (0.12 + esce) + Vector3(0, 0.146, 0), tinta(CEMENTO), Vector3.ZERO, true)
		if b._salti.has(b._edge(c, q)):   # niente muro: resta un moncone di parapetto
			for i in 4: var h := _caso.randf_range(0.02, 0.13); cubo(Vector3(c.x + 0.5, P + h / 2, c.y + 0.5) + n * 0.45 + l * (-0.375 + i * 0.25), l * 0.25 + n.abs() * 0.10 + Vector3(0, h, 0), tinta(MATTONI if h > 0.05 else CEMENTO, P))


# --- salite

const SCALINI := [[-0.27, 0.2], [-0.12, 0.4], [0.03, 0.6], [0.18, 1.0], [0.72, 1.33], [0.82, 1.66], [0.92, 2.0]]   # dove comincia ogni gradino, e quanto e alto in mezzi piani: in mezzo c'e il pianerottolo

func _scale() -> void:
	for c: Vector2i in m.gradinate:
		var d := m.sale(c); var su := Vector3(d.x, 0, d.y); var lato := su.cross(Vector3.UP).abs(); var o := Vector3(c.x + 0.5, G, c.y + 0.5) - su * 0.5
		for i in SCALINI.size():
			var a: float = SCALINI[i][0]; var f: float = SCALINI[i + 1][0] if i + 1 < SCALINI.size() else 1.0; var h: float = SCALINI[i][1] * M
			cubo(o + su * (a + f) / 2 + Vector3(0, h / 2, 0), su.abs() * (f - a) + lato + Vector3(0, h, 0), tinta(GRADINI, G + h if i == 3 else G))


## Le macerie dove si sale: una frana che al centro della casella ha l'altezza delle regole. Intorno blocchi, mattoni e una lastra di solaio di traverso.
func _frane() -> void:
	for g: Array in m.frane:
		var caselle: Array = g[0]; var d: Vector2i = g[1]; var v2 := Vector2(d); var w2 := Vector2(-v2.y, v2.x); var lungo := 0.0; var centro := Vector2.ZERO
		for c: Vector2i in caselle: centro += (Vector2(c) + Vector2(0.5, 0.5)) / caselle.size()
		lungo = caselle.size() / 2.0
		var nu := 18; var nw := int(caselle.size() * 10) + 6; var altezza := func(u: float, w: float) -> float:   # u: da -0.75 (sotto) a 0.52 (sopra); w: di lato
			var t := clampf(u + 0.5, 0.0, 1.0); var p := centro + v2 * u + w2 * w; var r := _rumore.get_noise_2d(p.x * 24.0, p.y * 24.0); var r2 := _rumore.get_noise_2d(p.x * 60.0 + 9.0, p.y * 60.0)
			var h := (P - G) * (t - 0.075 * sin(t * 2.0 * TAU)) + r * 0.10 * smoothstep(0.02, 0.25, absf(u)) + r2 * 0.035; var fianco := smoothstep(lungo + 0.34, lungo - 0.06, absf(w) + r * 0.22); var fondo := smoothstep(-0.74, -0.42, u + r * 0.2)
			return maxf(h, 0.0) * fianco + 0.07 * fondo * fianco * (1.0 - t) - 0.02 * (1.0 - fondo * fianco)
		var q := _in(Vector3(centro.x, 0, centro.y)); var inizio := q.v.size(); var col := tinta(MACERIE); var e := 0.02
		for i in nu + 1: for j in nw + 1:
			var u := lerpf(-0.75, 0.52, i / float(nu)); var w := lerpf(-lungo - 0.36, lungo + 0.36, j / float(nw)); var p := centro + v2 * u + w2 * w; var h: float = altezza.call(u, w)
			q.v.append(Vector3(p.x, G + h, p.y)); var su: float = altezza.call(u + e, w) - altezza.call(u - e, w); var di: float = altezza.call(u, w + e) - altezza.call(u, w - e); var nn := Vector3(0, 2 * e, 0) - Vector3(v2.x, 0, v2.y) * su - Vector3(w2.x, 0, w2.y) * di; q.n.append(nn.normalized()); col.a = clampf(0.62 + h, 0.55, 1.0); q.k.append(col)
		var giro := v2.cross(w2) > 0.0
		for i in nu: for j in nw:
			var a := inizio + i * (nw + 1) + j; var f := a + nw + 1
			if giro: q.t.append_array([a, f, f + 1, a, f + 1, a + 1])
			else: q.t.append_array([a, f + 1, f, a, a + 1, f + 1])
		for i in 34 + caselle.size() * 12:   # blocchi: grossi ai lati, piccoli dove si passa
			var w := _caso.randf_range(-lungo - 0.40, lungo + 0.40); var u := _caso.randf_range(-0.86, 0.50); var bordo := absf(w) > lungo - 0.12 or absf(u) > 0.42; var s := _caso.randf_range(0.10, 0.24) if bordo and i % 3 else _caso.randf_range(0.04, 0.09)
			var p := centro + v2 * u + w2 * w; if not _libero(p, caselle): continue
			cubo(Vector3(p.x, G + maxf(altezza.call(u, w), 0.0) + s * 0.18, p.y), Vector3(s * _caso.randf_range(1.0, 1.7), s * _caso.randf_range(0.45, 0.8), s), tinta(MATTONI if _caso.randf() < 0.42 else CEMENTO), Vector3(_caso.randf_range(-0.5, 0.5), _caso.randf() * TAU, _caso.randf_range(-0.5, 0.5)))


# --- cortile, cratere e tunnel

## Quanto un punto sta dentro il cratere: positivo dentro, negativo fuori. Da dentro il tunnel non e un bordo, ci si entra in piano; da fuori non conta, ha il suo cordolo.
func _nel_cratere(p: Vector2) -> float:
	var c := Vector2i(floori(p.x), floori(p.y)); var dentro := m.livello(c) == MappaOspedale.TUNNEL; var d := 1.0
	for i in range(-1, 2): for j in range(-1, 2):
		var q := c + Vector2i(i, j); if (m.livello(q) == MappaOspedale.TUNNEL and b.in_bounds(q) and (dentro or m._zona(q) == MappaOspedale.Z.CORTILE)) != dentro: d = minf(d, (p - p.clamp(Vector2(q), Vector2(q) + Vector2.ONE)).length())
	return d if dentro else -d


## Dove si mette un soldato il terreno e piano: il cerchio sotto i piedi si deve vedere. La terra smossa resta sul bordo e negli angoli.
func altezza(p: Vector2) -> float:
	var h := _smosso(p); var c := Vector2i(floori(p.x), floori(p.y)); if not b.is_walkable(c): return h
	var piedi := G - (M if m.livello(c) == MappaOspedale.TUNNEL else 0.0); return lerpf(h, clampf(h, piedi - 0.03, piedi + 0.012), smoothstep(0.58, 0.47, p.distance_to(Vector2(c) + Vector2(0.5, 0.5))))


func _smosso(p: Vector2) -> float:
	var r := _rumore.get_noise_2d(p.x * 17.0, p.y * 17.0); var r2 := _rumore.get_noise_2d(p.x * 45.0 + 50.0, p.y * 45.0); var d := _nel_cratere(p)
	if d > -0.5: d += r * 0.24 * smoothstep(0.5, 0.2, absf(d))
	if d > 0.0: return G - M * smoothstep(0.0, 0.34, d) + r2 * 0.05 * smoothstep(0.5, 0.2, d) - 0.01
	return G - 0.004 + (0.085 + 0.09 * r2) * smoothstep(-0.38, -0.02, d) * smoothstep(0.03, -0.05, d)


func _cortile() -> void:
	for y in m.dimensione.y: for x in m.dimensione.x:
		var c := Vector2i(x, y); if m._zona(c) != MappaOspedale.Z.CORTILE and not (m._zona(c) == MappaOspedale.Z.MACERIE and _al_cortile(c)): continue
		var q := _in(Vector3(x + 0.5, 0, y + 0.5)); var inizio := q.v.size(); var col := tinta(CORTILE); var piatto := absf(_nel_cratere(Vector2(x + 0.5, y + 0.5))) > 1.2 and m.livello(c) != 1; var k := 1 if piatto else FITTO; var e := 0.03
		for j in k + 1: for i in k + 1:
			var p := Vector2(x + float(i) / k, y + float(j) / k); var h := altezza(p); q.v.append(Vector3(p.x, h, p.y)); q.n.append(Vector3(altezza(p - Vector2(e, 0)) - altezza(p + Vector2(e, 0)), 2 * e, altezza(p - Vector2(0, e)) - altezza(p + Vector2(0, e))).normalized()); col.a = 1.0 - 0.35 * smoothstep(G - 0.05, G - M, h); q.k.append(col)
		for j in k: for i in k: var a := inizio + j * (k + 1) + i; var f := a + k + 1; q.t.append_array([a, a + 1, f + 1, a, f + 1, f])
		if m.livello(c) == MappaOspedale.TUNNEL: for d in [Vector2i.LEFT, Vector2i.RIGHT]: if m._zona(c + d) == MappaOspedale.Z.TUNNEL: _fianco(q, Vector2(x + maxi(d.x, 0), y), d, col)


## Allo sbocco del tunnel la terra franata ha un fianco: senza, sotto si vedrebbe il vuoto.
func _fianco(q: Pezzo, da: Vector2, d: Vector2i, col: Color) -> void:
	var inizio: int = q.v.size(); col.a = 0.65
	for i in FITTO + 1:
		var p := da + Vector2(0, i / float(FITTO)); for h: float in [altezza(p), G - M - 0.03]: q.v.append(Vector3(p.x, h, p.y)); q.n.append(Vector3(d.x, 0, 0)); q.k.append(col)
	for i in FITTO:
		var a := inizio + i * 2; q.t.append_array([a, a + 1, a + 3, a, a + 3, a + 2] if d.x > 0 else [a, a + 3, a + 1, a, a + 2, a + 3])


func _al_cortile(c: Vector2i) -> bool: return c.x > 7 and c.x < 16


## Un sasso ci puo stare: sulla frana, o ai suoi piedi senza muri in mezzo.
func _libero(p: Vector2, frana: Array) -> bool:
	var c := Vector2i(floori(p.x), floori(p.y)); if c in frana: return true
	for q: Vector2i in frana: if absi(q.x - c.x) + absi(q.y - c.y) == 1 and b.in_bounds(c) and m.livello(c) == MappaOspedale.TERRA and not b.has_wall(q, c): return true
	return false


## Il tunnel tecnico scoperchiato: pavimento, fianchi di cemento, tre gradini all'ingresso e il cordolo a strisce.
func _tunnel() -> void:
	for lato in 2:
		var g := func(p: Vector3) -> Vector3: return p if lato == 0 else Vector3(m.dimensione.x - p.x, p.y, m.dimensione.y - p.z)
		var f := func(v: Vector3) -> Vector3: return v if lato == 0 else Vector3(-v.x, v.y, -v.z)
		for x in range(7, 11):
			var q := _in(g.call(Vector3(x + 0.5, 0, 9.5))); q.quadro(g.call(Vector3(x, M, 9)), f.call(Vector3.RIGHT), f.call(Vector3.BACK), Vector3.UP, tinta(PAV, M))
			for z: float in [9.0, 10.0]:
				var n: Vector3 = f.call(Vector3.BACK if z < 9.5 else Vector3.FORWARD); q.quadro(g.call(Vector3(x, M, z)), f.call(Vector3.RIGHT), Vector3(0, G - M, 0), n, tinta(CEMENTO, M), Vector4(0.45, 0.45, 1, 1))
				for i in 2: cubo(g.call(Vector3(x + 0.25 + i * 0.5, G + 0.03, z + (-0.06 if z < 9.5 else 0.06))), Vector3(0.5, _caso.randf_range(0.055, 0.075), 0.12), tinta(RIGHE))
				for i in 3:   # quel che resta della soletta sopra il tunnel, coi ferri
					var esce := _caso.randf_range(0.03, 0.15); if _caso.randf() < 0.75: cubo(g.call(Vector3(x + 0.18 + i * 0.33, G - 0.05, z + (esce / 2 if z < 9.5 else -esce / 2))), Vector3(_caso.randf_range(0.18, 0.33), 0.09, esce), tinta(CEMENTO), Vector3.ZERO, true)
		for i in 3: cubo(g.call(Vector3(6.97 + i * 0.13 + 0.065, M + (0.45 - i * 0.15) / 2, 9.5)), Vector3(0.13, 0.45 - i * 0.15, 1.0), tinta(GRADINI, G))
		_in(g.call(Vector3(7.02, 0, 9.5))).quadro(g.call(Vector3(6.97, M, 9)), f.call(Vector3.BACK), Vector3(0, G - M, 0), f.call(Vector3.RIGHT), tinta(CEMENTO, M))


# --- il taglio del diorama

## Le stanze sotto le sale operatorie, viste in sezione dal lato sud: caldaia, obitorio, deposito.
const SOTTO := [[8.12, 10.60, 9], [10.72, 13.24, 3], [13.36, 15.88, 1]]

func _sezione() -> void:
	var z := float(m.dimensione.y) + S; var fondo := z - 1.02
	for x: float in [8.0, 10.6, 13.24, 15.88]:
		cubo(Vector3(x + 0.06, (G + P - 0.15) / 2, (z + fondo) / 2), Vector3(0.12, P - 0.15 - G, z - fondo), tinta(TAGLIO, G))
	for s in SOTTO:
		var x0: float = s[0]; var x1: float = s[1]; var zona: int = s[2]; var q := _in(Vector3((x0 + x1) / 2, 0, 15.9)); var l := Vector3(x1 - x0, 0, 0); var p := Vector3(0, 0, z - fondo); var su := Vector3(0, P - G - 0.15, 0)
		q.quadro(Vector3(x0, G + 0.002, fondo), l, p, Vector3.UP, tinta(PAV, G, zona + 16), Vector4(0.35, 0.35, 0.8, 0.8)); q.quadro(Vector3(x0, G, fondo), l, su, Vector3.BACK, tinta(MURO, G, zona + 16), Vector4(0.45, 0.45, 0.6, 0.6)); q.quadro(Vector3(x0, G + su.y, fondo), l, p, Vector3.DOWN, tinta(CEMENTO, G), Vector4(0.4, 0.4, 0.8, 0.8))
		q.quadro(Vector3(x0, G, fondo), p, su, Vector3.RIGHT, tinta(MURO, G, zona + 16), Vector4(0.45, 0.9, 0.9, 0.5)); q.quadro(Vector3(x1, G, fondo), p, su, Vector3.LEFT, tinta(MURO, G, zona + 16), Vector4(0.45, 0.9, 0.9, 0.5))


## Il terreno tagliato: fondamenta, terra, tubi.
func _taglio() -> void:
	var w := float(m.dimensione.x); var h := float(m.dimensione.y)
	for i in 4:
		var n: Vector3 = [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT][i]; var lungo := w if i < 2 else h
		for s in range(0, int(lungo), LATO):
			var p: Vector3 = [Vector3(s, 0, -S), Vector3(s, 0, h + S), Vector3(-S, 0, s), Vector3(w + S, 0, s)][i]; var l := Vector3(LATO, 0, 0) if i < 2 else Vector3(0, 0, LATO)
			if s == 0: p -= l.normalized() * S; l += l.normalized() * S
			if s + LATO >= int(lungo): l += l.normalized() * S
			_in(p + l * 0.4 - n * 0.3).quadro(p - Vector3(0, 0.03, 0), l, Vector3(0, G + 0.03, 0), n, tinta(TERRA, 0.0))

class_name MappaCitta
extends Mappa
## Seconda mappa: piccola citta semidistrutta GRANDE, 48x36, dal layout delle foto di Nicholas
## (22/12/2026): magazzino grande a sinistra col piazzale, strada curva, diagonali che si
## incrociano, palazzine basse in file diagonali coi tetti marroni, parco centrale, incrocio
## in basso al centro. Niente nomi reali: solo il disegno del quartiere.
## Bilanciamento: simmetria rotazionale di 180 gradi (edifici, oggetti, casse, partenze),
## cosi nessuna squadra ha vantaggi di geometria.

## Edifici di meta mappa: [x, y, larghezza, altezza, tipo, porte]
## tipo: 0 palazzina, 1 magazzino, 2 supermercato. Porte: [lato, scarto] 0 ovest 1 est 2 nord 3 sud.
const EDIFICI := [
	[2, 7, 9, 14, 1, [[1, 6], [1, 7], [3, 3], [2, 6]]],
	[14, 2, 5, 4, 0, [[3, 2], [1, 1]]],
	[21, 4, 5, 4, 0, [[3, 2], [0, 1]]],
	[14, 9, 6, 4, 0, [[1, 2], [3, 4]]],
	[22, 11, 4, 4, 0, [[0, 2], [3, 1]]],
	[34, 2, 7, 5, 2, [[3, 3], [0, 2]]],
	[14, 16, 4, 4, 0, [[1, 1], [2, 2]]],
]
const PARCO := Vector3(23.5, 17.5, 0)   # centro; raggi in _nel_parco


func _init() -> void:
	dimensione = Vector2i(48, 36)
	nome = "Citta distrutta"
	raggio_vista = 18
	partenze = [
		[Vector2i(2, 26), Vector2i(4, 24), Vector2i(5, 27), Vector2i(3, 23), Vector2i(6, 25), Vector2i(4, 28)],
		[Vector2i(45, 9), Vector2i(43, 11), Vector2i(42, 8), Vector2i(44, 12), Vector2i(41, 10), Vector2i(43, 7)],
	]
	casse_carte = [
		Vector2i(12, 17), Vector2i(35, 18), Vector2i(23, 13), Vector2i(24, 22),
		Vector2i(18, 7), Vector2i(29, 28), Vector2i(8, 14), Vector2i(39, 21),
		Vector2i(33, 9), Vector2i(14, 26),
	]
	pattuglia = [
		[Vector2i(12, 17), Vector2i(23, 17), Vector2i(30, 12), Vector2i(40, 9)],
		[Vector2i(35, 18), Vector2i(24, 18), Vector2i(17, 23), Vector2i(7, 26)],
	]


func _specchio(c: Vector2i) -> Vector2i:
	return Vector2i(dimensione.x - 1 - c.x, dimensione.y - 1 - c.y)


func _edifici_tutti() -> Array:
	var out := []
	for e in EDIFICI:
		out.append(e)
		var porte := []
		for p in e[5]:
			var lato: int = [1, 0, 3, 2][p[0]]
			var scarto: int = (e[3] - 1 - p[1]) if p[0] < 2 else (e[2] - 1 - p[1])
			porte.append([lato, scarto])
		out.append([dimensione.x - e[0] - e[2], dimensione.y - e[1] - e[3], e[2], e[3], e[4], porte])
	return out


func _layout() -> void:
	var edifici := _edifici_tutti()
	for idx in edifici.size():
		var e: Array = edifici[idx]; var specchiato := idx % 2 == 1
		var x: int = e[0]; var y: int = e[1]; var w: int = e[2]; var h: int = e[3]
		var porte := {}
		for p in e[5]: porte["%d,%d" % [p[0], p[1]]] = true
		for j in h:
			_wall(Vector2i(x - 1, y + j), Vector2i(x, y + j), porte.has("0,%d" % j))
			_wall(Vector2i(x + w - 1, y + j), Vector2i(x + w, y + j), porte.has("1,%d" % j))
		for i in w:
			_wall(Vector2i(x + i, y - 1), Vector2i(x + i, y), porte.has("2,%d" % i))
			_wall(Vector2i(x + i, y + h - 1), Vector2i(x + i, y + h), porte.has("3,%d" % i))
		# divisori interni: angoli ciechi, mai a chiudere una porta
		if e[4] == 1:
			var dx := w - 6 if specchiato else 4
			for j in range(2, h - 2):
				if j != (h - 1 - h / 2 if specchiato else h / 2): _wall(Vector2i(x + dx, y + j), Vector2i(x + dx + 1, y + j))
		elif w >= 5:
			var dx := w - 2 - w / 2 if specchiato else w / 2
			for j in (range(1, h) if specchiato else range(h - 1)):
				if j != (h - 2 if specchiato else 1): _wall(Vector2i(x + dx, y + j), Vector2i(x + dx + 1, y + j))
	# muretti e recinzioni del parco e dei cortili, con varchi
	for x in range(19, 29):
		if x not in [23, 24]: _wall(Vector2i(x, 12), Vector2i(x, 13)); _wall(Vector2i(x, 22), Vector2i(x, 23))
	for y in range(13, 23):
		if y not in [17, 18]: _wall(Vector2i(18, y), Vector2i(19, y)); _wall(Vector2i(28, y), Vector2i(29, y))


func _props() -> Array:
	# meta mappa: [modello, celle, rotazione]; l'altra meta e lo specchio ruotato
	var meta := [
		# piazzale del magazzino e strada curva
		["p_containerA_m", _rect(8, 22, 2, 3), 0], ["p_containerB_m", _rect(1, 2, 2, 3), 90],
		["p_furgone_m", [Vector2i(12, 4), Vector2i(12, 5), Vector2i(12, 6)], 0],
		["p_jersey_m", [Vector2i(11, 11)], 90], ["p_jersey_m", [Vector2i(13, 14)], 90],
		["p_sacchi_m", [Vector2i(11, 17)], 90], ["p_generatore_m", [Vector2i(1, 22)], 30],
		["p_faro_m", [Vector2i(11, 21)], 120], ["p_barile_m", [Vector2i(10, 25)], 20],
		["p_pallet_m", [Vector2i(7, 22)], 8], ["p_cassa_m", [Vector2i(12, 17)], 6],
		# dentro il magazzino: scaffali, muletto, casse
		["p_scaffale_m", [Vector2i(3, 9), Vector2i(4, 9)], 0], ["p_scaffale_m", [Vector2i(3, 12), Vector2i(4, 12)], 0],
		["p_scaffale_m", [Vector2i(8, 10), Vector2i(9, 10)], 180], ["p_scaffale_m", [Vector2i(8, 16), Vector2i(9, 16)], 180],
		["p_muletto_m", [Vector2i(6, 14)], 140], ["p_cassa_m", [Vector2i(8, 14)], 4],
		["p_barile_m", [Vector2i(3, 19)], 60], ["p_pallet_m", [Vector2i(9, 19)], -6],
		# palazzine e supermercato: scrivanie, server, casse
		["p_scrivania_m", [Vector2i(15, 3)], 180], ["p_scrivania_m", [Vector2i(24, 5)], -90],
		["p_scrivania_m", [Vector2i(18, 10)], 0], ["p_server_m", [Vector2i(23, 12)], -90],
		["p_scaffale_m", [Vector2i(35, 3), Vector2i(36, 3)], 0], ["p_scaffale_m", [Vector2i(38, 5), Vector2i(39, 5)], 180],
		["p_cassa_m", [Vector2i(33, 9)], 10], ["p_cassa_m", [Vector2i(18, 7)], -8],
		# diagonale, parco, incrocio basso
		["p_militare_m", [Vector2i(28, 11)], -35], ["p_jersey_m", [Vector2i(26, 15)], -35],
		["p_sacchi_m", [Vector2i(21, 16)], 45], ["p_sacchi_m", [Vector2i(26, 19)], -45],
		["p_cassa_m", [Vector2i(23, 13)], 12], ["p_faro_m", [Vector2i(19, 13)], 60],
		["p_jersey_m", [Vector2i(20, 26)], 0], ["p_barile_m", [Vector2i(29, 25)], 40],
		["p_cassa_m", [Vector2i(14, 26)], -10], ["p_pallet_m", [Vector2i(16, 24)], 14],
	]
	var l := []
	for p in meta:
		l.append(p)
		var celle := []
		for c: Vector2i in p[1]: celle.append(_specchio(c))
		l.append([p[0], celle, p[2] + 180])
	# macchine distrutte: coperture sulle strade (modello in _decorazioni)
	for c in _auto_celle(): board.add_crate(c)
	var out := []
	for p in l:
		var centro := Vector3.ZERO
		for q: Vector2i in p[1]: board.add_crate(q, p[0]); centro += at(q)
		out.append([p[0], centro / p[1].size(), p[2]])
	return out


## Celle occupate dalle macchine distrutte, a coppie specchiate.
func _auto_celle() -> Array:
	var meta := [
		[Vector2i(31, 7), Vector2i(30, 8)], [Vector2i(24, 26), Vector2i(25, 26)],
		[Vector2i(12, 20), Vector2i(12, 21)], [Vector2i(8, 26), Vector2i(9, 26)],
		[Vector2i(17, 21), Vector2i(16, 22)],
	]
	var out := []
	for a in meta:
		out.append_array(a)
		for c: Vector2i in a: out.append(_specchio(c))
	return out


func _nel_parco(c: Vector2i) -> bool:
	var d := (Vector2(c) + Vector2(0.5, 0.5) - Vector2(PARCO.x, PARCO.y)) / Vector2(5.5, 4.5)
	return d.length() <= 1.0


func _su_strada(c: Vector2i) -> bool:
	if absf(c.x - (36.0 - 0.657 * c.y)) <= 1.6: return true            # diagonale principale
	if c.x in [12, 13] or c.x in [34, 35]: return true                  # strade curve laterali
	if c.y in [26, 27] and c.x >= 13: return true                       # strada bassa, incrocio al centro
	if c.y in [8, 9] and c.x <= 34: return true
	return false


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	var interni := {}
	for e in _edifici_tutti():
		for i in e[2]: for j in e[3]: interni[Vector2i(e[0] + i, e[1] + j)] = 1 if e[4] == 1 else 3
	for y in dimensione.y:
		for x in dimensione.x:
			var c := Vector2i(x, y); var z := 0
			if interni.has(c): z = interni[c]
			elif _nel_parco(c): z = 5                                   # erba del parco
			elif _su_strada(c): z = 0                                   # asfalto
			elif Board.DIRS.any(func(d): return _su_strada(c + d) or interni.has(c + d)): z = 6   # marciapiede
			else: z = 0                                                 # cortili e piazzali
			img.set_pixel(x, y, Color8(z, marks.get(c, 0), 0, 255))
	return img


func build_view() -> void:
	super()
	_decorazioni()


func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.46, 0.57, 0.82); e.ambient_light_energy = 0.72
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.05, 0.08, 0.16); sm.sky_horizon_color = Color(0.22, 0.26, 0.36); sm.ground_bottom_color = Color(0.02, 0.02, 0.03); sm.ground_horizon_color = Color(0.1, 0.1, 0.14); sky.sky_material = sm; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.35; e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.62, 0.74, 1.0); s.light_energy = 1.10; s.shadow_enabled = true; s.directional_shadow_max_distance = 90; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.shadow_blur = 1.2; add_child(s)
	var warm := Color(1.0, 0.66, 0.32)
	for p in [Vector3(6, 3, 14), Vector3(42, 3, 22), Vector3(24, 3, 17), Vector3(12, 3, 26), Vector3(36, 3, 9),
			Vector3(37, 3, 4), Vector3(11, 3, 32), Vector3(18, 3, 6), Vector3(30, 3, 30), Vector3(24, 3, 26), Vector3(24, 3, 9)]:
		_omni(p, warm, 2.1, 9.5)
	_spot(Vector3(11.4, 1.6, 21.4), Vector3(8, 0, 24), Color(1, 0.92, 0.75), 9, 9, 38)
	_spot(Vector3(36.6, 1.6, 14.6), Vector3(40, 0, 12), Color(1, 0.92, 0.75), 9, 9, 38)


# --- decorazioni allo standard visivo Magazzino (regola 13): vedi
# decorazioni_citta.gd, istanziate MultiMesh. Solo grafica.

func _decorazioni() -> void:
	var d := DecorazioniCitta.new(); add_child(d); d.prepara(self)

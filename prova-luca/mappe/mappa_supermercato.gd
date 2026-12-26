class_name MappaSupermercato
extends Mappa
## Supermercato 24x18 (Luca, 23/12/2026): grande e centrato come il Magazzino, con le corsie al posto dei muri.
## L'edificio prende tutta l'altezza della mappa: non c'e strada per girarci intorno, le squadre si incontrano dentro.
## Le corsie sono muri sottili sui bordi: coprono, tolgono la vista e non occupano caselle. Dalla v0.75, dove contano i crolli, si buttano giu a pezzi di due caselle (scelta di Luca, 25/12/2026).
## Bilanciamento: girata di 180 gradi la pianta e uguale (_specchio). Cambiano solo gli oggetti: casse e carrelli a ovest, banchi e scarico a est.

## Corsie di meta mappa: [prima casella, verso, quante]. La corsia sta sul bordo sotto (orizzontale) o a destra (verticale).
const CORSIE := [
	[Vector2i(7, 5), Vector2i.RIGHT, 4], [Vector2i(7, 8), Vector2i.RIGHT, 4], [Vector2i(7, 11), Vector2i.RIGHT, 4],
	[Vector2i(7, 14), Vector2i.RIGHT, 4], [Vector2i(11, 7), Vector2i.DOWN, 2]]


## Bordi con la finestra, meta mappa: le vetrine e due vetri degli uffici. L'altra meta e lo specchio. Per le regole restano muri (TavolaCarte); a disegnarli e FinestreVista.
const VETRI := [[Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(3, 5), Vector2i(4, 5)], [Vector2i(3, 6), Vector2i(4, 6)], [Vector2i(3, 11), Vector2i(4, 11)],
	[Vector2i(3, 12), Vector2i(4, 12)], [Vector2i(3, 16), Vector2i(4, 16)], [Vector2i(8, 2), Vector2i(8, 3)]]
var finestre := []       # tutti i bordi: [casella, casella]
var vetrate: FinestreVista


func _init() -> void:
	nome = "Supermercato"
	partenze = [[Vector2i(1, 9), Vector2i(3, 7), Vector2i(3, 10), Vector2i(3, 8), Vector2i(1, 7), Vector2i(1, 11)], []]
	for c: Vector2i in partenze[0]: partenze[1].append(_specchio(c))
	for c in [Vector2i(9, 1), Vector2i(8, 4), Vector2i(8, 7), Vector2i(8, 15), Vector2i(11, 10)]: casse_carte.append_array([c, _specchio(c)])
	pattuglia = [[Vector2i(10, 7), Vector2i(12, 9), Vector2i(17, 8), Vector2i(20, 9)], [Vector2i(13, 10), Vector2i(11, 8), Vector2i(6, 9), Vector2i(3, 8)]]


func _specchio(c: Vector2i) -> Vector2i: return dimensione - Vector2i.ONE - c


func _due(a: Vector2i, b: Vector2i, porta := false) -> void: _wall(a, b, porta); _wall(_specchio(a), _specchio(b), porta)


## Tutte le corsie: [casella, casella oltre il bordo], a gruppi.
func corsie() -> Array:
	var out := []
	for k in CORSIE:
		var oltre: Vector2i = Vector2i.DOWN if k[1] == Vector2i.RIGHT else Vector2i.RIGHT; var bordi := []; var specchio := []
		for i in k[2]: var c: Vector2i = k[0] + k[1] * i; bordi.append([c, c + oltre]); specchio.append([_specchio(c), _specchio(c + oltre)])
		out.append(bordi); out.append(specchio)
	return out


## Le corsie a pezzi da due caselle: [i due bordi, modello].
func pezzi() -> Array:
	var out := []
	for g in corsie(): for i in range(0, g.size(), 2): out.append([[g[i], g[i + 1]], "p_corsia%s_m" % "ABC"[out.size() % 3]])
	return out


## Le corsie sono modelli da due caselle, appoggiati sui bordi.
func build_view() -> void:
	super(); vetrate = FinestreVista.new(); add_child(vetrate); vetrate.prepara(self)
	var n := 0
	for k in pezzi():
		var g: Array = k[0]; put(k[1], (at(g[0][0]) + at(g[0][1]) + at(g[1][0]) + at(g[1][1])) / 4, (0 if g[0][0].x == g[0][1].x else 90) + 180 * (n % 2), mats[0]); n += 1


func _layout() -> void:
	for y in 18: _due(Vector2i(3, y), Vector2i(4, y), y in [3, 8, 9, 14])
	for x in range(4, 20): _wall(Vector2i(x, -1), Vector2i(x, 0)); _wall(Vector2i(x, 17), Vector2i(x, 18))
	for x in range(4, 10): _due(Vector2i(x, 2), Vector2i(x, 3), x == 6)   # ufficio in alto, cella frigo in basso
	for y in 3: _due(Vector2i(9, y), Vector2i(10, y), y == 1)
	for p in pezzi(): board.add_corsia(p[0], p[1])   # a disegnarle e il modello
	finestre.clear()
	for v in VETRI: finestre.append(v); finestre.append([_specchio(v[1]), _specchio(v[0])])
	for v in finestre: board.add_finestra(v[0], v[1])
	walls = walls.filter(func(w: Array) -> bool: return not finestre.has([w[0], w[1]]) and not finestre.has([w[1], w[0]]))


## A ovest casse e carrelli, a est frigoriferi e scarico: cambia il modello, non quanto regge. O si rompono tutti e due (Ripari.PEZZO) o nessuno.
func _props() -> Array:
	# modello, caselle, rotazione, modello e rotazione dall'altra parte
	var l := [
		["p_banco_m", [Vector2i(5, 6), Vector2i(6, 6)], 0, "p_frigo_m", 0], ["p_banco_m", [Vector2i(5, 11), Vector2i(6, 11)], 0, "p_frigo_m", 0],
		["p_cassa_armi_m", [Vector2i(8, 4)], 6, "p_cassa_armi_m", -5], ["p_cassa_m", [Vector2i(10, 4)], -5, "p_frutta_m", 180], ["p_cassa_armi_m", [Vector2i(8, 7)], -4, "p_cassa_armi_m", 7],
		["p_cassa_armi_m", [Vector2i(11, 10)], 5, "p_cassa_armi_m", -4], ["p_cassa_m", [Vector2i(10, 10)], 3, "p_frutta_m", 0],
		["p_cassa_m", [Vector2i(5, 14)], -8, "p_frutta_m", 0], ["p_pallet_m", [Vector2i(5, 16)], 4, "p_frutta_m", 90], ["p_cassa_armi_m", [Vector2i(8, 15)], 8, "p_cassa_armi_m", -6], ["p_barile_m", [Vector2i(11, 16)], 0, "p_barile_m", 70],
		["p_scrivania_m", [Vector2i(5, 0)], 0, "p_pallet_m", 5], ["p_cassa_armi_m", [Vector2i(9, 1)], 4, "p_cassa_armi_m", -6], ["p_scrivania_m", [Vector2i(7, 0)], 0, "p_pallet_m", -3],
		["p_furgone_m", [Vector2i(1, 3), Vector2i(1, 4), Vector2i(1, 5)], 0, "p_motrice_m", 180], ["p_furgone_m", [Vector2i(1, 13), Vector2i(1, 14), Vector2i(1, 15)], 180, "p_furgone_m", 0],
		["p_carrelli_m", [Vector2i(2, 12)], 90, "p_sacchi_m", 90], ["p_carrelli_m", [Vector2i(2, 6)], 90, "p_jersey_m", 90], ["p_lampione_m", [Vector2i(2, 1)], 90, "p_lampione_m", -90]]
	var out := []
	for p in l:
		for lato in 2:
			var celle: Array = p[1] if lato == 0 else p[1].map(_specchio); var n: String = p[0] if lato == 0 else p[3]; var centro := Vector3.ZERO
			var o := {celle = celle, nome = n, colpi = 0}
			for q: Vector2i in celle:
				board.add_crate(q, n); centro += at(q)
				if Ripari.PEZZO.has(n): board.rompibili[q] = o
			out.append([n, centro / celle.size(), p[2] if lato == 0 else p[4]])
	return out


func _senza_stipite(d: Array, s: int) -> bool: return d[0].y == d[1].y and doors.has([d[0] + Vector2i(0, s), d[1] + Vector2i(0, s)])


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	for y in dimensione.y:
		for x in dimensione.x:
			var z := 1
			if x == 3 or x == 20: z = 4
			elif x < 3 or x > 20: z = 0
			elif x < 10 and y < 3: z = 2
			elif x > 13 and y > 14: z = 3
			img.set_pixel(x, y, Color8(z, marks.get(Vector2i(x, y), 0), 0, 255))
	return img


func _arch(w: bool) -> ShaderMaterial:
	var m := super(w); m.shader = preload("res://mappe/supermercato.gdshader"); return Superfici.su(m, self)


## Notte fredda, al neon le corsie, calda la navata dove ci si incontra, azzurri i frigoriferi. Neon e insegne li muove AmbienteSupermercato.
const NEON := [Vector3(8.8, 2.7, 4.4), Vector3(15.2, 2.7, 13.6), Vector3(8.6, 2.7, 13.2), Vector3(15.4, 2.7, 4.8)]
const NAVATA := [Vector3(12, 2.6, 9), Vector3(12, 2.5, 3.2), Vector3(12, 2.5, 14.8)]
const FRIGO := [Vector3(18, 1.5, 6.5), Vector3(18, 1.5, 11.5)]
const LAMPIONI := [Vector3(2.98, 2.42, 1.5), Vector3(21.02, 2.42, 16.5)]
const FARI := [[Vector3(1.5, 0.75, 6.0), Vector3(1.6, 0, 9.6)], [Vector3(22.5, 0.75, 12.0), Vector3(22.4, 0, 8.4)]]

func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.46, 0.57, 0.82); e.ambient_light_energy = 0.50
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.24; e.glow_enabled = true; e.glow_intensity = 0.42; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.62, 0.74, 1.0); s.light_energy = 0.82; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.shadow_blur = 1.2; add_child(s)
	var caldo := Color(1.0, 0.62, 0.30); var neon := Color(0.82, 0.92, 0.86)
	for p in NEON: _omni(p, neon, 1.55, 5.6)
	for i in 3: _omni(NAVATA[i], caldo, 4.6 if i == 0 else 3.4, 6.2 if i == 0 else 5.0)
	for p in FRIGO: _omni(p, Color(0.25, 0.75, 1.0), 1.7, 3.2, false, 0.0)
	for z in [6.5, 11.5]: _omni(Vector3(5.6, 1.9, z), Color(0.45, 1.0, 0.55), 0.9, 2.8, false, 0.0)   # il verde delle casse aperte
	_omni(Vector3(16.8, 2.2, 1.4), caldo, 2.8, 4.4); _omni(Vector3(6.6, 2.2, 16.3), caldo, 2.8, 4.4)
	_omni(Vector3(6.6, 2.2, 1.3), Color(0.75, 0.9, 1.0), 1.6, 3.6); _omni(Vector3(17.2, 2.0, 16.6), Color(0.3, 0.7, 1.0), 1.8, 3.8, false, 0.0)
	for i in 2: _spot(LAMPIONI[i], LAMPIONI[i] + Vector3(0.3 if i == 0 else -0.3, -2.4, 0.0), Color(1.0, 0.78, 0.46), 7, 5.5, 62, false)
	for f in FARI: _spot(f[0], f[1], Color(1, 0.93, 0.78), 9, 7, 40, false)   # i fari dei due mezzi accesi, sul piazzale
	_omni(Vector3(1.4, 2.6, 7.2), Color(1.0, 0.78, 0.52), 2.3, 5.4); _omni(Vector3(22.6, 2.6, 10.8), Color(1.0, 0.78, 0.52), 2.3, 5.4)
	_omni(Vector3(1.5, 1.4, 14.0), Color(0.72, 0.82, 1.0), 1.15, 4.2, false, 0.0); _omni(Vector3(22.5, 1.4, 4.0), Color(0.72, 0.82, 1.0), 1.15, 4.2, false, 0.0)   # piazzali: mezzi leggibili, non sagome nere
	_omni(Vector3(3.2, 1.6, 9), Color(1.0, 0.35, 0.18), 1.3, 3.2); _omni(Vector3(20.8, 1.6, 9), Color(1.0, 0.35, 0.18), 1.3, 3.2)   # le insegne rosse sulle porte

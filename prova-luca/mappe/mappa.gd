class_name Mappa
extends Node3D
## La base di gioco: muri, porte, oggetti, luci e nebbia della mappa 24x18.
## MURI e PORTE stanno in _layout(), gli OGGETTI in _props(): per cambiare mappa si toccano solo quelle.
const SIZE := Vector2i(24, 18)
const BLUE := Color(0.10, 0.36, 0.95)
const RED := Color(0.92, 0.13, 0.08)
const WALL_H := 0.92
const LAMPIONE := Vector3(13.5, 2.4, 15.02)   # la lampada, non il palo
## Il centro tra i due fari della motrice: le lampade stanno a 0.35 per parte.
const FARI_CAMION := Vector3(7.0, 0.50, 16.5)
## Dati per mappa: la principale usa questi valori, citta (mappa_citta.gd) e cittadina
## tavola tecnica (mappa_tavola.gd) li cambiano nel loro _init.
var dimensione := SIZE
var nome := "Magazzino"
var partenze: Array = [[Vector2i(1, 9), Vector2i(3, 7), Vector2i(3, 10), Vector2i(3, 8), Vector2i(1, 7), Vector2i(1, 11)], [Vector2i(21, 9), Vector2i(20, 5), Vector2i(21, 11), Vector2i(20, 8), Vector2i(21, 6), Vector2i(21, 10)]]
var casse_carte: Array = []          # vuoto = Carte.CASSE della mappa principale
## Il cassone aperto dell'area di carico: ci si cammina dentro, coperti ai lati e scoperti dalle due teste.
const RIMORCHIO: Array[Vector2i] = [Vector2i(11, 16), Vector2i(12, 16), Vector2i(13, 16), Vector2i(14, 16), Vector2i(15, 16)]
## La strada larga dell'area di carico, per il computer: una serie di tappe per squadra.
const GIRO := [[Vector2i(6, 15), Vector2i(10, 16), Vector2i(16, 16), Vector2i(17, 14)], [Vector2i(17, 14), Vector2i(16, 16), Vector2i(10, 16), Vector2i(6, 15)]]
var pattuglia: Array = []            # vuoto = punti CPU storici
var lastra := 6                      # lato dei quadri di pavimento: piu piccoli = piu luci diverse (8 per quadro)
var stipiti := Color(0.75, 0.48, 0.05)
var spessore := 0.12          # dei muri veri: serve ai buchi dei proiettili
var fessure: Array = []       # muri con la feritoia: [casella, casella, da che altezza a che altezza e aperta]
var giri: Array = []                 # strade larghe per il computer: per squadra, un elenco di percorsi tra cui sceglie. Vuoto = GIRO nel Magazzino, niente altrove
var raggio_vista := 99               # nebbia: oltre questa distanza non si calcola (performance mappe grandi)
var board := Board.new(SIZE)
var barili_vista := {}               # casella -> modello del barile, da nascondere quando esplode
var doors: Array = []
var walls: Array = []
var fog_tex: ImageTexture
var cell_tex: ImageTexture
var floor_mat: ShaderMaterial
var wall_mat: ShaderMaterial
var rivestimenti := {}   # centro del tratto in mezze caselle -> materiale a vista
var impianti: Array = [] # volumi a ridosso della parete, mai ostacoli di gioco
var mats: Array[ShaderMaterial] = []
var _fog_now := PackedFloat32Array()
var _fog_goal := PackedFloat32Array()


## La mappa scelta dal giocatore (selezione da menu o pausa ESC in partita):
## resta salvata sul suo computer, un posto solo per entrambe le strade.
static var file := "user://opzioni.cfg" ## le prove lo cambiano, per non toccare le opzioni vere

## Fuori dal gioco per ora (Nicholas, 24/12/2026): troppo grandi e dispersive. I file restano; chi le aveva scelte riparte dal Magazzino.
const RITIRATE := ["citta", "tavola"]

static func scelta() -> String:
	var cfg := ConfigFile.new(); cfg.load(file)
	var id := str(cfg.get_value("partita", "mappa", "magazzino")); return "magazzino" if id in RITIRATE else id

static func imposta_scelta(nome_mappa: String) -> void:
	var cfg := ConfigFile.new(); cfg.load(file)
	cfg.set_value("partita", "mappa", nome_mappa); cfg.save(file)

static func crea() -> Mappa:
	match scelta():
		"citta": return MappaCitta.new()
		"tavola": return MappaTavola.new()
		"supermercato": return MappaSupermercato.new()
		"uffici": return MappaUffici.new()
		"favela": return MappaFavela.new()
		"trincee": return MappaTrincee.new()
		"ospedale": return MappaOspedale.new()
		_: return Mappa.new()


## Solo la geometria, senza grafica: la usano anche i test.
func build_rules() -> void:
	if board.size != dimensione: board = Board.new(dimensione)
	_layout(); alture = board.quote
	for p in _props(): if p[0] == "p_barile_m": board.barili[Vector2i(floori(p[1].x), floori(p[1].z))] = true


func build_view() -> void:
	_fog_now.resize(dimensione.x * dimensione.y); _fog_goal.resize(dimensione.x * dimensione.y)
	fog_tex = ImageTexture.create_from_image(_fog_image())
	cell_tex = ImageTexture.create_from_image(_cell_image({}))
	floor_mat = _arch(false); wall_mat = _arch(true)
	for cx in dimensione.x / lastra: for cy in dimensione.y / lastra:
		var pm := PlaneMesh.new(); pm.size = Vector2(lastra, lastra); var f := MeshInstance3D.new(); f.mesh = pm; f.material_override = floor_mat; f.position = Vector3((cx + 0.5) * lastra, 0, (cy + 0.5) * lastra); add_child(f)
	_build_walls(); _build_base()
	var m := make_material(BLUE)
	if nome == "Magazzino" and dimensione == SIZE:
		m.set_shader_parameter("marcature",load("res://mappe/marcature.png"))
		var grana: Texture2D = load("res://mappe/magazzino_grana.png")
		for superficie in [floor_mat,wall_mat,m]:
			superficie.set_shader_parameter("deposito",true)
			superficie.set_shader_parameter("grana",grana)
		floor_mat.set_shader_parameter("tracce",load("res://mappe/magazzino_tracce.png"))
	for p in _props():
		var n := put(p[0], p[1], p[2], m)
		if p[0] == "p_barile_m": barili_vista[Vector2i(floori(p[1].x), floori(p[1].z))] = n
	_lights()
	if not board.quadri.is_empty(): var qv := QuadriVista.new(); add_child(qv); qv.prepara(self)


## Caselle viste da questa squadra. Il passaggio e graduale.
## versi: da che parte guarda ognuno (Vista); senza, tutto intorno.
## occhi: altri punti che vedono, con la loro regola (le telecamere): ognuno e una funzione casella -> vista o no.
func set_seen(viewers: Array[Vector2i], instant := false, versi: Array[Vector2i] = [], occhi: Array[Callable] = []) -> void:
	for y in dimensione.y:
		for x in dimensione.x:
			var c := Vector2i(x, y); var ok := false
			for i in viewers.size():
				var v := viewers[i]
				if maxi(absi(v.x - x), absi(v.y - y)) <= raggio_vista and (versi.is_empty() or Vista.guarda(v, versi[i], c)) and board.si_distingue(v, c) and board.has_line_of_sight(v, c): ok = true; break
			for o in occhi: ok = ok or o.call(c)
			_fog_goal[y * dimensione.x + x] = 1.0 if ok else 0.0
	if instant: _fog_now = _fog_goal.duplicate(); fog_tex.update(_fog_image())


## marks: casella -> 1 movimento, 2 verde, 3 arancio, 4 bersaglio
var senza_segni := false   # nella vista POV le caselle colorate non si vedono (partita/vista_pov.gd)
func set_marks(marks: Dictionary) -> void:
	if not has_meta("caselle_mat"): Caselle.vesti(self)
	cell_tex.update(_cell_image({} if senza_segni else marks))


func _process(dt: float) -> void:
	if _fog_now == _fog_goal: return
	for i in _fog_now.size(): _fog_now[i] = move_toward(_fog_now[i], _fog_goal[i], dt * 4.0)
	fog_tex.update(_fog_image())


func _fog_image() -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_R8)
	for y in dimensione.y: for x in dimensione.x: img.set_pixel(x, y, Color(_fog_now[y * dimensione.x + x], 0, 0))
	return img


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	for y in dimensione.y:
		for x in dimensione.x:
			var z := 0
			if y >= 3 and y < 14:
				if x >= 7 and x < 17: z = 1
				elif x >= 17 and x < 19: z = 2
				elif x >= 19 and x < 23: z = 4 if y in [7, 8, 9] else 3
			img.set_pixel(x, y, Color8(z, marks.get(Vector2i(x, y), 0), 0, 255))
	return img


## Quanto e alta ogni casella della mappa che si sta giocando (vedi Quota). Vuoto = tutto a terra.
static var alture: Dictionary[Vector2i, int] = {}

var base := 0                        # la quota del terreno normale: sotto si scava, sopra si sale

## Come si chiama il posto dove sta una casella, per le scritte in partita. Vuoto = niente da dire.
func dove(c: Vector2i) -> String: return Quota.nome(board.quota(c)) if board.quota(c) > 0 else ""


static func at(c: Vector2i) -> Vector3: return Vector3(c.x + 0.5, alture.get(c, 0) * Quota.MEZZO, c.y + 0.5)


## A che altezza sta il pavimento di una casella, in mezzi piani. Di solito e la sua quota; tende e furgoni hanno la quota alta solo per la vista.
func livello(c: Vector2i) -> int: return alture.get(c, 0)


## Da che altezza parte un muro: da terra, o dal piano alto se poggia li.
func piede(w: Array) -> float:
	for i in 2: if not board.in_bounds(w[i]): return at(w[1 - i]).y   # il muro sul bordo del diorama
	return maxf(at(w[0]).y, at(w[1]).y) if board.muri_su.has(board._edge(w[0], w[1])) else minf(at(w[0]).y, at(w[1]).y)


## Quanto sporge il bordo di una casella alta, dove sotto si cade. Zero: niente cordolo.
func cordolo(_c: Vector2i, _d: Vector2i) -> float: return 0.1


## Il pavimento sotto un punto: il tetto se il punto ci sta sopra, se no la strada.
func suolo(p: Vector3) -> float:
	if alture.is_empty(): return 0.0
	var y: float = at(Vector2i(floori(p.x), floori(p.z))).y; return y if y <= p.y + 0.25 else 0.0


func _wall(a: Vector2i, b: Vector2i, door := false) -> void:
	if door: doors.append([a, b])
	else: board.add_wall(a, b); walls.append([a, b])

func _layout() -> void:
	for y in range(3, 14):
		_wall(Vector2i(6, y), Vector2i(7, y), y in [7, 8])
		_wall(Vector2i(16, y), Vector2i(17, y), y in [5, 11])
		_wall(Vector2i(18, y), Vector2i(19, y), y in [4, 8, 12])
		_wall(Vector2i(22, y), Vector2i(23, y), y == 11)
	for x in range(7, 23):
		_wall(Vector2i(x, 2), Vector2i(x, 3), x in [12, 18])
		_wall(Vector2i(x, 13), Vector2i(x, 14), x in [10, 17])
	for x in range(19, 23):
		_wall(Vector2i(x, 6), Vector2i(x, 7)); _wall(Vector2i(x, 9), Vector2i(x, 10))
	for x in range(12, 15): _wall(Vector2i(x, 8), Vector2i(x, 9))
	for y in range(10, 13): _wall(Vector2i(10, y), Vector2i(11, y))
	board.quadri = Quadri.MAGAZZINO
	for c: Vector2i in RIMORCHIO: board.add_wall(c, c + Vector2i.UP); board.add_wall(c, c + Vector2i.DOWN)   # le sponde: contano come muri, ma a disegnarle e il modello

func make_material(team: Color, rim := 0.0, enemy := false) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://mappe/uber.gdshader")
	m.set_shader_parameter("team", team); m.set_shader_parameter("rim", rim); m.set_shader_parameter("detail", 0.0)
	m.set_shader_parameter("fog_map", fog_tex); m.set_shader_parameter("fog_on", 1.0); m.set_shader_parameter("map_size", Vector2(dimensione))
	# divise scure da operazioni notturne, appena blu o appena rosse: il colore pieno sta nei pannelli e nelle luci
	var divisa: Array = [Color(0.275, 0.22, 0.21), Color(0.19, 0.145, 0.14), Color(0.37, 0.305, 0.285), Color(0.12, 0.09, 0.088)] if enemy else [Color(0.205, 0.24, 0.295), Color(0.14, 0.17, 0.22), Color(0.285, 0.325, 0.38), Color(0.085, 0.105, 0.14)]
	m.set_shader_parameter("stoffa", load("res://operatori/texture/stoffa.png")); m.set_shader_parameter("attacchi", load("res://operatori/texture/attacchi.png"))
	for i in 4: m.set_shader_parameter("camo_" + "abcd"[i], divisa[i])
	mats.append(m); return m

const FINITURE := {
	"p_cassa_m":1, "p_pallet_m":1,
	"p_containerA_m":2, "p_containerB_m":2, "p_containerC_m":2,
	"p_barile_m":3, "p_scaffale_m":4, "p_scaffale_corto_m":4,
	"p_muletto_m":5, "p_motrice_m":6, "p_rimorchio_m":6,
	"p_generatore_m":7, "p_cisterna_m":7,
	"p_scrivania_m":8, "p_tavolo_m":8, "p_ribaltata_m":8, "p_bancone_m":8, "p_banconeA_m":8, "p_libreria_m":8, "p_tavola_m":8, "p_cassapanca_m":8, "p_carretto_m":8, "p_bancarella_m":8, "p_munizioni_m":8, "p_letto_legno_m":8, "p_officina_m":8, "p_frutta_m":8, "p_tronco_m":8,
	"p_accettazione_m":9, "p_farmaci_m":9, "p_banco_farmacia_m":9, "p_barella_m":9, "p_operatorio_m":9, "p_sedie_m":9, "p_letto_m":9, "p_letto_giu_m":9, "p_armadio_m":9, "p_monitor_m":9, "p_obitorio_m":9, "p_ambulanza_m":9,
	"p_sacchi_m":10, "p_tenda_m":10, "p_fieno_m":10, "p_divano_m":10, "p_branda_m":10,
	"p_jersey_m":11, "p_mattoni_m":11, "p_pilastro_m":11, "p_masso_m":11, "p_macerie_m":11, "p_vaso_m":11, "p_scale_m":11,
	"p_corsiaA_m":12, "p_corsiaB_m":12, "p_corsiaC_m":12, "p_banco_m":12, "p_frigo_m":12, "p_distributore_m":12, "p_scatoloni_m":12,
	"p_cubicolo_m":13, "p_schedario_m":13, "p_fotocopiatrice_m":13, "p_ups_m":13, "p_server_m":13, "p_frigo_rotto_m":13, "p_moto_m":13, "p_serbatoio_m":13, "p_armadietti_m":13, "p_pickup_m":13, "p_militare_m":13, "p_fusca_m":13, "p_furgone_m":13, "p_antenna_m":13, "p_faro_m":13, "p_lampione_m":13, "p_riflettore_m":13, "p_caldaia_m":13, "p_taniche_m":13, "p_bombole_m":13, "p_cannone_m":13, "p_carrelli_m":13, "p_stufa_m":13, "p_cucina_m":13, "p_frisia_m":13, "p_ascensore_m":13, "p_deposito_m":13
}

func put(mesh: String, pos: Vector3, rot: float, mat: Material, s := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = load("res://mappe/modelli/%s.res" % mesh); mi.material_override = mat
	if FINITURE.has(mesh) and mat is ShaderMaterial and mat in mats:
		if not mat.has_meta("be027"):
			mat.set_shader_parameter("grana",load("res://mappe/magazzino_grana.png"))
			mat.set_shader_parameter("marcature",load("res://mappe/marcature.png"))
			mat.set_meta("be027",true)
		mi.set_instance_shader_parameter("officina",float(FINITURE[mesh]))
	mi.position = pos; mi.rotation_degrees.y = rot; mi.scale = Vector3.ONE * s; add_child(mi); return mi

## Grana e usura di muri e pavimenti: si spegne dalle impostazioni sui computer lenti.
static var grana := 1.0
static func scegli_grana(si: bool, albero: SceneTree) -> void:
	grana = 1.0 if si else 0.0
	for m: Mappa in albero.root.find_children("*", "Mappa", true, false):
		for mat: ShaderMaterial in [m.floor_mat, m.wall_mat]: if mat: mat.set_shader_parameter("usura_minerale", grana)

func _arch(w: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://mappe/arch.gdshader"); m.set_shader_parameter("is_wall", w); m.set_shader_parameter("cells", cell_tex); m.set_shader_parameter("fog_map", fog_tex); m.set_shader_parameter("map_size", Vector2(dimensione))
	m.set_shader_parameter("minerali", preload("res://mappe/minerali.png")); m.set_shader_parameter("usura_minerale", grana)
	return m

func _props() -> Array:
	# mesh, celle occupate, rotazione, scarto
	var l := [
		["p_furgone_m", [Vector2i(2, 7), Vector2i(2, 8), Vector2i(2, 9)], 180], ["p_containerA_m", _rect(3, 1, 2, 4), 0], ["p_containerB_m", _rect(3, 13, 2, 4), 180],
		["p_jersey_m", [Vector2i(5, 6)], 90], ["p_jersey_m", [Vector2i(5, 10)], 90], ["p_sacchi_m", [Vector2i(5, 8)], 90], ["p_generatore_m", [Vector2i(1, 12)], 30], ["p_faro_m", [Vector2i(6, 12)], -134], ["p_faro_m", [Vector2i(6, 4)], -57],
		["p_cassa_m", [Vector2i(10, 7)], 94], ["p_scaffale_corto_m", [Vector2i(8, 4)], 0], ["p_pallet_m", [Vector2i(9, 4)], 4], ["p_scaffale_m", [Vector2i(13, 5), Vector2i(14, 5)], 0], ["p_scaffale_corto_m", [Vector2i(13, 3)], 180], ["p_scatoloni_m", [Vector2i(14, 3)], -3], ["p_scaffale_corto_m", [Vector2i(8, 12)], 0], ["p_pallet_m", [Vector2i(9, 12)], -5],
		["p_muletto_m", [Vector2i(11, 5)], 155], ["p_cassa_armi_m", [Vector2i(12, 9)], 6], ["p_cassa_m", [Vector2i(13, 9)], -5], ["p_pallet_m", [Vector2i(13, 12)], 5], ["p_scatoloni_m", [Vector2i(14, 12)], -4], ["p_barile_m", [Vector2i(16, 13)], 0], ["p_barile_m", [Vector2i(16, 3)], 70], ["p_pallet_m", [Vector2i(16, 8)], 4], ["p_cassa_armi_m", [Vector2i(12, 12)], 14], ["p_barile_m", [Vector2i(7, 5)], 30],
		["p_scrivania_m", [Vector2i(20, 3)], 180], ["p_scrivania_m", [Vector2i(22, 5)], -90], ["p_scrivania_m", [Vector2i(22, 3)], 180], ["p_scrivania_m", [Vector2i(20, 13)], 180], ["p_scrivania_m", [Vector2i(22, 13)], 180], ["p_scrivania_m", [Vector2i(20, 10)], 0], ["p_cassa_m", [Vector2i(22, 10)], 6],
		["p_server_m", [Vector2i(22, 7)], -90], ["p_server_m", [Vector2i(22, 8)], -90], ["p_server_m", [Vector2i(22, 9)], -90],
		["p_sacchi_m", [Vector2i(9, 1)], 9], ["p_pallet_m", [Vector2i(10, 1)], 0], ["p_sacchi_m", [Vector2i(15, 1)], 0], ["p_jersey_m", [Vector2i(20, 1)], 0], ["p_barile_m", [Vector2i(22, 1)], 50],
		# area di carico: motrice, cassone, container frigo
		["p_motrice_m", [Vector2i(7, 16), Vector2i(8, 16), Vector2i(9, 16)], -90], ["p_rimorchio_m", RIMORCHIO, 90], ["p_containerC_m", _rect(17, 16, 4, 2), 90], ["p_sacchi_m", [Vector2i(12, 17)], 4],
		["p_sacchi_m", [Vector2i(8, 15)], 8], ["p_jersey_m", [Vector2i(10, 15)], 0], ["p_lampione_m", [Vector2i(13, 14)], 0], ["p_pallet_m", [Vector2i(14, 15)], -7], ["p_cassa_m", [Vector2i(17, 15)], 10], ["p_sacchi_m", [Vector2i(19, 14)], 90],
		["p_cisterna_m", [Vector2i(22, 15)], 14], ["p_cisterna_m", [Vector2i(21, 17)], -100]]
	var out := []
	for p in l:
		var c := Vector3.ZERO
		for q: Vector2i in p[1]:
			c += at(q)
			if p[0] != "p_rimorchio_m": board.add_crate(q, p[0])
		if Ripari.PEZZO.has(p[0]): var o := {celle = p[1], nome = p[0], colpi = 0}; for q: Vector2i in p[1]: board.rompibili[q] = o   # legno, lamiera sottile, sacchi: si distruggono. Cemento, veicoli e casse militari no
		out.append([p[0], c / p[1].size(), p[2]])
	return out

func _rect(x: int, y: int, w: int, h: int) -> Array:
	var r := []
	for i in w: for j in h: r.append(Vector2i(x + i, y + j))
	return r

func _build_walls() -> void:
	var b := BoxMesh.new(); b.size = Vector3.ONE
	var t: Array[Transform3D] = []
	for w in walls:
		var p := (at(w[0]) + at(w[1])) / 2; p.y = minf(at(w[0]).y, at(w[1]).y); var vert: bool = w[0].y == w[1].y
		t.append(Transform3D(Basis.from_scale(Vector3(0.12, WALL_H, 1.12) if vert else Vector3(1.12, WALL_H, 0.12)), p + Vector3(0, WALL_H / 2, 0)))
	# a gruppi per non superare 8 luci: quadranti da circa 8x9 caselle
	var qx := maxi(1, ceili(dimensione.x / 8.0)); var qy := maxi(1, ceili(dimensione.y / 9.0))
	for q in qx * qy:
		var sel: Array[Transform3D] = t.filter(func(x): return int(x.origin.x / 8.01) + qx * int(x.origin.z / 9.01) == q)
		var m2 := MultiMesh.new(); m2.transform_format = MultiMesh.TRANSFORM_3D; m2.mesh = b; m2.instance_count = sel.size()
		for i in sel.size(): m2.set_instance_transform(i, sel[i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = m2; mi.material_override = wall_mat; add_child(mi)
		mi.set_meta("pannelli_pieni", sel)   # posizioni originali anche senza scheda video
	var fr := StandardMaterial3D.new(); fr.albedo_color = stipiti; fr.roughness = 0.5; fr.metallic = 0.3
	for d in doors:
		var p := (at(d[0]) + at(d[1])) / 2; p.y = minf(at(d[0]).y, at(d[1]).y); var vert: bool = d[0].y == d[1].y
		for s in [-1, 1]:
			var post := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.17, WALL_H + 0.05, 0.07) if vert else Vector3(0.07, WALL_H + 0.05, 0.17); post.mesh = bm; post.material_override = fr
			post.position = p + (Vector3(0, 0, 0.465 * s) if vert else Vector3(0.465 * s, 0, 0)) + Vector3(0, WALL_H / 2, 0)
			if _senza_stipite(d, s): post.free(); continue
			add_child(post)

## Il portone largo due caselle non ha lo stipite in mezzo.
func _senza_stipite(d: Array, s: int) -> bool: return dimensione == SIZE and d[0].x == 6 and ((d[0].y == 7 and s == 1) or (d[0].y == 8 and s == -1))


func _build_base() -> void:
	for s in [[Vector3(dimensione.x + 1.0, 0.5, dimensione.y + 1.0), -0.27, Color(0.035, 0.038, 0.042), 0.35, 0.6], [Vector3(dimensione.x + 1.5, 0.16, dimensione.y + 1.5), -0.50, Color(0.30, 0.17, 0.07), 0.45, 0.0]]:
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = s[0]; b.mesh = bm; b.position = Vector3(dimensione.x / 2.0, s[1], dimensione.y / 2.0); var m := StandardMaterial3D.new(); m.albedo_color = s[2]; m.roughness = s[3]; m.metallic = s[4]; b.material_override = m; add_child(b)
	var t := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); t.mesh = pm; t.position = Vector3(dimensione.x / 2.0, -0.58, dimensione.y / 2.0); t.material_override = SfondoTavolo.materiale(dimensione); t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(t)
	for i in dimensione.x: _lab(str(i + 1), Vector3(i + 0.5, 0.01, dimensione.y + 0.24), 36)
	for i in dimensione.y: _lab(char(65 + i % 26) + (str(i / 26) if i >= 26 else ""), Vector3(-0.24, 0.01, i + 0.5), 36)

func _lab(s: String, p: Vector3, sz: int) -> void:
	var l := Label3D.new(); l.text = s; l.font_size = sz; l.pixel_size = 0.007; l.position = p; l.rotation_degrees.x = -90; l.modulate = Color(0.62, 0.68, 0.72); l.outline_size = 0; add_child(l)

## Riflesso basso apposta: sul pavimento bagnato le lampade accendevano il bordo delle pozze, che sembravano qualcosa da raccogliere.
func _omni(p: Vector3, c: Color, e: float, r: float, sh := false, riflesso := 0.08) -> void:
	var o := OmniLight3D.new(); o.position = p; o.light_color = c; o.light_energy = e; o.omni_range = r; o.omni_attenuation = 1.3; o.shadow_enabled = sh; o.light_specular = riflesso; o.shadow_blur = 1.4; add_child(o)

func _spot(p: Vector3, to: Vector3, c: Color, e: float, r: float, ang: float, sh := true) -> void:
	var o := SpotLight3D.new(); o.light_color = c; o.light_energy = e; o.spot_range = r; o.spot_angle = ang; o.shadow_enabled = sh; o.light_specular = 0.08; add_child(o); o.look_at_from_position(p, to)

func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.46, 0.57, 0.82); e.ambient_light_energy = 0.55
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.05, 0.08, 0.16); sm.sky_horizon_color = Color(0.22, 0.26, 0.36); sm.ground_bottom_color = Color(0.02, 0.02, 0.03); sm.ground_horizon_color = Color(0.1, 0.1, 0.14); sky.sky_material = sm; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.35; e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.62, 0.74, 1.0); s.light_energy = 0.95; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.shadow_blur = 1.2; add_child(s)
	var warm := Color(1.0, 0.66, 0.32)
	# senza ombre: costavano circa un quarto del fotogramma e a occhio non si notavano
	for p in [Vector3(9.5, 2.7, 6), Vector3(13.5, 2.7, 7), Vector3(9, 2.7, 11), Vector3(14, 2.7, 11.5)]: _omni(p, warm, 1.55, 6.0)
	for p in [Vector3(21, 2.2, 5), Vector3(21, 2.2, 12)]: _omni(p, Color(0.75, 0.9, 1.0), 1.7, 4.2)
	_omni(Vector3(18, 2.2, 8.5), Color(1.0, 0.25, 0.15), 1.6, 4.5); _omni(Vector3(21.2, 1.7, 8.5), Color(0.2, 1.0, 0.65), 1.6, 3.4, false, 0.0)
	_spot(Vector3(6.42, 1.32, 12.42), Vector3(3.5, 0, 9.5), Color(1, 0.92, 0.75), 9, 8, 38); _spot(Vector3(6.41, 1.32, 4.56), Vector3(3.5, 0, 6.5), Color(1, 0.92, 0.75), 9, 8, 38)
	_spot(Vector3(22.7, 2.4, 16.6), Vector3(22.3, 0, 16.2), Color(0.4, 1.0, 0.6), 3, 4, 42, false)   # sopra le cisterne
	_spot(LAMPIONE, LAMPIONE + Vector3(0, -2.4, 0.5), Color(1.0, 0.78, 0.46), 7, 5.5, 62, false); _spot(FARI_CAMION, FARI_CAMION + Vector3(-2, -0.5, 0), Color(1, 0.93, 0.78), 6, 3.4, 40, false)   # dritto, e si ferma al container


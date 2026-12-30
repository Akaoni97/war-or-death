class_name Rottami
extends Node3D
## I pezzi rotti, con la fisica vera: assi, schegge, calcinacci, lamiere e coperchi dei barili, bossoli.
## Sbattono contro muri, oggetti e soldati, si accatastano, si addormentano e da fermi non costano niente. Un'esplosione li rimette in moto.
## Solo immagini: non fermano nessuno e non cambiano le regole. Usa direttamente PhysicsServer3D: un nodo per pezzo peserebbe di piu.

## quanti al massimo (poi il piu vecchio lascia il posto), rimbalzo, attrito, materiale (0 legno, 1 sasso, 2 metallo, 3 cartone, 4 vetro), fa ombra
const FORME := {
	asse = {max = 80, rimbalzo = 0.18, attrito = 0.75, tipo = 0, ombra = true},
	scheggia = {max = 100, rimbalzo = 0.15, attrito = 0.8, tipo = 0, ombra = false},
	sasso = {max = 120, rimbalzo = 0.22, attrito = 0.85, tipo = 1, ombra = false},
	lamiera = {max = 30, rimbalzo = 0.30, attrito = 0.45, tipo = 2, ombra = true},
	coperchio = {max = 12, rimbalzo = 0.35, attrito = 0.40, tipo = 2, ombra = true},
	sacco = {max = 24, rimbalzo = 0.02, attrito = 0.95, tipo = 1, ombra = true},
	scatola = {max = 30, rimbalzo = 0.10, attrito = 0.8, tipo = 3, ombra = true},
	piastra = {max = 24, rimbalzo = 0.25, attrito = 0.5, tipo = 2, ombra = true},
	coccio = {max = 80, rimbalzo = 0.12, attrito = 0.6, tipo = 4, ombra = false},
	bossolo = {max = 60, rimbalzo = 0.40, attrito = 0.5, tipo = 2, ombra = false},
}
signal urto(forma: String, dove: Vector3, forza: float, misura: float)   # un pezzo ha toccato qualcosa: forza in m/s
signal gira(dove: Vector3)    # un coperchio che finisce di girare su se stesso

const TOCCO := 0.7            # m/s cambiati di colpo: sotto e solo strisciare
const MONDO := 1              # strati di collisione
const PEZZO := 2
const VELOCE := 9.0           # m/s: oltre, un pezzo potrebbe passare attraverso le cose
const STANCO := 6.0           # secondi: chi trema ancora viene fermato
const PASSO := 0.30           # raggio dei piedi che spostano i pezzi

var gente := Callable()       # i soldati in partita (Array di Node3D), per non passarci attraverso
var _ricadute:Array[Vector3]=[]
var lanciati := 0
var _mm := {}                 # forma -> MultiMesh
var _dopo := {}               # forma -> prossimo posto
var _corpi := {}              # forma -> Array di {rid, shape, misura, mm, i, t}
var _svegli := {}             # corpi in movimento (insieme)
var _superfici := {}
# Validi solo durante il segnale sincrono urto. La firma resta invariata.
var superficie_urto := ""
var materiale_urto := ""
const TIMBRI := {sasso="pietra", asse="legno", scheggia="legno", lamiera="metallo", piastra="metallo", coccio="vetro"}

var _fissi := []              # [rid, nodo, centro] di muri e oggetti
var _forme_mesh := {}         # mesh -> Shape3D, tenute vive
var _uomini := []             # [rid, ultima posizione]
var _uomo: RID
var _altri: Array[RID] = []


func prepara(m: Mappa, muri: Array[AABB], cose: Array) -> void:
	for f: String in FORME: _mm[f] = _tanti(f, m); _dopo[f] = 0; _corpi[f] = []
	var piano := WorldBoundaryShape3D.new(); _forme_mesh["piano"] = piano; _superfici[_fisso(piano.get_rid(), Transform3D.IDENTITY, null)] = "muro"
	for b in muri:
		if not _forme_mesh.has(b.size): var s := BoxShape3D.new(); s.size = b.size; _forme_mesh[b.size] = s
		_superfici[_fisso(_forme_mesh[b.size].get_rid(), Transform3D(Basis.IDENTITY, b.get_center()), null)] = "muro"
	for c in cose:
		var mesh: Mesh = c[0].mesh; var t: Transform3D = c[0].transform
		if c[3] in ["p_cassa_m", CassaArmi.NOME]:
			var g := Vector3(0.78, 0.80, 0.78) if c[3] == "p_cassa_m" else Vector3(0.82, 0.64, 0.82)
			if not _forme_mesh.has(mesh): var s := BoxShape3D.new(); s.size = g; _forme_mesh[mesh] = s
			t = t * Transform3D(Basis.IDENTITY, Vector3(0, g.y / 2, 0))
		elif not _forme_mesh.has(mesh): _forme_mesh[mesh] = mesh.create_trimesh_shape()
		_superfici[_fisso(_forme_mesh[mesh].get_rid(), t, c[0])] = c[3]
	_uomo = PhysicsServer3D.capsule_shape_create(); PhysicsServer3D.shape_set_data(_uomo, {radius = 0.17, height = 0.95}); _altri.append(_uomo); pulisci()


func _fisso(forma: RID, t: Transform3D, nodo: Node3D) -> RID:
	var r := PhysicsServer3D.body_create(); PhysicsServer3D.body_set_mode(r, PhysicsServer3D.BODY_MODE_STATIC); PhysicsServer3D.body_add_shape(r, forma); PhysicsServer3D.body_set_collision_layer(r, MONDO); PhysicsServer3D.body_set_collision_mask(r, 0)
	PhysicsServer3D.body_set_state(r, PhysicsServer3D.BODY_STATE_TRANSFORM, t); PhysicsServer3D.body_set_param(r, PhysicsServer3D.BODY_PARAM_FRICTION, 0.8); PhysicsServer3D.body_set_space(r, get_world_3d().space); _fissi.append([r, nodo, t.origin]); return r


func _exit_tree() -> void:
	for f in _corpi: for c in _corpi[f]: _superfici.erase(c.rid); PhysicsServer3D.free_rid(c.rid); PhysicsServer3D.free_rid(c.shape)
	for f in _fissi: PhysicsServer3D.free_rid(f[0])
	for u in _uomini: PhysicsServer3D.free_rid(u[0])
	for r in _altri: PhysicsServer3D.free_rid(r)
	_superfici.clear(); _corpi.clear(); _fissi.clear(); _uomini.clear(); _altri.clear(); _svegli.clear()


## Partita nuova: via tutti i pezzi, e gli oggetti spariti tornano solidi.
func pulisci() -> void:
	for c in _originali:
		if is_instance_valid(c.visivo): c.visivo.free()
	_originali.clear()
	_ricadute.clear()
	for f in _corpi: for c in _corpi[f]: PhysicsServer3D.free_rid(c.rid); PhysicsServer3D.free_rid(c.shape)
	for f in _corpi: _corpi[f] = []; _dopo[f] = 0; _mm[f].visible_instance_count = 0
	lanciati = 0; _svegli.clear(); set_physics_process(false); _solidi(true)


## Un oggetto nascosto (barile esploso) non ferma piu i pezzi. Si guarda alle esplosioni: solo li possono sparire.
func _solidi(tutti := false) -> void:
	for f in _fissi: if tutti or f[1] != null: PhysicsServer3D.body_set_collision_layer(f[0], MONDO if tutti or f[1].visible else 0)


## Il muro in quel punto non c'e piu (Danni.apri_muro). Torna solido a partita nuova.
func apri(v: AABB) -> void:
	for f in _fissi: if f[1] == null and f[2] != Vector3.ZERO and v.grow(0.05).has_point(Vector3(f[2].x, v.get_center().y, f[2].z)): PhysicsServer3D.body_set_collision_layer(f[0], 0)


## L'oggetto ha cambiato forma (o e crollato: null): i pezzi cadono su quella di adesso.
func cambia(nodo: Node3D, mesh: Mesh) -> void:
	for f in _fissi:
		if f[1] != nodo: continue
		PhysicsServer3D.body_set_collision_layer(f[0], MONDO if mesh != null else 0)
		if mesh == null: return
		if not _forme_mesh.has(mesh): _forme_mesh[mesh] = mesh.create_trimesh_shape()
		PhysicsServer3D.body_set_shape(f[0], 0, _forme_mesh[mesh].get_rid()); PhysicsServer3D.body_set_state(f[0], PhysicsServer3D.BODY_STATE_TRANSFORM, nodo.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.40 if _forme_mesh[mesh] is BoxShape3D else 0.0, 0))); return


## Un pezzo nuovo. misura: ingombro in metri; dove: posizione e verso di partenza.
func piastrella(misura: Vector3, colore: Color, dove: Transform3D, vel: Vector3, gira: Vector3) -> void:
	lancia("piastra", misura, colore, dove, vel, gira, "ceramica")

func lancia(forma: String, misura: Vector3, colore: Color, dove: Transform3D, vel: Vector3, gira: Vector3, timbro := "") -> void:
	var d: Dictionary = FORME[forma]; var i: int = _dopo[forma] % d.max; _dopo[forma] += 1; lanciati += 1; var lista: Array = _corpi[forma]; var mm: MultiMesh = _mm[forma]; var c: Dictionary
	if i < lista.size():
		c = lista[i]
		_rilascia(c)
		PhysicsServer3D.free_rid(c.shape)
		PhysicsServer3D.body_clear_shapes(c.rid)
	else:
		c = {forma = forma, rid = PhysicsServer3D.body_create(), mm = mm, i = i}; lista.append(c); PhysicsServer3D.body_set_mode(c.rid, PhysicsServer3D.BODY_MODE_RIGID); PhysicsServer3D.body_set_param(c.rid, PhysicsServer3D.BODY_PARAM_BOUNCE, d.rimbalzo); PhysicsServer3D.body_set_param(c.rid, PhysicsServer3D.BODY_PARAM_FRICTION, d.attrito)
		PhysicsServer3D.body_set_param(c.rid, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, 0.9 if forma != "bossolo" else 2.5); PhysicsServer3D.body_set_param(c.rid, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, 0.12); PhysicsServer3D.body_set_collision_layer(c.rid, PEZZO if d.ombra else 0)
		PhysicsServer3D.body_set_collision_mask(c.rid, MONDO | PEZZO); PhysicsServer3D.body_set_enable_continuous_collision_detection(c.rid, true)   # i pezzi minuti cadono sulle assi, ma tra loro si ignorano
		if TIMBRI.has(forma): PhysicsServer3D.body_set_max_contacts_reported(c.rid, 2)
	c.timbro = TIMBRI.get(forma, "") if timbro.is_empty() else timbro
	_superfici[c.rid] = c.timbro if c.timbro != "" else "sacco"
	c.misura = misura; c.t = 0.0
	if forma in ["coperchio", "bossolo"]: c.shape = PhysicsServer3D.cylinder_shape_create(); PhysicsServer3D.shape_set_data(c.shape, {radius = misura.x / 2, height = misura.y})
	else: c.shape = PhysicsServer3D.box_shape_create(); PhysicsServer3D.shape_set_data(c.shape, (misura / 2).max(Vector3.ONE * 0.008))
	PhysicsServer3D.shape_set_margin(c.shape, 0.004); PhysicsServer3D.body_add_shape(c.rid, c.shape); PhysicsServer3D.body_set_param(c.rid, PhysicsServer3D.BODY_PARAM_MASS, clampf(misura.x * misura.y * misura.z * 900.0, 0.02, 3.0))
	PhysicsServer3D.body_set_state(c.rid, PhysicsServer3D.BODY_STATE_TRANSFORM, dove); PhysicsServer3D.body_set_space(c.rid, get_world_3d().space); _moto(c, vel, gira)
	mm.set_instance_color(i, colore.srgb_to_linear()); mm.visible_instance_count = mini(_dopo[forma], d.max); _posa(c, dove)


func _moto(c: Dictionary, vel: Vector3, gira: Vector3) -> void:
	PhysicsServer3D.body_set_state(c.rid, PhysicsServer3D.BODY_STATE_SLEEPING, false); PhysicsServer3D.body_set_state(c.rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, vel.limit_length(VELOCE)); PhysicsServer3D.body_set_state(c.rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, gira)
	c.t = 0.0; c.vel = vel.limit_length(VELOCE); c.tocco = -1.0; c.girato = false; _svegli[c.rid] = c; set_physics_process(true)


# BE-075. La forma fisica resta nella riserva originaria. Al riciclo
# si torna al disegno collettivo senza creare altri corpi fisici.
const MAX_ORIGINALI := 28
var _originali: Array[Dictionary] = []

func _rilascia(c: Dictionary) -> void:
	if not c.has("visivo"): return
	_originali.erase(c)
	c.visivo.free()
	c.erase("visivo")
	_posa(c,c.dove)

func originale(forma: String, g: Vector3, tinta: Color, t: Transform3D, v: Vector3, giro: Vector3, modello: Mesh, materiale: Material, profilo: Variant) -> void:
	var i: int = _dopo[forma] % FORME[forma].max
	lancia(forma,g,tinta,t,v,giro)
	if _originali.size() >= MAX_ORIGINALI: _rilascia(_originali[0])
	var c: Dictionary = _corpi[forma][i]
	var nodo := MeshInstance3D.new()
	nodo.mesh = modello
	nodo.material_override = materiale
	if profilo != null: nodo.set_instance_shader_parameter("officina",profilo)
	add_child(nodo)
	c.visivo = nodo
	_originali.append(c)
	c.mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.DOWN*20.))
	_posa(c,t)

func _posa(c: Dictionary, t: Transform3D) -> void:
	c.dove = t
	if c.has("visivo"): c.visivo.transform = t
	else: c.mm.set_instance_transform(c.i, Transform3D(t.basis * Basis.from_scale(c.misura), t.origin))


## Esplosione: tutto quello che c'e a terra li intorno riparte, piu forte da vicino. I muri riparano.
func spinta(pos: Vector3, raggio: float, forza: float) -> void:
	_solidi()
	_onda(pos,raggio,forza,false)

# Le ricadute arrivano dalla scena. La verifica degli ostacoli avviene nel passo fisico.
func ricaduta(pos:Vector3) -> void:
	if lanciati==0 or _ricadute.size()>=4: return
	for p in _ricadute:
		if p.distance_squared_to(pos)<0.16: return
	_ricadute.append(pos)
	set_physics_process(true)

static func risposta(forma:String,g:Vector3) -> float:
	var volume:=maxf(0.00001,g.x*g.y*g.z)
	var peso:=clampf(volume*900.0,0.02,3.0)
	var materiale:=1.0
	match forma:
		"sacco","sasso": materiale=0.67
		"scatola","scheggia": materiale=1.14
		"lamiera","coperchio": materiale=1.05
		"bossolo": materiale=0.80
	return clampf(materiale/sqrt(0.63+0.61*peso),0.38,1.30)

func _onda(pos:Vector3,raggio:float,forza:float,bassa:bool) -> void:
	if raggio<=0.0 or forza<=0.0: return
	var spazio:=get_world_3d().direct_space_state
	var da:=pos+Vector3.UP*(0.14 if bassa else 0.30)
	var r2:=raggio*raggio
	for f in _corpi:
		for c in _corpi[f]:
			var p:Vector3=c.dove.origin
			var v:=p-pos
			if v.length_squared()>=r2 or (bassa and absf(v.y)>0.42): continue
			var ray:=PhysicsRayQueryParameters3D.create(da,p+Vector3.UP*0.075,MONDO)
			if not spazio.intersect_ray(ray).is_empty(): continue
			var d:=v.length()
			var risposta_massa:=risposta(f,c.misura)
			var k:=forza*(1.0-d/raggio)*risposta_massa
			if k<0.095: continue
			var via:=Vector3(v.x,0.0,v.z).normalized()
			if via.is_zero_approx(): via=Vector3.RIGHT.rotated(Vector3.UP,float(c.i)*2.4)
			var leva:=via.cross(Vector3.UP)
			var impulso:=(via+Vector3.UP*(0.44 if bassa else 0.68+0.24*v.y/maxf(0.1,d)))*k
			var vel:Vector3=PhysicsServer3D.body_get_state(c.rid,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
			var gira:Vector3=PhysicsServer3D.body_get_state(c.rid,PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)
			var braccio:=clampf(0.54/maxf(c.misura.length(),0.05),0.75,3.3)
			var torsione:=leva*k*braccio+Vector3.UP*(sin(2.4*float(c.i))*k)
			_moto(c,(vel+impulso).limit_length(VELOCE),(gira+torsione).limit_length(24.0))

func _physics_process(dt: float) -> void:
	for centro in _ricadute: _onda(centro,1.85,2.1,true)
	_ricadute.clear()
	_piedi()
	for r: RID in _svegli.keys():
		var c: Dictionary = _svegli[r]; c.t += dt; var t: Transform3D = PhysicsServer3D.body_get_state(r, PhysicsServer3D.BODY_STATE_TRANSFORM); _posa(c, t)
		var v: Vector3 = PhysicsServer3D.body_get_state(r, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); var botta: float = (v - c.vel - Vector3(0, -9.8 * dt, 0)).length(); c.vel = v
		if botta > TOCCO and c.t > c.tocco:
			c.tocco = c.t + 0.09
			materiale_urto = c.timbro
			if materiale_urto != "":
				var stato := PhysicsServer3D.body_get_direct_state(r)
				if stato != null and stato.get_contact_count() > 0:
					superficie_urto = _superfici.get(stato.get_contact_collider(0), "")
				# Il CCD a volte ha gia separato il corpo dal piano.
				if superficie_urto == "" and t.origin.y <= 0.035 + 0.5 * (c.misura as Vector3).length():
					superficie_urto = "muro"
			urto.emit(c.forma, t.origin, botta, c.misura.x if c.forma != "bossolo" else c.misura.y)
			materiale_urto = ""
			superficie_urto = ""
		if c.forma == "coperchio" and not c.girato and c.tocco > 0.0 and t.origin.y < 0.25 and v.length() < 1.2 and (PhysicsServer3D.body_get_state(r, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY) as Vector3).length() > 3.0: c.girato = true; gira.emit(t.origin)
		if c.t > STANCO or t.origin.y < -1.0: PhysicsServer3D.body_set_state(r, PhysicsServer3D.BODY_STATE_SLEEPING, true); _svegli.erase(r)
		elif c.t > 0.2 and PhysicsServer3D.body_get_state(r, PhysicsServer3D.BODY_STATE_SLEEPING): _svegli.erase(r)
	if lanciati == 0: set_physics_process(false)


## I soldati che si vedono sono solidi per i pezzi, e camminando li scansano. Quelli nascosti no: un'asse che si sposta da sola li tradirebbe.
func _piedi() -> void:
	if not gente.is_valid(): return
	var tutti: Array = gente.call(); var via := Vector3(0, -50, 0)
	while _uomini.size() < tutti.size(): _uomini.append([_fisso(_uomo, Transform3D(Basis.IDENTITY, via), null), via]); _fissi.pop_back()
	for i in _uomini.size():
		var p: Node3D = tutti[i] if i < tutti.size() else null; var qui: Vector3 = p.position if p != null and p.visible and p.get("posa") != "morto" else via; var prima: Vector3 = _uomini[i][1]
		if qui.is_equal_approx(prima): continue
		_uomini[i][1] = qui; PhysicsServer3D.body_set_state(_uomini[i][0], PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, qui + Vector3(0, 0.5, 0)))
		if qui == via or qui.distance_to(prima) > 0.5: continue
		var passo := (qui - prima) / get_physics_process_delta_time()
		for f in _corpi: for c in _corpi[f]:
			var v: Vector3 = c.dove.origin - qui
			if absf(v.x) > PASSO or absf(v.z) > PASSO or v.y > 0.6: continue
			var fuori := Vector3(v.x, 0, v.z).normalized(); _moto(c, fuori * randf_range(0.5, 0.9) + passo.limit_length(3.0) * randf_range(0.15, 0.4) + Vector3(0, randf_range(0.2, 0.6), 0), Vector3(randf_range(-4, 4), randf_range(-5, 5), randf_range(-4, 4)))


## C'e qualcosa di rotto sotto i piedi?
func sotto(pos: Vector3) -> bool:
	for f in _corpi: for c in _corpi[f]: if f != "bossolo" and Vector2(c.dove.origin.x - pos.x, c.dove.origin.z - pos.z).length() < 0.4 and c.dove.origin.y - pos.y < 0.3: return true
	return false


# --- come sono fatti

func _tanti(forma: String, m: Mappa) -> MultiMesh:
	var d: Dictionary = FORME[forma]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _mesh(forma); mm.instance_count = d.max; mm.visible_instance_count = 0
	var s := ShaderMaterial.new(); s.shader = preload("res://effetti/pezzi.gdshader"); s.set_shader_parameter("fog_map", m.fog_tex); s.set_shader_parameter("map_size", Vector2(m.dimensione)); s.set_shader_parameter("tipo", d.tipo)
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = s; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d.ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(m.dimensione.x + 2, 5, m.dimensione.y + 2)); add_child(n); return mm


## Forme grandi 1 metro per lato, poi ogni pezzo ha la sua misura. Le facce sono piatte: la luce la calcola lo shader.
static func _mesh(forma: String) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 7
	match forma:
		"asse", "scheggia":   # contorno con le teste spezzate, piu appuntito per le schegge
			var su := PackedVector2Array(); var punte := 5 if forma == "asse" else 3; var fondo := 0.16 if forma == "asse" else 0.42
			for lato in [1, -1]:
				for i in punte: su.append(Vector2(lato * (0.5 - r.randf_range(0.0, fondo) * (1.0 if i % 2 == 0 else 0.15)), lato * lerpf(-0.5, 0.5, i / (punte - 1.0))))
			_estrudi(st, su)
		"coccio": _estrudi(st, PackedVector2Array([Vector2(-0.5, -0.32), Vector2(-0.12, 0.5), Vector2(0.5, 0.14), Vector2(0.20, -0.5)]))   # scheggia di vetro
		"lamiera":            # un quarto di fusto, con i bordi strappati
			var n := 7; var a := []; var b := []
			for i in n: var g := lerpf(-0.75, 0.75, i / (n - 1.0)); var x := sin(g) / sin(0.75) / 2; var y := (cos(g) - cos(0.75)) / (1 - cos(0.75)) - 0.5; a.append(Vector3(x, y, -0.5 + r.randf_range(0, 0.16))); b.append(Vector3(x, y, 0.5 - r.randf_range(0, 0.28)))
			for i in n - 1: for v in [a[i], a[i + 1], b[i], b[i], a[i + 1], b[i + 1]]: st.add_vertex(v)
		"sasso":              # cubo ammaccato
			var v := []
			for i in 8: v.append(Vector3(0.5 if i & 1 else -0.5, 0.5 if i & 2 else -0.5, 0.5 if i & 4 else -0.5) * Vector3(r.randf_range(0.55, 1.0), r.randf_range(0.7, 1.0), r.randf_range(0.55, 1.0)))
			for q in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]: for k in [0, 1, 2, 0, 2, 3]: st.add_vertex(v[q[k]])
		"sacco", "scatola", "piastra":   # scatole con gli spigoli smussati, il sacco gonfio
			var k := {sacco = Vector3(0.43, 0.20, 0.43), scatola = Vector3(0.485, 0.485, 0.485), piastra = Vector3(0.49, 0.45, 0.49)}[forma] as Vector3; var c := PackedVector2Array([Vector2(k.x, 0.5), Vector2(-k.x, 0.5), Vector2(-0.5, k.z), Vector2(-0.5, -k.z), Vector2(-k.x, -0.5), Vector2(k.x, -0.5), Vector2(0.5, -k.z), Vector2(0.5, k.z)])
			var giri := [[k.y, 1.0], [0.5, 0.74 if forma == "sacco" else 0.97]]
			for i in 8:
				var p := c[i]; var q := c[(i + 1) % 8]; var y: float = giri[0][0]; var s: float = giri[1][1]
				for v in [Vector3(p.x, y, p.y), Vector3(q.x, y, q.y), Vector3(p.x, -y, p.y), Vector3(p.x, -y, p.y), Vector3(q.x, y, q.y), Vector3(q.x, -y, q.y)]: st.add_vertex(v)
				for g in [1.0, -1.0]: for v in [Vector3(p.x, y * g, p.y), Vector3(q.x, y * g, q.y), Vector3(p.x * s, 0.5 * g, p.y * s), Vector3(p.x * s, 0.5 * g, p.y * s), Vector3(q.x, y * g, q.y), Vector3(q.x * s, 0.5 * g, q.y * s), Vector3(p.x * s, 0.5 * g, p.y * s), Vector3(q.x * s, 0.5 * g, q.y * s), Vector3(0, 0.5 * g, 0)]: st.add_vertex(v)
		_:                    # coperchio e bossolo: cilindri
			var c := PackedVector2Array(); var n := 16 if forma == "coperchio" else 7
			for i in n: c.append(Vector2.from_angle(-TAU * i / n) * 0.5)
			_estrudi(st, c)
	return st.commit()


static func _estrudi(st: SurfaceTool, c: PackedVector2Array) -> void:
	var tri := Geometry2D.triangulate_polygon(c)
	for y in [0.5, -0.5]: for k in tri: st.add_vertex(Vector3(c[k].x, y, c[k].y))
	for i in c.size():
		var p := c[i]; var q := c[(i + 1) % c.size()]
		for v in [Vector3(p.x, 0.5, p.y), Vector3(q.x, 0.5, q.y), Vector3(p.x, -0.5, p.y), Vector3(p.x, -0.5, p.y), Vector3(q.x, 0.5, q.y), Vector3(q.x, -0.5, q.y)]: st.add_vertex(v)

class_name ViaggioComando
extends Node3D
## La squadra che parte e che torna (richiesta di Nicholas, 28/12/2026): il fuoristrada, la sbarra, chi sale e chi scende. Dura pochi secondi e si salta con un click.
## Al ritorno scende solo chi e uscito vivo: al posto degli altri resta l'elmetto. Tutto segue un orologio solo (t), quindi va uguale su ogni PC. Suoni: strumenti/suoni_comando.py.

signal finito

enum { FERMO, PARTE, TORNA }
const K := 1.25                                        # il mezzo e un po' piu grande che nelle mappe
const SOSTA := Vector3(4.25, 0, 5.4)                   # parcheggiato, muso alla casa
const SOSTA_GRADI := 172.0
const PRONTO := Vector3(4.20, 0, 5.05)                 # girato, muso al cancello
const RUOTE := [Vector3(0.365, 0.225, 0.90), Vector3(-0.365, 0.225, 0.90), Vector3(0.365, 0.225, -0.84), Vector3(-0.365, 0.225, -0.84)]
const RAGGIO := 0.225
## Il primo guida. Poi il cassone, sopra il carico, e l'altro sedile. {dove, gradi, dentro}: in cabina non si vede.
const SEDILI := [{dove = Vector3(-0.22, 0.30, 0.10), gradi = 0.0, dentro = true}, {dove = Vector3(-0.24, 0.80, -0.72), gradi = -14.0, dentro = false}, {dove = Vector3(0.24, 0.80, -0.78), gradi = 30.0, dentro = false}, {dove = Vector3(0.22, 0.30, 0.10), gradi = 0.0, dentro = true}, {dove = Vector3(0.02, 0.94, -1.26), gradi = 186.0, dentro = false}, {dove = Vector3(0.0, 0.80, -0.40), gradi = 6.0, dentro = false}]
const PORTE := [Vector3(-0.95, 0, 0.10), Vector3(-0.95, 0, -0.85), Vector3(0.95, 0, -0.80), Vector3(0.95, 0, 0.10), Vector3(0.05, 0, -2.05), Vector3(-0.95, 0, -1.45)]   # da dove si sale, stesso ordine
const RIENTRO := [3, 2, 4, 1, 0, 5]                       # al ritorno: il sedile di ognuno, dal lato dove poi si mette in fila
const VELOCE := 3.5                                    # passi di corsa al secondo
const CHIUSA := 180.0
const APERTA := 74.0
const PARTENZA := {da = Vector3(2.75, 1.95, 11.9), a = Vector3(3.80, 0.92, 4.9), fov = 35.0, poi = Vector3(2.90, 1.10, 11.2), arriva = 6.0, dura = 6.0}
const RITORNO := {da = Vector3(7.3, 3.5, 13.2), a = Vector3(3.75, 0.70, 4.9), fov = 32.0, poi = Vector3(4.55, 2.55, 12.3), arriva = 3.6, dura = 7.0}

var stato := FERMO
var t := 0.0
var buio := 0.0
var salvi: Array[bool] = []          # al ritorno: chi c'e
var arrivati: Array[bool] = []       # chi e gia al suo posto: la finestra ci scrive sopra il nome
var mezzo := Node3D.new()
var _ruote: Array[Node3D] = []
var _barra := Node3D.new()
var _faro := SpotLight3D.new()
var _alone := MeshInstance3D.new()
var _polvere: CPUParticles3D
var _scarico: CPUParticles3D
var _voce := AudioStreamPlayer.new()
var _elmetti: Array[Node3D] = []
var _tratti: Array = []              # per ognuno: [{t0, t1, da, a, alto}]
var _sedile: Array[int] = []         # quale sedile, -1 se non c'e
var _fatti: Array[Dictionary] = []   # {t, fa}: cosa succede e quando
var _pedine: Array[Pedina] = []
var _guardia: Pedina
var _via := 0.0                      # a che secondo il mezzo si muove o si ferma
var _saltato := -1.0
var _prima := Vector3.ZERO
var _schiera := Callable()           # rimette i soldati al loro posto (comando_scena.gd)


func prepara(uber: Material, pedine: Array[Pedina], guardia: Pedina, schiera: Callable) -> void:
	_pedine = pedine; _guardia = guardia; _schiera = schiera; var pezzi := _smonta(load("res://mappe/modelli/p_pickup_m.res"))
	add_child(mezzo); mezzo.add_child(_pezzo(pezzi[0], uber))
	for i in 4: var r := _pezzo(pezzi[i + 1], uber); r.position = RUOTE[i] * K; mezzo.add_child(r); _ruote.append(r)
	var luce := Vector3(0.335, 0.50, 1.37) * K; _faro.position = luce; _faro.rotation_degrees = Vector3(-7, 180, 0); _faro.light_color = Color(1.0, 0.86, 0.62); _faro.spot_range = 9.0; _faro.spot_angle = 27.0; _faro.spot_attenuation = 0.9; _faro.light_energy = 0.0; _faro.visible = false; mezzo.add_child(_faro)
	var q := QuadMesh.new(); q.size = Vector2(0.62, 0.62); _alone.mesh = q; _alone.position = luce + Vector3(0, 0, 0.04); _alone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := _morbido(Color(1.0, 0.80, 0.50)); m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _alone.material_override = m; mezzo.add_child(_alone)
	_polvere = _nuvola(Color(0.34, 0.29, 0.22, 0.30), 26, 1.5, 0.55); _polvere.position = Vector3(0, 0.12, -1.25); _polvere.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _polvere.emission_box_extents = Vector3(0.55, 0.03, 0.15); mezzo.add_child(_polvere)
	_scarico = _nuvola(Color(0.42, 0.43, 0.46, 0.26), 16, 1.1, 0.26); _scarico.position = Vector3(-0.38, 0.30, -1.76); _scarico.direction = Vector3(0, 0.25, -1); mezzo.add_child(_scarico)
	var s := ComandoMuri.new(); s.costruisci_sbarra(); _barra.position = ComandoMuri.PERNO; _barra.add_child(s); add_child(_barra)
	for i in pedine.size(): var e := _ricordo(uber); e.visible = false; add_child(e); _elmetti.append(e)
	_voce.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"; add_child(_voce); riponi()


# --- pezzi

func _pezzo(m: Mesh, uber: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m; n.material_override = uber; n.scale = Vector3.ONE * K; n.set_instance_shader_parameter("officina", float(Mappa.FINITURE["p_pickup_m"])); return n


## Il modello e un pezzo solo: si staccano le quattro ruote, che cosi girano. [carrozzeria, ruota, ruota, ruota, ruota]
static var _staccati: Array[ArrayMesh] = []
static func _smonta(m: Mesh) -> Array[ArrayMesh]:
	if not _staccati.is_empty(): return _staccati
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var gruppi: Array[PackedInt32Array] = []; gruppi.resize(5)
	for i in range(0, idx.size(), 3):
		var g := 0
		for r in 4:
			var tutti := true
			for k in 3:
				var p: Vector3 = v[idx[i + k]] - RUOTE[r]
				if absf(p.x) > 0.115 or Vector2(p.y, p.z).length() > 0.240: tutti = false; break
			if tutti: g = r + 1; break
		for k in 3: gruppi[g].append(idx[i + k])
	var formato: int = m.surface_get_format(0) & (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE)   # come sono scritti i dati in piu del modello
	for g in 5:
		var b := a.duplicate(); b[Mesh.ARRAY_INDEX] = gruppi[g]; var w := v.duplicate()
		if g > 0: for i in w.size(): w[i] -= RUOTE[g - 1]
		b[Mesh.ARRAY_VERTEX] = w; var n := ArrayMesh.new(); n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, formato); _staccati.append(n)
		if g > 0: n.custom_aabb = AABB(-Vector3.ONE * 0.25, Vector3.ONE * 0.5)
	return _staccati


static func elmetto(zona: int) -> MeshInstance3D:
	var e := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.15; s.height = 0.15; s.is_hemisphere = true; e.mesh = s; e.material_override = ComandoMuri.materiale(ComandoMuri.T.TINTA).duplicate(); (e.material_override as ShaderMaterial).set_shader_parameter("elmetto", 1.0); e.layers = ComandoMuri.strato(zona); return e


## Al posto di chi manca: il fucile piantato a terra con l'elmetto sopra.
static func _ricordo(uber: Material) -> Node3D:
	var n := Node3D.new(); var a := MeshInstance3D.new(); a.mesh = ArmaAddosso.senza_guanti("mulo"); a.material_override = uber; a.layers = ComandoMuri.strato(ComandoMuri.Z.FUORI); var g: AABB = a.mesh.get_meta("ingombro"); var k := 1.02 / g.size.z
	var b := Basis(Vector3.RIGHT, PI / 2 if g.get_center().z > 0.0 else -PI / 2) * Basis.from_scale(Vector3.ONE * k); a.transform = Transform3D(b, Vector3(0, 0.44, 0) - b * g.get_center()); n.add_child(a)
	var e := elmetto(ComandoMuri.Z.FUORI); e.position = Vector3(0, 0.90, 0); e.rotation_degrees = Vector3(7, 0, -6); e.scale = Vector3.ONE * 1.15; n.add_child(e); return n


static var _macchia: GradientTexture2D
static func _morbido(c: Color) -> StandardMaterial3D:
	if _macchia == null: _macchia = GradientTexture2D.new(); _macchia.fill = GradientTexture2D.FILL_RADIAL; _macchia.fill_from = Vector2(0.5, 0.5); _macchia.fill_to = Vector2(0.5, 0.0); _macchia.width = 64; _macchia.height = 64; var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.25, 1.0]); g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)]); _macchia.gradient = g
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = _macchia; m.albedo_color = c; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.vertex_color_use_as_albedo = true; m.disable_receive_shadows = true; return m


## Fumo o polvere: poche macchie morbide che crescono e svaniscono.
static func _nuvola(c: Color, quante: int, vita: float, grande: float) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * grande; var m := _morbido(c); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = m; p.mesh = q; p.amount = quante; p.lifetime = vita; p.emitting = false; p.local_coords = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.direction = Vector3(0, 1, 0); p.spread = 40; p.gravity = Vector3(0, 0.22, 0); p.initial_velocity_min = 0.15; p.initial_velocity_max = 0.5; p.angle_max = 360; p.scale_amount_min = 0.6; p.scale_amount_max = 1.1
	var k := Curve.new(); k.add_point(Vector2(0, 0.35)); k.add_point(Vector2(1, 1.0)); p.scale_amount_curve = k; var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.15, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)]); p.color_ramp = g; return p


# --- regia

func attivo() -> bool: return stato != FERMO
func tutti() -> Array[bool]: var out: Array[bool] = []; out.resize(_pedine.size()); out.fill(true); return out


## Tutto fermo, com'e la base di solito.
func riponi() -> void:
	stato = FERMO; buio = 0.0; _saltato = -1.0; mezzo.visible = true; mezzo.position = SOSTA; mezzo.rotation_degrees = Vector3(0, SOSTA_GRADI, 0); _barra.rotation_degrees.z = APERTA; _luce(0.0); _polvere.emitting = false; _scarico.emitting = false; _voce.stop()
	for e in _elmetti: e.visible = false
	for p in _pedine: p.visible = true; if p.posa == "kneel": p.pose("ready")


func parti() -> void:
	_comincia(PARTE, tutti()); mezzo.position = PRONTO; mezzo.rotation_degrees = Vector3.ZERO; _barra.rotation_degrees.z = CHIUSA; _via = 3.35; _suona("comando_motore_parte", -5.0)
	for i in _pedine.size():
		var da := Vector3([2.55, 3.05, 5.35, 5.85, 4.35, 2.15][i], 0, [2.55, 2.25, 2.30, 2.60, 2.05, 2.05][i]); var porta: Vector3 = mezzo.transform * PORTE[i]; var su: Vector3 = mezzo.transform * SEDILI[i].dove; var k := _corri(i, da, porta, 0.35 + [0.0, 0.55, 0.40, 0.15, 1.10, 1.00][i]); _balza(i, porta, su, k + 0.04, SEDILI[i].dentro)
	_fatti.append({t = 2.05, fa = func() -> void: _guardia.comanda()}); _fatti.append({t = 2.4, fa = func() -> void: _ag_suona("comando_sbarra", -4.0)})
	_fatti.append({t = 1.0, fa = func() -> void: _scarico.emitting = true}); _fatti.append({t = _via + 0.1, fa = func() -> void: _polvere.emitting = true}); passa(0.0)


## quali: per ognuno, se e tornato. Se non torna nessuno il cancello resta vuoto.
func torna(quali: Array[bool]) -> void:
	_comincia(TORNA, quali); mezzo.rotation_degrees = Vector3(0, SOSTA_GRADI, 0); _barra.rotation_degrees.z = APERTA; _via = 2.2; var guida := 4 if quali[4] else (3 if quali[3] else quali.find(true))
	if quali.any(func(si: bool) -> bool: return si):
		_suona("comando_motore_torna", -5.0); _polvere.emitting = true; _scarico.emitting = true; _fatti.append({t = 1.7, fa = func() -> void: _polvere.emitting = false}); _fatti.append({t = 3.35, fa = func() -> void: _scarico.emitting = false})
	else: mezzo.visible = false; _barra.rotation_degrees.z = CHIUSA
	var fermo := Transform3D(Basis(Vector3.UP, deg_to_rad(SOSTA_GRADI)), SOSTA)
	for i in _pedine.size():
		var qui := fila(i)
		if not quali[i]: _sedile[i] = -1; _pedine[i].visible = false; _elmetti[i].position = qui; _elmetti[i].rotation_degrees = Vector3(0, 60.0 + 17.0 * i, 3.0); _elmetti[i].visible = true; continue
		var lato: int = RIENTRO[i]; _sedile[i] = 0 if i == guida else lato; if i == guida and i < 3: lato = 3   # qualcuno deve pur guidare: scende comunque dalla parte giusta
		var giu: Vector3 = fermo * PORTE[lato]; var su: Dictionary = SEDILI[_sedile[i]]; var k: float = 2.4 + [0.75, 0.20, 0.55, 0.0, 0.40, 0.65][i]; _balza(i, fermo * su.dove, giu, k, su.dentro); _corri(i, giu, qui, k + 0.40)
	passa(0.0)


## Dove si mettono in fila tornando: davanti al mezzo, verso di noi. E lo stesso posto di quando si guarda il cortile.
static func fila(i: int) -> Vector3: return Vector3(1.85 + 0.62 * i, 0, 4.25 + 0.22 * i) if i < 3 else Vector3(5.22 + 0.56 * (i - 3), 0, 4.45 + 0.35 * (i - 3))
func posto(i: int) -> Vector3: return fila(i)      # il Covo ha la sua
static func verso(i: int) -> float: return 14.0 - 6.0 * i if i < 3 else -10.0 - 8.0 * (i - 3)


func _comincia(quale: int, quali: Array[bool]) -> void:
	riponi(); stato = quale; t = 0.0; buio = 1.0; salvi = quali.duplicate(); arrivati.clear(); _tratti.clear(); _sedile.clear(); _fatti.clear()
	for i in _pedine.size(): arrivati.append(false); _tratti.append([]); _sedile.append(i)
	for p in _pedine: _strato(p)


func salta() -> void: if stato != FERMO and _saltato < 0.0: _saltato = 0.0


func _ripresa() -> Dictionary: return PARTENZA if stato == PARTE else RITORNO
func camera() -> Dictionary:
	var c := _ripresa(); var k := smoothstep(0.0, 1.0, t / c.arriva); return {da = (c.da as Vector3).lerp(c.poi, k), a = c.a, fov = c.fov}


func passa(dt: float) -> void:
	if stato == FERMO: return
	var prima := t; t += dt; var c := _ripresa()
	for f in _fatti: if f.t > prima and f.t <= t: f.fa.call()
	_guida(dt); for i in _pedine.size(): _muovi(i, prima)
	buio = maxf(1.0 - smoothstep(0.0, 0.45, t), smoothstep(c.dura - 0.85, c.dura - 0.05, t))
	if _saltato >= 0.0: _saltato += dt; buio = maxf(buio, minf(_saltato / 0.22, 1.0))
	if _voce.playing and (t > c.dura - 0.8 or _saltato >= 0.0): _voce.volume_db -= dt * 40.0
	if t >= c.dura or _saltato > 0.26: _fine()


func _fine() -> void: riponi(); buio = 1.0; _schiera.call(); finito.emit()


## Il mezzo: parte piano e accelera; tornando frena fino al suo posto.
func _guida(dt: float) -> void:
	if not mezzo.visible: return
	_prima = mezzo.position; var scossa := 0.0; var beccheggio := 0.0
	if stato == PARTE:
		var k := maxf(t - _via, 0.0); mezzo.position = PRONTO + Vector3(0, 0, 0.95 * k * k); beccheggio = -1.6 * smoothstep(0.0, 0.5, k); scossa = 0.006 if t > 0.92 else (0.010 if t > 0.2 else 0.0)
		_luce(smoothstep(1.05, 1.45, t)); _barra.rotation_degrees.z = lerpf(CHIUSA, APERTA, smoothstep(2.4, 3.55, t))
	else:
		var k := maxf(_via - t, 0.0); mezzo.position = SOSTA + Vector3(0, 0, 1.55 * k * k).rotated(Vector3.UP, deg_to_rad(SOSTA_GRADI - 180.0)); beccheggio = 2.0 * smoothstep(0.5, 0.0, k) * exp(-maxf(t - _via, 0.0) * 5.0); scossa = 0.006 if t < 3.35 else 0.0
		_luce(1.0 - smoothstep(3.3, 3.8, t))
	var corre := _prima.distance_to(mezzo.position); if dt > 0.0: scossa += 0.010 * minf(corre / dt / 3.0, 1.0)
	mezzo.position.y = scossa * sin(t * 61.0) * sin(t * 23.0); mezzo.rotation_degrees.x = beccheggio
	for r in _ruote: r.rotation.x += corre / (RAGGIO * K)


func _luce(k: float) -> void: _faro.visible = k > 0.01; _faro.light_energy = 5.0 * k; _alone.visible = k > 0.01; (_alone.material_override as StandardMaterial3D).albedo_color.a = 0.65 * k


# --- i soldati

func _corri(i: int, da: Vector3, a: Vector3, quando: float) -> float: var fine := quando + da.distance_to(a) / VELOCE; _tratti[i].append({t0 = quando, t1 = fine, da = da, a = a, alto = 0.0}); return fine
func _balza(i: int, da: Vector3, a: Vector3, quando: float, cabina := false) -> void: _tratti[i].append({t0 = quando, t1 = quando + 0.36, da = da, a = a, alto = 0.02 if cabina else 0.22 + maxf(a.y - da.y, 0.0) * 0.12})


func _strato(p: Pedina) -> void:
	p.set_meta("zona", ComandoMuri.Z.FUORI)
	for n: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false): n.layers = ComandoMuri.strato(ComandoMuri.Z.FUORI)


func _gira(p: Pedina, y: float, subito := false) -> void:
	p._yaw_meta = y
	if subito: p._yaw = y; p._orienta()
	elif not is_equal_approx(p._yaw, y): p.set_process(true)


func _muovi(i: int, prima: float) -> void:
	if _sedile[i] < 0: return
	var p := _pedine[i]; var tratti: Array = _tratti[i]; var su: Dictionary = SEDILI[_sedile[i]]; var ora := {}
	for q: Dictionary in tratti: if t >= q.t0: ora = q
	var bordo: bool = (ora.is_empty() and stato == TORNA) or (stato == PARTE and not ora.is_empty() and ora.alto > 0.0 and t >= ora.t1)
	if bordo:
		p.visible = not su.dentro; p.transform = mezzo.transform * Transform3D(Basis(), su.dove); p._corre = false; _gira(p, deg_to_rad(su.gradi), true); if p.posa != "kneel" and not su.dentro: p.pose("kneel")
		if stato == PARTE and prima < ora.t1: _ag_suona("comando_pianale", -8.0)
		return
	p.visible = true; p.basis = Basis(); if p.posa == "kneel": p.pose("ready")
	if ora.is_empty(): p.position = tratti[0].da; _gira(p, atan2(tratti[0].a.x - tratti[0].da.x, tratti[0].a.z - tratti[0].da.z), true); return
	var k := clampf((t - ora.t0) / (ora.t1 - ora.t0), 0.0, 1.0); var vai: Vector3 = ora.a - ora.da
	p.position = ora.da.lerp(ora.a, k) + Vector3(0, ora.alto * 4.0 * k * (1.0 - k), 0)
	if k < 1.0:
		_gira(p, atan2(vai.x, vai.z))
		if ora.alto == 0.0:
			var fase: float = p._fase; p._fase = ora.da.distance_to(p.position) * 0.5 + i * 0.3; p._corre = true; p._attesa = 0.0; p.set_process(true)
			if floorf(fase * 2.0) != floorf(p._fase * 2.0) and i % 2 == 0: _ag_suona("passo_ghiaia_%d" % (1 + randi() % 3), -13.0)
		else: p._corre = false
	else:
		if p._corre: p._attesa = 0.02
		if stato == TORNA and ora == tratti[-1]: arrivati[i] = true; _gira(p, deg_to_rad(verso(i)))
		if ora.alto > 0.0 and prima < ora.t1: _ag_suona("passo_ghiaia_%d" % (1 + randi() % 3), -7.0)


# --- suoni

func _ag_suona(nome: String, db: float) -> void: var ag := get_node_or_null("/root/AudioGioco"); if ag: ag.suona(nome, Vector3.INF, Vector3.INF, db)
func _suona(nome: String, db: float) -> void: _voce.stream = load("res://audio/effetti/%s.ogg" % nome); _voce.volume_db = db; _voce.play()

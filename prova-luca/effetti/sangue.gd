class_name Sangue
extends Node3D
## Il sangue: gocce che volano davvero e macchiano dove arrivano, pozze sotto chi cade, scie di chi e ferito, impronte. Livello "deciso" (Nicholas, 23/12/2026).
## Solo immagini. Chi lo usa (partita.gd) lo chiama soltanto per cio che chi guarda vede: scie e impronte di un nemico nascosto lo svelerebbero.
## Ogni macchia ricorda quali squadre possono vederla. Tutte insieme sono un disegno solo; le gocce in volo un altro. Texture: strumenti/sangue_texture.py

const GRANDI := 140           # pozze e schizzi: le ultime a sparire
const PICCOLE := 2200         # si disegnano prima: una pozza copre le gocce che raggiunge
const VOLO := 300
const PESO := 9.0
const T := {ventaglio = [0, 8], stretto = [1, 9], raggiera = [3, 10], pozze = [2, 4, 5, 6, 7, 11], colate = [12, 13, 14, 15], suole = [16, 17], pioggia = [18, 21], pioggia_dritta = [19, 20], ferme = [28, 31], tonde = [32, 37], oblique = [38, 45], strisci = [46, 51]}   # da ferme in poi: primo e ultimo
## Il colpo secondo l'arma. gocce: in tutta la raffica. apre: quanto si allargano. forte: velocita. schizzo: lunghezza e larghezza di quello che resta a terra.
const ARMA := {
	leggera = {gocce = 70, apre = 0.24, forte = 4.4, schizzo = Vector2(1.35, 1.0), largo = true},
	pesante = {gocce = 92, apre = 0.42, forte = 4.0, schizzo = Vector2(1.35, 1.3), largo = true},
	precisa = {gocce = 78, apre = 0.10, forte = 6.6, schizzo = Vector2(2.15, 1.2), largo = false},
	carabina = {gocce = 58, apre = 0.19, forte = 4.0, schizzo = Vector2(1.10, 0.85), largo = true},
	rosa = {gocce = 120, apre = 0.52, forte = 4.6, schizzo = Vector2(1.55, 1.6), largo = true},
	carrello = {gocce = 60, apre = 0.45, forte = 3.2, schizzo = Vector2(1.0, 0.9), largo = false}}
## Quanto e larga la pozza sotto chi muore, da a, e quanto spesso ne ha altre accanto.
const POZZE := {precisa = {da = 1.15, a = 2.35, altre = 0.30}, pesante = {da = 1.30, a = 2.60, altre = 0.60}, leggera = {da = 0.95, a = 2.10, altre = 0.45}, carabina = {da = 0.75, a = 1.70, altre = 0.35}, rosa = {da = 1.20, a = 2.45, altre = 0.70}, scoppio = {da = 0.85, a = 2.10, altre = 0.70}, sfinito = {da = 1.20, a = 2.20, altre = 0.25}, carrello = {da = 0.90, a = 1.90, altre = 0.45}}
const SGORGA := {precisa = 1.25, pesante = 1.0, leggera = 0.8, carabina = 0.65, rosa = 1.1, scoppio = 0.8, sfinito = 0.35, carrello = 0.7}
const PASSI_SPORCHI := 9
static var attivo := true     # Impostazioni: "Sangue"

var _dopo: Node3D
var mappa: Mappa
var macchie := 0              # fatte in tutto
var ferite := {}              # soldato -> quanto gocciola, da 0 a 1
var suole := {}               # soldato -> passi ancora sporchi
var _mm: MultiMesh
var _vm: MultiMesh
var _mat: ShaderMaterial
var _ora := 0.0
var _ng := 0
var _np := 0
var segni := {}               # macchia -> {p, n, quale, su: oggetto su cui sta}
var _volo: Array = []         # {p, v, da, dura, r, mm}
var _pozze: Array = []        # {p, r, da, dura, chi}
var _sgorghi: Array = []      # ferite che buttano
var _muri: Array[AABB] = []
var _cose: Array = []
var _c := RandomNumberGenerator.new()


func prepara(m: Mappa, danni: Danni) -> void:
	_dopo = danni.ricadute.dopo if danni != null else null
	mappa = m; _c.randomize(); add_to_group("sangue"); _muri = Danni.muri_di(m)
	_cose = danni._cose if danni != null else Danni.cose_di(m)
	_mat = ShaderMaterial.new(); _mat.shader = preload("res://effetti/sangue.gdshader"); _mat.render_priority = -1
	_mat.set_shader_parameter("disegno", preload("res://effetti/texture/sangue.png")); _mat.set_shader_parameter("grana", preload("res://effetti/texture/sangue_grana.png")); _mat.set_shader_parameter("fog_map", m.fog_tex); _mat.set_shader_parameter("map_size", Vector2(m.dimensione))
	_mm = _tanti(Effetti._q(), GRANDI + PICCOLE, _mat, true)
	var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 7; s.rings = 4
	var g := StandardMaterial3D.new(); g.albedo_color = Color(0.26, 0.014, 0.011); g.roughness = 0.18; g.emission_enabled = true; g.emission = Color(0.13, 0.005, 0.004); g.emission_energy_multiplier = 0.6   # in ombra non diventano nere
	_vm = _tanti(s, VOLO, g, false)
	if danni != null: danni.ceduto.connect(func(_n: String, dove: Vector3, _giu: bool) -> void: _cede(dove))
	pulisci(); aggiorna()


func _tanti(mesh: Mesh, n: int, mat: Material, dati: bool) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = dati; mm.mesh = mesh; mm.instance_count = n
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.sorting_offset = 1.0 if dati else 0.0; i.custom_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(mappa.dimensione.x + 2, 5, mappa.dimensione.y + 2)); add_child(i); return mm


## Un varco nel muro: ci si passa, e il sangue che c'era sopra se ne va con lui.
func apri_muro(v: AABB) -> void:
	_muri = Danni.senza(_muri, v)
	for i in segni.keys(): if v.has_point(segni[i].p): _mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)); segni.erase(i)


## Partita nuova.
func pulisci() -> void:
	if _mm == null: return
	_muri = Danni.muri_di(mappa)
	for i in GRANDI + PICCOLE: _mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_ng = 0; _np = 0; macchie = 0; _ora = 0.0; _volo.clear(); _pozze.clear(); _sgorghi.clear(); segni.clear(); ferite.clear(); suole.clear(); _mm.visible_instance_count = 0; _vm.visible_instance_count = 0; set_process(false)


func aggiorna() -> void: visible = attivo


## In due allo stesso computer: ognuno vede solo il sangue che la sua squadra ha visto.
func guarda(squadra: int) -> void:
	if is_instance_valid(_dopo): _dopo.call("guarda", squadra)
	if _mat != null: _mat.set_shader_parameter("chi", 1 << squadra)


# --- cosa succede

## Un proiettile entra. da_dove: dir di chi spara, oppure ZERO se non si vede (allora il sangue cade intorno e non dice da dove arriva). quota: parte della raffica.
func colpo(p: Vector3, dir: Vector3, arma: String, quota: float, forza: float, ultimo: bool, chi: int) -> void:
	if _mm == null: return
	var a: Dictionary = ARMA[arma]; var cieco := dir == Vector3.ZERO; var m := lerpf(0.65, 1.15, clampf(forza, 0.0, 1.0)); var intorno := _vicini(p, 3.2)
	var lato := dir.cross(Vector3.UP).normalized()
	for i in int(a.gocce * quota * m):
		var v: Vector3
		if cieco: var g := _c.randf() * TAU; v = Vector3(cos(g), _c.randf_range(-0.1, 0.7), sin(g)) * _c.randf_range(0.4, 2.2)
		else:
			# le piu veloci restano nel mezzo, le lente si aprono
			var f := pow(_c.randf(), 1.4); v = (dir + lato * _c.randfn(0, a.apre * (1.35 - 0.7 * f)) + Vector3.UP * _c.randfn(0.10, a.apre * 0.75)) * a.forte * lerpf(0.16, 1.0, f)
		_goccia(p + dir * 0.10, v, _raggio(), intorno, chi)
	if not cieco: for i in int(ceilf(5 * quota)): _goccia(p - dir * 0.12, -dir * _c.randf_range(0.5, 2.0) + lato * _c.randfn(0, 0.7) + Vector3.UP * _c.randf_range(0.2, 1.3), _raggio() * 0.8, intorno, chi)   # poco torna verso chi spara
	for i in int(ceilf(3 * quota)): _goccia(p + Vector3(_c.randfn(0, 0.09), -0.1, _c.randfn(0, 0.09)), Vector3(_c.randfn(0, 0.15), 0, _c.randfn(0, 0.15)), _c.randf_range(0.014, 0.022), intorno, chi)
	if not ultimo: return
	if cieco: _grande(Vector3(p.x, mappa.suolo(p), p.z), Vector3.RIGHT.rotated(Vector3.UP, _c.randf() * TAU), _uno(T.raggiera), Vector2(1.0, 1.0) * m, 0.12, 0.8, chi, 0.36); return
	var lungo: float = a.schizzo.x * m * _c.randf_range(0.9, 1.12); var giro := dir.rotated(Vector3.UP, _c.randfn(0, 0.05)); var terra := Vector3(p.x, mappa.suolo(p) + 0.06, p.z)
	var alto := Vector3(p.x, mappa.suolo(p) + Mappa.WALL_H * 0.72, p.z); var muro := Danni.tra(alto, alto + dir * 2.1, intorno[0], intorno[1])
	if not muro.is_empty() and absf(muro.normale.y) < 0.4: _sul_muro(muro, chi)
	var o := Danni.tra(terra, terra + giro * (0.35 + lungo), intorno[0], intorno[1]); var spazio := INF if o.is_empty() else Vector2(o.pos.x - p.x, o.pos.z - p.z).length() - 0.04
	var inizio := minf(0.35, spazio * 0.25); lungo = minf(lungo, spazio - inizio)
	# la nebbia fine arriva piu in la e si posa per ultima
	for i in 3:
		var q := Vector3(p.x, mappa.suolo(p), p.z) + giro * (inizio + lungo * _c.randf_range(0.35, 1.15)) + lato * _c.randfn(0, 0.10 + a.apre * 0.5)
		if q.distance_to(Vector3(p.x, mappa.suolo(p), p.z)) < spazio - 0.2: _piccola(q, Vector3.UP, giro, _uno(T.pioggia_dritta), Vector2.ONE * _c.randf_range(0.42, 0.75), 0.10, 0.75, chi, 0.34)
	if lungo > 0.35: _grande(Vector3(p.x, mappa.suolo(p), p.z) + giro * (inizio + lungo * 0.5), giro, _uno(T.ventaglio if a.largo else T.stretto), Vector2(lungo * 1.04, minf(lungo, 1.45) * a.schizzo.y), 0.16, 0.95, chi, 0.24)


## Schegge, trappole, barili. centro: da dove spinge lo scoppio.
func scoppio(p: Vector3, centro: Vector3, forza: float, chi: int) -> void:
	if _mm == null: return
	var via := Vector3(p.x - centro.x, 0, p.z - centro.z); via = via.normalized() if via.length() > 0.2 else Vector3.ZERO; var intorno := _vicini(p, 3.0); var q := Vector3(p.x, mappa.suolo(p) + 0.75, p.z)
	for i in int(lerpf(34, 62, clampf(forza, 0.0, 1.0))):
		var g := _c.randf() * TAU; _goccia(q, (Vector3(cos(g), 0, sin(g)) * _c.randf_range(0.3, 1.0) + via * 0.9 + Vector3.UP * _c.randf_range(0.0, 0.9)) * _c.randf_range(0.6, 3.4), _raggio(), intorno, chi)
	for i in 4: _piccola(Vector3(p.x, mappa.suolo(p), p.z) + via * 0.3 + Vector3(_c.randfn(0, 0.28), 0, _c.randfn(0, 0.28)), Vector3.UP, Vector3.RIGHT.rotated(Vector3.UP, _c.randf() * TAU), _uno(T.pioggia), Vector2.ONE * _c.randf_range(0.4, 0.7), 0.10, 0.75, chi, 0.2)
	_grande(Vector3(p.x, mappa.suolo(p), p.z) + via * 0.22, Vector3.RIGHT.rotated(Vector3.UP, _c.randf() * TAU), _uno(T.raggiera), Vector2(1.25, 1.25), 0.14, 0.9, chi, 0.05)


## Il corpo tocca terra: da li esce la pozza, e cerca la parte libera. p: dov'e il torso. dietro: verso dove e caduto. tra: fra quanto.
func cade(p: Vector3, dietro: Vector3, tra: float, chi: int, arma := "leggera") -> void:
	if _mm == null: return
	var intorno := _vicini(p, 2.4); var q := Vector3(p.x, mappa.suolo(p), p.z); var m: Dictionary = POZZE[arma]
	for i in 16: var g := _c.randf() * TAU; _goccia(q + Vector3(0, 0.12, 0), Vector3(cos(g) * _c.randf_range(0.4, 1.6), _c.randf_range(0.2, 1.1), sin(g) * _c.randf_range(0.4, 1.6)), _raggio() * 0.9, intorno, chi, tra)
	var r := lerpf(m.da, m.a, pow(_c.randf(), 1.3)); _pozza(q, r, intorno, chi, tra)
	# spesso il sangue trova un'altra strada: una seconda chiazza, piu piccola e piu lenta
	for i in 2:
		if _c.randf() < m.altre: var g := _c.randf() * TAU; _pozza(q + Vector3(cos(g), 0, sin(g)) * r * _c.randf_range(0.34, 0.60), r * _c.randf_range(0.28, 0.62), intorno, chi, tra + _c.randf_range(0.6, 2.4))


var _ultima := -1            # mai due pozze uguali di fila

func _pozza(q: Vector3, r: float, intorno: Array, chi: int, tra: float) -> void:
	var k := _c.randi() % T.pozze.size(); if k == _ultima: k = (k + 1) % T.pozze.size()
	_ultima = k; var c := _libero(q, minf(r * 0.36, 0.62), intorno); var dura := _c.randf_range(3.0, 4.5) + 2.2 * r; var tondo := _c.randf_range(0.72, 1.0)
	_grande(c, Vector3.RIGHT.rotated(Vector3.UP, _c.randf() * TAU), T.pozze[k], Vector2(r * 1.15, r * tondo * 1.1), dura, _c.randf_range(0.86, 1.0), chi, tra + 0.05); _pozze.append({p = c, r = r * 0.32, da = _ora + tra, dura = dura, chi = chi})


## La ferita butta: a fiotti, col battito, sempre piu piano. Chi cade la porta con se, anche per aria.
func sgorga(p: Pedina, arma: String, chi: int) -> void:
	if _mm == null: return
	_sgorghi.append({chi_e = p, morto = p.posa == "morto", prossimo = _ora, fiotto = 0, forza = SGORGA[arma], chi = chi, giro = _c.randf() * TAU, intorno = _vicini(p.position, 2.2)}); set_process(true)


func _butta(g: Dictionary) -> bool:
	var p: Pedina = g.chi_e
	if not is_instance_valid(p) or not p.visible or p.position.y < -0.02: return false
	var c := p.corpo; var cade_ora := c != null and c.morto
	if not g.morto and cade_ora: return false   # e morto intanto: ci pensa l'altra
	if g.morto and not cade_ora: return g.fiotto == 0 and _ora - g.prossimo < 1.0
	var qui := p.position + (c.busto() if c != null else Vector3(0, 0.80, 0)); var f: float = g.forza
	if cade_ora and not c.caduto:   # in caduta lascia una scia
		for i in 2: _goccia(qui, Vector3(_c.randfn(0, 0.5), _c.randf_range(0.1, 1.2), _c.randfn(0, 0.5)) * f, _raggio(), g.intorno, g.chi)
		g.prossimo = _ora + 0.045; return true
	if f < 0.16: return false
	g.fiotto += 1; g.giro += _c.randfn(0, 0.5); var via := Vector3(cos(g.giro), 0, sin(g.giro)); var alto := 1.9 if cade_ora else 0.5
	for i in int(6 + 14 * f): _goccia(qui + Vector3(0, 0.07, 0), (Vector3.UP * alto * _c.randf_range(0.6, 1.1) + via * _c.randf_range(0.2, 0.75) + Vector3(_c.randfn(0, 0.14), 0, _c.randfn(0, 0.14))) * sqrt(f), _raggio() * 1.05, g.intorno, g.chi, _c.randf() * 0.16)
	g.forza = f * 0.74; g.prossimo = _ora + 0.46 + 0.05 * g.fiotto; return true


## Un passo da una casella all'altra. perde: ferita aperta. visto: se no si contano solo i passi.
func passo(id: int, da: Vector3, a: Vector3, perde: bool, visto: bool, chi: int) -> void:
	if _mm == null: return
	var dir := Vector3(a.x - da.x, 0, a.z - da.z)
	if dir.length() < 0.1: return
	dir = dir.normalized(); var lato := dir.cross(Vector3.UP); var f: float = 1.0 if perde else ferite.get(id, 0.0)
	if not visto: ferite[id] = maxf(0.0, f - 0.22); suole[id] = maxi(0, suole.get(id, 0) - 2); return
	if f > 0.05:
		var intorno := _vicini((da + a) / 2, 1.6); var v := dir * (da.distance_to(a) / Pedina.T_CASELLA) * 0.35
		for i in int(roundf(lerpf(2.0, 7.0, f) * _c.randf_range(0.7, 1.3))):
			var t := _c.randf(); var q := da.lerp(a, t) + lato * (0.10 + _c.randfn(0, 0.05)) + Vector3(0, _c.randf_range(0.45, 0.8), 0)
			_goccia(q, v * _c.randf_range(0.4, 1.0) + lato * _c.randfn(0, 0.12), _c.randf_range(0.010, 0.026) * lerpf(0.75, 1.0, f), intorno, chi, t * Pedina.T_CASELLA)
		if not perde: ferite[id] = maxf(0.0, f - 0.22)
	for k in 2:
		var t := 0.20 + 0.5 * k; var q := da.lerp(a, t) + lato * (0.085 if k == 0 else -0.085); q.y = mappa.suolo(q + Vector3(0, 0.3, 0)); var quando := _ora + t * Pedina.T_CASELLA; var dentro := false
		for z in _pozze: if z.chi & chi and quando - z.da > 0.6 and q.distance_to(z.p) < z.r * clampf((quando - z.da) / z.dura * 2.0, 0.4, 1.0) + 0.06: suole[id] = PASSI_SPORCHI; dentro = true
		var n: int = suole.get(id, 0)
		if is_instance_valid(_dopo):
			_dopo.call("passo", q, dir, k, chi, t * Pedina.T_CASELLA, attivo and (n > 0 or dentro), perde)
		if n <= 0 or dentro: continue
		suole[id] = n - 1; _piccola(q, Vector3.UP, dir.rotated(Vector3.UP, _c.randfn(0, 0.06) + (-0.10 if k == 0 else 0.10)), T.suole[k], Vector2(0.31, 0.31), 0.04, clampf(0.12 + 0.88 * float(n) / PASSI_SPORCHI, 0.1, 1.0), chi, t * Pedina.T_CASELLA)


## Fermo e sanguina: qualche goccia ai piedi.
func gocciola(p: Vector3, chi: int) -> void:
	if _mm == null: return
	var intorno := _vicini(p, 1.0)
	for i in 9: _goccia(p + Vector3(_c.randfn(0, 0.10), _c.randf_range(0.5, 0.8), _c.randfn(0, 0.10)), Vector3(_c.randfn(0, 0.2), 0, _c.randfn(0, 0.2)), _c.randf_range(0.012, 0.027), intorno, chi, i * 0.07)


# --- le gocce

func _raggio() -> float: return clampf(0.0068 * exp(_c.randfn(0, 0.62)), 0.0025, 0.030)   # tante piccole, poche grosse
func _uno(q: Array) -> int: return q[_c.randi() % q.size()]
func _fra(q: Array) -> int: return _c.randi_range(q[0], q[1])


## Dove arriva si sa subito: in volo non serve cercare ostacoli a ogni fotogramma.
func _goccia(p: Vector3, v: Vector3, r: float, intorno: Array, chi: int, fra := 0.0) -> void:
	var fine := (v.y + sqrt(v.y * v.y + 2.0 * PESO * maxf(p.y, 0.001))) / PESO; var dove := {}; var prima := p; var t0 := 0.0
	if not intorno[0].is_empty() or not intorno[1].is_empty():
		for k in range(1, 5):
			var t := fine * k / 4.0; var q := p + v * t + Vector3(0, -PESO * t * t / 2, 0); dove = Danni.tra(prima, q, intorno[0], intorno[1])
			if not dove.is_empty(): fine = t0 + (t - t0) * clampf(prima.distance_to(dove.pos) / maxf(prima.distance_to(q), 0.001), 0.0, 1.0); break
			prima = q; t0 = t
	var arriva := v + Vector3(0, -PESO * fine, 0); var n := Vector3.UP; var qui := p + v * fine
	if dove.is_empty(): qui.y = 0.0
	else: qui = dove.pos; n = dove.normale
	if qui.x < 0.0 or qui.z < 0.0 or qui.x > mappa.dimensione.x or qui.z > mappa.dimensione.y: return
	# di striscio si allunga, dall'alto resta tonda: come succede davvero
	var forte := arriva.length(); var taglio := clampf(absf(arriva.dot(n)) / maxf(forte, 0.01), 0.16, 1.0); var largo := r * lerpf(2.6, 4.2, clampf(forte / 6.0, 0.0, 1.0)); var lungo := minf(1.0 / taglio, 5.0); var quale: int; var mis: Vector2
	if lungo < 1.35: quale = _fra(T.ferme if forte < 2.6 else T.tonde); mis = Vector2(largo * 1.5, largo * 1.5)
	elif lungo < 2.9: quale = _fra(T.oblique); mis = Vector2(largo * lungo * 1.55, largo * 1.35)
	else: quale = _fra(T.strisci); mis = Vector2(largo * lungo * 1.55, largo * 1.30)
	_piccola(qui, n, arriva if lungo >= 1.35 else Vector3(_c.randfn(0, 1), _c.randfn(0, 1), _c.randfn(0, 1)), quale, mis, 0.07, 1.0, chi, fra + fine, dove.get("nodo"))
	if _volo.size() < VOLO and forte > 1.0: _volo.append({p = p, v = v, da = _ora + fra, dura = fine, r = r}); set_process(true)


## Muri e oggetti a portata: una goccia non deve guardare tutta la mappa.
func _vicini(p: Vector3, raggio: float) -> Array:
	var b := AABB(Vector3(p.x - raggio, -0.1, p.z - raggio), Vector3(raggio * 2, 5.0, raggio * 2)); var m: Array[AABB] = _muri.filter(func(x: AABB) -> bool: return x.intersects(b)); return [m, _cose.filter(func(x: Array) -> bool: return x[0].visible and x[2].intersects(b))]


## Le scatole contro cui puo cadere un corpo.
func ingombri(p: Vector3) -> Array[AABB]:
	var v := _vicini(p, 1.8); var out: Array[AABB] = v[0].duplicate(); for c in v[1]: out.append(c[2])
	# su un tetto o su una scala nessuno finisce di sotto: il bordo lo trattiene
	var c := Vector2i(floori(p.x), floori(p.z)); var b := mappa.board
	if b.quota(c) > 0: for x in range(-1, 2): for y in range(-1, 2):
		var q := c + Vector2i(x, y)
		if b.quota(q) == b.quota(c): for d in Board.DIRS: if b.quota(q + d) < b.quota(q): out.append(Danni.cordolo(q, d, 1.2))
	return out


# --- le macchie

func _metti(i: int, p: Vector3, n: Vector3, verso: Vector3, quale: int, mis: Vector2, dura: float, piena: float, chi: int, fra: float, su: Variant) -> void:
	var x := verso - n * verso.dot(n); x = x.normalized() if x.length() > 0.001 else (Vector3.RIGHT if absf(n.y) > 0.8 else Vector3.UP.cross(n).normalized())
	_mm.set_instance_transform(i, Transform3D(Basis(x * mis.x, n.cross(x) * mis.y, n), p + n * (0.011 + 0.0012 * (float(i) / (GRANDI + PICCOLE))))); _mm.set_instance_custom_data(i, Color(quale + 64 * chi + (256 if quale not in T.suole and _c.randf() < 0.5 else 0), _ora + fra, dura, piena))
	segni[i] = {p = p, n = n, quale = quale, su = su, mis = mis}
	macchie += 1; _mm.visible_instance_count = PICCOLE + mini(_ng, GRANDI); set_process(true)


func _piccola(p: Vector3, n: Vector3, verso: Vector3, quale: int, mis: Vector2, dura: float, piena: float, chi: int, fra := 0.0, su: Variant = null) -> void:
	_np += 1; _metti((_np - 1) % PICCOLE, p, n, verso, quale, mis, dura, piena, chi, fra, su)


## A terra. Si stringe se di lato c'e un muro.
func _grande(p: Vector3, verso: Vector3, quale: int, mis: Vector2, dura: float, piena: float, chi: int, fra := 0.0) -> void:
	if quale not in T.pozze:
		var intorno := _vicini(p, 1.6); var lato := verso.cross(Vector3.UP).normalized(); var c := p + Vector3(0, 0.06, 0)
		for s: float in [1.0, -1.0]:
			var o := Danni.tra(c, c + lato * s * mis.y * 0.36, intorno[0], intorno[1])
			if not o.is_empty(): mis.y = maxf(0.25, minf(mis.y, c.distance_to(o.pos) / 0.36))
		if quale in T.raggiera: mis = Vector2.ONE * minf(mis.x, mis.y)
	_ng += 1; _metti(PICCOLE + (_ng - 1) % GRANDI, p, Vector3.UP, verso, quale, mis, dura, piena, chi, fra, null)


## Lo schizzo alle spalle: resta dentro il muro e cola con calma.
func _sul_muro(o: Dictionary, chi: int) -> void:
	var n: Vector3 = o.normale; var g := 0.78 * _c.randf_range(0.85, 1.1); var p: Vector3 = o.pos; var alto: float = o.get("su", Mappa.WALL_H); var giu: float = maxf(o.get("giu", 0.0), alto - Mappa.WALL_H * 1.3)
	if o.nodo != null: for c in _cose: if c[0] == o.nodo: alto = c[2].end.y - 0.03; var s: AABB = c[2]; g = minf(g, minf(s.size.y, (s.size.x if absf(n.z) > absf(n.x) else s.size.z)) * 0.9)
	if o.nodo != null: giu = mappa.suolo(p)
	g = minf(g, (alto - giu) * 0.95); p.y = clampf(p.y - g * 0.26, giu + g * 0.44, maxf(giu + g * 0.44, alto - g * 0.44))
	# il bordo deve cadere sulla stessa faccia, non nel vuoto di una porta
	var x := Vector3.UP.cross(n).normalized()
	for s: float in [1.0, -1.0]:
		var q := p + x * s * g * 0.22 + n * 0.1; if Danni.tra(q, q - n * 0.2, _muri, _cose).is_empty(): p -= x * s * g * 0.2
	_piccola(p, n, x, _uno(T.colate), Vector2(g, g), 5.0, 1.0, chi, 0.1, o.nodo)


## Sposta la pozza verso la parte libera.
func _libero(p: Vector3, r: float, intorno: Array) -> Vector3:
	for giro in 2: for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var q := p + Vector3(0, 0.06, 0); var o := Danni.tra(q - d * 0.05, q + d * r, intorno[0], intorno[1])
		if not o.is_empty() and absf(o.normale.dot(d)) > 0.3: p -= d * (r - q.distance_to(o.pos))
	return p


## Un riparo si rompe o si sposta: il sangue che aveva addosso resterebbe in aria.
func _cede(dove: Vector3) -> void:
	for i: int in segni.keys():
		var n: Variant = segni[i].su
		if n == null: continue
		if not is_instance_valid(n) or Vector2(n.position.x - dove.x, n.position.z - dove.z).length() < 0.6: _mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)); segni.erase(i)


func _process(dt: float) -> void:
	_ora += dt; _mat.set_shader_parameter("ora", _ora); var n := 0; var ancora: Array = []
	for g in _sgorghi: if _ora < g.prossimo or _butta(g): ancora.append(g)
	_sgorghi = ancora; var restano: Array = []
	for g in _volo:
		var t: float = _ora - g.da
		if t > g.dura: continue
		restano.append(g)
		if t < 0.0: continue
		var v: Vector3 = g.v + Vector3(0, -PESO * t, 0); var z := v.normalized() if v.length() > 0.05 else Vector3.DOWN; var x := z.cross(Vector3(0.31, 0.93, 0.2)).normalized(); var l: float = g.r * 1.5
		_vm.set_instance_transform(n, Transform3D(Basis(x * l, z.cross(x) * l, z * l * clampf(v.length() * 0.9, 1.0, 5.0)), g.p + g.v * t + Vector3(0, -PESO * t * t / 2, 0))); n += 1
	_volo = restano; _vm.visible_instance_count = n

class_name Pedina
extends Node3D
## Un operatore sul tavolo. Ogni ruolo ha il suo modello (strumenti/ruoli.py), mosso da uno scheletro (scheletro.gd).
## Chi lo usa chiama pose(), face(), step(), rest(), die(): qui si passa da una posa all'altra senza scatti.
const SCALE := 0.70
const STOFFA := preload("res://operatori/soldato.gdshader")   # la mappa ha il suo, mappe/uber.gdshader
const FILES := {Unit.Role.ASSAULT: "assalto", Unit.Role.MEDIC: "medico", Unit.Role.HEAVY: "pesante", Unit.Role.SNIPER: "cecchino", Unit.Role.ENGINEER: "genio", Unit.Role.SCOUT: "esploratore", Unit.Role.HANDLER: "cinofilo", Unit.Role.GRENADIER: "granatiere", Unit.Role.DOG: "cane_robot", Unit.Role.SHADOW: "ombra", Unit.Role.COMMANDER: "comandante", Unit.Role.BREACHER: "guastatore",
	Unit.Role.FIELD_MEDIC: "medico_tattico", Unit.Role.RESCUER: "soccorritore"}
## Il Pesante e un po' piu grosso: si riconosce anche da lontano.
const SIZE := {Unit.Role.HEAVY: 1.08}
const T_CASELLA := 0.24
const COMANDO := [Vector3(0.24, 1.52, 0.16), Vector3(0.20, 1.44, 0.56)]   # dove va la mano sinistra
var _sotto: Material = null    # il materiale vero, mentre e sparita
## Il lanciagranate del Granatiere: non e nel roster. Sta sul dorso (modello lancia_dorso) e lo tira fuori per sparare.
const LANCIA := {nome = "LANCIAGRANATE", classe = Armeria.Classe.POMPA, raffica = [1, 0.12], grosso = 1.9, ferita = "pesante", gesto = "cecchino", suono = "lancia"}
## Quello che si stacca dalla schiena: il lanciagranate, e la cassetta del Medico tattico.
const DORSO := {Unit.Role.GRENADIER: "lancia_dorso", Unit.Role.FIELD_MEDIC: "kit_dorso"}
## Quando partono i colpi dopo pose("aim"): gli stessi tempi di partita.gd, cosi il rinculo cade sul lampo.
const MIRA := 0.35
const SPECIALE := {raffica = [1, 0.12], grosso = 2.4}   # l'arma speciale delle casse: un colpo solo, enorme
var verso := Vector2i.ZERO   # da che parte guarda: serve alla nebbia (partita_vista.gd)
var raffica: Array = [3, 0.09]   # quanti colpi e ogni quanti secondi. Solo scena: il danno lo decide battle.gd
var grosso := 1.0                # vampa e rinculo
var voce: Dictionary             # la sua arma nel roster (carte/armeria.gd)
var speciale := false            # questo colpo e dell'arma speciale
var arma := ArmaInMano.new()
var _dorso: MeshInstance3D   # quello che si stacca dalla schiena (DORSO)
var kit: KitCampo            # il kit a terra: solo il Medico tattico
var _solita := ""               # l'arma da riprendere dopo
var addosso: ArmaAddosso         # la seconda arma, se ne ha due
var unit_id: int
var ruolo := Unit.Role.ASSAULT
var cell: Vector2i
signal a_terra(dove: Vector3)   # il busto tocca il pavimento
signal espelle(quanti: int)      # ha appena aperto l'arma: cadono i bossoli
## Se scende e l'operatore e vivo, accusa il colpo. Se glielo ha gia dato accusa(), basta quello.
var hp := Unit.MAX_HP:
	set(v):
		if v < hp and v > 0 and _vivo() and corpo == null and posa != "morto": _colpito = 1.0; set_process(true)
		hp = v
var fig := MeshInstance3D.new()
var ring := MeshInstance3D.new()
var ossa := Scheletro.new()
var posa := "ready"   # ultima posa chiesta
var _size := SCALE
var _pose := {}
var _ora: Scheletro.Posa     # posa di adesso, senza corsa ne scosse
var _da: Scheletro.Posa
var _a: Scheletro.Posa
var _t := 1.0
var _dur := 0.2
var _yaw := 0.0
var _yaw_meta := 0.0
var corpo: Corpo             # quando c'e, comanda lui (corpo.gd)
var _base := MeshInstance3D.new()
var _quanto := 0.0           # quanto si vede il corpo rispetto alla posa
var _steso: Array[Transform3D] = []   # le ossa a terra, da cui ci si rialza
var _corre := false
var _corsa := 0.0            # quanto si vede la corsa, da 0 a 1
var _fase := 0.0
var _attesa := 0.0
var _colpito := 0.0
var _rinculo := 0.0
var _mira_da := -1.0
var _spari := 0
var _alza := false           # si rialza da terra
var _riposo := "ready"       # posa a cui tornare dopo un gesto
var _gesto: Tween
var _tiene: Node3D          # nastro o cartucce in mano mentre ricarica
var _ric := -1.0             # da quanti secondi ricarica
var _cambia := {}            # il gesto (Ricarica.di)
var _modo := ""              # come si chiama quel gesto
var _lento := 1.0
var _scatto := 0.0           # il carrello che va indietro a ogni colpo
var _pompa := -1.0           # da quanti secondi ha finito di sparare chi deve pompare
var _camere := 0.0           # di quante camere e girato il tamburo del revolver
var _gira_tamburo := 0.0
var _caduta: Tween
var _vita := 0.0             # quanto si vede il respiro, da 0 a 1
var _ore := 0.0              # tempo del respiro, diverso per ognuno

func setup(u: Unit, mat: Material, col: Color) -> void:
	unit_id = u.id; ruolo = u.role; cell = u.cell; position = Mappa.at(cell); _ore = u.id * 7.31
	_size = SCALE * SIZE.get(u.role, 1.0)
	fig.mesh = load("res://operatori/modelli/%s_m.res" % FILES[u.role]); ossa.prepara(fig.mesh.get_meta("giunti")); fig.add_child(ossa); Scheletro.sagoma(fig.mesh, 1)
	fig.skin = ossa.create_skin_from_rest_transforms(); fig.skeleton = fig.get_path_to(ossa)
	if mat is ShaderMaterial: vesti(mat)
	fig.extra_cull_margin = 1.2; fig.material_override = mat; fig.position.y = 0.05; add_child(fig)
	_pose = {ready = Scheletro.riposo(), aim = ossa.mira(), kneel = ossa.ginocchio()}
	_ora = _pose.ready; _a = _ora; _da = _ora; fig.add_child(arma); arma.material_override = mat; prendi(u.arma_nome()); if DORSO.has(ruolo): _appendi(mat)
	var b := _base; var c := CylinderMesh.new(); c.top_radius = 0.36; c.bottom_radius = 0.39; c.height = 0.05; c.radial_segments = 32; b.mesh = c; b.position.y = 0.025
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.33, 0.335, 0.35); bm.roughness = 0.9; bm.metallic_specular = 0.2; b.material_override = bm; add_child(b)
	var t := TorusMesh.new(); t.inner_radius = 0.365; t.outer_radius = 0.41; t.rings = 32; t.ring_segments = 6; ring.mesh = t; ring.position.y = 0.03; ring.scale.y = 0.6; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.material_override = glow(col, 1.6); add_child(ring)
	face(Vector2i(1, 0) if u.team == 0 else Vector2i(-1, 0)); _yaw = _yaw_meta; _orienta(); set_process(false)

## Dal materiale della mappa a quello degli operatori, col filo scuro intorno (uno solo per squadra).
static func vesti(m: ShaderMaterial) -> void:
	if m.shader == STOFFA: return
	m.shader = STOFFA; m.set_shader_parameter("ossa", 1.0); var filo := ShaderMaterial.new(); filo.shader = preload("res://operatori/contorno.gdshader"); filo.render_priority = m.render_priority
	for k in ["fog_on", "fog_map", "map_size"]: var v: Variant = m.get_shader_parameter(k); if v != null: filo.set_shader_parameter(k, v)
	m.next_pass = filo

static func glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c.r * e, c.g * e, c.b * e); return m

func _vivo() -> bool: return is_inside_tree() and is_visible_in_tree() and _ora != null

## p: "ready", "aim" o "kneel" (accetta anche i vecchi nomi con _m)
func pose(p: String) -> void:
	var da_terra := posa == "morto" and corpo != null and _vivo()
	if posa == "morto": _base.scale = Vector3.ONE; _base.visible = true
	if da_terra: _steso.clear(); for i in ossa.get_bone_count(): _steso.append(ossa.get_bone_pose(i))
	if posa == "morto" or p.trim_suffix("_m") != "ready": corpo = corpo if corpo != null and not corpo.morto else null
	_ferma_gesto(); posa = p.trim_suffix("_m"); _corre = false; _alza = da_terra
	_mira_da = 0.0 if posa == "aim" else -1.0; _spari = 0
	if da_terra:   # prima in ginocchio, poi su
		_ora = _pose.kneel; _vai(_pose.kneel, 0.5); var fine: Scheletro.Posa = _pose[posa]
		_gesto = create_tween(); _gesto.tween_interval(0.52); _gesto.tween_callback(func() -> void: _alza = false; _vai(fine, 0.25)); return
	_vai(_pose[posa], {ready = 0.22, aim = 0.2, kneel = 0.28, kit = 0.28}[posa])

func _ferma_gesto() -> void:
	if _gesto != null: _gesto.kill(); _gesto = null
	if is_instance_valid(_tiene): _tiene.queue_free()
	_alza = false; _ric = -1.0; _pompa = -1.0; ossa.a_posto()

## Una sequenza di pose [posa, quanto ci mette, quanto resta], poi torna a riposo.
func _fai(passi: Array) -> void:
	if not _vivo() or posa == "morto": return
	_ferma_gesto(); posa = "gesto"; _corre = false; _mira_da = -1.0; _gesto = create_tween()
	for q in passi: _gesto.tween_callback(_vai.bind(q[0], q[1])); _gesto.tween_interval(q[1] + q[2])
	_gesto.tween_callback(func() -> void: _gesto = null; pose(_riposo))

const RILASCIO := 0.40   # da lancia() a quando la mano si apre
func lancia() -> void: _fai([[Scheletro.lancio(0), 0.24, 0.05], [Scheletro.lancio(1), 0.11, 0.0], [Scheletro.lancio(2), 0.12, 0.22]])
const AFFONDO := 0.30    # da accoltella() a quando la lama arriva
func accoltella() -> void:
	_fai([[Scheletro.affondo(0), 0.18, 0.03], [Scheletro.affondo(1), 0.09, 0.14], [Scheletro.affondo(0), 0.16, 0.0]])
	if _gesto == null: return                # chi colpisce dal buio non si vede: niente gesto e niente lama
	var l := ossa.lama(); _gesto.finished.connect(l.queue_free); l.create_tween().tween_callback(l.queue_free).set_delay(1.5)

## Un'altra arma del roster in mano.
func prendi(quale: String) -> void:
	voce = Armeria.ARMI[quale]; arma.impugna(quale, ossa, voce.classe == Armeria.Classe.PISTOLA); arma.nastro(quale == "orso" and ruolo == Unit.Role.HEAVY); impugna(false); ossa.applica(_ora)

## La seconda arma: sulla schiena o nella fondina. Vuoto = non ne ha.
func porta(quale: String) -> void:
	if quale == (addosso.nome if addosso != null else ""): return
	if quale == "": addosso.queue_free(); addosso = null; return
	if addosso == null: addosso = ArmaAddosso.new(); ossa.add_child(addosso)
	addosso.appendi(quale, ruolo, ossa, arma.material_override)

## Mette via quella che ha in mano e tira fuori l'altra. cambio: quando la vecchia sparisce e compare la nuova.
const CAMBIO := 0.20
func scambia(quale: String, via: String) -> void:
	if not _vivo() or posa == "morto": prendi(quale); porta(via); return
	_fai([[ossa.ripone(_pose[_riposo]), 0.18, 0.04], [ossa.ripone(_pose[_riposo]), 0.01, 0.02]])
	_gesto.parallel().tween_callback(func() -> void: prendi(quale); porta(via)).set_delay(CAMBIO)

func _appendi(mat: Material) -> void:
	_dorso = MeshInstance3D.new(); _dorso.mesh = load("res://operatori/modelli/%s_m.res" % DORSO[ruolo]); fig.add_child(_dorso)
	_dorso.skin = ossa.create_skin_from_rest_transforms(); _dorso.skeleton = _dorso.get_path_to(ossa); _dorso.material_override = mat; _dorso.extra_cull_margin = 1.2
	if ruolo == Unit.Role.FIELD_MEDIC: kit = KitCampo.new(mat); add_child(kit); _pose.kit = ossa.sul_kit(0.0)

## L'Ombra sparita: del soldato resta il contorno (ombra.gdshader). Il suo materiale torna com'era.
func velo(si: bool, squadra: Color) -> void:
	if si == (_sotto != null): return
	if si:
		var v := ShaderMaterial.new(); v.shader = load("res://operatori/ombra.gdshader"); v.set_shader_parameter("team", squadra); _sotto = fig.material_override; fig.material_override = v; arma.material_override = v
	else: fig.material_override = _sotto; arma.material_override = _sotto; _sotto = null
	fig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if si else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; arma.cast_shadow = fig.cast_shadow
	if addosso != null: addosso.materiale(arma.material_override, arma.cast_shadow)

## Un braccio avanti: "tocca a te".
func comanda() -> void: _fai([[ossa.cambio(_pose[_riposo], COMANDO[0]), 0.22, 0.10], [ossa.cambio(_pose[_riposo], COMANDO[1]), 0.16, 0.34]])

## Il lanciagranate passa dal dorso alle mani, e poi torna l'arma di prima.
func lanciagranate(si: bool) -> void:
	if ruolo != Unit.Role.GRENADIER or _dorso == null or si != _dorso.visible: return
	_dorso.visible = not si
	if not si: prendi(_solita); return
	_solita = arma.nome; voce = LANCIA; arma.impugna("lancia", ossa); impugna(false); ossa.applica(_ora)

func impugna(la_speciale: bool) -> void: speciale = la_speciale; var v: Dictionary = SPECIALE if speciale else voce; raffica = v.raffica; grosso = v.grosso

## Cambia il caricatore, le cartucce, il nastro: ogni arma a modo suo (ricarica.gd).
func ricarica() -> void:
	var modo: String = "speciale" if speciale else voce.gesto; var lento: float = 1.0 if speciale else voce.get("lento", 1.0); var q := Ricarica.di(modo, arma.punti); var passi: Array = []; var t := 0.0
	for s: Array in q.mani: passi.append([ossa.cambio(_pose[_riposo], s[2], s[1] == Ricarica.DES, s[3] if s.size() > 3 else Vector3.ZERO), (s[0] - t) * lento, 0.0]); t = s[0]
	_fai(passi)
	if posa != "gesto": return
	if q.has("carica"): ossa.impugna_caricatore(ossa.cambio(_pose[_riposo], arma.punti[ArmaInMano.CARICA])); ossa.applica(_ora)
	_ric = 0.0; _cambia = q; _modo = modo; _lento = lento; _tiene = null

## Mentre ricarica e mentre spara: dove stanno adesso caricatore, carrello, pompa, tamburo.
func _pezzi(dt: float) -> void:
	var gesto: String = voce.gesto
	if _ric >= 0.0:
		var prima := _ric / _lento; _ric += dt; var t := _ric / _lento
		if _cambia.has("espelle") and prima < _cambia.espelle[0] and t >= _cambia.espelle[0]: espelle.emit(_cambia.espelle[1])
		if _cambia.has("carica"):
			var e: Array = _cambia.carica; var ora: int = Scheletro.AL_POSTO if t < (e[0] if e[0] >= 0.0 else e[1]) or t >= e[3] else Scheletro.IN_MANO if t < e[1] or t >= e[2] else Scheletro.CADE
			if ora == Scheletro.CADE and ossa.caricatore != ora: ossa.molla_caricatore()
			ossa.caricatore = ora; ossa.caduto_da += dt
		if _cambia.has("tiene"):
			var c: Array = _cambia.tiene; var si: bool = (t >= c[1] and t < c[2]) or (c.size() > 3 and t >= c[3] and t < c[4])
			if si and not is_instance_valid(_tiene): _tiene = ossa.in_mano(c[0])
			if is_instance_valid(_tiene): _tiene.visible = si
		ossa.segue = _cambia.has("segue") and t >= _cambia.segue
		ossa.pezzi[int(_modo != "tamburo")] = Ricarica.pezzo(_modo, arma.punti, Ricarica.quanto(_cambia.scorre, t))
		return
	if _pompa >= 0.0:   # su e giu con la mano sinistra
		if _pompa < 0.36 and _pompa + dt >= 0.36: espelle.emit(1)
		_pompa += dt; ossa.segue = true; ossa.pezzi[1] = Ricarica.pezzo(gesto, arma.punti, Ricarica.quanto(POMPA, _pompa))
		if _pompa > POMPA[-1][0]: _pompa = -1.0; ossa.a_posto()
	elif _scatto > 0.0:
		_scatto = maxf(0.0, _scatto - dt / 0.085)
		if gesto not in FERME: ossa.pezzi[1] = Ricarica.pezzo(gesto, arma.punti, sin(minf(1.0, _scatto) * PI) if _scatto > 0.0 else 0.0)
	if _gira_tamburo != _camere: _gira_tamburo = move_toward(_gira_tamburo, _camere, dt / 0.07)
	if gesto == "tamburo": ossa.pezzi[0] = Ricarica.camere(arma.punti, _gira_tamburo)

const FERME := ["cecchino", "pompa", "doppietta", "tamburo", "pesante"]   # a ogni colpo non si vede scorrere niente
const POMPA := [[0.26, 0], [0.38, 1], [0.44, 1], [0.56, 0]]               # dopo l'ultimo colpo. Gli stessi tempi del suono

## Da dove escono la vampa e i bossoli, nel mondo. da_sola: il bossolo esce a ogni colpo; dalle altre quando il soldato le apre (espelle).
func bocca() -> Vector3: return arma.bocca()
func testa() -> float: return 1.55   # a che altezza stanno il nome e la vita
func espulsione() -> Vector3: return arma.espulsione()
func da_sola() -> bool: return speciale or voce.gesto not in ["cecchino", "pompa", "doppietta", "tamburo"]
func a_pallini() -> bool: return voce.classe == Armeria.Classe.POMPA and not speciale
## Come colpisce chi la prende (Corpo.MODI).
func ferita() -> String: return "pesante" if speciale else voce.ferita
func suono() -> String: return SuoniArmi.SPECIALE if speciale else voce.suono

func fruga() -> void: _fai([[ossa.chino(0.2, 0), 0.24, 0.0], [ossa.chino(0.5, -1), 0.14, 0.0], [ossa.chino(0.4, 1), 0.16, 0.0], [ossa.chino(0.6, -0.6), 0.14, 0.0], [ossa.chino(0.2, 0.3), 0.14, 0.08]])
## Una posa decisa da fuori, fotogramma per fotogramma (piede_di_porco.gd). Finisce con pose().
func metti(p: Scheletro.Posa) -> void:
	if not _vivo() or posa == "morto": return
	_ferma_gesto(); posa = "gesto"; _corre = false; _mira_da = -1.0; _ora = p; _da = p; _a = p; _t = 1.0; ossa.applica(p)
func soccorre() -> void:
	if kit != null and kit.aperto(): _fai([[ossa.sul_kit(1.0), 0.18, 0.05], [ossa.sul_kit(-1.0), 0.20, 0.05], [ossa.sul_kit(0.6), 0.16, 0.08]]); return
	_fai([[ossa.chino(0.9, 0), 0.24, 0.05], [ossa.chino(1.0, 0.7), 0.15, 0.0], [ossa.chino(0.9, -0.5), 0.15, 0.0], [ossa.chino(1.0, 0.5), 0.15, 0.1]])
func esulta() -> void:
	var p: Array = []; var ritardo := 0.05 * (unit_id * 3 % 5)
	for k in 3: p.append_array([[Scheletro.esulta(0), 0.16 + (ritardo if k == 0 else 0.0), 0.0], [Scheletro.esulta(1), 0.15, 0.17]])
	_fai(p)

func _vai(p: Scheletro.Posa, dur: float) -> void:
	_da = _ora; _a = p; _t = 0.0 if _vivo() else 1.0; _dur = dur; set_process(true)
	if _t == 1.0: _corsa = 0.0; _passo(0.0)

func face(d: Vector2i) -> void:
	_yaw_meta = atan2(d.x, d.y); verso = d
	if posa == "morto": return   # chi e a terra resta com'e finche non si rialza
	if not _vivo(): _yaw = _yaw_meta
	_orienta(); set_process(true)

func _orienta() -> void: fig.basis = Basis(Vector3.UP, _yaw).scaled(Vector3.ONE * _size)

var in_ginocchio := false      # tiene aperto il punto di stabilizzazione (partita_soccorso.gd)
## A riposo: in ginocchio se accanto c'e un riparo, altrimenti in piedi.
func rest(board: Board) -> void:
	_riposo = "kneel" if in_ginocchio or Board.DIRS.any(func(d: Vector2i) -> bool: return board.is_crate(cell + d) and board.in_bounds(cell + d)) else "ready"
	if kit != null: _posto_del_kit(board)
	pose(_riposo)

## Il kit aperto si mette dove c'e posto davanti: meglio verso un compagno o il vuoto che contro un muro.
func _posto_del_kit(board: Board) -> void:
	if not in_ginocchio: _chiude(); return
	_riposo = "kit"
	if kit.aperto(): face(kit.verso); return
	_pose.kit = ossa.sul_kit(0.0); _verso_libero(board); kit.apri(verso, true); _dorso.visible = false

func _verso_libero(board: Board) -> void:
	var bene := Board.DIRS.filter(func(d: Vector2i) -> bool: return board.in_bounds(cell + d) and board.is_walkable(cell + d) and not (board is TavolaCarte and (board as TavolaCarte).has_wall(cell, cell + d)))
	if verso not in bene and not bene.is_empty(): face(bene[0])

## Prende la cassetta dalla schiena, la posa e la apre. Dura KitCampo.PRONTO.
func apre_kit(board: Board) -> void:
	if kit == null or not _vivo(): return
	_pose.kit = ossa.sul_kit(0.0); _verso_libero(board); _fai([[ossa.chinato(0.56, 8.0, Vector3(0.17, 1.02, -0.02), Vector3(-0.17, 1.02, -0.02)), 0.26, 0.04], [ossa.chinato(0.56, 14.0, Vector3(0.12, 0.62, 0.40), Vector3(-0.16, 0.62, 0.40)), 0.10, 0.0],
		[ossa.sul_kit(0.0), 0.20, 0.08], [ossa.sul_kit(1.0), 0.18, 0.05], [ossa.sul_kit(-0.8), 0.18, 0.04]])
	if _gesto == null: return
	kit.apri(verso, false); _riposo = "kit"; _dorso.visible = true
	kit.create_tween().tween_callback(func() -> void: if kit.is_inside_tree() and in_ginocchio: _dorso.visible = false).set_delay(KitCampo.IN_MANO)

func _chiude() -> void:
	if kit == null: return
	if kit.aperto() and _vivo() and posa != "morto": kit.create_tween().tween_callback(func() -> void: _dorso.visible = not in_ginocchio).set_delay(0.30)
	else: _dorso.visible = true
	kit.chiudi(not _vivo() or posa == "morto")

func step(to: Vector2i, animate: bool) -> void:
	if to != cell: face(to - cell)
	cell = to
	if not animate: position = Mappa.at(to); return
	if posa != "ready": pose("ready")
	_corre = true; _attesa = 0.0; set_process(true); var from := position; var end := Mappa.at(to); var f0 := _fase
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: position = from.lerp(end, t); _fase = f0 + t * 0.5, 0.0, 1.0, T_CASELLA)
	await tw.finished
	_attesa = 0.08   # se non arriva subito un altro passo, si ferma

# --- quando comanda il corpo (corpo.gd)

## Un proiettile o una scheggia arriva e il soldato lo sente. dir: verso cui viaggia; ZERO se non si deve sapere da dove.
func accusa(dir: Vector3, arma: String, ostacoli: Array[AABB]) -> void:
	if not _vivo() or posa == "morto" or _alza: return
	if corpo == null: _nasce(ostacoli)
	corpo.colpo(_o_indietro(dir), arma); _colpito = 0.0; set_process(true)

func _o_indietro(dir: Vector3) -> Vector3: return dir if dir != Vector3.ZERO else Vector3(-sin(_yaw), 0, -cos(_yaw))

func _nasce(ostacoli: Array[AABB]) -> void:
	var miei: Array[AABB] = []; for b in ostacoli: miei.append(AABB(b.position - position, b.size))
	corpo = Corpo.new(_sul_tavolo(ossa.punti()), ossa.punti_a_riposo(), _size, miei); corpo.sagoma = Scheletro.sagoma(fig.mesh, 1); corpo.canna = arma.lunga(); corpo.arma_su = Basis(Vector3.UP, _yaw) * ossa.arma_su(); _quanto = 1.0

func _sul_tavolo(p: PackedVector3Array) -> PackedVector3Array: return Transform3D(fig.basis, fig.position) * p

func _corpo_fa(dt: float) -> void:
	if corpo == null: set_process(false); return
	if not corpo.morto: corpo.mira = _sul_tavolo(ossa.punti())
	var prima := corpo.caduto; var da: Array[Transform3D] = []
	if not corpo.morto: for i in ossa.get_bone_count(): da.append(ossa.get_bone_pose(i))
	var p := corpo.avanza(dt); var mollate: Array[float] = []
	if corpo.morto: for m: float in corpo._molla: mollate.append(smoothstep(0.0, 0.16, corpo.tempo - m))
	ossa.da_punti(Transform3D(fig.basis, fig.position).affine_inverse() * p, Basis(Vector3.UP, -_yaw) * corpo.arma_su, mollate)
	if corpo.morto:
		_base.scale = Vector3.ONE * maxf(0.01, 1.0 - corpo.tempo / 0.3); _base.visible = corpo.tempo < 0.3 and corpo.in_volo == 0.0
		if corpo.caduto and not prima: a_terra.emit(position + corpo.busto() * Vector3(1, 0, 1))
		if corpo.fermo: set_process(false)
		return
	# vivo: quando i muscoli hanno ripreso, si torna alla posa senza scatti
	if corpo.tempo > corpo._ripresa: _quanto = move_toward(_quanto, 0.0, dt / 0.22)
	else: _quanto = 1.0
	if _quanto < 1.0: for i in ossa.get_bone_count(): _verso(i, da[i], 1.0 - smoothstep(0, 1, _quanto))
	if _quanto <= 0.0: corpo = null

func _verso(i: int, t: Transform3D, k: float) -> void:
	ossa.set_bone_pose_position(i, ossa.get_bone_pose_position(i).lerp(t.origin, k)); ossa.set_bone_pose_rotation(i, ossa.get_bone_pose_rotation(i).slerp(t.basis.get_rotation_quaternion(), k))

## Muore. arma e dir: cosa l'ha colpito e verso dove viaggiava (Corpo.MODI). resta: secondi a terra. affonda: poi sparisce; se no resta li, da rianimare.
func die(resta := 0.95, arma := "sfinito", dir := Vector3.ZERO, ostacoli: Array[AABB] = [], affonda := true) -> void:
	_muore(arma, dir, ostacoli)
	var tw := create_tween(); _caduta = tw; tw.tween_interval(1.15 + resta)
	if affonda: tw.tween_property(self, "position:y", -0.5, 0.5)
	await tw.finished
	if affonda: visible = false

func _muore(arma: String, dir: Vector3, ostacoli: Array[AABB]) -> void:
	_ferma_gesto(); ring.visible = false; posa = "morto"; _chiude(); _corre = false; _corsa = 0.0; _mira_da = -1.0; _rinculo = 0.0
	if corpo == null or corpo.morto: _nasce(ostacoli)
	corpo.muori(_o_indietro(dir), arma); set_process(true)

## Gia a terra: per chi e caduto senza che nessuno guardasse. Chi e gia steso resta com'e.
func steso(ostacoli: Array[AABB]) -> void:
	ring.visible = false
	if corpo == null or not corpo.morto: _muore("sfinito", Vector3.ZERO, ostacoli)
	if not corpo.fermo and not _cadendo(): corpo.fino_in_fondo(); _corpo_fa(0.0)

func _cadendo() -> bool: return _caduta != null and _caduta.is_running()

## La caduta finisce subito. Se restasse a meta, piu tardi farebbe sparire un corpo che si puo rianimare.
func fine_caduta() -> void: if _cadendo(): _caduta.custom_step(60.0)

func _process(dt: float) -> void: _passo(dt)

func _passo(dt: float) -> void:
	_t = minf(1.0, _t + dt / _dur); var s := _t * _t * (3 - 2 * _t)
	_ora = Scheletro.Posa.mix(_da, _a, s)
	if _corre and _attesa > 0:
		_attesa -= dt
		if _attesa <= 0: _corre = false
	_corsa = move_toward(_corsa, 1.0 if _corre else 0.0, dt / 0.11)
	if posa == "morto": _corpo_fa(dt); return
	if not _alza: _yaw = rotate_toward(_yaw, _yaw_meta, dt * 14.0)   # prima si alza, poi si gira
	_orienta()
	if _mira_da >= 0:
		_mira_da += dt
		while _spari < raffica[0] and _mira_da >= MIRA + _spari * raffica[1]: _spari += 1; _rinculo = grosso; _scatto = 1.0; _camere += 1.0
		if _spari == raffica[0]: _mira_da = -1.0; _pompa = 0.0 if voce.gesto == "pompa" and not speciale else -1.0
	var p := _ora
	if _corsa > 0: p = Scheletro.Posa.mix(p, Scheletro.corsa(_fase), smoothstep(0, 1, _corsa))
	if _rinculo > 0 or _colpito > 0:
		if p == _ora: p = Scheletro.Posa.mix(p, p, 0.0)
		p.arma.z -= 0.035 * _rinculo; p.arma_q = p.arma_q * Scheletro.giro(-3.0 * _rinculo); p.chs_q = p.chs_q * Scheletro.giro(-3.0 * _rinculo)
		var c := sin(_colpito * PI) * _colpito * 1.6
		p.chs_q = p.chs_q * Scheletro.giro(-17 * c, 14 * c, 6 * c); p.head_q = p.head_q * Scheletro.giro(-12 * c, 8 * c); p.pel += Vector3(0, -0.05, -0.05) * c
		_rinculo = maxf(0, _rinculo - dt / 0.12); _colpito = maxf(0, _colpito - dt / 0.38)
	_vita = move_toward(_vita, 0.0, dt / 0.15)
	if _vita > 0: _ore += dt; p = _vivi(p)
	if _ric >= 0 or _pompa >= 0 or _scatto > 0 or _gira_tamburo != _camere: _pezzi(dt)
	ossa.applica(p)
	if _alza: for i in ossa.get_bone_count(): _verso(i, _steso[i], 1.0 - s)
	if corpo != null: _corpo_fa(dt)
	# da fermo non costa niente
	if _t >= 1 and not _corre and _corsa == 0 and _rinculo == 0 and _colpito == 0 and _mira_da < 0 and _ric < 0 and _pompa < 0 and _scatto == 0 and _gira_tamburo == _camere and corpo == null and is_equal_approx(_yaw, _yaw_meta): set_process(false)

# --- vivo anche da fermo

## Chi muove la scena la chiama ogni tanto (partita.gd): da sola la pedina ferma non costa niente.
func respira(dt: float) -> void:
	if is_processing() or posa not in ["ready", "kneel", "kit"] or not _vivo(): return
	_ore += dt; _vita = minf(1.0, _vita + dt / 0.6); ossa.applica(_vivi(_ora))

## Numero a caso ma sempre uguale per lo stesso istante e la stessa pedina.
func _caso(k: int) -> float: return float(hash(k * 31 + unit_id * 1009) % 1000) / 999.0

## Dove guarda: ogni tanto gira la testa, si ferma, torna avanti.
func _sguardo(k: int) -> float: return 0.0 if _caso(k) < 0.25 else lerpf(-60, 60, _caso(k + 5000))

func _vivi(b: Scheletro.Posa) -> Scheletro.Posa:
	var p := Scheletro.Posa.mix(b, b, 0.0); var v := smoothstep(0, 1, _vita); var f := 1.0 if posa == "ready" else 0.45 if posa == "kneel" else 0.12
	var fiato := sin(_ore * TAU / 3.4); var peso := sin(_ore * TAU / 9.7 + unit_id) * f
	var u := _ore / 2.9; var k := floori(u); var occhi := lerpf(_sguardo(k - 1), _sguardo(k), smoothstep(0, 1, minf(1, (u - k) * 4.5)))
	p.pel += Vector3(0.04 * peso, 0.007 * fiato - 0.012 * absf(peso), 0) * v; p.pel_q = p.pel_q * Scheletro.giro(0, 0, -2.2 * peso * v)
	p.chs_q = p.chs_q * Scheletro.giro(-2.3 * fiato * v, 0.22 * occhi * f * v, 2.0 * peso * v); p.head_q = p.head_q * Scheletro.giro(1.2 * fiato * v, 0.8 * occhi * v)
	p.arma.y += 0.008 * fiato * v
	if posa == "kit":   # non sta mai fermo: le mani cercano, prendono, sistemano
		var a := sin(_ore * 1.9); var b2 := sin(_ore * 1.27 + 1.1); p.mano += Vector3(0.045 * a, 0.035 * maxf(0.0, b2), 0.02 * b2) * v; p.destra += Vector3(0.03 * b2, 0.04 * maxf(0.0, -a), 0.03 * a) * v
	return p

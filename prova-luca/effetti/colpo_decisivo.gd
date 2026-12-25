class_name ColpoDecisivo
extends Node
## Il colpo decisivo: la vista scende accanto a chi cade, il tempo rallenta, poi si torna al tavolo. Un clic salta.
## Usa una camera sua e non tocca quella del gioco. Il tempo torna normale sempre: alla fine, saltando, ricominciando, uscendo.
## Chi lo chiama (partita.gd) decide quando: solo per cadute che chi guarda puo vedere. Chi spara dal buio qui non esiste: niente nome, niente direzione.

signal aperto(si: bool)
const ENTRATA := 0.75        # secondi veri per arrivare accanto
const VICINO := 0.30         # quanto si avvicina mentre il tempo e lento
const RITORNO := 0.5
const TROPPO := 7.0          # comunque vada, dopo questo tempo si torna al gioco
const FERMO := {false: 0.12, true: 0.30}      # quasi immobile, appena colpito
const LENTO := {false: 0.95, true: 1.75}      # fine del rallentatore
const RESTA := {false: 1.75, true: 3.10}      # quando la camera torna indietro
var attivo := false
var ultimo := false
var rig: CameraTavolo
var mappa: Node3D
var ui: CanvasLayer
var cam := Camera3D.new()
var vista := CanvasLayer.new()
var filtro := ColorRect.new()
var scritte := Control.new()
var voce := AudioStreamPlayer.new()
var _t := 0.0
var _partito := -1.0
var _colpo := -1.0
var _fine := -1.0
var _base := 1.0             # la velocita che c'era prima
var _k := 1.0
var _ritorno := RITORNO
var _chi: Pedina
var _ang := 0.0
var _alto := 24.0
var _lontano := 5.2
var _verso := 1.0
var _lato := Vector3.ZERO    # chi spara, se si vede: entra nell'inquadratura
var _posto := Vector3.ZERO
var _via := Vector3.ZERO     # di quanto il colpo ha spostato il corpo: la camera gli va dietro
var _testo := {}


func _ready() -> void:
	cam.fov = 28; add_child(cam); vista.layer = 2; vista.visible = false; add_child(vista); add_child(voce)
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/colpo_decisivo.gdshader"); filtro.material = m
	for c: Control in [filtro, scritte]: c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; vista.add_child(c)
	scritte.draw.connect(_disegna); set_process(false); set_process_input(false)


func _exit_tree() -> void: chiudi()


## testo: {titolo, colore, sotto}. spara: null se chi guarda non lo vede.
func apri(cade: Pedina, spara: Pedina, finale: bool, testo: Dictionary) -> void:
	chiudi(); attivo = true; ultimo = finale; _chi = cade; _testo = testo; _t = 0.0; _partito = -1.0; _colpo = -1.0; _fine = -1.0; _k = 1.0; _ritorno = RITORNO; _base = Engine.time_scale
	_posto = Mappa.at(cade.cell); _via = Vector3.ZERO; _lato = (spara.position - _posto).limit_length(4.0) if spara != null else Vector3.ZERO
	_inquadra(spara); cam.global_transform = rig.cam.global_transform; cam.fov = rig.cam.fov; cam.make_current()
	ui.visible = false; vista.visible = true; aperto.emit(true); set_process(true); set_process_input(true); _aggiorna(0.0)


## L'ultimo proiettile e partito: si vede arrivare.
func parte() -> void: if attivo and _partito < 0: _partito = _t


## E arrivato: da qui il tempo quasi si ferma.
func colpo() -> void:
	if not attivo or _colpo >= 0: return
	_colpo = _t; _suona("mat_decisivo" if ultimo else "mat_decisivo_breve"); _ovatta(true)


func salta() -> void:
	if not attivo or _fine >= 0: return
	_fine = _t; _ritorno = 0.16; voce.stop()


func chiudi() -> void:
	if not attivo: return
	attivo = false; Engine.time_scale = _base; _k = 1.0; _ovatta(false); vista.visible = false; ui.visible = true; aperto.emit(false); _chi = null; set_process(false); set_process_input(false)
	if is_instance_valid(rig) and rig.is_inside_tree(): rig.cam.make_current()


func _input(ev: InputEvent) -> void:
	var via: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER])
	if not via: return
	get_viewport().set_input_as_handled()
	if _t > 0.3: salta()   # il doppio clic con cui si e sparato non conta


func _process(dt: float) -> void: _aggiorna(dt / _k)


## dt in secondi veri: qui dentro il rallentatore non vale.
func _aggiorna(dt: float) -> void:
	if not is_instance_valid(_chi): chiudi(); return
	_t += dt
	if _fine < 0 and ((_colpo >= 0 and _t - _colpo > RESTA[ultimo]) or _t > TROPPO): _fine = _t
	if _fine >= 0 and _t - _fine >= _ritorno: chiudi(); return
	_k = _velocita(); Engine.time_scale = _base * _k
	if _fine >= 0 or (_colpo >= 0 and _t - _colpo > LENTO[ultimo]): _ovatta(false)
	# la camera: arriva morbida, poi scivola piano intorno e si avvicina
	var su := smoothstep(0.0, ENTRATA, _t); su = 1.0 - pow(1.0 - su, 1.6); if _fine >= 0: su *= 1.0 - smoothstep(0.0, _ritorno, _t - _fine)
	var dopo := maxf(0.0, _t - _colpo) if _colpo >= 0 else 0.0; var vicino := 1.0 - exp(-dopo * 1.1)
	if _colpo >= 0: _via = _via.lerp(_spostato(), 1.0 - exp(-dt * 5.0))
	var c := _posto + _via + Vector3(0, lerpf(0.62, 0.18, smoothstep(0.3, 1.6, dopo)), 0) + _lato * lerpf(0.14, 0.02, vicino)
	var occhio := _occhio(_ang + _verso * (_t * 2.0 + 12.0 * vicino), _alto - 4.0 * vicino, _lontano * (1.0 - VICINO * vicino)) + _posto + _via * 0.5
	if dopo > 0.0 and dopo < 0.45: var s := 0.035 * pow(1.0 - dopo / 0.45, 2); occhio += Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))
	# gira intorno a chi cade guardandolo sempre, anche quando deve passargli dietro
	var centro := rig.position.lerp(c, su); var via := occhio - c; var piano := Vector2(via.x, via.z).length()
	var o := _occhio(rad_to_deg(lerp_angle(deg_to_rad(rig.yaw), atan2(via.x, via.z), su)), lerpf(rig.pitch, rad_to_deg(atan2(via.y, piano)), su), exp(lerpf(log(rig.dist), log(via.length()), su)))
	cam.global_transform = Transform3D(Basis.looking_at(-o), centro + o); cam.fov = lerpf(rig.cam.fov, 31.0, su)
	var m: ShaderMaterial = filtro.material; var mis := scritte.get_viewport_rect().size
	m.set_shader_parameter("forza", su); m.set_shader_parameter("botta", exp(-dopo * 4.5) * su if _colpo >= 0 else 0.0); m.set_shader_parameter("fuoco", cam.unproject_position(_posto + _via + Vector3(0, 0.55, 0)) / mis); m.set_shader_parameter("aspetto", mis.x / mis.y)
	scritte.queue_redraw()


## Dove sta il corpo rispetto alla sua casella: fucili grossi e a pompa lo buttano anche un metro indietro.
func _spostato() -> Vector3:
	var o := _chi.ossa; var p := o.global_transform * ((o.get_bone_global_pose(Scheletro.PEL).origin + o.get_bone_global_pose(Scheletro.HEAD).origin) / 2.0) - _posto
	return Vector3(p.x, 0, p.z).limit_length(1.6)


func _velocita() -> float:
	if _fine >= 0: return 1.0 if _ritorno < RITORNO else lerpf(_k, 1.0, 0.2)
	if _colpo < 0: return 1.0 if _partito < 0 else (0.13 if ultimo else 0.3)
	var d := _t - _colpo
	if d < FERMO[ultimo]: return 0.05
	return lerpf(0.21 if ultimo else 0.3, 1.0, smoothstep(LENTO[ultimo], LENTO[ultimo] + 0.35, d))


func _occhio(ang: float, alto: float, lontano: float) -> Vector3: return Vector3(0, 0, 1).rotated(Vector3.RIGHT, -deg_to_rad(alto)).rotated(Vector3.UP, deg_to_rad(ang)) * lontano


# --- da dove guardare

## Prova qualche inquadratura e tiene la prima in cui chi cade non e coperto da muri, casse o altri soldati.
func _inquadra(spara: Pedina) -> void:
	var cose := _ingombri(spara); var meglio := INF; var verso := 1.0 if randf() < 0.5 else -1.0
	var avanti := rad_to_deg(atan2(_lato.x, _lato.z)) if spara != null else rig.yaw
	var steso := _posto - _lato.normalized() * 0.9 + Vector3(0, 0.15, 0)   # dove cade: il colpo lo porta via da chi spara
	var angoli := [142.0, 118.0, 95.0, 60.0, 165.0, 35.0] if spara != null else [25.0, 55.0, 0.0, 90.0, 130.0, 180.0]
	for i in angoli.size(): for v: float in [verso, -verso]: for alto: float in [22.0, 29.0, 38.0, 50.0]:
		var costo := i * 0.7 + (alto - 22.0) * 0.11 + (0.1 if v != verso else 0.0); var o := _posto + _occhio(avanti + angoli[i] * v, alto, _lontano); var poi := _posto + _occhio(avanti + angoli[i] * v - v * 18.0, alto - 4.0, _lontano * (1.0 - VICINO))
		for h: float in [0.12, 0.55, 1.0]: for da: Vector3 in [o, poi]: if _coperto(da, _posto + Vector3(0, h, 0), cose): costo += 5.0
		for b in cose: if b.grow(0.8).has_point(o) or b.grow(0.8).has_point(poi): costo += 4.0   # niente spalle in primo piano davanti a tutto
		if spara != null and _coperto(o, spara.position + Vector3(0, 0.8, 0), cose): costo += 1.5
		if spara != null and _coperto(poi - _lato.normalized() * 0.45, steso, cose): costo += 2.5
		if costo < meglio: meglio = costo; _ang = avanti + angoli[i] * v; _alto = alto; _verso = -v


func _coperto(da: Vector3, a: Vector3, cose: Array[AABB]) -> bool:
	for b in cose: if b.intersects_segment(da, a) != null and not b.has_point(a): return true
	return false


func _ingombri(spara: Pedina) -> Array[AABB]:
	var out: Array[AABB] = []; var zona := AABB(_posto - Vector3(7, 0, 7), Vector3(14, 5, 14)); var fila: Array[Node] = [mappa]
	while not fila.is_empty():
		var n: Node = fila.pop_back()
		if n is Node3D and not n.visible: continue
		fila.append_array(n.get_children())
		if n is MeshInstance3D and n.mesh != null: _aggiungi(out, zona, n.global_transform * n.mesh.get_aabb())
		elif n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
			var a: AABB = n.multimesh.mesh.get_aabb(); for i in n.multimesh.instance_count: _aggiungi(out, zona, n.global_transform * n.multimesh.get_instance_transform(i) * a)
	for p in get_parent().get_children(): if p is Pedina and p.visible and p != _chi and p != spara and p.hp > 0: out.append(AABB(p.position - Vector3(0.4, 0, 0.4), Vector3(0.8, 1.4, 0.8)))
	return out


static func _aggiungi(out: Array[AABB], zona: AABB, b: AABB) -> void:
	if b.size.y > 0.3 and b.position.y < 2.5 and minf(b.size.x, b.size.z) < 7.0 and b.intersects(zona): out.append(b)


# --- suono

func _suona(nome: String) -> void:
	var a := get_node_or_null("/root/AudioGioco"); var i := AudioServer.get_bus_index("Effetti")
	if a == null or i < 0 or AudioServer.is_bus_mute(i): return
	voce.stream = a._stream(nome); voce.volume_db = AudioServer.get_bus_volume_db(i) - 2.0; voce.play()   # sul canale principale: non passa dal filtro


## Mentre il tempo e fermo tutto il resto si sente da lontano.
func _ovatta(si: bool) -> void:
	for nome in ["Effetti", "Musica"]:
		var b := AudioServer.get_bus_index(nome); if b < 0: continue
		var k := -1
		for i in AudioServer.get_bus_effect_count(b): if AudioServer.get_bus_effect(b, i) is AudioEffectLowPassFilter: k = i
		if k < 0:
			if not si: continue
			var f := AudioEffectLowPassFilter.new(); f.cutoff_hz = 620; f.resonance = 0.4; AudioServer.add_bus_effect(b, f); k = AudioServer.get_bus_effect_count(b) - 1
		if AudioServer.is_bus_effect_enabled(b, k) != si: AudioServer.set_bus_effect_enabled(b, k, si)


# --- bande e scritte

func _disegna() -> void:
	var v := scritte.size; var su := smoothstep(0.0, 0.5, _t); if _fine >= 0: su *= 1.0 - smoothstep(0.0, _ritorno, _t - _fine)
	var h := v.y * (0.125 if ultimo else 0.1) * su; scritte.draw_rect(Rect2(0, 0, v.x, h), Color.BLACK); scritte.draw_rect(Rect2(0, v.y - h, v.x, h + 1), Color.BLACK)
	if su > 0.9 and _colpo < 0: Stile.scrivi(scritte, Stile.PIANO, "CLIC: SALTA", Vector2(v.x - 118, v.y - 20), 13, Color(Stile.GRIGIO, 0.7), 0)
	if _colpo < 0: return
	var d := _t - _colpo - (0.42 if ultimo else 0.3); if d <= 0: return
	var via := 1.0 if _fine < 0 else 1.0 - smoothstep(0.0, _ritorno * 0.6, _t - _fine); var a := smoothstep(0.0, 0.16, d) * via; var grande := 1.0 + 0.5 * pow(1.0 - clampf(d / 0.2, 0, 1), 2)
	var col: Color = _testo.colore; var y := v.y - h - (72 if ultimo else 44); var m := v.x / 2; var corpo := 84 if ultimo else 46
	# fascia scura che sfuma ai lati, righe che si aprono
	var l := (640.0 if ultimo else 430.0) * smoothstep(0.0, 0.45, d); var alta := 74.0 if ultimo else 44.0
	for k in [-1, 1]:
		scritte.draw_polygon(PackedVector2Array([Vector2(m, y - alta), Vector2(m + l * k, y - alta), Vector2(m + l * k, y + alta * 0.75), Vector2(m, y + alta * 0.75)]), PackedColorArray([Color(0, 0, 0, 0.62 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.62 * a)]))
		for q in [y - alta, y + alta * 0.75]: Stile.sfuma(scritte, Vector2(m, q), Vector2(m + l * k, q), Color(col, a), 1.2)
	scritte.draw_set_transform(Vector2(m, y + corpo * 0.18), 0, Vector2.ONE * grande); Stile.centro(scritte, Stile.TITOLI, _testo.titolo, Vector2.ZERO, corpo, Color(Stile.CHIARO if ultimo else col, a), 10); scritte.draw_set_transform(Vector2.ZERO)
	if _testo.sotto != "": Stile.centro(scritte, Stile.PIANO, _testo.sotto, Vector2(m, y + alta * 0.75 - (13 if ultimo else 7)), 21 if ultimo else 16, Color(Stile.ORO, smoothstep(0.2, 0.45, d) * via), 5)

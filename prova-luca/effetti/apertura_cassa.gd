class_name AperturaCassa
extends Control
## Aprire una cassa: la vista si avvicina, il coperchio si alza, le carte girano sempre piu piano, l'ultima si volta e vola in mano. Un clic salta.
## Se dentro c'e un'arma, dalla carta esce lei: in 3D al centro, con i suoi numeri, e poi va da chi l'ha trovata (gira_arma).
## Solo spettacolo: carta e arma le hanno gia decise le regole (eventi "drew" e "arma_trovata"). Le altre che passano sono a caso, con dadi loro.
## Chi guarda aprire il nemico vede la cassa e una carta coperta: `gira` si chiama solo per la propria squadra.

const VICINO := 9.5          # distanza della vista durante l'apertura
const CARTE := 7              # quante se ne vedono girare insieme
const GIRI := {false: 15, true: 21}          # carte che passano; true = rifornimento
const GIRA := {false: 1.10, true: 1.80}      # secondi
const RESTA := {false: 0.50, true: 0.80}     # la carta scoperta, prima di andare in mano
const RESTA_ARMA := 2.0       # l'arma al centro: il tempo di leggerne i numeri
const ARMI_IN_GIRO := 0.33    # quante di quelle che passano sono armi, se chi apre puo trovarne: come nelle regole
const POSA := Vector2(860, 230)     # quanto spazio ha l'arma al centro
const VETRINA := Vector2(1240, 480) # con intorno il posto per girare
const NOTA := Color(0.80, 0.83, 0.88)
const ALTE := 0.365          # centro e altezza delle carte, in parti di schermo
const GRANDI := 0.40
const FORZA := 1.35            # luce dalla cassa
const ORO := Color(1.0, 0.76, 0.32)
## Rifornimenti e casse speciali hanno un coperchio solo: altezza del taglio, mezzo vano, fondo, colore dell'interno. Le casse armi hanno i petali (CassaArmi).
const COPERCHI := {
	p_militare_m = {taglio = 0.408, vano = Vector2(0.375, 0.258), bordo = Vector2(0.42, 0.30), fondo = 0.09, colore = Color(0.17, 0.19, 0.12)}}

var attiva := false
var rig: CameraTavolo
var effetti: Effetti
var suona := Callable()       # nome, posizione, volume
var forte := false
var passate := 0              # carte viste girare (per le prove)
var coperchi := {}            # nodo della cassa -> {perno, prima: Mesh, aperta: Mesh}
var armi := {}                # casella -> CassaArmi
var _carte: Array[CartaVista] = []
var _dove := Vector3.ZERO
var _giro := 0                # cambia quando si ricomincia: chi era a meta si ferma
var _salta := false
var _dist := 0.0
var _goal := Vector3.ZERO
var _vista: Tween
var _luce: OmniLight3D
var _fascio: MeshInstance3D
var _ferri: PiedeDiPorco     # chi forza la cassa
var _buio := 0.0
var _raggio := 0.0
var _lampo := 0.0
var _colore := ORO
var _titolo := ""
var _vetrina: VetrinaArma     # l'arma in 3D: c'e solo mentre si apre la cassa che la contiene
var _arma := {}               # quella che si sta mostrando: quale, contro, ruolo, nota
var _mostrata := 0.0          # da quanti secondi
var _luci := Control.new()    # raggi dietro alla carta scoperta: si sommano a cio che c'e dietro
var _scritte := Control.new() # nome e numeri dell'arma trovata: davanti ai raggi
static var _tagliate := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; z_index = 1; visible = false; set_process_input(false)
	var add := CanvasItemMaterial.new(); add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _luci.material = add; _luci.mouse_filter = MOUSE_FILTER_IGNORE; _luci.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _luci.draw.connect(_disegna_luci); add_child(_luci)
	for i in CARTE:
		var c := CartaVista.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; c.visible = false; add_child(c); _carte.append(c)
	_scritte.mouse_filter = MOUSE_FILTER_IGNORE; _scritte.z_index = 5; _scritte.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _scritte.draw.connect(_presenta); add_child(_scritte)
	for id: int in CartaVista.ASPETTO: ResourceLoader.load_threaded_request("res://carte/immagini/%s.jpg" % CartaVista.ASPETTO[id][0])   # pronte prima: a meta partita sarebbe uno scatto


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _salta = true
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]: get_viewport().set_input_as_handled(); _salta = true


## Prima parte: ci si avvicina, chi apre la forza e il coperchio si alza.
func apri(pos: Vector3, chi: Pedina, cassa: MeshInstance3D, rifornimento: bool) -> void:
	chiudi(); attiva = true; forte = rifornimento; _dove = pos; _salta = false; _colore = ORO; _titolo = "RIFORNIMENTO" if forte else ""; var g := _giro
	_dist = rig.dist; _goal = pos; visible = true; set_process_input(true); for c in _carte: c.visible = false
	# prima si guarda chi apre; poi la cassa scende in basso, sotto le carte
	var su := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(rig.yaw)); var sotto := pos + su * 0.95 / sin(deg_to_rad(rig.pitch)); rig.look(pos + su * 0.12)
	_vista = create_tween(); _vista.tween_property(rig, "dist", minf(rig.dist, VICINO), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var alto := 0.50; var vano := Vector2(0.24, 0.24); var k := _alza(cassa, chi.position)
	if k.is_empty(): chi.fruga(); suona.call("cassa", pos, 0.0); await _per(0.40, func(q: float) -> void: _buio = q * 0.35)
	else:
		alto = k.alto; vano = k.vano; _ferri = PiedeDiPorco.new(); effetti.add_child(_ferri); _ferri.prepara(chi, cassa, k.nome, k.fronte, k.alto, k.bordo); var prima: float = PiedeDiPorco.CEDE[k.nome]; var f := _ferri
		if coperchi.has(cassa): coperchi[cassa].ganci = _ferri.ganci
		await _per(prima, func(q: float) -> void:
			var t := q * prima; f.corpo_di(t, _rumore); _buio = minf(q * 1.5, 1.0) * 0.35
			if k.has("armi"): k.armi.forza(f.forzato(t)))
	if g != _giro: return
	rig.look(sotto); _luce = OmniLight3D.new(); _luce.light_color = ORO; _luce.light_energy = 0.0; _luce.omni_range = 2.0; _luce.position = pos + Vector3(0, alto + 0.10, 0); effetti.add_child(_luce); _accendi(pos, alto, vano, cassa)
	if k.has("armi"): rig.scossa(0.26); _salta_via(pos, chi.position)
	effetti.polvere(pos + Vector3(0, alto - 0.1, 0), 0.7); var c0: float = PiedeDiPorco.CEDE[k.nome] if not k.is_empty() else 0.0; var parte: float = PiedeDiPorco.DURATA[k.nome] - c0 + 0.06 if not k.is_empty() else 0.36; var fr := _ferri
	await _per(parte, func(q: float) -> void:
		_buio = 0.35 + q * 0.65; _raggio = q; _luce_a(FORZA * (minf(q * 2.2, 1.0) if k.has("armi") else q))
		if not k.is_empty(): fr.corpo_di(c0 + q * parte, _rumore)
		if k.has("armi"): k.armi.scatta(q, k.davanti)
		elif k.has("perno"): k.perno.quaternion = Quaternion(k.asse, k.angolo * _molla(q)))
	if g != _giro: return
	if k.has("armi"): k.armi.finisci()
	if not k.is_empty(): _via_i_ferri()


func _rumore(nome: String) -> void: suona.call(nome, _dove, 0.0)


func _via_i_ferri(subito := false) -> void:
	if is_instance_valid(_ferri): _ferri.fine(subito); _ferri.queue_free()
	_ferri = null


## La serratura cede: scintille, e la ruota vola via e finisce a terra con gli altri rottami.
func _salta_via(pos: Vector3, chi: Vector3) -> void:
	var via := ((pos - chi) * Vector3(1, 0, 1)).normalized(); var su := pos + Vector3(0, CassaArmi.COLMO + 0.04, 0); var caldo := Pedina.glow(Color(1.0, 0.66, 0.28), 2.4)
	effetti._getto(su, Effetti._cubo(Vector3(0.014, 0.014, 0.10)), caldo, 26, 0.55, Vector3.UP + via * 0.35, 62, Vector2(1.8, 4.6), Vector2(0.5, 1.1), 8.0, null, Vector2(1, 0.1))
	if effetti.danni != null: effetti.danni.rottami.lancia("coperchio", Vector3(0.205, 0.05, 0.205), Color(0.42, 0.44, 0.46), Transform3D(Basis.IDENTITY, su), Vector3(0, 3.1, 0) + via * 0.9 + via.cross(Vector3.UP) * randf_range(-0.8, 0.8), Vector3(randf_range(-9, 9), 3.0, randf_range(-9, 9)))


## Il fascio: un volume che nasce dal vano, girato come la cassa.
func _accendi(pos: Vector3, alto: float, vano: Vector2, cassa: MeshInstance3D) -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/fascio.gdshader"); var mezza := Vector3(vano.x * 1.45 + 0.16, 1.15, vano.y * 1.45 + 0.16); m.set_shader_parameter("vano", vano); m.set_shader_parameter("mezza", mezza); m.set_shader_parameter("fondo", -alto * 0.8); m.set_shader_parameter("tinta", _colore)
	var b := BoxMesh.new(); b.size = Vector3(mezza.x * 2, mezza.y, mezza.z * 2); var n := MeshInstance3D.new(); n.mesh = b; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# la scatola ha il centro a meta altezza, lo shader conta dall'orlo
	var a := b.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size(): v[i].y += mezza.y / 2
	a[Mesh.ARRAY_VERTEX] = v; var su := ArrayMesh.new(); su.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); n.mesh = su
	n.position = pos + Vector3(0, alto + 0.004, 0); n.rotation.y = cassa.rotation.y if cassa != null else 0.0; effetti.add_child(n); _fascio = n


## Seconda parte, solo per chi trova la carta: girano, si fermano, si scopre, va in mano (arrivo: rettangolo sullo schermo).
## armi: quelle che poteva trovare al posto della carta. Passano anche loro.
func gira(id: int, ruolo: int, possibili: Array, arrivo: Rect2, armi: Array = []) -> void:
	if not attiva: return
	var g := _giro; var c := await _girano(possibili, armi, 0.16 if not forte else 0.34)
	if g != _giro: return
	var centro := c.position; await _scopre(c, id, ruolo, "TROVATA")
	if g != _giro: return
	await _per(RESTA[forte], func(q: float) -> void: c.scale = Vector2.ONE * lerpf(1.05, 1.08, q); _lato(0.0))
	if g != _giro: return
	# in mano
	suona.call("carta", Vector3.INF, 0.0); _torna(); var fine := arrivo.get_center() - c.size / 2; var piccola := arrivo.size.x / c.size.x
	await _volta(0.32, func(q: float) -> void:
		var e := q * q * (3.0 - 2.0 * q); c.position = centro.lerp(fine, e) - Vector2(0, sin(e * PI) * 60.0); c.scale = Vector2.ONE * lerpf(1.08, piccola, e); _spegne(e))
	if g == _giro: chiudi()


## Si prepara mentre la cassa si apre: se nascesse quando la carta si volta si vedrebbe uno scatto.
func prepara(quale: String) -> void:
	if is_instance_valid(_vetrina): _vetrina.queue_free()
	_vetrina = VetrinaArma.new(); _vetrina.z_index = 4; add_child(_vetrina); _vetrina.size = VETRINA; _vetrina.pivot_offset = VETRINA / 2; _vetrina.modulate.a = 0.0; _vetrina.mostra(quale, POSA); var v := _vetrina
	for i in 4: await get_tree().process_frame
	if is_instance_valid(v) and _arma.is_empty(): v.visible = false


## Nella cassa c'era un'arma: la carta si volta, lei ne esce, si fa guardare e va da chi l'ha trovata.
## d: quale, ruolo, contro (l'arma con cui si confronta), nota (la riga in fondo), chi (la Pedina), possibili e armi (cosa passa), esce (quando si scopre), presa (quando gli arriva in mano).
func gira_arma(d: Dictionary) -> void:
	if not attiva: return
	var g := _giro; var c := await _girano(d.possibili, d.armi, 0.44)
	if g != _giro: return
	d.esce.call(); await _scopre(c, CartaVista.di_arma(d.quale), d.ruolo, "ARMA TROVATA")
	if g != _giro: return
	await _per(0.30, func(q: float) -> void: c.scale = Vector2.ONE * lerpf(1.05, 1.08, q); _lato(0.0))
	if g != _giro: return
	# la carta si allarga e svanisce, l'arma cresce girando
	if not is_instance_valid(_vetrina): prepara(d.quale)
	_arma = d; _mostrata = 0.0; _salta = false; var v := _vetrina; var centro := Vector2(size.x / 2, size.y * ALTE + 16); v.mostra(d.quale, POSA); v.position = centro - VETRINA / 2; v.visible = true
	await _volta(0.36, func(q: float) -> void: var e := 1.0 - pow(1.0 - q, 3.0); c.scale = Vector2.ONE * lerpf(1.08, 1.45, e); c.modulate.a = 1.0 - smoothstep(0.0, 0.7, q); v.modulate.a = smoothstep(0.05, 0.6, q); v.scale = Vector2.ONE * lerpf(0.42, 1.0, e))
	if g != _giro: return
	c.visible = false; await _per(RESTA_ARMA, func(_q: float) -> void: pass)
	if g != _giro: return
	_torna()
	await _volta(0.42, func(q: float) -> void:
		var e := q * q * (3.0 - 2.0 * q); var fine := rig.cam.unproject_position(d.chi.position + Vector3(0, 0.72, 0))
		v.position = centro.lerp(fine, e) - Vector2(0, sin(e * PI) * 54.0) - VETRINA / 2; v.scale = Vector2.ONE * lerpf(1.0, 0.11, e); v.modulate.a = 1.0 - smoothstep(0.82, 1.0, q); _spegne(e))
	if g == _giro: chiudi(); d.presa.call()


## Passano sempre piu piano e si fermano su una coperta: quella. respiro: quanto si aspetta prima di voltarla.
func _girano(possibili: Array, armi: Array, respiro: float) -> CartaVista:
	var una := possibili.size() < 2 and (armi.is_empty() or armi == possibili)   # si sa gia cosa esce (infermeria): poche carte e via
	var g := _giro; var n: int = 3 if una else GIRI[forte]; var fila: Array[int] = []; var prima := -1; passate = 0
	for i in n + 4:
		var da: Array = armi if not armi.is_empty() and randf() < ARMI_IN_GIRO else possibili; var x: int = da.pick_random()
		while x == prima and da.size() > 1: x = da.pick_random()
		fila.append(x); prima = x
	fila[n] = -1; _misura(); var stato := [-1, 0.0]; var c := _carte[n % CARTE]
	await _per(0.40 if una else GIRA[forte], func(q: float) -> void:
		var u := n * (1.0 - pow(1.0 - q, 2.6)); _disponi(u, fila, 1.0 - smoothstep(0.0, 0.12, q)); var ora := Time.get_ticks_msec() / 1000.0
		if int(u + 0.5) != stato[0]:
			stato[0] = int(u + 0.5); passate = stato[0]
			if ora - stato[1] > 0.055: stato[1] = ora; suona.call("mat_carta_gira", Vector3.INF, lerpf(-9.0, -3.0, q)))
	if g != _giro: return c
	# ferma, coperta: un respiro, poi si volta
	_disponi(n, fila, 0.0); passate = n
	await _per(respiro, func(q: float) -> void: c.scale = Vector2.ONE * (1.0 + 0.05 * q); _lato(1.0 - q * 0.6))
	return c


func _scopre(c: CartaVista, id: int, ruolo: int, titolo: String) -> void:
	var g := _giro; var tinta := CartaVista.colore(id); suona.call("mat_carta_forte" if forte or id >= CartaVista.ARMA else "mat_carta_scopre", Vector3.INF, 0.0); _colore = tinta; _titolo = titolo; _luce_a(FORZA); var voltata := [false]
	await _volta(0.30, func(q: float) -> void:
		if q >= 0.4 and not voltata[0]: voltata[0] = true; c.mostra(id, ruolo)
		var x := 1.0 - q / 0.4 if q < 0.4 else sin((q - 0.4) / 0.6 * PI / 2); c.scale = Vector2(maxf(0.02, x), 1.0) * (1.05 + 0.10 * sin(q * PI)); _lampo = smoothstep(0.3, 1.0, q); _lato(0.4 * (1.0 - q)))
	if g == _giro: c.mostra(id, ruolo); _lampo = 1.0; _salta = false; effetti.aura(_dove, tinta)


## La scena torna chiara mentre quello che si e trovato va al suo posto.
func _spegne(e: float) -> void: _buio = 1.0 - e; _raggio = 1.0 - e; _lampo = 1.0 - e; _luce_a(FORZA * (1.0 - e))


## Il nemico ha preso qualcosa: si vede solo il retro di una carta che va verso di lui.
func coperta(chi: Vector3) -> void:
	if not attiva: return
	var g := _giro; var c := _carte[0]; _misura(); c.mostra(-1); c.modulate = Color.WHITE; c.visible = true; _torna()
	await _per(0.75, func(q: float) -> void:
		var su := smoothstep(0.0, 0.45, q); var via := smoothstep(0.5, 1.0, q); var p := _dove + Vector3(0, 0.8 + su * 0.9, 0)
		c.position = rig.cam.unproject_position(p.lerp(chi + Vector3(0, 0.9, 0), via)) - c.size / 2; c.scale = Vector2.ONE * 0.24 * (0.4 + 0.6 * su) * (1.0 - 0.6 * via); c.modulate.a = 1.0 - smoothstep(0.85, 1.0, q); _buio = 1.0 - q; _raggio = 1.0 - q; _luce_a(FORZA * (1.0 - q)))
	if g == _giro: chiudi()


## Si torna com'era. Vale sempre: alla fine, saltando, ricominciando.
func chiudi() -> void:
	_giro += 1
	if not attiva: return
	attiva = false; _torna(0.25); visible = false; set_process_input(false); _buio = 0.0; _raggio = 0.0; _lampo = 0.0
	if is_instance_valid(_luce): _luce.queue_free()
	if is_instance_valid(_fascio): _fascio.queue_free()
	if is_instance_valid(_vetrina): _vetrina.queue_free()
	_arma = {}; _vetrina = null; _via_i_ferri(true)


func _torna(tempo := 0.45) -> void:
	if _dist <= 0.0: return
	if _vista != null: _vista.kill()
	rig.look(_goal); _vista = create_tween(); _vista.tween_property(rig, "dist", _dist, tempo).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT); _dist = 0.0


## Un pezzo di scena: f riceve quanto e passato, da 0 a 1. Un clic lo chiude subito.
func _per(durata: float, f: Callable) -> void:
	await _volta(durata, f, true)


## Come sopra, ma non si salta: sono i momenti in cui si capisce cosa e successo.
func _volta(durata: float, f: Callable, saltabile := false) -> void:
	var t := 0.0; var g := _giro
	while t < durata:
		f.call(t / durata); _ridisegna(); await get_tree().process_frame
		if g != _giro: return
		t += get_process_delta_time(); _mostrata += get_process_delta_time()
		if saltabile and _salta: break
	f.call(1.0); _ridisegna()


func _ridisegna() -> void: queue_redraw(); _luci.queue_redraw(); _scritte.queue_redraw()


static func _molla(q: float) -> float: var x := q - 1.0; return 1.0 + 2.4 * x * x * x + 1.4 * x * x


func _luce_a(forza: float) -> void:
	if is_instance_valid(_luce): _luce.light_energy = forza; _luce.light_color = _colore
	if is_instance_valid(_fascio): _fascio.material_override.set_shader_parameter("forza", forza / FORZA); _fascio.material_override.set_shader_parameter("tinta", _colore)


# --- le carte sullo schermo

func _misura() -> void:
	var h := size.y * GRANDI
	for c in _carte: c.size = Vector2(h * CartaVista.BASE.x / CartaVista.BASE.y, h); c.pivot_offset = c.size / 2; c.scale = Vector2.ONE; c.modulate = Color.WHITE; c.z_index = 0


## u: quale carta sta al centro, anche a meta tra due. entra: 1 = ancora dentro la cassa.
func _disponi(u: float, fila: Array[int], entra: float) -> void:
	var m := Vector2(size.x / 2, size.y * ALTE); var l := _carte[0].size.x; var sotto := rig.cam.unproject_position(_dove + Vector3(0, 0.6, 0)); var base := roundi(u) - CARTE / 2
	for i in range(base, base + CARTE):
		var c := _carte[posmod(i, CARTE)]; c.visible = i >= 0 and i < fila.size()
		if not c.visible: continue
		c.mostra(fila[i]); var d := i - u; var a := absf(d); var x := signf(d) * l * (0.88 * minf(a, 1.0) + 0.60 * maxf(a - 1.0, 0.0)); var k := (1.0 - 0.30 * minf(a, 1.0) - 0.09 * maxf(a - 1.0, 0.0)) * (1.0 - 0.7 * entra)
		c.position = (m + Vector2(x, 0)).lerp(sotto, entra) - c.size / 2; c.scale = Vector2.ONE * k; c.z_index = maxi(0, 3 - roundi(a)); var b := 1.0 - 0.52 * minf(a, 1.0); c.modulate = Color(b, b, b, (1.0 - smoothstep(1.7, 3.0, a)) * (1.0 - entra))
		c.set_meta("lato", c.modulate.a if a > 0.5 else -1.0)


## Le carte ai lati della scelta svaniscono.
func _lato(quanto: float) -> void:
	for c in _carte: if c.visible and c.get_meta("lato", -1.0) >= 0.0: c.modulate.a = c.get_meta("lato") * quanto; c.visible = quanto > 0.0


func _draw() -> void:
	if _buio <= 0.0: return
	var m := Vector2(size.x / 2, size.y * ALTE); var h := size.y * GRANDI
	# il tavolo si scurisce dietro alle carte, mai del tutto
	for i in 2:
		var su := i == 0; var y0 := 0.0 if su else m.y; var y1 := m.y if su else size.y * 0.80; var a := Color(0.01, 0.015, 0.03, (0.62 if su else 0.80) * _buio); var b := Color(0.01, 0.015, 0.03, (0.80 if su else 0.0) * _buio)
		draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]), PackedColorArray([a, a, b, b]))
	if _titolo != "" and _raggio > 0.3: Stile.centro(self, Stile.TITOLI, _titolo, Vector2(m.x, m.y - h * 0.5 - 24), 26, Color(_colore, _raggio), 8)
	if _raggio > 0.9: Stile.centro(self, Stile.PIANO, "CLIC: SALTA", Vector2(m.x + h * 1.12, m.y - h * 0.5 - 24), 13, Color(Stile.GRIGIO, 0.8), 3)


## Nome e numeri intorno all'arma. Se ne vanno con la luce.
func _presenta() -> void:
	if _arma.is_empty(): return
	var a: Dictionary = Armeria.ARMI[_arma.quale]; var c := _scritte; var m := Vector2(size.x / 2, size.y * ALTE); var su := func(q: float) -> float: return smoothstep(0.0, 1.0, clampf((_mostrata - q) / 0.28, 0.0, 1.0)) * _raggio
	Stile.centro(c, Stile.TITOLI, a.nome, Vector2(m.x, m.y - 138), 54, Color(Stile.CHIARO, su.call(0.0)), 10)
	Stile.centro(c, Stile.PIANO, Armeria.CLASSE_DI[a.classe] + ("  ·  silenziata" if a.muta else ""), Vector2(m.x, m.y - 111), 18, Color(CartaVista.ACCIAIO.lightened(0.3), su.call(0.10)), 8)
	NumeriArma.disegna(c, m.x, m.y + 146, _arma.quale, _arma.contro, _arma.ruolo, func(q: float) -> float: return su.call(0.22 + q), 0.80)
	Stile.centro(c, Stile.PIANO, _arma.nota, Vector2(m.x, m.y + 240), 17, Color(NOTA, su.call(0.75)), 8)


func _disegna_luci() -> void:
	if _buio <= 0.0: return
	var m := Vector2(size.x / 2, size.y * ALTE); var h := size.y * GRANDI
	# dietro alla carta scoperta: alone e raggi fermi del suo colore
	if _lampo > 0.0:
		for i in 18:
			var g := TAU * i / 18.0 + 0.09; var lungo := h * (0.98 if i % 2 == 0 else 0.74) * (0.6 + 0.4 * _lampo); var largo := 0.055 if i % 2 == 0 else 0.035
			_luci.draw_polygon(PackedVector2Array([m, m + Vector2.from_angle(g - largo) * lungo, m + Vector2.from_angle(g + largo) * lungo]), PackedColorArray([_acceso(0.85 * _lampo), Color.BLACK, Color.BLACK]))
		var r := h * 1.15; _luci.draw_texture_rect(Effetti.ALONE, Rect2(m - Vector2(r, r), Vector2(r, r) * 2), false, _acceso(0.7 * _lampo))


func _acceso(q: float) -> Color: return Color(_colore.r * q, _colore.g * q, _colore.b * q)


# --- il coperchio

## Solo se la cassa e ancora intera: quelle rotte sono gia aperte.
func _alza(n: MeshInstance3D, da: Vector3) -> Dictionary:
	if n == null or not n.visible or coperchi.has(n) or not n.mesh.resource_path.begins_with("res://mappe/modelli/"): return {}
	var nome := n.mesh.resource_path.get_file().get_basename()
	for x: CassaArmi in armi.values(): if x.cassa == n and not x.vuota and not x.in_moto: x.comincia(); return {armi = x, alto = CassaArmi.ORLO, vano = CassaArmi.VANO, bordo = CassaArmi.BORDO, nome = nome, fronte = Vector3.FORWARD, davanti = x.davanti(da)}
	if not COPERCHI.has(nome): return {}
	var v: Dictionary = COPERCHI[nome]; var due := _taglia(nome, n.mesh); var q := n.global_transform.affine_inverse() * da
	# la cerniera sta dal lato opposto a chi apre
	var lungo_z: bool = absf(q.z) >= absf(q.x); var dietro := Vector3(0, 0, -signf(q.z + 0.001)) if lungo_z else Vector3(-signf(q.x + 0.001), 0, 0)
	var perno := Node3D.new(); var fulcro: Vector3 = dietro * (v.bordo.y if lungo_z else v.bordo.x) + Vector3(0, v.taglio, 0); perno.position = fulcro; n.add_child(perno)
	var c := MeshInstance3D.new(); c.mesh = due[1]; c.material_override = n.material_override; c.position = -fulcro; perno.add_child(c)
	coperchi[n] = {perno = perno, prima = n.mesh, aperta = due[0], ganci = []}; n.mesh = due[0]
	return {perno = perno, asse = Vector3.UP.cross(dietro), angolo = deg_to_rad(112.0), alto = v.taglio, vano = v.vano, bordo = v.bordo, nome = nome, fronte = -dietro}


func colora(c: Vector2i, m: Material) -> void: if armi.has(c): armi[c].colora(m)


## Partita nuova: tutte chiuse.
func richiudi() -> void:
	chiudi()
	for n in coperchi:
		if not is_instance_valid(n): continue
		if n.mesh == coperchi[n].aperta: n.mesh = coperchi[n].prima
		_butta(n)
	coperchi.clear()
	for x: CassaArmi in armi.values(): x.richiudi()


## Le casse armi della mappa, una volta sola: ognuna ha i suoi petali e la sua luce.
func metti(c: Vector2i, n: MeshInstance3D, b: Board) -> void:
	if n != null and not armi.has(c) and n.mesh == CassaArmi.CHIUSA: armi[c] = CassaArmi.su(n, c, b)


func _butta(n: MeshInstance3D) -> void:
	coperchi[n].perno.queue_free()
	for x: Node3D in coperchi[n].ganci: x.queue_free()


## [cassa con il vano vuoto, coperchio]: dallo stesso modello, tagliato all'altezza giusta.
static func _taglia(nome: String, m: Mesh) -> Array:
	if _tagliate.has(nome): return _tagliate[nome]
	var v: Dictionary = COPERCHI[nome]; var a := m.surface_get_arrays(0); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var parti: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new()]
	for s in parti: s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, ix.size(), 3):
		var ce := (p[ix[i]] + p[ix[i + 1]] + p[ix[i + 2]]) / 3.0; var alta: bool = ce.y > v.taglio
		if nome == "p_militare_m" and a[Mesh.ARRAY_COLOR][ix[i]].g < a[Mesh.ARRAY_COLOR][ix[i]].b * 1.12 and ce.z > 0.302 and absf(absf(ce.x) - 0.25) < 0.04 and ce.y > 0.345 and ce.y < 0.475: continue   # i ganci finti: quelli veri li mette PiedeDiPorco
		var s := parti[1 if alta else 0]
		for k in 3: var j := ix[i + k]; s.set_normal(a[Mesh.ARRAY_NORMAL][j]); s.set_color(a[Mesh.ARRAY_COLOR][j]); s.set_uv(a[Mesh.ARRAY_TEX_UV][j]); s.set_uv2(a[Mesh.ARRAY_TEX_UV2][j]); s.add_vertex(p[j])
	var t: float = v.taglio; var d: Vector2 = v.vano; var b: Vector2 = v.bordo; var col: Color = v.colore; var s := parti[0]; var ang := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	if nome == "p_militare_m": _quadro(parti[1], [_v(ang[0] * b * 0.98, t + 0.012), _v(ang[1] * b * 0.98, t + 0.012), _v(ang[2] * b * 0.98, t + 0.012), _v(ang[3] * b * 0.98, t + 0.012)], Vector3.DOWN, col, [0.8, 0.8, 0.8, 0.8])   # sotto il coperchio
	for i in 4:
		var e: Vector2 = ang[i]; var f: Vector2 = ang[(i + 1) % 4]; var dentro := Vector3(-(e.x + f.x) / 2, 0, -(e.y + f.y) / 2)
		_quadro(s, [_v(e * d, t), _v(f * d, t), _v(f * d, v.fondo), _v(e * d, v.fondo)], dentro, col, [1.0, 1.0, 0.25, 0.25])      # pareti
		_quadro(s, [_v(e * b, t), _v(f * b, t), _v(f * d, t), _v(e * d, t)], Vector3.UP, col.lightened(0.18), [1.0, 1.0, 1.0, 1.0])   # orlo
	_quadro(s, ang.map(func(e: Vector2) -> Vector3: return _v(e * d, v.fondo)), Vector3.UP, col, [0.3, 0.3, 0.3, 0.3])
	# sotto il coperchio: chiuso anche da rovescio
	_quadro(parti[1], ang.map(func(e: Vector2) -> Vector3: return _v(e * b * 0.97, t + 0.004)), Vector3.DOWN, col, [0.8, 0.8, 0.8, 0.8])
	for x in parti: x.index()
	_tagliate[nome] = [parti[0].commit(), parti[1].commit()]; return _tagliate[nome]


static func _v(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)


## Quattro punti, girati dalla parte di n.
static func _quadro(s: SurfaceTool, q: Array, n: Vector3, c: Color, ombra: Array) -> void:
	var ordine := [0, 1, 2, 0, 2, 3] if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) < 0.0 else [0, 2, 1, 0, 3, 2]   # Godot: senso orario = davanti
	for k: int in ordine: s.set_normal(n); s.set_color(Color(c.r, c.g, c.b, ombra[k])); s.set_uv(Vector2(0.9, 0)); s.set_uv2(Vector2.ZERO); s.add_vertex(q[k])

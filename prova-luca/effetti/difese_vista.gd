class_name DifeseVista
extends Node3D
## Le difese piazzate di Difendi o Muori sulla mappa: solo vista, le regole stanno in carte/difendi.gd.
## Modelli d_* (DIFESE.md); luci, scariche e barre sono pezzi leggeri con materiali e mesh condivisi.
## I tipi sono quelli di Difendi.Difesa.

const BARRICATA := 0
const SACCHI := 1
const FILO := 2
const MINA := 3
const TORRETTA := 4
const FARO := 5
const ELETTRICA := 6
const RIPETITORE := 7
const SIRENA := Difendi.Difesa.SIRENA
const CANCELLO := Difendi.Difesa.CANCELLO
const LANCIAFIAMME := Difendi.Difesa.LANCIAFIAMME
const CARICA := Difendi.Difesa.CARICA
const TESTA_TORRETTA := 0.545    # perno della testa, come in GadgetVista
const TESTA_LANCIAFIAMME := 0.60
const TORRE_ALTA := 1.20         # la piattaforma della torre di guardia
## Difese che sono un modello solo. Le altre (torretta, faro, recinzione, lanciafiamme) si montano qui sotto.
const INTERE := {FILO: "filo_spinato", MINA: "mina_pressione", RIPETITORE: "ripetitore", SIRENA: "sirena", CANCELLO: "cancello", CARICA: "carica_distanza", Difendi.Difesa.CHIODI: "chiodi", Difendi.Difesa.FOSSA: "fossa_pali",
	Difendi.Difesa.CAVALLO: "cavallo_frisia", Difendi.Difesa.RICCIO: "riccio_anticarro", Difendi.Difesa.MORTAIO: "mortaio", Difendi.Difesa.BARILE: "barile_esplosivo", Difendi.Difesa.TORRE: "torre_guardia",
	Difendi.Difesa.MUNIZIONI: "cassa_munizioni", Difendi.Difesa.BANCO: "banco_riparazioni"}
const AZZURRO := Color(0.35, 0.80, 1.0)

var materiale: Material          # materiale dei modelli p_* (torretta), lo passa la partita come a GadgetVista
## Quello che resta per terra quando una difesa cade.
const MACERIE := {BARRICATA: "barricata_giu", FILO: "filo_spinato_rotto", MINA: "mina_pressione_esplosa", SACCHI: "sacchi_giu", FARO: "faro_giu", ELETTRICA: "recinzione_giu", TORRETTA: "torretta_giu", RIPETITORE: "ripetitore_giu",
	SIRENA: "sirena_giu", CANCELLO: "cancello_giu", LANCIAFIAMME: "lanciafiamme_giu", CARICA: "carica_distanza_esplosa", Difendi.Difesa.CHIODI: "chiodi_rotti", Difendi.Difesa.FOSSA: "fossa_pali_usata",
	Difendi.Difesa.CAVALLO: "cavallo_frisia_giu", Difendi.Difesa.RICCIO: "riccio_anticarro_giu", Difendi.Difesa.MORTAIO: "mortaio_giu", Difendi.Difesa.BARILE: "barile_esplosivo_esploso", Difendi.Difesa.TORRE: "torre_guardia_giu",
	Difendi.Difesa.MUNIZIONI: "cassa_munizioni_vuota", Difendi.Difesa.BANCO: "banco_riparazioni_giu"}

var _macerie := {}               # casella -> nodo
var _viste := {}                 # casella -> {nodo, tipo, hp, fase, led, archi, pivot, testa}
var _gen: Node3D                 # anello + barra sopra il generatore
var _gen_cella := Vector2i(-999, -999)
var _gen_anello: MeshInstance3D
var _gen_pieno: MeshInstance3D
var _lampi: Array[Node3D] = []
var _mat := {}                   # nome -> materiale condiviso
var _mesh := {}                  # nome -> mesh condivisa


func _init() -> void:
	_mat = {
		legno = _opaco(Color(0.42, 0.29, 0.16)), legno_chiaro = _opaco(Color(0.55, 0.40, 0.23)),
		tela = _opaco(Color(0.48, 0.44, 0.30)), tela_scura = _opaco(Color(0.38, 0.36, 0.24)),
		metallo = _opaco(Color(0.30, 0.32, 0.35), 0.45), metallo_scuro = _opaco(Color(0.16, 0.17, 0.19), 0.5),
		filo = _opaco(Color(0.55, 0.58, 0.62), 0.35), gomma = _opaco(Color(0.10, 0.10, 0.11)),
		bianco = _opaco(Color(0.85, 0.84, 0.80)), ottone = _opaco(Color(0.72, 0.52, 0.20), 0.4),
		led = Pedina.glow(Color(1.0, 0.15, 0.08), 1.7), elettrico = Pedina.glow(AZZURRO, 1.8),
		lente = Pedina.glow(Color(1.0, 0.82, 0.45), 1.7), cerchio = Pedina.glow(AZZURRO, 0.9),
		verde = Pedina.glow(Color(0.25, 0.95, 0.35), 1.1), ambra = Pedina.glow(Color(1.0, 0.65, 0.15), 1.1),
		rosso = Pedina.glow(Color(1.0, 0.20, 0.12), 1.1), fondo_barra = _opaco(Color(0.08, 0.09, 0.10)),
		cono = _velo(Color(1.0, 0.80, 0.45, 0.15)),
	}
	var cubo := BoxMesh.new(); cubo.size = Vector3.ONE; _mesh.cubo = cubo
	var sfera := SphereMesh.new(); sfera.radius = 0.5; sfera.height = 1.0; sfera.radial_segments = 12; sfera.rings = 8; _mesh.sfera = sfera
	var cil := CylinderMesh.new(); cil.top_radius = 0.5; cil.bottom_radius = 0.5; cil.height = 1.0; cil.radial_segments = 12; _mesh.cil = cil
	var cono := CylinderMesh.new(); cono.top_radius = 0.07; cono.bottom_radius = 0.55; cono.height = 1.5; cono.radial_segments = 18
	cono.cap_top = false; cono.cap_bottom = false; _mesh.cono = cono


static func _opaco(c: Color, lucido := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = lucido; m.metallic_specular = 0.25; return m


static func _velo(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = c; return m


## Quello che c'e adesso secondo le regole: difese = casella -> {tipo, hp}. Aggiorna solo i cambiamenti.
func mostra(difese: Dictionary) -> void:
	for c in _viste.keys():
		if not difese.has(c) or _hp(difese[c]) <= 0:
			(_viste[c].nodo as Node3D).queue_free()
			if MACERIE.has(int(_viste[c].tipo)): _maceria(c, MACERIE[int(_viste[c].tipo)])
			_viste.erase(c)
	for c: Vector2i in difese:
		var d: Dictionary = difese[c]; var tipo := int(d.get("tipo", -1)); var hp := _hp(d)
		if hp <= 0 or not MACERIE.has(tipo): continue
		if _viste.has(c) and int(_viste[c].tipo) == tipo:
			_viste[c].hp = hp; _danno(_viste[c]); _stato(_viste[c], d); continue
		if _viste.has(c): (_viste[c].nodo as Node3D).queue_free()
		if _macerie.has(c): _macerie[c].queue_free(); _macerie.erase(c)
		var n := Node3D.new(); n.position = Mappa.at(c); add_child(n)
		var e := {nodo = n, tipo = tipo, hp = hp, base_y = n.position.y, fase = float(abs(hash(c)) % 628) / 100.0, led = null, archi = [], accesi = [], pivot = null, testa = null}
		match tipo:
			BARRICATA: e.corpo = _modello(n, "barricata")
			SACCHI: e.corpo = _modello(n, "sacchi")
			TORRETTA: _cerchio(n, 0.60)   # il corpo e la testa che mira li mette gia GadgetVista
			FARO: e.pivot = _faro(n, e.accesi)
			ELETTRICA: e.archi = _elettrica(n)
			LANCIAFIAMME:
				_modello(n, "lanciafiamme_base"); e.pivot = Node3D.new(); e.pivot.position.y = TESTA_LANCIAFIAMME; n.add_child(e.pivot); _modello(e.pivot, "lanciafiamme_testa")
				e.accesi = [_pezzo(e.pivot, _mesh.sfera, _mat.lente, Vector3(0, 0.115, 0.52), Vector3.ONE * 0.07, false)]   # la fiammella che aspetta
			_: e.corpo = _modello(n, INTERE[tipo])
		if tipo in Difendi.COMANDI: _cerchio(n, 0.48); (n.get_child(n.get_child_count() - 1) as MeshInstance3D).material_override = _mat.verde   # queste le usa un soldato
		if tipo == SIRENA or tipo == CARICA: e.led = _pezzo(n, _mesh.sfera, _mat.led, Vector3(0, 1.22, 0) if tipo == SIRENA else Vector3(0.07, 0.36, 0.05), Vector3.ONE * 0.055, false)
		n.rotation.y = _verso(c, tipo, difese); _viste[c] = e; _danno(e); _stato(e, d)


## Muri, cancelli e reti si voltano: in fila con quelli accanto, se no di traverso alla strada dal generatore.
func _verso(c: Vector2i, tipo: int, difese: Dictionary) -> float:
	if tipo not in [CANCELLO, Difendi.Difesa.CAVALLO]: return 0.0
	var fila := func(a: Vector2i) -> bool: return difese.has(a) and int(difese[a].tipo) in [BARRICATA, SACCHI, CANCELLO, ELETTRICA, Difendi.Difesa.CAVALLO, Difendi.Difesa.RICCIO]
	var su := int(fila.call(c + Vector2i.UP)) + int(fila.call(c + Vector2i.DOWN)); var lato := int(fila.call(c + Vector2i.LEFT)) + int(fila.call(c + Vector2i.RIGHT))
	if su != lato: return PI / 2 if su > lato else 0.0
	return PI / 2 if _gen_cella.x > -900 and absi(c.x - _gen_cella.x) > absi(c.y - _gen_cella.y) else 0.0


## Il cancello aperto, la sirena che ha gia suonato.
func _stato(e: Dictionary, d: Dictionary) -> void:
	if int(e.tipo) == CANCELLO: (e.corpo as MeshInstance3D).mesh = load("res://mappe/modelli/d_%s_m.res" % ("cancello_aperto" if d.get("aperto", false) else "cancello"))


## La testa del lanciafiamme verso la fila che brucia; da dove esce la fiamma.
func punta(c: Vector2i, a: Vector3) -> void:
	if not _viste.has(c) or _viste[c].pivot == null: return
	var p: Node3D = _viste[c].pivot; var d := a - p.global_position; p.rotation.y = atan2(d.x, d.z) - (_viste[c].nodo as Node3D).rotation.y
func bocca(c: Vector2i) -> Vector3: return (_viste[c].pivot as Node3D).to_global(Vector3(0, 0.115, 0.52)) if _viste.has(c) and _viste[c].pivot != null else Mappa.at(c) + Vector3(0, 0.7, 0)


## Le regole scrivono "vita"; filo e mina ce l'hanno a 0 perche si consumano da soli, ma finche sono in elenco ci sono.
func _hp(d: Dictionary) -> int: return maxi(int(d.vita), 2 if int(Difendi.voce(d.tipo).vita) == 0 else 0)


## Chi non ha corrente sta fermo e al buio: niente fascio e niente scariche.
func corrente(rete: Dictionary) -> void:
	for c: Vector2i in _viste:
		var e: Dictionary = _viste[c]; e.viva = rete.has(c) or int(e.tipo) not in Difendi.ELETTRICHE
		for n: Node3D in e.accesi: n.visible = e.viva
		if not e.viva and e.led != null and int(e.tipo) == SIRENA: (e.led as Node3D).visible = false
		if not e.viva: for a: Node3D in e.archi: a.visible = false


func pulisci() -> void:
	for c in _viste: (_viste[c].nodo as Node3D).queue_free()
	_viste.clear()
	for c in _macerie: _macerie[c].queue_free()
	_macerie.clear(); mirini([])
	for n in _lampi: if is_instance_valid(n): n.queue_free()
	_lampi.clear()
	if _gen != null: _gen.queue_free(); _gen = null; _gen_cella = Vector2i(-999, -999)


func _modello(n: Node3D, nome: String) -> MeshInstance3D: return _pezzo(n, load("res://mappe/modelli/d_%s_m.res" % nome), materiale, Vector3.ZERO, Vector3.ONE)


func _maceria(c: Vector2i, nome: String) -> void:
	if _macerie.has(c): _macerie[c].queue_free()
	var n := Node3D.new(); n.position = Mappa.at(c); add_child(n); _modello(n, nome); _macerie[c] = n


## Piu ne prende, piu si piega e affonda. A meta vita la barricata perde le assi e il muretto i sacchi.
func _danno(e: Dictionary) -> void:
	var n: Node3D = e.nodo; var tutta := int(Difendi.voce(e.tipo).vita); var k := 1.0 - clampf(float(e.hp) / maxi(tutta, 1), 0.0, 1.0) if tutta > 0 and int(e.tipo) not in Difendi.TERRA else 0.0
	n.rotation.z = 0.13 * k * (1.0 if float(e.fase) > 3.0 else -1.0); n.position.y = float(e.base_y) - 0.05 * k
	if int(e.tipo) in [BARRICATA, SACCHI] and k >= 0.5: (e.corpo as MeshInstance3D).mesh = load("res://mappe/modelli/d_%s_m.res" % ("barricata_rovinata" if int(e.tipo) == BARRICATA else "sacchi_rovinati"))


## La manata: la difesa trema.
func trema(c: Vector2i) -> void:
	if not _viste.has(c) or not is_inside_tree(): return
	var n: Node3D = _viste[c].nodo; var p := Mappa.at(c); var tw := n.create_tween()
	for i in 4: tw.tween_property(n, "position:x", p.x + [0.07, -0.05, 0.03, 0.0][i], 0.05)


## Colpo o piazzamento: anello e bagliore brevi sulla casella.
func lampo(cella: Vector2i, colore: Color) -> void:
	if not is_inside_tree(): return
	var n := Node3D.new(); n.position = Mappa.at(cella) + Vector3(0, 0.25, 0); add_child(n); _lampi.append(n)
	var m := _velo(Color(colore, 0.75))
	var anello := _pezzo(n, _torus(0.42, 0.50), m, Vector3(0, -0.18, 0), Vector3.ONE, false)
	var sfera := _pezzo(n, _mesh.sfera, m, Vector3.ZERO, Vector3.ONE * 0.35, false)
	var tw := n.create_tween(); tw.set_parallel(true)
	tw.tween_property(anello, "scale", Vector3(2.2, 1.0, 2.2), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sfera, "scale", Vector3.ONE * 1.15, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.38)
	tw.chain().tween_callback(func() -> void: _lampi.erase(n); n.queue_free())


## Anello a terra e barra sopra il generatore: verde, ambra o rossa secondo la vita rimasta.
func generatore(cella: Vector2i, vita: int, massima: int) -> void:
	if _gen == null or _gen_cella != cella:
		if _gen != null: _gen.queue_free()
		_gen = Node3D.new(); _gen.position = Mappa.at(cella); add_child(_gen); _gen_cella = cella
		_gen_anello = _pezzo(_gen, _torus(0.58, 0.66), _mat.verde, Vector3(0, 0.04, 0), Vector3.ONE, false)
		_pezzo(_gen, _mesh.cubo, _mat.fondo_barra, Vector3(0, 1.62, 0), Vector3(0.94, 0.13, 0.05), false)
		_gen_pieno = _pezzo(_gen, _mesh.cubo, _mat.verde, Vector3(0, 1.62, 0.035), Vector3(0.88, 0.085, 0.02), false)
	var k := clampf(float(vita) / float(maxi(massima, 1)), 0.0, 1.0)
	var m: Material = _mat.verde if k > 0.5 else (_mat.ambra if k > 0.25 else _mat.rosso)
	_gen_anello.material_override = m; _gen_pieno.material_override = m
	_gen_pieno.scale.x = maxf(0.88 * k, 0.001); _gen_pieno.position.x = -0.44 * (1.0 - k)
	_gen.visible = vita > 0


## Dove cadranno le bombe del mortaio: un anello rosso che batte.
func mirini(celle: Array) -> void:
	for n in _mirini: n.queue_free()
	_mirini.clear()
	for c: Vector2i in celle:
		var n := Node3D.new(); n.position = Mappa.at(c); add_child(n); _mirini.append(n)
		_pezzo(n, _torus(1.40, 1.47), _mat.rosso, Vector3(0, 0.05, 0), Vector3.ONE, false); _pezzo(n, _torus(0.24, 0.30), _mat.rosso, Vector3(0, 0.05, 0), Vector3.ONE, false)
var _mirini: Array[Node3D] = []


## La lingua di fuoco del lanciafiamme: globi che partono dalla bocca, crescono e si spengono in fondo alla fila.
func getto(da: Vector3, a: Vector3) -> void:
	if not is_inside_tree(): return
	var luce := OmniLight3D.new(); luce.light_color = Color(1.0, 0.55, 0.18); luce.light_energy = 5.0; luce.omni_range = 5.0; luce.position = da.lerp(a, 0.4); add_child(luce); var tl := luce.create_tween(); tl.tween_interval(0.45); tl.tween_property(luce, "light_energy", 0.0, 0.35); tl.tween_callback(luce.queue_free)
	for i in 34:
		var m := _velo([Color(1.0, 0.80, 0.36, 0.55), Color(1.0, 0.45, 0.10, 0.50), Color(0.95, 0.24, 0.05, 0.42)][i % 3]); var x := _pezzo(self, _mesh.sfera, m, da, Vector3.ONE * 0.10, false); x.visible = false
		var fine := a + Vector3(randf_range(-0.34, 0.34), randf_range(-0.12, 0.42), randf_range(-0.34, 0.34)); var tw := x.create_tween(); tw.tween_interval(i * 0.016); tw.tween_property(x, "visible", true, 0.0)
		tw.tween_property(x, "position", fine, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(x, "scale", Vector3.ONE * randf_range(0.42, 0.80), 0.34); tw.tween_property(m, "albedo_color:a", 0.0, 0.22); tw.parallel().tween_property(x, "position:y", fine.y + 0.35, 0.22); tw.tween_callback(x.queue_free)


# --- pezzi condivisi ---

func _pezzo(su: Node3D, mesh: Mesh, mat: Material, dove: Vector3, scala: Vector3, ombra := true) -> MeshInstance3D:
	var x := MeshInstance3D.new(); x.mesh = mesh; x.material_override = mat; x.position = dove; x.scale = scala
	if not ombra: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	su.add_child(x); return x


func _torus(interno: float, esterno: float) -> TorusMesh:
	var chiave := "torus_%s_%s" % [interno, esterno]
	if not _mesh.has(chiave):
		var t := TorusMesh.new(); t.inner_radius = interno; t.outer_radius = esterno; t.rings = 24; t.ring_segments = 6
		_mesh[chiave] = t
	return _mesh[chiave]


func _cerchio(su: Node3D, raggio: float) -> void:
	_pezzo(su, _torus(raggio - 0.035, raggio), _mat.cerchio, Vector3(0, 0.03, 0), Vector3.ONE, false)


# --- faro e recinzione: modello piu le luci ---

func _faro(n: Node3D, accesi: Array) -> Node3D:
	_cerchio(n, 0.46); _modello(n, "faro_base")
	var pivot := Node3D.new(); pivot.position.y = 1.40; n.add_child(pivot)
	_modello(pivot, "faro_testa").rotation.y = PI / 2   # il fascio di qui guarda +X
	var lente := _pezzo(pivot, _mesh.sfera, _mat.lente, Vector3(0.125, 0.118, 0), Vector3(0.03, 0.21, 0.21), false); lente.rotation.z = -0.28
	var cono := _pezzo(pivot, _mesh.cono, _mat.cono, Vector3(0.08, 0.11, 0) + Vector3(0.85, -0.53, 0) * 0.72, Vector3.ONE, false)
	cono.rotation.z = 1.01   # bocca larga in basso e in fuori, stretta sulla lente
	var luce := OmniLight3D.new(); luce.light_color = Color(1.0, 0.82, 0.50); luce.light_energy = 1.15
	luce.omni_range = 3.4; luce.shadow_enabled = false; luce.position = Vector3(0.45, 0.10, 0); pivot.add_child(luce)
	accesi.append_array([lente, cono, luce])
	return pivot


func _elettrica(n: Node3D) -> Array:
	_modello(n, "recinzione")
	var archi: Array = []
	for i in 3:
		var arco := _pezzo(n, _mesh.cubo, _mat.elettrico, Vector3(-0.26 + i * 0.26, 0.57, 0.07), Vector3(0.018, 0.34, 0.018), false)
		arco.rotation.z = 0.65 if i % 2 == 0 else -0.65; archi.append(arco)
	return archi


## Solo vita leggera: LED che pulsa, archi che scoccano, faro che gira, torretta che scruta.
func _process(_dt: float) -> void:
	if _viste.is_empty(): return
	var t := Time.get_ticks_msec() / 1000.0
	for c in _viste:
		var e: Dictionary = _viste[c]; var fase := float(e.fase)
		if not e.get("viva", true): continue
		match int(e.tipo):
			ELETTRICA:
				var archi: Array = e.archi
				for i in archi.size():
					var arco: MeshInstance3D = archi[i]
					arco.visible = fmod(t * 7.0 + fase + float(i) * 0.37, 1.0) < 0.55
					arco.scale.y = 0.30 + 0.10 * sin(t * 23.0 + fase + float(i) * 2.1)
			CARICA, SIRENA: (e.led as Node3D).visible = fmod(t * 1.3 + fase, 1.0) < (0.35 if int(e.tipo) == CARICA else 0.6)
			FARO:
				var pivot: Node3D = e.pivot
				if pivot != null: pivot.rotation.y = fase + t * 0.45

class_name DifeseVista
extends Node3D
## Le difese piazzate di Difendi o Muori sulla mappa: solo vista, le regole stanno in carte/difendi.gd.
## Modelli procedurali leggeri (niente asset esterni), materiali e mesh condivisi, ombre spente sui pezzi piccoli.
## Tipi: 0 barricata, 1 sacchi, 2 filo spinato, 3 mina, 4 torretta, 5 faro, 6 recinzione elettrica.

const BARRICATA := 0
const SACCHI := 1
const FILO := 2
const MINA := 3
const TORRETTA := 4
const FARO := 5
const ELETTRICA := 6
const RIPETITORE := 7
const TESTA_TORRETTA := 0.545    # perno della testa, come in GadgetVista
const AZZURRO := Color(0.35, 0.80, 1.0)

var materiale: Material          # materiale dei modelli p_* (torretta), lo passa la partita come a GadgetVista
## Quello che resta per terra quando una difesa cade.
const MACERIE := {BARRICATA: "barricata_giu", FILO: "filo_spinato_rotto", MINA: "mina_pressione_esplosa", TORRETTA: "torretta_giu", RIPETITORE: "ripetitore_giu"}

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
		if hp <= 0 or tipo < BARRICATA or tipo > RIPETITORE: continue
		if _viste.has(c) and int(_viste[c].tipo) == tipo:
			_viste[c].hp = hp; _danno(_viste[c]); continue
		if _viste.has(c): (_viste[c].nodo as Node3D).queue_free()
		if _macerie.has(c): _macerie[c].queue_free(); _macerie.erase(c)
		var n := Node3D.new(); n.position = Mappa.at(c); add_child(n)
		var e := {nodo = n, tipo = tipo, hp = hp, base_y = n.position.y, fase = float(abs(hash(c)) % 628) / 100.0, led = null, archi = [], pivot = null, testa = null}
		match tipo:
			BARRICATA: e.corpo = _modello(n, "barricata")
			SACCHI: _sacchi(n)
			FILO: _modello(n, "filo_spinato")
			MINA: _modello(n, "mina_pressione")
			TORRETTA: _cerchio(n, 0.60)   # il corpo e la testa che mira li mette gia GadgetVista
			FARO: e.pivot = _faro(n)
			ELETTRICA: e.archi = _elettrica(n)
			RIPETITORE: _modello(n, "ripetitore")
		_viste[c] = e; _danno(e)


## Le regole scrivono "vita"; filo e mina ce l'hanno a 0 perche si consumano da soli, ma finche sono in elenco ci sono.
func _hp(d: Dictionary) -> int: return maxi(int(d.vita), 2 if int(Difendi.voce(d.tipo).vita) == 0 else 0)


func pulisci() -> void:
	for c in _viste: (_viste[c].nodo as Node3D).queue_free()
	_viste.clear()
	for c in _macerie: _macerie[c].queue_free()
	_macerie.clear()
	for n in _lampi: if is_instance_valid(n): n.queue_free()
	_lampi.clear()
	if _gen != null: _gen.queue_free(); _gen = null; _gen_cella = Vector2i(-999, -999)


func _modello(n: Node3D, nome: String) -> MeshInstance3D: return _pezzo(n, load("res://mappe/modelli/d_%s_m.res" % nome), materiale, Vector3.ZERO, Vector3.ONE)


func _maceria(c: Vector2i, nome: String) -> void:
	if _macerie.has(c): _macerie[c].queue_free()
	var n := Node3D.new(); n.position = Mappa.at(c); add_child(n); _modello(n, nome); _macerie[c] = n


## Piu ne prende, piu si piega e affonda. La barricata a meta vita perde le assi.
func _danno(e: Dictionary) -> void:
	var n: Node3D = e.nodo; var tutta := int(Difendi.voce(e.tipo).vita); var k := 1.0 - clampf(float(e.hp) / maxi(tutta, 1), 0.0, 1.0) if tutta > 0 and int(e.tipo) != FILO else 0.0
	n.rotation.z = 0.13 * k * (1.0 if float(e.fase) > 3.0 else -1.0); n.position.y = float(e.base_y) - 0.05 * k
	if e.get("corpo") != null and k >= 0.5: (e.corpo as MeshInstance3D).mesh = load("res://mappe/modelli/d_barricata_rovinata_m.res")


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


# --- i sette modelli ---

func _sacchi(n: Node3D) -> void:
	var file := [[-0.30, 0.0, 0.30], [-0.15, 0.15], [-0.28, 0.02, 0.30]]
	for r in 3:
		for i in file[r].size():
			var s := _pezzo(n, _mesh.sfera, _mat.tela if (r + i) % 2 == 0 else _mat.tela_scura,
				Vector3(file[r][i], 0.10 + r * 0.155, (0.05 if r == 1 else -0.02) + (0.03 if i % 2 else -0.03)),
				Vector3(0.37, 0.19, 0.27))
			s.rotation.y = 0.18 * float((r * 3 + i) % 3 - 1)


func _faro(n: Node3D) -> Node3D:
	_cerchio(n, 0.46)
	_pezzo(n, _mesh.cil, _mat.metallo_scuro, Vector3(0, 0.06, 0), Vector3(0.34, 0.12, 0.34))
	_pezzo(n, _mesh.cil, _mat.metallo, Vector3(0, 0.78, 0), Vector3(0.07, 1.45, 0.07))
	var pivot := Node3D.new(); pivot.position.y = 1.52; n.add_child(pivot)
	_pezzo(pivot, _mesh.cubo, _mat.metallo_scuro, Vector3(0.10, 0, 0), Vector3(0.30, 0.05, 0.05), false)
	_pezzo(pivot, _mesh.cubo, _mat.metallo_scuro, Vector3(0.28, -0.03, 0), Vector3(0.20, 0.22, 0.26))
	_pezzo(pivot, _mesh.sfera, _mat.lente, Vector3(0.39, -0.03, 0), Vector3(0.08, 0.17, 0.20), false)
	var cono := _pezzo(pivot, _mesh.cono, _mat.cono, Vector3(0.28, -0.03, 0) + Vector3(0.85, -0.53, 0) * 0.72, Vector3.ONE, false)
	cono.rotation.z = 1.01   # bocca larga in basso e in fuori, stretta sulla lente
	var luce := OmniLight3D.new(); luce.light_color = Color(1.0, 0.82, 0.50); luce.light_energy = 1.15
	luce.omni_range = 3.4; luce.shadow_enabled = false; luce.position = Vector3(0.45, -0.05, 0); pivot.add_child(luce)
	return pivot


func _elettrica(n: Node3D) -> Array:
	for lato in [-0.42, 0.42]:
		_pezzo(n, _mesh.cil, _mat.metallo_scuro, Vector3(lato, 0.42, 0), Vector3(0.06, 0.84, 0.06))
		for i in 2:
			_pezzo(n, _mesh.cil, _mat.bianco, Vector3(lato, 0.42 + i * 0.32, 0), Vector3(0.11, 0.07, 0.11), false)
		_pezzo(n, _mesh.sfera, _mat.elettrico, Vector3(lato, 0.88, 0), Vector3.ONE * 0.07, false)
	for i in 2:
		var filo := _pezzo(n, _mesh.cil, _mat.elettrico, Vector3(0, 0.42 + i * 0.32, 0), Vector3(0.025, 0.86, 0.025), false)
		filo.rotation.z = PI / 2
	var archi: Array = []
	for i in 3:
		var arco := _pezzo(n, _mesh.cubo, _mat.elettrico, Vector3(-0.26 + i * 0.26, 0.58, 0), Vector3(0.018, 0.34, 0.018), false)
		arco.rotation.z = 0.65 if i % 2 == 0 else -0.65; archi.append(arco)
	return archi


## Solo vita leggera: LED che pulsa, archi che scoccano, faro che gira, torretta che scruta.
func _process(_dt: float) -> void:
	if _viste.is_empty(): return
	var t := Time.get_ticks_msec() / 1000.0
	for c in _viste:
		var e: Dictionary = _viste[c]; var fase := float(e.fase)
		match int(e.tipo):
			ELETTRICA:
				var archi: Array = e.archi
				for i in archi.size():
					var arco: MeshInstance3D = archi[i]
					arco.visible = fmod(t * 7.0 + fase + float(i) * 0.37, 1.0) < 0.55
					arco.scale.y = 0.30 + 0.10 * sin(t * 23.0 + fase + float(i) * 2.1)
			FARO:
				var pivot: Node3D = e.pivot
				if pivot != null: pivot.rotation.y = fase + t * 0.45

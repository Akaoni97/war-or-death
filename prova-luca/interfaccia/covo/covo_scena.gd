class_name CovoScena
extends ComandoScena
## Il Covo in 3D: una stanza sola, vista di fronte. In fondo la rastrelliera con le armi vere, a destra i soldi (la pila cresce con la cassa) e il mercato nero, a sinistra giubbotti e kit, e la bacheca coi tre colpi.
## Tutto quello che e uguale al Comando sta in comando_scena.gd.

const VISTE_COVO := {
	"base": {da = Vector3(0, 5.4, 14.6), a = Vector3(0, 1.02, 0.45), fov = 29.0},
	"ufficio": {da = Vector3(-2.27, 1.62, 1.75), a = Vector3(-2.27, 1.36, -1.9), fov = 34.0, zona = Z.FUORI, scatola = AABB(Vector3(-3.05, 0.88, -1.9), Vector3(1.55, 1.18, 0.05))},
	"armeria": {da = Vector3(0.80, 1.72, 3.5), a = Vector3(0.86, 1.22, -1.9), fov = 42.0, zona = Z.FUORI, scatola = AABB(Vector3(-1.34, 0.62, -1.9), Vector3(4.50, 1.48, 0.10))},
	"magazzino": {da = Vector3(-4.05, 1.75, 2.9), a = Vector3(-4.02, 0.98, -1.4), fov = 40.0, zona = Z.FUORI, scatola = AABB(Vector3(-5.50, 0.0, -1.85), Vector3(2.32, 2.12, 0.55))},
	"cassa": {da = Vector3(2.75, 1.85, 1.55), a = Vector3(4.35, 0.50, -1.25), fov = 40.0, zona = Z.FUORI, scatola = AABB(Vector3(3.74, 0.0, -1.65), Vector3(1.75, 1.05, 0.95))},
	"mercato": {da = Vector3(1.70, 1.85, 4.20), a = Vector3(4.30, 0.95, 1.30), fov = 40.0, zona = Z.FUORI, scatola = AABB(Vector3(4.05, 0.0, 0.85), Vector3(1.60, 1.30, 1.4))}}
const POSTI_COVO := [[Vector3(-3.35, 0, 0.75), 18.0], [Vector3(-1.05, 0, 0.55), -12.0], [Vector3(0.15, 0, 1.20), 6.0], [Vector3(1.35, 0, 0.45), 14.0], [Vector3(2.55, 0, 1.15), -16.0], [Vector3(-2.15, 0, 1.45), 8.0]]
const DAVANTI_COVO := {"armeria": [Vector3(2.72, 0, -0.35), -26.0], "magazzino": [Vector3(-2.82, 0, -0.25), -30.0], "mercato": [Vector3(2.75, 0, 1.75), 66.0]}
const MAZZETTE := 420                # quante se ne vedono al massimo: oltre lo dice la cifra
const OGNI := 15                     # dollari per mazzetta

var _pila: MultiMeshInstance3D


func _init() -> void: super(); muri.free(); muri = CovoMuri.new(); viaggio.free(); viaggio = ViaggioCovo.new()
func _viste() -> Dictionary: return VISTE_COVO
func _missioni() -> Array: return Rapine.FILA
func _scritto(i: int) -> String: return Rapine.FILA[i].breve
func _dove_foglio(i: int) -> Vector3: return Vector3(-2.71 + i * 0.445, 1.44, DIETRO + 0.05)


# --- la stanza

func _tutta(l: OmniLight3D) -> OmniLight3D: l.light_cull_mask = 0xFFFFF; return l


func _aria() -> void:
	var w := WorldEnvironment.new(); var e := Environment.new(); w.environment = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.006, 0.006, 0.008); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.62, 0.60, 0.66); e.ambient_light_energy = 0.46; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-52, -24, 0); l.light_color = Color(0.86, 0.86, 0.96); l.light_energy = 0.42; l.shadow_enabled = _ombre; l.set_meta("ombra", true); l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 30; l.shadow_blur = 1.6; add_child(l)
	const CALDA := Color(1.0, 0.70, 0.40)
	for q: Array in [[Vector3(0.10, 2.35, 0.75), CALDA, 3.6, 5.6], [Vector3(-4.35, 2.30, 0.05), Color(0.90, 0.95, 1.0), 2.2, 3.7], [Vector3(4.45, 2.30, -0.15), Color(1.0, 0.78, 0.48), 2.6, 3.8]]:
		_lampada(q[0], q[1]); var o := _tutta(_luce(q[0] - Vector3(0, 0.16, 0), q[1], q[2], q[3], Z.FUORI)); o.shadow_enabled = _ombre and q[0].x > 0.0 and q[0].x < 1.0; o.set_meta("ombra", o.shadow_enabled)
	_tutta(_luce(Vector3(4.75, 1.95, 1.9), Color(0.95, 0.22, 0.12), 1.6, 2.6, Z.FUORI)); _tutta(_luce(Vector3(-2.27, 2.25, -0.75), Color(1.0, 0.85, 0.62), 0.45, 2.0, Z.FUORI)); _tutta(_luce(Vector3(4.45, 0.75, -0.25), Color(0.55, 1.0, 0.42), 0.55, 1.7, Z.FUORI))


func _lampada(dove: Vector3, c: Color) -> void:
	for q: Array in [[Vector3(0, 0.26, 0), 0.008, 0.008, 0.50, Color(0.03, 0.03, 0.03), 1.0], [Vector3.ZERO, 0.05, 0.22, 0.13, Color(0.09, 0.05, 0.03), 1.0], [Vector3(0, -0.06, 0), 0.05, 0.05, 0.05, c.lightened(0.35), 1.7]]:
		var n := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = q[1]; m.bottom_radius = q[2]; m.height = q[3]; m.radial_segments = 20; m.rings = 0; n.mesh = m; n.material_override = Pedina.glow(q[4], q[5]); n.position = dove + q[0]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)


func _mobili() -> void:
	_metti("p_munizioni_m", Vector3(-0.72, 0, -1.58), 6, 0.62); _metti("p_cassa_armi_m", Vector3(1.55, 0, -1.52), -5, 0.62); _metti("p_scatoloni_m", Vector3(-5.05, 0, 0.45), 12, 0.8)
	_metti("p_divano_m", Vector3(-5.10, 0, 1.75), 78, 0.85); _metti("p_pronto_soccorso_m", Vector3(-3.98, 2.18, DIETRO + 0.10), 0, 1.0); _metti("p_taniche_m", Vector3(5.38, 0, -0.15), -20, 0.8); _metti("p_gomme_m", Vector3(-3.55, 0, 2.35), 0, 0.7)
	# sul banco del mercato: una valigetta, una pistola e qualche mazzetta
	var g := Transform3D(Basis(Vector3.UP, CovoMuri.BANCO_GRADI), CovoMuri.BANCO + Vector3(0, 0.795, 0))
	for x: Array in [[Carte.Id.GIUBBOTTO, Vector3(-0.72, 0, 0.0), 14.0], [Carte.Id.GRANATA, Vector3(-0.28, 0, 0.12), -10.0], [Carte.Id.KIT, Vector3(0.72, 0, -0.05), 8.0]]: var n := OggettiComando.nuovo(x[0], _uber); n.transform = g * Transform3D(Basis(Vector3.UP, deg_to_rad(x[2])), x[1]) * Transform3D(Basis.from_scale(n.scale), Vector3.ZERO); add_child(n)
	var a := MeshInstance3D.new(); a.mesh = ArmaAddosso.senza_guanti("volpe"); a.material_override = _uber; a.transform = g * Transform3D(Basis(Vector3.UP, PI / 2 + 0.2) * Basis(Vector3.BACK, PI / 2), Vector3(0.22, 0.05, 0.12)); add_child(a)
	_scritta("MERCATO NERO", Vector3(5.735, 2.02, -0.55), 0.0036, Color(1.0, 0.28, 0.16)).rotation_degrees.y = -90
	_scritta("IL COVO", Vector3(0, -0.31, 2.99), 0.0038, Color(0.80, 0.58, 0.30))


## La squadra, e dietro al banco chi vende: cappotto scuro e niente nome.
func _gente() -> void:
	for r: int in Estrazione.ASPETTI.slice(0, quanti): pedine.append(_pedina(r, Estrazione.SERVIZIO))
	var blu := _divisa; _divisa = _mappa.make_material(Color(0.20, 0.13, 0.08), 0.05, false); _divisa.set_shader_parameter("fog_on", 0.0); var p := _pedina(Unit.Role.SHADOW, ""); _divisa = blu; _sta(p, Vector3(5.30, 0, 1.10), -49.0, Z.FUORI); _di_guardia.append(p); _schiera()


func _braciere() -> void: pass
func _guardie() -> void: pass
func _brace() -> void: pass
func _accendi() -> void: pass


func _schiera() -> void:
	for i in pedine.size():
		if vista == "base": pedine[i].visible = true; _sta(pedine[i], POSTI_COVO[i][0], POSTI_COVO[i][1], Z.FUORI); continue
		pedine[i].visible = i == _scelto and DAVANTI_COVO.has(vista)      # nelle viste da vicino solo chi si veste: gli altri starebbero davanti
		if pedine[i].visible: _sta(pedine[i], DAVANTI_COVO[vista][0], DAVANTI_COVO[vista][1], Z.FUORI)


# --- quello che c'e in casa

func aggiorna(a: Armadio) -> void:
	for n in _cose.get_children(): _cose.remove_child(n); n.queue_free()
	armi.clear(); roba.clear(); var lunghe := []; var corte := []
	for n: String in Armeria.ARMI: if a.armi.has(n): (lunghe if _lunga(n) else corte).append(n)
	_appendi(lunghe, a, GRIGLIA, Vector2(-0.72, 1.80), Vector2(1.10, 0.39), 1.0); _appendi(corte, a, PISTOLE, Vector2(2.36, 1.80), Vector2(0.50, 0.39), 0.44); _riempi(a)
	for i in pedine.size():
		var p: Dictionary = a.posti[i]; var mano := PreparazioneEstrazione._in_mano(p); var altra: String = p.altra if mano == p.arma else p.arma
		if pedine[i].arma.nome != mano: pedine[i].prendi(mano)
		pedine[i].porta(altra); _sta(pedine[i], pedine[i].position, rad_to_deg(pedine[i]._yaw), Z.FUORI)
	for g: GeometryInstance3D in _cose.find_children("*", "GeometryInstance3D", true, false): g.layers = ComandoMuri.strato(Z.FUORI)
	_soldi((a as Covo).dollari)


## Giubbotti e piastre in basso, medicine in mezzo, il resto sopra: prima quello che si vende qui, poi quello che si trova.
func _riempi(a: Armadio) -> void:
	var ids := []
	for id: int in Covo.ROBA.keys() + Carte.ELENCO.keys(): if a.roba.has(id) and id not in ids: ids.append(id)
	for i in mini(ids.size(), CovoMuri.COLONNE * CovoMuri.PIANI.size()):
		var x: float = CovoMuri.SCAFFALE + CovoMuri.PASSO * (i % CovoMuri.COLONNE + 0.5); var y: float = CovoMuri.PIANI[[1, 2, 0][i / CovoMuri.COLONNE]]
		for k in mini(a.roba[ids[i]], COPIE): var n := OggettiComando.nuovo(ids[i], _uber); n.position = Vector3(x + (0.0 if a.roba[ids[i]] == 1 else -0.17 + 0.34 * (k % 2)), y, DIETRO + (0.42 if k < 2 else 0.18)); n.rotation_degrees.y = [4.0, -7.0, 6.0, -3.0][k]; _cose.add_child(n)
		roba.append({id = ids[i], scatola = AABB(Vector3(x - 0.35, y - 0.02, DIETRO + 0.5), Vector3(0.70, 0.46, 0.02))})


## Le mazzette sul pallet, una ogni pochi dollari, e un sacco accanto ogni mille.
func _bianco() -> Color: return Color(0.40, 0.355, 0.27)
func _soldi(quanti: int) -> void:
	if _pila == null:
		_pila = MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = _mazzetta(); m.instance_count = MAZZETTE; _pila.multimesh = m; add_child(_pila); var r := RandomNumberGenerator.new(); r.seed = 4; const G := Vector2i(7, 6)
		for i in MAZZETTE:
			var piano := i / (G.x * G.y); var k := i % (G.x * G.y); var p := Vector3(3.90 + (k % G.x) * 0.172, 0.145 + piano * 0.052, -0.82 - (k / G.x) * 0.135)
			m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf_range(-0.10, 0.10)), p + Vector3(r.randf_range(-0.008, 0.008), 0, r.randf_range(-0.008, 0.008)))); m.set_instance_color(i, Color.WHITE.darkened(r.randf_range(0.0, 0.28)))
	_pila.multimesh.visible_instance_count = clampi(ceili(quanti / float(OGNI)), 0, MAZZETTE)
	for i in mini(quanti / 1000, 5): var s := SaccoSoldi.nuovo([0.95, 0.88, 0.92, 0.86, 0.9][i]); s.position = [Vector3(5.32, 0, -1.45), Vector3(5.30, 0, -1.02), Vector3(3.52, 0, -1.02), Vector3(5.34, 0, -0.62), Vector3(3.50, 0, -0.62)][i]; s.rotation.y = 0.7 * i; _cose.add_child(s)


static var _fatta: ArrayMesh
static func _mazzetta() -> ArrayMesh:
	if _fatta != null: return _fatta
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[Vector3(0.155, 0.048, 0.072), Color(0.28, 0.42, 0.25)], [Vector3(0.036, 0.0505, 0.0745), Color(0.78, 0.72, 0.55)]]:
		var b := BoxMesh.new(); b.size = q[0]; var a := b.get_mesh_arrays(); st.set_color(q[1])
		for i: int in a[Mesh.ARRAY_INDEX]: st.set_normal(a[Mesh.ARRAY_NORMAL][i]); st.add_vertex(a[Mesh.ARRAY_VERTEX][i])
	_fatta = st.commit(); _fatta.surface_set_material(0, OggettiComando._materiale()); return _fatta


## Un colpo ancora chiuso e un foglio al buio.
func chiudi_fogli(aperti: Array) -> void: for i in _segni.size(): _segni[i].visible = aperti[i]

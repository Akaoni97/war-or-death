class_name AmbienteFavela
extends Node3D
## La favela viva: polvere nel sole basso, fumo della brace, aquiloni sopra i tetti, una lampadina che cede. Solo immagini.
## Come AmbienteUffici: sopra la mappa, si spegne da Impostazioni, voce Atmosfera.

const BRACE := [Vector3(17.35, 0.55, 0.35), Vector3(6.65, 0.55, 15.65)]
const AQUILONI := [[Vector3(19.5, 1.3, 2.4), Vector3(26.0, 7.0, -4.0), Color(0.82, 0.16, 0.10)], [Vector3(4.5, 1.3, 13.6), Vector3(-3.5, 6.2, 9.0), Color(0.10, 0.40, 0.62)]]   # da dove parte il filo, dove vola

var guasti := 0
var _luci := {}               # nome -> [luce, forza di partenza]
var _mano := Ambiente.new()   # solo per i suoi disegni: polvere, fumo, scintille. Fermo e fuori dal gruppo: non e lui l'atmosfera
var _scintille: CPUParticles3D
var _voli: Array[Node3D] = []
var _t := 0.0
var _tra := 5.0
var _dal := -1.0              # secondi dall'inizio del guasto, sotto zero = va bene
var _caso := RandomNumberGenerator.new()
const Vento := preload("res://effetti/vento_favela.gd")
var _vento: Vento

func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize(); add_child(_mano); _mano.set_process(false)
	for l: Light3D in m.find_children("*", "OmniLight3D", true, false): if l.position.distance_to(MappaFavela.LAMPADINE[0]) < 0.1: _luci["lampadina"] = [l, l.light_energy]
	var d := DettagliFavela.new(); m.add_child(d); d.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	var e: Effetti = get_parent().get("effetti")
	if e != null: e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
	_vento = d.vento
	if e != null: _vento.collega(e.danni)
	var polvere := {tinta = Color(1.0, 0.80, 0.52, 0.50), vita = 12.0, deriva = Vector3(0.8, -0.20, 0.5), ondeggia = 0.28}
	for r in [[Rect2(0.5, 4, 8, 8), 60], [Rect2(8, 3.5, 8, 9), 70], [Rect2(15.5, 4, 8, 8), 60]]: _mano._sciame(AABB(Vector3(r[0].position.x, 0.5, r[0].position.y), Vector3(r[0].size.x, 2.6, r[0].size.y)), r[1], Effetti.ALONE, polvere, Vector2(0.03, 0.08))
	for p in BRACE: _mano._sciame(AABB(p - Vector3(0.12, 0, 0.12), Vector3(0.24, 0.05, 0.24)), 9, Effetti.FUMO, {tinta = Color(0.62, 0.58, 0.56, 0.28), luce = 0.0, vita = 5.0, deriva = Vector3(0.5, 1.5, 0.2), ondeggia = 0.12, crescita = Vector2(0.35, 1.5)}, Vector2(0.3, 0.6))
	for a in AQUILONI: _voli.append(_aquilone(a[2]))
	_scintille = _mano._fai_scintille(); _scintille.position = MappaFavela.LAMPADINE[0]; _vola(); aggiorna()


func aggiorna() -> void:
	visible = Ambiente.attiva; set_process(Ambiente.attiva); _dal = -1.0
	if is_instance_valid(_vento): _vento.aggiorna()
	for k: String in _luci: _forza(k, 1.0)


func _process(dt: float) -> void:
	_t += dt; _vola()
	if _dal >= 0.0:
		_dal += dt; _forza("lampadina", Ambiente.tremolio(_dal))
		if _dal > 1.6: _dal = -1.0; _forza("lampadina", 1.0); _tra = _caso.randf_range(9.0, 20.0)
	else:
		_tra -= dt
		if _tra <= 0.0: _dal = 0.0; guasti += 1; _scintille.restart()


func _forza(k: String, f: float) -> void: _luci[k][0].light_energy = _luci[k][1] * f


## Rombo di carta con la coda: due facce, niente ombra. Vola fuori dal campo, non copre mai la partita.
func _aquilone(c: Color) -> Node3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [Vector3(0, 0.42, 0), Vector3(0.32, 0.08, 0), Vector3(0, -0.42, 0), Vector3(-0.32, 0.08, 0)]
	for t in [[0, 1, 3, c], [1, 2, 3, Color(0.85, 0.68, 0.22)]]: st.set_color(t[3]); for i in 3: st.set_normal(Vector3.BACK); st.add_vertex(p[t[i]])
	for k in 6: st.set_color(c if k % 2 else Color(0.8, 0.78, 0.7)); var y := -0.5 - 0.16 * k; for v in [Vector3(-0.05, y, 0), Vector3(0.05, y, 0), Vector3(sin(k * 1.3) * 0.08, y - 0.12, 0.02)]: st.set_normal(Vector3.BACK); st.add_vertex(v)
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.9
	var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n


func _vola() -> void:
	for i in _voli.size():
		var t := _t * 0.5 + i * 2.7; var p: Vector3 = AQUILONI[i][1] + Vector3(sin(t) * 1.1, sin(t * 1.7) * 0.5, cos(t * 0.8) * 0.7); _voli[i].position = p; _voli[i].rotation = Vector3(-0.35, 0.3 + sin(t) * 0.3, sin(t * 1.3) * 0.35)

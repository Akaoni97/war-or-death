class_name AmbienteSupermercato
extends Node3D
## Il supermercato vivo: polvere nella navata, un neon che cede, freddo che esce dai frigoriferi, danni che restano. Solo immagini.
## Come Ambiente: si appoggia sopra la mappa, trova le luci dalla posizione, si spegne da Impostazioni, voce Atmosfera.

const GUASTO := Vector3(15.4, 2.7, 4.8)    # il neon che cede: e uno di MappaSupermercato.NEON
const VAPORE := [Rect2(17.2, 6.2, 1.6, 0.6), Rect2(17.2, 11.2, 1.6, 0.6)]   # sopra i frigoriferi a isola

var guasti := 0
var _neon: OmniLight3D; var _forza := 1.0
var _lampioni := []           # [luce, posizione]
var _mano := Ambiente.new()   # solo per i suoi disegni: polvere, fumo, scintille. Fermo e fuori dal gruppo: non e lui l'atmosfera
var _scintille: CPUParticles3D
var _tra := 5.0
var _dal := -1.0              # secondi dall'inizio del guasto, sotto zero = va bene
var _caso := RandomNumberGenerator.new()


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize(); add_child(_mano); _mano.set_process(false)
	for l: Light3D in m.find_children("*", "OmniLight3D", true, false): if l.position.distance_to(GUASTO) < 0.1: _neon = l; _forza = l.light_energy
	for l: Light3D in m.find_children("*", "SpotLight3D", true, false): for p in MappaSupermercato.LAMPIONI: if l.position.distance_to(p) < 0.1: _lampioni.append([l, p])
	var d := DettagliSupermercato.new(); m.add_child(d); d.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	var e: Effetti = get_parent().get("effetti")
	if e != null:
		e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
		var merce := preload("res://effetti/merce.gd").new()
		merce.name = "Merce"
		add_child(merce)
		merce.prepara(m,e.danni)
		if m is MappaSupercolpo:
			var extra := preload("res://effetti/supercolpo_be084.gd").new()
			e.danni.add_child(extra)
			extra.prepara(e.danni)
		e.danni.ceduto.connect(_ceduto); e.danni.intero.connect(func() -> void: for l in _lampioni: l[0].visible = true)
	_mano._sciame(AABB(Vector3(10.2, 0.6, 3.0), Vector3(3.6, 1.9, 12.0)), 110, Effetti.ALONE, {tinta = Color(1.0, 0.80, 0.55, 0.55), vita = 11.0, deriva = Vector3(0.3, -0.35, 0.4), ondeggia = 0.22}, Vector2(0.035, 0.085))
	for r: Rect2 in VAPORE: _mano._sciame(AABB(Vector3(r.position.x, 0.60, r.position.y), Vector3(r.size.x, 0.04, r.size.y)), 18, Effetti.FUMO, {tinta = Color(0.62, 0.82, 0.92, 0.26), luce = 0.0, vita = 4.0, deriva = Vector3(0.05, 0.28, 0.45), ondeggia = 0.10, crescita = Vector2(0.5, 1.3)}, Vector2(0.35, 0.6))
	# Standard Magazzino: polvere anche su casse e corsie laterali, freddo che esce dalle porte.
	for centro in [Vector3(5.8, 1.0, 6.5), Vector3(5.8, 1.0, 11.5), Vector3(9.0, 1.2, 9.0), Vector3(15.0, 1.2, 9.0)]: _mano._sciame(AABB(centro - Vector3(1.4, 0.35, 1.0), Vector3(2.8, 0.8, 2.0)), 26, Effetti.ALONE, {tinta = Color(1.0, 0.82, 0.58, 0.42), vita = 9.0, deriva = Vector3(0.22, -0.28, 0.30), ondeggia = 0.18}, Vector2(0.03, 0.07))
	for porta in [Vector3(19.7, 0.35, 8.5), Vector3(19.7, 0.35, 9.5), Vector3(4.3, 0.35, 8.5)]: _mano._sciame(AABB(porta - Vector3(0.25, 0.2, 0.45), Vector3(0.5, 0.45, 0.9)), 10, Effetti.FUMO, {tinta = Color(0.70, 0.84, 0.92, 0.18), luce = 0.0, vita = 3.5, deriva = Vector3(-0.25, 0.18, 0.12), ondeggia = 0.08, crescita = Vector2(0.45, 1.15)}, Vector2(0.28, 0.5))
	_scintille = _mano._fai_scintille(); _scintille.position = GUASTO; aggiorna()


func aggiorna() -> void:
	visible = Ambiente.attiva; set_process(Ambiente.attiva); _neon.light_energy = _forza; _dal = -1.0


func _process(dt: float) -> void:
	if _dal >= 0.0:
		_dal += dt; _neon.light_energy = _forza * Ambiente.tremolio(_dal)
		if _dal > 1.6: _dal = -1.0; _neon.light_energy = _forza; _tra = _caso.randf_range(7.0, 16.0)
	else:
		_tra -= dt
		if _tra <= 0.0: _dal = 0.0; guasti += 1; _scintille.restart()


## Il lampione crollato si spegne.
func _ceduto(nome: String, dove: Vector3, giu: bool) -> void:
	if nome != "p_lampione_m" or not giu: return
	for l in _lampioni: if Vector2(l[1].x - dove.x, l[1].z - dove.z).length() < 1.0: l[0].visible = false

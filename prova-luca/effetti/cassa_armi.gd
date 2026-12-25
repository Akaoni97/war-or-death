class_name CassaArmi
extends Node3D
## La cassa armi: il contenitore di tutto cio che si apre in partita (Nicholas, 25/12/2026). Le casse di legno restano solo ripari.
## Chiusa: un modello solo, con l'anello della serratura acceso. Mentre si apre: corpo, quattro petali e serratura. Vuota: tutto fuso in un modello solo, spento.
## E quadrata: da che parte la si apre e indifferente. La scena la dirige AperturaCassa; quando mostrarla vuota lo decide la partita (solo se chi guarda lo sa).

const NOME := "p_cassa_armi_m"
const CHIUSA := preload("res://mappe/modelli/p_cassa_armi_m.res")
const CORPO := preload("res://mappe/modelli/p_cassa_armi_aperta_m.res")
const PETALO := preload("res://mappe/modelli/p_cassa_armi_petalo_m.res")
const RUOTA := preload("res://mappe/modelli/p_cassa_armi_serratura_m.res")
# le misure di strumenti/cassa_armi.py
const ORLO := 0.560
const COLMO := 0.650
const PENDE := 0.183            # di quanto scende il coperchio andando dal centro all'orlo
const CERNIERA := Vector3(0, 0.568, 0.378)
const VANO := Vector2(0.292, 0.292)
const BORDO := Vector2(0.408, 0.408)
const LATI: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]   # dove guarda ogni petalo
const LARGO := 112.0            # gradi di un petalo che ha spazio davanti
const STRETTO := 84.0           # contro un muro o un altro oggetto resta in piedi
const SOLLEVA := 12.0           # quanto cedono mentre il ferro fa leva
const AMBRA := Color(1.0, 0.50, 0.07)

var cassa: MeshInstance3D
var gradi: Array[float] = [LARGO, LARGO, LARGO, LARGO]
var vuota := false
var in_moto := false
var _anello := MeshInstance3D.new()
var _petali: Array[Node3D] = []
var _ruota: MeshInstance3D
var _bagliore: MeshInstance3D
static var _acceso: Material
static var _fuse := {}          # gradi dei quattro petali -> modello


## n: il modello sulla mappa. Un petalo si apre del tutto solo se la casella davanti e libera.
static func su(n: MeshInstance3D, c: Vector2i, b: Board) -> CassaArmi:
	var x := CassaArmi.new(); x.cassa = n; n.add_child(x)
	for i in 4:
		var v := c + LATI[i]; if not b.in_bounds(v) or b.has_wall(c, v) or b.is_crate(v) or b.quota(v) > b.quota(c): x.gradi[i] = STRETTO
	if _acceso == null: _acceso = Pedina.glow(AMBRA, 1.35)
	var t := TorusMesh.new(); t.inner_radius = 0.056; t.outer_radius = 0.076; t.rings = 20; t.ring_segments = 6
	x._anello.mesh = t; x._anello.material_override = _acceso; x._anello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x._anello.position.y = COLMO + 0.026; x.add_child(x._anello)
	return x


## Senza scena: partita nuova, o una cassa che si scopre gia aperta da altri.
func mostra(e_vuota: bool) -> void:
	if in_moto or vuota == e_vuota: return
	vuota = e_vuota; cassa.mesh = _fusa() if vuota else CHIUSA; _anello.visible = not vuota


## L'anello sul coperchio dice il genere della cassa (carte/punti.gd). null = ambra, come tutte.
func colora(m: Material) -> void: _anello.material_override = m if m != null else _acceso


## Partita nuova, anche nel mezzo di un'apertura.
func richiudi() -> void: _via(); in_moto = false; vuota = true; mostra(false)


# --- la scena

func comincia() -> void:
	in_moto = true; cassa.mesh = CORPO
	for i in 4:
		var giro := Node3D.new(); giro.rotation.y = PI / 2 * i; add_child(giro); var perno := Node3D.new(); perno.position = CERNIERA; giro.add_child(perno)
		var p := MeshInstance3D.new(); p.mesh = PETALO; p.material_override = cassa.material_override; p.position = -CERNIERA; perno.add_child(p); _petali.append(perno)
	_ruota = MeshInstance3D.new(); _ruota.mesh = RUOTA; _ruota.material_override = cassa.material_override; add_child(_ruota)
	# la luce che filtra dalle fessure prima che ceda
	var q := QuadMesh.new(); q.size = VANO * 2; q.orientation = PlaneMesh.FACE_Y; var m := Pedina.glow(Color.BLACK, 1.0); m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_bagliore = MeshInstance3D.new(); _bagliore.mesh = q; _bagliore.material_override = m; _bagliore.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _bagliore.position.y = ORLO - 0.012; add_child(_bagliore)


## Il ferro fa leva: petali e serratura si sollevano appena. q da 0 a 1.
func forza(q: float) -> void:
	for p in _petali: p.rotation.x = deg_to_rad(SOLLEVA) * q
	_ruota.position.y = 0.060 * q; _anello.position.y = COLMO + 0.026 + 0.060 * q; _luce(2.0 * q)


## La serratura e saltata: i petali scattano uno dopo l'altro, quello davanti a chi apre per ultimo.
func scatta(q: float, davanti: int) -> void:
	_ruota.visible = false; _anello.visible = false; _luce(2.0 * (1.0 - smoothstep(0.0, 0.30, q)))
	for i in 4:
		var dopo: float = [0.30, 0.16, 0.0, 0.10][posmod(i - davanti, 4)]; var u := clampf((q - dopo) / 0.70, 0.0, 1.0); var x := u - 1.0
		_petali[i].rotation.x = deg_to_rad(lerpf(SOLLEVA, gradi[i], 1.0 + 2.9 * x * x * x + 1.9 * x * x))   # va oltre e torna: molle vere


func finisci() -> void:
	if in_moto: _via(); in_moto = false; vuota = false; mostra(true)


func _luce(q: float) -> void: _bagliore.visible = q > 0.01; _bagliore.material_override.albedo_color = Color(AMBRA.r, AMBRA.g, AMBRA.b) * q


func _via() -> void:
	if _petali.is_empty(): return
	for p in _petali: p.get_parent().queue_free()
	_petali.clear(); _ruota.queue_free(); _bagliore.queue_free(); _anello.position.y = COLMO + 0.026


## Il petalo verso chi la apre.
func davanti(chi: Vector3) -> int:
	var d := cassa.global_transform.basis.inverse() * (chi - cassa.global_position); return (0 if d.z > 0.0 else 2) if absf(d.z) >= absf(d.x) else (1 if d.x > 0.0 else 3)


## Aperta per sempre: un modello solo, cosi pesa come prima.
func _fusa() -> Mesh:
	var k := str(gradi); if _fuse.has(k): return _fuse[k]
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.append_from(CORPO, 0, Transform3D.IDENTITY)
	for i in 4: s.append_from(PETALO, 0, Transform3D(Basis(Vector3.UP, PI / 2 * i), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(gradi[i])), CERNIERA) * Transform3D(Basis.IDENTITY, -CERNIERA))
	_fuse[k] = s.commit(); return _fuse[k]

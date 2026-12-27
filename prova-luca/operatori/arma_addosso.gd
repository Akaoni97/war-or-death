class_name ArmaAddosso
extends BoneAttachment3D
## La seconda arma di un operatore (carte/battaglia_armi.gd), appesa alle sue ossa: di traverso sulla schiena, sopra a zaini e lanciagranate; quelle corte nella fondina, sulla coscia destra.
## E lo stesso modello di quando la impugna, senza i guanti.

const CORTA := 0.46            # metri: fin qui sta nella fondina
const SCHIENA := {Unit.Role.MEDIC: 0.325, Unit.Role.ENGINEER: 0.310, Unit.Role.GRENADIER: 0.355, Unit.Role.SHADOW: 0.235, Unit.Role.BREACHER: 0.330, Unit.Role.FIELD_MEDIC: 0.325, Unit.Role.RESCUER: 0.325}   # quanto sporge il carico di chi non sta a 0,285
const COSCIA := 0.095          # quanto sta in fuori la fondina

static var _nude := {}         # arma -> il modello senza guanti
var nome := ""
var _m := MeshInstance3D.new()


func _init() -> void: add_child(_m)


static func senza_guanti(quale: String) -> Mesh:
	if _nude.has(quale): return _nude[quale]
	var m := ArmaInMano.modello(quale); var a := m.surface_get_arrays(0); var ossa: PackedInt32Array = a[Mesh.ARRAY_BONES]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var per := ossa.size() / v.size(); var resta := PackedInt32Array(); var bb := AABB()
	for i in range(0, ix.size(), 3):
		if ossa[ix[i] * per] in [Scheletro.MANO_S, Scheletro.MANO_D]: continue
		for k in 3: var p := v[ix[i + k]]; bb = bb.expand(p) if not resta.is_empty() else AABB(p, Vector3.ZERO); resta.append(ix[i + k])
	a[Mesh.ARRAY_INDEX] = resta; a[Mesh.ARRAY_BONES] = null; a[Mesh.ARRAY_WEIGHTS] = null
	var n := ArrayMesh.new(); n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(0)); n.set_meta("ingombro", bb); _nude[quale] = n; return n


## ossa: gia preparate. Va chiamata dopo averla messa sotto lo scheletro.
func appendi(quale: String, ruolo: int, ossa: Scheletro, mat: Material) -> void:
	nome = quale; _m.mesh = senza_guanti(quale); _m.material_override = mat; var bb: AABB = _m.mesh.get_meta("ingombro"); var g := ossa.g; var dove := Vector3.ZERO; var canna := Vector3.ZERO; var alto := Vector3.ZERO
	if bb.size.z <= CORTA:
		bone_idx = Scheletro.TR; canna = (g[Scheletro.J_GIR] - g[Scheletro.J_ANR]).normalized(); alto = (Vector3.BACK - canna * canna.dot(Vector3.BACK)).normalized()   # BACK = +Z: davanti al soldato
		dove = g[Scheletro.J_ANR].lerp(g[Scheletro.J_GIR], 0.34) + Vector3(-COSCIA, 0, 0) - g[Scheletro.J_ANR]
	else:
		var k := -1.0 if ruolo == Unit.Role.GRENADIER else 1.0   # lui ha gia il lanciagranate in quel verso: si incrociano
		bone_idx = Scheletro.CHS; canna = Vector3(0.50 * k, -0.866, 0); alto = Vector3(0.866 * k, 0.50, 0); dove = Vector3(0, 1.21, -SCHIENA.get(ruolo, 0.285) - 0.035) - g[Scheletro.J_VITA]
	var b := Basis(alto.cross(canna), alto, canna); _m.transform = Transform3D(b, dove - b * Vector3(0, bb.get_center().y * 0.6, bb.get_center().z))


func materiale(m: Material, ombra: int) -> void: _m.material_override = m; _m.cast_shadow = ombra

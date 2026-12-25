class_name ArmaInMano
extends MeshInstance3D
## L'arma di un operatore con i guanti che la stringono (strumenti/armi.py e man.py), cucita sulle ossa di chi la tiene (scheletro.gd).
## Sta nel suo sistema: calcio nell'origine, canna verso +Z, alto +Y. I numeri di gioco sono in carte/armeria.gd.

## I punti salvati in ogni modello, nello stesso ordine di armi.py.
enum {SINISTRA, DESTRA, BOCCA, ESPELLE, CARICA, MANETTA, ARRETRA, TRACOLLA, PALMO_S, PALMO_D, GX, GY, GZ, CALCIO}

static func modello(quale: String) -> Mesh: return load("res://operatori/armi/a_%s_m.res" % quale)

var nome := ""
var punti := PackedVector3Array()
var _ossa: Scheletro
var _nastro: MeshInstance3D      # le munizioni dell'Orso, dallo zaino all'arma


## Da chiamare con lo scheletro gia preparato. corta: pistola, la cinghia resta sul petto.
func impugna(quale: String, ossa: Scheletro, corta := false) -> void:
	nome = quale; _ossa = ossa; mesh = modello(quale); punti = mesh.get_meta("punti")
	ossa.monta([punti[SINISTRA], punti[DESTRA]] as Array[Vector3], [punti[PALMO_S], punti[PALMO_D]] as Array[Vector3], Vector3.INF if corta else punti[TRACOLLA])
	var da := Transform3D(ossa.sua, ossa.g[Scheletro.J_ARMA]); skin = Skin.new()
	for i in ossa.get_bone_count(): skin.add_bind(i, ossa.get_bone_rest(i).affine_inverse() * da)
	skeleton = get_path_to(ossa); extra_cull_margin = 1.2


## Il nastro del Pesante: un pezzo a parte, nel sistema del soldato, che si vede solo con l'Orso.
func nastro(si: bool) -> void:
	if not si:
		if _nastro != null: _nastro.queue_free(); _nastro = null
		return
	if _nastro == null: _nastro = MeshInstance3D.new(); _nastro.mesh = load("res://operatori/modelli/nastro_m.res"); add_child(_nastro)
	_nastro.skin = _ossa.create_skin_from_rest_transforms(); _nastro.skeleton = _nastro.get_path_to(_ossa); _nastro.material_override = material_override; _nastro.extra_cull_margin = 1.2


## Quanto e lunga dal calcio, in metri del modello: chi cade non la infila nel pavimento.
func lunga() -> float: return punti[BOCCA].z + 0.01 if not punti.is_empty() else 0.82

## La punta della canna adesso, nel mondo.
func bocca() -> Vector3: return _ossa.global_transform * _ossa.dell_arma(punti[BOCCA])
func espulsione() -> Vector3: return _ossa.global_transform * _ossa.dell_arma(punti[ESPELLE])

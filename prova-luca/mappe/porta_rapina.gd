class_name PortaRapina
extends Node3D
## La porta chiusa di un colpo del Bottino, e i sacchi che ci stanno dietro: pezzi per le mappe che non hanno un caveau vero (Negozietto, Supercolpo). Ferro o pannello bianco da cella, un battente per bordo, gira sul cardine e si appoggia al muro.

const APRE_IN := 1.5
const ALTA := 1.02
var battenti: Array[Node3D] = []
var spie: Array[MeshInstance3D] = []
var centro := Vector3.ZERO


## bordi: [fuori, dentro] per ogni battente. fredda: la porta di una cella frigo.
static func nuova(bordi: Array, y: float, fredda: bool) -> PortaRapina:
	var n := PortaRapina.new(); n._costruisci(bordi, y, fredda); return n


func _costruisci(bordi: Array, y: float, fredda: bool) -> void:
	var corpo := _tinta(Color(0.70, 0.76, 0.78) if fredda else Color(0.20, 0.23, 0.26), 0.35 if fredda else 0.75); var bordo := _tinta(Color(0.40, 0.46, 0.50) if fredda else Color(0.31, 0.34, 0.37), 0.7); var giallo := _tinta(Color(0.72, 0.52, 0.08), 0.1)
	for i in bordi.size():
		var a := Vector3(bordi[i][0].x + 0.5, y, bordi[i][0].y + 0.5); var z := Vector3(bordi[i][1].x + 0.5, y, bordi[i][1].y + 0.5); var m := (a + z) / 2; centro += m / bordi.size()
		var lungo := Vector3.RIGHT if is_equal_approx(a.x, z.x) else Vector3.BACK; var verso := 1.0 if i == 0 else -1.0      # il primo ha il cardine a sinistra, il secondo a destra
		var c := Node3D.new(); c.position = m - lungo * 0.47 * verso; c.basis = Basis(lungo * verso, Vector3.UP, (lungo * verso).cross(Vector3.UP)); add_child(c); battenti.append(c)
		_pezzo(c, Vector3(0.92, ALTA, 0.09), corpo, Vector3(0.47, ALTA / 2, 0))
		for f in [-1.0, 1.0]:
			for h in [0.06, ALTA - 0.06]: _pezzo(c, Vector3(0.92, 0.07, 0.02), bordo, Vector3(0.47, h, 0.052 * f))
			_pezzo(c, Vector3(0.05, 0.34, 0.05), bordo, Vector3(0.82, 0.52, 0.085 * f)); _pezzo(c, Vector3(0.88, 0.05, 0.012), giallo, Vector3(0.47, 0.24, 0.052 * f))
			if fredda: _pezzo(c, Vector3(0.24, 0.30, 0.014), _tinta(Color(0.10, 0.16, 0.20), 0.1, 0.15), Vector3(0.42, 0.68, 0.050 * f))
			var s := _pezzo(c, Vector3(0.05, 0.05, 0.03), Pedina.glow(EstrazioneVista.CHIUSA, 2.0), Vector3(0.70, 0.62, 0.055 * f)); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; spie.append(s)


static func _tinta(c: Color, metallo: float, ruvido := 0.5) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.metallic = metallo; m.roughness = ruvido; return m
static func _pezzo(su: Node3D, g: Vector3, mat: Material, p: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = g; var n := MeshInstance3D.new(); n.mesh = b; n.material_override = mat; n.position = p; su.add_child(n); return n


var _da: Array[Basis] = []
func apri(subito := false) -> void:
	if _da.is_empty(): for b in battenti: _da.append(b.basis)
	for s in spie: s.material_override = Pedina.glow(EstrazioneVista.APERTA, 2.0)
	for i in battenti.size():
		var a := _da[i]; var giro := func(k: float) -> void: battenti[i].basis = a.rotated(Vector3.UP, 1.75 * k * (1.0 if i == 0 else -1.0))
		if subito or not is_inside_tree(): giro.call(1.0)
		else: create_tween().tween_method(giro, 0.0, 1.0, APRE_IN - 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func aperta() -> bool: return not _da.is_empty() and not battenti[0].basis.is_equal_approx(_da[0])


func chiudi() -> void:
	for i in _da.size(): battenti[i].basis = _da[i]
	for s in spie: s.material_override = Pedina.glow(EstrazioneVista.CHIUSA, 2.0)


## I sacchi in vista su una mappa: casella -> nodo, come MappaBanca.sacchi. alto: quanto sta su da terra (la cassa sul bancone).
static func sacchi(m: Node3D, posti: Dictionary, y: float, alti: Dictionary) -> Dictionary[Vector2i, Node3D]:
	var out: Dictionary[Vector2i, Node3D] = {}; var r := RandomNumberGenerator.new(); r.seed = 7
	for c: Vector2i in posti:
		if posti[c] != Estrazione.Genere.SACCO: continue
		var n := SaccoSoldi.nuovo(1.25 if not alti.has(c) else 1.0); n.position = Vector3(c.x + 0.5, y + alti.get(c, 0.14), c.y + 0.5); n.rotation.y = r.randf_range(-0.6, 0.6); m.add_child(n); out[c] = n
		if not alti.has(c): for i in 4: _pezzo(m, Vector3(0.78, 0.035, 0.15), _tinta(Color(0.34, 0.23, 0.13), 0.0, 0.9), Vector3(c.x + 0.5, y + 0.12, c.y + 0.2 + 0.2 * i))     # un bancale basso
		if not alti.has(c): for i in 2: _pezzo(m, Vector3(0.08, 0.10, 0.76), _tinta(Color(0.26, 0.17, 0.10), 0.0, 0.9), Vector3(c.x + 0.2 + 0.6 * i, y + 0.05, c.y + 0.5))
	return out

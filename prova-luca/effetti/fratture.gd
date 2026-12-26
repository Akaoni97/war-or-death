extends RefCounted
## Rilievi sulle superfici colpite. Coordinate locali: seguono il dondolio del riparo.
## Un disegno per supporto, nessun aggiornamento nei fotogrammi senza colpi.
const LIMITE := 48
const SOGLIA := 0.18
const TINTE := {
	"muro": Color("857c6d"), "legno": Color("a5733f"),
	"metallo": Color("808c97"), "sacco": Color("978a6c"),
	"terra": Color("5a4130"), "vetro": Color("a1ceda")
}
var zone: Array[Dictionary] = []
var strati := {}
var in_attesa := {}
var materiale := ShaderMaterial.new()
var radice: Node3D
var caso := RandomNumberGenerator.new()

func prepara(padre: Node3D, nebbia: Texture2D, dimensione: Vector2) -> void:
	radice = padre
	materiale.shader = preload("res://effetti/fratture.gdshader")
	materiale.set_shader_parameter("map_size", dimensione)
	if nebbia != null: materiale.set_shader_parameter("fog_map", nebbia)

func pulisci() -> void:
	for n in strati:
		if is_instance_valid(strati[n]): strati[n].queue_free()
	strati.clear()
	in_attesa.clear()
	zone.clear()

func stacca(n: Node3D) -> void:
	in_attesa.erase(n)
	if strati.has(n):
		strati[n].queue_free()
		strati.erase(n)
	for i in range(zone.size() - 1, -1, -1):
		if zone[i].n == n: zone.remove_at(i)

func incidi(r: Dictionary, forza: float, scoppio := false) -> void:
	var nome: String = r.get("nome", "")
	if nome in ["p_cassa_m", "p_barile_m"]: return # hanno gia una geometria dedicata
	var tipo: String = r.cosa
	if nome in ["p_monitor_m", "p_faro_m", "p_riflettore_m"]: tipo = "vetro"
	if nome in ["p_cassa_armi_m", "p_sedie_m"]: tipo = "legno"
	if tipo not in TINTE: return
	var n: Node3D = r.nodo if r.nodo != null else radice
	var t := Transform3D.IDENTITY if n == radice else n.transform
	var p: Vector3 = t.affine_inverse() * r.pos
	var normale: Vector3 = (t.basis.transposed() * r.normale).normalized()
	var z := {}
	var distanza := SOGLIA
	for q in zone:
		if q.n != n or q.tipo != tipo or normale.dot(q.normale) < 0.94: continue
		if r.has("limiti") and q.limiti != r.limiti: continue
		var delta: Vector3 = t.basis * (p - q.p)
		if absf(delta.dot(r.normale)) > 0.035 or delta.length() >= distanza: continue
		distanza = delta.length()
		z = q
	if z.is_empty():
		if zone.size() == LIMITE:
			var vecchia: Dictionary = zone.pop_front()
			_prenota(vecchia.n)
		z = {n=n, p=p, normale=normale, tipo=tipo, energia=0.0, bruciato=false,
			limiti=r.get("limiti"), seme=hash(p), vertici=PackedVector3Array(), colori=PackedColorArray(), facce=PackedVector3Array()}
		zone.append(z)
	else:
		zone.erase(z)
		zone.append(z)
	var prima := float(z.energia)
	z.energia = minf(6.0, prima + (3.0 if scoppio else clampf(forza, 0.7, 2.0)))
	if prima == z.energia and (not scoppio or z.bruciato): return
	z.bruciato = z.bruciato or scoppio
	_disegna(z, r, t)
	_prenota(n)

# Una sola ricostruzione per supporto anche quando arrivano 26 raggi insieme.
func _prenota(n: Node3D) -> void:
	if in_attesa.is_empty(): _pubblica.call_deferred()
	in_attesa[n] = true

func _pubblica() -> void:
	for n in in_attesa:
		if is_instance_valid(n): _aggiorna(n)
	in_attesa.clear()

func _aggiorna(n: Node3D) -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var f := PackedVector3Array()
	for z in zone:
		if z.n != n: continue
		v.append_array(z.vertici)
		c.append_array(z.colori)
		f.append_array(z.facce)
	if v.is_empty():
		if strati.has(n):
			strati[n].queue_free()
			strati.erase(n)
		return
	if not strati.has(n):
		var corpo := MeshInstance3D.new()
		corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corpo.material_override = materiale
		n.add_child(corpo)
		strati[n] = corpo
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_NORMAL] = f
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	strati[n].mesh = m

func _tri(z: Dictionary, a: Vector3, b: Vector3, c: Vector3, tinta: Color) -> void:
	var f := (b - a).cross(c - a).normalized()
	if f.dot(z.normale) > 0:
		var scambio := b
		b = c
		c = scambio
	else: f = -f
	z.vertici.append(a)
	z.vertici.append(b)
	z.vertici.append(c)
	for i in 3:
		z.facce.append(f)
		z.colori.append(tinta)

# Il primo vuoto arresta la crepa, anche su scaffali, spigoli e feritoie.
func _pieno(r: Dictionary, p: Vector3, asse: Vector3) -> bool:
	if r.has("limiti"): return r.limiti.grow(0.001).has_point(p)
	if r.get("triangoli") != null:
		return not r.triangoli.intersect_segment(p + asse * 0.024, p - asse * 0.024).is_empty()
	return r.nodo == null

func _disegna(z: Dictionary, r: Dictionary, t: Transform3D) -> void:
	z.vertici.clear()
	z.colori.clear()
	z.facce.clear()
	caso.seed = z.seme
	var n: Vector3 = r.normale
	var inv := t.basis.inverse()
	var su := Vector3.RIGHT if absf(n.y) > 0.85 else Vector3.UP
	var x := su.cross(n).normalized()
	var y := inv * n.cross(x)
	x = inv * x
	var asse := inv * n
	var tipo: String = z.tipo
	var tinta: Color = TINTE[tipo]
	if z.bruciato: tinta = tinta.darkened(0.48)
	tinta.a = 0.78 if tipo == "metallo" else 0.0
	var raggio: float = (0.034 + 0.014 * z.energia) * float({"muro":1.25, "metallo":0.74, "terra":1.45, "vetro":0.55}.get(tipo, 1.0))
	var centro: Vector3 = z.p + asse * 0.003
	var bordo: Array[Vector3] = []
	var cresta: Array[Vector3] = []
	var fondo: Array[Vector3] = []
	var passi := 31 if tipo in ["muro", "terra"] else 22
	var fase := caso.randf() * TAU
	for i in passi:
		var ang := fase + TAU * i / passi
		var d := x * cos(ang) + y * sin(ang)
		if tipo == "legno": d = x * cos(ang) * 0.56 + y * sin(ang) * 1.65
		if tipo == "sacco": d = x * cos(ang) * 1.3 + y * sin(ang) * 0.65
		var irregolare := 1.0 + 0.16 * sin(ang * 3.0) + 0.13 * cos(ang * 5.0)
		var via := d * raggio * irregolare * caso.randf_range(0.68, 1.22)
		var ultimo := Vector3.ZERO
		for k in range(1, 5):
			var q := via * (k / 4.0)
			if not _pieno(r, z.p + q, asse): break
			ultimo = q
		bordo.append(centro + ultimo)
		fondo.append(centro + ultimo * (caso.randf_range(0.55, 0.78) if tipo in ["muro", "terra"] else caso.randf_range(0.21, 0.45)))
		var h := caso.randf_range(0.035, 0.25) * raggio
		if tipo == "metallo" and i % 3 == 0: h *= 2.0
		if tipo in ["muro", "terra"]: h *= 0.45   # orlo basso: rialzato sembrava un fiore
		cresta.append(centro + ultimo * (caso.randf_range(0.80, 0.93) if tipo in ["muro", "terra"] else caso.randf_range(0.48, 0.72)) + asse * h)
	for i in passi:
		var j := (i + 1) % passi
		if bordo[i] == centro or bordo[j] == centro: continue
		var ombra := tinta.darkened(caso.randf_range(0.68, 0.92))
		_tri(z, centro, fondo[i], fondo[j], tinta.darkened(0.91))
		_tri(z, fondo[i], fondo[j], cresta[i], ombra)
		_tri(z, fondo[j], cresta[i], cresta[j], tinta.darkened(caso.randf_range(0.51, 0.85)))
		_tri(z, cresta[i], bordo[i], bordo[j], tinta.darkened(caso.randf_range(0.08, 0.54)))
		_tri(z, cresta[i], bordo[j], cresta[j], tinta.darkened(caso.randf_range(0.02, 0.38)))
	if tipo in ["terra", "muro"]:
		# Scaglie e grumi irregolari oltre il labbro del cratere.
		for i in 15:
			var ang := caso.randf() * TAU
			var q := centro + (x * cos(ang) + y * sin(ang)) * raggio * caso.randf_range(0.92, 1.75)
			var g := caso.randf_range(0.023, 0.136) * raggio
			var a := q - x * g
			var b := q + y * g
			var c := q + (x - y) * g
			if not (_pieno(r, a, asse) and _pieno(r, b, asse) and _pieno(r, c, asse)): continue
			var cima := q + asse * g * 0.7
			_tri(z, a, b, cima, tinta.darkened(0.35))
			_tri(z, b, c, cima, tinta.darkened(0.6))
			_tri(z, c, a, cima, tinta.darkened(0.2))
	if tipo == "terra": return
	for i in (12 if tipo == "vetro" else 7):
		var ang := fase + i * 2.4
		if tipo in ["legno", "sacco"]: ang = PI * i + (PI / 2 if tipo == "legno" else 0.0) + caso.randf_range(-0.22, 0.22)
		var lungo := x * cos(ang) + y * sin(ang)
		var lato := y * cos(ang) - x * sin(ang)
		var tratto := raggio * caso.randf_range(0.21, 0.52)
		if tipo in ["metallo","sacco"]: tratto *= 0.57
		if tipo == "vetro": tratto *= 1.85
		var colore := tinta.darkened(0.74) if tipo != "vetro" else tinta
		var a := centro + lungo * raggio * 0.45
		if not _pieno(r, a, asse): continue
		var larghezza := raggio * (0.035 if tipo == "vetro" else 0.058)
		for k in 6:
			var b := a + (lungo + lato * caso.randf_range(-0.53, 0.53)) * tratto
			if not _pieno(r, b, asse) or not _pieno(r, (a + b) / 2, asse): break
			if k == 3 and tipo in ["muro", "vetro"] and i % 2 == 0:
				var ramo := a + (lungo + lato * 1.35) * tratto
				var punta := ramo + (lungo * 0.25 + lato) * tratto
				if _pieno(r, ramo, asse) and _pieno(r, punta, asse):
					_tri(z, a, a + lato * larghezza, ramo, colore)
					_tri(z, ramo, ramo - lungo * larghezza * 0.6, punta, colore)
			var w := lato * larghezza * (1.0 - k / 6.0)
			_tri(z, a - w, a + w, b, colore)
			_tri(z, a + w, b + w * 0.72, b, colore)
			a = b

func stacca_parete(limiti: AABB) -> void:
	for i in range(zone.size()-1,-1,-1):
		if zone[i].limiti != null and zone[i].limiti == limiti:
			zone.remove_at(i)
	_prenota(radice)

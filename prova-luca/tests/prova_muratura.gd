extends SceneTree
const Muri := preload("res://effetti/muratura.gd")
var errori := 0

func verifica(ok: bool, testo: String) -> void:
	if not ok: errori += 1
	print("OK " if ok else "ERRORE ", testo)

# Il muro si rifa su un altro filo: si aspetta che abbia finito.
func rifatto(m: Muri) -> void:
	await process_frame
	var t0 := Time.get_ticks_msec()
	while (m.lavoro >= 0 or not m.attesa.is_empty()) and Time.get_ticks_msec() - t0 < 5000: await process_frame

func _init() -> void:
	await process_frame
	var mondo := Node3D.new()
	root.add_child(mondo)
	var m := Muri.new()
	var gruppo := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = 2
	var t := Transform3D(Basis.from_scale(Vector3(1.12,0.92,0.12)), Vector3(3.5,0.46,7))
	var u := Transform3D(Basis.from_scale(Vector3(0.12,0.92,1.12)), Vector3(1,1.46,3.5))
	mm.set_instance_transform(0,t)
	mm.set_instance_transform(1,u)
	gruppo.multimesh = mm
	gruppo.set_meta("pannelli_pieni",[t,u])
	var video := DisplayServer.get_name() != "headless"
	gruppo.material_override = StandardMaterial3D.new()
	mondo.add_child(gruppo)
	var vuoto := MultiMeshInstance3D.new()   # le mappe hanno anche gruppi di muri senza pannelli
	vuoto.multimesh = MultiMesh.new()
	vuoto.multimesh.mesh = BoxMesh.new()
	vuoto.material_override = gruppo.material_override
	mondo.add_child(vuoto)
	m.prepara(mondo,mondo,gruppo.material_override,StandardMaterial3D.new())
	verifica(m.catalogo.size() == 2, "due orientamenti e quote")
	var muro := AABB(Vector3(3,0,6.94),Vector3(1,0.92,0.12))
	var colpo := {pos=Vector3(3.5,0.72,7.06), normale=Vector3.BACK, limiti=muro}
	var fessura := colpo.duplicate()
	fessura.limiti = AABB(Vector3(3,0.31,6.94),Vector3(1,0.30,0.12))
	verifica(not m.colpo(fessura,true) and not m.colpo({},true), "feritoie e arredi esclusi")
	verifica(not m.colpo(colpo,false) and not m.colpo(colpo,false), "due impatti superficiali")
	verifica(m.colpo(colpo,false), "terzo impatto scava il muro")
	await rifatto(m)
	var k := Muri.chiave(t.origin)
	if not m.attivi.has(k):
		mondo.free()
		quit(1)
		return
	var primo: Mesh = m.attivi[k].mesh
	verifica(primo.get_surface_count()==3 and primo.surface_get_material(0)==gruppo.material_override, "finitura originale e anima")
	verifica((m.attivi[k].transform * m.attivi[k].custom_aabb).grow(0.01).encloses(t * AABB(Vector3.ONE*-0.5,Vector3.ONE)) and (m.attivi[k].transform * m.attivi[k].custom_aabb).grow(0.01).encloses(u * AABB(Vector3.ONE*-0.5,Vector3.ONE)), "stesse luci dei muri vicini")
	verifica(m.attivi.size()==1 and (not video or (mm.get_instance_transform(1).is_equal_approx(u) and not mm.get_instance_transform(0).is_equal_approx(t))), "nessuna modifica al vicino")
	var dietro := colpo.duplicate()
	dietro.normale = Vector3.FORWARD
	dietro.pos.z = 6.94
	m.colpo(dietro,true)
	m.colpo(colpo,true)
	verifica(m.attesa.size()==1, "raffica raggruppata")
	await rifatto(m)
	var nuovo: Mesh = m.attivi[k].mesh
	var vertici: PackedVector3Array = nuovo.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	var fronte := false
	var retro := false
	var limiti := true
	var quota_centrale := -INF
	# dal BE-029 la cima rotta ha un gradino di mattoni che sporge di poco piu di un centimetro
	for p in vertici:
		if p.z > 0.0 and p.z < 0.03: fronte = true
		if p.z < 0.0 and p.z > -0.03: retro = true
		if absf(p.x)<0.001: quota_centrale = maxf(quota_centrale,p.y)
		if not p.is_finite() or absf(p.z)>0.0601 or absf(p.x)>0.561 or absf(p.y)>0.475: limiti=false
	# dal BE-017 due scoppi abbassano il bordo fino a 0.41 (muratura.gd): piu in giu si aprirebbe un varco
	verifica(fronte and retro and limiti and quota_centrale > 0.04 and quota_centrale < 0.43 and nuovo!=primo, "due facce scavate e sagoma contenuta")
	verifica(m.colpo({pos=Vector3(1.06,1.45,3.5),normale=Vector3.RIGHT,limiti=AABB(Vector3(0.94,1,3),Vector3(0.12,0.92,1))},true), "muro ortogonale in quota")
	m.colpo(dietro,true)
	m.pubblica()
	verifica(m.attesa.size()==1, "un solo pannello ricostruito alla volta")
	m.togli(muro.get_center())
	verifica(not m.attivi[k].visible and not m.colpo(colpo,true),"varco aperto: niente pezzi in aria")
	m.pulisci()
	await process_frame
	verifica(m.attivi.is_empty() and mondo.get_child_count()==2 and (not video or (mm.get_instance_transform(0).is_equal_approx(t) and mm.get_instance_transform(1).is_equal_approx(u))), "partita nuova anche a rielaborazione pendente")
	var zona := {p=Vector2(0.48,0.38), forza=4, lato=1.0, nero=false}
	var bordo := m.costruisci([zona],k)
	var rotti: Array = bordo.surface_get_arrays(1)
	var uv: PackedVector2Array = rotti[Mesh.ARRAY_TEX_UV]
	var angolo := false
	var intero := false
	for i in 2:
		for v in bordo.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if v.x > 0.559 and v.y > 0.22 and v.y < 0.40 and v.z < 0.05 and v.z > 0.0: angolo = true
			if v.x < -0.559 and v.y > 0.459: intero = true
	verifica(angolo and intero,"spigolo scheggiato e bordo opposto intatto")
	verifica(uv.has(Vector2(2,0)) and uv.has(Vector2.ZERO),"laterizio localizzato e intonaco")
	var detriti: PackedVector3Array = bordo.surface_get_arrays(2)[Mesh.ARRAY_VERTEX]
	var stabili := true
	for v in detriti:
		if v.y < -0.46 or v.y > -0.39 or v.z <= 0.06 or v.z > 0.305 or absf(v.x)>0.56: stabili=false
	verifica(stabili and detriti.size()==8*45,"otto frammenti al piede della faccia colpita")
	zona.forza = 8
	var piu := m.costruisci([zona],k)
	var nuovi: PackedVector3Array = piu.surface_get_arrays(2)[Mesh.ARRAY_VERTEX]
	verifica(nuovi.size()==16*45 and nuovi.slice(0,detriti.size())==detriti,"accumulo stabile al colpo successivo")
	zona.lato = -1.0
	var opposto := m.costruisci([zona],k)
	var ok_retro := true
	for v in opposto.surface_get_arrays(2)[Mesh.ARRAY_VERTEX]:
		if v.z >= -0.06: ok_retro=false
	verifica(ok_retro,"macerie dal lato posteriore")
	var cinque := m.costruisci([zona,zona,zona,zona,zona],k)
	verifica(cinque.surface_get_arrays(2)[Mesh.ARRAY_VERTEX].size()==80*45,"massimo 80 pezzi in una sola superficie")
	mondo.free()
	quit(errori)

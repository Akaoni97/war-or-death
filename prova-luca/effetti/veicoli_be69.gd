extends Node3D
## BE-069. I pezzi provengono dai triangoli originali. I corpi sono solo scenici.
const Vetro := preload("res://effetti/vetro_be68.gd")
const LIMITE := 24
var stato := {}
var liberi: Array[RigidBody3D] = []
var rng := RandomNumberGenerator.new()
var fumi: Array[CPUParticles3D] = []
var danni: Danni

func prepara(d: Danni) -> void:
	danni = d
	rng.randomize()
	d.intero.connect(ripristina)
	set_physics_process(false)

func ripristina() -> void:
	for n in liberi: n.queue_free()
	for n in fumi: n.queue_free()
	liberi.clear()
	fumi.clear()
	stato.clear()
	set_physics_process(false)

func _physics_process(_dt: float) -> void:
	for n in liberi:
		n.visible = danni._udibile(n.position)
		if not Ambiente.attiva and not n.freeze: n.freeze = true
		elif Ambiente.attiva and n.freeze: n.freeze = false
	for i in range(fumi.size()-1,-1,-1):
		var f := fumi[i]
		f.visible = Ambiente.attiva and danni._udibile(f.position)
		if not Ambiente.attiva or (not f.emitting and f.get_meta("fine")<Time.get_ticks_msec()):
			f.queue_free()
			fumi.remove_at(i)
	if fumi.is_empty() and liberi.is_empty(): set_physics_process(false)

func impatto(r: Dictionary,forte: bool) -> void:
	var nome: String = r.get("nome","")
	if not PARTI.has(nome) or not danni.mezzi.stato.has(r.nodo): return
	var n: MeshInstance3D = r.nodo
	if not n.visible or (danni.ripari.has(n) and danni.ripari[n].stadio>0): return
	var base: Mesh = danni.mezzi.stato[n].base
	var scheda: Array = PARTI[nome]
	if base.surface_get_array_index_len(0)!=scheda[0]: return
	if not stato.has(n):
		stato[n] = {tolti={},peso=0,ultimo=base,nero=false}
	var q: Dictionary = stato[n]
	var vista := Ambiente.attiva and danni._udibile(r.pos)
	var livello: int = danni.mezzi.stato[n].stadio
	var intera: Mesh = danni.mezzi.forma(n) if livello else base
	var parti: Array = scheda[1]
	var locale: Vector3 = n.transform.affine_inverse()*r.pos
	var cambi := false
	if vista:
		q.peso = mini(14,q.peso+(5 if forte else 1))
		var candidati := []
		for i in parti.size():
			if q.tolti.has(i): continue
			var voce: Array = parti[i]
			var tipo: String = voce[0]
			var dist := locale.distance_to(voce[1])
			var minimo := 3
			match tipo:
				"vetro","faro","specchio": minimo = 1
				"ruota": minimo = 5 if forte else 8
				"portiera","carena","forche","portapacchi": minimo = 5
			if q.peso<minimo or dist>(1.65 if forte else (0.32 if minimo==1 else 0.62)): continue
			var costo := dist+rng.randf_range(0.0,0.07)
			if tipo=="ruota" and forte: costo -= 0.24
			candidati.append([costo,i])
		candidati.sort_custom(func(a,b): return a[0]<b[0])
		var ruota := false
		var budget := 4 if forte else 1
		for scelta in candidati:
			var i: int = scelta[1]
			var voce: Array = parti[i]
			if voce[0]=="ruota":
				if ruota: continue
				ruota = true
			var p: Vector3 = n.transform*voce[1]
			if not danni._udibile(p): continue
			q.tolti[i] = true
			cambi = true
			var via: Vector3 = (n.basis*(voce[1]-base.get_aabb().get_center())*Vector3(1,0,1)).normalized()
			if via.is_zero_approx(): via = Vector3.RIGHT
			if voce[0] in ["vetro","faro"]:
				Vetro.cocci(danni,p,via,12 if voce[0]=="vetro" else 5)
				danni._assestamenti.prenota("vetro",p,0.12,false)
			else:
				_stacca(n,base,voce,via,forte)
			budget -= 1
			if budget==0: break
		if q.peso>=10 and not q.nero:
			q.nero = true
			cambi = true
			_fumo(r.pos)
	if not cambi and n.mesh==q.ultimo: return
	if q.tolti.is_empty() and not q.nero:
		q.ultimo = n.mesh
		return
	var a := intera.surface_get_arrays(0)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var tratti := []
	for i in q.tolti:
		var elenco: Array = parti[i][2]
		for j in range(0,elenco.size(),2): tratti.append(Vector2i(elenco[j],elenco[j+1]))
	tratti.sort()
	var nuovo := PackedInt32Array()
	var da := 0
	for taglio in tratti:
		nuovo.append_array(ix.slice(da,taglio.x))
		da = taglio.y
	nuovo.append_array(ix.slice(da))
	a[Mesh.ARRAY_INDEX] = nuovo
	# Abbassa il lato rimasto senza appoggio. Nessun movimento della casella.
	var ruote := []
	for i in q.tolti:
		if parti[i][0]=="ruota": ruote.append(parti[i][1])
	if not ruote.is_empty():
		var vert: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var dim := base.get_aabb().size
		var raggio := Vector2(clampf(dim.x*0.72,0.36,1.6),clampf(dim.z*0.72,0.36,1.6))
		for j in vert.size():
			var calo := 0.0
			for centro: Vector3 in ruote:
				var u := Vector2(vert[j].x-centro.x,vert[j].z-centro.z)/raggio
				calo = maxf(calo,(1.0-smoothstep(0.05,1.0,u.length()))*minf(0.16,centro.y*0.72))
			vert[j].y = maxf(0.001,vert[j].y-calo)
		a[Mesh.ARRAY_VERTEX] = vert
	if q.nero:
		var tinte: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var punti: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for j in tinte.size():
			var macchia := sin(punti[j].x*13.0+punti[j].z*7.0)*0.085
			tinte[j] = tinte[j].darkened(0.68+macchia)
		a[Mesh.ARRAY_COLOR] = tinte
	var corpo := ArrayMesh.new()
	corpo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	corpo.surface_set_material(0,base.surface_get_material(0))
	danni._stacca_fori(n)
	n.mesh = corpo
	q.ultimo = corpo
	# I raggi degli impatti vedono le parti mancanti. La collisione statica dei
	# rottami rimane quella di Cedimenti, senza memorizzare tutte le combinazioni.
	for c in danni._cose:
		if c[0]==n: c[1] = null

func _stacca(n: MeshInstance3D,base: Mesh,voce: Array,via: Vector3,forte: bool) -> void:
	var a := base.surface_get_arrays(0)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var intervalli: Array = voce[2]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,intervalli.size(),2):
		for j in range(intervalli[i],intervalli[i+1]):
			var v := ix[j]
			st.set_normal(a[Mesh.ARRAY_NORMAL][v])
			st.set_color(a[Mesh.ARRAY_COLOR][v])
			st.add_vertex(a[Mesh.ARRAY_VERTEX][v]-voce[1])
	st.index()
	var pezzo := MeshInstance3D.new()
	pezzo.mesh = st.commit()
	pezzo.material_override = n.material_override
	var b := RigidBody3D.new()
	b.add_child(pezzo)
	b.collision_layer = 0
	b.collision_mask = Rottami.MONDO
	b.continuous_cd = true
	b.mass = 1.7 if voce[0]=="ruota" else 0.72
	var forma := CollisionShape3D.new()
	var g := pezzo.mesh.get_aabb().size
	var gomma: bool = voce[0]=="ruota"
	var asse := Vector3.BACK if g.z<g.x else Vector3.RIGHT
	if gomma:
		var s := CylinderShape3D.new()
		s.radius = g.y*0.49
		s.height = minf(g.x,g.z)
		forma.shape = s
		forma.quaternion = Quaternion(Vector3.UP,asse)
	else:
		var scatola := BoxShape3D.new()
		scatola.size = g.max(Vector3.ONE*0.026)*0.86
		forma.shape = scatola
	b.add_child(forma)
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.36 if gomma else 0.17
	mat.friction = 0.61
	b.physics_material_override = mat
	b.basis = n.basis.orthonormalized()
	if gomma and absf(via.dot(b.basis*asse))<0.24 and g.y>0.36:
		via = (via+0.65*(b.basis*asse)).normalized()
	b.position = n.transform*voce[1]+via*(0.32 if gomma else 0.19)+Vector3.UP*0.06
	b.linear_velocity = via*rng.randf_range(1.3,2.4)+Vector3.UP*rng.randf_range(1.55,2.65)
	if not forte: b.linear_velocity *= 0.59
	b.angular_velocity = (b.basis*asse if gomma else via.cross(Vector3.UP))*rng.randf_range(5.5,10.5)
	b.angular_damp = 0.58
	if liberi.size()>=LIMITE: liberi.pop_front().queue_free()
	add_child(b)
	liberi.append(b)
	set_physics_process(true)
	danni._assestamenti.prenota("metallo",b.position,0.33,forte)

func _fumo(p: Vector3) -> void:
	if fumi.size()>=4: return
	var f := CPUParticles3D.new()
	f.mesh = Effetti._q()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Effetti.FUMO
	f.material_override = mat
	f.amount = 15
	f.lifetime = 2.2
	f.one_shot = true
	f.direction = Vector3(0.2,1.0,0.08)
	f.spread = 18
	f.gravity = Vector3.UP*0.14
	f.initial_velocity_min = 0.35
	f.initial_velocity_max = 0.72
	f.scale_amount_min = 0.42
	f.scale_amount_max = 0.9
	f.color_ramp = Effetti._rampa([[0.0,Color(0.08,0.07,0.06,0.0)],[0.2,Color(0.09,0.085,0.08,0.37)],[1.0,Color(0.25,0.25,0.25,0.0)]])
	f.position = p
	f.set_meta("fine",Time.get_ticks_msec()+4600)
	add_child(f)
	fumi.append(f)
	f.emitting = true
	set_physics_process(true)

# Modello -> numero indici atteso e componenti con centro locale e intervalli
# [inizio,fine) dei triangoli connessi. Ruota e cerchione restano solidali.
const PARTI := {
	"p_fusca_m": [26964, [
		["ruota",Vector3(-0.55,0.165,-0.37),[19806,20694]],
		["ruota",Vector3(-0.55,0.165,0.371),[20694,21582]],
		["ruota",Vector3(0.56,0.165,-0.37),[21582,22470]],
		["ruota",Vector3(0.56,0.165,0.371),[22470,23358]],
		["paraurti",Vector3(-0.93,0.24,-0.003),[23358,23784]],
		["paraurti",Vector3(0.931,0.23,-0.004),[23784,23898]],
		["faro",Vector3(0.801,0.378,-0.291),[23898,23901,23904,23913,23919,23922,23931,23940,23946,23958,23964,23970,23976,23985,23988,23991,24006,24009,24015,24018,24021,24027,24033,24036,24039,24045,24051,24060,24063,24066,24069,24075,24078,24081,24093,24096,24099,24102,24105,24111,24117,24120,24123,24126]],
		["faro",Vector3(0.799,0.379,0.288),[23901,23904,23913,23919,23922,23931,23940,23946,23958,23964,23970,23976,23985,23988,23991,24006,24009,24015,24018,24021,24027,24033,24036,24039,24045,24051,24060,24063,24066,24069,24075,24078,24081,24093,24096,24099,24102,24105,24111,24117,24120,24123]],
		["parafango",Vector3(-0.55,0.293,-0.369),[16086,17016]],
		["parafango",Vector3(-0.55,0.293,0.371),[17016,17946]],
		["parafango",Vector3(0.56,0.293,-0.369),[17946,18876]],
		["parafango",Vector3(0.56,0.293,0.371),[18876,19806]],
		["bagaglio",Vector3(-0.24,0.985,0),[24870,26274]],
		["bagaglio",Vector3(0.16,0.965,0.02),[26274,26964]]
	]],
	"p_ambulanza_m": [33156, [
		["ruota",Vector3(-0.82,0.169,0.099),[15723,15726,15738,15750,15753,15756,15759,15762,15765,15768,15771,15774,15777,15780,15786,15792,15795,15801,15804,15807,15810,15813,15816,15819,15822,15825,15828,15831,15834,15837,15840,15843,15846,15849,15855,15861,15864,15867,15870,15873,15876,15879,15882,15885,15888,15891,15894,15900,15903,15906,15909,15912,15915,15918,15921,15924,15927,15930,15933,15936,15942,15948,15951,15954,15957,15960,15966,15972,15975,15978,15981,15984,15987,15990,15993,15996,16002,16008,16011,16014,16017,16020,16023,16026,16029,16032,16035,16038,16041,16044,16047,16050,16053,16056,16059,16062,16065,16068,16071,16074,16077,16080,16086,16092,16095,16098,16104,16110,16113,16116,16119,16122,16125,16128,16131,16134,16518,16521,16527,16530,16539,16542,16545,16548,16551,16557,16560,16563,16566,16572,16578,16581,16584,16587,16590,16596,16599,16602,16605,16608,16611,16614,16626,16632,16635,16638,16641,16644,16650,16653,16656,16662,16665,16671,16677,16683,16689,16692,16695,16698,16704,16710,16719,16722]],
		["ruota",Vector3(0.8,0.169,-0.869),[16134,16158,16161,16164,16170,16179,16194,16200,16203,16206,16209,16212,16218,16230,16236,16239,16242,16251,16263,16266,16272,16278,16284,16296,16308,16317,16320,16323,16332,16335,16341,16344,16347,16353,16359,16377,16389,16392,16398,16401,16404,16419,16428,16431,16437,16446,16455,16461,16473,16479,16482,16491,16497,16518,16725,16731,16734,16743,16746,16749,16752,16755,16761,16764,16767,16770,16776,16782,16785,16788,16791,16794,16800,16803,16806,16809,16812,16815,16818,16830,16836,16839,16842,16845,16851,16857,16860,16863,16869,16872,16878,16884,16893,16899,16902,16905,16908,16914,16923,16926,16929,16935]],
		["ruota",Vector3(-0.82,0.169,-0.869),[15720,15723,15726,15738,15750,15753,15756,15759,15762,15765,15768,15771,15774,15777,15780,15786,15792,15795,15801,15804,15807,15810,15813,15816,15819,15822,15825,15828,15831,15834,15837,15840,15843,15846,15849,15855,15861,15864,15867,15870,15873,15876,15879,15882,15885,15888,15891,15894,15900,15903,15906,15909,15912,15915,15918,15921,15924,15927,15930,15933,15936,15942,15948,15951,15954,15957,15960,15966,15972,15975,15978,15981,15984,15987,15990,15993,15996,16002,16008,16011,16014,16017,16020,16023,16026,16029,16032,16035,16038,16041,16044,16047,16050,16053,16056,16059,16062,16065,16068,16071,16074,16077,16080,16086,16092,16095,16098,16104,16110,16113,16116,16119,16122,16125,16128,16131,16521,16527,16530,16539,16542,16545,16548,16551,16557,16560,16563,16566,16572,16578,16581,16584,16587,16590,16596,16599,16602,16605,16608,16611,16614,16626,16632,16635,16638,16641,16644,16650,16653,16656,16662,16665,16671,16677,16683,16689,16692,16695,16698,16704,16710,16719]],
		["ruota",Vector3(0.797,0.143,0.099),[16158,16161,16164,16170,16179,16194,16200,16203,16206,16209,16212,16218,16230,16236,16239,16242,16251,16263,16266,16272,16278,16284,16296,16308,16317,16320,16323,16332,16335,16341,16344,16347,16353,16359,16377,16389,16392,16398,16401,16404,16419,16428,16431,16437,16446,16455,16461,16473,16479,16482,16491,16497,16722,16725,16731,16734,16743,16746,16749,16752,16755,16761,16764,16767,16770,16776,16782,16785,16788,16791,16794,16800,16803,16806,16809,16812,16815,16818,16830,16836,16839,16842,16845,16851,16857,16860,16863,16869,16872,16878,16884,16893,16899,16902,16905,16908,16914,16923,16926,16929,16935,16938]],
		["paraurti",Vector3(1.3,0.225,-0.385),[16938,17316]],
		["paraurti",Vector3(-1.375,0.2,-0.385),[17316,17562]],
		["vetro",Vector3(0.923,0.835,-0.385),[9840,13260]],
		["vetro",Vector3(-0.05,0.93,-0.952),[14466,14622]],
		["vetro",Vector3(-0.05,0.93,0.182),[15564,15720]],
		["vetro",Vector3(0.75,0.789,-0.938),[13260,13392]],
		["vetro",Vector3(0.75,0.789,0.168),[13392,13524]],
		["faro",Vector3(1.267,0.419,-0.792),[17694,17697,17700,17703,17706,17709,17712,17715,17718,17721,17724,17730,17736,17739,17742,17745,17748,17751,17754,17757,17760,17763,17766,17769,17772,17775,17778,17781,17784,17787,17790,17793,17796,17802,17808,17811,17814,17817,17820,17823]],
		["faro",Vector3(1.267,0.419,0.008),[17697,17700,17703,17706,17709,17712,17715,17718,17721,17724,17730,17736,17739,17742,17745,17748,17751,17754,17757,17760,17763,17766,17769,17772,17775,17778,17781,17784,17787,17790,17793,17796,17802,17808,17811,17814,17817,17820,17823,17826]],
		["faro",Vector3(0.362,1.333,-0.633),[18078,18081,18084,18087,18090,18093,18096,18099,18102,18129,18156,18180,18204,18207,18210,18240,18270,18309,18348,18366,18384,18408,18432,18435,18438,18441,18444,18456,18468,18489,18510,18522,18534,18552,18570,18576,18582,18600,18618,18621,18624,18627,18630,18639,18648,18666,18684,18687,18690,18711,18732,18756,18780,18804,18828,18864,18900,18933,18966,18996,19026,19029,19032,19035,19038,19041,19044,19047]],
		["faro",Vector3(0.362,1.333,-0.133),[18081,18084,18087,18090,18093,18096,18099,18102,18129,18156,18180,18204,18207,18210,18240,18270,18309,18348,18366,18384,18408,18432,18435,18438,18441,18444,18456,18468,18489,18510,18522,18534,18552,18570,18576,18582,18600,18618,18621,18624,18627,18630,18639,18648,18666,18684,18687,18690,18711,18732,18756,18780,18804,18828,18864,18900,18933,18966,18996,19026,19029,19032,19035,19038,19041,19044,19047,19050]],
		["portiera",Vector3(-1.632,0.72,-1.017),[20058,21924]],
		["portiera",Vector3(-1.639,0.72,0.209),[21924,23274]],
		["specchio",Vector3(0.84,0.95,0.28),[19926,20058]],
		["griglia",Vector3(1.285,0.4,-0.385),[17562,17694]]
	]],
	"p_pickup_m": [45864, [
		["ruota",Vector3(0.363,0.226,0.9),[27012,28650]],
		["ruota",Vector3(0.363,0.226,-0.84),[28650,30288]],
		["ruota",Vector3(-0.363,0.226,0.9),[30288,31926]],
		["ruota",Vector3(-0.363,0.226,-0.84),[31926,33564]],
		["paraurti",Vector3(-0.001,0.509,1.48),[18780,20718]],
		["paraurti",Vector3(0,0.34,-1.36),[20718,21144]],
		["faro",Vector3(0.335,0.501,1.323),[18126,18408]],
		["faro",Vector3(-0.335,0.5,1.323),[17886,18126]],
		["vetro",Vector3(0.376,0.83,0.04),[14046,15222]],
		["vetro",Vector3(-0.376,0.832,0.041),[13578,14046]],
		["griglia",Vector3(0,0.47,1.332),[16020,17886]],
		["bagaglio",Vector3(0.042,1.075,-0.04),[43542,45864]],
		["bagaglio",Vector3(-0.17,0.673,-1.02),[38544,39948]],
		["bagaglio",Vector3(0.11,0.696,-1.06),[39948,40650]],
		["bagaglio",Vector3(0.28,0.696,-1.06),[40650,41352]]
	]],
	"p_moto_m": [20940, [
		["ruota",Vector3(0,0.17,-0.37),[0,2616]],
		["ruota",Vector3(0,0.17,0.37),[2616,5232]],
		["faro",Vector3(0,0.52,0.3),[14028,14514]],
		["scarico",Vector3(0.095,0.17,-0.2),[13212,14028]],
		["carena",Vector3(0,0.634,-0.34),[14718,20088]],
		["carena",Vector3(0,0.465,0.06),[8652,10392]],
		["carena",Vector3(0,0.455,-0.201),[10392,11898]]
	]],
	"p_furgone_m": [27036, [
		["ruota",Vector3(-0.44,0.27,0.98),[13506,15828]],
		["ruota",Vector3(-0.44,0.27,-0.85),[15828,18150]],
		["ruota",Vector3(0.44,0.27,0.98),[18150,20472]],
		["ruota",Vector3(0.44,0.27,-0.85),[20472,22794]],
		["paraurti",Vector3(0,0.35,1.42),[23034,23040,23043,23046,23049,23052,23184,23199,23208,23214,23220,23247,23271,23277,23292,23298,23307,23316,23397,23403,23514,23517,23793,23796,23823,23826,23841,23844,23847,23850,23853,23856,23910,23913,23940,23952,23958,23961,23973,23976,24021,24024,24066,24072,24099,24102,24105,24114,24141,24147,24153,24165,24186,24192,24213,24240,24249,24255,24258,24267,24279,24282,24285,24309,24333,24348,24363,24375,24384,24417,24438,24462,24483,24495,24504,24522,24525,24537,24549,24579,24588,24591,24597,24615,24630,24645,24660,24678,24693,24696,24699,24711,24717,24723,24726,24738,24741,24756,24771,24786,24795,24807,24816,24828,24837,24852,24870,24876,24879,24897,24906,24912,24918,24933,24936,24948,24969,24984,25011,25023,25038,25050,25077,25101,25107,25110,25113,25149,25155,25170,25182,25194,25200,25206,25209,25221,25230,25236,25239,25254,25281,25296,25425,25449,25488,25500,25581,25584,25587,25602,25725,25728,25731,25743,25749,25761,25788,25791,25794,25806,25842,25869,25911,25914,25950,25959,25974,25989,25992,25998,26010,26022,26031,26034,26037,26040]],
		["paraurti",Vector3(0,0.33,-1.42),[23025,23034,23040,23043,23046,23049,23175,23184,23199,23208,23214,23220,23277,23283,23304,23307,23508,23514,23562,23568,23790,23793,23820,23823,23835,23841,23850,23853,23865,23871,23907,23910,23913,23916,23937,23940,23952,23958,24000,24003,24018,24021,24024,24027,24048,24054,24057,24066,24102,24105,24168,24171,24180,24186,24210,24213,24255,24258,24276,24279,24282,24285,24330,24333,24360,24363,24432,24438,24498,24504,24522,24525,24546,24549,24591,24597,24690,24693,24696,24699,24723,24726,24738,24741,24789,24795,24813,24816,24834,24837,24876,24879,24912,24918,25002,25011,25035,25038,25074,25077,25104,25107,25110,25113,25152,25155,25179,25182,25206,25209,25227,25230,25236,25239,25278,25281,25419,25425,25584,25587,25716,25725,25728,25731,25791,25794,25833,25842,25908,25911,25944,25950,25959,25974,25989,25992,25998,26010,26022,26031,26034,26037]],
		["vetro",Vector3(0,1.243,0.956),[12048,12786]],
		["vetro",Vector3(0.485,1.2,0.55),[12786,13506]],
		["vetro",Vector3(-0.486,1.2,0.55),[11358,12048]],
		["specchio",Vector3(0.56,1.12,0.78),[26310,26424]],
		["specchio",Vector3(-0.56,1.119,0.78),[22794,22887,23016,23025]],
		["faro",Vector3(0.421,0.72,-1.395),[26628,26730]],
		["faro",Vector3(0.34,0.63,1.405),[26484,26556]],
		["faro",Vector3(-0.42,0.72,-1.395),[26556,26628]],
		["faro",Vector3(-0.34,0.63,1.405),[26424,26484]],
		["griglia",Vector3(0,0.63,1.405),[26730,26886]],
		["portapacchi",Vector3(0,1.545,-0.348),[23247,23271,23283,23292,23298,23304,23316,23397,23403,23508,23517,23562,23568,23790,23796,23820,23826,23835,23844,23847,23856,23865,23871,23907,23916,23937,23961,23973,23976,24000,24003,24018,24027,24048,24054,24057,24072,24099,24114,24141,24147,24153,24165,24168,24171,24180,24192,24210,24240,24249,24267,24276,24309,24330,24348,24360,24375,24384,24417,24432,24462,24483,24495,24498,24537,24546,24579,24588,24615,24630,24645,24660,24678,24690,24711,24717,24756,24771,24786,24789,24807,24813,24828,24834,24852,24870,24897,24906,24933,24936,24948,24969,24984,25002,25023,25035,25050,25074,25101,25104,25149,25152,25170,25179,25194,25200,25221,25227,25254,25278,25296,25419,25449,25488,25500,25581,25602,25716,25743,25749,25761,25788,25806,25833,25869,25908,25914,25944]]
	]],
	"p_motrice_m": [27222, [
		["ruota",Vector3(-0.4,0.25,1),[18474,19932]],
		["ruota",Vector3(-0.4,0.25,-0.52),[19932,21390]],
		["ruota",Vector3(-0.4,0.25,-1.06),[21390,22848]],
		["ruota",Vector3(0.4,0.25,1),[22848,24306]],
		["ruota",Vector3(0.4,0.25,-0.52),[24306,25764]],
		["ruota",Vector3(0.4,0.25,-1.06),[25764,27222]],
		["paraurti",Vector3(0,0.34,1.425),[9582,9678,9783,9786,9807,9813,9888,9903,9909,9915,9921,9933,9936,9939,9948,9957,10005,10017,10053,10062,10077,10080,10149,10164,10170,10203,10209,10233,10236,10239,10242,10281,10293,10305,10311,10329,10332,10344,10353,10365,10374,10401,10404,10428,10434,10446,10449,10452,10467,10497,10512,10524,10554,10602,10620,10632,10638,10650,10659,10662,10668,10680,10683,10695,10710,10728,10737,10749,10752,10776,10806,10845,10878,10887,10890,10896,11319,11331,11334,11349,11367,11373,12579,12582,12588,12609,12615,12654,12657,12669,12672,12738,12771,12783,12816,12831,12909,12912,12915,12924,12960,13416,18342,18474]],
		["vetro",Vector3(0,1.28,1.375),[6588,7206]],
		["vetro",Vector3(-0.462,1.28,1.1),[6150,6210,6225,6237,6240,6246,6249,6282,6285,6297,6303,6309,6312,6315,6318,6324,6342,6441,6456,6462,6465,6474,6477,6501,6513,6516,6519,6528,6540,6588]],
		["vetro",Vector3(0.462,1.28,1.1),[7206,7269,7284,7299,7302,7308,7311,7335,7338,7350,7356,7362,7368,7383,7401,7485,7500,7509,7512,7518,7521,7551,7563,7569,7572,7578,7590,7644]],
		["vetro",Vector3(-0.462,1.31,0.52),[6210,6225,6237,6240,6246,6249,6282,6285,6297,6303,6309,6312,6315,6318,6324,6342,6441,6456,6462,6465,6474,6477,6501,6513,6516,6519,6528,6540]],
		["vetro",Vector3(0.462,1.31,0.52),[7269,7284,7299,7302,7308,7311,7335,7338,7350,7356,7362,7368,7383,7401,7485,7500,7509,7512,7518,7521,7551,7563,7569,7572,7578,7590]],
		["specchio",Vector3(0.525,1.25,1.34),[16518,16608]],
		["specchio",Vector3(-0.525,1.251,1.34),[15810,15894]],
		["faro",Vector3(0.35,0.5,1.465),[18006,18078]],
		["faro",Vector3(0.131,0.45,-1.425),[18270,18342]],
		["faro",Vector3(-0.35,0.5,1.465),[17946,18006]],
		["faro",Vector3(-0.13,0.45,-1.425),[18210,18270]],
		["griglia",Vector3(0,0.74,1.405),[13416,13986]],
		["parafango",Vector3(-0.38,0.545,-0.79),[16632,16869,16872,16878,16881,16893,16899,16947,16950,17004,17013,17028,17031,17064,17067,17091,17094,17115,17118,17136,17139,17151,17154,17160,17166,17184,17202,17322]],
		["parafango",Vector3(0.38,0.545,-0.79),[17340,17484,17487,17499,17505,17517,17523,17556,17559,17634,17643,17691,17697,17715,17721,17760,17763,17805,17823,17946]]
	]],
	"p_muletto_m": [21006, [
		["ruota",Vector3(-0.27,0.15,0.1),[16422,17694]],
		["ruota",Vector3(0.27,0.15,0.1),[18648,19920]],
		["ruota",Vector3(-0.27,0.126,-0.379),[17694,18648]],
		["ruota",Vector3(0.27,0.126,-0.379),[19920,20874]],
		["paraurti",Vector3(0,0.56,-0.52),[6846,7824]],
		["sedile",Vector3(0,0.717,-0.225),[10650,12120]],
		["volante",Vector3(0.002,0.712,0.028),[12120,12189,12216,12219,12267,12270,12273,12366]],
		["forche",Vector3(0,0.236,0.553),[15072,16422]]
	]],
	"p_rimorchio_m": [41898, [
		["ruota",Vector3(-0.599,0.19,1.299),[35472,36108]],
		["ruota",Vector3(-0.599,0.19,1.779),[36108,36744]],
		["ruota",Vector3(0.601,0.19,1.299),[37152,37788]],
		["ruota",Vector3(0.601,0.19,1.779),[37788,38424]],
		["parafango",Vector3(-0.6,0.415,1.54),[36744,37020]],
		["parafango",Vector3(0.6,0.415,1.54),[38424,38700]],
		["portiera",Vector3(-0.557,0.5,1.96),[38832,40098,41058,41160]],
		["portiera",Vector3(0.557,0.5,1.96),[40098,41058,41160,41268]],
		["pedana",Vector3(0,0.012,-2.49),[41532,41535,41538,41541,41550,41553,41556,41562,41574,41580,41583,41589,41595,41604,41610,41616,41619,41622,41634,41643,41649,41652,41655,41658,41661,41664,41670,41700,41706,41727,41730,41733,41739,41748,41751,41760,41766,41772,41775,41778,41787,41790,41802,41805,41808,41811,41814,41823,41826,41829,41835,41841,41847,41853,41856,41868,41874,41877,41880,41883,41886,41889]],
		["pedana",Vector3(0.001,0.012,2.49),[41535,41538,41541,41550,41553,41556,41562,41574,41580,41583,41589,41595,41604,41610,41616,41619,41622,41634,41643,41649,41652,41655,41658,41661,41664,41670,41700,41706,41727,41730,41733,41739,41748,41751,41760,41766,41772,41775,41778,41787,41790,41802,41805,41808,41811,41814,41823,41826,41829,41835,41841,41847,41853,41856,41868,41874,41877,41880,41883,41886,41889,41898]]
	]],
}

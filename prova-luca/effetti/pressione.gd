extends MeshInstance3D
## Il fronte viene disegnato solo nella parte raggiungibile a quota pavimento.
const SETTORI := 64
const DURATA := 0.84
const RAGGIO := 2.6
var eta := 0.0
var chiusura := 0.0
var programma := ShaderMaterial.new()

static func profilo(origine: Vector3, muri: Array[AABB]) -> PackedFloat32Array:
	var distanze := PackedFloat32Array()
	var da := origine+Vector3.UP*0.095
	var vicini: Array[AABB]=[]
	for muro in muri:
		if muro.position.y>da.y or muro.end.y<da.y or muro.has_point(da): continue
		if muro.grow(RAGGIO).has_point(da): vicini.append(muro)
	for i in SETTORI:
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/SETTORI)
		var d:=RAGGIO
		for muro in vicini:
			var punto:Variant=muro.intersects_segment(da,da+dir*d)
			if punto!=null: d=maxf(0.0,da.distance_to(punto)-0.012)
		distanze.append(d)
	return distanze

## Dove finisce l'ombra di un muro la polvere si dirada, senza un taglio netto: 0 sul bordo, 1 dopo cinque settori.
static func sfuma(raggi: PackedFloat32Array) -> PackedFloat32Array:
	var velo := PackedFloat32Array()
	velo.resize(SETTORI)
	velo.fill(1.0)
	for i in SETTORI:
		var j:=(i+1)%SETTORI
		if absf(raggi[i]-raggi[j])<=0.26: continue
		var verso:=-1 if raggi[i]>raggi[j] else 1
		var da:=i if verso<0 else j
		for k in 5:
			var q:=posmod(da+verso*k,SETTORI)
			velo[q]=minf(velo[q],k/5.0)
	return velo

func avvia(pos: Vector3, muri: Array[AABB], fumo: Texture2D) -> void:
	position=pos+Vector3.UP*0.035
	var raggi:=profilo(pos,muri)
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var velo:=sfuma(raggi)
	for i in SETTORI:
		var j:=(i+1)%SETTORI
		var d:=raggi[i]
		var e:=raggi[j]
		if d<RAGGIO-0.03: chiusura+=1.0/SETTORI
		# Niente triangoli che oltrepassano lo spigolo di un muro.
		if absf(d-e)>0.26:
			d=minf(d,e)
			e=d
		t.set_color(Color(1,1,1,(velo[i]+velo[j])*0.5))
		t.set_uv(Vector2(0,0))
		t.add_vertex(Vector3.ZERO)
		t.set_color(Color(1,1,1,velo[i]))
		t.set_uv(Vector2(d,1.0 if d<RAGGIO-0.03 else 0.0))
		t.add_vertex(Vector3.RIGHT.rotated(Vector3.UP,TAU*i/SETTORI)*d)
		t.set_color(Color(1,1,1,velo[j]))
		t.set_uv(Vector2(e,1.0 if e<RAGGIO-0.03 else 0.0))
		t.add_vertex(Vector3.RIGHT.rotated(Vector3.UP,TAU*j/SETTORI)*e)
	# Velature di polvere nello stesso disegno del fronte. Nessun emettitore per settore.
	t.set_color(Color.WHITE)
	for i in range(0,SETTORI,2):
		var r:=minf(raggi[i],minf(raggi[(i+1)%SETTORI],raggi[posmod(i-1,SETTORI)]))
		if r<0.24: continue
		var fine:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/SETTORI)*maxf(0.1,r-0.18)
		for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
			t.set_uv(uv+Vector2(0,2))
			t.add_vertex(fine)
	custom_aabb=AABB(Vector3(-3,-0.5,-3),Vector3(6,2.4,6))
	mesh=t.commit()
	programma.shader=preload("res://effetti/pressione.gdshader")
	programma.set_shader_parameter("fumo",fumo)
	programma.set_shader_parameter("seme",float(hash(pos)%1000)*0.001)
	material_override=programma
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(dt:float) -> void:
	eta+=dt
	programma.set_shader_parameter("tempo",eta)
	if eta>=DURATA: queue_free()

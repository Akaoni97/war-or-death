extends SceneTree
const M=preload("res://effetti/muratura.gd")

func _initialize():
	call_deferred("test")

func test():
	var mu:=M.new()
	var k:=Vector3i(10500,460,9000)
	var casi:=0
	var picco:=0
	var tempo:=Time.get_ticks_usec()
	for lato in [-1.0,1.0]:
		for mask in 4:
			for forza in [1,3,4,6,8]:
				var c:=[{p=Vector2(-0.09,0.02),lato=lato,forza=forza,nero=forza>3}]
				var dati:=mu._calcola(c,k,mask)
				var scavo:Array=dati[1][0]
				var v:PackedVector3Array=scavo[Mesh.ARRAY_VERTEX]
				assert(v.size()%3==0)
				assert(v==mu._calcola(c,k,mask)[1][0][Mesh.ARRAY_VERTEX])
				picco=maxi(picco,v.size())
				for p in v: assert(p.is_finite() and absf(p.x)<0.58 and absf(p.z)<0.075)
				for n in scavo[Mesh.ARRAY_NORMAL]:assert(n.is_finite())
				var cotto:=false
				var costa:=false
				for u in scavo[Mesh.ARRAY_TEX_UV]:
					if u.x==3: cotto=true
					if u.x==4: costa=true
				if forza>=3: assert(cotto)
				if mask!=0: assert(costa)
				casi+=1
	print(casi," combinazioni, picco scavo ",picco," vertici. Microsecondi test ",Time.get_ticks_usec()-tempo)
	for verticale in [false,true]:
		var parent:=Node3D.new()
		root.add_child(parent)
		var a:=M.new()
		a.padre=parent
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=3
		var asse:=Vector3.FORWARD if verticale else Vector3.RIGHT
		for i in 3:
			var p:=asse*(i-1)
			var t:=Transform3D(Basis.IDENTITY,p)
			a.catalogo[M.chiave(p)]={indice=i,base=t,verticale=verticale,mm=mm,luogo=AABB(-Vector3.ONE,Vector3.ONE*2)}
		a.togli(Vector3.ZERO)
		a.togli(Vector3.ZERO)
		assert(a.attivi.size()==2)
		assert(a.danni[M.chiave(-asse)].taglio==2 and a.danni[M.chiave(asse)].taglio==1)
		for i in 150:
			await process_frame
			if a.attesa.is_empty() and a.lavoro<0:break
		for nodo in a.attivi.values():assert(nodo.mesh!=null)
		a.pulisci()
		assert(a.attivi.is_empty() and a.tolti.is_empty())
		parent.queue_free()
	print("PASS BE-028/029")
	quit()

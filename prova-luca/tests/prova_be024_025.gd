extends SceneTree
const R=preload("res://effetti/ripari.gd")
const F=preload("res://effetti/rottami.gd")
func _initialize():
	call_deferred("prova")

func prova():
	var m:=preload("res://mappe/mappa.gd").new()
	root.add_child(m)
	m.fog_tex=ImageTexture.create_from_image(Image.create(24,18,false,Image.FORMAT_RGBA8))
	var r:=F.new()
	root.add_child(r)
	var muri:Array[AABB]=[AABB(Vector3(0.5,0,-0.6),Vector3(0.12,1,1.2))]
	r.prepara(m,muri,[])
	await physics_frame
	await physics_frame
	assert(F.risposta("scheggia",Vector3.ONE*.05)>F.risposta("sacco",Vector3.ONE*.35))
	for p in [Vector3(1,.08,0),Vector3(-1,.08,0),Vector3(0,.8,1)]:
		r.lancia("sasso",Vector3.ONE*.1,Color.WHITE,Transform3D(Basis.IDENTITY,p),Vector3.ZERO,Vector3.ZERO)
	r._onda(Vector3.ZERO,1.85,2.1,true)
	assert(r._corpi.sasso[0].vel.is_zero_approx())
	assert(r._corpi.sasso[1].vel.x<0)
	assert(r._corpi.sasso[2].vel.is_zero_approx())
	r.ricaduta(Vector3.ZERO)
	r.ricaduta(Vector3.ZERO)
	assert(r._ricadute.size()==1)
	r.pulisci()
	assert(r._ricadute.is_empty())
	print("OK fisica")
	var anim:=preload("res://effetti/crollo.gd").new()
	root.add_child(anim)
	anim.prepara(r,func():return true)
	for nome in ["p_scaffale_m","p_scaffale_corto_m","p_server_m","p_scrivania_m"]:
		var msh:=load("res://mappe/modelli/"+nome+".res")
		var resti:=MeshInstance3D.new()
		resti.mesh=R.mesh(nome,msh,3)
		root.add_child(resti)
		var c:={nome=nome,intera=msh,resti=resti,base=Transform3D.IDENTITY}
		for stadio in 3:
			anim.avvia(c,stadio,Vector3.RIGHT)
			assert(anim.attivi.size()==1 and not resti.visible)
			anim._process(.33)
			for p in anim.attivi[0].parti:
				assert(p.n.transform.is_finite())
				assert(anim.posa(p,.95,Vector3.RIGHT).is_equal_approx(p.fine))
			anim._process(.68)
			assert(anim.attivi.is_empty() and resti.visible)
		anim.avvia(c,1,Vector3.LEFT)
		anim.pulisci()
		assert(resti.visible)
		print("OK ",nome)
	print("PASS BE-024/025")
	quit()

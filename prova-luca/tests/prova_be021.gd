extends SceneTree
const C:=preload("res://effetti/cedimenti.gd")

func _init():
	var c:=C.new()
	var prove:=0
	for nome in C.INDUSTRIALI:
		var base: Mesh=load("res://mappe/modelli/"+nome+".res")
		var intatti: PackedVector3Array=base.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var b:=base.get_aabb()
		for direzione:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			var n:=MeshInstance3D.new()
			n.mesh=base
			n.rotation.y=1.3
			n.position=Vector3(1,0,3)
			var r:={nome=nome,nodo=n,pos=n.transform*(b.get_center()+direzione*b.size*0.49)}
			var prima:=0.0
			for i in 3:
				var cambia:=c.impatto(r,true)
				assert(cambia)
				n.mesh=c.forma(n)
				assert(n.mesh==c.forma(n))
				var punti:PackedVector3Array=n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				assert(punti.size()==intatti.size())
				var massimo:=0.0
				for j in punti.size():
					assert(punti[j].is_finite() and punti[j].y>=b.position.y-0.001)
					massimo=maxf(massimo,punti[j].distance_to(intatti[j]))
				assert(massimo>prima)
				prima=massimo
				prove+=1
			assert(not c.impatto(r,true))
			assert(base.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==intatti)
			c.stato.erase(n)
			n.free()
		print(nome," OK")
	print("BE021 OK ",prove)
	quit()

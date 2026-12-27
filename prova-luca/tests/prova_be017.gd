extends SceneTree
# Eseguire dal progetto importato con --headless -s.
class Raccolta extends Node3D:
	var pezzi := 0
	func lancia(_a,_b,_c,_d,_e,_f): pezzi+=1

func _initialize():
	call_deferred("test")

func test():
	var m := preload("res://effetti/muratura.gd").new()
	var d := preload("res://effetti/distacco.gd").new()
	var r := Raccolta.new()
	root.add_child(d)
	root.add_child(r)
	d.prepara(null,Vector2(24,18))
	var altezze := []
	for forza in [1,4,8]:
		var dati := m._calcola([{p=Vector2.ZERO,nero=forza>1,forza=forza,lato=1.0}],Vector3i(1000,460,1000))
		var cima := -1.0
		for j in 2:
			for p: Vector3 in dati[j][0][Mesh.ARRAY_VERTEX]:
				assert(p.is_finite())
				if absf(p.x)<0.04: cima=maxf(cima,p.y)
		altezze.append(cima)
	print("Bordo ",altezze)
	assert(altezze[0]>altezze[1] and altezze[1]>altezze[2])
	var v := []
	for tipo in ["muro","legno","metallo","sacco"]:
		v.append({urto={cosa=tipo,pos=Vector3.UP,normale=Vector3.RIGHT},peso=0.85})
	d.frantuma(v,r)
	assert(r.pezzi==7 and d.getti.size()==3)
	for i in 30: d.fusto(Vector3.ZERO)
	assert(d.getti.size()==12)
	d._process(2.0)
	assert(d.getti.is_empty())
	d.fusto(Vector3.ZERO)
	d.pulisci()
	assert(d.getti.is_empty())
	print("BE017 OK")
	quit()
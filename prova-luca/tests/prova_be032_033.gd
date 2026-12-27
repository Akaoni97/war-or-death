extends SceneTree
const R=preload("res://effetti/residui.gd")
class VistaFinta extends Node3D:
	var visibile:=true
	func _udibile(_p):return visibile
class Vento extends Node3D:
	var fonte:=VistaFinta.new()
	func vento():return Vector2.ZERO
var acceso:=true
var d:=R.new()
var fermi:Array[MeshInstance3D]=[]
func _initialize():call_deferred("prova")

func esponi(nome:String,cosa:String,x:float,k:float)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=BoxMesh.new()
	root.add_child(n)
	n.position.x=x
	d.investi({nodo=n,nome=nome,cosa=cosa,pos=n.position,normale=Vector3.RIGHT},k)
	return n

func prova():
	root.add_child(d)
	d.prepara(null,Vector2(24,18),func():return acceso)
	assert(R.finitura("p_cassa_m","legno")==0)
	assert(R.finitura("p_scatoloni_m","legno")==1)
	assert(R.finitura("p_generatore_m","metallo")==2)
	assert(R.finitura("p_jersey_m","muro")==3)
	assert(R.finitura("p_divano_m","sacco")==4)
	assert(R.finitura("p_gomme_m","sacco")==5)
	d.inizia()
	for i in 5:fermi.append(esponi("p_jersey_m","muro",float(i),.83))
	d.accendi()
	assert(d.fuochi.is_empty() and d.aloni.size()==3)
	d._process(3.0)
	assert(d.tracce.size()==3 and d.fuochi.is_empty() and not d.is_processing())
	d.inizia()
	var uno:=esponi("p_cassa_m","legno",6,.98)
	var due:=esponi("p_scatoloni_m","legno",7,.81)
	var tre:=esponi("p_cassa_m","legno",8,.64)
	var vicino:=esponi("p_cassa_m","legno",6.01,.31)
	d.accendi()
	assert(d.fuochi.size()==2 and uno in d.tracce and due in d.tracce)
	assert(tre not in d.tracce and vicino not in d.tracce)
	for i in 900:
		d._process(.101)
		assert(d.fuochi.size()<=2 and vicino not in d.tracce and tre not in d.tracce)
	assert(d.fuochi.is_empty() and uno in d.tracce and due in d.tracce)
	d.pulisci()
	for i in 22:
		d.inizia()
		for j in 3:esponi("p_generatore_m","metallo",float(i*3+j),.68)
		d.accendi()
	assert(d.tracce.size()==48 and d.aloni.size()<=8 and d.fuochi.is_empty())
	var aria:=Vento.new()
	d.add_child(aria)
	aria.add_child(aria.fonte)
	d.aria=aria
	for i in 16:d.fusto(Vector3.RIGHT*i)
	assert(d.fuochi.size()==8)
	d._process(.6)
	assert(d.luce.visible)
	aria.fonte.visibile=false
	d._process(.1)
	assert(not d.luce.visible)
	aria.fonte.visibile=true
	d._process(8.0)
	assert(not d.luce.visible)
	acceso=false
	d._process(.016)
	assert(d.tracce.is_empty() and d.fuochi.is_empty() and d.aloni.is_empty())
	print("PASS BE-032/033")
	quit()

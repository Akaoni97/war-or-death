extends SceneTree
class Banco extends Node3D:
	signal traccia(da:Vector3,a:Vector3)
	signal scoppiato(p:Vector3)
	signal intero()
	var mappa:Node3D
	var nome:="Magazzino"
	var dimensione:=Vector2i(24,18)
	var impianti:Array=[]
	var _muri:Array[AABB]=[]
	var fog_tex:Texture2D
	var visto:=true
	var bloccato:=false
	var acceso:=true
	func _udibile(_p):return visto
	func ostacolo(da,_p):return {pos=da} if bloccato else {}
func _initialize():call_deferred("prova")
func prova():
	var b:=Banco.new()
	root.add_child(b)
	b.mappa=b
	var g:=preload("res://effetti/guasti.gd").new()
	b.add_child(g)
	g.prepara(b,func():return b.acceso)
	var rete=g.get_child(0)
	assert(rete.tratti.size()==6)
	# I cartelli ai muri restano leggibili: nessuna condotta davanti.
	for q in rete.tratti:
		for k in Dettagli.AI_MURI:
			var lungo:Vector3=Vector3.UP.cross(q.v)
			var stesso:bool=k[2]==q.v and absf((k[1]-q.p).dot(q.v))<.1
			assert(not stesso or absf((k[1]-q.p).dot(lungo))>.47+k[3].x/2.)
	for q in rete.tratti:b._muri.append(AABB(q.p-Vector3.ONE*.05,Vector3.ONE*.1))
	rete._process(.15)
	var freddo:Dictionary=rete.tratti[0]
	var caldo:Dictionary=rete.tratti[1]
	var da:=Vector3(8.3,.57,4.0)
	var a:=Vector3(8.3,.57,3.06)
	b.traccia.emit(a,da)
	assert(freddo.getto==null)
	b.bloccato=true
	b.traccia.emit(da,a)
	b.scoppiato.emit(Vector3(8.5,0,3.8))
	assert(freddo.getto==null)
	b.bloccato=false
	b.visto=false
	b.traccia.emit(da,a)
	assert(freddo.getto==null)
	b.visto=true
	b.traccia.emit(da,a)
	assert(freddo.getto!=null and freddo.pozza!=null and freddo.forza<1.)
	var prima:Node=freddo.getto
	b.traccia.emit(da,a)
	assert(freddo.forza<1.)
	rete._process(.2)
	b.traccia.emit(da,a)
	assert(freddo.forza==1. and freddo.getto==prima)
	rete._process(11.1)
	assert(freddo.getto==null and freddo.pozza!=null)
	b.scoppiato.emit(Vector3(9,0,3.8))
	assert(caldo.getto!=null and caldo.pozza==null)
	b._muri.remove_at(0)
	rete._process(.2)
	assert(not freddo.n.visible and freddo.getto==null and freddo.pozza==null)
	b.acceso=false
	rete._process(.2)
	assert(caldo.getto==null and not caldo.n.visible)
	b.acceso=true
	rete._process(.2)
	b.scoppiato.emit(Vector3(9,0,3.8))
	assert(caldo.getto!=null and freddo.getto==null)
	b.intero.emit()
	for q in rete.tratti:assert(q.getto==null and q.ferita==null and q.pozza==null)
	print("PASS BE-044/045")
	quit()

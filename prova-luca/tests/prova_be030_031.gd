extends SceneTree
class Mondo extends Node3D:
	var dimensione:=Vector2i(24,18)
	var fog_tex:=ImageTexture.create_from_image(Image.create(24,18,false,Image.FORMAT_RGBA8))
	signal urto(forma:String,p:Vector3,f:float,s:float)
	var suoni:=0
	var pezzi:=0
	var scoperto:=true
	var acceso:=true
	var bloccato:=false
	func prenota(_tipo,_p,_t,_pieno):suoni+=1
	func lancia(_forma,_g,_c,_t,_v,_w):pezzi+=1
	func tra(a:Vector3,b:Vector3)->Dictionary:return {pos=a.lerp(b,0.2)} if bloccato else {}

func _initialize():call_deferred("prova")
func prova():
	var m:=Mondo.new()
	root.add_child(m)
	var fx:=preload("res://effetti/ricadute.gd").new()
	m.add_child(fx)
	var lamp:=OmniLight3D.new()
	m.add_child(lamp)
	var base:=Vector3(6,2.7,5)
	lamp.position=base
	fx.prepara(m,m,m,func():return m.acceso,func(_p):return m.scoperto,m.tra)
	var pos:=Vector3(5,0,5)
	var b:=AABB(Vector3(4.5,0,4.2),Vector3(1,.92,.12))
	var u:={pos=Vector3(5,.45,4.32),normale=Vector3.BACK,scavato=true,limiti=b}
	var q:={urto=u,peso=.74}
	m.scoperto=false
	fx.scoppio(pos,[q])
	assert(fx.nuvole.is_empty() and not fx.is_processing())
	m.scoperto=true
	m.bloccato=true
	fx.scoppio(pos,[])
	assert(fx.moti.is_empty())
	m.bloccato=false
	fx.scoppio(pos,[q,q])
	assert(fx.attese.size()==1)
	fx._process(.1)
	assert(not lamp.position.is_equal_approx(base))
	fx.varco(b)
	assert(fx.attese.is_empty())
	fx.pulisci()
	assert(lamp.position==base and m.pezzi==0)
	fx.scoppio(pos,[q])
	for i in 180:fx._process(1.0/30)
	assert(m.pezzi==8 and m.suoni==2)
	assert(lamp.position==base and not fx.is_processing())
	fx.scoppio(pos,[q])
	var prima:=fx.nuvole.size()
	m.urto.emit("bossolo",pos,5,.1)
	assert(fx.nuvole.size()==prima)
	m.urto.emit("sasso",pos,3,.1)
	m.urto.emit("sasso",pos,3,.1)
	assert(fx.nuvole.size()==prima+1)
	m.scoperto=false
	fx._process(.6)
	assert(fx.attese.is_empty() and m.pezzi==8)
	m.scoperto=true
	for i in 30:
		fx.scoppio(pos,[q])
		fx._accoda(u.pos,u.normale,AABB(b.position+Vector3.RIGHT*i,b.size),.7)
	assert(fx.attese.size()==8 and fx.nuvole.size()==10)
	m.acceso=false
	fx._process(.1)
	assert(fx.nuvole.is_empty() and fx.attese.is_empty() and lamp.position==base)
	assert(fx.riserva.size()==10)
	print("PASS BE-030/031")
	quit()

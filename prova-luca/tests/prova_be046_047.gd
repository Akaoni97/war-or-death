extends SceneTree
class Mondo extends Node3D:
	var nome:="Magazzino"
	var piastre:=0
	var dimensione:=Vector2i(24,18)
	var fog_tex:=ImageTexture.create_from_image(Image.create(24,18,false,Image.FORMAT_RGBA8))
	signal urto(forma:String,p:Vector3,f:float,s:float)
	var suoni:=0
	var pezzi:=0
	var scoperto:=true
	var acceso:=true
	var bloccato:=false
	func prenota(_tipo,_p,_t,_pieno):suoni+=1
	func lancia(_forma,_g,_c,_t,_v,_w):
		pezzi+=1
		if _forma=="piastra":piastre+=1
	func tra(a:Vector3,b:Vector3)->Dictionary:return {pos=a.lerp(b,0.2)} if bloccato else {}

func _initialize():call_deferred("prova")
func prova():
	var m:=Mondo.new()
	root.add_child(m)
	var fx:=preload("res://effetti/ricadute.gd").new()
	m.add_child(fx)
	fx.prepara(m,m,m,func():return m.acceso,func(_p):return m.scoperto,m.tra)
	var s=fx.soffitto
	var p:=Vector3(10.5,0,10.58)
	var u:={pos=Vector3(10.5,.46,9.06),limiti=AABB(Vector3(10,0,8.94),Vector3(1,.92,.12)),normale=Vector3.BACK,cosa="muro"}
	var q:={urto=u,peso=.415}
	m.nome="Citta"
	fx.scoppio(p,[q])
	m.nome="Magazzino"
	fx.scoppio(Vector3(9,0,15),[q])
	m.scoperto=false
	fx.scoppio(p,[q])
	assert(s.zone.is_empty() and s.carico.is_empty())
	m.scoperto=true
	fx.scoppio(p,[q])
	fx.scoppio(p,[q])
	assert(s.zone.size()==1 and s.carico.size()==1)
	for i in 119:fx._process(1./30.)
	assert(s.zone.is_empty() and m.piastre==0 and m.pezzi==12)
	fx.scoppio(p,[q])
	for i in 119:fx._process(1./30.)
	assert(m.piastre==3 and m.pezzi==32)
	fx.scoppio(p,[q])
	assert(s.zone.is_empty())
	fx.pulisci()
	assert(s.carico.is_empty())
	for i in range(8,19,2):fx.scoppio(Vector3(i+.5,0,6.5),[])
	assert(s.zone.size()==2)
	m.scoperto=false
	fx._process(.15)
	assert(s.zone.is_empty() and m.pezzi==32)
	m.scoperto=true
	fx.scoppio(p,[q])
	m.acceso=false
	fx._process(.1)
	assert(s.zone.is_empty() and s.carico.is_empty() and not fx.is_processing())
	m.acceso=true
	fx.scoppio(p,[q])
	fx._process(.23)
	fx.scoppio(p,[q])
	assert(s.zone.size()==1 and s.zone[0].forte)
	fx.pulisci()
	q.peso=.8
	fx.scoppio(p,[q])
	assert(s.zone[0].forte)
	fx.pulisci()
	print("PASS BE-046/047")
	quit()

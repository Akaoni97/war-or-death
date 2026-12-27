extends SceneTree
class Banco extends Node3D:
	signal traccia(da: Vector3,a: Vector3)
	signal scoppiato(p: Vector3)
	signal intero()
	var mappa: Node3D
	var board: RefCounted
	var impianti: Array=[]
	var fog_tex: Texture2D
	var dimensione:=Vector2i(24,18)
	var bloccato:=false
	var visto:=true
	func _udibile(_p): return visto
	func ostacolo(da,_p): return {pos=da} if bloccato else {}
class Stato extends RefCounted:
	var spenti:={}
class Pannello extends Node3D:
	var _leve: Array=[]
	var _luci: Array=[]
	func _accendi():pass
	func _modello():pass
var attivo:=true

func _initialize(): call_deferred("prova")
func prova():
	var b:=Banco.new()
	root.add_child(b)
	b.mappa=b
	b.board=Stato.new()
	var pannello:=Pannello.new()
	b.add_child(pannello)
	var c:=Node3D.new()
	c.position=Vector3(2,0,2)
	pannello.add_child(c)
	var leva:=Node3D.new()
	c.add_child(leva)
	pannello._leve.append(leva)
	var l:=OmniLight3D.new()
	l.position=Vector3(2,2,2)
	b.add_child(l)
	l.light_cull_mask=73
	pannello._luci.append([l])
	b.impianti.append({tipo="corrente",box=AABB(Vector3(1.8,0.3,1.9),Vector3(0.4,0.4,0.2)),verso=Vector3.FORWARD})
	var resi:=preload("res://effetti/residui.gd").new()
	b.add_child(resi)
	resi.prepara(null,Vector2(24,18),func():return attivo)
	var g=resi.get_child(0)
	var da:=Vector3(2,0.5,1)
	var a:=Vector3(2,0.5,3)
	b.bloccato=true
	b.traccia.emit(da,a)
	b.scoppiato.emit(Vector3(2,0,1))
	assert(g.guasti.is_empty())
	b.bloccato=false
	b.traccia.emit(a,da)
	assert(g.guasti.is_empty())
	b.visto=false
	b.traccia.emit(da,a)
	assert(g.guasti.is_empty())
	b.visto=true
	b.traccia.emit(da,a)
	g._process(0.2)
	assert(l.light_cull_mask==0)
	g._process(0.35)
	assert(l.light_cull_mask==73)
	b.traccia.emit(da,a)
	g._process(1.0)
	assert(l.light_cull_mask==0 and b.board.spenti.is_empty())
	b.board.spenti[0]=true
	g._process(0.1)
	assert(l.light_cull_mask==0)
	b.board.spenti.clear()
	g._process(0.1)
	assert(l.light_cull_mask==73 and g.guasti.is_empty())
	b.scoppiato.emit(Vector3(2,0,1))
	g._process(1.0)
	assert(l.light_cull_mask==0)
	b.intero.emit()
	# una raffica fa un calo solo
	var cali:=0
	var prima:=73
	for i in 40:
		if i<20 and i%4==0: b.traccia.emit(da,a)
		g._process(0.035)
		if l.light_cull_mask==0 and prima!=0: cali+=1
		prima=l.light_cull_mask
	assert(cali<=2)
	b.intero.emit()
	assert(l.light_cull_mask==73 and g.getti.is_empty())
	b.impianti[0].tipo="tubo"
	b.traccia.emit(da,a)
	assert(g.getti.size()==1)
	g._process(11.1)
	assert(g.getti.is_empty())
	attivo=false
	b.traccia.emit(da,a)
	assert(g.getti.is_empty())
	# Ospedale: i tubi stanno fuori dal muro, un colpo ci arriva
	var o:=MappaOspedale.new()
	root.add_child(o)
	o.build_rules()
	o.build_view()
	var arredo:=DettagliOspedale.new()
	root.add_child(arredo)
	arredo.prepara(o)
	var muri:=Danni.muri_di(o)
	assert(o.impianti.size()>=4)
	for q in o.impianti:
		var p: Vector3=q.box.get_center()
		for m in muri: assert(m.intersects_segment(p+q.verso*0.6,p)==null)
	arredo.free()
	o.free()
	print("BE019 OK")
	quit()
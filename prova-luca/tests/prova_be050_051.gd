extends SceneTree
const A:=preload("res://audio/acustica_be.gd")
class Pareti extends Node3D:
	var mappa:Node3D
	var nome:="Magazzino"
	var _muri:Array[AABB]=[]
func _initialize():call_deferred("prova")
func prova():
	var b:=Pareti.new()
	b.mappa=b
	root.add_child(b)
	b.add_to_group(A.GRUPPO)
	var p:=Vector3(10.5,0,8.5)
	var rif:=Vector3(10.5,0,10.5)
	assert(A.zona(Vector3(6.999,0,9))=="strada")
	assert(A.zona(Vector3(17,0,3))=="uffici")
	assert(A.zona(Vector3(17,0,14))=="strada")
	assert(A.zona(p)=="capannone")
	assert(A.schermo(b,p,rif)==0)
	b._muri.append(AABB(Vector3(10,0,8.94),Vector3(1,.92,.12)))
	assert(A.schermo(b,p,rif)==3)
	assert(A.schermo(b,rif,p)==3)
	assert(A.schermo(b,p+Vector3.RIGHT*.42,rif+Vector3.RIGHT*.42)==2)
	assert(A.schermo(b,p+Vector3.RIGHT*.61,rif+Vector3.RIGHT*.61)==1)
	assert(A.schermo(b,p,p)==0)
	b._muri.clear()
	assert(A.schermo(b,p,rif)==0)
	if AudioServer.get_bus_index("Effetti")<0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,"Effetti")
	var armi=preload("res://audio/armi.gd").new()
	root.add_child(armi)
	armi.prepara("Magazzino")
	var prima:=AudioServer.bus_count
	armi.prepara("Magazzino")
	assert(AudioServer.bus_count==prima)
	for bus in A.CANALI:
		var i:=AudioServer.get_bus_index(A.canale(bus,3))
		assert(i>=0 and AudioServer.get_bus_send(i)==bus and AudioServer.get_bus_effect(i,0) is AudioEffectLowPassFilter)
		assert(A.canale(bus,0)==bus)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.position=rif+Vector3.UP*34.
	assert(is_equal_approx(A.zoom(camera,rif),-2.2))
	camera.position=rif+Vector3.UP*5.
	assert(A.zoom(camera,rif)==0.)
	camera.free()
	armi.carica(["assalto"])
	b._muri.append(AABB(Vector3(10,0,8.94),Vector3(1,.92,.12)))
	armi.sparo("assalto",p,rif,false)
	assert(armi.suonati==["sparo_assalto_lontano"] and armi._lettori[0].bus=="Effetti")
	armi.sparo("assalto",p,rif,true)
	assert(armi.suonati[-1]=="coda_assalto_capannone")
	armi.sparo("assalto",Vector3(19,0,5),rif,true)
	assert(armi.suonati[-1]=="coda_assalto_uffici")
	armi.sparo("assalto",Vector3(6,0,8),rif,true)
	assert(armi.suonati[-1]=="coda_assalto_strada")
	armi.sparo("assalto",Vector3(23.,0,16.),Vector3.ZERO,true)
	assert(armi.suonati[-1]=="sparo_assalto_lontano")
	armi.prepara("Citta")
	assert(armi._posto(p)=="strada")
	for lettore in armi._lettori:
		lettore.stop()
		lettore.stream=null
	armi.queue_free()
	await create_timer(.30).timeout
	print("PASS BE-050/051")
	quit()

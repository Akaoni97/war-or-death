extends SceneTree
const Fronte := preload("res://effetti/pressione.gd")
const Boato := preload("res://audio/boato.gd")
var errori := 0
func prova(ok: bool, testo: String):
	if not ok: errori+=1
	print("OK " if ok else "ERRORE ",testo)

func _init():
	await process_frame
	var vuoto: Array[AABB]=[]
	var p:=Fronte.profilo(Vector3.ZERO,vuoto)
	prova(p.size()==64 and is_equal_approx(float(Array(p).min()),2.6),"campo libero")
	var pareti:Array[AABB]=[AABB(Vector3(1,0,-3),Vector3(0.12,1,6))]
	p=Fronte.profilo(Vector3.ZERO,pareti)
	prova(p[0]<1 and p[0]>0.97 and p[32]>2.5,"lato protetto e lato libero")
	prova(Fronte.profilo(Vector3.UP*2,pareti)[0]>2.5,"piano diverso")
	var velo:=Fronte.sfuma(Fronte.profilo(Vector3.ZERO,[AABB(Vector3(1,0,-0.6),Vector3(0.12,1,1.2))] as Array[AABB]))
	prova(float(Array(velo).min())==0.0 and velo[32]==1.0 and velo[0]==1.0,"bordo dell'ombra sfumato, il resto pieno")
	pareti.append(AABB(Vector3(0.5,0,-3),Vector3(0.12,1,6)))
	prova(Fronte.profilo(Vector3.ZERO,pareti)[0]<0.5,"prima barriera")
	pareti.append(AABB(Vector3(-1,0,-3),Vector3(0.12,1,6)))
	var f:=Fronte.new()
	f.avvia(Vector3.ZERO,pareti,GradientTexture2D.new())
	root.add_child(f)
	prova(f.chiusura>0.5 and f.mesh.get_surface_count()==1,"ambiente chiuso e singola superficie")
	prova(f.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()<=384,"limite geometria")
	f._process(0.9)
	prova(f.is_queued_for_deletion(),"fine onda")
	var bus:=AudioServer.get_bus_index("Effetti")
	if bus<0:
		AudioServer.add_bus()
		bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"Effetti")
	AudioServer.set_bus_mute(bus,false)
	AudioServer.set_bus_volume_db(bus,0.0)
	var b:=Boato.new()
	root.add_child(b)
	for suono in Boato.APERTO+Boato.CHIUSO:
		prova(suono.get_length()>2.0 and not suono.loop,"registrazione non ciclica")
	prova(b.emetti(0.375,0) and b.canali[0].stream in Boato.APERTO,"aperto")
	prova(not b.emetti(0.9,1),"scoppi simultanei")
	b._process(0.2)
	prova(b.emetti(0.72,6) and b.canali[1].stream in Boato.CHIUSO,"chiuso")
	prova(b.canali[1].volume_db<b.canali[0].volume_db,"distanza")
	b._process(0.2)
	prova(not b.emetti(1.0,0),"massimo due code")
	b.pulisci()
	prova(not b.canali[0].playing and not b.canali[1].playing,"reset")
	AudioServer.set_bus_mute(bus,true)
	prova(not b.emetti(0,0),"muto")
	await create_timer(0.35).timeout
	b.free()
	quit(errori)

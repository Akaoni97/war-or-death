extends SceneTree
const Suoni := preload("res://audio/assestamenti.gd")
class Eventi extends Node:
	signal intero
	signal franato(p: Vector3)
	signal tremato(p: Vector3)
	signal ceduto(nome: String, p: Vector3, giu: bool)
	signal caduto(nome: String, p: Vector3)
var errori := 0
var vista := true
func verifica(ok: bool, testo: String):
	if not ok: errori+=1
	print("OK " if ok else "ERRORE ",testo)

func _init():
	await process_frame
	var bus:=AudioServer.get_bus_index("Effetti")
	if bus<0:
		AudioServer.add_bus()
		bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"Effetti")
	AudioServer.set_bus_mute(bus,false)
	AudioServer.set_bus_volume_db(bus,0.0)
	var e:=Eventi.new()
	root.add_child(e)
	var a:=Suoni.new()
	e.add_child(a)
	a.collega(e,func(_p):return vista)
	for k in Suoni.BANCO:
		for s in Suoni.BANCO[k]:
			verifica(s.get_length()>1.0 and not s.loop,k+" durata e riproduzione singola")
	var muti := SuoniMateriali.CEDE.keys().filter(func(n: String) -> bool: return Suoni.materiale(n) == "")
	verifica(muti.all(func(n: String) -> bool: return n in ["p_divano_m", "p_fieno_m", "p_pallet_m"]), "ogni riparo che si rompe ha la sua coda %s" % [muti])
	verifica(a.voci.size()==3 and a.voci[0].bus=="Effetti","tre voci sul bus effetti")
	var p:=Vector3.ONE
	e.ceduto.emit("sconosciuto",p,false)
	verifica(a.attese.is_empty(),"nessun suono arbitrario")
	for i in 26: e.franato.emit(p)
	verifica(a.attese.size()==1,"frana unica")
	a._process(0.10)
	verifica(a.ultima.is_empty(),"spazio al colpo iniziale")
	a._process(0.30)
	verifica(a.ultima.has("muro") and a.voci[0].playing,"calcinacci ritardati")
	var primo:int=a.ultima.muro
	e.franato.emit(p)
	verifica(a.attese.is_empty(),"limite sulle raffiche")
	a._process(1.0)
	e.franato.emit(p)
	a._process(0.5)
	verifica(primo!=a.ultima.muro,"variante diversa")
	e.intero.emit()
	verifica(a.ultima.is_empty() and not a.voci[0].playing,"reset partita")
	e.tremato.emit(p)
	vista=false
	a._process(0.70)
	e.caduto.emit("p_armadio_m",p)
	verifica(a.attese.is_empty() and a.ultima.is_empty(),"nebbia prima e dopo prenotazione")
	vista=true
	AudioServer.set_bus_mute(bus,true)
	e.franato.emit(p)
	verifica(a.attese.is_empty(),"muto")
	AudioServer.set_bus_mute(bus,false)
	e.ceduto.emit("p_scaffale_m",p,true)
	verifica(a.attese.has("cartone") and a.attese.has("metallo"),"merce dopo lo scaffale")
	e.caduto.emit("p_armadio_m",p)
	e.franato.emit(p)
	verifica(a.attese.size()==3 and a.attese.has("vetro"),"massimo tre richieste")
	e.intero.emit()
	e.ceduto.emit("p_cassa_m",p,false)
	e.ceduto.emit("p_tavolo_m",p,true)
	verifica(a.attese.legno.forte,"priorita al crollo")
	e.intero.emit()
	verifica(not a.is_processing() and a.attese.is_empty(),"annullamento eventi pendenti")
	await create_timer(0.35).timeout
	e.free()
	await process_frame
	quit(errori)

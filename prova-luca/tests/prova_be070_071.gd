extends SceneTree
const Dopo = preload("res://effetti/dopobattaglia.gd")
class Campo:
	extends Node3D
	var dimensione := Vector2i(12,12)
	var fog_tex: Texture2D
	var superficie := "fango"
	var caduti := 0
	var luce := true
	var attiva := true
	var spazio := true
	func suolo(_p:Vector3) -> float: return 0.
	func materiale_be070(_p:Vector3) -> String: return superficie
	func lancia(_s,_d,_c,_t,_v,_g): caduti += 1
	func acceso(): return attiva
	func visibile(_p): return luce
	func libero(_p,_q): return spazio

var errori := 0
var prove := 0
func verifica(ok: bool, cosa: String) -> void:
	prove += 1
	if not ok:
		push_error(cosa)
		errori += 1

func _initialize() -> void:
	var m := Campo.new()
	var d := Dopo.new()
	m.add_child(d)
	d.prepara(m,m,m.acceso,m.visibile,m.libero)
	var p := Vector3(3,0,3)
	var b := AABB(p,Vector3.ONE)
	m.luce = false
	d.passo(p,Vector3.RIGHT,0,1,.1,false,false)
	d.scoppio(p)
	verifica(d.indice == 0 and d.aria.is_empty() and d.zone.is_empty(),"buio")
	m.luce = true
	d.passo(p,Vector3.RIGHT,0,2,.1,false,false)
	verifica(d.indice == 0,"squadra esclusa")
	d.passo(p,Vector3.RIGHT,0,1,.1,true,false)
	verifica(d.indice == 0,"nessun doppione con sangue")
	d.passo(p,Vector3.RIGHT,0,1,.1,false,true)
	verifica(d.indice == 2,"suola e striscio")
	m.superficie = "pulito"
	d.passo(p,Vector3.RIGHT,1,1,.1,false,false)
	verifica(d.indice == 2,"pulito")
	m.superficie = "polvere"
	for i in 300: d.passo(p,Vector3.RIGHT,i%2,1,.1,false,false)
	verifica(d.segni.visible_instance_count == 192 and d.aria.size() == 96,"budget")
	d._process(.05)
	verifica(d.voli.visible_instance_count == 0,"attesa piede")
	d._process(.1)
	verifica(d.voli.visible_instance_count == 96,"polvere")
	d._process(1)
	verifica(d.voli.visible_instance_count == 0,"dissolvenza")
	m.spazio = false
	d.scoppio(p)
	verifica(d.aria.is_empty(),"parete")
	m.spazio = true
	d.scoppio(p)
	verifica(d.aria.size()==28 and d.terreno(p)=="cenere","scoppio")
	d.guarda(1)
	verifica(d.terreno(p)=="polvere","cambio squadra")
	d.guarda(0)
	verifica(d.terreno(p+Vector3.UP)=="polvere","quota")
	for i in 20: d.scheggia(p,Vector3.RIGHT,b)
	verifica(d.lastre.size()==4,"limite lastre")
	d.varco(b)
	d._process(3)
	verifica(m.caduti==0,"varco annulla")
	d.scheggia(p,Vector3.RIGHT,b)
	d._process(.2)
	verifica(m.caduti==0,"resta appeso")
	d._process(3)
	verifica(m.caduti==1,"rilascio")
	d._process(4)
	verifica(m.caduti==1 and d.aria.is_empty(),"raffreddamento")
	for i in 40: d.scoppio(p)
	verifica(d.zone.size()==16 and d.aria.size()==96,"raffica")
	m.attiva=false
	d._process(.01)
	verifica(d.zone.is_empty() and d.aria.is_empty() and d.segni.visible_instance_count==0 and not d.is_processing(),"reset")
	m.free()
	print("BE070/071 ",prove," verifiche, ",errori," errori")
	quit(1 if errori else 0)

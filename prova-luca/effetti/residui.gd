extends Node3D
## Effetti locali, senza timer esterni o modifiche al modello di gioco.
const SH := preload("res://effetti/residui.gdshader")
const FUMO := preload("res://effetti/texture/fumo.png")
const MAX_FUOCHI := 8
const MAX_TRACCE := 48
const CARICO := ["p_scaffale_m","p_scaffale_corto_m","p_pallet_m","p_sacchi_m","p_scatoloni_m"]
var fuochi: Array[Dictionary] = []
var tracce: Array[MeshInstance3D] = []
var colpiti := {}
var esposti := {}
var aloni:Array[Dictionary]=[]
var luce:OmniLight3D
var fonte_luce:MultiMeshInstance3D
enum Finitura { LEGNO, CARTONE, METALLO, CEMENTO, TESSUTO, POLIMERO }

static func finitura(nome:String,cosa:String) -> int:
	match nome:
		"p_scatoloni_m","p_scaffale_m","p_scaffale_corto_m","p_corsiaA_m","p_corsiaB_m","p_corsiaC_m":return Finitura.CARTONE
		"p_gomme_m","p_monitor_m","p_fotocopiatrice_m","p_carrelli_m":return Finitura.POLIMERO
		"p_pallet_m":return Finitura.LEGNO
	match cosa:
		"legno":return Finitura.LEGNO
		"sacco":return Finitura.TESSUTO
		"muro":return Finitura.CEMENTO
	return Finitura.METALLO

var riserva:=preload("res://effetti/riserva_fx.gd").new()
var aria:Node3D
var nebbia: Texture2D
var dimensione: Vector2
var abilitato: Callable

func prepara(fog: Texture2D, dim: Vector2, attivo: Callable) -> void:
	nebbia = fog
	dimensione = dim
	abilitato = attivo
	var d := get_parent()
	if d != null and d.has_signal("traccia") and d.has_signal("scoppiato"):
		var rete := preload("res://effetti/guasti.gd").new()
		add_child(rete)
		rete.prepara(d,attivo)
		aria=preload("res://effetti/aria.gd").new()
		add_child(aria)
		aria.prepara(d,attivo)
		d.scoppiato.connect(_spinta)
	set_process(false)

func inizia() -> void:
	esposti.clear()
	colpiti.clear()

func fusto(pos: Vector3) -> void:
	if abilitato.call(): _crea(pos+Vector3.UP*0.025,null,1.0)

func investi(r: Dictionary, forza: float) -> void:
	if forza < 0.32 or not abilitato.call(): return
	var n: MeshInstance3D = r.nodo
	if not is_instance_valid(n) or not n.visible: return
	var nome:String=r.get("nome","")
	var tipo:=finitura(nome,r.cosa)
	# Soltanto i bersagli dello scoppio originale. Gli aloni non chiamano _crea.
	if r.cosa!="legno" and nome not in CARICO:
		if not esposti.has(n) or forza>esposti[n].forza:
			esposti[n]={n=n,p=n.to_local(r.pos),forza=forza,tipo=tipo}
		return
	if not colpiti.has(n) or forza > colpiti[n].forza:
		colpiti[n] = {n=n,pos=r.pos+r.normale*0.035,forza=forza,tipo=tipo}

func accendi() -> void:
	var ordine := colpiti.values()
	colpiti.clear()
	ordine.sort_custom(func(a,b): return a.forza>b.forza)
	for i in mini(2,ordine.size()):
		var c: Dictionary = ordine[i]
		if is_instance_valid(c.n) and c.n.visible: _crea(c.pos,c.n,0.42+c.forza*0.43,c.tipo)

	var soli:=esposti.values()
	esposti.clear()
	soli.sort_custom(func(a,b):return a.forza>b.forza)
	for i in mini(3,soli.size()):
		var h:Dictionary=soli[i]
		if not is_instance_valid(h.n) or not h.n.visible or h.n in tracce:continue
		if aloni.size()>=8:_alone(aloni.pop_front(),1.0)
		_registra(h.n,h.tipo)
		h.eta=0.0
		aloni.append(h)
		set_process(true)

func _registra(n:MeshInstance3D,tipo:int) -> void:
	tracce.erase(n)
	tracce.append(n)
	n.set_instance_shader_parameter("materia_cotta",float(tipo))
	if tracce.size()>MAX_TRACCE:
		for i in tracce.size():
			var vecchio:=tracce[i]
			if fuochi.any(func(f):return f.n==vecchio) or aloni.any(func(a):return a.n==vecchio):continue
			tracce.remove_at(i)
			_cancella(vecchio)
			break

func _alone(h:Dictionary,u:float) -> void:
	if not is_instance_valid(h.n):return
	var p:Vector3=h.p
	var r:float=(.085+.295*h.forza)*(.45+.55*smoothstep(0.0,1.0,u))
	h.n.set_instance_shader_parameter("carbonizzato",Vector4(p.x,p.y,p.z,r))

func _cancella(n: MeshInstance3D) -> void:
	if is_instance_valid(n):
		n.set_instance_shader_parameter("materia_cotta",0.0)
		n.set_instance_shader_parameter("carbonizzato",Vector4.ZERO)
		n.set_instance_shader_parameter("calore_residuo",0.0)

func _fine(i: int) -> void:
	var f := fuochi[i]
	if is_instance_valid(f.n): f.n.set_instance_shader_parameter("calore_residuo",0.0)
	f.fx.visible = false
	riserva.lascia(f.fx)
	fuochi.remove_at(i)

func pulisci() -> void:
	esposti.clear()
	aloni.clear()
	fonte_luce=null
	if luce!=null:luce.visible=false
	colpiti.clear()
	while not fuochi.is_empty(): _fine(fuochi.size()-1)
	for n in tracce: _cancella(n)
	tracce.clear()
	set_process(false)

func _crea(pos: Vector3, n: MeshInstance3D, forza: float, tipo:=0) -> void:
	var locale := n.to_local(pos) if n != null else pos
	for i in range(fuochi.size()-1,-1,-1):
		var f := fuochi[i]
		if f.n == n and (n != null or pos.distance_to(f.locale)<0.6):
			f.eta = minf(f.eta,1.0)
			f.mat.set_shader_parameter("urto",Vector3.ZERO)
			return
	if fuochi.size()>=MAX_FUOCHI:
		var vecchio := 0
		for i in fuochi.size():
			if fuochi[i].eta>fuochi[vecchio].eta: vecchio=i
		_fine(vecchio)
	if n != null:
		_registra(n,tipo)
	var seme:=absi(hash(pos))%4
	var fx:=riserva.prendi(self,SH,AABB(Vector3(-3,-1,-3),Vector3(6,7,6)))
	fx.multimesh=riserva.modello(44,seme,0,44 if n==null else 32)
	var mat:ShaderMaterial=fx.material_override
	mat.set_shader_parameter("eta",0.0)
	mat.set_shader_parameter("urto",Vector3.ZERO)
	mat.set_shader_parameter("corrente",aria.vento() if aria!=null else Vector2(0.67,-0.23))
	mat.set_shader_parameter("fog_map",nebbia)
	mat.set_shader_parameter("map_size",dimensione)
	mat.set_shader_parameter("fumo",FUMO)
	mat.set_shader_parameter("forza",forza)
	mat.set_shader_parameter("terra",n==null)
	fx.global_position = pos
	fx.visible=true
	fuochi.append({seme=seme,fase=0,n=n,locale=locale,terra=n==null,fx=fx,mat=mat,eta=0.0,forza=forza,raggio=0.0})
	set_process(true)

func _process(dt: float) -> void:
	if not abilitato.call():
		pulisci()
		return
	for i in range(fuochi.size()-1,-1,-1):
		var f := fuochi[i]
		f.eta += dt
		var t: float = f.eta
		if t>=90.0 or (not f.terra and (not is_instance_valid(f.n) or not f.n.is_visible_in_tree())):
			_fine(i)
			continue
		var fase:=2 if t>=69.0 else (1 if t>=(8.0 if f.terra else 6.5) else 0)
		if fase!=f.fase:
			f.fase=fase
			var fine:=32 if not f.terra else (44 if fase==0 else 43)
			f.fx.multimesh=riserva.modello(44,f.seme,[0,11,20][fase],fine)
		f.mat.set_shader_parameter("eta",t)
		if not f.terra:
			var n: MeshInstance3D = f.n
			var p: Vector3 = f.locale
			f.fx.global_position = n.to_global(p)
			var raggio := (0.245+0.49*smoothstep(0.0,12.0,t))*float(f.forza)
			f.raggio = maxf(raggio,f.raggio)
			if t<=12.0 or t-dt<=12.0: n.set_instance_shader_parameter("carbonizzato",Vector4(p.x,p.y,p.z,f.raggio))
			if t-dt<=48.0: n.set_instance_shader_parameter("calore_residuo",(1.0-smoothstep(6.0,48.0,t))*(0.68+0.12*sin(14.4*t)+0.09*sin(23.7*t)))
	for i in range(aloni.size()-1,-1,-1):
		var h:=aloni[i]
		h.eta+=dt
		_alone(h,minf(1.0,h.eta/2.6))
		if h.eta>=2.6:aloni.remove_at(i)
	_riflesso()
	if fuochi.is_empty() and aloni.is_empty(): set_process(false)

# Un solo bagliore per scena. Nessun aggiornamento quando il fuoco è spento.
func _riflesso() -> void:
	var migliore:=0.0
	var priorita:=0.0
	var punto:=Vector3.ZERO
	var sorgente:MultiMeshInstance3D
	for f in fuochi:
		var t:float=f.eta
		if t>=8.0:continue
		var p:Vector3=f.fx.global_position
		if aria==null or not is_instance_valid(aria.fonte) or not aria.fonte._udibile(p):continue
		var k:float=f.forza*smoothstep(0.0,.45,t)*(1.0-smoothstep(2.0,8.0 if f.terra else 6.5,t))
		var punteggio:float=k*(1.15 if f.fx==fonte_luce else 1.0)
		if punteggio<=priorita:continue
		priorita=punteggio
		migliore=k
		punto=p
		sorgente=f.fx
	if sorgente==null:
		if luce!=null:luce.visible=false
		fonte_luce=null
		return
	if luce==null:
		luce=OmniLight3D.new()
		luce.light_color=Color(1.0,.49,.17)
		luce.light_specular=.13
		luce.omni_range=1.72
		luce.shadow_enabled=false
		add_child(luce)
	fonte_luce=sorgente
	luce.visible=true
	luce.global_position=punto+Vector3.UP*.28
	var fase:float=sorgente.material_override.get_shader_parameter("eta")
	luce.light_energy=migliore*(1.42+.18*sin(fase*9.7)+.11*sin(fase*16.3))

func _spinta(pos:Vector3) -> void:
	if not abilitato.call() or not aria.fonte._udibile(pos): return
	for f in fuochi:
		var delta:Vector3=f.fx.global_position-pos
		if absf(delta.y)>1.8: continue
		var via:=Vector2(delta.x,delta.z)
		var d:=via.length()
		if d<0.08 or d>4.5: continue
		if aria.libero(pos+Vector3.UP*0.42,via.normalized(),d)<d-0.1: continue
		via=via.normalized()*(1.0-d/4.5)
		f.mat.set_shader_parameter("urto",Vector3(via.x,via.y,f.eta))

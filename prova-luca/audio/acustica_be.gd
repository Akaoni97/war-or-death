extends RefCounted
## BE-050/051. Si ascolta dalla casella inquadrata. Il punto di emissione
## seleziona la coda registrata. I muri vivi attenuano il percorso diretto.
const GRUPPO := &"be051_pareti"
const CANALI := ["Effetti","Lato -2","Lato -1","Lato 1","Lato 2"]
const CODA_DB := {"strada":-1.6,"capannone":0.0,"uffici":-1.0}

static func zona(p:Vector3) -> String:
	if p.x<7.0 or p.x>=23.0 or p.z<3.0 or p.z>=14.0:return "strada"
	return "uffici" if p.x>=17.0 else "capannone"

static func prepara() -> void:
	# Filtri condivisi fissi. Mai cambiare un filtro durante un'altra raffica.
	for bus: String in CANALI:
		var nome:="BE051 "+bus
		if AudioServer.get_bus_index(nome)>=0 or AudioServer.get_bus_index(bus)<0:continue
		var i:=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(i,nome)
		AudioServer.set_bus_send(i,bus)
		var filtro:=AudioEffectLowPassFilter.new()
		filtro.cutoff_hz=1750.
		filtro.resonance=.12
		filtro.db=AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(i,filtro)

static func canale(bus:String, grado:int) -> String:
	if grado<2:return bus
	var nome:="BE051 "+bus
	return nome if AudioServer.get_bus_index(nome)>=0 else bus

static func ostacoli(da:Vector3, a:Vector3, muri:Array) -> int:
	if not da.is_finite() or not a.is_finite():return 0
	da.y=.54
	a.y=.54
	var delta:=a-da
	if delta.length_squared()<.04:return 0
	var lato:=delta.normalized().cross(Vector3.UP)*.20
	var bloccati:=0
	for k in [0,-1,1]:
		var inizio:Vector3=da+lato*k
		var fine:Vector3=a+lato*k
		for b:AABB in muri:
			if b.has_point(inizio) or b.has_point(fine):continue
			if b.intersects_segment(inizio,fine)!=null:
				bloccati+=1
				break
	return bloccati

static func schermo(n:Node,pos:Vector3,rif:Vector3) -> int:
	if not n.is_inside_tree():return 0
	for d in n.get_tree().get_nodes_in_group(GRUPPO):
		if d.is_queued_for_deletion() or d.get_viewport()!=n.get_viewport() or not d.is_visible_in_tree():continue
		if not is_instance_valid(d.mappa) or d.mappa.nome!="Magazzino":continue
		return ostacoli(pos,rif,d._muri)
	return 0

static func zoom(camera:Camera3D,rif:Vector3) -> float:
	if camera==null or not rif.is_finite():return 0.
	var distanza:=camera.global_position.distance_to(rif)
	return -2.2*smoothstep(8.,34.,distanza)

static func perdita(grado:int) -> float:
	return [0.,1.7,3.8,6.6][clampi(grado,0,3)]

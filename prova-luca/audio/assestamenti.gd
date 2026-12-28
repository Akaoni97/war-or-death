extends Node
## Code brevi dopo un cedimento. Nessun ascolto dei singoli urti dei rottami.
const VOCI := 3
const BANCO := {
	"muro": [preload("res://audio/assestamenti/muro_0.mp3"),preload("res://audio/assestamenti/muro_1.mp3"),preload("res://audio/assestamenti/muro_2.mp3")],
	"legno": [preload("res://audio/assestamenti/legno_0.mp3"),preload("res://audio/assestamenti/legno_1.mp3"),preload("res://audio/assestamenti/legno_2.mp3")],
	"metallo": [preload("res://audio/assestamenti/metallo_0.mp3"),preload("res://audio/assestamenti/metallo_1.mp3"),preload("res://audio/assestamenti/metallo_2.mp3")],
	"vetro": [preload("res://audio/assestamenti/vetro_0.mp3"),preload("res://audio/assestamenti/vetro_1.mp3"),preload("res://audio/assestamenti/vetro_2.mp3")],
	"cartone": [preload("res://audio/assestamenti/cartone_0.mp3"),preload("res://audio/assestamenti/cartone_1.mp3"),preload("res://audio/assestamenti/cartone_2.mp3")],
}
const LIVELLO := {"muro":-5.0,"legno":-4.0,"metallo":-6.0,"vetro":-7.0,"cartone":-8.0}
var voci: Array[AudioStreamPlayer] = []
var attese := {}
var pausa := {}
var ultima := {}
var visibile: Callable
var caso := RandomNumberGenerator.new()
var tempo := 0.0

func _ready() -> void:
	caso.randomize()
	for i in VOCI:
		var p := AudioStreamPlayer.new()
		p.bus = &"Effetti"
		add_child(p)
		voci.append(p)
	set_process(false)

func collega(danni: Node, filtro: Callable) -> void:
	visibile = filtro
	danni.connect("intero",pulisci)
	danni.connect("franato",_frana)
	danni.connect("tremato",_lamiera)
	danni.connect("ceduto",_cede)
	danni.connect("caduto",_cade)

func pulisci() -> void:
	for p in voci: p.stop()
	attese.clear()
	pausa.clear()
	ultima.clear()
	tempo = 0.0
	set_process(false)

## Quello che e morbido (divano, fieno, sacchi) non ha coda.
static func materiale(nome: String) -> String:
	match nome:
		"p_cassa_m","p_scrivania_m","p_tavola_m","p_tavolo_m","p_libreria_m","p_letto_legno_m","p_cassapanca_m","p_carretto_m","p_bancarella_m","p_accettazione_m","p_banco_farmacia_m","p_bancone_m","p_banconeA_m","p_cubicolo_m","p_frutta_m","p_munizioni_m","p_officina_m","p_ribaltata_m": return "legno"
		"p_scaffale_m","p_scaffale_corto_m","p_sedie_m","p_schedario_m","p_server_m","p_barella_m","p_frigo_rotto_m","p_lavatrice_m","p_operatorio_m","p_letto_m","p_moto_m","p_letto_giu_m","p_fotocopiatrice_m","p_serbatoio_m": return "metallo"
		"p_armadio_m","p_farmaci_m","p_monitor_m","p_faro_m","p_lampione_m","p_distributore_m": return "vetro"
		"p_scatoloni_m","p_corsiaA_m","p_corsiaB_m","p_corsiaC_m": return "cartone"
		"p_mattoni_m","p_vaso_m": return "muro"
	return ""

func _frana(pos: Vector3) -> void: prenota("muro",pos,0.31,true)
func _lamiera(pos: Vector3) -> void: prenota("metallo",pos,0.48,false)
func _cade(nome: String, pos: Vector3) -> void: _cede(nome,pos,true)

func _cede(nome: String, pos: Vector3, crollo: bool) -> void:
	var tipo := materiale(nome)
	prenota(tipo,pos,0.14 if tipo=="vetro" else 0.24,crollo)
	if nome in ["p_scaffale_m","p_scaffale_corto_m"] and crollo:
		prenota("cartone",pos,0.64,false)

func udibile(pos: Vector3) -> bool:
	var bus := AudioServer.get_bus_index(&"Effetti")
	return bus>=0 and not AudioServer.is_bus_mute(bus) and AudioServer.get_bus_volume_db(bus)> -60 and visibile.is_valid() and visibile.call(pos)

func prenota(tipo: String, pos: Vector3, ritardo: float, forte: bool) -> void:
	if not BANCO.has(tipo) or not udibile(pos): return
	if attese.has(tipo):
		if forte and not attese[tipo].forte:
			attese[tipo].forte=true
			attese[tipo].pos=pos
		return
	if tempo < pausa.get(tipo,0.0) or attese.size()>=VOCI: return
	attese[tipo]={pos=pos,quando=tempo+ritardo+caso.randf_range(0.0,0.055),forte=forte}
	set_process(true)

func _process(dt: float) -> void:
	tempo+=dt
	for tipo in attese.keys():
		var q: Dictionary=attese[tipo]
		if tempo<q.quando: continue
		attese.erase(tipo)
		if not udibile(q.pos): continue
		for p in voci:
			if p.playing: continue
			var indice := caso.randi_range(0,2)
			if indice==ultima.get(tipo,-1): indice=(indice+1)%3
			ultima[tipo]=indice
			var camera := get_viewport().get_camera_3d()
			var distanza := 0.0
			if camera:
				var punto := camera.to_local(q.pos)
				distanza=minf(15.0,Vector2(punto.x,punto.y).length()*0.79)
			p.stream=BANCO[tipo][indice]
			p.pitch_scale=1.0
			p.volume_db=float(LIVELLO[tipo])-distanza-(0.0 if q.forte else 4.0)
			p.play()
			pausa[tipo]=tempo+0.78
			break
	if attese.is_empty() and not voci.any(func(p): return p.playing) and tempo>float(pausa.values().max() if not pausa.is_empty() else 0.0):
		set_process(false)

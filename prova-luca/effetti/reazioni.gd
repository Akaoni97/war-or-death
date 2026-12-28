extends MultiMeshInstance3D
## Risposte visive ai colpi. Una sola superficie, nessuna modifica a turni o vista.
## Un effetto per sorgente, con priorità agli scoppi. Il tempo è quello della scena.
const GRUPPI := {
	"corrente": ["p_antenna_m", "p_ascensore_m", "p_distributore_m", "p_fotocopiatrice_m", "p_generatore_m", "p_muletto_m", "p_server_m", "p_ups_m"],
	"luce": ["p_faro_m", "p_lampione_m", "p_monitor_m", "p_riflettore_m"],
	"liquidi": ["p_cisterna_m", "p_serbatoio_m"],
	"pressione": ["p_bombole_m", "p_caldaia_m", "p_frigo_m", "p_frigo_rotto_m", "p_lavatrice_m"],
	"motori": ["p_fusca_m", "p_ambulanza_m", "p_furgone_m", "p_moto_m", "p_motrice_m", "p_pickup_m", "p_taniche_m"],
	"fibre": ["p_albero_m", "p_albero_spoglio_m", "p_cassa_m", "p_cassapanca_m", "p_carretto_m", "p_fieno_m", "p_letto_legno_m", "p_libreria_m", "p_pallet_m", "p_scatoloni_m", "p_spaventapasseri_m", "p_tavola_m", "p_tronco_m"],
	"metallo": ["p_armadietti_m", "p_cannone_m", "p_carrelli_m", "p_cassa_armi_m", "p_containerA_m", "p_containerB_m", "p_containerC_m", "p_cucina_m", "p_deposito_m", "p_frisia_m", "p_munizioni_m", "p_obitorio_m", "p_officina_m", "p_rimorchio_m", "p_scaffale_m", "p_scaffale_corto_m", "p_schedario_m"],
	"arredo": ["p_bancarella_m", "p_banco_m", "p_banco_farmacia_m", "p_bancone_m", "p_banconeA_m", "p_cubicolo_m", "p_ribaltata_m", "p_scrivania_m", "p_tavolo_m", "p_accettazione_m"],
	"fragile": ["p_armadio_m", "p_farmaci_m", "p_vaso_m", "p_corsiaA_m", "p_corsiaB_m", "p_corsiaC_m"],
	"morbido": ["p_barella_m", "p_divano_m", "p_letto_m", "p_letto_giu_m", "p_operatorio_m", "p_sacchi_m", "p_sedie_m", "p_tenda_m", "p_gomme_m", "p_frutta_m"],
	"pietra": ["p_jersey_m", "p_macerie_m", "p_masso_m", "p_mattoni_m", "p_pilastro_m", "p_scale_m"],
	"dedicato": ["p_barile_m"],
}
enum Tipo { SCINTILLE, ACQUA, VAPORE, FIAMMA, POLVERE, SCAGLIE, VETRO, SASSI }
const MASSIMO := 12
const PARTICELLE := 18
const DURATA := [0.55, 1.4, 1.15, 1.15, 0.62, 0.72, 0.64, 0.58]
var famiglie := {}
var sorgenti: Array[Dictionary] = []
var attiva: Callable

func prepara(nebbia: Texture2D, dimensione: Vector2, abilitata: Callable) -> void:
	attiva = abilitata
	for gruppo in GRUPPI:
		for nome in GRUPPI[gruppo]: famiglie[nome] = gruppo
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = MASSIMO * PARTICELLE
	multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://effetti/reazioni.gdshader")
	mat.set_shader_parameter("map_size",dimensione)
	if nebbia != null: mat.set_shader_parameter("fog_map",nebbia)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-2,-2,-2),Vector3(dimensione.x+4,12,dimensione.y+4))
	pulisci()

func pulisci() -> void:
	_svuota()

func _svuota() -> void:
	sorgenti.clear()
	multimesh.visible_instance_count = 0
	set_process(false)

func stacca(n: Node3D) -> void:
	for i in range(sorgenti.size()-1,-1,-1):
		if is_same(sorgenti[i].chiave,n): sorgenti.remove_at(i)

static func famiglia_parete(r: Dictionary, materiali: Dictionary, punti: Array) -> String:
	if not r.has("limiti") or absf(r.normale.y)>0.1: return ""
	for q in punti:
		if q.box.has_point(r.pos) and r.normale.dot(q.verso)>0.8: return q.tipo
	var p: Vector3 = r.limiti.get_center()
	return materiali.get(Vector2i(roundi(p.x*2),roundi(p.z*2)), "pietra")

# Le condizioni tattiche sono decise dalla battaglia. Qui solo il transitorio iniziale.
func evento(tipo: String, cella: Vector2i, p: Vector3) -> void:
	var gruppo: String = {"prende":"innesco","spento":"spegnimento","allaga":"spruzzo","scossa":"arco"}.get(tipo,"")
	if gruppo == "": return
	var verso := Vector3(0.52,0.65,0.55).normalized() if tipo=="allaga" else Vector3.UP
	var dati := {nodo=null, limiti=cella, pos=p+Vector3.UP*(0.06 if tipo=="scossa" else 0.34), normale=verso}
	impatto(dati,true,p.y,gruppo)

func impatto(r: Dictionary, scoppio: bool, pavimento: float, parete := "") -> void:
	if not attiva.call(): return
	var gruppo: String = parete if parete != "" else famiglie.get(r.get("nome",""),"")
	if gruppo in ["","dedicato"]: return
	var origine: Vector3 = r.pos
	var chiave: Variant = r.nodo if r.nodo != null else r.get("limiti")
	if chiave == null: return
	var vecchio := -1
	for i in sorgenti.size():
		if is_same(sorgenti[i].chiave,chiave):
			vecchio = i
			break
	if vecchio >= 0 and parete!="spegnimento":
		var s := sorgenti[vecchio]
		if s.tempo < 0.08 and (not scoppio or s.scoppio): return
		elif s.tipo == Tipo.FIAMMA or (s.tipo in [Tipo.VAPORE,Tipo.ACQUA] and s.tempo < 1.0): return
	var tipo := Tipo.POLVERE
	match gruppo:
		"corrente","luce","lamiera": tipo = Tipo.SCINTILLE
		"spruzzo","tubo": tipo = Tipo.ACQUA
		"liquidi","pressione","spegnimento": tipo = Tipo.VAPORE
		"innesco": tipo = Tipo.FIAMMA
		"arco","motori": tipo = Tipo.SCINTILLE
		"fibre": tipo = Tipo.SCAGLIE
		"metallo": tipo = Tipo.SCINTILLE
		"fragile": tipo = Tipo.VETRO
		"arredo","legno": tipo = Tipo.SCAGLIE
		"sassi": tipo = Tipo.SASSI
		"morbido","pietra","cemento": tipo = Tipo.POLVERE
		_: return
	if vecchio >= 0: sorgenti.remove_at(vecchio)
	if sorgenti.size() >= MASSIMO:
		var indice := 0
		for i in sorgenti.size():
			if sorgenti[i].tipo not in [Tipo.FIAMMA,Tipo.ACQUA,Tipo.VAPORE]:
				indice = i
				break
		sorgenti.remove_at(indice)
	var n: Vector3 = r.normale
	sorgenti.append({chiave=chiave, tipo=tipo, tempo=0.0, scoppio=scoppio, p=origine+n*0.035,
		n=n, suolo=minf(origine.y,pavimento)+0.01, seme=posmod(hash(origine),991)/991.0})
	set_process(true)

func _process(dt: float) -> void:
	if not attiva.call():
		_svuota()
		return
	var usati := 0
	for i in range(sorgenti.size()-1,-1,-1):
		var s := sorgenti[i]
		var tipo: int = s.tipo
		s.tempo += dt
		if s.tempo >= DURATA[tipo] or (s.chiave is Node3D and (not is_instance_valid(s.chiave) or not s.chiave.visible)):
			sorgenti.remove_at(i)
			continue
		var fine := minf(1.0,(DURATA[tipo]-s.tempo)*3.0)
		var getto := tipo in [Tipo.FIAMMA,Tipo.ACQUA,Tipo.VAPORE]
		var quanti := PARTICELLE if getto or s.scoppio else 9
		if tipo == Tipo.POLVERE: quanti = 5
		for j in quanti:
			var fase := fposmod(j*0.618034+s.seme,1.0)
			var vita := 0.30+fase*0.24
			if tipo==Tipo.VAPORE or tipo==Tipo.FIAMMA: vita += 0.49
			var eta: float = s.tempo - (float(j)/quanti*vita if getto else fase*0.04)
			if eta<0.0: continue
			if getto: eta = fmod(eta,vita)
			var u := eta/vita
			if u>=1.0: continue
			var p: Vector3 = s.p
			var n: Vector3 = s.n
			var angolo: float = j*2.4+s.seme*TAU
			var d := Vector3(cos(angolo),0,sin(angolo))
			var asse := Vector3.UP
			var largo := 0.012
			var alto := 0.075
			match tipo:
				Tipo.FIAMMA:
					p += d*(0.07+0.07*u)+Vector3(0.10*u+sin(eta*9+angolo)*0.032,eta*0.82,0.0)
					largo = 0.16+u*0.15
					alto = largo*1.48
				Tipo.POLVERE,Tipo.VAPORE:
					p += n*eta*(1.0-u*0.53)+d*0.13*u+Vector3.UP*eta*0.28
					largo = 0.085+u*0.39
					alto = largo
				_:
					var v := n*(0.75+fase*1.8)+d*0.83+Vector3.UP*(0.55+sin(angolo*3.0))
					if tipo==Tipo.ACQUA:
						v = n*(1.1+fase*0.5)+d*0.15+Vector3.UP*0.37
						largo = 0.019
						alto = 0.115
					elif tipo != Tipo.SCINTILLE:
						largo = 0.027
						alto = 0.049
					p += v*eta + Vector3.DOWN*4.9*eta*eta
					asse = (v+Vector3.DOWN*9.8*eta).normalized()
					if p.y<s.suolo: continue
			var rot := Basis(Quaternion(Vector3.UP,asse))
			multimesh.set_instance_transform(usati,Transform3D(rot*Basis.from_scale(Vector3(largo,alto,1)),p))
			multimesh.set_instance_custom_data(usati,Color(tipo/8.0,u,fase,fine))
			usati += 1
	multimesh.visible_instance_count = usati
	if sorgenti.is_empty(): set_process(false)

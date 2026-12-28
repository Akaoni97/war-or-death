class_name FinestreVista
extends Node3D
## Le finestre del Supermercato: parapetto, montanti, vetro, schegge nel telaio e pezzi che volano e restano a terra.
## Solo immagini: lo stato lo sa TavolaCarte. `mostra` mette tutto in pari di colpo, `rompi` e `pulisci` lo fanno vedere.

const SOGLIA := 0.30           # altezza del parapetto: chi scavalca la usa (PedinaSuperstite, GestiZombie)
const ALTO := 0.88
const LARGO := 0.90
const Vetro := preload("res://effetti/vetro_be68.gd")
const PEZZI := 52
const RESTO := 9               # pezzi in piu che cadono togliendo le schegge
const GIU := 9.0

class Finestra:
	var nodo: Node3D
	var stato := Finestre.Stato.INTERA
	var vetro: MeshInstance3D
	var lustro: ShaderMaterial
	var denti: Array[MeshInstance3D] = []      # schegge rimaste: sinistra, sotto, destra
	var pezzi: MultiMeshInstance3D
	var pos := PackedVector3Array()
	var vel := PackedVector3Array()
	var asse := PackedVector3Array()
	var giri := PackedFloat32Array()           # radianti al secondo
	var ang := PackedFloat32Array()
	var vivi := 0                              # quanti pezzi sono partiti
	var moto := 0.0                            # secondi di volo che restano
	var origine := Vector2.ZERO
	var crepa: MeshInstance3D
	var attesa := 0.0

var _di: Dictionary[Vector3i, Finestra] = {}
var _mappa: Mappa
var _cristallo: ShaderMaterial
static var _scheggia: ArrayMesh


func prepara(m: Mappa) -> void:
	_cristallo = Vetro.materiale(m)
	_mappa = m; var ferro := StandardMaterial3D.new(); ferro.albedo_color = Color(0.20, 0.22, 0.23); ferro.metallic = 0.6; ferro.roughness = 0.45
	for bordo: Vector3i in m.board.finestre:
		var b := TavolaCarte.lati(bordo)
		var f := Finestra.new(); var k := chiave(b[0], b[1]); var n := Node3D.new(); add_child(n); f.nodo = n; _di[k] = f
		n.position = (Mappa.at(b[0]) + Mappa.at(b[1])) / 2; if m.board.muri_su.has(bordo): n.position.y = maxf(Mappa.at(b[0]).y, Mappa.at(b[1]).y)
		var z := (Mappa.at(b[1]) - Mappa.at(b[0])).normalized(); n.basis = Basis(Vector3.UP.cross(z), Vector3.UP, z)
		_pezzo(n, Vector3(1.0, SOGLIA, 0.12), Vector3(0, SOGLIA / 2, 0), m.wall_mat); _pezzo(n, Vector3(1.0, 0.03, 0.17), Vector3(0, SOGLIA + 0.012, 0), ferro)
		for s in [-1, 1]: _pezzo(n, Vector3(0.05, ALTO - SOGLIA + 0.06, 0.09), Vector3(0.475 * s, (ALTO + SOGLIA) / 2 + 0.02, 0), ferro)
		f.lustro = ShaderMaterial.new(); f.lustro.shader = preload("res://effetti/vetro_zombie.gdshader"); f.lustro.set_shader_parameter("fog_map", m.fog_tex); f.lustro.set_shader_parameter("map_size", Vector2(m.dimensione))
		var q := QuadMesh.new(); q.size = Vector2(LARGO, ALTO - SOGLIA - 0.02); f.vetro = MeshInstance3D.new(); f.vetro.mesh = q; f.vetro.position.y = (ALTO + SOGLIA) / 2 + 0.02; f.vetro.material_override = f.lustro; f.vetro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(f.vetro)
		var rg := RandomNumberGenerator.new(); rg.seed = hash(k)
		for lato in 3: var d := MeshInstance3D.new(); d.mesh = _denti(rg, lato); d.material_override = _cristallo; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; d.visible = false; n.add_child(d); f.denti.append(d)
		f.origine = Vector2(rg.randf_range(-0.16,0.16),rg.randf_range(0.52,0.71))


static func chiave(a: Vector2i, b: Vector2i) -> Vector3i:
	var c := Vector2i(mini(a.x, b.x), mini(a.y, b.y)); return Vector3i(c.x, c.y, 0 if a.y == b.y else 1)


func _pezzo(su: Node3D, v: Vector3, p: Vector3, m: Material) -> void:
	var b := BoxMesh.new(); b.size = v; var n := MeshInstance3D.new(); n.mesh = b; n.position = p; n.material_override = m; su.add_child(n)



## Le punte rimaste nel telaio: 0 a sinistra, 1 sotto, 2 a destra.
static func _denti(rg: RandomNumberGenerator, lato: int) -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_normal(Vector3.BACK); var lungo := LARGO if lato == 1 else ALTO - SOGLIA; var t := 0.0
	var ultimo := 0.02
	while t<lungo-0.002:
		var w := minf(rg.randf_range(0.026,0.122),lungo-t)
		var h := rg.randf_range(0.005,0.035)
		if rg.randf()<0.25: h += rg.randf_range(0.04,0.108)
		var punta := Vector2(t+w*rg.randf_range(0.12,0.9),maxf(h,ultimo)*rg.randf_range(0.55,1.35))
		var bordo := [Vector2(t,0),Vector2(t,ultimo),punta,Vector2(t+w,h),Vector2(t+w,0)]
		for j in [0,1,2,0,2,4,4,2,3]:
			var v: Vector2 = bordo[j]
			var p := Vector2(v.x-LARGO/2,SOGLIA+0.02+v.y) if lato==1 else Vector2((-LARGO/2+v.y) if lato==0 else (LARGO/2-v.y),SOGLIA+v.x)
			s.set_uv(Vector2(0.28,clampf(0.25-v.y*1.73,0.01,0.25)))
			s.add_vertex(Vector3(p.x,p.y,sin(t*31)*v.y*0.095))
		ultimo = h
		t += w
	return s.commit()


static func _pezzetto() -> ArrayMesh:
	if _scheggia == null:
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_normal(Vector3.UP)
		var i := 0
		for v: Vector3 in [Vector3(-0.5,0,-0.35),Vector3(0.55,0,-0.2),Vector3(-0.1,0,0.6)]:
			s.set_uv([Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN][i])
			s.add_vertex(v)
			i += 1
		_scheggia = s.commit()
	return _scheggia


# --- cosa succede

func stato(a: Vector2i, b: Vector2i) -> int: var f: Finestra = _di.get(chiave(a, b)); return f.stato if f != null else -1


## Tutto in pari con le regole, senza farlo vedere: partita nuova, o cose successe lontano.
func mostra(t: TavolaCarte) -> void:
	for k in _di:
		var f := _di[k]; var s: int = t.finestre.get(k, Finestre.Stato.INTERA)
		if f.stato == s: continue
		if s < f.stato and f.pezzi != null: f.pezzi.queue_free(); f.pezzi = null; f.moto = 0.0
		if s >= Finestre.Stato.SCHEGGE and f.pezzi == null: _lancia(f, Vector3.BACK, 1.0); while f.moto > 0.0: _vola(f, 0.05)
		_metti(f, s)


func _metti(f: Finestra, s: int) -> void:
	f.stato = s as Finestre.Stato
	f.vetro.visible = s < Finestre.Stato.SCHEGGE
	f.lustro.set_shader_parameter("crepe",0.0)
	if s==Finestre.Stato.CREPATA and f.crepa==null: _incrina(f)
	if f.crepa!=null: f.crepa.visible = s==Finestre.Stato.CREPATA
	f.attesa = 0.0
	for d in f.denti: d.visible = s == Finestre.Stato.SCHEGGE


## da, a: le due caselle, nel verso del colpo. La vetrina va in quello stato e i pezzi volano di la.
func _incrina(f: Finestra) -> void:
	if f.crepa!=null: return
	f.crepa = MeshInstance3D.new()
	f.crepa.mesh = Vetro.ragnatela(f.origine,hash(f.nodo.position))
	f.crepa.material_override = _cristallo
	f.crepa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.nodo.add_child(f.crepa)

func rompi(da: Vector2i, a: Vector2i, s: int, forza := 1.0, punto := Vector3.INF) -> void:
	var f: Finestra = _di.get(chiave(da, a))
	if f == null or f.stato >= s: return
	if punto.is_finite() and f.crepa==null:
		var locale := f.nodo.to_local(punto)
		f.origine = Vector2(clampf(locale.x,-0.405,0.405),clampf(locale.y,0.37,0.83))
	var rottura := s>=Finestre.Stato.SCHEGGE and f.stato<Finestre.Stato.SCHEGGE
	if rottura: _lancia(f,f.nodo.basis.inverse()*Vector3(a.x-da.x,0,a.y-da.y),forza)
	_metti(f, s)
	if rottura and Ambiente.attiva:
		# La partita suona il primo schianto. Nei tratti vetrati continui
		# aggiungiamo solo la coda dei cocci, filtrata dalla visibilità.
		var passo := Vector2i(a.y-da.y,da.x-a.x)
		var grande := _di.has(chiave(da+passo,a+passo)) or _di.has(chiave(da-passo,a-passo))
		for figlio in _mappa.get_children():
			if figlio is Danni and figlio._udibile(f.nodo.position):
				figlio._assestamenti.prenota("vetro",f.nodo.position,0.27 if grande else 0.13,grande)
				break
		_incrina(f)
		f.crepa.show()
		f.attesa = 0.095
	elif rottura:
		while f.moto>0.0: _vola(f,0.05)


## Una passata del fucile: parte 0, 1, 2. Dopo l'ultima il telaio e pulito.
func pulisci(da: Vector2i, a: Vector2i, parte: int) -> void:
	var f: Finestra = _di.get(chiave(da, a))
	if f == null or f.stato != Finestre.Stato.SCHEGGE: return
	var i := parte if f.nodo.basis.z.dot(Vector3(a.x - da.x, 0, a.y - da.y)) < 0 else 2 - parte   # la sinistra di chi guarda
	f.denti[i].visible = false; _cadono(f, i)
	if parte >= 2: _metti(f, Finestre.Stato.PULITA)


func centro(da: Vector2i, a: Vector2i) -> Vector3: return (Mappa.at(da) + Mappa.at(a)) / 2 + Vector3(0, (ALTO + SOGLIA) / 2, 0)


func _lancia(f: Finestra, dir: Vector3, forza: float) -> void:
	var n := PEZZI + 3 * RESTO; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _pezzetto(); mm.instance_count = n; mm.visible_instance_count = PEZZI
	f.pezzi = MultiMeshInstance3D.new(); f.pezzi.multimesh = mm; f.pezzi.material_override = _cristallo; f.pezzi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.pezzi.custom_aabb = AABB(Vector3(-3, -0.2, -3), Vector3(6, 3, 6)); f.nodo.add_child(f.pezzi); mm.visible_instance_count = 0
	for a in [f.pos, f.vel, f.asse]: a.resize(n)
	f.pos.resize(n); f.vel.resize(n); f.asse.resize(n); f.giri.resize(n); f.ang.resize(n); f.vivi = PEZZI
	for i in PEZZI:
		var p := Vector3(randf_range(-0.42,0.42),randf_range(SOGLIA+0.05,ALTO),0)
		var r := Vector3(p.x-f.origine.x,p.y-f.origine.y,0)
		var via := dir*randf_range(0.48,2.7)*forza if i%7 else -dir*randf_range(0.3,1.05)
		_uno(f,i,p,via+r*randf_range(1.1,3.2)+Vector3.UP*randf_range(0.05,1.23)*forza)
	f.moto = 1.6; set_process(true)


## Le schegge che il fucile fa cadere dal telaio, sotto e davanti.
func _cadono(f: Finestra, lato: int) -> void:
	if f.pezzi == null: return
	var da := f.vivi; f.vivi = mini(da + RESTO, f.pos.size()); f.pezzi.multimesh.visible_instance_count = f.vivi
	for i in range(da, f.vivi):
		var t := randf(); var p := Vector3(lerpf(-0.4, 0.4, t), SOGLIA + 0.08, 0) if lato == 1 else Vector3(-0.42 if lato == 0 else 0.42, lerpf(SOGLIA, ALTO, t), 0)
		_uno(f, i, p, Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 1.1), randf_range(-0.9, 0.9)))
	f.moto = 1.6; set_process(true)


func _uno(f: Finestra, i: int, p: Vector3, v: Vector3) -> void:
	f.pos[i] = p; f.vel[i] = v; f.asse[i] = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized(); f.giri[i] = randf_range(6, 22); f.ang[i] = randf() * TAU


func _process(dt: float) -> void:
	var ancora := false
	for k in _di: if _di[k].moto > 0.0: _vola(_di[k], minf(dt, 0.05)); ancora = true
	if not ancora: set_process(false)


func _vola(f: Finestra, dt: float) -> void:
	if f.attesa>0.0:
		f.attesa = maxf(0.0,f.attesa-dt)
		if f.attesa==0.0: f.crepa.hide()
	f.moto -= dt; var mm := f.pezzi.multimesh; const TERRA := 0.012
	mm.visible_instance_count = f.vivi
	for i in f.vivi:
		var g := (0.117 if i%8==0 else 0.026)+0.061*fposmod(i*0.618,1.0)
		var p := f.pos[i]
		if p.y > TERRA or f.vel[i].y > 0.0:
			f.vel[i].y -= GIU * dt; p += f.vel[i] * dt; f.ang[i] += f.giri[i] * dt
			if p.y < SOGLIA + 0.03 and p.y > 0.05 and absf(p.z) < 0.09: p.z = 0.09 * signf(f.vel[i].z if f.vel[i].z != 0.0 else 1.0)   # non attraversa il parapetto
			if p.y <= TERRA:
				p.y = TERRA; if f.vel[i].y < -1.6: f.vel[i] = Vector3(f.vel[i].x * 0.45, -f.vel[i].y * 0.22, f.vel[i].z * 0.45)
				else: f.vel[i] = Vector3.ZERO
			f.pos[i] = p
		var a_terra := p.y <= TERRA and f.vel[i] == Vector3.ZERO
		mm.set_instance_transform(i, Transform3D((Basis(Vector3.UP, f.ang[i]) if a_terra else Basis(f.asse[i], f.ang[i])).scaled_local(Vector3(g, g, g*(0.38+0.6*fposmod(i*0.731,1.0)))), p + Vector3(0, 0.00018 * (i%9) if a_terra else 0.0, 0)))

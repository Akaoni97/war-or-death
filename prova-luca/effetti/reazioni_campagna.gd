extends Node3D
## Elementi scenici. Non cambia mai Board, finestre o coperture.
signal disegna
var pezzi: Array[Dictionary] = []
var d: Danni
var m: MappaCampagna
var carta: Node3D
var merce: Node3D
var rifare := false
var schiacciati := {}
var svuotati := {}

func registra(tipo: String,p: Vector3,facce: PackedInt32Array) -> void:
	pezzi.append({tipo=tipo,p=p,facce=facce,rotto=false})

func collega(mappa: Mappa,danni: Danni,vivo: Node3D) -> void:
	m = mappa
	d = danni
	carta = vivo
	if m is MappaStrada:
		merce = preload("res://effetti/merce.gd").new()
		add_child(merce)
		merce.prepara(m,d)
	d.scoppiato.connect(_onda)
	d.colpito.connect(_colpo)
	d.ceduto.connect(_ceduto)
	d.intero.connect(_reset)

func _reset() -> void:
	for n in schiacciati: n.transform = schiacciati[n]
	schiacciati.clear()
	svuotati.clear()
	for q in pezzi: q.rotto = false
	if is_instance_valid(carta): carta.ripristina()
	_prenota()

func _prenota() -> void:
	if rifare: return
	rifare = true
	_aggiorna.call_deferred()

func _aggiorna() -> void:
	rifare = false
	if is_inside_tree(): disegna.emit()

func _colpo(_cosa: String,p: Vector3) -> void:
	if Ambiente.attiva and d._udibile(p): _stacca(p,0.27,1)

func _ceduto(nome: String,p: Vector3,_giu: bool) -> void:
	if Ambiente.attiva and d._udibile(p): _contenuto(nome,p)

func _contenuto(nome: String,p: Vector3) -> void:
	if svuotati.has(p): return
	if nome not in ["p_libreria_m","p_scaffale_m","p_scaffale_corto_m","p_scatoloni_m"]: return
	svuotati[p] = true
	for i in 5:
		var libro := nome=="p_libreria_m"
		var colore: Color = [Color("993c25"),Color("354756"),Color("c89c53")][i%3] if libro else Color("ad8054")
		_vola(p+Vector3(0.11*(i-2),0.52+i*0.06,0),"scatola",Vector3(0.17,0.04 if libro else 0.13,0.23),colore,i)

func _onda(p: Vector3) -> void:
	if not Ambiente.attiva or not d._udibile(p): return
	if is_instance_valid(carta): carta.onda(p,0.0)
	_stacca(p+Vector3.UP*0.58,1.85,5)
	for n in d.ripari:
		var q: Dictionary = d.ripari[n]
		if q.centro.distance_to(p)<1.9 and d._udibile(q.centro) and _libero(p+Vector3.UP*0.36,q.centro+Vector3.UP*0.42):
			_contenuto(q.nome,q.centro)
	if m is MappaStrada:
		for v in m.finestre:
			var centro := (Mappa.at(v[0])+Mappa.at(v[1]))*0.5
			if centro.distance_to(p)<1.45 and d._udibile(centro) and m.vetrate.stato(v[0],v[1])>=Finestre.Stato.SCHEGGE:
				merce._cocci(centro+Vector3.UP*0.46,4)
		for n in [Vector3(6,0,4.8),Vector3(16,0,4.7),Vector3(16.4,0,11.3),Vector3(14.6,0,8)]:
			var o: Vector3 = n+Vector3.UP*(m.G+0.07)
			if o.distance_to(p)<1.6 and d._udibile(o) and not svuotati.has(o) and _libero(p+Vector3.UP*0.3,o):
				svuotati[o] = true
				for i in 3: _vola(o,"scatola",Vector3(0.19,0.018,0.24),Color("bdab89"),i)

func _libero(a: Vector3,b: Vector3) -> bool:
	for muro in d._muri:
		if muro.intersects_segment(a,b)!=null: return false
	return true

func _stacca(p: Vector3,r: float,massimo: int) -> void:
	var vicini := []
	for q in pezzi:
		if q.rotto or p.distance_to(q.p)>r or not d._udibile(q.p): continue
		if massimo>1 and not _libero(p,q.p): continue
		vicini.append(q)
	vicini.sort_custom(func(a,b): return p.distance_squared_to(a.p)<p.distance_squared_to(b.p))
	for i in mini(vicini.size(),massimo):
		var q: Dictionary = vicini[i]
		q.rotto = true
		_prenota()
		match q.tipo:
			"vetro":
				merce._cocci(q.p,4)
				merce._macchia(q.p+Vector3.BACK*0.19,false)
				merce.set_process(true)
			"tegola": _vola(q.p,"sasso",Vector3(0.18,0.04,0.21),Color("a95132"),i)
			"tenda": _vola(q.p,"scatola",Vector3(0.22,0.02,0.33),Color("c4b8a0"),i)

func _vola(p: Vector3,tipo: String,g: Vector3,c: Color,i: int) -> void:
	var via := Vector3(cos(i*2.4),0,sin(i*2.4))
	d.rottami.lancia(tipo,g,c,Transform3D(Basis(Vector3.UP,i*0.8),p),via*(0.62+i*0.14)+Vector3.UP*(0.92+0.26*(i%3)),via*6.4)

## Verso cardinale per un bordo, ZERO per un oggetto anche multicella.
func crollo_cella(cella: Vector2i,verso: Vector2i) -> bool:
	if not is_instance_valid(d) or not Rect2i(Vector2i.ZERO,m.dimensione).has_point(cella): return false
	if verso!=Vector2i.ZERO:
		if abs(verso.x)+abs(verso.y)!=1: return false
		var k := cella*2+Vector2i.ONE+verso
		if not m._indici.has(k) or m.scavi.get(k,{}).get("livello",0)==6: return false
		var p := Vector3(k.x*0.5,m.G+Mappa.WALL_H*0.5,k.y*0.5)
		var g := Vector3(m.spessore,Mappa.WALL_H,1) if verso.x else Vector3(1,Mappa.WALL_H,m.spessore)
		if Ambiente.attiva and d._udibile(p):
			d.varco(AABB(p-g*0.5,g))
			d.franato.emit(p)
		else: m.scava(p,p,6)
		for q in pezzi:
			if not q.rotto and absf(q.p.x-p.x)<0.5 and absf(q.p.z-p.z)<0.5:
				q.rotto = true
				_prenota()
		return true
	for oggetto in m.cose_():
		if cella not in oggetto[1]: continue
		var centro := Vector3.ZERO
		for c in oggetto[1]: centro += Mappa.at(c)/oggetto[1].size()
		for o in d._cose:
			var n: MeshInstance3D = o[0]
			if o[3]!=oggetto[0] or n.position.distance_to(centro)>0.21: continue
			if d.ripari.has(n):
				if d.ripari[n].stadio>=3: return false
				d.rovina(oggetto[1],3,centro+Vector3.BACK)
				return true
			if schiacciati.has(n) or (o[3] not in d.mezzi.MEZZI and o[3]!="p_fusca_m"): return false
			d._stacca_fori(n)
			d._dondola.erase(n)
			schiacciati[n] = n.transform
			n.scale.y *= 0.26
			if Ambiente.attiva and d._udibile(centro):
				for i in 7: _vola(centro+Vector3.UP*0.4,"lamiera",Vector3(0.23,0.05,0.24),Color("655e54"),i)
				d.tremato.emit(centro)
			return true
	return false

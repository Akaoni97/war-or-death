extends Node
## BE-076/077. Rete scenica locale. Si modifica solo il colore delle
## lampade già presenti. Maschere, energia, occlusione e regole restano al gioco.
const RISERVA := Color(1.,.345,.088)
const FREDDO := Color(.16,.33,.47)
const RAGGIO := 4.1
var settori: Array[Dictionary] = []
var abilitata: Callable
var visibile: Callable
var ostacolo: Callable
var tattica := false
var sospesa := false

# Il primo punto è la luce con alimentazione di emergenza.
static func circuiti(nome: String) -> Array:
	match nome:
		"Supermercato":
			var n := MappaSupermercato.NEON
			var a := MappaSupermercato.NAVATA
			var f := MappaSupermercato.FRIGO
			return [[a[1],n[0],n[3]],[a[2],n[1],n[2]],[a[0],f[0],f[1]]]
		"Uffici":
			var n := MappaUffici.NEON
			var a := MappaUffici.ATRIO
			return [[n[1],n[0],MappaUffici.SERVER],[a[0],n[2]],[a[1],n[3]]]
		"Magazzino":
			# Solo luci a soffitto. Nessun intervento sui proiettori esterni.
			return [Quadri.MAGAZZINO[0].lampade,Quadri.MAGAZZINO[1].lampade]
	return []

func prepara(m: Node3D, acceso: Callable, vista: Callable, tra: Callable) -> void:
	ripristina()
	settori.clear()
	abilitata = acceso
	visibile = vista
	ostacolo = tra
	var nome: String = m.get("nome")
	tattica = nome == "Magazzino"
	var usate := {}
	for punti in circuiti(nome):
		var luci: Array[Dictionary] = []
		for p in punti:
			for n in m.get_children():
				if not n is OmniLight3D or usate.has(n): continue
				if n.position.distance_squared_to(p) > .0025: continue
				usate[n] = true
				luci.append({n=n,base=n.light_color,ritardo=0.,inizio=n.light_color})
				break
		if not luci.is_empty(): settori.append({luci=luci,eta=-1.,guasto=false,colpi=0})

func scoppio(p: Vector3) -> void:
	_evento(p,false)

func quadro(p: Vector3) -> void:
	# La traiettoria è già stata verificata da Danni._impianti.
	_evento(p,true)

func cedimento(nome: String, p: Vector3, giu: bool) -> void:
	if giu and nome in ["p_server_m","p_frigo_m","p_ups_m","p_generatore_m"]:
		_evento(p,true)

func _evento(p: Vector3, diretto: bool) -> void:
	if settori.is_empty() or not abilitata.is_valid() or not abilitata.call(): return
	if not visibile.is_valid() or not visibile.call(p): return
	var migliore := INF
	var scelto: Dictionary = {}
	var origine := p+Vector3.UP*.38
	for settore in settori:
		for l in settore.luci:
			var n: OmniLight3D = l.n
			if not is_instance_valid(n) or not n.visible or n.light_cull_mask==0: continue
			var d := Vector2(n.position.x-p.x,n.position.z-p.z).length()
			if d > (5.5 if diretto else RAGGIO) or d>=migliore: continue
			if not diretto and ostacolo.is_valid():
				var urto: Dictionary = ostacolo.call(origine,n.position)
				if not urto.is_empty() and urto.pos.distance_to(n.position)>.12: continue
			migliore=d
			scelto=settore
	if scelto.is_empty() or scelto.guasto: return
	if scelto.eta>=0. and scelto.eta<.55 and not diretto and migliore>1.85: return
	scelto.colpi+=1
	scelto.guasto=not tattica and (diretto or migliore<=1.85 or scelto.colpi>=2)
	scelto.eta=0.
	var ordine: Array = scelto.luci.filter(func(l): return is_instance_valid(l.n))
	ordine.sort_custom(func(a,b): return a.n.position.distance_squared_to(p)<b.n.position.distance_squared_to(p))
	for i in ordine.size():
		var l: Dictionary = ordine[i]
		l.ritardo=i*.145
		l.inizio=l.n.light_color
	set_process(true)

# Un calo e un solo tentativo di riaccensione. Nessuna sequenza stroboscopica.
static func tinta(base: Color, inizio: Color, t: float, guasto: bool, batteria: bool, quadro_tattico: bool) -> Color:
	if t<=0.: return inizio
	var minimo := .42 if quadro_tattico else .055
	var spento := base*minimo
	var colore := inizio.lerp(spento,smoothstep(.0,.21,t))
	var ritorno := smoothstep(.23,.36,t)*(1.-smoothstep(.36,.58,t))
	colore=colore.lerp(base,.22*ritorno)
	if not guasto:
		colore=colore.lerp(base,smoothstep(1.05,2.4,t))
	else:
		var riserva := RISERVA*(.82+.045*sin(t*2.65)) if batteria else FREDDO*.34
		colore=colore.lerp(riserva,smoothstep(.62,1.44,t))
	colore.a=base.a
	return colore

func _process(dt: float) -> void:
	if not abilitata.is_valid() or not abilitata.call():
		if not sospesa: _normale()
		sospesa=true
		return
	sospesa=false
	var vivo := false
	for s in settori:
		if s.eta<0.: continue
		s.eta+=dt
		for i in s.luci.size():
			var l: Dictionary = s.luci[i]
			if not is_instance_valid(l.n): continue
			var t: float = s.eta-l.ritardo
			if t>=2.4 and not s.guasto: l.n.light_color=l.base
			else: l.n.light_color=tinta(l.base,l.inizio,t,s.guasto,i==0,tattica)
		if not s.guasto and s.eta>=2.4+.145*(s.luci.size()-1): s.eta=-1.
		else: vivo=true
	if not vivo: set_process(false)

func _normale() -> void:
	for s in settori:
		if s.eta<0.: continue
		for l in s.luci:
			if is_instance_valid(l.n): l.n.light_color=l.base

func ripristina() -> void:
	_normale()
	for s in settori:
		s.eta=-1.
		s.guasto=false
		s.colpi=0
	sospesa=false
	set_process(false)

func _exit_tree() -> void:
	ripristina()

class_name Danni
extends Node3D
## I danni che restano: ogni colpo segue la sua traiettoria e lascia il segno dove arriva. Fori nei muri, casse scavate, assi e calcinacci.
## Solo immagini. Quando un riparo si rompe o crolla lo decidono le regole (evento "cover" di BattagliaTattica): qui arriva con `rovina`. Tutto si azzera a ogni partita nuova.
## Lo chiama Effetti (sparo, impatto, esplosione); chi gioca non deve sapere che esiste.

signal colpito(cosa: String, dove: Vector3)   # un proiettile e arrivato: muro, legno, metallo, sacco, terra
signal ceduto(nome: String, dove: Vector3, giu: bool)   # un riparo si e rotto; giu = crollato
signal caduto(nome: String, dove: Vector3)     # una cosa alta ha toccato terra
signal intero()                               # partita nuova
signal franato(dove: Vector3)                 # pezzi di muro venuti giu
signal tremato(dove: Vector3)                 # oggetti di metallo scossi da uno scoppio
signal saltato(dove: Vector3)                 # un gruppo di fusti
signal traccia(da: Vector3, a: Vector3)       # la strada di un proiettile: serve ai vetri
signal scoppiato(dove: Vector3)               # una granata o un barile

const TEX := preload("res://effetti/texture/danni.png")
const RIQUADRI := {muro = Vector2(0, 0), legno = Vector2(1, 0), metallo = Vector2(2, 0), sacco = Vector2(3, 0), muro_rotto = Vector2(0, 1), muro_rotto2 = Vector2(1, 1), terra = Vector2(2, 1), legno_rotto = Vector2(3, 1)}
const FATTO_DI := {p_cassa_m = "legno", p_scrivania_m = "legno", p_frutta_m = "legno", p_pallet_m = "sacco", p_sacchi_m = "sacco", p_jersey_m = "muro",
	p_cubicolo_m = "legno", p_ribaltata_m = "legno", p_bancone_m = "legno", p_banconeA_m = "legno", p_tavolo_m = "legno", p_libreria_m = "legno", p_scatoloni_m = "legno", p_divano_m = "sacco", p_vaso_m = "muro", p_pilastro_m = "muro", p_scale_m = "muro", p_macerie_m = "muro",
	p_bancarella_m = "legno", p_mattoni_m = "muro", p_gomme_m = "sacco",
	p_munizioni_m = "legno", p_carretto_m = "legno", p_tronco_m = "legno", p_tavola_m = "legno", p_officina_m = "legno", p_cassapanca_m = "legno", p_letto_legno_m = "legno", p_albero_spoglio_m = "legno", p_fieno_m = "sacco", p_spaventapasseri_m = "sacco", p_albero_m = "legno", p_masso_m = "muro",
	p_letto_m = "sacco", p_letto_giu_m = "sacco", p_tenda_m = "sacco", p_banco_farmacia_m = "legno", p_accettazione_m = "legno"}   # il resto e metallo
const FORI := 320             # segni sulle superfici: oltre, il piu vecchio lascia il posto
const SCAVI := 6              # buchi veri per cassa
const GRAFFIO := 0.14         # i colpi di striscio non aprono buchi piu grandi di cosi: quelli veri vogliono dire "rotta"
const LONTANO := 8.0          # quanto prosegue un colpo a vuoto
const SCOPPIO := 2.6
const CADUTA := 0.42          # quanto ci mette una cosa alta ad andare giu

var reazioni := preload("res://effetti/reazioni.gd").new()
var ricadute:=preload("res://effetti/ricadute.gd").new()
var distacco := preload("res://effetti/distacco.gd").new()
var muratura := preload("res://effetti/muratura.gd").new()
var _pareti := {}
var _assestamenti := preload("res://audio/assestamenti.gd").new()
var veicoli := preload("res://effetti/veicoli_be69.gd").new()
var mezzi := preload("res://effetti/cedimenti.gd").new()
var fratture := preload("res://effetti/fratture.gd").new()
var mappa: Mappa
var fori := 0
var rottami := Rottami.new()
var arredi := preload("res://effetti/arredi_be074.gd").new()
var crollo:=preload("res://effetti/crollo.gd").new()
var pezzi: int:
	get: return rottami.lanciati
var casse := {}               # nodo -> {scavi: Array[Vector4], base: Transform3D, posa: Transform3D (dove sta adesso), sfondata: bool}
var ripari := {}              # nodo -> {nome, intera: Mesh, stadio, resti: MeshInstance3D, centro, base: Transform3D}
var _muri: Array[AABB] = []
var _cose: Array = []         # [nodo, TriangleMesh, scatola nel mondo, nome]
var _fori: MultiMesh
var _dondola := {}            # oggetto colpito -> oscillazione in corso
var _su := []                 # foro -> oggetto su cui sta
var _cadono := {}             # nodo -> animazione della caduta
var rete_be76 := preload("res://effetti/rete_be076.gd").new()
var residui := preload("res://effetti/residui.gd").new()
var _scoppiati := {}          # barili gia saltati
var _caso := RandomNumberGenerator.new()


func _udibile(pos: Vector3) -> bool:
	if not is_instance_valid(mappa) or not is_visible_in_tree(): return false
	var cella := Vector2i(floori(pos.x),floori(pos.z))
	if not Rect2i(Vector2i.ZERO,mappa.dimensione).has_point(cella): return false
	var i := cella.y*mappa.dimensione.x+cella.x
	return i<mappa._fog_goal.size() and mappa._fog_goal[i]>0.5

func prepara(m: Mappa) -> void:
	mappa = m; _caso.randomize()
	if m.nome == "Magazzino" or m is MappaCampagna: add_to_group(&"be051_pareti")
	add_child(arredi)
	add_child(crollo)
	crollo.prepara(rottami,func() -> bool: return Ambiente.attiva)
	add_child(_assestamenti)
	_assestamenti.collega(self,_udibile)
	add_child(veicoli)
	veicoli.prepara(self)
	add_child(ricadute)
	ricadute.prepara(m,rottami,_assestamenti,func() -> bool: return Ambiente.attiva,_udibile,ostacolo)
	add_child(distacco)
	distacco.prepara(m.fog_tex, Vector2(m.dimensione))
	add_child(reazioni)
	reazioni.prepara(m.fog_tex,Vector2(m.dimensione),func() -> bool: return Ambiente.attiva)
	fratture.prepara(self, m.fog_tex, Vector2(m.dimensione))
	muratura.prepara(m, self, m.wall_mat, fratture.materiale)
	add_child(residui)
	residui.prepara(m.fog_tex,Vector2(m.dimensione),func() -> bool: return Ambiente.attiva)
	saltato.connect(residui.fusto)
	intero.connect(residui.pulisci)
	traccia.connect(_impianti)
	add_child(rete_be76)
	rete_be76.prepara(m,func() -> bool: return Ambiente.attiva,_udibile,ostacolo)
	scoppiato.connect(rete_be76.scoppio)
	ceduto.connect(rete_be76.cedimento)
	intero.connect(rete_be76.ripristina)
	_muri = muri_di(m); _cose = cose_di(m)
	var rotta: ShaderMaterial
	for x in _cose:
		var n: MeshInstance3D = x[0]; var nome: String = x[3]
		if nome == "p_cassa_m":
			if rotta == null: rotta = n.material_override.duplicate(); rotta.shader = _legno_che_si_rompe(rotta.shader)
			n.material_override = rotta; casse[n] = {scavi = [], base = n.transform, posa = n.transform, sfondata = false}
		if Ripari.PEZZO.has(nome):
			var resti := MeshInstance3D.new(); resti.mesh = Ripari.mesh(nome, n.mesh, 3); resti.material_override = m.mats[0]; resti.transform = n.transform; resti.visible = false; add_child(resti)
			if Mappa.FINITURE.has(nome) or MappaCampagna.FINITURE_SUE.has(nome): resti.set_instance_shader_parameter("officina",float(Mappa.FINITURE.get(nome,MappaCampagna.FINITURE_SUE.get(nome))))
			for k in [1, 2]: Ripari.mesh(nome, n.mesh, k)   # pronti prima: a meta partita sarebbe uno scatto
			crollo.pronto(nome, n.mesh)
			ripari[n] = {nome = nome, intera = n.mesh, stadio = 0, resti = resti, centro = n.position, base = n.transform}
	_su.resize(FORI); var q := Effetti._q(); _fori = _tanti(q, FORI, preload("res://effetti/danni.gdshader")); add_child(rottami); rottami.prepara(m, _muri, _cose); pulisci()


static func muri_di(m: Mappa) -> Array[AABB]:
	var out: Array[AABB] = []
	for w in m.walls + m.fessure:
		var vert: bool = w[0].y == w[1].y; var g := Vector3(m.spessore, Mappa.WALL_H, 1.0) if vert else Vector3(1.0, Mappa.WALL_H, m.spessore)
		var c := (Mappa.at(w[0]) + Mappa.at(w[1])) / 2; c.y = m.piede(w); var b := AABB(c + Vector3(0, Mappa.WALL_H / 2, 0) - g / 2, g)
		if w.size() < 3: out.append(b); continue
		out.append(AABB(b.position, Vector3(g.x, w[2].x, g.z))); out.append(AABB(b.position + Vector3(0, w[2].y, 0), Vector3(g.x, Mappa.WALL_H - w[2].y, g.z)))   # la feritoia: pieno sotto e sopra
	# le mappe a piani: ogni tetto e un blocco pieno, con il suo cordolo; le passerelle solo il tavolato. Le caselle di fila alla stessa altezza sono un blocco solo
	for y in m.dimensione.y if not m.board.quote.is_empty() else 0:
		var x := 0
		while x < m.dimensione.x:
			var c := Vector2i(x, y); var q := m.livello(c); var ponte := m.board.ponti.has(c); var lungo := 1
			while x + lungo < m.dimensione.x and m.livello(Vector2i(x + lungo, y)) == q and m.board.ponti.has(Vector2i(x + lungo, y)) == ponte: lungo += 1
			var h := q * Quota.MEZZO; x += lungo; if q > 0: out.append(AABB(Vector3(c.x, h - 0.1 if ponte else 0.0, c.y), Vector3(lungo, 0.1 if ponte else h, 1)))
	for c: Vector2i in m.board.quote:
		if m.board.quota(c) % 2 == 0: for d in Board.DIRS: if m.board._salti.has(m.board._edge(c, c + d)) and m.board.quota(c + d) < m.board.quota(c): var alto := m.cordolo(c, d); if alto > 0.0: out.append(cordolo(c, d, alto))
	return out


static func cordolo(c: Vector2i, d: Vector2i, alto: float) -> AABB:
	var g := Vector3(0.1 if d.x != 0 else 1.0, alto, 0.1 if d.y != 0 else 1.0); return AABB(Mappa.at(c) + Vector3(d.x, 0, d.y) * 0.45 - Vector3(g.x, 0, g.z) / 2, g)


## [nodo, TriangleMesh fatta al primo colpo, scatola nel mondo, nome]
static func cose_di(m: Mappa) -> Array:
	var out := []
	for n in m.get_children():
		if n is MeshInstance3D and n.mesh != null and n.mesh.resource_path.begins_with("res://mappe/modelli/"): out.append([n, null, (n.transform * n.mesh.get_aabb()).grow(0.02), n.mesh.resource_path.get_file().get_basename()])
	return out


func _tanti(mesh: Mesh, quanti: int, sh: Shader) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = quanti
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("fog_map", mappa.fog_tex); m.set_shader_parameter("map_size", Vector2(mappa.dimensione))
	m.set_shader_parameter("disegno", TEX); m.render_priority = -1
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(mappa.dimensione.x + 2, 4, mappa.dimensione.y + 2)); add_child(n); return mm


func _exit_tree() -> void: muratura.ferma()


## Partita nuova: tutto torna intero.
func pulisci() -> void:
	if mappa is MappaCampagna: mappa.ripristina_muri()
	ricadute.pulisci()
	arredi.pulisci()
	crollo.pulisci()
	distacco.pulisci()
	reazioni.pulisci()
	muratura.pulisci()
	_pareti.clear()
	fratture.pulisci()
	for n in _dondola: n.transform = _dondola[n].fermo
	_muri = muri_di(mappa); fori = 0; _dondola.clear(); _scoppiati.clear(); set_process(false); _fori.visible_instance_count = 0; rottami.pulisci()
	_su.fill(null)
	for n in mezzi.stato:
		if is_instance_valid(n): _forma(n, mezzi.stato[n].base)
	mezzi.stato.clear()
	for n in _cadono: _cadono[n].kill()
	_cadono.clear()
	for n in ripari: if ripari[n].has("casa"): var c: Dictionary = ripari[n]; c.base = c.casa[0]; c.centro = c.casa[1]; c.resti.transform = c.casa[0]; c.erase("casa")
	for n in ripari: ripari[n].stadio = 0; ripari[n].resti.visible = false; n.visible = true; n.transform = ripari[n].base; _forma(n, ripari[n].intera)
	intero.emit()
	for n in casse: casse[n].erase("giro"); casse[n].scavi = []; casse[n].sfondata = false; casse[n].posa = casse[n].base; n.transform = casse[n].base; _aggiorna_cassa(n)


# --- dove arriva un colpo

## Un varco nel muro (VarchiVista): i colpi passano, i fori che c'erano spariscono, i rottami ci cadono dentro.
func apri_muro(v: AABB) -> void:
	var prima := _muri; _muri = senza(_muri, v); rottami.apri(v)
	for m in prima: if m not in _muri: varco(m)
	var bordo := v.grow(0.28)   # il muro accanto finisce strappato: i buchi li resterebbero in aria
	for i in mini(fori, FORI): if bordo.has_point(_fori.get_instance_transform(i).origin): _su[i] = null; _fori.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


## I muri senza quelli che stanno nel varco.
static func senza(muri: Array[AABB], v: AABB) -> Array[AABB]: return muri.filter(func(b: AABB) -> bool: return b.size.y > Mappa.WALL_H + 0.01 or not v.grow(0.05).has_point(Vector3(b.get_center().x, v.get_center().y, b.get_center().z)))


## Il primo ostacolo tra da e a: {pos, normale, cosa, nodo}. Vuoto se non c'e niente.
func ostacolo(da: Vector3, a: Vector3) -> Dictionary: return tra(da, a, _muri, _cose)


static func tra(da: Vector3, a: Vector3, muri: Array[AABB], cose: Array) -> Dictionary:
	var meglio := INF; var r := {}
	for b in muri:
		var p: Variant = b.intersects_segment(da, a)
		if p == null or b.has_point(da): continue
		var d := da.distance_squared_to(p)
		if d < meglio: meglio = d; r = {pos = p, normale = _faccia(b, p), cosa = "muro", nodo = null, giu = b.position.y, su = b.end.y, limiti = b}
	for c in cose:
		if not c[0].visible or c[2].intersects_segment(da, a) == null: continue
		if c[1] == null: c[1] = c[0].mesh.generate_triangle_mesh()
		var t: Transform3D = c[0].transform; var inv := t.affine_inverse(); var h: Dictionary = c[1].intersect_segment(inv * da, inv * a)
		if h.is_empty(): continue
		var p: Vector3 = t * h.position; var d := da.distance_squared_to(p)
		if d < meglio:
			var n: Vector3 = (t.basis * h.normal).normalized()
			if n.dot(a - da) > 0.0: n = -n
			meglio = d; r = {pos = p, normale = n, cosa = FATTO_DI.get(c[3], "metallo"), nodo = c[0], nome = c[3], triangoli = c[1]}
	return r


static func _faccia(b: AABB, p: Vector3) -> Vector3:
	var v := (p - b.get_center()) / (b.size / 2); var a := v.abs()
	return Vector3(signf(v.x), 0, 0) if a.x >= a.y and a.x >= a.z else (Vector3(0, signf(v.y), 0) if a.y >= a.z else Vector3(0, 0, signf(v.z)))


## Un proiettile. bocca e dove passano per la linea che si vede a schermo. Restituisce il punto vero: {pos, normale, cosa} e "da" se ha proseguito oltre.
func colpo(bocca: Vector3, dove: Vector3, dir: Vector3, preso: bool, grosso: float) -> Dictionary:
	traccia.emit(bocca, dove)
	if preso:   # ha colpito il soldato: la copertura davanti a lui si prende qualche scheggia
		if _caso.randf() > 0.6: return {}
		var giu := Vector3(0, _caso.randf_range(0.35, 0.6), 0); var c := ostacolo(bocca - giu, dove - giu)
		if c.is_empty() or c.pos.distance_to(dove - giu) > 1.4: return {}
		_segna(c, grosso); colpito.emit(c.cosa, c.pos); return c
	var r := ostacolo(bocca, dove + dir * 0.1 + Vector3(0, _caso.randf_range(0.2, 0.85), 0))   # ad altezza d'uomo: rasoterra non si vedrebbe
	if r.is_empty() and _caso.randf() < 0.75:   # gli altri passano accanto al bersaglio e vanno a finire dietro
		var lato := dir.cross(Vector3.UP) * _caso.randf_range(-0.06, 0.06); var da := dove - dir * 0.9 + Vector3(0, 0.75, 0); r = ostacolo(da, da + (dir + lato + Vector3(0, _caso.randf_range(-0.07, 0.0), 0)) * LONTANO)
		if not r.is_empty(): r.da = da; traccia.emit(dove, r.pos)
	if r.is_empty(): r = {pos = Vector3(dove.x, mappa.suolo(dove), dove.z), normale = Vector3.UP, cosa = "terra", nodo = null}
	_segna(r, grosso); colpito.emit(r.cosa, r.pos); return r


## Granata, claymore, barile: schegge tutto intorno, dove arrivano.
func scoppio(pos: Vector3) -> void:
	var da := pos + Vector3(0, 0.45, 0); var prese := {}; var scossi := {}; rottami.spinta(pos, SCOPPIO, 5.5)   # prima quelli gia a terra, poi i nuovi
	residui.inizia()
	scoppiato.emit(pos)
	for c in mappa.barili_vista:
		var b: Node3D = mappa.barili_vista[c]
		if not b.visible and not _scoppiati.has(b): _scoppiati[b] = true; _fusti(b.position); saltato.emit(b.position)
	var frana := false; var trema := false
	var investiti := {}
	var fronti := {}
	for i in 26:
		var g := TAU * (i + _caso.randf() * 0.7) / 26.0; var r := ostacolo(da, da + Vector3(cos(g), _caso.randf_range(-0.12, 0.14), sin(g)) * SCOPPIO)
		if r.is_empty(): continue
		var vicino := 1.0 - da.distance_to(r.pos) / SCOPPIO; r.nero = clampf(vicino * 1.3, 0.0, 0.8)
		if r.nodo != null: residui.investi(r,vicino)
		if r.nodo != null and not scossi.has(r.nodo): scossi[r.nodo] = true; trema = trema or r.cosa == "metallo"; _scuoti(r.nodo, r.pos - da, 0.25 + 0.55 * vicino if casse.has(r.nodo) else 0.10 + 0.25 * vicino)
		if r.get("nome", "") in mezzi.MEZZI or (mappa is MappaCampagna and r.get("nome","")=="p_fusca_m"): investiti[r.nodo] = r
		_superficie(r, 1.2, true)
		# Una sola emissione per oggetto o tratto di parete, dal punto più vicino.
		var chiave: Variant = r.nodo if r.nodo != null else r.limiti
		if not fronti.has(chiave) or fronti[chiave].peso < vicino:
			fronti[chiave] = {urto=r, peso=vicino}
		if r.cosa == "muro" and i % 3 == 0: frana = true; _foro(r, "muro_rotto" if i % 2 == 0 else "muro_rotto2", _caso.randf_range(0.40, 0.62) * (0.7 + 0.5 * vicino)); _schizza(r, "maceria", 2, 1.3); _schizza(r, "muro", 4, 1.5)
		elif r.nodo != null and casse.has(r.nodo) and not prese.has(r.nodo): prese[r.nodo] = true; _rompi(r, 0.13 + 0.12 * vicino); _schizza(r, "legno", 4, 1.7)
		else: _segna(r, 1.2, true)
	distacco.frantuma(fronti.values(), rottami)
	ricadute.scoppio(pos,fronti.values())
	for colpito_mezzo in investiti.values(): _ammacca(colpito_mezzo, true)
	for contatto in fronti.values():
		veicoli.impatto(contatto.urto,true)
	if frana: franato.emit(pos)
	if trema: tremato.emit(pos)
	residui.accendi()


# --- cosa resta

# I tubi e le cassette sono dettagli, non ostacoli. Prendi il primo toccato
# dal segmento visivo, solo se non è dietro a un riparo più vicino.
func _impianti(da: Vector3, a: Vector3) -> void:
	if not Ambiente.attiva or mappa.impianti.is_empty() or da.is_equal_approx(a): return
	var minore := INF
	var scelto := {}
	var p := Vector3.ZERO
	for q in mappa.impianti:
		if (a-da).dot(q.verso) >= 0.0: continue
		var punto: Variant = q.box.intersects_segment(da,a)
		if punto == null: continue
		var distanza := da.distance_squared_to(punto)
		if distanza < minore:
			minore = distanza
			p = punto
			scelto = q
	if scelto.is_empty(): return
	var ost := ostacolo(da,p)
	if not ost.is_empty() and ost.pos.distance_to(p)>0.025: return
	if scelto.tipo == "corrente": rete_be76.quadro(p)
	reazioni.impatto({nodo=null, limiti=scelto.box, pos=p, normale=scelto.verso},false,mappa.suolo(p),scelto.tipo)


## Chi apre un varco vero in un muro chiama questa con il suo ingombro (vedi muri_di): via
## il pezzo scheggiato, le crepe e i fori, che se no resterebbero in aria.
func varco(limiti: AABB) -> void:
	if mappa is MappaCampagna: mappa.scava(limiti.get_center(),limiti.get_center(),6)
	ricadute.varco(limiti)
	muratura.togli(limiti.get_center())
	_ripulisci(limiti)


func _ripulisci(limiti: AABB) -> void:
	fratture.stacca_parete(limiti)
	for i in _pareti.keys():
		if _pareti[i] == limiti:
			_fori.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			_pareti.erase(i)


func _superficie(r: Dictionary, forza: float, esplosione: bool) -> void:
	var tipo := reazioni.famiglia_parete(r,mappa.rivestimenti,mappa.impianti)
	if tipo != "" or r.has("nome"):
		reazioni.impatto(r,esplosione,mappa.suolo(r.pos),tipo)
	if tipo in ["legno","lamiera"]:
		var superficie := r.duplicate()
		superficie.cosa = "legno" if tipo=="legno" else "metallo"
		fratture.incidi(superficie,forza,esplosione)
		r.rivestimento = superficie.cosa
		return
	if mappa is MappaCampagna and r.cosa=="muro" and r.has("limiti") and Ambiente.attiva and _udibile(r.pos):
		if mappa.scava(r.limiti.get_center(),r.pos,3 if esplosione else 1):
			_ripulisci(r.limiti)
			if not esplosione: _assestamenti.prenota("muro",r.pos,0.18,false)
		if mappa.scavi.has(Vector2i(roundi(r.limiti.get_center().x*2),roundi(r.limiti.get_center().z*2))):
			r.scavato = true
			return
	if not muratura.colpo(r, esplosione):
		fratture.incidi(r, forza, esplosione)
		return
	r.scavato = true
	if r.get("prima_rottura", false):
		_ripulisci(r.limiti)
		if not esplosione: _assestamenti.prenota("muro",r.pos,0.18,false)


func _segna(r: Dictionary, grosso: float, esplosione := false) -> void:
	if not esplosione: _superficie(r, grosso, false)
	if r.get("nome", "") == "p_barile_m": return   # il barile sparisce quando esplode: un foro resterebbe in aria
	if r.nodo != null and casse.has(r.nodo): _rompi(r, 0.055 + 0.022 * grosso); _scuoti(r.nodo, -r.normale, 0.16 * grosso); _schizza(r, "legno", 1 + int(_caso.randf() < 0.5), 1.0); return
	var m: float = {muro = 0.20, legno = 0.11, metallo = 0.075, sacco = 0.13, terra = 0.17}[r.cosa]
	_foro(r, r.cosa, m * _caso.randf_range(0.8, 1.25) * (0.75 + 0.25 * grosso))
	if r.cosa in ["muro", "terra"]: _schizza(r, "muro", 1 + int(_caso.randf() < 0.4), 0.9)

	if not esplosione:
		_ammacca(r,false)
		veicoli.impatto(r,false)


func _ammacca(r: Dictionary, scoppio: bool) -> void:
	# Il modello della compatta ha il lato lungo su X come l'ambulanza.
	if mappa is MappaCampagna and r.get("nome","")=="p_fusca_m":
		r = r.duplicate()
		r.nome = "p_ambulanza_m"
	if not mezzi.impatto(r, scoppio): return
	var n: MeshInstance3D = r.nodo
	_stacca_fori(n)
	_forma(n, mezzi.forma(n))


func _foro(r: Dictionary, disegno: String, misura: float) -> void:
	if r.has("rivestimento"):
		disegno = r.rivestimento
		misura = minf(misura,0.14)
	var n: Vector3 = r.normale; var su := Vector3.UP if absf(n.y) < 0.8 else Vector3.RIGHT; var x := su.cross(n).normalized(); var y := n.cross(x); var p: Vector3 = r.pos
	if r.nodo == null and r.has("su") and absf(n.y) < 0.5: misura = minf(misura, (r.su - r.giu) * 1.15)   # sui cordoli bassi il segno resterebbe in aria
	if r.cosa == "muro" and r.nodo == null and absf(n.y) < 0.5:   # il segno non deve uscire dal muro
		p.y = clampf(p.y, r.giu + misura * 0.42, maxf(r.giu + misura * 0.42, r.su - misura * 0.42))
	var g := _caso.randf() * TAU if r.cosa != "legno" else (PI if _caso.randf() < 0.5 else 0.0)
	var b := Basis(x, y, n) * Basis(Vector3.BACK, g) * Basis.from_scale(Vector3(misura, misura, 1)); var i := fori % FORI
	_pareti.erase(i)
	if r.has("limiti"): _pareti[i] = r.limiti
	if r.get("scavato",false): b = Basis.from_scale(Vector3.ZERO)
	_fori.set_instance_transform(i, Transform3D(b, p + n * (0.009 + 0.0004 * (fori % 8)))); var c: Vector2 = RIQUADRI[disegno]; _fori.set_instance_custom_data(i, Color(c.x, c.y, r.get("nero", 0.0)))
	_su[i] = r.nodo; fori += 1; _fori.visible_instance_count = mini(fori, FORI)


## Scava la cassa nel punto colpito. I colpi vicini allargano lo stesso buco.
func _rompi(r: Dictionary, raggio: float) -> void:
	var n: MeshInstance3D = r.nodo
	if ripari.has(n) and ripari[n].stadio > 0: return   # e gia vuota davvero: niente buchi dipinti
	var c: Dictionary = casse[n]; var q: Vector3 = n.transform.affine_inverse() * r.pos; var scavi: Array = c.scavi; var vicino := -1; var dist := INF
	for i in scavi.size():
		var d: float = Vector3(scavi[i].x, scavi[i].y, scavi[i].z).distance_to(q)
		if d < dist: dist = d; vicino = i
	if vicino >= 0 and (dist < scavi[vicino].w + raggio * 0.5 or scavi.size() >= SCAVI - 1): scavi[vicino].w = minf(maxf(GRAFFIO, scavi[vicino].w), sqrt(scavi[vicino].w ** 2 + raggio ** 2))
	else: scavi.append(Vector4(q.x, q.y, q.z, raggio))
	_aggiorna_cassa(n)


# --- i ripari che cedono

## Lo dicono le regole. stadio 1 e 2: rotto ma regge ancora, 3: crollato. da: da dove e arrivato il colpo.
func rovina(celle: Array, stadio: int, da: Vector3) -> void:
	var qui := Vector3.ZERO; for c in celle: qui += Mappa.at(c) / celle.size()
	for n: MeshInstance3D in ripari:
		var c: Dictionary = ripari[n]
		if c.centro.distance_to(qui) > 0.2 or c.stadio >= stadio: continue
		var via := Vector3(qui.x - da.x, 0, qui.z - da.z).normalized() if da.distance_to(qui) > 0.1 else Vector3.RIGHT
		arredi.ferma(n)
		_butta(n, c, stadio, via)
		_stacca_fori(n)
		if _cadono.has(n): _cadono[n].kill(); _cadono.erase(n); c.resti.visible = true
		var precedente:int=c.stadio
		c.stadio = stadio; _dondola.erase(n)
		if stadio >= 3:
			n.visible = false
			c.resti.visible = true
			rottami.cambia(n,null)
			if _udibile(qui): crollo.avvia(c,precedente,via)
		elif casse.has(n): _sfonda(n, stadio, via)
		else: n.transform = c.base; _forma(n, Ripari.mesh(c.nome, c.intera, stadio)); _scuoti(n, via, 0.9)
		if stadio < 3 and Ambiente.attiva and _udibile(qui) and not c.has("casa"):
			arredi.piega(n,c,precedente)
		ceduto.emit(c.nome, qui, stadio >= 3); return


## Cade tutta intera. nuove: le caselle dove finisce; a_piedi: si sfascia a terra e ci si cammina sopra. Dopo e un riparo come gli altri, sdraiato.
func cade(celle: Array, nuove: Array, verso: Vector2i, a_piedi: bool, da: Vector3) -> void:
	var qui := Vector3.ZERO; for c in celle: qui += Mappa.at(c) / celle.size()
	for n: MeshInstance3D in ripari:
		var c: Dictionary = ripari[n]
		if c.centro.distance_to(qui) > 0.2 or c.stadio >= 3 or c.has("casa"): continue
		_stacca_fori(n); _dondola.erase(n); if casse.has(n): return
		arredi.ferma(n)
		var asse := Vector3(verso.y, 0, -verso.x); var via := Vector3(verso.x, 0, verso.y); var da_qui: Transform3D = c.base
		var mesh := Ripari.mesh(c.nome, c.intera, 1); var giu := _sdraiata(c.base, mesh.get_aabb(), nuove, asse)
		c.casa = [c.base, c.centro]; c.base = giu; c.centro = Vector3.ZERO; for q in nuove: c.centro += Mappa.at(q) / nuove.size()
		c.stadio = 3 if a_piedi else 0; n.transform = giu; _forma(n, mesh); if a_piedi: rottami.cambia(n, null)
		c.resti.transform = Transform3D(da_qui.basis, c.centro); c.resti.visible = false; n.transform = da_qui
		ceduto.emit(c.nome, qui, true)
		var perno := qui + via * (0.5 * absf((da_qui.basis * c.intera.get_aabb().size).dot(via))); var tw := create_tween(); _cadono[n] = tw
		tw.tween_method(func(t: float) -> void:
			var b := Basis(asse, t * PI / 2); var ruota := Transform3D(b, perno - b * perno) * da_qui; var fine := Transform3D(Basis(asse, PI / 2), Vector3.ZERO) * da_qui
			n.transform = Transform3D(ruota.basis * (fine.basis.inverse() * giu.basis if t > 0.98 else Basis.IDENTITY), ruota.origin.lerp(giu.origin, t * t)), 0.0, 1.0, CADUTA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			_cadono.erase(n); n.transform = giu; c.resti.visible = true; caduto.emit(c.nome, c.centro)
			if Ambiente.attiva and _udibile(c.centro): rottami.ricaduta(c.centro)
			_butta(n, c.merged({stadio = 1}, true), 2, via)
			if a_piedi: n.visible = false
			else: _scuoti(n, via, 0.5))
		return


## Com'e quando e a terra: girata su un fianco, al centro del mucchio, stretta se lo spazio e meno di quanto e lunga.
func _sdraiata(base: Transform3D, forma: AABB, nuove: Array, asse: Vector3) -> Transform3D:
	var posto := AABB(Mappa.at(nuove[0]), Vector3.ZERO); for q in nuove: posto = posto.expand(Mappa.at(q))
	posto = posto.grow(0.5); var b := Basis(asse, PI / 2) * base.basis; var g := Transform3D(b, Vector3.ZERO) * forma
	var stretta := Vector3(minf(1.0, posto.size.x / g.size.x), 1.0, minf(1.0, posto.size.z / g.size.z)); b = Basis.from_scale(stretta) * b; g = Transform3D(b, Vector3.ZERO) * forma
	var o := posto.get_center() - g.get_center(); o.y = Mappa.at(nuove[0]).y - g.position.y + 0.02; return Transform3D(b, o)


func _stacca_fori(n: MeshInstance3D) -> void:   # la superficie si e mossa: i fori resterebbero in aria
	reazioni.stacca(n)
	fratture.stacca(n)
	for i in FORI: if _su[i] == n: _su[i] = null; _fori.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _forma(n: MeshInstance3D, m: Mesh) -> void:
	n.mesh = m
	rottami.cambia(n, m)
	for c in _cose: if c[0] == n: c[1] = null; c[2] = (n.transform * m.get_aabb()).grow(0.02)


## La cassa rotta: vuota davvero, aperta dal lato da cui le hanno sparato la prima volta, e si inclina.
func _sfonda(n: MeshInstance3D, stadio: int, via: Vector3) -> void:
	var c: Dictionary = casse[n]; var r: Dictionary = ripari[n]; c.scavi = []
	if r.stadio < 2 or not c.has("giro"): var q: Vector3 = c.base.basis.inverse() * -via; c.giro = snappedf(atan2(q.x, q.z), PI / 2)
	c.posa = Transform3D(Basis(Vector3.UP.cross(via), 0.045 * stadio) * c.base.basis * Basis(Vector3.UP, c.giro), c.base.origin + Vector3(0, -0.008 * stadio, 0)); n.transform = c.posa
	_forma(n, Ripari.mesh(r.nome, r.intera, stadio)); _aggiorna_cassa(n); _scuoti(n, via, 0.8)


## Quello che si stacca cade davvero.
func _butta(n: MeshInstance3D, c: Dictionary, stadio: int, via: Vector3) -> void:
	var forma: String = Ripari.PEZZO[c.nome]; var persi := []
	var reali := Ambiente.attiva and _udibile(c.centro) and not c.has("casa") and arredi.supporta(c.nome)
	if reali:
		arredi.distacco(c,stadio,via,rottami)
	else:
		persi = Ripari.persi(c.nome, c.intera, c.stadio, stadio)
		persi.shuffle()
	for p in persi.slice(0, 7 if stadio >= 3 else 5):
		var b: AABB = p[0]; var g := b.size * (0.55 if stadio >= 3 and forma == "scatola" else (0.8 if forma != "sacco" else 0.94)); var fuori: Vector3 = (c.base.basis * (b.get_center() * Vector3(1, 0, 1))).normalized()
		rottami.lancia(forma, g, p[1] * _caso.randf_range(1.15, 1.4), Transform3D(c.base.basis, c.base * b.get_center() + Vector3(0, 0.02, 0)), fuori * _caso.randf_range(0.6, 1.5) + via * _caso.randf_range(0.2, 0.9) + Vector3(0, _caso.randf_range(0.6, 1.8), 0), Vector3(_caso.randf_range(-3, 3), _caso.randf_range(-3, 3), _caso.randf_range(-3, 3)) * (0.35 if forma == "sacco" else 1.0))
	var su: Vector3 = c.centro + Vector3(0, 0.45, 0); var tante := 1 if stadio < 3 else 2
	match c.nome:
		"p_cassa_m", "p_scrivania_m", "p_frutta_m", "p_cubicolo_m", "p_ribaltata_m", "p_bancone_m", "p_banconeA_m", "p_tavolo_m", "p_libreria_m", "p_bancarella_m", "p_munizioni_m", "p_carretto_m", "p_banco_farmacia_m", "p_accettazione_m":
			for v in [-via, via, via.cross(Vector3.UP), -via.cross(Vector3.UP)].slice(0, 4 if stadio >= 3 else 1): _schizza({pos = su + v * 0.3, normale = v}, "asse", 2 + int(stadio < 3) * 2, 1.4); _schizza({pos = su + v * 0.3, normale = v}, "legno", 4, 1.5)
		"p_vaso_m", "p_mattoni_m": for v in [via, -via]: _schizza({pos = su + v * 0.3, normale = v}, "maceria", 3 * tante, 1.2); _schizza({pos = su + v * 0.3, normale = v}, "polvere", 5 * tante, 1.2)
		"p_pallet_m", "p_divano_m", "p_scatoloni_m", "p_letto_m", "p_letto_giu_m": for v in [via, -via]: _schizza({pos = su + v * 0.3, normale = v}, "polvere", 9 * tante, 1.3)
		"p_armadio_m", "p_farmaci_m":   # vetri, flaconi e scatole di farmaci
			for k in 9 * tante:
				var g := _caso.randf() * TAU; var d := Vector3(cos(g), 0, sin(g)); var vetro: bool = k % 3 == 0 or c.nome == "p_armadio_m" and k % 3 == 1; var s := _caso.randf_range(0.8, 1.2)
				rottami.lancia("coccio" if vetro else "scatola", Vector3(0.07, 0.008, 0.06) * s if vetro else Vector3(0.10, 0.055, 0.065) * s, Color(0.50, 0.60, 0.60) if vetro else [Color(0.60, 0.60, 0.56), Color(0.12, 0.36, 0.22), Color(0.14, 0.27, 0.46), Color(0.52, 0.13, 0.10)][_caso.randi() % 4], Transform3D(Basis(Vector3.UP, g), su + d * 0.28 + Vector3(0, _caso.randf_range(-0.2, 0.4), 0)), d * _caso.randf_range(0.6, 1.8) + Vector3(0, _caso.randf_range(0.2, 1.4), 0), Vector3(_caso.randf_range(-8, 8), _caso.randf_range(-5, 5), _caso.randf_range(-8, 8)))
		"p_server_m", "p_faro_m", "p_scaffale_m", "p_scaffale_corto_m", "p_lampione_m", "p_schedario_m", "p_fotocopiatrice_m", "p_distributore_m", "p_serbatoio_m", "p_frigo_rotto_m", "p_lavatrice_m", "p_moto_m", "p_barella_m", "p_operatorio_m", "p_monitor_m", "p_sedie_m", "p_corsiaA_m", "p_corsiaB_m", "p_corsiaC_m":
			for k in 3 * tante: var g := _caso.randf() * TAU; var d := Vector3(cos(g), 0, sin(g)); rottami.lancia("lamiera", Vector3(_caso.randf_range(0.10, 0.22), 0.03, _caso.randf_range(0.12, 0.26)), Color(0.23, 0.25, 0.29) if c.nome != "p_faro_m" else Color(0.7, 0.48, 0.1), Transform3D(Basis(Vector3.UP, g), su + d * 0.25), d * _caso.randf_range(0.8, 2.2) + Vector3(0, _caso.randf_range(0.8, 2.0), 0), Vector3(_caso.randf_range(-9, 9), _caso.randf_range(-6, 6), _caso.randf_range(-9, 9)))


func _aggiorna_cassa(n: MeshInstance3D) -> void:
	for i in SCAVI: n.set_instance_shader_parameter("scavo%d" % i, casse[n].scavi[i] if i < casse[n].scavi.size() else Vector4.ZERO)


## Pezzi che volano: da qui in poi ci pensa la fisica (rottami.gd).
func _schizza(r: Dictionary, cosa: String, quanti: int, forza: float) -> void:
	var n: Vector3 = r.normale; var lungo := n.cross(Vector3.UP).normalized() if absf(n.y) < 0.9 else Vector3.RIGHT
	for k in quanti:
		var g: Vector3; var col: Color; var v := _caso.randf_range(0.7, 1.25); var f := "sasso"
		match cosa:
			"asse": f = "asse"; g = Vector3(_caso.randf_range(0.30, 0.58), 0.024, _caso.randf_range(0.09, 0.13)); col = Color(0.50, 0.33, 0.18) * v
			"legno": f = "scheggia"; g = Vector3(_caso.randf_range(0.09, 0.26), 0.016, _caso.randf_range(0.025, 0.055)); col = Color(0.66, 0.46, 0.27) * v
			"maceria": g = Vector3(_caso.randf_range(0.06, 0.15), _caso.randf_range(0.04, 0.09), _caso.randf_range(0.05, 0.11)); col = Color(0.44, 0.42, 0.39) * v
			"polvere": g = Vector3(_caso.randf_range(0.03, 0.08), _caso.randf_range(0.015, 0.03), _caso.randf_range(0.03, 0.07)); col = Color(0.62, 0.60, 0.54) * v
			_: g = Vector3(_caso.randf_range(0.02, 0.09), _caso.randf_range(0.015, 0.035), _caso.randf_range(0.02, 0.055)); col = Color(0.42, 0.40, 0.37) * v
		var vel := (n * _caso.randf_range(0.5, 1.3) + Vector3(_caso.randf_range(-0.6, 0.6), _caso.randf_range(0.7, 1.7), _caso.randf_range(-0.6, 0.6))) * forza
		var b := Basis(lungo, Vector3.UP.cross(lungo) if absf(n.y) < 0.9 else Vector3.UP, Vector3.UP if absf(n.y) < 0.9 else Vector3.BACK).orthonormalized() * Basis(Vector3.UP, _caso.randf_range(-0.5, 0.5))
		var da: Vector3 = r.pos + n * (0.05 + g.y) + (Vector3(0, 0.07 * k, 0) + lungo * _caso.randf_range(-0.15, 0.15) if f == "asse" else Vector3.ZERO)
		rottami.lancia(f, g, col, Transform3D(b, da), vel, Vector3(_caso.randf_range(-9, 9), _caso.randf_range(-6, 6), _caso.randf_range(-9, 9)))


## I tre fusti saltati in aria: coperchi che rotolano e lamiere squarciate.
func _fusti(pos: Vector3) -> void:
	distacco.fusto(pos)
	for k in 3:
		var a := TAU * k / 3.0 + _caso.randf(); var fuori := Vector3(cos(a), 0, sin(a)); var col := Color(0.40, 0.19, 0.12) if k == 0 else Color(0.15, 0.25, 0.38); var da := pos + fuori * 0.22
		rottami.lancia("coperchio", Vector3(0.36, 0.025, 0.36), col, Transform3D(Basis.IDENTITY, da + Vector3(0, 0.75, 0)), fuori * _caso.randf_range(1.0, 2.4) + Vector3(0, _caso.randf_range(3.5, 5.5), 0), Vector3(_caso.randf_range(-12, 12), 0, _caso.randf_range(-12, 12)))
		for q in 3:
			var g := a + _caso.randf_range(-1.1, 1.1); var d := Vector3(cos(g), 0, sin(g))
			rottami.lancia("lamiera", Vector3(_caso.randf_range(0.20, 0.32), 0.07, _caso.randf_range(0.22, 0.45)), col * _caso.randf_range(0.8, 1.2), Transform3D(Basis(Vector3.UP, g), da + d * 0.12 + Vector3(0, 0.2 + 0.2 * q, 0)), d * _caso.randf_range(1.6, 3.6) + Vector3(0, _caso.randf_range(1.5, 3.8), 0), Vector3(_caso.randf_range(-10, 10), _caso.randf_range(-8, 8), _caso.randf_range(-10, 10)))


# --- il contraccolpo: gli oggetti colpiti oscillano e tornano al loro posto

func _scuoti(n: MeshInstance3D, verso: Vector3, quanto: float) -> void:
	if not n.visible: return
	if n.mesh.get_aabb().get_longest_axis_size() > 1.7 and not ripari.has(n): quanto *= 0.12   # camion e container pesano: appena un sussulto
	var asse := Vector3.UP.cross(Vector3(verso.x, 0, verso.z)).normalized()
	if not asse.is_normalized(): return
	if not _dondola.has(n): _dondola[n] = {asse = asse, ang = 0.0, vel = 0.0, fermo = casse[n].posa if casse.has(n) else n.transform}
	var o: Dictionary = _dondola[n]; o.asse = asse; o.vel = clampf(o.vel + quanto, -1.2, 1.2); set_process(true)


func _process(dt: float) -> void:
	dt = minf(dt, 0.033)
	for n in _dondola.keys():
		var o: Dictionary = _dondola[n]; o.vel += (-520.0 * o.ang - 13.0 * o.vel) * dt; o.ang += o.vel * dt
		if absf(o.ang) < 0.0006 and absf(o.vel) < 0.02: n.transform = o.fermo; _dondola.erase(n); continue
		n.transform = Transform3D(Basis(o.asse, o.ang) * o.fermo.basis, o.fermo.origin + Vector3(0, absf(o.ang) * 0.3, 0))
	if _dondola.is_empty(): set_process(false)


## Lo stesso materiale degli oggetti, con i buchi: le assi colpite spariscono e sotto si vede il buio. Parte dal codice originale, cosi resta uguale se quello cambia.
static func _legno_che_si_rompe(s: Shader) -> Shader:
	var testa := ""; var conto := ""
	for i in SCAVI: testa += "instance uniform vec4 scavo%d = vec4(0.0);\n" % i; conto += "\tq = min(q, scavato(op, scavo%d));\n" % i
	testa += "float scavato(vec3 p, vec4 b) { if (b.w <= 0.0) return 9.0; vec3 d = (p - b.xyz) * vec3(0.72, 1.12, 0.72); return length(d) / b.w + (vn(p * (p.y > 0.795 ? vec3(70.0, 1.0, 13.0) : vec3(16.0, 75.0, 16.0))) - 0.5) * 0.75; }\n"
	var taglio := "\tfloat q = 9.0;\n" + conto + "\tbool fuori = max(abs(op.x), abs(op.z)) > 0.3775 || op.y > 0.7965;\n\tif (q < 1.0 && fuori) discard;\n\tif (q < 1.0) c = mix(vec3(0.030, 0.019, 0.011), vec3(0.085, 0.052, 0.028), smoothstep(0.45, 1.0, q)) * (0.35 + 0.65 * smoothstep(0.0, 0.14, abs(fract((op.y > 0.79 ? op.x : op.y) * 9.0) - 0.5))) * (0.6 + 0.8 * vn(op * vec3(20.0, 90.0, 20.0))); else c = mix(vec3(0.62, 0.42, 0.22), c, smoothstep(1.0, 1.28, q));\n"
	var n := Shader.new(); n.code = s.code.replace("void vertex()", testa + "void vertex()").replace("\tALBEDO = c * mix(", taglio + "\tALBEDO = c * mix("); return n

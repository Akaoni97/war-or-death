class_name DettagliCampagna
extends RilieviPresidio
## Casa e Strada vissute (campagna zombie). Casa: la gronda di tegole, il giardino con bucato e altalena, le foto al muro, il messaggio sul garage. Strada: insegne e tende dei negozi, la festa di paese mai cominciata, i bagagli lasciati.
## Solo immagini: niente occupa una casella, sta tutto sui bordi, contro i muri o in alto. Attrezzi di DettagliAvamposto e RilieviPresidio; le scritte nuove vengono da strumenti/campagna_texture.py.

const TEX_CAMPAGNA := preload("res://effetti/texture/campagna.png")
## In quarti di texture: x, y, larghezza, altezza.
const FOGLIO := {bar = Rect2(0, 0, 2, 0.5), ferramenta = Rect2(2, 0, 2, 0.5), lavanderia = Rect2(0, 0.5, 2, 0.5), supermercato = Rect2(2, 0.5, 2, 0.5), chiusa = Rect2(0, 1, 2, 0.5), fermatevi = Rect2(2, 1, 2, 0.5), vivi = Rect2(0, 1.5, 2, 1),
	lavagna = Rect2(2, 1.5, 1, 1), bambino = Rect2(3, 1.5, 1, 1), vendesi = Rect2(0, 2.5, 1, 1), civico = Rect2(1, 2.5, 1, 1), zerbino = Rect2(2, 2.5, 2, 1), giornale = Rect2(0, 3.5, 1, 0.5), bianco = Rect2(1, 3.5, 1, 0.5), scacchi = Rect2(2, 3.5, 0.5, 0.5)}
const MURO := Mappa.WALL_H
const TEGOLA := Color(0.42, 0.17, 0.10); const TELA := Color(0.56, 0.54, 0.49); const PIETRA := Color(0.25, 0.26, 0.265)
const TOMBINI_C := [Vector2(4.5, 6.5), Vector2(15.5, 6.4), Vector2(25.5, 5.6)]     # sulla Strada: fumano

var _c_m: MappaCampagna
var _fp := PackedVector3Array(); var _fn := PackedVector3Array(); var _fuv := PackedVector2Array(); var _fr := PackedVector2Array(); var _fc := PackedColorArray(); var _fi := PackedInt32Array()
var vento := preload("res://effetti/vento_favela.gd").new()
var reazioni := preload("res://effetti/reazioni_campagna.gd").new()

func _mobile(tipo: String, p: Vector3, inizio: int) -> void:
	reazioni.registra(tipo,p,_vi.slice(inizio))
	_vi.resize(inizio)


func prepara(m: Mappa) -> void:
	_c_m = m as MappaCampagna; _m = _c_m; _caso.seed = 2812; name = "DettagliCampagna"
	add_child(vento)
	add_child(reazioni)
	_erba(); _piedi_dei_muri()
	if m is MappaStrada: _la_strada()
	else: _la_casa()
	for i in 30:   # cartacce portate dal vento
		var p := Vector2(_caso.randf_range(0.4, m.dimensione.x - 0.4), _caso.randf_range(0.4, m.dimensione.y - 0.4)); var k := _caso.randf_range(0.26, 0.46)
		if m.board.is_walkable(Vector2i(p)): _piano([["bolla", "fogli", "cartone"][i % 3], p, Vector2(k, k), _caso.randf_range(0, 360), 0.85])
	_c_m.facciate_changed.connect(_manifesti)
	_manifesti()
	_a_quadri([_vp, _vn, _vuv, _vuv2, _vc, _vi], m.mats[0], "Rilievi", false)
	vento.fine(m)
	reazioni.disegna.connect(_ridisegna)
	_ridisegna()

var _ultimo: Array = []

func _manifesti() -> void:
	var centri := []
	for k in _c_m.scavi:
		if _c_m.scavi[k].livello>=3: centri.append(Vector3(k.x*0.5,Y+0.46,k.y*0.5))
	if _ultimo==centri and has_meta("disegnato"): return
	_ultimo = centri
	set_meta("disegnato",true)
	for nodo in get_children():
		if nodo.name.begins_with("Insegne") or nodo.name.begins_with("Disegni"):
			remove_child(nodo)
			nodo.queue_free()
	_a_quadri([_p,_n,_uv,_r,_c,_visibili(_i,_p,_n)],_foglio(TEX_FATTORIA,-3),"Disegni",false)
	_a_quadri([_fp,_fn,_fuv,_fr,_fc,_visibili(_fi,_fp,_fn)],_foglio(TEX_CAMPAGNA,-2),"Insegne",false)

func _visibili(ix: PackedInt32Array,p: PackedVector3Array,n: PackedVector3Array) -> PackedInt32Array:
	if _ultimo.is_empty(): return ix
	var out := PackedInt32Array()
	for i in range(0,ix.size(),6):
		var togli := false
		if absf(n[ix[i]].y)<0.2:
			var centro := Vector3.ZERO
			for j in 6: centro += p[ix[i+j]]/6.0
			for o: Vector3 in _ultimo:
				var delta := centro-o
				if absf(delta.y)<0.49 and absf(delta.dot(n[ix[i]]))<0.14 and delta.length()<0.94:
					togli = true
					break
		if not togli: out.append_array(ix.slice(i,i+6))
	return out

func _ridisegna() -> void:
	for n in get_children():
		if n.name.begins_with("Mobili"):
			remove_child(n)
			n.queue_free()
	var indici := PackedInt32Array()
	for pezzo in reazioni.pezzi:
		if not pezzo.rotto: indici.append_array(pezzo.facce)
	if not indici.is_empty(): _a_quadri([_vp,_vn,_vuv,_vuv2,_vc,indici],_m.mats[0],"Mobili",false)


func _foglio(t: Texture2D, prima: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = prima
	mat.set_shader_parameter("disegno", t); mat.set_shader_parameter("fog_map", _m.fog_tex); mat.set_shader_parameter("map_size", Vector2(_m.dimensione)); return mat


## Un disegno del foglio nuovo. luce: sopra zero brilla da solo, -1 si legge anche dove la squadra non vede.
func _nuovo(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto := 1.0, luce := 0.0) -> void:
	var q: Rect2 = FOGLIO[cosa]; var k := _fp.size(); q = q.grow(-0.012)
	for a: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _fp.append(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y); _fn.append(n); _fuv.append((q.position + a * q.size) / 4.0); _fr.append(Vector2(0.85, luce)); _fc.append(Color(1, 1, 1, visto))
	_fi.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


func _al_muro(cosa: String, c: Vector3, n: Vector3, misura: Vector2, visto := 1.0, luce := 0.0) -> void: _nuovo(cosa, c + n * 0.006, Vector3.UP.cross(n), Vector3.DOWN, n, misura, visto, luce)
func _a_terra(cosa: String, p: Vector2, misura: Vector2, gradi := 0.0, visto := 0.95) -> void: var g := deg_to_rad(gradi); var x := Vector3(cos(g), 0, -sin(g)); _nuovo(cosa, Vector3(p.x, Y + 0.013 + 0.0008 * (_fp.size() / 4 % 5), p.y), x, x.cross(Vector3.UP), Vector3.UP, misura, visto)
func _segni(lista: Array) -> void: for d in lista: _piano(d)
func _appesi(lista: Array) -> void: for d in lista: _quadro(d[0], d[1] + d[2] * 0.006, Vector3.UP.cross(d[2]), Vector3.DOWN, d[2], d[3], 1.0, 0.85)


# --- comune alle due

## Erba alta solo sui bordi delle caselle di prato: in mezzo ci sta la gente. Tra l'erba, qualche fiore.
func _erba() -> void:
	for y in _m.dimensione.y: for x in _m.dimensione.x:
		var z := _c_m._zona(Vector2i(x, y)); var quanti := _caso.randi_range(3, 5) if z == MappaCampagna.Z.ERBA else (1 if z in [MappaCampagna.Z.MARCIAPIEDE, MappaCampagna.Z.SENTIERO] and _caso.randf() < 0.5 else 0)
		for i in quanti:
			var a := _caso.randf_range(0.04, 0.96); var b := _caso.randf_range(0.03, 0.20); if _caso.randf() < 0.5: b = 1.0 - b
			var p := Vector2(a, b) if _caso.randf() < 0.5 else Vector2(b, a); _ciuffo(Vector3(x + p.x, Y - 0.02, y + p.y), _caso.randf_range(0.09, 0.26))
			if z == MappaCampagna.Z.ERBA and _caso.randf() < 0.10: _fiore(Vector3(x + p.x + 0.04, Y, y + p.y), [Color(0.62, 0.58, 0.44), Color(0.55, 0.22, 0.20), Color(0.44, 0.36, 0.58)][_caso.randi() % 3])


func _fiore(p: Vector3, c: Color) -> void: var h := _caso.randf_range(0.10, 0.18); _asse(p, p + Vector3(0.01, h, 0), 0.008, 0.008, Color(0.14, 0.20, 0.08), 0.95); _scatola(p + Vector3(0.01, h, 0), Vector3(0.045, 0.022, 0.045), _caso.randf_range(0, 90), c, 0.9, 0.0, 0.0)


func _piedi_dei_muri() -> void:
	for w in _m.muri:
		if w[3] == "porta" or w[2] == "interno": continue
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; var n := Vector3(b.x - a.x, 0, b.y - a.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var c := Vector3(a.x + b.x, 0, a.y + b.y) / 2 + Vector3(0.5, Y, 0.5)
		for lato in [[a, -1.0], [b, 1.0]]:
			if not _m.board.in_bounds(lato[0]): continue
			var z := _c_m._zona(lato[0]); var fuori := z in [MappaCampagna.Z.ERBA, MappaCampagna.Z.MARCIAPIEDE, MappaCampagna.Z.PIAZZALE, MappaCampagna.Z.SENTIERO]
			if fuori: for i in _caso.randi_range(1, 4): _ciuffo(c + n * lato[1] * _caso.randf_range(0.13, 0.22) + l * _caso.randf_range(-0.48, 0.48) - Vector3(0, 0.02, 0), _caso.randf_range(0.12, 0.30))
			else: for i in _caso.randi_range(0, 3): var g := _caso.randf_range(0.03, 0.08); _scatola(c + n * lato[1] * _caso.randf_range(0.12, 0.20) + l * _caso.randf_range(-0.45, 0.45) + Vector3(0, g * 0.28, 0), Vector3(g * 1.6, g * 0.6, g), _caso.randf_range(0, 180), _tinta(Color(0.38, 0.35, 0.31)), 0.95, 0.0, 0.7)


## Cordolo della strada, scheggiato.
func _cordolo(z: float, varchi: Array) -> void:
	for x in _m.dimensione.x: if _caso.randf() > 0.10 and not x in varchi: _scatola(Vector3(x + 0.5, Y + 0.02, z), Vector3(0.97, 0.06, 0.10), _caso.randf_range(-1.5, 1.5), _tinta(PIETRA, 0.14), 0.7, 0.0, 0.8)


func _linea(pali_: Array, storti: Array) -> void:
	var cime := []
	for i in pali_.size():
		var a: Vector3 = pali_[i]; var su: Vector3 = a + Vector3(storti[i] * 2.4, 2.65, 0); _tubo(a, su, 0.05, SCURO_P, 0.95, 0.0); cime.append(su); _asse(su - Vector3(0, 0.12, 0.40), su - Vector3(0, 0.12, -0.40), 0.05, 0.06, _tinta(LEGNO_B))
		for k in [-0.34, 0.34]: _tubo(su + Vector3(0, -0.08, k), su + Vector3(0, 0.02, k), 0.022, Color(0.40, 0.47, 0.46), 0.25, 0.0)
	for i in cime.size() - 1: for k in [-0.34, 0.34]: vento.filo(cime[i] + Vector3(0, 0, k), cime[i + 1] + Vector3(0, 0, k), 0.30 + 0.12 * absf(k), SCURO_P, 0.009)


## Panni stesi: pezzi di stoffa appesi al filo, un po' mossi.
func _panni(a: Vector3, b: Vector3, quanti: int, pancia := 0.10) -> void:
	vento.filo(a,b,pancia,SCURO_P,0.008); var l := (b - a).normalized(); var lungo := a.distance_to(b); var passo := lungo / quanti
	for i in quanti:
		if _caso.randf() < 0.15: continue
		var t := (i + 0.5) / quanti; var o := a.lerp(b, t) - Vector3(0, 4.0 * t * (1.0 - t) * pancia, 0); var largo := passo * _caso.randf_range(0.55, 0.85); var alto := _caso.randf_range(0.30, 0.55); var c := _tinta([TELA, Color(0.20, 0.28, 0.40), Color(0.46, 0.15, 0.13), Color(0.42, 0.38, 0.24)][_caso.randi() % 4], 0.15);  _caso.randf_range(0.02, 0.09)
		vento.stoffa(a,b,pancia,t,largo,alto,c,false)
		for k in [-1, 1]: _scatola(o + l * largo * 0.38 * k + Vector3(0, 0.01, 0), Vector3(0.018, 0.05, 0.018), 0, _tinta(LEGNO_A), 0.9, 0.0, 0.2)


## Un quadrato di stoffa visto dai due lati.
func _telo(a: Vector3, b: Vector3, l: Vector3, largo: float, c: Color) -> void:
	var n := l.cross(b - a).normalized(); var k := _vp.size()
	for v: Vector3 in [a - l * largo / 2, a + l * largo / 2, b + l * largo / 2, b - l * largo / 2]: _vp.append(v); _vn.append((n + Vector3.UP * 0.3).normalized()); _vuv.append(Vector2(0.95, 0)); _vuv2.append(Vector2(0, 0)); _vc.append(Color(c, 0.92))
	_vi.append_array([k, k + 1, k + 2, k, k + 2, k + 3, k, k + 2, k + 1, k, k + 3, k + 2])


func _valigia(p: Vector2, g: float) -> void:
	var o := Vector3(p.x, Y, p.y); var t: Color = [Color(0.27, 0.12, 0.07), Color(0.10, 0.16, 0.22), Color(0.30, 0.25, 0.15)][_caso.randi() % 3]
	_scatola(o + Vector3(0, 0.07, 0), Vector3(0.27, 0.13, 0.19), g, t, 0.7, 0.0, 0.8); _scatola(o + Vector3(0, 0.07, 0), Vector3(0.03, 0.137, 0.196), g, NERO_A, 0.6, 0.2, 0.4)


func _candela(p: Vector3) -> void: _tubo(p, p + Vector3(0, 0.07, 0), 0.020, Color(0.62, 0.58, 0.46), 0.6, 0.0); _scatola(p + Vector3(0, 0.095, 0), Vector3(0.016, 0.040, 0.016), 45, Color(1.0, 0.62, 0.22), 0.3, 0.0, 0.0, 5)
func _tombino(t: Vector2) -> void: _tubo(Vector3(t.x, Y - 0.02, t.y), Vector3(t.x, Y + 0.012, t.y), 0.26, Color(0.13, 0.13, 0.135), 0.5, 0.5); for i in 5: _scatola(Vector3(t.x, Y + 0.014, t.y - 0.16 + 0.08 * i), Vector3(0.36 - 0.05 * absi(i - 2), 0.006, 0.022), 0, Color(0.03, 0.03, 0.03), 0.8, 0.2, 0.2)


# --- la casa

func _la_casa() -> void:
	_gronda(); _giardino(); _interni(); _cordolo(14.0, [19, 20, 21, 22, 23]); _linea([Vector3(0.2, Y, 0.10), Vector3(12.4, Y, 0.06), Vector3(23.85, Y, 0.10)], [0.03, -0.05, 0.04])
	_al_muro("vivi", Vector3(15.6, Y + 0.45, 12.085), Vector3.BACK, Vector2(1.75, 0.86), 0.95); _al_muro("civico", Vector3(7.02, Y + 0.70, 12.085), Vector3.BACK, Vector2(0.34, 0.34))
	_appesi([["avviso", Vector3(11.5, Y + 0.52, 12.085), Vector3.BACK, Vector2(0.44, 0.44)], ["disperso", Vector3(13.35, Y + 0.50, 12.085), Vector3.BACK, Vector2(0.38, 0.38)], ["raffica", Vector3(17.2, Y + 0.45, 12.085), Vector3.BACK, Vector2(0.8, 0.6)]])
	_edera(Vector3(16.5, Y + MURO, 12.10), Vector3.RIGHT, Vector3.BACK, 1.4, 0.85); _edera(Vector3(5.90, Y + MURO, 7.1), Vector3.BACK, Vector3.LEFT, 0.9, 0.8); _edera(Vector3(6.05, Y + MURO, 12.10), Vector3.RIGHT, Vector3.BACK, 0.7, 0.7); _edera(Vector3(18.10, Y + MURO, 10.0), Vector3.BACK, Vector3.RIGHT, 1.8, 0.8)
	_a_terra("zerbino", Vector2(9.0, 12.40), Vector2(0.96, 0.48), 2)
	_segni([["solchi", Vector2(20.6, 9.0), Vector2(2.6, 1.4), 86, 0.75], ["solchi", Vector2(19.6, 9.2), Vector2(2.4, 1.3), 10, 0.6], ["solchi", Vector2(7.6, 15.1), Vector2(3.0, 1.3), 186, 0.75], ["solchi", Vector2(15.4, 14.7), Vector2(3.0, 1.3), -8, 0.7],
		["orme", Vector2(1.4, 5.0), Vector2(1.9, 0.9), 4, 0.95], ["orme", Vector2(4.4, 9.6), Vector2(1.9, 0.9), -8, 0.8], ["orme", Vector2(14.9, 1.2), Vector2(1.9, 0.9), -88, 0.95], ["orme", Vector2(22.4, 9.6), Vector2(1.9, 0.9), 182, 0.9], ["orme", Vector2(8.9, 13.4), Vector2(1.8, 0.8), 84, 0.9],
		["sangue", Vector2(4.5, 5.4), Vector2(1.4, 1.0), 10, 0.95], ["sangue", Vector2(11.4, 13.5), Vector2(1.5, 1.1), 200, 0.95], ["sangue", Vector2(20.5, 5.4), Vector2(1.3, 1.0), 120, 0.9], ["scia", Vector2(9.1, 12.9), Vector2(2.2, 0.8), 88, 0.7], ["scia", Vector2(15.0, 2.6), Vector2(2.2, 0.8), 92, 0.75],
		["bossoli", Vector2(9.5, 11.5), Vector2(0.9, 0.9), 20, 1.0], ["bossoli", Vector2(7.5, 12.5), Vector2(0.8, 0.8), 90, 1.0], ["bossoli", Vector2(17.4, 5.0), Vector2(0.8, 0.8), 200, 1.0], ["olio", Vector2(20.4, 12.3), Vector2(1.3, 1.3), 40, 0.9]])


## Quel che resta del tetto: le tegole sporgono in fuori lungo i muri di casa. Dentro si vede tutto.
func _gronda() -> void:
	for w in _m.muri:
		if w[2] != "casa": continue
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; var fuori := a if not MappaCasa.CASA.has_point(a) else b; var dentro := b if fuori == a else a
		var n := Vector3(fuori.x - dentro.x, 0, fuori.y - dentro.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var c := Vector3(a.x + b.x, 0, a.y + b.y) / 2 + Vector3(0.5, Y + MURO, 0.5); var sud := n.z > 0.5
		if w[3] == "porta" and sud: continue
		for i in 5:
			if _caso.randf() < 0.13: continue
			var inizio := _vi.size()
			var o := c + l * (-0.4 + 0.2 * i); var giu := 0.10 if sud else 0.13; _asse(o + n * 0.02 + Vector3(0, 0.075, 0), o + n * (0.17 if sud else 0.30) + Vector3(0, 0.075 - giu, 0), 0.186, 0.035, _tinta(TEGOLA, 0.28), 0.9)
			_asse(o + l * 0.1 + n * 0.02 + Vector3(0, 0.098, 0), o + l * 0.1 + n * (0.18 if sud else 0.31) + Vector3(0, 0.098 - giu, 0), 0.055, 0.03, _tinta(TEGOLA * 0.8, 0.2), 0.9)
			_mobile("tegola",o+n*0.12,inizio)
		if _caso.randf() < 0.35: var p := c + n * _caso.randf_range(0.25, 0.42) + l * _caso.randf_range(-0.4, 0.4); _scatola(Vector3(p.x, Y + 0.02, p.z), Vector3(0.17, 0.03, 0.13), _caso.randf_range(0, 180), _tinta(TEGOLA, 0.25), 0.9, 0.0, 0.6)   # una caduta


func _giardino() -> void:
	# il bucato steso dietro casa, lungo il bordo
	for x in [8.9, 11.2, 13.5]: _asse(Vector3(x, Y, 0.16), Vector3(x + 0.02, Y + 1.12, 0.16), 0.055, 0.055, _tinta(LEGNO_B)); _asse(Vector3(x - 0.16, Y + 1.08, 0.16), Vector3(x + 0.16, Y + 1.08, 0.16), 0.04, 0.04, _tinta(LEGNO_A))
	_panni(Vector3(8.9, Y + 1.06, 0.16), Vector3(11.2, Y + 1.06, 0.16), 6); _panni(Vector3(11.2, Y + 1.06, 0.16), Vector3(13.5, Y + 1.06, 0.16), 5)
	# l'altalena sul bordo a sinistra
	var a := Vector3(0.18, Y + 1.15, 6.45); var b := Vector3(0.18, Y + 1.15, 8.35); _tubo(a, b, 0.032, Color(0.40, 0.12, 0.09), 0.5, 0.4)
	for p: Vector3 in [a, b]: for k in [-0.10, 0.42]: _tubo(Vector3(p.x + k, Y, p.z), p, 0.026, Color(0.40, 0.12, 0.09), 0.5, 0.4)
	for d in [[6.95, 0.0], [7.80, 0.22]]:   # una dritta, una spinta da qualcuno
		var s := Vector3(0.18 + d[1], Y + 0.36 + d[1] * 0.2, d[0]); for k in [-0.14, 0.14]: _asse(Vector3(0.18, Y + 1.13, d[0] + k), s + Vector3(0, 0, k), 0.012, 0.012, FERRO_A, 0.5, 0.6)
		_scatola(s, Vector3(0.17, 0.03, 0.36), 0, Color(0.48, 0.36, 0.10), 0.7, 0.0, 0.8)
	# tre tombe nell'angolo, coi fiori
	for d in [Vector2(22.15, 0.55), Vector2(22.75, 0.50), Vector2(23.32, 0.58)]:
		var o := Vector3(d.x, Y, d.y); var s := _caso.randf_range(-0.05, 0.05); _asse(o, o + Vector3(s, 0.54, 0), 0.05, 0.035, _tinta(LEGNO_A)); _asse(o + Vector3(-0.15, 0.38, 0.01), o + Vector3(0.15 + s, 0.39, 0.01), 0.035, 0.05, _tinta(LEGNO_A))
		for i in 7: _scatola(o + Vector3(_caso.randf_range(-0.16, 0.16), 0.02, 0.16 + 0.06 * i), Vector3(0.20, 0.09, 0.13), _caso.randf_range(-20, 20), _tinta(Color(0.13, 0.10, 0.075)), 0.98, 0.0, 0.8)
		for i in 3: _fiore(o + Vector3(_caso.randf_range(-0.12, 0.12), 0.03, 0.24), Color(0.62, 0.58, 0.44))
	# cassetta della posta, il cartello, vasi sotto le finestre, sassi del vialetto
	var c := Vector3(7.10, Y, 13.10); _asse(c, c + Vector3(0, 0.55, 0), 0.05, 0.05, _tinta(LEGNO_B)); _scatola(c + Vector3(0, 0.63, 0.02), Vector3(0.17, 0.15, 0.28), 6, Color(0.40, 0.09, 0.07), 0.5, 0.2, 0.8); _scatola(c + Vector3(0.10, 0.70, 0.06), Vector3(0.015, 0.11, 0.04), 6, Color(0.55, 0.42, 0.10), 0.6, 0.0, 0.5)
	var v := Vector3(2.4, Y, 13.13); for k in [-0.36, 0.36]: _asse(v + Vector3(k, 0, 0), v + Vector3(k, 0.92, 0), 0.05, 0.05, _tinta(LEGNO_A))
	_scatola(v + Vector3(0, 0.68, 0.03), Vector3(0.95, 0.52, 0.025), 0, TELA, 0.8, 0.0, 0.6); _al_muro("vendesi", v + Vector3(0, 0.68, 0.046), Vector3.BACK, Vector2(0.96, 0.96))
	for d in [[Vector3(7.5, Y, 12.24), Vector3.RIGHT], [Vector3(10.5, Y, 12.24), Vector3.RIGHT], [Vector3(12.5, Y, 12.24), Vector3.RIGHT], [Vector3(18.26, Y, 4.6), Vector3.BACK], [Vector3(18.26, Y, 5.4), Vector3.BACK]]:
		var o: Vector3 = d[0]; var l: Vector3 = d[1]; _asse(o - l * 0.36 + Vector3(0, 0.09, 0), o + l * 0.36 + Vector3(0, 0.09, 0), 0.17, 0.17, _tinta(Color(0.36, 0.17, 0.10)), 0.9)
		for i in 5: _ciuffo(o + l * (-0.28 + 0.14 * i) + Vector3(0, 0.15, 0), _caso.randf_range(0.12, 0.22)); if i % 2 == 0: _fiore(o + l * (-0.24 + 0.12 * i) + Vector3(0, 0.14, 0), Color(0.55, 0.16, 0.14))
	for i in 26: var z := _caso.randf_range(12.05, 12.95); _scatola(Vector3((8.04 if i % 2 else 9.96) + _caso.randf_range(-0.05, 0.05), Y + 0.02, z), Vector3(0.13, 0.07, 0.11), _caso.randf_range(0, 180), _tinta(Color(0.34, 0.33, 0.31), 0.25), 0.95, 0.0, 0.7)
	_valigia(Vector2(10.10, 12.93), 20); _valigia(Vector2(18.93, 10.08), 74); _valigia(Vector2(22.05, 10.9), -30)


func _interni() -> void:
	var u := Vector3.BACK; var f := 3.085; var d := 7.062   # la parete di fondo e quella in mezzo
	_appesi([["quadro0", Vector3(6.5, Y + 0.56, d), u, Vector2(0.42, 0.42)], ["disperso", Vector3(10.42, Y + 0.56, d), u, Vector2(0.34, 0.34)], ["quadro1", Vector3(10.72, Y + 0.55, d), u, Vector2(0.30, 0.30)], ["orologio", Vector3(12.45, Y + 0.62, d), u, Vector2(0.38, 0.38)], ["quadro1", Vector3(9.30, Y + 0.60, f), u, Vector2(0.30, 0.30)],
		["bacheca", Vector3(16.15, Y + 0.58, f), u, Vector2(0.46, 0.46)], ["tacche", Vector3(9.935, Y + 0.45, 4.5), Vector3.LEFT, Vector2(0.44, 0.44)], ["mattoni0", Vector3(13.45, Y + 0.45, d), u, Vector2(0.8, 0.8)], ["graffi", Vector3(12.935, Y + 0.45, 10.5), Vector3.LEFT, Vector2(0.4, 0.55)]])
	_al_muro("bambino", Vector3(16.75, Y + 0.55, f), u, Vector2(0.46, 0.46)); _al_muro("bambino", Vector3(6.092, Y + 0.50, 6.5), Vector3.RIGHT, Vector2(0.40, 0.40))
	_segni([["tappeto", Vector2(9.0, 9.4), Vector2(3.2, 1.7), 3, 1.0], ["tappeto", Vector2(8.0, 5.0), Vector2(2.2, 1.1), 92, 0.95], ["telo", Vector2(11.5, 5.4), Vector2(0.7, 0.7), 20, 0.9], ["vetri", Vector2(7.5, 11.4), Vector2(0.9, 0.9), 0, 1.0], ["vetri", Vector2(17.4, 4.6), Vector2(0.9, 0.9), 80, 1.0], ["vetri", Vector2(8.0, 3.5), Vector2(0.9, 0.9), 30, 1.0],
		["sangue", Vector2(14.6, 5.6), Vector2(1.5, 1.1), 100, 0.95], ["scia", Vector2(14.9, 4.2), Vector2(2.2, 0.8), 88, 0.8], ["sangue", Vector2(11.4, 4.4), Vector2(0.9, 0.7), 220, 0.85], ["fogli", Vector2(9.5, 8.4), Vector2(0.8, 0.8), 40, 0.95], ["stracci", Vector2(7.6, 4.4), Vector2(0.7, 0.7), 120, 1.0], ["cartone", Vector2(14.5, 8.6), Vector2(0.9, 0.9), 14, 1.0],
		["olio", Vector2(15.6, 9.0), Vector2(1.7, 1.7), 20, 0.95], ["olio2", Vector2(14.3, 10.4), Vector2(1.1, 1.1), 90, 0.9], ["solchi", Vector2(16.8, 9.0), Vector2(2.2, 1.3), 180, 0.6]])
	_a_terra("giornale", Vector2(8.3, 10.5), Vector2(0.44, 0.22), 24); _a_terra("giornale", Vector2(15.7, 6.3), Vector2(0.44, 0.22), 200); _a_terra("bambino", Vector2(7.35, 5.7), Vector2(0.36, 0.36), 30)
	# la mensola dei libri in salotto, gli attrezzi appesi in garage
	for q in [[10.1, 10.95, d + 0.07]]:
		_asse(Vector3(q[0], Y + 0.34, q[2]), Vector3(q[1], Y + 0.34, q[2]), 0.13, 0.025, _tinta(LEGNO_A)); var x: float = q[0] + 0.04
		while x < q[1] - 0.05: var h := _caso.randf_range(0.09, 0.15); _scatola(Vector3(x, Y + 0.353 + h / 2, q[2]), Vector3(0.028, h, 0.09), 0, _tinta([Color(0.42, 0.13, 0.10), Color(0.13, 0.24, 0.38), Color(0.16, 0.32, 0.20), Color(0.55, 0.42, 0.16)][_caso.randi() % 4]), 0.85, 0.0, 0.5); x += _caso.randf_range(0.032, 0.05)
	var w := d + 0.02; _scatola(Vector3(16.5, Y + 0.55, w), Vector3(0.95, 0.60, 0.02), 0, _tinta(LEGNO_B), 0.9, 0.0, 0.6)
	for i in 6: var x := 16.12 + 0.15 * i; var h := _caso.randf_range(0.16, 0.32); _asse(Vector3(x, Y + 0.78, w + 0.02), Vector3(x + 0.01, Y + 0.78 - h, w + 0.02), 0.022, 0.018, [Color(0.46, 0.10, 0.07), FERRO_A, Color(0.50, 0.38, 0.10)][i % 3], 0.5, 0.4); _scatola(Vector3(x, Y + 0.79, w + 0.02), Vector3(0.09, 0.035, 0.02), 0, FERRO_A, 0.4, 0.8, 0.6)
	# candele sul davanzale e per terra lungo i muri, giochi accanto al letto
	for p: Vector3 in [Vector3(12.35, Y, 7.20), Vector3(12.47, Y, 7.24), Vector3(9.86, Y, 11.80), Vector3(13.20, Y, 5.90), Vector3(6.22, Y, 8.10)]: _candela(p)
	for i in 5: _scatola(Vector3(7.14 + 0.10 * i, Y + 0.035, 6.86 - 0.05 * (i % 2)), Vector3(0.07, 0.07, 0.07), _caso.randf_range(0, 90), [Color(0.50, 0.12, 0.10), Color(0.12, 0.28, 0.50), Color(0.55, 0.42, 0.10)][i % 3], 0.6, 0.0, 0.5)
	for i in 8: _scatola(Vector3(_caso.randf_range(13.1, 13.3), Y + 0.03, _caso.randf_range(9.9, 10.6)), Vector3(0.10, 0.05, 0.05), _caso.randf_range(0, 180), Color(0.42, 0.42, 0.43), 0.4, 0.6, 0.6)   # lattine


# --- la strada

func _la_strada() -> void:
	_cordolo(5.0, [1, 2, 11, 12, 23, 24]); _cordolo(11.0, [2, 9, 10, 11]); _linea([Vector3(1.1, Y, 0.10), Vector3(12.5, Y, 0.06), Vector3(27.85, Y, 0.10)], [0.03, -0.04, -0.03]); for t in TOMBINI_C: _tombino(t)
	_negozi(); _festa(); _traffico(); _parco()
	_al_muro("fermatevi", Vector3(16.0, Y + 0.48, 16.09), Vector3.BACK, Vector2(3.3, 0.82), 1.0, -1.0)
	_appesi([["avviso", Vector3(12.5, Y + 0.52, 16.09), Vector3.BACK, Vector2(0.5, 0.5)], ["disperso", Vector3(18.7, Y + 0.52, 16.09), Vector3.BACK, Vector2(0.42, 0.42)], ["disperso", Vector3(19.2, Y + 0.50, 16.09), Vector3.BACK, Vector2(0.42, 0.42)], ["avviso", Vector3(10.5, Y + 0.50, 4.085), Vector3.BACK, Vector2(0.44, 0.44)], ["disperso", Vector3(21.5, Y + 0.50, 4.085), Vector3.BACK, Vector2(0.42, 0.42)], ["raffica", Vector3(14.5, Y + 0.45, 4.085), Vector3.BACK, Vector2(0.8, 0.6)]])
	_segni([["solchi", Vector2(4.2, 8.6), Vector2(3.0, 1.4), 8, 0.8], ["solchi", Vector2(10.6, 7.6), Vector2(2.8, 1.3), 176, 0.8], ["solchi", Vector2(21.0, 8.2), Vector2(3.0, 1.4), -6, 0.8], ["solchi", Vector2(26.0, 8.6), Vector2(2.6, 1.3), 4, 0.7], ["solchi", Vector2(13.5, 10.2), Vector2(2.6, 1.3), 170, 0.7],
		["orme", Vector2(1.2, 5.6), Vector2(1.9, 0.9), 3, 0.9], ["orme", Vector2(1.5, 1.4), Vector2(1.9, 0.9), -86, 0.9], ["orme", Vector2(11.7, 2.4), Vector2(1.9, 0.9), -92, 0.95], ["orme", Vector2(10.4, 14.6), Vector2(1.9, 0.9), 88, 0.95], ["orme", Vector2(23.4, 1.6), Vector2(1.9, 0.9), -88, 0.95], ["orme", Vector2(26.6, 6.2), Vector2(1.8, 0.9), 182, 0.9],
		["sangue", Vector2(16.4, 9.5), Vector2(1.6, 1.2), 190, 0.95], ["scia", Vector2(15.4, 10.4), Vector2(2.4, 0.9), 60, 0.8], ["sangue", Vector2(11.5, 5.5), Vector2(1.4, 1.0), 40, 0.95], ["sangue", Vector2(7.4, 6.5), Vector2(1.3, 1.0), 250, 0.9], ["sangue", Vector2(21.5, 9.5), Vector2(1.4, 1.0), 10, 0.95], ["sangue", Vector2(6.6, 2.6), Vector2(1.3, 1.0), 90, 0.95], ["scia", Vector2(6.9, 3.8), Vector2(2.2, 0.8), 88, 0.75], ["sangue", Vector2(18.2, 14.4), Vector2(1.2, 0.9), 150, 0.9],
		["bossoli", Vector2(16.5, 7.5), Vector2(0.9, 0.9), 0, 1.0], ["bossoli", Vector2(21.4, 5.6), Vector2(0.9, 0.9), 70, 1.0], ["bossoli", Vector2(4.4, 7.4), Vector2(0.9, 0.9), 200, 1.0], ["olio", Vector2(11.4, 8.4), Vector2(1.5, 1.5), 20, 0.95], ["olio2", Vector2(21.4, 8.6), Vector2(1.3, 1.3), 90, 0.95], ["olio2", Vector2(24.6, 2.6), Vector2(1.2, 1.2), 10, 0.9],
		["vetri", Vector2(9.0, 3.6), Vector2(0.9, 0.9), 0, 1.0], ["vetri", Vector2(15.8, 3.6), Vector2(0.9, 0.9), 90, 1.0], ["vetri", Vector2(17.6, 12.4), Vector2(0.9, 0.9), 45, 1.0], ["vetri", Vector2(10.4, 5.5), Vector2(0.9, 0.9), 200, 1.0], ["stracci", Vector2(14.5, 14.4), Vector2(0.8, 0.8), 20, 1.0], ["telo", Vector2(18.5, 13.5), Vector2(0.9, 0.9), 70, 0.9], ["stracci", Vector2(16.6, 14.5), Vector2(0.7, 0.7), 200, 1.0], ["fogli", Vector2(16.4, 1.4), Vector2(0.8, 0.8), 30, 1.0], ["cartone", Vector2(19.4, 2.6), Vector2(0.9, 0.9), 60, 1.0], ["cartone", Vector2(12.5, 3.4), Vector2(0.9, 0.9), 12, 1.0]])


## L'insegna su due ferri sopra il muro, leggibile dai due lati. n: verso la strada.
func _insegna(cosa: String, c: Vector3, n: Vector3, larga: float, neon: Color) -> void:
	var alta := larga * 0.25; var l := Vector3.RIGHT; var o := c + Vector3(0, MURO + 0.14 + alta / 2, 0)
	for k in [-0.34, 0.34]: _asse(c + l * larga * k + Vector3(0, MURO, 0), o + l * larga * k, 0.04, 0.04, FERRO_A, 0.5, 0.6)
	_scatola(o, Vector3(larga + 0.06, alta + 0.05, 0.08), 0, NERO_A, 0.6, 0.4, 0.7); for v: Vector3 in [n, -n]: _al_muro(cosa, o + v * 0.041, v, Vector2(larga, alta), 1.0, 0.55 if neon != Color.BLACK else -1.0)
	if neon != Color.BLACK: for k in [-1, 1]: _asse(o + Vector3(-larga * 0.5, (alta / 2 + 0.045) * k, 0), o + Vector3(larga * 0.5, (alta / 2 + 0.045) * k, 0), 0.026, 0.026, neon, 0.3, 0.0, 5)


## La tenda a strisce sulla vetrina, con la balza sfrangiata.
func _tenda(x0: float, x1: float, z: float, verso: float, c: Color) -> void:
	var n := int((x1 - x0) / 0.25); var y := Y + MURO + 0.10
	for i in n:
		if _caso.randf() < 0.05: continue
		var x := x0 + 0.25 * (i + 0.5); var t := _tinta(c if i % 2 else TELA, 0.10); var a := Vector3(x, y, z + 0.06 * verso); var b := Vector3(x, y - 0.17, z + 0.42 * verso)
		var inizio := _vi.size()
		_asse(a, b, 0.246, 0.014, t, 0.95); _asse(b, b - Vector3(0, _caso.randf_range(0.05, 0.10), 0), 0.012, 0.24, t, 0.95)
		_mobile("tenda",b,inizio)
	_tubo(Vector3(x0, y - 0.17, z + 0.41 * verso), Vector3(x1, y - 0.17, z + 0.41 * verso), 0.013, FERRO_A)


func _negozi() -> void:
	_insegna("bar", Vector3(7.0, Y, 4.0), Vector3.BACK, 2.7, Color(1.0, 0.22, 0.12)); _insegna("ferramenta", Vector3(18.0, Y, 4.0), Vector3.BACK, 2.7, Color.BLACK); _insegna("lavanderia", Vector3(16.6, Y, 12.0), Vector3.FORWARD, 2.7, Color(0.32, 0.72, 1.0))
	_tenda(4.0, 6.0, 4.0, 1.0, Color(0.44, 0.08, 0.06)); _tenda(8.0, 10.0, 4.0, 1.0, Color(0.44, 0.08, 0.06)); _tenda(15.0, 17.0, 4.0, 1.0, Color(0.08, 0.24, 0.15)); _tenda(19.0, 21.0, 4.0, 1.0, Color(0.08, 0.24, 0.15)); _tenda(16.0, 19.0, 12.0, -1.0, Color(0.08, 0.18, 0.36))
	# il bar: lavagna, bottiglie sulla mensola, sgabelli lungo il banco, tovaglia
	_al_muro("lavagna", Vector3(8.5, Y + 0.50, 0.086), Vector3.BACK, Vector2(0.72, 0.72)); _appesi([["orologio", Vector3(7.6, Y + 0.64, 0.086), Vector3.BACK, Vector2(0.36, 0.36)], ["quadro1", Vector3(9.5, Y + 0.56, 0.086), Vector3.BACK, Vector2(0.42, 0.42)]])
	_asse(Vector3(5.1, Y + 0.62, 0.16), Vector3(7.2, Y + 0.62, 0.16), 0.15, 0.03, _tinta(LEGNO_A))
	for i in 15:
		var inizio := _vi.size()
		var h := _caso.randf_range(0.10, 0.16); var x := 5.18 + 0.137 * i; var c: Color = [Color(0.08, 0.22, 0.10), Color(0.34, 0.16, 0.05), Color(0.30, 0.34, 0.34), Color(0.36, 0.07, 0.05)][_caso.randi() % 4]; _tubo(Vector3(x, Y + 0.635, 0.16), Vector3(x, Y + 0.635 + h, 0.16), 0.026, c, 0.15, 0.1); _tubo(Vector3(x, Y + 0.63 + h, 0.16), Vector3(x, Y + 0.68 + h, 0.16), 0.010, c, 0.15, 0.1)
		_mobile("vetro",Vector3(x,Y+0.69,0.16),inizio)
	for d in [Vector2(5.10, 2.06), Vector2(5.92, 2.08), Vector2(6.92, 2.05)]: var o := Vector3(d.x, Y, d.y); _tubo(o, o + Vector3(0, 0.02, 0), 0.10, FERRO_A); _tubo(o, o + Vector3(0, 0.36, 0), 0.018, FERRO_A); _tubo(o + Vector3(0, 0.36, 0), o + Vector3(0, 0.40, 0), 0.10, Color(0.42, 0.08, 0.06), 0.7, 0.0)
	_a_terra("scacchi", Vector2(8.4, 2.3), Vector2(0.8, 0.8), 24); _a_terra("giornale", Vector2(7.4, 1.6), Vector2(0.44, 0.22), 70)
	# la ferramenta: barattoli di vernice rovesciati, assi appoggiate
	for i in 7: var o := Vector3(14.16 + 0.17 * (i % 3), Y, 2.86 + 0.18 * (i / 3)); _tubo(o, o + Vector3(0, 0.15, 0), 0.065, [Color(0.42, 0.10, 0.07), Color(0.12, 0.26, 0.42), Color(0.50, 0.42, 0.12)][i % 3], 0.4, 0.3); _tubo(o + Vector3(0, 0.15, 0), o + Vector3(0, 0.155, 0), 0.058, FERRO_A, 0.35, 0.8)
	for i in 5: _asse(Vector3(21.80 - 0.02 * i, Y, 2.05 - 0.14 * i), Vector3(21.90, Y + 0.98 + 0.05 * (i % 2), 2.02 - 0.14 * i), 0.09, 0.025, _tinta(LEGNO_A, 0.3), 0.9)
	# la lavanderia: cesti, detersivo e un filo di panni
	_panni(Vector3(12.09, Y + 0.88, 14.1), Vector3(12.09, Y + 0.88, 15.0), 3, 0.04)
	for d in [Vector2(13.12, 15.10), Vector2(18.10, 15.12)]: var o := Vector3(d.x, Y, d.y); _scatola(o + Vector3(0, 0.12, 0), Vector3(0.34, 0.24, 0.26), 12, Color(0.13, 0.30, 0.42), 0.7, 0.0, 0.7); for i in 4: _scatola(o + Vector3(_caso.randf_range(-0.08, 0.08), 0.25, _caso.randf_range(-0.06, 0.06)), Vector3(0.18, 0.07, 0.13), _caso.randf_range(0, 180), _tinta([TELA, Color(0.42, 0.14, 0.12)][i % 2]), 0.97, 0.0, 0.3)
	for i in 5: _scatola(Vector3(19.12 + 0.02 * (i % 2), Y + 0.09, 13.14 + 0.13 * i), Vector3(0.07, 0.18, 0.11), _caso.randf_range(-12, 12), [Color(0.10, 0.26, 0.48), Color(0.52, 0.24, 0.05)][i % 2], 0.6, 0.0, 0.5)


## La festa di paese: fili di lampadine e bandierine da un marciapiede all'altro.
func _festa() -> void:
	for d in [[Vector3(10.9, Y + 1.72, 4.0), Vector3(12.2, Y + 1.72, 12.0)], [Vector3(21.9, Y + 1.72, 4.0), Vector3(19.9, Y + 1.72, 12.0)]]:
		var a: Vector3 = d[0]; var b: Vector3 = d[1]; for p: Vector3 in [a, b]: _asse(Vector3(p.x, Y + 0.4, p.z), p + Vector3(0, 0.05, 0), 0.05, 0.05, _tinta(LEGNO_B))
		vento.filo(a,b,0.34,SCURO_P,0.009)
		for i in 20:
			if _caso.randf() < 0.18: continue
			var t := (i + 0.5) / 20.0; var c := _tinta([Color(0.50, 0.10, 0.08), Color(0.56, 0.44, 0.10), Color(0.10, 0.28, 0.46), TELA][i % 4], 0.12)
			vento.stoffa(a,b,0.34,t,0.20,0.20,c,true)



func _traffico() -> void:
	for i in 11: _a_terra("bianco", Vector2(20.55, 5.45 + 0.52 * i), Vector2(1.7, 0.27), 0, 0.75)   # le strisce davanti alla ferramenta
	for i in 4: _a_terra("bianco", Vector2(22.98 + 1.0 * i, 1.0), Vector2(1.9, 0.07), 90, 0.8)       # i posti del parcheggio
	for d in [Vector2(24.95, 9.08), Vector2(25.05, 8.06), Vector2(24.90, 6.93), Vector2(3.10, 9.10), Vector2(2.95, 8.03), Vector2(16.05, 9.95), Vector2(20.05, 10.02)]: _cono(Vector3(d.x, Y, d.y), _caso.randf() < 0.35)
	for d in [[Vector2(8.05, 6.93), 20], [Vector2(7.92, 5.95), -30], [Vector2(9.94, 6.06), 60], [Vector2(12.06, 9.92), 10], [Vector2(15.08, 6.95), -45], [Vector2(20.1, 6.08), 30], [Vector2(5.05, 6.92), 80], [Vector2(9.05, 10.95), 5]]: _valigia(d[0], d[1])
	# il cartello del supermercato e la transenna in fondo
	var p := Vector3(24.9, Y, 11.08); for k in [-0.72, 0.72]: _tubo(p + Vector3(k, 0, 0), p + Vector3(k, 1.62, 0), 0.03, FERRO_A)
	_scatola(p + Vector3(0, 1.36, 0.03), Vector3(1.94, 0.50, 0.03), 0, FERRO_A, 0.5, 0.5, 0.5); _al_muro("supermercato", p + Vector3(0, 1.36, 0.046), Vector3.BACK, Vector2(1.92, 0.48), 1.0, -1.0)
	var t := Vector3(1.0, Y, 10.92); for k in [-0.6, 0.6]: for s in [-0.12, 0.12]: _asse(t + Vector3(k, 0, s), t + Vector3(k, 0.62, 0), 0.04, 0.03, _tinta(LEGNO_A))
	_scatola(t + Vector3(0, 0.52, 0.03), Vector3(1.5, 0.36, 0.025), 0, TELA, 0.8, 0.0, 0.6); _al_muro("chiusa", t + Vector3(0, 0.52, 0.045), Vector3.BACK, Vector2(1.46, 0.365))
	# i sacchi della spazzatura nei vicoli
	for d in [Vector2(11.16, 0.5), Vector2(11.22, 0.92), Vector2(13.84, 2.85), Vector2(9.12, 13.3), Vector2(11.82, 13.1), Vector2(11.80, 12.6), Vector2(22.14, 1.9)]: for i in 2: var g := _caso.randf_range(0.22, 0.30); var o := Vector3(d.x + 0.08 * i, Y + g * 0.36, d.y + 0.14 * i); _scatola(o, Vector3(g, g * 0.75, g * 0.9), _caso.randf_range(0, 90), NERO_A, 0.35, 0.0, 0.2); _scatola(o + Vector3(0, g * 0.42, 0), Vector3(0.05, 0.07, 0.05), 30, NERO_A, 0.35, 0.0, 0.2)
	_edera(Vector3(11.10, Y + MURO, 0.3), Vector3.BACK, Vector3.RIGHT, 0.7, 0.8); _edera(Vector3(12.3, Y + MURO, 16.10), Vector3.RIGHT, Vector3.BACK, 1.3, 0.7); _edera(Vector3(18.4, Y + MURO, 16.10), Vector3.RIGHT, Vector3.BACK, 1.5, 0.75); _edera(Vector3(20.10, Y + MURO, 14.9), Vector3.BACK, Vector3.RIGHT, 0.9, 0.8)
	_panni(Vector3(11.1, Y + 1.30, 0.12), Vector3(13.9, Y + 1.30, 0.12), 7); for x in [11.1, 13.9]: _asse(Vector3(x, Y + 0.6, 0.12), Vector3(x, Y + 1.34, 0.12), 0.05, 0.05, _tinta(LEGNO_B))


## I due prati: aiuola coi fiori, la cancellata bassa sul bordo, foglie secche.
func _parco() -> void:
	for q in [[4.6, 8.8], [21.0, 22.6]]:
		var x: float = q[0]
		while x <= q[1]: _asse(Vector3(x, Y, 15.88), Vector3(x + _caso.randf_range(-0.02, 0.02), Y + 0.46, 15.88), 0.022, 0.022, Color(0.06, 0.09, 0.08), 0.5, 0.5); _scatola(Vector3(x, Y + 0.48, 15.88), Vector3(0.035, 0.05, 0.035), 45, Color(0.06, 0.09, 0.08), 0.5, 0.5, 0.4); x += 0.16
		for y in [0.10, 0.40]: _asse(Vector3(q[0], Y + y, 15.88), Vector3(q[1], Y + y, 15.88), 0.025, 0.025, Color(0.06, 0.09, 0.08), 0.5, 0.5)
	for i in 150: var p := Vector2(_caso.randf_range(0.2, 8.9) if i % 2 else _caso.randf_range(20.2, 27.8), _caso.randf_range(12.1, 15.8)); _scatola(Vector3(p.x, Y + 0.012, p.y), Vector3(0.06, 0.006, 0.04), _caso.randf_range(0, 180), _tinta([Color(0.34, 0.17, 0.05), Color(0.28, 0.21, 0.07), Color(0.22, 0.09, 0.05)][i % 3], 0.2), 0.95, 0.0, 0.0)

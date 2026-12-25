class_name MappaOspedale
extends Mappa
## Ospedale 24x16 (tavola di Nicholas LD-WAR-OSP05, 24/12/2026): padiglioni in rovina attorno a un cortile da campo. Regole dei piani: mappe/quota.gd.
## A corsie, B sale operatorie al primo piano, C corridoi vetrati, D atrio, E scale e ascensore, F cortile, G tunnel, H farmacia.
##
## Bilanciamento: girata di 180 gradi la pianta e uguale (_specchio). Qui sotto c'e la meta di sopra.

## 1 tunnel e cratere, 2 terra, 3 scale e macerie, 4 primo piano. T tenda, ambulanza e ascensore: stanno a terra, ma sono alti e non ci si vede oltre
const PIANTA := [
	"222222TT4444444422222222",
	"222222224444444422222222",
	"222222234444444432222222",
	"222222234444444432222222",
	"22222222TTT3322222222222",
	"22222222TTT2222222222222",
	"222222222222111112222222",
	"222222222221122222222222"]
const TUNNEL := 1
const TERRA := 2
const SU := 4
const ALTI := {"T": 4}

var alti: Array[Vector2i] = []       # caselle con la quota solo per la vista: il pavimento sta a TERRA


func _init() -> void:
	nome = "Ospedale"; stipiti = Color(0.40, 0.46, 0.45); dimensione = Vector2i(24, 16); lastra = 4; base = TERRA
	partenze = [[Vector2i(3, 6), Vector2i(2, 9), Vector2i(1, 5), Vector2i(3, 10), Vector2i(1, 10), Vector2i(0, 6)], []]
	for c: Vector2i in partenze[0]: partenze[1].append(_specchio(c))
	for c in [Vector2i(5, 0), Vector2i(23, 0), Vector2i(16, 0), Vector2i(13, 0), Vector2i(7, 8)]: casse_carte.append_array([c, _specchio(c)])
	pattuglia = [[Vector2i(7, 6), Vector2i(11, 6), Vector2i(16, 5), Vector2i(20, 8)], [Vector2i(16, 9), Vector2i(12, 9), Vector2i(7, 10), Vector2i(3, 7)]]
	giri = [[[Vector2i(6, 3), Vector2i(8, 3), Vector2i(13, 3), Vector2i(17, 3)], [Vector2i(6, 9), Vector2i(10, 9), Vector2i(12, 7), Vector2i(16, 6)], [Vector2i(6, 12), Vector2i(8, 12), Vector2i(13, 12), Vector2i(17, 12)]], []]
	for k in giri[0]: giri[1].append(k.map(_specchio))


func _specchio(c: Vector2i) -> Vector2i: return dimensione - Vector2i.ONE - c


func build_rules() -> void:
	super(); alture = board.quote.duplicate()
	for c in alti: alture[c] = TERRA


## come: muro, porta, vetro (muretto con la vetrata: si vede e si spara, non si passa)
func _due(a: Vector2i, b: Vector2i, come := "muro") -> void:
	for p in [[a, b], [_specchio(a), _specchio(b)]]:
		if come == "porta": doors.append(p)
		elif come == "vetro": board.add_feritoia(p[0], p[1]); fessure.append(p + [Vector2(0.34, 0.86)])
		else: board.add_wall(p[0], p[1]); walls.append(p)


const SEGNI := {"#": "muro", "P": "porta", "V": "vetro"}

func _riga(y: int, x0: int, come: String) -> void:   # tra la riga y e la y+1, da x0 in la. Il punto: niente
	for i in come.length(): if come[i] != ".": _due(Vector2i(x0 + i, y), Vector2i(x0 + i, y + 1), SEGNI[come[i]])


func _colonna(x: int, y0: int, come: String) -> void:   # tra la colonna x e la x+1, da y0 in giu
	for i in come.length(): if come[i] != ".": _due(Vector2i(x, y0 + i), Vector2i(x + 1, y0 + i), SEGNI[come[i]])


func _layout() -> void:
	board.suolo = TERRA; board.quote.clear(); board.ponti.clear(); board.muri_su.clear(); fessure.clear(); alti.clear()
	for y in PIANTA.size(): for x in dimensione.x:
		var s: String = PIANTA[y][x]
		for c: Vector2i in [Vector2i(x, y), _specchio(Vector2i(x, y))]:
			board.quote[c] = ALTI.get(s, int(s))
			if all_aperto(Vector3(x + 0.5, 0, y + 0.5)): board.pioggia[c] = true
			if ALTI.has(s): alti.append(c)
	for x in dimensione.x: _due(Vector2i(x, -1), Vector2i(x, 0))
	for y in dimensione.y / 2: _due(Vector2i(-1, y), Vector2i(0, y)); _due(Vector2i(dimensione.x - 1, y), Vector2i(dimensione.x, y))
	_colonna(5, 0, "###P#"); _colonna(17, 0, "###P#")             # la corsia e la terapia intensiva verso le scale
	_riga(4, 0, "#P###PP"); _riga(4, 17, "PP##P##")               # e verso l'atrio
	_riga(4, 7, "V"); _riga(4, 16, "V"); _colonna(7, 4, "#"); _colonna(15, 4, "#")   # gli angoli del cortile
	_colonna(4, 5, "P##P##"); _colonna(6, 5, "VPVV.P")            # l'atrio, il corridoio vetrato
	_colonna(7, 0, "##P")                                         # le sale operatorie: verso le scale, tra loro, verso il ballatoio. A est la parete e venuta giu
	for w in [[Vector2i(7, 1), Vector2i(8, 1)]]: board.muri_su[board._edge(w[0], w[1])] = true; board.muri_su[board._edge(_specchio(w[0]), _specchio(w[1]))] = true
	_colonna(11, 0, "##P"); _riga(2, 8, "VPVVVVPV")
	_riga(1, 7, "#"); _riga(1, 16, "#")                           # i fianchi delle scale
	for x in range(7, 11): for d in [Vector2i.UP, Vector2i.DOWN]: var c := Vector2i(x, 9); board.add_salto(c, c + d); board.add_salto(_specchio(c), _specchio(c + d))   # dal tunnel si esce dalle scale o dal cratere
	board.chiudi_salti()


func _props() -> Array:
	# modello, caselle, rotazione, modello e rotazione dall'altra parte. Se da una parte si rompe, si deve rompere anche dall'altra
	var l := [
		["p_cassa_armi_m", [Vector2i(5, 0)], 5, "p_cassa_armi_m", -6], ["p_cassa_armi_m", [Vector2i(23, 0)], -4, "p_cassa_armi_m", 6], ["p_cassa_armi_m", [Vector2i(16, 0)], 5, "p_cassa_armi_m", -6], ["p_cassa_armi_m", [Vector2i(13, 0)], -5, "p_cassa_armi_m", 4], ["p_cassa_armi_m", [Vector2i(7, 8)], 5, "p_cassa_armi_m", -6],
		# corsia e farmacia
		["p_letto_m", [Vector2i(0, 0), Vector2i(0, 1)], 0, "p_farmaci_m", 0], ["p_letto_m", [Vector2i(2, 0), Vector2i(2, 1)], 0, "p_farmaci_m", 0], ["p_letto_m", [Vector2i(4, 0), Vector2i(4, 1)], 0, "p_farmaci_m", 0],
		["p_letto_giu_m", [Vector2i(2, 3), Vector2i(3, 3)], 0, "p_banco_farmacia_m", 0], ["p_armadio_m", [Vector2i(0, 3)], 90, "p_armadio_m", -90],
		# terapia intensiva e seconda corsia
		["p_letto_m", [Vector2i(22, 1), Vector2i(23, 1)], -90, "p_letto_m", 90], ["p_letto_m", [Vector2i(22, 3), Vector2i(23, 3)], -90, "p_letto_m", 90], ["p_monitor_m", [Vector2i(20, 1)], 0, "p_armadio_m", 0], ["p_letto_giu_m", [Vector2i(19, 3), Vector2i(20, 3)], 0, "p_letto_giu_m", 180],
		# atrio e triage
		["p_accettazione_m", [Vector2i(2, 7), Vector2i(2, 8)], 0, "p_accettazione_m", 180], ["p_pilastro_m", [Vector2i(2, 5)], 0, "p_pilastro_m", 0], ["p_pilastro_m", [Vector2i(2, 10)], 0, "p_pilastro_m", 0], ["p_sedie_m", [Vector2i(0, 7), Vector2i(0, 8)], 90, "p_sedie_m", -90], ["p_vaso_m", [Vector2i(0, 10)], 40, "p_distributore_m", -90],
		# corridoi vetrati
		["p_barella_m", [Vector2i(5, 6), Vector2i(5, 7)], 0, "p_barella_m", 180], ["p_sacchi_m", [Vector2i(6, 8)], 90, "p_sacchi_m", 90],
		# sale operatorie
		["p_operatorio_m", [Vector2i(9, 1), Vector2i(10, 1)], 0, "p_operatorio_m", 180], ["p_operatorio_m", [Vector2i(13, 1), Vector2i(14, 1)], 0, "p_operatorio_m", 180], ["p_armadio_m", [Vector2i(8, 0)], 0, "p_armadio_m", 180], ["p_monitor_m", [Vector2i(14, 0)], 0, "p_monitor_m", 180],
		# cortile da campo
		["p_tenda_m", [Vector2i(8, 4), Vector2i(9, 4), Vector2i(10, 4), Vector2i(8, 5), Vector2i(9, 5), Vector2i(10, 5)], 0, "p_ambulanza_m", 0],
		["p_generatore_m", [Vector2i(13, 4)], 30, "p_generatore_m", 200], ["p_cassa_m", [Vector2i(15, 4)], 5, "p_cassa_m", -7],
		["p_sacchi_m", [Vector2i(9, 7)], 0, "p_sacchi_m", 0], ["p_sacchi_m", [Vector2i(10, 7)], 0, "p_sacchi_m", 0], ["p_barile_m", [Vector2i(7, 5)], 0, "p_barile_m", 0]]
	var out := []
	for p in l:
		for lato in 2:
			var celle: Array = p[1] if lato == 0 else p[1].map(_specchio); var n: String = p[0] if lato == 0 else p[3]; var centro := Vector3.ZERO; var o := {celle = celle, nome = n, colpi = 0}
			for q: Vector2i in celle:
				board.add_crate(q, n); centro += Vector3(q.x + 0.5, (TERRA if q in alti else board.quota(q)) * Quota.MEZZO, q.y + 0.5)
				if Ripari.PEZZO.has(n): board.rompibili[q] = o
			out.append([n, centro / celle.size(), p[2] if lato == 0 else p[4], celle])
	for c in alti: board.add_crate(c, "terra" if not board.is_crate(c) else "")
	return out


# --- vista

## Che cosa c'e in ogni casella: la tinta di pavimenti e pareti (ospedale.gdshader), il nome in partita, il rumore dei passi.
enum Z {CORTILE, CORSIA, INTENSIVA, OPERATORIA, CORRIDOIO, ATRIO, SOCCORSO, FARMACIA, BALLATOIO, LOBBY, TUNNEL, MACERIE}
const STANZE := [[Rect2i(0, 0, 6, 5), Z.CORSIA], [Rect2i(18, 0, 6, 5), Z.INTENSIVA], [Rect2i(0, 5, 5, 6), Z.ATRIO], [Rect2i(5, 5, 2, 6), Z.CORRIDOIO], [Rect2i(6, 0, 2, 5), Z.LOBBY], [Rect2i(16, 0, 2, 5), Z.LOBBY], [Rect2i(8, 0, 8, 3), Z.OPERATORIA], [Rect2i(8, 3, 8, 1), Z.BALLATOIO],
	[Rect2i(18, 11, 6, 5), Z.FARMACIA], [Rect2i(0, 11, 6, 5), Z.CORSIA], [Rect2i(19, 5, 5, 6), Z.SOCCORSO], [Rect2i(17, 5, 2, 6), Z.CORRIDOIO], [Rect2i(16, 11, 2, 5), Z.LOBBY], [Rect2i(6, 11, 2, 5), Z.LOBBY], [Rect2i(8, 13, 8, 3), Z.OPERATORIA], [Rect2i(8, 12, 8, 1), Z.BALLATOIO]]
const NOMI := ["IN CORTILE", "IN CORSIA", "IN TERAPIA INTENSIVA", "IN SALA OPERATORIA", "NEL CORRIDOIO", "NELL'ATRIO", "AL PRONTO SOCCORSO", "IN FARMACIA", "SUL BALLATOIO", "NEL VANO SCALE", "NEL TUNNEL", "SULLE MACERIE"]
const FRANE := [[[Vector2i(16, 2), Vector2i(16, 3)], Vector2i.LEFT], [[Vector2i(11, 4), Vector2i(12, 4)], Vector2i.UP]]
const SCALE := [Vector2i(7, 2), Vector2i(7, 3)]

var gradinate: Array[Vector2i] = []
var frane: Array = []                # [caselle, verso in cui salgono]
var muratura: MuraturaOspedale


func _zona(c: Vector2i) -> int:
	if livello(c) == TUNNEL: return Z.TUNNEL if _coperto(c) else Z.CORTILE
	if livello(c) == 3 and c not in gradinate: return Z.MACERIE
	for s in STANZE: if s[0].has_point(c): return s[1]
	return Z.CORTILE


func dove(c: Vector2i) -> String:
	if c in gradinate: return "SULLE SCALE"
	return "NEL CRATERE" if livello(c) == TUNNEL and _zona(c) == Z.CORTILE else NOMI[_zona(c)]


## Dei due bracci del tunnel e del cratere in mezzo: i bracci hanno il soffitto.
static func _coperto(c: Vector2i) -> bool: return c.x in range(7, 11) or c.x in range(13, 17)
static func _segno(c: Vector2i) -> String: var s := c if c.y < 8 else Vector2i(23, 15) - c; return PIANTA[s.y][s.x]


## Fuori, sotto la pioggia: lo chiede l'eco degli spari.
static func all_aperto(p: Vector3) -> bool:
	var c := Vector2i(clampi(floori(p.x), 0, 23), clampi(floori(p.z), 0, 15)); return not STANZE.any(func(s: Array) -> bool: return s[0].has_point(c)) and not (_segno(c) == "1" and _coperto(c))


## Su cosa si cammina: lo chiede l'audio dei passi.
static func superficie(p: Vector3) -> String:
	var c := Vector2i(clampi(floori(p.x), 0, 23), clampi(floori(p.z), 0, 15)); var caso := absi(c.x * 7 + c.y * 13) % 10; var segno := _segno(c)
	if segno == "3": return "cemento" if c in SCALE or Vector2i(23, 15) - c in SCALE else "detriti"
	if segno == "1" and not _coperto(c): return "terra" if caso < 7 else "detriti"
	if all_aperto(p): return "asfalto" if caso < 7 else "ghiaia"
	return "vetro" if caso < 4 and (Rect2i(5, 5, 2, 6).has_point(c) or Rect2i(17, 5, 2, 6).has_point(c)) else "cemento"   # nei corridoi si calpestano i vetri rotti


## Da che parte sale una scala o una frana.
func sale(c: Vector2i) -> Vector2i:
	for d in Board.DIRS: if livello(c + d) == SU and livello(c - d) == TERRA: return d
	return Vector2i.ZERO


func suolo(p: Vector3) -> float: return at(Vector2i(floori(p.x), floori(p.z))).y


func cordolo(_c: Vector2i, _d: Vector2i) -> float: return 0.07


func _arch(w: bool) -> ShaderMaterial: var m := super(w); m.shader = preload("res://mappe/ospedale.gdshader"); m.set_shader_parameter("rumore", preload("res://effetti/texture/ospedale_rumore.png")); return m


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	for y in dimensione.y: for x in dimensione.x: var c := Vector2i(x, y); img.set_pixel(x, y, Color8(_zona(c), marks.get(c, 0), 0, livello(c) * 40))
	return img


func build_view() -> void:
	gradinate.clear(); frane.clear()
	for c in SCALE: gradinate.append(c); gradinate.append(_specchio(c))
	for f in FRANE: frane.append(f); frane.append([f[0].map(_specchio), -f[1]])
	_fog_now.resize(dimensione.x * dimensione.y); _fog_goal.resize(dimensione.x * dimensione.y)
	fog_tex = ImageTexture.create_from_image(_fog_image()); cell_tex = ImageTexture.create_from_image(_cell_image({}))
	floor_mat = _arch(false); wall_mat = floor_mat
	muratura = MuraturaOspedale.new(); muratura.costruisci(self); _build_base()
	var m := make_material(BLUE)
	for q in [["p_ascensore_m", Vector2i(7, 0), 0], ["p_ascensore_m", Vector2i(17, 15), 180]]: put(q[0], at(q[1]) - Vector3(0.5, 0, 0), q[2], m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # la rete farebbe ombre a denti
	var chiaro := make_material(BLUE); chiaro.set_shader_parameter("fog_on", 0.0)   # le stanze sotto le sale operatorie, nel taglio: non dicono niente a nessuno, si vedono sempre
	for q in [["p_caldaia_m", 9.36], ["p_obitorio_m", 11.98], ["p_deposito_m", 14.62]]: put(q[0], Vector3(q[1], TERRA * Quota.MEZZO, 15.50), 0, chiaro)
	for p in _props():
		var n := put(p[0], p[1], p[2], m)
		if p[0] == "p_barile_m": barili_vista[Vector2i(floori(p[1].x), floori(p[1].z))] = n
	_lights()


## Notte di pioggia: luna fredda da fuori e una luce per ogni reparto. [dove, tinta, forza, raggio, tinta e forza della stanza gemella dall'altra parte].
func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.011, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.48, 0.58, 0.74); e.ambient_light_energy = 0.44
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.30; e.glow_enabled = true; e.glow_intensity = 0.50; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-50, 40, 0); s.light_color = Color(0.60, 0.76, 1.0); s.light_energy = 0.80; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.shadow_blur = 1.2; add_child(s)
	var g := TERRA * Quota.MEZZO; var p := SU * Quota.MEZZO; var sala := Color(0.90, 0.98, 1.0)
	for l in [[Vector3(3, g + 1.9, 2.3), Color(0.80, 1.0, 0.80), 1.35, 4.4, Color(0.92, 1.0, 0.93), 1.45],          # corsia A, farmacia
			[Vector3(21, g + 1.9, 2.3), Color(0.60, 0.82, 1.0), 1.35, 4.4, Color(1.0, 0.90, 0.66), 1.05],              # terapia intensiva, corsia B
			[Vector3(2.4, g + 2.0, 8), Color(1.0, 0.74, 0.46), 1.65, 4.6, Color(1.0, 0.92, 0.82), 1.45],               # atrio, pronto soccorso
			[Vector3(6, g + 1.7, 7.5), Color(0.78, 1.0, 0.86), 1.1, 3.6, Color(0.78, 1.0, 0.86), 1.1],                 # corridoi
			[Vector3(10, p + 1.5, 1.5), sala, 1.35, 3.4, sala, 1.25], [Vector3(14, p + 1.5, 1.5), sala, 1.20, 3.4, sala, 1.35],   # sale operatorie
			[Vector3(6.8, g + 1.6, 1.6), Color(1.0, 0.22, 0.12), 1.3, 3.4, Color(1.0, 0.22, 0.12), 1.3],               # scale: emergenza
			[Vector3(9.5, g + 1.3, 6.4), Color(1.0, 0.68, 0.36), 1.75, 4.0, Color(1.0, 0.68, 0.36), 1.75], [Vector3(8.6, 1.35, 9.5), Color(1.0, 0.58, 0.22), 1.0, 2.6, Color(1.0, 0.58, 0.22), 1.0]]:   # cortile e tunnel
		_omni(l[0], l[1], l[2], l[3]); _omni(Vector3(dimensione.x - l[0].x, l[0].y, dimensione.y - l[0].z), l[4], l[5], l[3])

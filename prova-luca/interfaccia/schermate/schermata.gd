class_name SchermataModalita
extends Control
## Una schermata del menu: pannello di metallo in rilievo con la scena viva nella finestra, tasti che si accendono e si premono, luce che segue il mouse
## (Nicholas, 25/12/2026: "spettacolare come la radio"). Le immagini, gia divise per lampada, le fa strumenti/schermate_menu.py; qui si accendono.
## I tasti sono bottoni veri e invisibili sopra quelli disegnati: mouse, frecce e Invio. Chi li riempie e menu_schermate.gd.
## Misure in pixel di uno schermo 1920x1080: k le porta a quello vero.

const QUADRO := Rect2(675, 30, 1215, 1000)       # che pezzo di schermo coprono le immagini
const TELA := Vector2(1295, 1080)                # un po di aria intorno, per l'inclinazione
const CENTRO := Vector2(1282.5, 530)
const LONTANO := 2600.0
const AMB := Color(1, 0.27, 0.008)
const CREMA := Color(0.96, 0.89, 0.74)
const GRIGIA := Color(0.80, 0.77, 0.68)
const ARANCIO := Color(1.0, 0.70, 0.30)
const VIOLA := Color(0.58, 0.16, 1)
const RILIEVO_TASTO := 40.0                      # di quanto sporgono, in pixel
const IMMAGINI := "res://interfaccia/schermate/immagini/%s_%s.webp"

## tasti: rettangolo e colore della lampada. lati: le due luci della scena. scritte: [carattere T o P, testo, x, y del centro, altezza maiuscole, colore, -1 a sinistra 0 al centro, largo al massimo]
const DATI := {
	"gioca4": {tasti = [[Rect2(742, 210, 516, 308), AMB], [Rect2(1302, 210, 516, 308), Color(0.35, 1, 0.10)], [Rect2(742, 556, 516, 308), Color(0.05, 0.52, 1)], [Rect2(1302, 556, 516, 308), Color(1, 0.25, 0.03)]],
		indietro = Rect2(782, 906, 250, 62), vano = Rect2(742, 210, 1076, 654), scritte = [["P", "SCEGLI LA MODALITÀ", 1280, 176, 14, ARANCIO, 0, 700]]},
	"gioca5": {tasti = [[Rect2(742, 210, 516, 308), AMB], [Rect2(1302, 210, 516, 308), Color(0.35, 1, 0.10)], [Rect2(742, 556, 336, 308), Color(0.05, 0.52, 1)], [Rect2(1112, 556, 336, 308), Color(1, 0.25, 0.03)], [Rect2(1482, 556, 336, 308), Color(0.10, 1, 0.55)]],
		indietro = Rect2(782, 906, 250, 62), vano = Rect2(742, 210, 1076, 654), scritte = [["P", "SCEGLI LA MODALITÀ", 1280, 176, 14, ARANCIO, 0, 700]]},
	"gioca6": {tasti = [[Rect2(742, 210, 336, 308), AMB], [Rect2(1112, 210, 336, 308), Color(0.35, 1, 0.10)], [Rect2(1482, 210, 336, 308), Color(1, 0.80, 0.08)], [Rect2(742, 556, 336, 308), Color(0.05, 0.52, 1)], [Rect2(1112, 556, 336, 308), Color(1, 0.25, 0.03)], [Rect2(1482, 556, 336, 308), Color(0.10, 1, 0.55)]],
		indietro = Rect2(782, 906, 250, 62), vano = Rect2(742, 210, 1076, 654), scritte = [["P", "SCEGLI LA MODALITÀ", 1280, 176, 14, ARANCIO, 0, 700]]},
	"gioca7": {tasti = [[Rect2(742, 210, 336, 308), AMB], [Rect2(1112, 210, 336, 308), Color(0.35, 1, 0.10)], [Rect2(1482, 210, 336, 308), Color(1, 0.80, 0.08)], [Rect2(742, 556, 244, 308), Color(0.05, 0.52, 1)], [Rect2(1019, 556, 244, 308), Color(1, 0.25, 0.03)], [Rect2(1297, 556, 244, 308), Color(0.10, 1, 0.55)], [Rect2(1574, 556, 244, 308), VIOLA]],
		indietro = Rect2(782, 906, 250, 62), vano = Rect2(742, 210, 1076, 654), scritte = [["P", "SCEGLI LA MODALITÀ", 1280, 176, 14, ARANCIO, 0, 700]]},
	"deathmatch": {tasti = [[Rect2(742, 584, 1076, 92), AMB], [Rect2(742, 706, 526, 92), AMB], [Rect2(1292, 706, 526, 92), AMB]], indietro = Rect2(1534, 838, 284, 112), vano = Rect2(742, 212, 1076, 330), lati = [Color(0.06, 0.28, 1), Color(1, 0.05, 0.03)],
		scritte = [["P", "ELIMINA LA SQUADRA NEMICA", 1280, 183, 14, ARANCIO, 0, 320], ["T", "LA TUA SQUADRA", 880, 507, 15, Color(0.46, 0.69, 1.0), 0, 216], ["T", "SQUADRA NEMICA", 1680, 507, 15, Color(1.0, 0.42, 0.32), 0, 216],
			["P", "DOPO SCEGLI", 772, 862, 11, GRIGIA, -1, 300], ["T", "MAPPA", 828, 908, 19, CREMA, -1, 165], ["T", "AVVERSARIO", 1064, 908, 19, CREMA, -1, 165], ["T", "SQUADRA", 1300, 908, 19, CREMA, -1, 165]]},
	"zombie": {tasti = [[Rect2(742, 772, 1076, 108), Color(1, 0.16, 0.04)]], indietro = Rect2(776, 906, 212, 62), vano = Rect2(742, 196, 1076, 440), lati = [Color(0.20, 1, 0.06), Color(1, 0.06, 0.03)], targhe = 664},
	"coop": {immagine = "cooperativa", tasti = [[Rect2(742, 610, 1076, 92), AMB], [Rect2(742, 732, 526, 92), AMB], [Rect2(1292, 732, 526, 92), AMB]], indietro = Rect2(1534, 858, 284, 96), vano = Rect2(742, 196, 1076, 372), lati = [Color(0.05, 0.52, 1), Color(1, 0.36, 0.03)],
		scritte = [["P", "IN DUE O IN TRE, STESSA SQUADRA, CONTRO IL COMPUTER", 1280, 166, 14, Color(0.56, 0.86, 1.0), 0, 900], ["T", "A CHI TOCCA", 776, 906, 17, CREMA, -1, 190]]},
	"incursione": {tasti = [[Rect2(742, 696, 1076, 104), AMB]], indietro = Rect2(782, 922, 250, 60), vano = Rect2(832, 204, 896, 372), lati = [Color(1, 0.32, 0.04), Color(1, 0.08, 0.03)], targhe = 830,
		scritte = [["P", "QUATTRO OPERATORI  ·  DUE STANZE  ·  UNA PORTA DA SFONDARE", 1280, 151, 13, ARANCIO, 0, 900]]},
	"aiuto": {tasti = [[Rect2(742, 206, 340, 108), AMB], [Rect2(742, 334, 340, 108), AMB], [Rect2(742, 462, 340, 108), AMB], [Rect2(742, 590, 340, 108), AMB], [Rect2(742, 718, 340, 108), AMB]], indietro = Rect2(782, 884, 250, 62), vano = Rect2(1130, 206, 688, 620)},
	"opzioni": {tasti = [[Rect2(742, 206, 1076, 96), AMB], [Rect2(742, 672, 526, 100), AMB], [Rect2(1292, 672, 526, 100), AMB]], indietro = Rect2(1534, 822, 284, 112), vano = Rect2(), lati = [AMB, Color(0.35, 1, 0.10)]},
	"crediti": {tasti = [], indietro = Rect2(782, 906, 250, 62), vano = Rect2(742, 202, 1076, 500), lati = [Color(1, 0.45, 0.12), Color(0.10, 0.35, 1)]},
	"estrazione": {tasti = [[Rect2(742, 700, 1076, 104), Color(0.14, 1, 0.50)]], indietro = Rect2(782, 924, 250, 60), vano = Rect2(802, 204, 956, 392), lati = [Color(0.10, 1, 0.55), Color(1, 0.55, 0.12)], targhe = 832,
		scritte = [["P", "UFFICI DI NOTTE  ·  SI ENTRA, SI FRUGA, SI TROVA LA CHIAVE, SI ESCE", 1280, 153, 13, Color(0.62, 1.0, 0.84), 0, 900]]},
	"bottino": {tasti = [[Rect2(742, 700, 1076, 104), VIOLA]], indietro = Rect2(782, 924, 250, 60), vano = Rect2(802, 204, 956, 392), lati = [Color(0.45, 1, 0.20), Color(1, 0.55, 0.12)], targhe = 832,
		scritte = [["P", "SI ENTRA, SI APRE LA CASSAFORTE, SI ESCE COI SACCHI", 1280, 153, 13, Color(0.86, 0.72, 1.0), 0, 900]]},
}
## Le tre targhe: titolo e spiegazione. I numeri delle regole arrivano dalle regole.
static func targhe(tema: String) -> Array:
	match tema:
		"zombie": return [["%d ORDE" % Ondate.QUANTE, "una più dura dell'altra"], ["UNA VIA D'USCITA", "si apre dopo l'ultima"], ["SOLO LA PISTOLA", "il resto si trova frugando"]]
		"incursione": return [["4 OPERATORI", "tutti con fumogeno e granate"], ["2 STANZE", "una vostra, una loro"], ["1 PORTA", "come entrate decide la partita"]]
		"estrazione": return [["1 CHIAVE", "va trovata frugando"], ["4 USCITE", "ne basta una"], ["CHI ESCE TIENE TUTTO", "chi resta perde quello che ha"]]
		"bottino": return [["3 COLPI", "ognuno apre il prossimo"], ["MERCATO NERO", "potenziamenti che restano"], ["I SOLDI RESTANO", "chi cade perde sacco e roba"]]
	return []
## Come si chiama sul pannello un tasto di menu.gd. Uno nuovo, che qui non c'e, si legge col suo nome.
const NOMI := {
	"DeathMatch vs CPU": ["CONTRO IL COMPUTER", "Cinque squadre nemiche, dalla più facile alla più dura"], "DeathMatch Online · CREA STANZA": ["CREA STANZA", "Online: dai il codice a un amico"], "DeathMatch Online · UNISCITI": ["UNISCITI", "Online: hai già un codice"],
	"DeathMatch Locale in tre": ["STESSO COMPUTER", "Uno con una squadra intera, contro due che si dividono l'altra"], "DeathMatch Locale in quattro": ["STESSO COMPUTER", "Due contro due: due operatori a testa, il quinto al computer"],
	"Cooperativa Locale in tre": ["STESSO COMPUTER", "Un mouse in tre: sei operatori, due a testa, niente computer"],
	"Cooperativa Locale": ["STESSO COMPUTER", "Un mouse in due: due operatori a testa, il quinto al computer"], "Cooperativa Online · CREA STANZA": ["CREA STANZA", "Online: dai il codice a un amico"], "Cooperativa Online · UNISCITI": ["UNISCITI", "Online: hai già un codice"],
	"zombie/Scegli la squadra": ["SCEGLI LA SQUADRA", "Poi scegliete la mappa  ·  gli spari chiamano i morti, il coltello no"], "Scegli la squadra": ["SCEGLI LA SQUADRA", "Contro il computer"],
	"Incursione · in preparazione": ["IN PREPARAZIONE", "La stiamo costruendo: si gioca presto"], "Prepara la spedizione": ["PREPARA LA SPEDIZIONE", "Scegli chi va e cosa porta: chi non torna perde tutto"],
	"DeathMatch": ["DEATHMATCH", "Cinque contro cinque"], "Sopravvivenza zombie": ["SOPRAVVIVENZA ZOMBIE", "Dieci orde, una via di fuga"], "Difendi o Muori": ["DIFENDI O MUORI", "Costruisci, poi resisti"], "Cooperativa": ["COOPERATIVA", "In due, insieme"], "Incursione": ["INCURSIONE", "Sfonda la porta"], "Estrazione": ["ESTRAZIONE", "Fruga ed esci"], "Bottino": ["BOTTINO", "Rapine e soldi"],
	"Entra nel covo": ["ENTRA NEL COVO", "Scegli il colpo, vesti la squadra, spendi i soldi"],
}
const TEMA_DI := {"DeathMatch": "deathmatch", "Sopravvivenza zombie": "zombie", "Difendi o Muori": "difendi", "Cooperativa": "coop", "Incursione": "incursione", "Estrazione": "estrazione", "Bottino": "bottino"}

## Ogni tasto ha la sua voce quando si preme: [suono, volume]. Gli altri fanno lo scatto della radio.
const SUONI := {
	"DeathMatch": ["mat_cassa_ferro", -9.0], "Sopravvivenza zombie": ["mat_lamiera_2", -9.0], "Cooperativa": ["equipaggiamento", -7.0], "Incursione": ["mat_cassa_gancio_1", -5.0], "Estrazione": ["mat_cassa_gancio_2", -5.0], "Bottino": ["banca_sacco", -8.0], "Entra nel covo": ["banca_sacco", -7.0],
	"DeathMatch vs CPU": ["mat_cassa_ferro", -8.0], "Cooperativa Locale": ["equipaggiamento", -6.0], "Scegli la squadra": ["mat_cassa_ferro", -8.0], "Prepara la spedizione": ["equipaggiamento", -6.0],
	"DeathMatch Online · CREA STANZA": ["radio_statica", -12.0], "Cooperativa Online · CREA STANZA": ["radio_statica", -12.0], "DeathMatch Online · UNISCITI": ["radio_statica", -12.0], "Cooperativa Online · UNISCITI": ["radio_statica", -12.0],
}

signal indietro
var tema := ""
var nome := ""                         # quale disegno: come il tema, ma GIOCA ne ha due
var bottoni: Array[Button] = []        # nell'ordine del menu; INDIETRO per ultimo
var viva := ScenaViva.new()
var teste: Teste                       # quanti siete, in cima alla finestra
var acceso := 0
var _d := {}
var _voci: Array = []                  # [testo del menu, spento]
var _canale: PackedInt32Array = []     # che lampada accende ogni bottone
var _fuoco: PackedFloat32Array = []
var _giu: PackedFloat32Array = []
var _mat := ShaderMaterial.new()
var _tela := ColorRect.new()
var _buio := TextureRect.new()
var _foglio := SubViewport.new()
var _scritte := Control.new()
var _base := Basis.IDENTITY
var _k := 1.0
var _mezzo := Vector2.ZERO
var _giro := Vector2.ZERO
var _lume := Vector2.ZERO
var _entra := 0.0
var _t := 0.0
var _conto := 10
var _scoppiato := false
var _sfarfalla := [0.0, 0.0]


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


## Che disegno serve per questi tasti; vuoto se non ce n'e uno giusto (allora resta il pannello di prima).
static func disegno(quale: String, quanti: int) -> String:
	var n := "gioca%d" % quanti if quale == "gioca" else quale
	return n if DATI.has(n) and DATI[n].tasti.size() == quanti else ""


static func file(n: String) -> Array: var q: String = DATI[n].get("immagine", n); return ["base", "rilievo", "luci1", "luci2"].map(func(p: String) -> String: return IMMAGINI % [q, p])
## Si caricano mentre il mouse e gia sul riquadro: quando si preme sono pronte.
static func scalda(n: String) -> void: if DATI.has(n): for f: String in file(n): if not ResourceLoader.has_cached(f): ResourceLoader.load_threaded_request(f)


static func _prendi(f: String) -> Texture2D:
	return ResourceLoader.load_threaded_get(f) if ResourceLoader.load_threaded_get_status(f) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED] else load(f)


## voci: [testo, funzione, spento] nell'ordine dei tasti. mappa: per i materiali dei soldati.
func prepara(quale: String, voci: Array, mappa: Mappa) -> void:
	tema = quale; nome = disegno(quale, voci.size()); _d = DATI[nome]; _voci = voci; mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var g := Gradient.new(); g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.004, 0.006, 0.010, 0.70), Color(0.004, 0.006, 0.010, 0.74)]); g.offsets = PackedFloat32Array([0.0, 0.10, 1.0]); var gt := GradientTexture2D.new(); gt.gradient = g; _buio.texture = gt; _buio.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _buio.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_buio)
	_foglio.transparent_bg = true; _foglio.disable_3d = true; _foglio.render_target_update_mode = SubViewport.UPDATE_ONCE; _foglio.add_child(_scritte); _scritte.draw.connect(_scrivi); add_child(_foglio)
	var v: Rect2 = _d.vano; add_child(viva)
	if voci.is_empty() or tema in ["aiuto", "opzioni"]: _finestra(mappa)
	elif quale == "gioca": for i in voci.size(): viva.riquadro(TEMA_DI.get(voci[i][0], "deathmatch"), Rect2(_d.tasti[i][0].position - v.position, _d.tasti[i][0].size), 1.0)
	else: viva.prepara(quale, mappa, v.size.x / v.size.y)
	_mat.shader = preload("res://interfaccia/schermate/schermata.gdshader"); var f := file(nome); for i in 4: _mat.set_shader_parameter(["base", "rilievo", "luci1", "luci2"][i], _prendi(f[i]))
	_mat.set_shader_parameter("scritte", _foglio.get_texture()); _mat.set_shader_parameter("finestra", viva.get_texture()); _mat.set_shader_parameter("quadro", QUADRO.size); _mat.set_shader_parameter("tela", TELA); _mat.set_shader_parameter("vano", _vec(v)); _mat.set_shader_parameter("fondo_vano", 18.0 if quale == "gioca" else 55.0)
	var tante := voci.size() >= 6; if tante: _mat.set_shader_parameter("settima", 890.0 - CENTRO.y)
	if voci.size() == 7: _mat.set_shader_parameter("ottava", 537.0 - CENTRO.y)
	if quale == "coop": _mat.set_shader_parameter("dischi", Vector4(1010 - CENTRO.x, 104, 906 - CENTRO.y, 34))
	_tela.material = _mat; _tela.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_tela)
	var col := []; for i in 8: col.append(Vector3.ZERO)
	var zone := []; for i in 8: zone.append(Vector4.ZERO)
	for i in voci.size() + 1:
		var ultimo := i == voci.size(); var r: Rect2 = _d.indietro if ultimo else _d.tasti[i][0]; var c: Color = AMB if ultimo else _d.tasti[i][1]; var ch := (6 if tante else 3) if ultimo else (7 if i == 6 else i if i < 3 or tante else i + 1)
		_canale.append(ch); _fuoco.append(0.0); _giu.append(0.0); col[ch] = Vector3(c.r, c.g, c.b); zone[ch] = _vec(r); bottoni.append(_bottone(i, "INDIETRO" if ultimo else voci[i][0], ultimo, not ultimo and voci[i][2]))
	for i in 2: if _d.has("lati"): var c: Color = _d.lati[i]; col[4 + i] = Vector3(c.r, c.g, c.b)
	_mat.set_shader_parameter("colore", col); _mat.set_shader_parameter("tasti", zone); _fuoco[0] = 1.0
	_disponi(); set_process(true); _process(0.0)


## Per chi estende: cosa sta nella finestra, quanto e accesa la spia di un tasto, cos'altro c'e scritto o disegnato sul metallo.
func _finestra(_mappa: Mappa) -> void: pass
func _quanto(i: int) -> float: return 1.0 if i == acceso else 0.0
func _scrivi_altro() -> void: pass


func _vec(r: Rect2) -> Vector4: return Vector4(r.position.x - CENTRO.x, r.position.y - CENTRO.y, r.size.x, r.size.y)


func _bottone(i: int, testo: String, ultimo: bool, spento: bool) -> Button:
	var b := Button.new(); b.text = testo; b.disabled = spento; b.clip_text = true; b.mouse_default_cursor_shape = Control.CURSOR_ARROW if spento else Control.CURSOR_POINTING_HAND
	for s in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]: b.add_theme_color_override(s, Color(0, 0, 0, 0))
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.mouse_entered.connect(func() -> void: if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func() -> void:
		acceso = i
		if _ag(): _ag().ui_hover()
		if tema == "gioca" and not ultimo: scalda(TEMA_DI.get(testo, "")))
	b.pressed.connect(func() -> void:
		_giu[i] = 1.0; _suona("radio_click", -8.0); var v: Array = SUONI.get(testo, [])
		if not v.is_empty(): _suona(v[0], v[1])
		if ultimo: indietro.emit()
		else: _voci[i][1].call())
	add_child(b); return b


## Le stesse del pannello: premere qui e premere loro.
func metti_teste(t: Teste) -> void: teste = Teste.new(t.fra, t.quante); teste.cambiate.connect(t.cambiate.emit); add_child(teste); _process(0.0)


## La prima apertura arriva da lontano e gira; passando da una all'altra basta un mezzo giro.
func apri(da_zero: bool, tastiera := true) -> void:
	_entra = 1.0 if da_zero else 0.55; if tastiera: scegli()
	if da_zero or tema == "zombie": _suona("mat_lamiera_%d" % randi_range(1, 3), -17.0 if tema != "zombie" else -11.0)


func scegli() -> void: for b in bottoni: if not b.disabled: b.grab_focus(); break


func _suona(n: String, db: float) -> void: if _ag(): _ag().suona(n, Vector3.INF, Vector3.INF, db)


# --- le scritte: nel gioco, non nelle immagini

static var _grasso: FontVariation
static func piano() -> Font:
	if _grasso == null: _grasso = FontVariation.new(); _grasso.base_font = Stile.PIANO; _grasso.variation_embolden = 0.55
	return _grasso


func _testo(font: String, t: String, x: float, y: float, alto: float, c: Color, dove := -1, largo := 0.0) -> void:
	t = Lingua.t(t)
	var f := Stile.TITOLI if font == "T" else piano(); var kt := _scritte.get_meta("k", 1.0) as float; var corpo := alto / (0.648 if font == "T" else 0.714); var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(corpo * kt)).x / kt
	if largo > 0.0 and l > largo: corpo *= largo / l; alto *= largo / l; l = largo
	_scritte.draw_string(f, (Vector2(x - (l * 0.5 if dove == 0 else 0.0), y + alto * 0.5) - QUADRO.position) * kt, t, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(corpo * kt), c)


func etichetta(i: int) -> Array:
	var t: String = _voci[i][0]; var n: Array = NOMI.get(tema + "/" + t, NOMI.get(t, [])); if n.is_empty(): var p := t.split("·"); n = [p[0].strip_edges().to_upper(), p[1].strip_edges() if p.size() > 1 else ""]
	return [Lingua.t(n[0]), "%d orde, una via di fuga" % Ondate.QUANTE if t == "Sopravvivenza zombie" else n[1]]


## Quanto posto ha il nome in un riquadro di GIOCA. Se accanto alla lucina verrebbe troppo piccolo le passa sopra, e prende tutta la riga.
func largo_nome(i: int) -> float:
	var r: Rect2 = _d.tasti[i][0]; return r.size.x - (118.0 if _alto_nome(etichetta(i)[0], r.size.x - 118.0) >= 17.0 else (72.0 if r.size.x > 300.0 else 50.0))     # i riquadri stretti della fila sotto usano tutta la riga


## Se nemmeno cosi arriva a 17 pixel, il nome va a capo sull'ultimo spazio (SOPRAVVIVENZA / ZOMBIE).
func righe_nome(i: int) -> PackedStringArray:
	var n: String = etichetta(i)[0]; var k := n.rfind(" "); return PackedStringArray([n]) if k < 0 or _alto_nome(n, largo_nome(i)) >= 17.0 else PackedStringArray([n.left(k), n.substr(k + 1)])


func _alto_nome(n: String, largo: float) -> float: return 27.0 * largo / Stile.TITOLI.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(27.0 / 0.648)).x


func _scrivi() -> void:
	for s: Array in _d.get("scritte", []): _testo(s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7])
	for i in _voci.size():
		var r: Rect2 = _d.tasti[i][0]; var n := etichetta(i); var c := CREMA if not _voci[i][2] else Color(0.60, 0.56, 0.48); var h := r.size.y
		if tema == "aiuto": _testo("T", n[0], r.position.x + 94, r.position.y + 42, 20, c, -1, 176); _testo("P", n[1], r.position.x + 94, r.position.y + 73, 12, GRIGIA, -1, 176)
		elif tema == "gioca":
			var su := largo_nome(i) > r.size.x - 118; var rn := righe_nome(i); for k in rn.size(): _testo("T", rn[k], r.position.x + (44 if r.size.x > 300.0 else 38), r.end.y - (88 if su else 72) - (rn.size() - 1 - k) * 30, 27 if rn.size() == 1 else 23, c, -1, largo_nome(i))
			_testo("P", n[1], r.position.x + 44, r.end.y - 38, 13, GRIGIA, -1, r.size.x - 118)
		else: _testo("T", n[0], r.position.x + h * 1.12, r.position.y + h * (0.38 if n[1] != "" else 0.5), h * 0.27, c, -1, r.size.x - h * 2.3); _testo("P", n[1], r.position.x + h * 1.12, r.position.y + h * 0.73, h * 0.14, GRIGIA, -1, r.size.x - h * 2.3)
	var b: Rect2 = _d.indietro; _testo("T", "INDIETRO", b.position.x + b.size.y, b.get_center().y, b.size.y * 0.27, CREMA, -1, b.size.x - b.size.y * 1.2)
	var tr := targhe(tema); for i in tr.size(): var x := 742.0 + i * 364 + 174; _testo("T", tr[i][0], x, _d.targhe + 24, 19, {"estrazione": Color(0.55, 1.0, 0.80), "bottino": Color(0.84, 0.68, 1.0)}.get(tema, ARANCIO), 0, 320); _testo("P", tr[i][1], x, _d.targhe + 53, 12, GRIGIA, 0, 320)
	_scrivi_altro()
	if Lingua.inglese():
		var titoli := {"gioca": "PLAY", "deathmatch": "DEATHMATCH", "zombie": "ZOMBIE SURVIVAL", "coop": "CO-OP", "incursione": "RAID", "aiuto": "HOW TO PLAY", "opzioni": "OPTIONS", "crediti": "CREDITS", "estrazione": "EXTRACTION", "bottino": "THE HAUL"}
		if titoli.has(tema):
			var kt := _scritte.get_meta("k", 1.0) as float
			_scritte.draw_rect(Rect2((Vector2(960, 50) - QUADRO.position) * kt, Vector2(640, 116) * kt), Color(0.30, 0.31, 0.27, 1.0))
			_testo("T", titoli[tema], 1280, 112, 62, CREMA, 0, 760)
			for s: Array in _d.get("scritte", []): _testo(s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7])      # la targhetta le copriva
	if tema == "incursione": _testo("T", "00:%02d" % _conto, 1628, 520, 27, Color(1.0, 0.30, 0.22), 0, 110)


func riscrivi() -> void: _scritte.queue_redraw(); _foglio.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- ogni istante

func _disponi() -> void:
	var vp := get_viewport().get_visible_rect().size; var alto := vp.y - 52.0 * minf(vp.x / 1920.0, vp.y / 1080.0); var radio := alto * RadioMenu.LARGA
	_k = minf(vp.y / 1080.0, (vp.x - radio) / 1211.0); _mezzo = Vector2(radio + (vp.x - radio) * 0.5 - 34.0 * _k, minf(CENTRO.y * vp.y / 1080.0, alto - 482.0 * _k)); _buio.position = Vector2(radio - 60 * _k, 0); _buio.size = Vector2(vp.x - radio + 60 * _k, alto)
	_tela.size = TELA * _k; _tela.position = _mezzo - _tela.size * 0.5; var fitto := minf(_k * get_viewport().get_screen_transform().get_scale().y, 1.6); fitto = maxf(fitto, 0.3)
	var m := Vector2i((QUADRO.size * fitto).max(Vector2(8, 8))); if _foglio.size != m: _foglio.size = m; _scritte.size = m; _scritte.set_meta("k", fitto); riscrivi()
	var w := Vector2i(((_d.vano as Rect2).size * fitto).max(Vector2(8, 8)))
	if viva.size != w:
		viva.size = w; if tema == "gioca": for i in viva.riquadri.size(): var r: Rect2 = _d.tasti[i][0]; viva.riquadri[i].position = (r.position - _d.vano.position) * fitto; viva.riquadri[i].size = r.size * fitto


## Da un punto del pannello allo schermo, com'e inclinato adesso.
func punto(p: Vector2, alto := 0.0) -> Vector2: var q := _base * Vector3(p.x - CENTRO.x, p.y - CENTRO.y, alto); return _mezzo + Vector2(q.x, q.y) * (LONTANO / (LONTANO - q.z)) * _k * _grande()
func _grande() -> float: return _tela.scale.x


func _process(dt: float) -> void:
	if _d.is_empty(): return
	_t += dt; _disponi(); _entra = move_toward(_entra, 0.0, dt / 0.55); var piano_ := 1.0 - exp(-dt * 6.0); var vp := get_viewport().get_visible_rect().size; var topo := get_viewport().get_mouse_position()
	var m := ((topo / vp) * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE); _giro = _giro.lerp(Vector2(m.x * 4.2 + sin(_t * 0.43) * 0.5, m.y * 2.4 + sin(_t * 0.31 + 1.0) * 0.35), piano_ * 0.6)
	var e := _entra * _entra * (3.0 - 2.0 * _entra); var molla := sin(_entra * PI) * 0.9; _base = Basis(Vector3.UP, deg_to_rad(_giro.x - 24.0 * e + 2.2 * molla)) * Basis(Vector3.RIGHT, deg_to_rad(-_giro.y - 3.0 * e))
	_tela.pivot_offset = _tela.size * 0.5; _tela.scale = Vector2.ONE * (1.0 - 0.10 * e); viva.mouse = viva.mouse.lerp(m, piano_); _lume = _lume.lerp((topo - _mezzo) / _k, 1.0 - exp(-dt * 12.0)); _buio.modulate.a = 1.0 - e
	_mat.set_shader_parameter("gira", _base); _mat.set_shader_parameter("lume", _lume); _mat.set_shader_parameter("presenza", smoothstep(0.0, 0.45, 1.0 - _entra)); if teste: teste.scale = Vector2.ONE * _k; teste.position = punto(Vector2(_d.vano.get_center().x, _d.vano.position.y + 31.0)) - teste.size * teste.scale * 0.5; teste.modulate.a = smoothstep(0.0, 0.45, 1.0 - _entra)
	_mat.set_shader_parameter("lama", lerpf(-900.0, 1500.0, clampf((_t - 0.25) / 0.9, 0.0, 1.0)))
	var luci := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0]); var premuti := luci.duplicate()
	for i in bottoni.size():
		var b := bottoni[i]; _fuoco[i] = move_toward(_fuoco[i], 0.0 if b.disabled else _quanto(i), dt * 6.0); var tiene := b.button_pressed; _giu[i] = 1.0 if tiene else move_toward(_giu[i], 0.0, dt * 6.0)
		luci[_canale[i]] = _fuoco[i] * (0.95 + 0.05 * sin(_t * 2.4)) + 0.7 * _giu[i]; premuti[_canale[i]] = _giu[i]
		var r: Rect2 = _d.indietro if i == bottoni.size() - 1 else _d.tasti[i][0]; var a := punto(r.position, RILIEVO_TASTO); var q := Rect2(a, Vector2.ZERO); for c in [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]: q = q.expand(punto(c, RILIEVO_TASTO))
		b.position = q.position; b.size = q.size
		if tema == "gioca" and i < viva.riquadri.size(): viva.accendi(i, _fuoco[i])
	_scena(dt, luci); _mat.set_shader_parameter("lampada", luci); _mat.set_shader_parameter("premuto", premuti)


## Le luci della scena: ogni schermata respira a modo suo.
func _scena(dt: float, luci: PackedFloat32Array) -> void:
	match tema:
		"deathmatch": luci[4] = 1.0 + 0.22 * sin(_t * 1.7); luci[5] = 1.0 - 0.22 * sin(_t * 1.7)
		"zombie":   # neon vecchio: ogni tanto manca
			for i in 2:
				_sfarfalla[i] -= dt; if _sfarfalla[i] < -randf_range(1.5, 7.0): _sfarfalla[i] = randf_range(0.15, 0.55); _suona("impatto_metallo", -30.0)
				luci[4 + i] = (0.20 if sin(_t * (67.0 + 9.0 * i)) * sin(_t * 41.0) > -0.05 else 1.0) if _sfarfalla[i] > 0.0 else 0.96 + 0.05 * sin(_t * 31.0)
		"coop": luci[4] = 1.0; luci[5] = 1.0; _mat.set_shader_parameter("tocca", int(_t / 0.95) % 6)
		"incursione":   # dieci secondi, poi lampo e si ricomincia
			var s := fposmod(_t, 12.0); var c := maxi(0, 10 - int(s)); if c != _conto: _conto = c; riscrivi(); if c in [1, 2, 3]: _suona("mat_bip", -22.0)
			if c == 0 and not _scoppiato: _suona("impatto_metallo", -12.0)
			_scoppiato = c == 0; var lampo := exp(-(s - 10.0) * 3.2) if s >= 10.0 else 0.0; luci[4] = 1.0 + 2.6 * lampo; luci[5] = 0.55 + 0.9 * exp(-fposmod(s, 1.0) * 5.0) + 2.5 * lampo; _giro += Vector2(sin(_t * 61.0), sin(_t * 47.0)) * lampo * 0.35
		"estrazione": _sfarfalla[0] -= dt; if _sfarfalla[0] < -randf_range(3.0, 9.0): _sfarfalla[0] = 0.22
	if tema == "bottino": luci[4] = 1.0 + 0.10 * sin(_t * 2.6); luci[5] = 1.0 + 0.05 * sin(_t * 1.3)
	if tema == "estrazione": luci[4] = 0.35 if _sfarfalla[0] > 0.0 and sin(_t * 71.0) > 0.0 else 1.0 + 0.06 * sin(_t * 2.0); luci[5] = 1.0

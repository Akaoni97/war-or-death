class_name TemaHud
## Come si presenta ogni modalita durante la partita: colori, caratteri, pezzi disegnati e icone. Approvato da Nicholas il 26/12/2026.
##   zombie = lamiera, foto e pennarello    dm = sala operativa    inc = cemento e mascherina    dif = quadro elettrico    est = insegna d'uscita e cartellini del personale
## Qui ci sono solo i ferri del mestiere. Chi li usa e dove sta ogni cosa: vestito_hud.gd. Come dare un tema a una modalita nuova: HUD.md.

## Scena -> tema. Chi non e qui tiene l'interfaccia di prima.
const SCENE := {"partita.tscn": "dm", "partita_coop.tscn": "dm", "partita_incursione.tscn": "inc", "partita_zombie.tscn": "zombie", "partita_campagna.tscn": "zombie", "partita_difendi.tscn": "dif", "partita_estrazione.tscn": "est", "partita_banca.tscn": "est"}

const TESTO: Font = preload("res://interfaccia/font/barlow-condensed-600.woff2")
const FORTE: Font = preload("res://interfaccia/font/barlow-condensed-700.woff2")
const MANO: Font = preload("res://interfaccia/font/covered-by-your-grace-400.woff2")
const TEMI := {
	zombie = {titoli = preload("res://interfaccia/font/anton-400.woff2"), nomi = preload("res://interfaccia/font/anton-400.woff2"), accento = Color("f0c44c"), testo = Color("e9e0cb"), vita = Color("b9c46a"), poca = Color("d8351f"), colpi = Color("f0c44c"), fondo = Color(0.063, 0.055, 0.043, 0.84), nemico = Color("b56bd8")},
	dm = {titoli = preload("res://interfaccia/font/teko-700.woff2"), nomi = preload("res://interfaccia/font/teko-600.woff2"), accento = Color("ffb02e"), testo = Color("e6edf3"), vita = Color("5fe08a"), poca = Color("ff5546"), colpi = Color("ffb02e"), fondo = Color(0.035, 0.055, 0.075, 0.84), nemico = Color("ff5546")},
	inc = {titoli = preload("res://interfaccia/font/stick-no-bills-800.woff2"), nomi = preload("res://interfaccia/font/stick-no-bills-800.woff2"), accento = Color("ffc414"), testo = Color("f1f1ec"), vita = Color("6fd6a0"), poca = Color("ff4d33"), colpi = Color("ffc414"), fondo = Color(0.078, 0.082, 0.086, 0.88), nemico = Color("ff4d33")},
	dif = {titoli = preload("res://interfaccia/font/chakra-petch-700.woff2"), nomi = preload("res://interfaccia/font/chakra-petch-700.woff2"), accento = Color("58e08a"), testo = Color("eef2f2"), vita = Color("58e08a"), poca = Color("ff4a36"), colpi = Color("ffc23d"), fondo = Color(0.063, 0.071, 0.075, 0.90), nemico = Color("b56bd8")},
	est = {titoli = FORTE, nomi = FORTE, accento = Color("e2b558"), testo = Color("ecefe6"), vita = Color("7fd39a"), poca = Color("ff6048"), colpi = Color("e2b558"), fondo = Color(0.055, 0.078, 0.071, 0.86), nemico = Color("ff6048")},
}
const NOTTE := Color("ff6a45")          # l'accento di Difendi o Muori quando e buio
const AZZURRO := Color("7fb6ff")        # scudo
const MANA := Color("4fbdf0")
const LATI := [Color("79b6ff"), Color("ff8478")]
## Quanto sporge ogni pezzo dal suo riquadro, per l'ombra. I pezzi sono disegnati al doppio della misura.
const SPORGE := {zombie_alto = 24, zombie_carta_g = 14, zombie_vetro_g = 14, zombie_striscione = 48, zombie_striscione_ro = 48, zombie_sangue = 0, inc_alto = 16, inc_carta = 14, inc_carta_g = 14, inc_lampada = 16, inc_lampada_b = 16, inc_lampada_r = 16,
	dif_alto = 16, dif_carta = 14, dif_carta_g = 14, dif_fine_g = 22, dif_fine_n = 22, dif_quadrante_g = 0, dif_quadrante_n = 0, dif_spia_ambra = 24, dif_spia_blu = 24, dif_spia_rossa = 24,
	est_insegna = 36, est_insegna_su = 36, est_carta = 14, est_carta_g = 14, est_carta_f = 14, est_esci = 28}
const RUOLI := {Unit.Role.ASSAULT: "assalto", Unit.Role.MEDIC: "medico", Unit.Role.HEAVY: "pesante", Unit.Role.SNIPER: "cecchino", Unit.Role.ENGINEER: "genio"}
static var _immagini := {}
static var _piastre := {}
static var _spente := {}


static func immagine(percorso: String) -> Texture2D:
	if not _immagini.has(percorso): _immagini[percorso] = load("res://interfaccia/hud/" + percorso)
	return _immagini[percorso]


## Un pezzo intero, grande quanto r.
static func pezzo(su: CanvasItem, nome: String, r: Rect2, tinta := Color.WHITE) -> void:
	su.draw_texture_rect(immagine("pezzi/%s.png" % nome), r.grow(SPORGE.get(nome, 12)), false, tinta)


## Un pezzo che si allarga senza stirare i bordi.
static func piastra(su: CanvasItem, nome: String, r: Rect2, tinta := Color.WHITE) -> void:
	if not _piastre.has(nome):
		var s := StyleBoxTexture.new(); s.texture = immagine("pezzi/%s.png" % nome); s.set_texture_margin_all(2 * (12 + 9)); s.set_expand_margin_all(2 * 12); _piastre[nome] = s
	var q: StyleBoxTexture = _piastre[nome]; q.modulate_color = tinta
	su.draw_set_transform(r.position, 0.0, Vector2(0.5, 0.5)); su.draw_style_box(q, Rect2(Vector2.ZERO, r.size * 2)); su.draw_set_transform(Vector2.ZERO)


## m: il centro.
static func icona(su: CanvasItem, nome: String, m: Vector2, lato: float, c: Color) -> void: su.draw_texture_rect(immagine("icone/%s.svg" % nome), Rect2(m - Vector2(lato, lato) / 2, Vector2(lato, lato)), false, c)
## Gli operatori da sbloccare tengono il simbolo che hanno sempre avuto.
static func ruolo(su: CanvasItem, quale: int, m: Vector2, lato: float, c: Color) -> void:
	if RUOLI.has(quale): icona(su, RUOLI[quale], m, lato, c)
	else: Stile.simbolo_ruolo(su, quale, m, lato * 0.46, c)


static func scrivi(su: CanvasItem, f: Font, s: String, p: Vector2, corpo: int, c: Color, bordo := 0) -> void:
	s = Lingua.t(s)
	if bordo > 0: su.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, bordo, Color(0, 0, 0, 0.75 * c.a))
	su.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, c)
static func largo(f: Font, s: String, corpo: int) -> float: return f.get_string_size(Lingua.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
static func centro(su: CanvasItem, f: Font, s: String, p: Vector2, corpo: int, c: Color, bordo := 0) -> void: scrivi(su, f, s, p - Vector2(largo(f, s, corpo) / 2, 0), corpo, c, bordo)
static func destra(su: CanvasItem, f: Font, s: String, p: Vector2, corpo: int, c: Color, bordo := 0) -> void: scrivi(su, f, s, p - Vector2(largo(f, s, corpo), 0), corpo, c, bordo)
## Il corpo piu grande che ci sta.
static func adatta(f: Font, s: String, corpo: int, spazio: float, minimo := 10) -> int:
	while corpo > minimo and largo(f, s, corpo) > spazio: corpo -= 1
	return corpo


## Una tacca per punto: r e tutta la fila.
static func tacche(su: CanvasItem, r: Rect2, quante: int, tutte: int, si: Color, no: Color, stacco := 2.0) -> void:
	if tutte < 1: return
	var l := (r.size.x - stacco * (tutte - 1)) / tutte
	for i in tutte: su.draw_rect(Rect2(r.position.x + i * (l + stacco), r.position.y, l, r.size.y), si if i < quante else no)


## Le azioni che restano: quadrati, o tondi se la modalita li ha a penna. p: a sinistra, a meta altezza. Torna quanto e larga.
static func azioni(su: CanvasItem, p: Vector2, quante: int, tutte: int, lato: float, c: Color, tonde := false, vuote := Color(1, 1, 1, 0.33)) -> float:
	for i in tutte:
		var m := p + Vector2(lato / 2 + i * (lato + 4), 0)
		if tonde:
			if i < quante: su.draw_circle(m, lato / 2, c, true, -1, true)
			else: su.draw_circle(m, lato / 2 - 0.5, c, false, 1.0, true)
		elif i < quante: su.draw_rect(Rect2(m - Vector2(lato, lato) / 2, Vector2(lato, lato)), c)
		else: su.draw_rect(Rect2(m - Vector2(lato, lato) / 2, Vector2(lato, lato)), Color(0, 0, 0, 0.5)); su.draw_rect(Rect2(m - Vector2(lato, lato) / 2, Vector2(lato, lato)).grow(-0.5), vuote, false, 1.0)
	return tutte * (lato + 4) - 4


## I colpi uno per uno, fino a otto; poi uno e il numero. p: a sinistra, a meta altezza.
static func colpi(su: CanvasItem, p: Vector2, n: int, posti: int, lato: float, c: Color) -> float:
	var passo := lato * 0.78
	if n > ColpiVista.TANTI: icona(su, "colpo", p + Vector2(lato / 2, 0), lato, c); scrivi(su, FORTE, "x%d" % n, p + Vector2(lato + 2, lato * 0.36), roundi(lato * 1.1), c); return lato * 2.4
	for i in maxi(n, posti): icona(su, "colpo", p + Vector2(lato / 2 + i * passo, 0), lato, c if i < n else Color(1, 1, 1, 0.22))
	return maxi(n, posti) * passo


## Il ritratto in bianco e nero e scuro, per chi ha finito o e caduto.
static func ritratto(quale: int, squadra: int, spento: bool) -> Texture2D:
	var t := Stile.ritratto(quale, squadra)
	if not spento: return t
	if not _spente.has([quale, squadra]):
		var i := t.get_image()
		if i.is_compressed(): i.decompress()
		i.adjust_bcs(0.62, 1.0, 0.12); i.generate_mipmaps(); _spente[[quale, squadra]] = ImageTexture.create_from_image(i)
	return _spente[[quale, squadra]]


## La foto: larga quanto r, attaccata in alto (o tirata su di `via`). tagliato: l'angolo in alto a destra e mozzo.
static func foto(su: CanvasItem, t: Texture2D, r: Rect2, via := 0.0, tinta := Color.WHITE, mozzo := 0.0) -> void:
	var m := t.get_size(); var k := m.x / r.size.x; var q := Rect2(0, via * k, m.x, minf(r.size.y * k, m.y - via * k))
	if mozzo <= 0: su.draw_texture_rect_region(t, r, q, tinta); return
	var p := PackedVector2Array([r.position, Vector2(r.end.x - mozzo, r.position.y), Vector2(r.end.x, r.position.y + mozzo), r.end, Vector2(r.position.x, r.end.y)]); var uv := PackedVector2Array()
	for x in p: uv.append((q.position + (x - r.position) * k) / m)
	su.draw_colored_polygon(p, tinta, uv, t)

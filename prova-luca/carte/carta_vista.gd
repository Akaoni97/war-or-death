class_name CartaVista
extends Button

## Autoload audio via nodo: i test caricano questo script prima degli autoload.
func _ag() -> Node: return get_node_or_null("/root/AudioGioco")
## Una carta disegnata: illustrazione a tutta carta, nome, un numero grande con l'effetto, costo.
## Piccola (in mano) mostra solo l'essenziale; ingrandita aggiunge la spiegazione. Resta nitida a ogni misura. Colore e simbolo dicono il tipo: attacco, difesa, tattica, cura.

const BASE := Vector2(300, 424)          # misure di disegno
const FINESTRA := Rect2(7, 7, 286, 410)
const AZIONE := Color(0.36, 0.74, 1.0)   # lo stesso azzurro delle azioni nei riquadri degli operatori
const TITOLI: Font = preload("res://interfaccia/font/BlackOpsOne-Regular.ttf")
const TESTI: Font = preload("res://interfaccia/font/ShareTechMono-Regular.ttf")
static var PIANO: Font = ThemeDB.fallback_font   # testo corrente: lineare, facile da leggere
const CORNICE: Texture2D = preload("res://carte/immagini/cornice.png")
const RETRO: Texture2D = preload("res://carte/immagini/retro.png")
const CHIARO := Color(0.93, 0.91, 0.84)

enum Tipo { ATTACCO, DIFESA, TATTICA, CURA }
const TIPI := {
	Tipo.ATTACCO: {nome = "ATTACCO", colore = Color(1.0, 0.40, 0.20)},
	Tipo.DIFESA: {nome = "DIFESA", colore = Color(0.40, 0.68, 1.0)},
	Tipo.TATTICA: {nome = "TATTICA", colore = Color(1.0, 0.76, 0.28)},
	Tipo.CURA: {nome = "CURA", colore = Color(0.35, 0.90, 0.50)},
}
const ASPETTO := {
	Carte.Id.MIRA: ["mira", Tipo.ATTACCO], Carte.Id.PERFORANTE: ["perforante", Tipo.ATTACCO], Carte.Id.GRANATA: ["granata", Tipo.ATTACCO],
	Carte.Id.FUMOGENO: ["fumogeno", Tipo.TATTICA], Carte.Id.SCATTO: ["scatto", Tipo.TATTICA], Carte.Id.DRONE: ["drone", Tipo.TATTICA],
	Carte.Id.PIASTRA: ["piastra", Tipo.DIFESA], Carte.Id.GIUBBOTTO: ["giubbotto", Tipo.DIFESA], Carte.Id.KIT: ["kit", Tipo.CURA],
	Carte.Id.CLAYMORE: ["claymore", Tipo.ATTACCO], Carte.Id.FILO: ["filo", Tipo.ATTACCO], Carte.Id.MOLOTOV: ["molotov", Tipo.ATTACCO], Carte.Id.BARRICATA: ["barricata", Tipo.DIFESA], Carte.Id.COLPO: ["colpo", Tipo.ATTACCO],
	Carte.Id.TORRETTA: ["torretta", Tipo.ATTACCO], Carte.Id.ADRENALINA: ["adrenalina", Tipo.TATTICA],
	# immagini provvisorie, da strumenti/carte_stilizzate.py: quelle vere le fa Nicholas
	Carte.Id.MIRA_FINE: ["mira_fine", Tipo.ATTACCO], Carte.Id.COLPO_FORTE: ["colpo_forte", Tipo.ATTACCO], Carte.Id.CANNA_LUNGA: ["canna_lunga", Tipo.ATTACCO], Carte.Id.SILENZIATORE: ["silenziatore", Tipo.TATTICA],
	Carte.Id.PASTIGLIE: ["pastiglie", Tipo.CURA], Carte.Id.CHIRURGICO: ["chirurgico", Tipo.CURA], Carte.Id.RAZIONE: ["razione", Tipo.CURA], Carte.Id.BIBITA: ["bibita", Tipo.TATTICA],
	Carte.Id.ELMETTO: ["elmetto", Tipo.DIFESA], Carte.Id.SCARPONI: ["scarponi", Tipo.TATTICA], Carte.Id.NASTRO: ["nastro", Tipo.DIFESA],
}
## Da qui in su non e una carta: e un'arma del roster, da vedere girare aprendo una cassa (effetti/apertura_cassa.gd). In mano non ci va mai.
const ARMA := 1000
const ORO_RARO := Color(1.0, 0.80, 0.30)
const ACCIAIO := Color(1.0, 0.70, 0.24)

var id := -1                  # -1 = retro
var ruolo := -1
var scelta := false
var ingrandibile := false     # in mano: sotto il mouse cresce verso l'alto
var posto := Rect2()          # posizione a riposo, in coordinate del genitore
var _sopra := false
var _cresce := 0.0
var _art: Texture2D


static func colore(carta: int) -> Color: return ACCIAIO if carta >= ARMA else TIPI[ASPETTO[carta][1]].colore
static func di_arma(quale: String) -> int: return ARMA + Armeria.ARMI.keys().find(quale)
static func nome_arma(carta: int) -> String: return Armeria.ARMI.keys()[carta - ARMA]


func _init() -> void:
	focus_mode = Control.FOCUS_NONE; flat = true; clip_contents = false; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for s in ["normal", "hover", "pressed", "disabled", "focus"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(func() -> void: _sopra = true; if ingrandibile and visible: _ag().ui_hover()); mouse_exited.connect(func() -> void: _sopra = false)


func mostra(carta: int, chi := -1) -> void:
	if carta != id: _art = null if carta >= ARMA else load("res://carte/immagini/%s.jpg" % ASPETTO[carta][0]) if carta >= 0 else null
	id = carta; ruolo = chi; queue_redraw()


func _process(dt: float) -> void:
	if not ingrandibile or not visible: _cresce = 0.0; return
	_cresce = move_toward(_cresce, 1.0 if _sopra or scelta else 0.0, dt * 7.0); disponi()


func disponi() -> void:
	var e := ease(_cresce, 0.4)
	var g := posto.size * (1.0 + (0.5 if _sopra else 0.12) * e); var x := clampf(posto.get_center().x - g.x / 2, 0, maxf(0, get_parent_control().size.x - g.x) if get_parent_control() else INF)
	size = g; position = Vector2(x, posto.end.y - g.y); z_index = 1 if _sopra else 0


func _draw() -> void:
	var k := size.x / BASE.x; var luce := Color(0.50, 0.50, 0.52) if disabled else Color.WHITE
	draw_set_transform(Vector2.ZERO)
	if id < 0: draw_texture_rect(RETRO, Rect2(Vector2.ZERO, BASE * k), false); return
	if id >= ARMA: _disegna_arma(k); return
	var t: Dictionary = TIPI[ASPETTO[id][1]]; var c: Color = t.colore * luce; var v: Dictionary = Carte.ELENCO[id]
	if scelta or (_sopra and not disabled):
		for i in 4: draw_rect(Rect2(-Vector2.ONE * (2 + i * 3) * k, BASE * k + Vector2.ONE * (4 + i * 6) * k), Color(c, 0.34 - i * 0.08 if scelta else 0.20 - i * 0.05), false, 3 * k)
	draw_texture_rect(_art, Rect2(FINESTRA.position * k, FINESTRA.size * k), false, luce)
	draw_texture_rect(CORNICE, Rect2(Vector2.ZERO, BASE * k), false, luce)
	draw_rect(Rect2(8 * k, 412 * k, 284 * k, 4 * k), c)
	if v.has("rara"): for i in 3: draw_rect(Rect2(FINESTRA.position * k, FINESTRA.size * k).grow((-1 - i * 3) * k), Color(ORO_RARO * luce, [1.0, 0.5, 0.2][i]), false, 3 * k)
	# quanto e grande sullo schermo decide quanto raccontare
	var esteso := clampf((k - 0.62) / 0.12, 0, 1); var su := lerpf(0.0, -22.0, esteso)
	# costo: le stesse tacche azzurre delle azioni
	if v.costo == 0: _targa("GRATIS", TIPI[Tipo.CURA].colore * luce, k)
	else: for i in v.costo: _tacca(Vector2(262 - i * 26, 22), AZIONE * luce, k)
	# simbolo del tipo tra due linee, poi il nome
	var y := 270 + su
	for lato in [-1, 1]: _sfuma(Vector2(150 + lato * 22, y), Vector2(150 + lato * 118, y), c, k)
	_simbolo(Vector2(150, y) * k, 11 * k, ASPETTO[id][1], c)
	var corpo := 34; var nome := Lingua.t(v.nome.to_upper())   # si traduce prima di misurare e di andare a capo
	while TITOLI.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > 262: corpo -= 1
	_centro(TITOLI, nome, Vector2(150, y + 27 + corpo * 0.36), corpo, CHIARO * luce, k)
	# il numero che conta, con la sua unita accanto
	var n := Carte.valore(id, ruolo); var g := 58; var u := Lingua.t(v.unita); var ln := TITOLI.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
	var parole := u.split(" "); var righe: PackedStringArray = [parole[0]]
	if parole.size() > 1: righe.append(" ".join(parole.slice(1)))
	var cu := (21 if righe.size() > 1 else 25) + roundi(4 * (1 - esteso)); var lu := 0.0
	for r in righe: lu = maxf(lu, PIANO.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, cu).x)
	if ln + 12 + lu > 262: var st := 262 / (ln + 12 + lu); g = int(g * st); cu = int(cu * st); ln *= st; lu *= st
	var x := 150 - (ln + 12 + lu) / 2; var yn := y + lerpf(106, 97, esteso)
	_scrivi(TITOLI, n, Vector2(x, yn), g, c.lightened(0.12), k)
	for i in righe.size(): _scrivi(PIANO, righe[i], Vector2(x + ln + 12, yn - g * 0.36 + cu * 0.36 + (i - (righe.size() - 1) / 2.0) * (cu + 3)), cu, CHIARO * luce, k)
	if esteso > 0.0:
		var testo := _a_capo(Lingua.t(v.testo), 18, 250); var tre := testo.size() > 2; var yt := 362.0 if tre else 383 - (testo.size() - 1) * 9.0   # tre righe: piu strette, staccate dal bordo
		for r in testo: _centro(PIANO, r, Vector2(150, yt), 17 if tre else 18, Color(0.86, 0.88, 0.90, esteso) * luce, k); yt += 19 if tre else 22


## L'arma di traverso su un piano d'acciaio, con la sua luce dietro.
func _disegna_arma(k: float) -> void:
	var a: Dictionary = Armeria.ARMI[nome_arma(id)]; var r := Rect2(FINESTRA.position * k, FINESTRA.size * k); var m := Vector2(150, 150) * k
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(0.20, 0.22, 0.25), Color(0.13, 0.145, 0.17), Color(0.035, 0.04, 0.05), Color(0.05, 0.055, 0.07)]))
	for i in 6: var x := (-60.0 + i * 62.0) * k; draw_line(Vector2(maxf(r.position.x, x), r.position.y + maxf(0.0, r.position.x - x) * 1.6), Vector2(minf(r.end.x, x + 176 * k), r.position.y + minf(282 * k, (r.end.x - x) * 1.6)), Color(1, 1, 1, 0.035), 9 * k)
	var l := 168 * k; draw_texture_rect_region(Effetti.ALONE, Rect2(Vector2(r.position.x, m.y - l * 0.84), Vector2(r.size.x, l * 1.68)), Rect2(Vector2(Effetti.ALONE.get_size()) * Vector2(0.07, 0.08), Vector2(Effetti.ALONE.get_size()) * Vector2(0.86, 0.84)), Color(ACCIAIO, 0.42))
	FotoArma.disegna(self, nome_arma(id), m, Vector2(256, 214) * k, deg_to_rad(-27.0))
	draw_texture_rect(CORNICE, Rect2(Vector2.ZERO, BASE * k), false); draw_rect(Rect2(8 * k, 412 * k, 284 * k, 4 * k), ACCIAIO)
	_targa("ARMA", ACCIAIO, k)
	var y := 268.0
	for lato in [-1, 1]: _sfuma(Vector2(150 + lato * 22, y), Vector2(150 + lato * 118, y), ACCIAIO, k)
	_simbolo(Vector2(150, y) * k, 11 * k, Tipo.ATTACCO, ACCIAIO); var corpo := 40
	while TITOLI.get_string_size(a.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > 262: corpo -= 1
	_centro(TITOLI, a.nome, Vector2(150, y + 27 + corpo * 0.40), corpo, CHIARO, k); _centro(PIANO, Armeria.CLASSE_DI[a.classe].to_upper(), Vector2(150, y + 78), 19, ACCIAIO.lightened(0.15), k)
	_centro(PIANO, "DANNO %d   MIRA %d%%   GITTATA %d" % [a.danno, a.mira, a.gittata], Vector2(150, y + 116), 15, Color(0.86, 0.88, 0.90), k)


## Tacca inclinata, come quelle delle azioni.
func _tacca(p: Vector2, c: Color, k: float) -> void:
	var q := PackedVector2Array([p + Vector2(5, 0), p + Vector2(24, 0), p + Vector2(19, 15), p + Vector2(0, 15)]); var fuori := PackedVector2Array([p + Vector2(2, -4), p + Vector2(30, -4), p + Vector2(22, 19), p + Vector2(-6, 19)])
	for i in 4: q[i] *= k; fuori[i] *= k
	draw_colored_polygon(fuori, Color(0, 0, 0, 0.6)); draw_colored_polygon(q, c)


func _targa(s: String, c: Color, k: float) -> void:
	var w := PIANO.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x; var p := Vector2(278 - w, 34); var q := PackedVector2Array([p + Vector2(-10, -18), p + Vector2(w + 10, -18), p + Vector2(w + 4, 7), p + Vector2(-16, 7)])
	for i in 4: q[i] *= k
	draw_colored_polygon(q, Color(0, 0, 0, 0.6)); _scrivi(PIANO, s, p + Vector2(-3, 1), 17, c, k)


## Linea che svanisce verso l'esterno.
func _sfuma(a: Vector2, b: Vector2, c: Color, k: float) -> void:
	var h := Vector2(0, 1.2) * k; draw_polygon(PackedVector2Array([a * k - h, b * k - h, b * k + h, a * k + h]), PackedColorArray([c, Color(c, 0), Color(c, 0), c]))


func _scrivi(f: Font, s: String, p: Vector2, corpo: float, col: Color, k: float) -> void:
	s = Lingua.t(s)
	var n := maxi(6, roundi(corpo * k)); draw_string_outline(f, p * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, maxi(2, roundi(5 * k)), Color(0, 0, 0, 0.55 * col.a)); draw_string(f, p * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, col)


func _centro(f: Font, s: String, p: Vector2, corpo: float, col: Color, k: float) -> void:
	_scrivi(f, s, p - Vector2(f.get_string_size(Lingua.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(6, roundi(corpo * k))).x / k / 2, 0), corpo, col, k)


## A capo con righe di lunghezza simile: niente parole sole sull'ultima.
static func _a_capo(t: String, corpo: int, largo: float) -> PackedStringArray:
	var meglio := _spezza(t, corpo, largo)
	while largo > 60:
		largo -= 8; var prova := _spezza(t, corpo, largo)
		if prova.size() > meglio.size() or Array(prova).any(func(r: String) -> bool: return PIANO.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > largo): break
		meglio = prova
	return meglio


static func _spezza(t: String, corpo: int, largo: float) -> PackedStringArray:
	var out: PackedStringArray = []; var riga := ""
	for p in t.split(" "):
		var prova := p if riga == "" else riga + " " + p
		if PIANO.get_string_size(prova, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > largo: out.append(riga); riga = p
		else: riga = prova
	out.append(riga); return out


## Mirino, scudo, freccia doppia, croce: il tipo si riconosce anche senza colori.
func _simbolo(p: Vector2, r: float, tipo: int, c: Color) -> void: simbolo(self, p, r, tipo, c)


static func simbolo(su: CanvasItem, p: Vector2, r: float, tipo: int, c: Color) -> void:
	match tipo:
		Tipo.ATTACCO:
			su.draw_arc(p, r * 0.72, 0, TAU, 24, c, r * 0.22, true)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: su.draw_line(p + d * r * 0.4, p + d * r * 1.1, c, r * 0.22, true)
		Tipo.DIFESA: su.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -1.05) * r, p + Vector2(0.9, -0.7) * r, p + Vector2(0.8, 0.25) * r, p + Vector2(0, 1.1) * r, p + Vector2(-0.8, 0.25) * r, p + Vector2(-0.9, -0.7) * r]), c)
		Tipo.TATTICA: for i in 2: su.draw_polyline(PackedVector2Array([p + Vector2(-0.8 + i * 0.8, -0.85) * r, p + Vector2(0.05 + i * 0.8, 0) * r, p + Vector2(-0.8 + i * 0.8, 0.85) * r]), c, r * 0.32, true)
		Tipo.CURA: su.draw_rect(Rect2(p - Vector2(0.3, 1) * r, Vector2(0.6, 2) * r), c); su.draw_rect(Rect2(p - Vector2(1, 0.3) * r, Vector2(2, 0.6) * r), c)

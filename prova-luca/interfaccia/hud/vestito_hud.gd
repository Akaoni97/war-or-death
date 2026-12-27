class_name VestitoHud
extends Control
## Il vestito dell'interfaccia di gioco (Nicholas, 26/12/2026: un HUD per ogni modalita). Prende i comandi che la partita ha gia preparato, li mette al loro posto e li ridisegna.
## Non decide niente: regole, tasti, spiegazioni e segnali restano nei partita_*.gd. Le schede della squadra: schede_hud.gd. Il giorno di Difendi o Muori: giorno_hud.gd. Le uscite dell'Estrazione: estrazione_hud.gd.
## Lo schema e lo stesso ovunque: stato in alto, squadra in basso a sinistra, armi e azioni in mezzo, carte e fine turno a destra.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const LATO := 22.0                     # dal bordo dello schermo
const GIU := 20.0
const MEZZO := 712.0                   # dove cominciano armi e azioni
const CARTA := Vector2(140, 198)
const DURA := 2.0                      # quanto resta uno striscione
var g: Node3D                          # la partita
var tema := "dm"
var t: Dictionary
var schede: SchedeHud
var giorno: GiornoHud                  # solo Difendi o Muori
var uscite: EstrazioneHud               # solo Estrazione
var plancia: PlanciaHud                # solo DeathMatch: armi, azioni e mossa (plancia_hud.gd)
var rimedi := Control.new()            # bende, antidoto, stecche
var _comandi: Array[Button] = []       # i cinque fissi, da sinistra a destra
var _altri: Array[Button] = []         # quelli che compaiono solo quando servono
var _voci := {}                        # tasto -> da chiamare: {i, nome, k, acceso}
var _firme := {}                       # comando -> quello che mostrava: si ridisegna solo se cambia
var _s := {}                           # lo striscione: {titolo, sotto, ro, icona, t}
var _turno := -1
var _manche := 0
var _partita := -1
var _chiusa := false
var _a_terra := {}                     # nemici che si e visti cadere
var _onda := PackedFloat32Array()
var _targa := StyleBoxFlat.new()       # dietro alla scritta che spiega


static func metti(partita: Node3D) -> void:
	var quale: String = T.SCENE.get(partita.scene_file_path.get_file(), "")
	if quale == "": return
	var v := VestitoHud.new(); v.g = partita; v.tema = quale; v.t = T.TEMI[quale]; partita.vestito = v; partita.ui.add_child(v); partita.ui.move_child(v, partita.over.get_index() + 1); v._vesti()


func accento() -> Color: return T.NOTTE if tema == "dif" and _notte() else t.accento
func _notte() -> bool: return g.battle != null and not g._bd().preparazione()
func _di_giorno() -> bool: return giorno != null and g.battle != null and g._bd().preparazione()
func _pronta() -> bool: return g.battle != null and not (_morti() and g._bo() == null or tema == "dif" and g._bd() == null or tema == "est" and g._es() == null)   # no: la partita si sta ancora preparando
func _morti() -> bool: return tema in ["zombie", "dif"]


# --- si prende tutto

## Il comando resta quello, il disegno diventa il nostro.
func _ridisegna(c: Control, come: Callable) -> void:
	for k in c.draw.get_connections(): c.draw.disconnect(k.callable)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; c.draw.connect(come)


## Tasti che adesso stanno da un'altra parte: restano vivi per la tastiera, ma non si vedono e non prendono clic.
func _via(c: Control) -> void: c.modulate.a = 0.0; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.set_meta("via", true)


func _vesti() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; process_priority = 50; set_process(true)
	seed_onda(); g.over.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if tema == "est": uscite = EstrazioneHud.new(); uscite.v = self; uscite.vesti()
	_ridisegna(g.title, {zombie = _alto_zombie, dm = _alto_dm, inc = _alto_inc, dif = _alto_dif, est = _alto_est}[tema]); _ridisegna(g.end_btn, _fine); _ridisegna(g.avviso_fine, _mosse_finite); _via(g.help)
	schede = SchedeHud.new(); schede.v = self
	for i in g.cards.size(): _ridisegna(g.cards[i], schede.disegna.bind(i)); g.ecg_strips[i].visible = false
	if not _morti(): _ridisegna(g.cambio, _armi)
	_ridisegna(g.barra, _onda_rumore if tema == "zombie" else _allarme)
	_tasti(); _scritte()
	if tema == "dm": plancia = PlanciaHud.new(); plancia.v = self; plancia.vesti()
	if tema == "inc": _via(g.punteggio)
	if _morti(): _vesti_morti()
	if tema == "dif": giorno = GiornoHud.new(); giorno.v = self; giorno.vesti()


## Le scritte vere e proprie prendono il carattere della modalita.
func _scritte() -> void:
	var s := _targa; s.bg_color = t.fondo; s.border_color = accento(); s.border_width_left = 4; s.content_margin_left = 14; s.content_margin_right = 14; s.content_margin_top = 4; s.content_margin_bottom = 5
	g.info.add_theme_stylebox_override("normal", s); g.info.add_theme_font_override("font", T.TESTO); g.info.add_theme_font_size_override("font_size", 21); g.info.add_theme_color_override("font_color", t.testo)
	g.fps.add_theme_stylebox_override("normal", StyleBoxEmpty.new()); g.fps.add_theme_font_override("font", T.TESTO); g.fps.add_theme_font_size_override("font_size", 15); g.fps.add_theme_color_override("font_color", Color(t.testo, 0.6)); g.fps.add_theme_constant_override("outline_size", 4); g.fps.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	g.stato_mano.add_theme_font_override("font", T.TESTO); g.stato_mano.add_theme_font_size_override("font_size", 16)
	for l: Label in [g._avviso, g._online_avviso]: l.add_theme_font_override("font", t.nomi); l.add_theme_font_size_override("font_size", 28)


func _voce(b: Button, che: Callable, fisso := true) -> void:
	(_comandi if fisso else _altri).append(b); _voci[b] = che; _ridisegna(b, (_tasto if fisso else _gettone).bind(b))


func _tasti() -> void:
	var q: Array = g.tasti
	if q.size() > 3: _voce(q[3], func() -> Dictionary: return {i = "guardati", nome = "GUARDATI", k = "V"})
	_voce(q[0], func() -> Dictionary: return {i = "guardia", nome = "GUARDIA", k = "G"})
	var passa := func() -> Dictionary: return {i = "passa", nome = "DAI COLPI" if not g.passa or g.cosa == "colpi" else {benda = "DAI BENDA", antidoto = "DAI ANTIDOTO", stecca = "DAI STECCA"}[g.cosa], k = "F", acceso = g.passa}
	if not _morti(): _voce(g.reagisci, func() -> Dictionary: return {i = "reazione", nome = "REAZIONE", k = "F", acceso = g._scelta_aperta})
	_voce(q[1], func() -> Dictionary: return {i = "sopprimi", nome = "SOPPRIMI", k = "R", acceso = g.sopprime})
	if _morti(): _voce(g.reagisci, passa)   # la benda resta accanto alla super mossa, dove l'ha voluta Luca
	_voce(q[2], _benda if _morti() else func() -> Dictionary: return {i = "benda", nome = "BENDA", k = "B"})
	# quelli che si vedono solo quando si possono usare
	for m: int in g.modi: _voce(g.modi[m], func() -> Dictionary: return {i = "reazione" if m == Reazione.RISPONDI else "scudo", nome = g.MODI[m][0], k = g.MODI[m][1]}, false)
	if not _morti(): for k in g.tipi.size(): _voce(g.tipi[k], func() -> Dictionary: return {i = "colpo", nome = g.TARGHE[k], k = "x%d" % (g._scelto().colpi[k] if g._scelto() != null else 0), acceso = g.tipo_scelto == k, c = Lanciagranate.COLORI[k]}, false)
	if not _morti(): _voce(g.speciale, _speciale, false)
	if q.size() > 4: _voce(q[4], func() -> Dictionary: return {i = "guardati", nome = "RIPRENDI" if not q[4].disabled and g._riprende() else "TELECAMERA", k = "T", acceso = g.fase != g.Fase.NIENTE}, false)
	_voce(g.taglio, func() -> Dictionary: return {i = "coltello", nome = _lama(), k = "K"}, false)
	_voce(g.c4_btn, func() -> Dictionary: return {i = "c4", nome = g._nome_c4(), k = "M"}, false)
	_voce(g.salta_btn, func() -> Dictionary: return {i = "scoppio", nome = "FAI SALTARE", k = "Y"}, false)
	_voce(g.spacca_btn, func() -> Dictionary: return {i = "ascia", nome = "SPACCA", k = "K"}, false)
	_voce(g.luci, func() -> Dictionary: return {i = "energia", nome = "SPEGNI" if g._quadro_qui() >= 0 and g._accese(g._quadro_qui()) else "ACCENDI", k = "L"}, false)
	if "vetro_btn" in g: _voce(g.vetro_btn, func() -> Dictionary: return {i = "vetro", nome = "PULISCI" if g._vetro().get("type", "") == "clear" else "ROMPI", k = "X"}, false)
	if "scavalca_btn" in g: _voce(g.scavalca_btn, func() -> Dictionary: return {i = "scavalca", nome = "SCAVALCA", k = "Z"}, false)
	if tema == "inc":
		_voce(g.piano_btn, func() -> Dictionary: return {i = "porta", nome = "PIANO", k = "Z"}, false); _voce(g.calcio_btn, func() -> Dictionary: return {i = "calcio", nome = "CALCIO", k = "X"}, false)
	if _morti():
		_voce(g.fruga_btn, func() -> Dictionary: return {i = "fruga", nome = "FRUGA", k = "C"}, false)
		if tema == "zombie": _voce(g.pronti_btn, func() -> Dictionary: return {i = "orda", nome = "PRONTI", k = "P"}, false)
		else: _via(g.pronti_btn)
	if "scelte" in g: for k in 2: _voci[g.scelte[k]] = func() -> Dictionary: return {i = "guardia", nome = g._voci[k].nome if k < g._voci.size() else "", k = ""}; _ridisegna(g.scelte[k], _gettone.bind(g.scelte[k]))


func _benda() -> Dictionary:
	var c: Array = g._cura(); var k: String = c[0] if not c.is_empty() else "benda"; var n: int = g._z()._sacca(k).get(g.selected, 0) if g._z() != null else 0
	return {i = {benda = "benda", antidoto = "disinf", stecca = "stecca"}[k], nome = "%s %d" % [{benda = "BENDA", antidoto = "ANTIDOTO", stecca = "STECCA"}[k], n], k = "B"}


func _lama() -> String:
	var q := -1
	if g.selected >= 0 and g._scelto() != null: q = g._z().lame[g.selected].get("quale", -1) if _morti() and g.selected < Battle.IN_SQUADRA else (g._v().ferro(g._scelto()) if not _morti() and g.has_method("_v") else -1)
	return ["PIEDE", "MAZZA", "ASCIA"][q] if q in [0, 1, 2] else "COLTELLO"


func _speciale() -> Dictionary:
	var u: UnitaCarte = g._scelto()
	if u == null: return {i = "guardia", nome = "", k = "T"}
	match u.role:
		Unit.Role.HANDLER: return {i = "morso", nome = "CANE", k = "T", acceso = g.mette_cane}
		Unit.Role.SHADOW: return {i = "luna", nome = "NASCOSTA" if u.nascosto else "SPARISCI", k = "T", acceso = u.nascosto}
		Unit.Role.COMMANDER: return {i = "assalto", nome = "ORDINE", k = "T", acceso = g.ordina}
	return {i = "colpo", nome = "GRANATE %d/%d" % [u.colpi[0] + u.colpi[1] + u.colpi[2], Lanciagranate.MASSIMO], k = "T", acceso = g.tipo_scelto >= 0}


# --- a ogni fotogramma: posti e cambiamenti

static func _posa(c: Control, r: Rect2) -> void:
	if c.anchor_left != 0.0 or c.anchor_top != 0.0 or c.anchor_right != 0.0 or c.anchor_bottom != 0.0: c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	if not c.position.is_equal_approx(r.position): c.position = r.position
	if not c.size.is_equal_approx(r.size): c.size = r.size


## Si ridisegna solo quando cambia qualcosa di quello che mostra.
func _se_cambia(c: Control, f: Variant) -> void:
	if _firme.get(c) != f: _firme[c] = f; c.queue_redraw()


func _process(dt: float) -> void:
	if not _pronta(): return
	if size != get_viewport_rect().size: size = get_viewport_rect().size
	if not _s.is_empty():
		_s.t += dt; queue_redraw()
		if _s.t > DURA: _s = {}
	if g.game != _partita: _partita = g.game; _a_terra.clear(); _turno = -1; _manche = 0; _chiusa = false; _s = {}; if uscite != null: uscite._usciti = -1
	if g.cover.visible: return
	disponi(); _aggiorna()


func disponi() -> void:
	if not _pronta(): return
	var v := get_viewport().get_visible_rect().size; var giu := v.y - GIU; var destra := v.x - LATO; var di_giorno := _di_giorno(); var morti := _morti()
	var mis: Vector2 = {zombie = Vector2(600, 98), dm = Vector2(860, 102), inc = Vector2(640, 118), dif = Vector2(760, 140), est = Vector2(900, 130)}[tema]
	_posa(g.title, Rect2(Vector2((v.x - mis.x) / 2, -8 if tema == "zombie" else 0), mis)); _posa(g.fps, Rect2(LATO, 10, 64, 22))
	_posa(g.barra, Rect2((v.x - 376) / 2, 94, 376, 34) if tema == "zombie" else Rect2(94, 12, 224, 30))
	schede.disponi(giu)
	# armi e azioni
	var largo := 448.0 if morti else 496.0; var passo := 91.0 if morti else 100.0; var alto := giu - 80
	if plancia == null: for i in _comandi.size(): _posa(_comandi[i], Rect2(MEZZO + i * passo + (float(5 - _comandi.size()) * passo if _comandi.size() < 5 else 0.0), giu - 80, passo - (7 if morti else 8), 80))
	alto -= 72
	if morti:
		alto -= 2; _posa(g.rastrelliera, Rect2(MEZZO, alto, largo, 66)); _rastrelliera(); alto -= 41; _posa(g.zaino, Rect2(Vector2(LATO, giu - 300 - ZainoZombie.MISURA.y), ZainoZombie.MISURA))
		_posa(g.tasca, Rect2(MEZZO, alto, 260, 34)); var x := 0.0
		for i in 3: var l: float = [122.0, 62.0, 62.0][i]; _posa(g.tasca.posti[i], Rect2(x, 0, l, 34)); x += l + 7
		_posa(rimedi, Rect2(MEZZO + largo - 150, alto, 150, 34))
	elif plancia != null: alto = plancia.disponi(giu)
	else: _posa(g.cambio, Rect2(MEZZO, alto, largo, 64))
	if uscite != null and uscite.si_esce(): alto -= 64; _posa(g.esci, Rect2(MEZZO, alto, largo, 56))
	alto -= 48; var dove := MEZZO; var fin: float = minf(destra, g.mano[0].posto.position.x - 8) if g._scelto() != null and not g._scelto().mano.is_empty() else destra
	for b in _altri:
		if not b.visible or b.has_meta("via"): continue
		var telecamera: bool = b == (g.tasti[4] if g.tasti.size() > 4 else null)
		if telecamera: var suo: bool = g._scelto() != null and g._scelto().role == Unit.Role.SCOUT; b.modulate.a = float(suo); b.mouse_filter = Control.MOUSE_FILTER_STOP if suo else Control.MOUSE_FILTER_IGNORE; if not suo: continue
		var w := _largo_gettone(b)
		if dove > MEZZO and dove + w > fin: dove = MEZZO; alto -= 46
		_posa(b, Rect2(dove, alto, w, 40)); dove += w + 7
	# quello che si legge
	_posa(g.info, Rect2(LATO, minf(alto - 46, giu - SchedeHud.GRANDE.y - (76 if g.in_due else 48)), 0, 36)); _posa(g._avviso, Rect2(v.x / 2 - 500, 172 if morti else 128, 1000, 40)); _posa(g._online_avviso, Rect2(v.x / 2 - 500, 212 if morti else 168, 1000, 42))
	_posa(g.avviso_fine, Rect2(v.x / 2 - 380, v.y * 0.36, 760, 88))
	# carte, mana, fine turno
	var fine := Vector2(226, 80) if morti else Vector2(290, 80); _posa(g.end_btn, Rect2(Vector2(destra, giu) - fine, fine)); var cima := giu - 90
	if morti: _posa(g.potere_btn, Rect2(destra - fine.x - 182, giu - 80, 172, 80)); _posa(g.barra_mana, Rect2(destra - 408, giu - 124, 408, 34)); cima = giu - (156.0 if not di_giorno else giorno.alto_vassoio() + 28)
	mano(cima, destra - MEZZO - largo - 10)
	g.stato_mano.text = g.stato_mano.text.trim_prefix("   |   ")
	_posa(g.stato_mano, Rect2(destra - 600, cima - (g.mano[0].posto.size.y if g._scelto() != null and not g._scelto().mano.is_empty() else 0.0) - 26, 600, 22))
	if di_giorno: giorno.disponi(v)


## Le carte in mano, sopra il fine turno. Se sono tante si stringono, non si accavallano.
func mano(cima: float, spazio: float) -> void:
	var n: int = g._scelto().mano.size() if g._scelto() != null else Carte.MANO_MASSIMA; var l := minf(CARTA.x, (spazio - 8 * (n - 1)) / maxi(n, 1)); var m := Vector2(l, l * CARTA.y / CARTA.x); var x := get_viewport().get_visible_rect().size.x - LATO - n * (l + 8) + 8
	for i in g.mano.size():
		var r := Rect2(Vector2(x + i * (l + 8), cima - m.y), m)
		if g.mano[i].posto != r: g.mano[i].posto = r; g.mano[i].disponi()
	if g.in_mostra.size.x < 10: g.in_mostra.size = Vector2(270, 382)
	g.in_mostra.position = Vector2(24, 150)
	if "scarta_btn" in g: for i in g.scarta_btn.size(): if g.scarta_btn[i].visible: _posa(g.scarta_btn[i], Rect2(g.mano[i].posto.position.x + 4, cima + 2, l - 8, 20))


func _aggiorna() -> void:
	var b: Battle = g.battle; var u: UnitaCarte = g._scelto(); var io: Array = [g.selected, b.current_team, g.viewer, b.round_number, g.busy, accento(), Lingua.codice]
	for i in g.cards.size(): if g.cards[i].visible: _se_cambia(g.cards[i], schede.firma(i))
	_se_cambia(g.title, io + _stato_alto())
	for c in _comandi + _altri: if c.visible: _se_cambia(c, [_voci[c].call(), c.disabled, c.is_hovered(), accento(), Lingua.codice, plancia.motivo(c) if plancia != null else null])
	if plancia != null: plancia.aggiorna()
	if _morti():
		if u != null: _se_cambia(rimedi, [g.selected, g._z().bende.get(u.id, 0), g._z().antidoti.get(u.id, 0), g._z().stecche.get(u.id, 0)])
		rimedi.visible = g.tasca.visible and not _di_giorno(); _per_giorno()
	elif b.current_team != _turno:   # chi tocca, in grande e senza fermare niente
		var chi := _di_turno()
		if tema == "inc" and b.round_number == 1 and b.current_team == 0 and g._quale() != _manche: _manche = g._quale(); striscione("MANCHE %d" % _manche, chi[0])
		else: striscione(chi[0], ("TURNO %d DI %d" % [b.round_number, g.round_max]) if g.round_max > 0 else "TURNO %d" % b.round_number, b.current_team != g.viewer)
	if tema == "inc":
		if _chiusa and not _porta(): striscione("PORTA APERTA", "occhio a chi c'è dietro")
		_chiusa = _porta()
	_turno = b.current_team
	if uscite != null: uscite.segui(); g.esci.modulate.a = float(uscite.si_esce()); _se_cambia(g.esci, [g.esci.is_hovered(), g.esci.disabled, Lingua.codice])
	if _targa.border_color != accento(): _targa.border_color = accento()
	if tema == "dif": g.barra.visible = not _di_giorno()


## Di giorno, in Difendi o Muori, le cose della battaglia si mettono da parte.
func _per_giorno() -> void:
	if giorno == null: return
	var si := not _di_giorno(); giorno.mostra(not si)
	for c: Control in _comandi + [g.rastrelliera, g.tasca, g.end_btn, g.potere_btn, g.barra_mana]: c.modulate.a = float(si); c.mouse_filter = Control.MOUSE_FILTER_STOP if si and c != g.rastrelliera and c != g.tasca else Control.MOUSE_FILTER_IGNORE
	for c in g.rastrelliera.posti + g.tasca.posti: c.mouse_filter = Control.MOUSE_FILTER_STOP if si else Control.MOUSE_FILTER_IGNORE


# --- pezzi comuni

func _tasto(b: Button) -> void:
	if plancia != null: plancia.tasto(b); return
	var d: Dictionary = _voci[b].call(); var si := not b.disabled; var acceso: bool = si and (b.is_hovered() or d.get("acceso", false)); var r := Rect2(Vector2.ZERO, b.size); var a := 1.0 if si else 0.5; var velo := Color(1, 1, 1, 1) if si else Color(0.55, 0.55, 0.55, 0.88)   # spento: scuro ma pieno, sulla mappa si legge
	var n := "%s_tasto%d" % [tema, 1 + _comandi.find(b) % {zombie = 3, inc = 2}.get(tema, 1)]
	if acceso and tema == "dm": T.pezzo(b, "dm_tasto_su", r)
	else: T.pezzo(b, n, r, velo)
	if acceso and tema != "dm": b.draw_rect(r.grow(-2), accento())
	var c := Color(0.08, 0.07, 0.05) if acceso else Color(t.testo, a)
	if not acceso and si and d.i == "benda" and tema == "zombie": c = Color("cfe07c")
	T.icona(b, d.i, Vector2(r.size.x / 2, 31), 34, c); var corpo := T.adatta(t.nomi, d.nome, {zombie = 16, dif = 15}.get(tema, 18), r.size.x - 10); T.centro(b, t.nomi, d.nome, Vector2(r.size.x / 2, 65), corpo, c)
	T.destra(b, T.FORTE, d.k, Vector2(r.size.x - 6, 17), 15, c if acceso else Color(accento(), a))


func _largo_gettone(b: Button) -> float: var d: Dictionary = _voci[b].call(); return 62 + T.largo(t.nomi, d.nome, 18) + T.largo(T.FORTE, d.k, 15)


## I comandi del momento: bassi, con l'icona e la lettera. Il bordo acceso dice che adesso si puo.
func _gettone(b: Button) -> void:
	var d: Dictionary = _voci[b].call(); var acceso: bool = not b.disabled and (b.is_hovered() or d.get("acceso", false)); var r := Rect2(Vector2.ZERO, b.size); var c: Color = d.get("c", accento()); var a := 0.45 if b.disabled else 1.0; var y := r.size.y / 2
	b.draw_rect(r, c if acceso else Color(t.fondo, 0.94)); b.draw_rect(r.grow(-1), Color(c, a), false, 2.0); var q := Color(0.08, 0.07, 0.05) if acceso else Color(t.testo, a)
	T.icona(b, d.i, Vector2(22, y), 24, q); T.scrivi(b, t.nomi, d.nome, Vector2(40, y + 7), T.adatta(t.nomi, d.nome, 18, r.size.x - 48), q); T.destra(b, T.FORTE, d.k, Vector2(r.size.x - 9, y + 5), 15, q if acceso else Color(c, a))


func _fine() -> void:
	var b: Button = g.end_btn; var r := Rect2(Vector2.ZERO, b.size); var si := not b.disabled; var finito: bool = si and g._finito(); var batte := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007) if finito else 0.0
	var luce := 1.0 + 0.12 * float(si and b.is_hovered()) + 0.16 * batte
	if finito: for i in 3: b.draw_rect(r.grow(1 + i * 2), Color(accento(), (0.35 - i * 0.10) * batte), false, 2.0)
	T.pezzo(b, "dif_fine_n" if tema == "dif" else tema + "_fine", r, Color(luce, luce, luce) if si else Color(0.42, 0.42, 0.44))
	var scura := tema in ["dm", "inc", "est"]; var c := Color(0.09, 0.06, 0.02) if scura else Color("fff2dc"); var titolo: String = g._testo_fine()[0] if si else "ATTENDI"; var x := r.size.x / 2; var n: int = g._mosse_rimaste()
	var sotto := "" if not si else ("SPAZIO · azioni finite" if finito else (("SPAZIO · alla squadra restano %d azioni" if plancia != null else "SPAZIO · %d azioni") if n != 1 else "SPAZIO · resta %d azione") % n)
	var y: float = {zombie = 45, dm = 46, inc = 53, dif = 41, est = 45}[tema]; T.centro(b, t.titoli, titolo, Vector2(x, y), T.adatta(t.titoli, titolo, {zombie = 31, dm = 46, inc = 40, dif = 28, est = 38}[tema], r.size.x - 24), Color(c, 1.0 if si else 0.7))
	T.centro(b, T.TESTO, sotto, Vector2(x, {zombie = 65, dm = 69, inc = 73, dif = 62, est = 67}[tema]), 17, c)


func _mosse_finite() -> void:
	if g._avviso_t < 0.0 or not _s.is_empty(): return
	var a := clampf(minf(g._avviso_t / 0.28, (2.6 - g._avviso_t) / 0.7), 0.0, 1.0); _strappo(g.avviso_fine, Rect2(Vector2.ZERO, g.avviso_fine.size), "AZIONI FINITE", "premi SPAZIO", false, "sole", a)


# --- in alto

func _stato_alto() -> Array:
	var b: Battle = g.battle
	match tema:
		"dm": return [_in_piedi(0), _in_piedi(1), g.round_max, _di_turno()]
		"est": return uscite.stato()
		"inc": return [g.vinte.duplicate(), g._quale(), g.round_max, _porta(), _di_turno()]
	return [b.ondata, b.pulite, b.fase, b.rimasti(), _di_turno(), g.orde.restano] + ([b.rottami, b.energia, b.generatore_vita, Time.get_ticks_msec() / 40 if absf(giorno.ago - giorno.meta()) > 0.01 else 0] if tema == "dif" else [])


## Chi tocca: [scritta, colore]. In due c'e sempre il nome.
func _di_turno() -> Array:
	var altri: Array = g._tocca_altri()
	if not altri.is_empty(): return ["TOCCA A " + str(altri[0]).to_upper(), altri[1]]
	if g.battle.current_team != g.viewer: return ["TOCCA AI MORTI" if _morti() else "TURNO NEMICO", (t.nemico as Color).lightened(0.2)]
	if g._a_ruota(): return ["TOCCA A " + (g._nome_di(g.tocca) as String).to_upper(), g._colore_di(g.tocca)]
	return ["TOCCA A TE", accento().lightened(0.35)]


## Nemici ancora in piedi, per quello che si e visto: se uno si rialza al buio non lo si dice.
func _in_piedi(s: int) -> int:
	if s == g.viewer: return g.battle.living(s).size()
	for p: Pedina in g.pieces:
		if Battle.lato(p.unit_id) == g.viewer: continue
		if p.hp <= 0: _a_terra[p.unit_id] = true
		elif p.visible: _a_terra.erase(p.unit_id)
	return Battle.IN_SQUADRA - _a_terra.size()


func _chi_tocca(su: Control, m: Vector2, corpo: int) -> void:
	var chi := _di_turno(); var s: String = chi[0]; var c: Color = chi[1]
	var l := T.largo(t.nomi, s, corpo); su.draw_rect(Rect2(m.x - l / 2 - 24, m.y - corpo * 0.62, l + 48, corpo * 1.24), t.fondo); su.draw_rect(Rect2(m.x - l / 2 - 14, m.y - 4, 8, 8), c); T.centro(su, t.nomi, s, m + Vector2(6, corpo * 0.36), corpo, c)


func _alto_dm() -> void:
	var su: Control = g.title; var b: Battle = g.battle
	if b == null: return
	T.pezzo(su, "dm_alto", Rect2(0, 0, 860, 66))
	for s in 2:
		var vivi := _in_piedi(s); var nome: String = g.TEAM[s]
		if s == 0: T.scrivi(su, t.titoli, nome, Vector2(40, 37), 34, T.LATI[0])
		else: T.destra(su, t.titoli, nome, Vector2(820, 37), 34, T.LATI[1])
		for i in Battle.IN_SQUADRA:   # chi e in piedi, dal bordo verso il centro
			var x := 112.0 + i * 45 if s == 0 else 690.0 - i * 45; var q := PackedVector2Array([Vector2(x + 7, 14), Vector2(x + 34, 14), Vector2(x + 27, 34), Vector2(x, 34)])
			su.draw_colored_polygon(q, [Color("3f94ff"), Color("ff5546")][s] if i < vivi else Color(1, 1, 1, 0.12))
	var n := str(b.round_number); T.centro(su, t.titoli, n, Vector2(430, 52), 58, Color.WHITE); var l := T.largo(t.titoli, n, 58) / 2 + 9; T.destra(su, T.TESTO, "TURNO", Vector2(430 - l, 39), 15, Color("9fb0bf")); T.scrivi(su, T.TESTO, "DI %d" % g.round_max, Vector2(430 + l, 39), 15, Color("9fb0bf"))
	_chi_tocca(su, Vector2(430, 88), 26)


func _porta() -> bool: return g._in() != null and g._in().porta_chiusa()


func _alto_inc() -> void:
	var su: Control = g.title; var b: Battle = g.battle
	if b == null: return
	T.pezzo(su, "inc_alto", Rect2(0, 0, 640, 76))
	for s in 2:
		var nome: String = g.TEAM[s]
		if s == 0: T.scrivi(su, t.titoli, nome, Vector2(26, 46), 36, Color("7fbaff"))
		else: T.destra(su, t.titoli, nome, Vector2(614, 46), 36, Color("ff8068"))
		for i in Incursione.VITTORIE: var m := Vector2(142 + i * 39 if s == 0 else 418 + i * 39, 32); T.pezzo(su, "inc_lampada" + (["_b", "_r"][s] if i < g.vinte[s] else ""), Rect2(m - Vector2(15, 15), Vector2(30, 30)))
	var n := str(g._quale()); T.destra(su, t.titoli, "MANCHE", Vector2(318, 42), 24, t.testo); T.scrivi(su, t.titoli, n, Vector2(328, 53), 58, Color.WHITE)
	var chiusa := _porta(); var a := "TURNO %d/%d" % [b.round_number, g.round_max]; var p := "PORTA CHIUSA" if chiusa else "PORTA APERTA"; var chi := _di_turno(); var tocca: String = chi[0]
	var la := T.largo(T.FORTE, a, 19); var lp := T.largo(T.FORTE, p, 19); var lt := T.largo(T.FORTE, tocca, 19); var tutto := la + lp + lt + 88; var x := 320 - tutto / 2; su.draw_rect(Rect2(x, 84, tutto, 30), t.fondo)
	T.scrivi(su, T.FORTE, tocca, Vector2(x + 14, 106), 19, chi[1]); x += lt + 32; T.scrivi(su, T.FORTE, a, Vector2(x, 106), 19, t.testo); x += la + 18
	T.icona(su, "porta", Vector2(x + 9, 99), 18, t.accento if chiusa else t.vita); T.scrivi(su, T.FORTE, p, Vector2(x + 22, 106), 19, t.accento if chiusa else t.vita)


func _alto_zombie() -> void:
	var su: Control = g.title; var b: BattagliaOndate = g._bw()
	if b == null: return
	T.pezzo(su, "zombie_alto", Rect2(0, 0, 600, 98)); T.pezzo(su, "zombie_sangue", Rect2(-62, -22, 210, 126), Color(1, 1, 1, 0.8)); var rosso := Color("e2452c"); var osso := Color("efe6d0"); const F := BattagliaOndate.Fase
	var n := str(maxi(1, b.ondata if b.fase != F.PAUSA else mini(b.ondata + 1, Ondate.QUANTE)))
	if b.fase == F.FUGA: T.scrivi(su, t.titoli, "USCITA APERTA", Vector2(40, 68), 34, Color("cfe07c"))
	else:
		T.scrivi(su, t.titoli, "ORDA", Vector2(34, 70), 27, osso); T.scrivi(su, t.titoli, n, Vector2(98, 75), 60, rosso); T.scrivi(su, T.MANO, "di %d" % Ondate.QUANTE, Vector2(108 + T.largo(t.titoli, n, 60), 70), 28, osso)
		_a_penna(su, Vector2(272, 32), b.pulite, osso)
	var s := "%d" % g.orde.restano; var d := "in piedi" if g.orde.restano != 1 else "in piedi, l'ultimo"
	if b.fase == F.ORDA: var l := T.largo(T.TESTO, d, 18); T.destra(su, T.TESTO, d, Vector2(572, 66), 18, osso); T.destra(su, T.FORTE, s, Vector2(566 - l, 66), 24, osso); T.icona(su, "orda", Vector2(550 - l - T.largo(T.FORTE, s, 24), 58), 20, Color("c78be3"))
	else: T.destra(su, T.MANO, str(g._testo_turno()[1]), Vector2(576, 66), T.adatta(T.MANO, str(g._testo_turno()[1]), 26, 168 if b.fase != F.FUGA else 260), Color("cfe07c"))
	if g._a_ruota() or b.current_team != g.viewer: _chi_tocca(su, Vector2(300, 158), 26)


## Le orde respinte, contate a stanghette come su un muro.
func _a_penna(su: Control, o: Vector2, n: int, c: Color) -> void:
	for k in n:
		var gruppo := o + Vector2((k / 5) * 82, 0); var s := k * 1.7
		if k % 5 == 4: su.draw_line(gruppo + Vector2(-5, 33), gruppo + Vector2(56, 10), c, 5.0, true)
		else: var x := 7.0 + (k % 5) * 13; su.draw_line(gruppo + Vector2(x + 2 + sin(s), 3 + 2 * cos(s)), gruppo + Vector2(x - 1 + cos(s * 2), 42 - 2 * sin(s)), c, 5.0, true)


func seed_onda() -> void:
	for i in 46: _onda.append(4.0 + absf(sin(i * 1.3) * cos(i * 0.7)) * 20.0 + fmod(i * 7.31, 5.0))


## Il rumore che fa la squadra: un'onda che si allunga fino a svegliarli tutti.
func _onda_rumore() -> void:
	if not _pronta(): return
	var su: Control = g.barra; var tot: int = g._b().soglia; var q := clampf(float(g._rumore) / tot, 0, 1); var piena := q >= 1.0; var batte := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008) if piena else 1.0
	su.draw_rect(Rect2(Vector2.ZERO, su.size), t.fondo); T.icona(su, "rumore", Vector2(23, 17), 18, Color("e0a13a"))
	if piena: T.centro(su, t.titoli, "ORDA IN ARRIVO", Vector2(200, 25), 21, Color(t.poca, batte).lightened(0.15)); return
	for i in 46:
		var p := i / 46.0; var h := _onda[i] if p < q else maxf(3.0, _onda[i] * 0.32); var c := Color("d8402a") if i > 32 else (Color("e0a13a") if i > 17 else Color("cfc6ae")); su.draw_rect(Rect2(44 + i * 7, 17 - h / 2, 4, h), c if p < q else Color(0.43, 0.42, 0.38, 0.8))


func _allarme() -> void:
	if not _pronta(): return
	var su: Control = g.barra; var tot: int = g._b().soglia if _morti() else Allarme.SOGLIA; var q := clampf(float(g._rumore) / maxi(1, tot), 0, 1); var piena := q >= 1.0; var c: Color = (t.vita as Color).lerp(t.accento, minf(q * 2, 1)).lerp(t.poca, maxf(q * 2 - 1, 0)); if piena: c.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008)
	su.draw_rect(Rect2(Vector2.ZERO, su.size), t.fondo); T.icona(su, "rumore", Vector2(20, 15), 16, Color("c4d0da")); T.scrivi(su, T.TESTO, ("ORDA IN ARRIVO" if _morti() else "CASSE IN ARRIVO") if piena else ("RUMORE" if _morti() else "ALLARME"), Vector2(35, 21), 16, c if piena else Color("c4d0da"))
	if not piena: su.draw_rect(Rect2(92, 11, 120, 8), Color(0, 0, 0, 0.6)); su.draw_rect(Rect2(92, 11, 120 * q, 8), c)


func _alto_est() -> void: uscite.alto()
func _alto_dif() -> void: if giorno != null: giorno.alto()


# --- le armi

func _armi() -> void:
	if plancia != null: plancia.armi(); return
	var u: UnitaCarte = g._scelto(); var b: Button = g.cambio
	if u == null or g._mu() == null: return
	var ora: Dictionary = g._vedi(u); var sue: Array[Dictionary] = ora.sue; var si := not b.disabled; var sopra: int = g._sotto_il_mouse(sue); var puo: Array = g._mu().prendibili(u) if si else []; var dopo: String = g._mu().prossima(u) if si else ""; T.piastra(b, tema + "_piastra", Rect2(Vector2.ZERO, b.size))
	for i in sue.size():
		var a := sue[i]; var r: Rect2 = g._posto_arma(i, sue.size()); var viva: bool = i == 0 or a.q in puo; var luce := 1.0 if i == 0 or viva and i == sopra else (0.72 if viva else 0.45); var stretto := r.size.x < 190; var lf := 84.0 if stretto else 112.0
		if i == 0 or viva and i == sopra: b.draw_rect(r.grow_individual(-1, -1, -1, -5), Color(t.accento, 0.14 if i == 0 else 0.2))
		if i == 0 and tema in ["dm", "est"]: b.draw_rect(Rect2(0, 0, 4, r.size.y), t.accento)
		FotoArma.disegna(b, a.quale, Vector2(r.position.x + 12 + lf / 2, 32), Vector2(lf, 40), 0.0, Color(1.25, 1.25, 1.25) * Color(luce, luce, luce)); var x := r.position.x + lf + 22; var nome: String = a.voce.nome; var spazio := r.end.x - x - 18
		T.scrivi(b, t.nomi, nome, Vector2(x, 31), T.adatta(t.nomi, nome, 23, spazio), Color(t.testo, 1.0 if i == 0 else 0.35 + luce * 0.5))
		if i == 0 and ora.speciale > 0: T.scrivi(b, T.FORTE, "SPECIALE x%d" % ora.speciale, Vector2(x, 50), 15, t.colpi)
		elif a.corta: ColpiVista.infinito(b, Vector2(x + 10, 45), 1.0, Color(t.colpi, luce))
		else: T.colpi(b, Vector2(x, 45), ora.colpi, Munizioni.FUCILE, 16, Color(t.colpi, luce))
		if a.q == dopo and i > 0: T.destra(b, T.FORTE, "N", Vector2(r.end.x - 8, 17), 15, t.accento)
	if tema == "est" and sue.size() == 1: T.scrivi(b, T.FORTE, "secondo posto", Vector2(300, 31), 20, Color(t.testo, 0.55)); T.scrivi(b, T.TESTO, "vuoto", Vector2(300, 50), 16, Color(t.testo, 0.45))


# --- solo zombie e Difendi o Muori

func _vesti_morti() -> void:
	_via(g.cambia_btn); g.zaino._chiuso = true; g.ui.add_child(rimedi); g.ui.move_child(rimedi, g.rastrelliera.get_index() + 1); rimedi.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; rimedi.draw.connect(_rimedi); rimedi.mouse_filter = Control.MOUSE_FILTER_STOP; rimedi.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	rimedi.mouse_entered.connect(func() -> void: g._dice_nota("NELLO ZAINO: bende, antidoti e stecche, al massimo %d per tipo. I apre lo zaino e fa vedere le ferite" % (Scorte.medicine(g._scelto().role) if g._scelto() != null else Scorte.MEDICINE))); rimedi.mouse_exited.connect(g._refresh)
	rimedi.gui_input.connect(func(ev: InputEvent) -> void: if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: g.zaino.chiudi())
	g.rastrelliera.vesti = func(_su: Control) -> void: pass; g.barra_mana.vesti = _mana; g.potere_btn.vesti = _potere; g.orde.vesti = _ordine
	for c: Control in [g.rastrelliera, g.barra_mana, g.potere_btn, g.tasca]: c.custom_minimum_size = Vector2.ZERO
	for i in 4: _ridisegna(g.rastrelliera.posti[i], _posto_arma.bind(i))
	for i in 3: _ridisegna(g.tasca.posti[i], _posto_tasca.bind(i))
	for i in g.scarta_btn.size(): _ridisegna(g.scarta_btn[i], _scarta.bind(g.scarta_btn[i]))


const ORDINE := [1, 0, 2, 3]            # prima l'arma trovata, poi la pistola, il secondo posto e la lama


func _rastrelliera() -> void:
	var u: UnitaCarte = g._scelto()
	if u == null or not g._bo().armi.has(u.id): return
	var mano_: int = g._bo().posto_in_mano(u) + 1; var x := 0.0
	for i: int in ORDINE: var l := 153.0 if i == mano_ else 91.0; _posa(g.rastrelliera.posti[i], Rect2(x, 0, l, 66)); x += l + 7


## i: 0 la pistola, 1 e 2 le armi trovate, 3 la lama.
func _posto_arma(i: int) -> void:
	var u: UnitaCarte = g._scelto(); var b: BattagliaBottino = g._bo(); var c: Button = g.rastrelliera.posti[i]; var r := Rect2(Vector2.ZERO, c.size)
	if u == null or b == null or not b.armi.has(u.id): return
	var a := accento(); var lampo: float = g.rastrelliera._lampi.get(i, 0.0); var sue: Array = b.armi[u.id]
	if i == ArmiZombie.FERRO:
		var l: Dictionary = b.lame[u.id]; var q: int = l.get("quale", -1); T.piastra(c, tema + "_piastra", r)
		if q < 0: T.icona(c, "coltello", Vector2(51, 25), 32, t.testo)
		else: c.draw_set_transform(Vector2(47, 24), -0.35, Vector2(0.72, 0.72)); ArmiZombie._sagoma(c, q, Vector2.ZERO); c.draw_set_transform(Vector2.ZERO)
		var s := _lama(); T.scrivi(c, t.nomi, s, Vector2(8, 59), T.adatta(t.nomi, s, 15, 60), t.testo); T.scrivi(c, T.FORTE, "K", Vector2(8, 18), 15, a)
		if l.get("dura", 0) > 0: T.destra(c, T.FORTE, "x%d" % l.dura, Vector2(r.size.x - 7, 59), 15, t.colpi)
	elif i > sue.size(): c.draw_rect(r, Color(t.fondo, 0.45)); c.draw_rect(r.grow(-0.5), Color(1, 1, 1, 0.16), false, 1.0); T.centro(c, T.TESTO, "vuoto", r.size / 2 + Vector2(0, 6), 17, Color(t.testo, 0.45))
	else:
		var nome: String = b.pistole[u.id] if i == 0 else Arsenale.nome_roster(sue[i - 1].quale); var colpi: int = -1 if i == 0 else sue[i - 1].colpi; var in_mano: bool = b.posto_in_mano(u) == i - 1; var puo: bool = i - 1 in b.impugnabili(u); var luce := 1.0 if in_mano or puo else 0.55; T.piastra(c, tema + "_piastra", r)
		if in_mano: c.draw_rect(r, Color(a, 0.10)); c.draw_rect(r.grow(1), a, false, 2.0)
		elif puo and c.is_hovered(): c.draw_rect(r, Color(a, 0.16))
		FotoArma.disegna(c, nome, Vector2(r.size.x * (0.62 if in_mano else 0.5), 21 if in_mano else 20), Vector2(96 if in_mano else 62, 34 if in_mano else 26), 0.0, Color(1.25, 1.25, 1.25) * Color(luce, luce, luce)); var voce: String = Armeria.ARMI[nome].nome; T.scrivi(c, t.nomi, voce, Vector2(8, 59), T.adatta(t.nomi, voce, 16, 70 if in_mano else 52), Color(t.testo, luce))
		if colpi < 0: ColpiVista.infinito(c, Vector2(r.size.x - 19, 53), 0.9, Color(t.colpi, luce))
		elif colpi == 0: T.destra(c, T.FORTE, "0", Vector2(r.size.x - 8, 59), 16, t.poca)
		elif in_mano: var posti := maxi(Munizioni.in_zombie(u.role), colpi); T.colpi(c, Vector2(r.size.x - 9 - minf(posti, 8) * 11.7 if colpi <= 8 else r.size.x - 46, 52), colpi, posti, 15, t.colpi)
		else: T.icona(c, "colpo", Vector2(r.size.x - 24, 53), 14, Color(t.colpi, luce)); T.destra(c, T.FORTE, str(colpi), Vector2(r.size.x - 7, 59), 15, Color(t.colpi, luce))
		if not in_mano and puo and i - 1 == b.quella_giusta(u): T.scrivi(c, T.FORTE, "N", Vector2(8, 18), 15, a)
	if lampo > 0: c.draw_rect(r, Color(1, 0.9, 0.6, 0.55 * lampo))


## 0 il giubbotto, 1 e 2 i gadget.
func _posto_tasca(i: int) -> void:
	var c: Button = g.tasca.posti[i]; var b: BattagliaOndate = g._bw(); var id: int = g.tasca._id; var r := Rect2(Vector2.ZERO, c.size); c.draw_rect(r, Color(t.fondo, 0.92)); c.draw_rect(r.grow(-0.5), Color(1, 1, 1, 0.16), false, 1.0)
	if b == null or not b.gadget.has(id): return
	if i == 0:
		var n: int = (b.get_unit(id) as UnitaCarte).scudo if b.giubbotti.get(id, 0) > 0 else 0; var x := Color(t.testo, 1.0 if n > 0 else 0.4); T.icona(c, "scudo", Vector2(20, 17), 19, T.AZZURRO if n > 0 else x); T.scrivi(c, T.TESTO, "%d giubbotto" % n if n > 0 else "senza", Vector2(35, 23), 17, x); return
	var suoi: Array = b.gadget[id]
	if i > suoi.size(): T.scrivi(c, T.TESTO, "—", Vector2(18, 23), 17, Color(t.testo, 0.35)); T.destra(c, T.FORTE, "HJ"[i - 1], Vector2(r.size.x - 9, 23), 15, Color(accento(), 0.35)); return
	var pronto := not b.usabili(b.get_unit(id) as UnitaCarte, suoi[i - 1]).is_empty(); var acceso: bool = g.posa == i - 1 or c.is_hovered()
	if acceso: c.draw_rect(r, Color(accento(), 0.28)); c.draw_rect(r.grow(-1), accento(), false, 2.0)
	c.draw_texture_rect(IconeGadget.gadget(suoi[i - 1]), Rect2(9, 3, 28, 28), false, Color(1, 1, 1, 1.0 if pronto else 0.4)); T.destra(c, T.FORTE, "HJ"[i - 1], Vector2(r.size.x - 9, 23), 15, accento())


func _rimedi() -> void:
	var u: UnitaCarte = g._scelto(); var z: BattagliaZombie = g._z(); var r := Rect2(Vector2.ZERO, rimedi.size); rimedi.draw_rect(r, Color(t.fondo, 0.92)); rimedi.draw_rect(r.grow(-0.5), Color(1, 1, 1, 0.16), false, 1.0)
	if u == null or z == null: return
	var x := 20.0
	for q: Array in [["benda", z.bende], ["disinf", z.antidoti], ["stecca", z.stecche]]: var n: int = q[1].get(u.id, 0); var c := Color(t.testo, 1.0 if n > 0 else 0.35); T.icona(rimedi, q[0], Vector2(x, 17), 20, c); T.scrivi(rimedi, T.FORTE, str(n), Vector2(x + 14, 23), 18, c); x += 45


func _mana(su: BarraMana) -> void:
	var r := Rect2(Vector2.ZERO, su.size); T.piastra(su, tema + "_piastra", r); T.icona(su, "mana", Vector2(23, 17), 25, Color("7ad4ff")); T.scrivi(su, t.nomi, str(roundi(su._vista)), Vector2(40, 25), 22, Color("7ad4ff")); var x := 68.0; var l := (r.size.x - x - 12) / Mana.MASSIMO; var batte := 0.5 + 0.5 * sin(su._t * 6.0)
	for k in Mana.MASSIMO:
		var q := Rect2(x + k * l, 11, l - 3, 12); var pieno := k < floori(su._vista + 0.001); var via := su.costo > 0 and su.ora >= su.costo and k >= su.ora - su.costo and pieno; var manca := su.costo > su.ora and k < su.costo and not pieno
		su.draw_rect(q, T.MANA if pieno else Color(0, 0, 0, 0.55)); su.draw_rect(q.grow(-0.5), Color("a9e4ff") if pieno else (Color(t.poca, 0.9) if manca else Color(0.48, 0.83, 1.0, 0.33)), false, 1.0)
		if via and su.scelto: su.draw_rect(q, Color(1, 1, 1, 0.25 + 0.45 * batte))
		if via: su.draw_rect(Rect2(q.position.x, 26, q.size.x, 2), t.colpi)
	if su._lampo > 0: su.draw_rect(r, Color(0.6, 0.9, 1.0, 0.25 * su._lampo))


func _potere(su: TastoPotere) -> void:
	var r := Rect2(Vector2.ZERO, su.size); T.piastra(su, tema + "_piastra", r)
	if su.quale < 0: T.icona(su, "mana", Vector2(34, 40), 32, Color(1, 1, 1, 0.15)); T.scrivi(su, T.TESTO, "SUPER MOSSA", Vector2(62, 46), 15, Color(t.testo, 0.4)); return
	var v: Dictionary = Mana.ELENCO[su.quale]; var c: Color = IconePoteri.COLORI[su.quale]; var a := 1.0 if su.pronta else 0.5; var batte := 0.5 + 0.5 * sin(su._t * (9.0 if su.mira else 3.2))
	if su._pieno < 1.0: su.draw_rect(Rect2(1, r.size.y - 5, (r.size.x - 2) * su._pieno, 4), Color(T.MANA, 0.8))
	if su.pronta: su.draw_rect(r, Color(c, 0.10 + 0.10 * batte + (0.12 if su.is_hovered() or su.mira else 0.0))); su.draw_rect(r.grow(-1), Color(c.lightened(0.2), 0.55 + 0.45 * batte), false, 2.0)
	su.draw_texture_rect(IconePoteri.di(su.quale), Rect2(9, 18, 44, 44), false, Color(1, 1, 1, a)); T.scrivi(su, T.TESTO, "SCEGLI DOVE" if su.mira else "SUPER MOSSA", Vector2(61, 23), 14, Color(t.testo, a * 0.85)); T.scrivi(su, t.nomi, v.corto, Vector2(61, 48), T.adatta(t.nomi, v.corto, 24, 102), Color(t.testo, a))
	if su.cariche < 1: T.scrivi(su, T.FORTE, "FINITA", Vector2(61, 67), 15, t.poca)
	else: T.icona(su, "mana", Vector2(67, 62), 14, T.MANA if su.mana >= v.mana else t.poca); T.scrivi(su, T.FORTE, "%d" % v.mana, Vector2(76, 67), 15, Color(t.testo, a) if su.mana >= v.mana else t.poca); T.scrivi(su, T.TESTO, "· %d carich%s" % [su.cariche, "e" if su.cariche != 1 else "a"], Vector2(90, 67), 15, Color(t.testo, a))
	T.destra(su, T.FORTE, "T", Vector2(r.size.x - 8, 18), 15, accento())
	if su._lampo > 0: su.draw_rect(r, Color(1, 1, 1, 0.5 * su._lampo))


func _scarta(b: Button) -> void:
	var su := b.is_hovered(); b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(T.MANA, 0.9) if su else Color(t.fondo, 0.92)); T.centro(b, T.TESTO, "SCARTA +%d" % Mana.SCARTO, Vector2(b.size.x / 2, 15), 15, Color(0.03, 0.08, 0.12) if su else Color("7ad4ff"))


## Orde: il conto sta in alto, qui restano la scheda dell'arma trovata e lo striscione.
func _ordine(o: AvvisoOrde) -> void:
	if o._t_arma < AvvisoOrde.SCHEDA_DURA: o._scheda()
	if o._t < AvvisoOrde.DURA:
		var k := smoothstep(0.0, 0.16, o._t) * (1.0 - smoothstep(AvvisoOrde.DURA - 0.5, AvvisoOrde.DURA, o._t)); var buono := o._colore != AvvisoOrde.VIOLA; _strappo(o, Rect2((o.size.x - 760) / 2, o.size.y * 0.27, 760, 88), o._titolo, o._sotto, not buono, "luna" if not buono else "sole", k)


# --- striscioni

## Grande, in mezzo, due secondi. Non ferma niente e non prende clic.
func striscione(titolo: String, sotto := "", ro := false, icona := "") -> void: _s = {titolo = titolo, sotto = sotto, ro = ro, icona = icona, t = 0.0}; queue_redraw()


func _draw() -> void:
	if _s.is_empty() or g.cover.visible or g.decisivo.attivo or g.apertura.attiva: return
	var k := smoothstep(0.0, 0.14, _s.t) * (1.0 - smoothstep(DURA - 0.45, DURA, _s.t)); var l := 860.0 if tema == "dm" else 760.0; _strappo(self, Rect2((get_viewport_rect().size.x - l) / 2, get_viewport_rect().size.y * 0.27, l, 88), _s.titolo, _s.sotto, _s.ro, _s.icona, k)


func _strappo(su: CanvasItem, r: Rect2, titolo: String, sotto: String, ro: bool, icona: String, a: float) -> void:
	if a <= 0.01: return
	var velo := Color(1, 1, 1, a); var c: Color = (Color("ff6a52") if ro else t.testo); c.a = a; var n := tema + "_striscione" + ("_ro" if ro and tema in ["zombie", "dm"] else ""); T.pezzo(su, n, r, velo); var y := r.get_center().y
	if tema == "est": for lato in [r.position.y, r.end.y - 3]: su.draw_rect(Rect2(r.position.x, lato, r.size.x, 3), Color(t.poca if ro else EstrazioneHud.LUCE, a))
	if tema == "est" and not ro: c = Color("6dffad"); c.a = a
	if tema == "dif":
		var spia := "rossa" if ro and icona != "luna" else ("blu" if icona == "luna" else "ambra"); var m := Vector2(r.position.x + 56, y); T.pezzo(su, "dif_spia_" + spia, Rect2(m - Vector2(31, 31), Vector2(62, 62)), velo); T.icona(su, icona if icona != "" else "generatore", m, 32, Color(0.07, 0.06, 0.05, a))
		var ls := T.largo(T.TESTO, sotto, 22); T.scrivi(su, t.titoli, titolo, Vector2(r.position.x + 106, y + 17), T.adatta(t.titoli, titolo, 46, r.size.x - 150 - ls), c); T.destra(su, T.TESTO, sotto, Vector2(r.end.x - 28, y + 8), 22, Color(t.testo, a)); return
	var corpo: int = {zombie = 44, dm = 62, inc = 50, est = 42}[tema]; var f: Font = T.MANO if tema == "zombie" else T.TESTO; var cs := 28 if tema == "zombie" else 21; var lt := T.largo(f, sotto, cs); corpo = T.adatta(t.titoli, titolo, corpo, r.size.x - 130 - lt); var l := T.largo(t.titoli, titolo, corpo); var x := r.get_center().x - (l + 20 + lt) / 2
	T.scrivi(su, t.titoli, titolo, Vector2(x, y + corpo * 0.36), corpo, c); T.scrivi(su, f, sotto, Vector2(x + l + 20, y + cs * 0.36), cs, Color(t.accento if tema == "zombie" else t.testo, a))


# --- sopra le teste

## s: dove finisce la testa. Simbolo del ruolo, vita, azioni: niente altro, il resto sta nella scheda.
func etichetta(p: Pedina, u: UnitaCarte, s: Vector2, scudo: int, giub: int) -> void:
	var su: Control = g.over; var mio: bool = u.team == g.viewer; var az: int = g._scheda(u).azioni if mio and g.battle.current_team == g.viewer and not g.battle.is_over else -1; var tutte := maxi(Unit.MAX_AP, az); var nome := (g.NAMES[u.role] as String).to_upper() if tema == "est" else ""; var ln := T.largo(T.FORTE, nome, 15) - 12 if nome != "" else 0.0; var lv := u.max_hp * 8.0 + scudo * 8.0 + giub * 4.0; var l := 28 + ln + lv + (6 + tutte * 9 if az >= 0 else 0); var r := Rect2(roundf(s.x - l / 2), roundf(s.y - 19), l, 19)
	su.draw_rect(r, t.fondo)
	if u.id == g.selected: su.draw_rect(r.grow(1), accento(), false, 2.0)
	if nome != "": T.scrivi(su, T.FORTE, nome, r.position + Vector2(7, 15), 15, Color("e6efe8") if u.team == 0 else Color("ffb3a6"))
	else: T.ruolo(su, u.role, r.position + Vector2(13, 9.5), 15, Color("a9d2ff") if u.team == 0 else Color("ff8478"))
	var x := r.position.x + 24 + ln; var y := r.position.y + 6.5
	for k in u.max_hp: su.draw_rect(Rect2(x + k * 8, y, 7, 6), (t.vita if p.hp > 2 else t.poca) if k < p.hp else Color(0, 0, 0, 0.6))
	x += u.max_hp * 8
	for k in scudo: su.draw_rect(Rect2(x + k * 8, y, 7, 6), T.AZZURRO)
	x += scudo * 8
	for k in giub: su.draw_rect(Rect2(x + k * 4, y, 3, 6), Stile.GIUBBOTTO)
	x += giub * 4 + 5
	if az >= 0: for k in tutte: su.draw_rect(Rect2(x + k * 9, y - 0.5, 7, 7), t.colpi if k < az else Color(1, 1, 1, 0.20))
	var e: String = g._effetti(u).strip_edges()
	if e != "": T.centro(su, T.FORTE, e, Vector2(s.x, r.position.y - 5), 15, Color.WHITE, 5)


## Un morto: chi e e quanto regge. Il nome intero solo sotto il mouse, o se e un capo.
func etichetta_morto(p: Pedina, u: UnitaZombie, s: Vector2) -> void:
	var su: Control = g.over; var c := IconeMorti.colore(u); var capo := u.boss(); var passo := 12.0 if capo else 10.0; var l := 34 + u.max_hp * passo; var r := Rect2(roundf(s.x - l / 2), roundf(s.y - 19), l, 19); su.draw_rect(r, t.fondo); IconeMorti.disegna(su, u, r.position + Vector2(15, 9), 32 if capo else 26)
	for k in u.max_hp: su.draw_rect(Rect2(r.position.x + 30 + k * passo, r.position.y + 6.5, passo - 1, 6), c if k < p.hp else Color(0, 0, 0, 0.6))
	var e: String = g._effetti(u).strip_edges(); var n := (u.nome().to_upper() if capo or g.hover == u.cell else "")
	if n != "" and e != "": n += "  "
	if n + e != "": T.centro(su, T.FORTE, n + e, Vector2(s.x, r.position.y - 5), 17 if capo else 15, c.lightened(0.25), 5)


## Le parole in mezzo alla mappa (CASSA, PORTA CHIUSA...).
func parola(s: String, m: Vector2, corpo: int, c: Color) -> void: if uscite == null or not uscite.parola(s, m): T.centro(g.over, T.FORTE, s, m, corpo + 3, c, 5)


## I tasti che non hanno un pulsante: si leggono in pausa.
func tasti_pausa() -> String:
	var r := ["CLIC scegli, muovi, spara", "1-%d operatore" % g.cards.filter(func(c: Control) -> bool: return c.visible).size(), "WASD sposta la vista", "Q E ruota", "ROTELLA zoom"]
	return "   ·   ".join(PackedStringArray(r.map(func(s: String) -> String: return Lingua.t(s)))) + ("\n" + Lingua.t("I zaino e ferite") if _morti() else "")

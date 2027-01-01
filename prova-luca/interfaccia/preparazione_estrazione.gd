class_name PreparazioneEstrazione
extends Control
## IL COMANDO (idea di Nicholas, 27/12/2026): la base dell'Estrazione, dove finisce quello che si riporta a casa e da dove si parte. Sostituisce la finestra dell'armadio, con le stesse regole.
## Da fuori si vede tutta la base: un click su una stanza e ci si entra. Il 3D e in interfaccia/comando/, qui ci sono i comandi e le scritte.
## Il quadro in basso e la squadra: click su un operatore = e lui che si veste. Click su un'arma al muro o su una cosa negli scaffali = la prende lui. Click su una cosa che indossa = torna al suo posto.
## INIZIA porta via dall'armadio quello che hanno addosso: da li in poi e in gioco.
## In due (28/12/2026) sotto ogni operatore c'e chi lo comanda. Online ognuno veste solo i suoi, dal suo armadio, e preme SONO PRONTO: vedi partita/partita_spedizione.gd. Con scegli_missione() c'e solo l'Ufficio: la sceglie chi ospita, prima di aprire la stanza.

signal pronta
signal indietro
signal pronto(posti: Array)      # online: i miei sono vestiti
signal scelta(id: String)        # chi ospita ha scelto la missione

var VERDE := Color(0.45, 1.0, 0.62)     # il colore del posto: il Covo del Bottino (interfaccia/covo/preparazione_bottino.gd) ha il suo, e le sue stanze
var STANZE: Array = ["base", "camerata", "armeria", "magazzino", "ufficio", "cortile"]
var NOMI: Dictionary = {"base": "IL COMANDO", "camerata": "CAMERATA", "armeria": "ARMERIA", "magazzino": "MAGAZZINO", "ufficio": "UFFICIO", "cortile": "CORTILE"}
const ALTO := 176.0              # il quadro della squadra
const SOTTO := 78.0              # la riga dei pulsanti
const BORDO := 24.0

const Coppia := preload("res://partita/partita_coppia.gd")

var armadio: Armadio
var storia := {}
var scelto := 0
var scena: ComandoScena                  # nasce la prima volta che si apre
var operatori: Array[Button] = []
var slot: Array[Button] = []             # per operatore, di fila: arma, seconda arma, tasche
var stanze := {}                         # nome -> il pulsante sopra la casa
var schede := {}                         # nome -> la linguetta in basso
var cose: Array[Button] = []             # una per ogni arma al muro e per ogni ripiano pieno. meta "cosa": nome dell'arma o Carte.Id
var fogli: Array[Button] = []            # le tre storie
var soldati: Array[Button] = []          # in camerata, sopra ognuno
var inizia := Button.new()
var btn_indietro := Button.new()
var riponi := Button.new()
var _quadro := TextureRect.new()
var _buio := ColorRect.new()
var _sopra := Control.new()              # i pulsanti appoggiati al 3D
var _carta := Control.new()              # titolo, scritte, fondi
var _squadra := Control.new()
var due := {}                            # in piu giocatori: {divisi, nomi} e online anche {miei, storia}. Vuoto da soli
var _solo_missione := false
var _aspetto := false                    # online: ho detto che sono pronto
var _altro_pronto := false
var _nota := ""
var _avviso := 0.0                       # finche dura, la nota non la cambia nessuno
var _mosso := 0.0                        # quanto si e trascinato: oltre un po' non e piu un click
var _spento := false
var _tornano := false                    # il viaggio di adesso e un ritorno
var _notte := AudioStreamPlayer.new()    # il cortile: vento, grilli, generatore
var _fuoco := AudioStreamPlayer.new()


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void: visible = false; theme = Stile.tema(); z_index = 20; mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var nero := ColorRect.new(); nero.color = Color(0.007, 0.009, 0.012); nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _buio.color = Color(0.004, 0.006, 0.006, 0.0)
	for c: Control in [nero, _quadro, _buio, _sopra, _carta, _squadra]: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c)
	_carta.draw.connect(_disegna_carta); _squadra.draw.connect(_disegna_fondo_squadra)
	for i in Estrazione.ASPETTI.size():
		operatori.append(_casella(_squadra, _disegna_operatore.bind(i), _scegli.bind(i)))
		for k in 2 + Estrazione.TASCHE: slot.append(_casella(_squadra, (_disegna_arma if k < 2 else _disegna_tasca).bind(i, k if k < 2 else k - 2), _togli.bind(i, k)))
	for s: String in STANZE:
		if s != "base": stanze[s] = _casella(_sopra, _disegna_stanza.bind(s), _entra.bind(s))
		schede[s] = _casella(self, _disegna_scheda.bind(s), _entra.bind(s))
	for i in Estrazione.ASPETTI.size(): soldati.append(_casella(_sopra, _disegna_soldato.bind(i), _scegli.bind(i)))
	for i in _missioni().size(): fogli.append(_casella(_sopra, _disegna_foglio.bind(i), _storia.bind(i)))
	for x in [[btn_indietro, "INDIETRO", _torna], [inizia, _INIZIA, _parti], [riponi, "RIPONI TUTTO", _riponi]]:
		var b: Button = x[0]; b.text = x[1]; b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 20 if b != riponi else 14); b.pressed.connect(x[2]); add_child(b); b.add_theme_stylebox_override("focus", Stile.scatola(Color(0.12, 0.14, 0.17, 0.4), VERDE))
	riponi.mouse_entered.connect(_dice.bind("Tutti rimettono a posto quello che indossano, e restano con la pistola di servizio."))
	for s: AudioStreamPlayer in [_notte, _fuoco]: s.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"; add_child(s)
	visibility_changed.connect(_acceso); resized.connect(_disponi)


func _casella(su: Node, disegna: Callable, premi: Callable) -> Button:
	var b := Button.new(); b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.draw.connect(disegna); b.pressed.connect(func() -> void: if _mosso < 12.0: premi.call())
	b.mouse_entered.connect(func() -> void: if _ag(): _ag().ui_hover()); su.add_child(b); return b


## Mentre si guarda il Comando la scena che sta dietro non si vede: non la si disegna.
func _acceso() -> void:
	var si := is_visible_in_tree(); var vp := get_viewport() if is_inside_tree() else null
	if scena != null: scena.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED
	if vp != null and si != _spento: _spento = si; vp.disable_3d = si
	if si and _ag() != null and not _notte.playing: _ag()._loop_su(_notte, "amb_avamposto", -8.0); _ag()._loop_su(_fuoco, "comando_fuoco", -30.0)
	elif not si: _notte.stop(); _fuoco.stop()


func _exit_tree() -> void: if _spento: _spento = false; get_viewport().disable_3d = false


# --- scelte

## torna: si rientra adesso da una spedizione, e prima si guarda chi scende dal mezzo.
func apri(a: Armadio, torna := false, in_due := {}, missione := false) -> void:
	due = in_due; _solo_missione = missione; _aspetto = false; _altro_pronto = false; armadio = a; var tornata := a.recupera(); storia = _proposta(); scelto = 0
	if _online(): storia = Estrazione.storia(due.storia); scelto = due.miei[0]
	_riponi_degli_altri()
	if scena != null and scena.quanti != Battle.IN_SQUADRA: scena.queue_free(); scena = null   # dal tre al due, o al contrario: sei brande o cinque
	if scena == null: scena = _nuova_scena(); scena.size = Vector2i(1600, 900); add_child(scena); _quadro.texture = scena.get_texture(); scena.viaggio.finito.connect(_arrivati)
	visible = true; _acceso(); _misura(); scena.viaggio.riponi(); scena.scegli(scelto); scena.vai("ufficio" if missione else "base", true); inizia.text = "AVANTI" if missione else ("SONO PRONTO" if _online() else _INIZIA); scena.segna_storia(storia.id); _aggiorna(); _disponi(); _consiglio()
	if tornata: _dice("L'ultima spedizione si è interrotta: quello che era partito da casa è tornato nell'armadio.", 9.0)
	inizia.disabled = false; inizia.grab_focus()
	if torna and a.ultimi.size() == Battle.IN_SQUADRA: _tornano = true; scena.viaggio.torna(a.ultimi); _buio.color.a = 1.0; _disponi()


func _suona(nome := "") -> void:
	if _ag() == null: return
	if nome == "": _ag().ui_click()
	else: _ag().suona(nome)


func _entra(s: String) -> void:
	_suona(); scena.vai(s); _disponi(); _consiglio(); schede[s].grab_focus()


func _scegli(i: int) -> void:
	if not _mio(i): _suona(); _dice("%s lo veste %s, dal suo Comando." % [_nome(i), _chi_lo_veste(i)], 3.0); return
	scelto = i; scena.scegli(i); _suona(); _aggiorna(); _consiglio()


func _storia(i: int) -> void:
	if _online(): _suona(); _dice("La missione l'ha scelta chi ha aperto la stanza.", 3.0); return
	storia = _missioni()[i]; scena.segna_storia(storia.id); _suona(); _aggiorna()


func _togli(i: int, k: int) -> void:
	if not _mio(i): _scegli(i); return
	if _aspetto: _fermo(); return
	scelto = i; scena.scegli(i); var fatto := armadio.togli_arma(i, ["arma", "altra"][k]) if k < 2 else armadio.togli_roba(i, k - 2)
	if fatto: armadio.salva(); _suona("equipaggiamento")
	else: _suona()
	_aggiorna(); _consiglio()


func _riponi() -> void:
	if _aspetto: _fermo(); return
	for i in armadio.posti.size():
		if not _mio(i): continue
		for k in 2: armadio.togli_arma(i, "arma")
		while armadio.togli_roba(i, 0): pass
	armadio.salva(); _suona("equipaggiamento"); _aggiorna()


func _prendi_arma(nome: String) -> void:
	if _aspetto: _fermo(); return
	if armadio.dai_arma(scelto, nome): armadio.salva(); _suona("equipaggiamento")
	_aggiorna()


func _prendi_roba(id: int) -> void:
	if _aspetto: _fermo(); return
	var si := armadio.dai_roba(scelto, id)
	if si: armadio.salva(); _suona("equipaggiamento")
	_aggiorna()
	if not si: _dice("%s ha le tasche piene: prima rimetti qualcosa nell'armadio." % _nome(scelto), 3.0)


## INIZIA: la squadra sale e il mezzo esce dal cancello. Poi si entra in gioco (_via). L'armadio cambia solo li: chi chiude il gioco adesso non ha perso niente.
func _parti() -> void:
	if scena.viaggio.attivo() or _aspetto: return
	if _solo_missione: _suona(); visible = false; scelta.emit(storia.id); return
	if _online(): _suona(); aspetta(); pronto.emit(_vestiti_miei()); return
	_suona(); _tornano = false; scena.viaggio.parti(); _disponi()


func _arrivati() -> void:
	if _tornano: _tornano = false; _disponi(); _consiglio(); inizia.grab_focus()
	elif _online(): visible = false; scena.viaggio.riponi(); pronta.emit()
	else: _via()


func _in_viaggio() -> bool: return scena != null and scena.viaggio.attivo()


func _via() -> void:
	scena.viaggio.riponi()
	_suona(); var partita := load("res://partita/partita_estrazione.gd"); partita.prossima = {armadio = armadio, equip = armadio.parte(), storia = storia.id}; visible = false; pronta.emit()


func _indietro() -> void: _suona(); visible = false; indietro.emit()


## Da una stanza si torna a guardare tutta la base; da li si esce.
func _torna() -> void:
	if scena.vista != "base" and not _solo_missione: _entra("base")
	else: _indietro()


func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or scena == null: return
	if _in_viaggio():
		if (ev is InputEventKey or ev is InputEventMouseButton) and ev.pressed and not ev.is_echo(): scena.viaggio.salta()
		get_viewport().set_input_as_handled(); return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE: _torna(); get_viewport().set_input_as_handled()
		elif ev.keycode >= KEY_1 and ev.keycode < KEY_1 + Battle.IN_SQUADRA: _scegli(ev.keycode - KEY_1); get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton and ev.pressed: _mosso = 0.0
	elif ev is InputEventMouseMotion:
		scena.mouse = (ev.position / size * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
		if ev.button_mask != 0: _mosso += absf(ev.relative.x); if scena.vista == "base" and scena.ferma(): scena.giro = clampf(scena.giro - ev.relative.x * 0.0035, -0.62, 0.62)


func _process(dt: float) -> void:
	if not is_visible_in_tree() or scena == null: return
	_misura(); scena.passa(minf(dt, 0.1)); _buio.color.a = scena.buio * (1.0 if scena.viaggio.attivo() else 0.96); _fuoco.volume_db = lerpf(_fuoco.volume_db, -3.0 if scena.vista in ["base", "cortile"] or _in_viaggio() else -17.0, minf(dt * 4.0, 1.0)); _avviso = maxf(_avviso - dt, 0.0); _segui()


# --- in due

func _online() -> bool: return due.has("miei")
func _mio(i: int) -> bool: return not _online() or i in due.miei
## Online: chi ospita veste anche quello del computer.
func _chi_lo_veste(i: int) -> String: var chi: int = due.divisi[i]; return due.nomi[chi if Giocatori.e_persona(chi) else 0]
func _fermo() -> void: _dice("Hai già detto che sei pronto: si parte appena lo sono anche gli altri." if due.nomi.size() > 2 else "Hai già detto che sei pronto: si parte appena lo è anche %s." % _altri()[0], 3.0)
func dice(s: String) -> void: _dice(s, 9999.0 if s != "" else 0.01)


## Online quello che avevo messo addosso a chi adesso comanda un altro torna sugli scaffali: cosi lo posso dare ai miei. E quello del sesto, quando si gioca in cinque.
func _riponi_degli_altri() -> void:
	for i in armadio.posti.size():
		if i < Battle.IN_SQUADRA and _mio(i): continue
		for k in 2: armadio.togli_arma(i, "arma")
		while armadio.togli_roba(i, 0): pass
	armadio.salva()


func _altri() -> Array: return range(due.nomi.size()).filter(func(k: int) -> bool: return k not in due.miei.map(func(i: int) -> int: return due.divisi[i])).map(func(k: int) -> String: return due.nomi[k])
## mancano: chi si sta ancora vestendo.
func aspetta(mancano: Array = _altri()) -> void:
	_aspetto = true; inizia.text = "ASPETTO %s" % Coppia.elenco(mancano).to_upper(); inizia.disabled = true; _aggiorna()
	_dice("Sei pronto. %s si sta ancora vestendo." % mancano[0] if mancano.size() == 1 else "Sei pronto. %s si stanno ancora vestendo." % Coppia.elenco(mancano), 9999.0)
func dice_altro(pronti: Array = _altri()) -> void:
	_altro_pronto = true; _dice("%s è pronto e aspetta te." % pronti[0] if pronti.size() == 1 else "%s sono pronti e aspettano te." % Coppia.elenco(pronti), 9999.0)


## Tutti pronti: la squadra sale e si parte. Torna quando e il momento di entrare in gioco.
func partono() -> void:
	if not visible: return
	_aspetto = false; _avviso = 0.0; _tornano = false; scena.viaggio.parti(); _disponi(); await pronta


## Chi lo comanda, nel suo colore: [nome, colore]. Vuoto da soli.
func _di_chi(i: int) -> Array:
	if due.is_empty() or i >= due.divisi.size(): return []
	var chi: int = due.divisi[i]; return [str(due.nomi[chi] if Giocatori.e_persona(chi) else "Computer").to_upper(), Giocatori.colore(chi)]


# --- posti

func _misura() -> void:
	var vp := get_viewport(); var fitto := minf(vp.get_screen_transform().get_scale().y, 1.6); var pixel := Vector2i((size * fitto).max(Vector2(8, 8)))
	if scena.size != pixel: scena.size = pixel
	scena.scaling_3d_scale = vp.scaling_3d_scale; scena.msaa_3d = vp.msaa_3d


func _con_squadra() -> bool: return scena != null and not _in_viaggio() and scena.vista in _CON_SQUADRA


func _disponi() -> void:
	if scena == null: return
	var y := size.y - SOTTO + 6; var a := SOTTO - BORDO; btn_indietro.position = Vector2(BORDO, y); btn_indietro.size = Vector2(190, a); inizia.size = Vector2(370, a); inizia.position = Vector2(size.x - BORDO - 370, y)
	var da := BORDO + 202; var largo := (size.x - BORDO - 382 - da) / STANZE.size()
	for i in STANZE.size(): var b: Button = schede[STANZE[i]]; b.position = Vector2(da + i * largo, y); b.size = Vector2(largo - 6, a)
	for b: Button in [btn_indietro, inizia]: b.visible = not _in_viaggio()
	for b: Button in schede.values(): b.visible = not _in_viaggio() and not _solo_missione
	btn_indietro.text = "ESCI" if _online() and scena.vista == "base" else "INDIETRO"
	_squadra.visible = _con_squadra(); var quanti := Battle.IN_SQUADRA; var col := (size.x - BORDO * 2 - 10.0 * (quanti - 1)) / quanti; var su := size.y - SOTTO - ALTO - 2
	riponi.visible = _squadra.visible; riponi.size = Vector2(170, 32); riponi.position = Vector2(size.x - BORDO - 170, su - 40)
	for i in operatori.size():
		operatori[i].visible = i < quanti
		for k in 2 + Estrazione.TASCHE: _bottone_disegnato(i, k).visible = i < quanti
		if i >= quanti: continue
		var x := BORDO + i * (col + 10); operatori[i].position = Vector2(x, su); operatori[i].size = Vector2(col, 78)
		for k in 2: var b := _bottone_disegnato(i, k); b.position = Vector2(x + k * (col + 4) / 2, su + 82); b.size = Vector2((col - 4) / 2, 52)
		var t := (col + 4) / Estrazione.TASCHE
		for k in Estrazione.TASCHE: var b := _bottone_disegnato(i, 2 + k); b.position = Vector2(x + k * t, su + 138); b.size = Vector2(t - 4, 34)
	for l: Array in [[fogli, "ufficio"], [soldati, "camerata"]]: for b: Button in l[0]: b.visible = scena.vista == l[1] and (l[0] != soldati or soldati.find(b) < quanti)
	for s: String in stanze: stanze[s].visible = scena.vista == "base"
	for b in cose: b.visible = scena.vista == b.get_meta("stanza")
	_segui(); _ridisegna()


## I pulsanti sopra il 3D seguono la camera. Mentre ci si sposta non si clicca niente.
func _segui() -> void:
	_sopra.visible = scena.ferma() and not _in_viaggio()
	if _in_viaggio(): _carta.queue_redraw()
	if not _sopra.visible: return
	if scena.vista == "base": for s: String in stanze: _posa(stanze[s], scena._viste()[s].scatola)
	elif scena.vista == "camerata": for i in scena.pedine.size(): _posa(soldati[i], scena.sagoma(i))
	elif scena.vista == "ufficio": for i in fogli.size(): _posa(fogli[i], scena.fogli[i])
	else: for b in cose: if b.visible: _posa(b, b.get_meta("scatola"))
	_carta.queue_redraw()


func _posa(b: Button, s: AABB) -> void:
	var r := scena.rettangolo(s); var k := size.x / scena.size.x; b.position = r.position * k
	if not b.size.is_equal_approx(r.size * k): b.size = r.size * k; b.queue_redraw()


# --- disegno

func _nome(i: int) -> String: return Estrazione.NOMI[Estrazione.ASPETTI[i]]
static func _numeri(n: String) -> String: var a: Dictionary = Armeria.ARMI[n]; return "%s: danno %d, ai ripari %d, mira %d%%, gittata %d, movimento %d%s" % [a.nome, a.danno, a.coperto, a.mira, a.gittata, maxi(1, Estrazione.PASSO + a.passo), ", silenziata" if a.muta else ""]


func _dice(s: String, dura := 0.0) -> void:
	if _avviso > 0.0 and dura == 0.0: return
	_nota = s; _avviso = dura; _carta.queue_redraw()


func _consiglio() -> void:
	var chi := _nome(scelto); var testo := ""
	match scena.vista:
		"base": testo = "Clicca una stanza per entrare. Trascina per girare intorno alla base."
		"camerata": testo = "Clicca un operatore per scegliere chi si veste. Chi non torna da una spedizione perde tutto quello che ha addosso."
		"armeria": testo = "Il muro è vuoto: le armi che portate fuori vivi finiscono qui. Per ora si parte con le pistole di servizio." if armadio.armi.is_empty() else "Si veste %s: clicca un'arma per dargliela, clicca quello che indossa per rimetterla a posto." % chi
		"magazzino": testo = "Gli scaffali sono vuoti: la roba che portate fuori vivi finisce qui." if armadio.roba.is_empty() else "Si veste %s: clicca una cosa per dargliela, clicca quello che indossa per rimetterla a posto." % chi
		"ufficio": testo = "Clicca un foglio sulla lavagna per scegliere la missione." if not _online() else "La missione l'ha scelta chi ha aperto la stanza."
		"cortile": testo = "Quello che hanno addosso parte con loro, e torna solo con chi esce vivo."
	if _online() and scena.vista == "base": testo = "Vesti i tuoi, poi premi SONO PRONTO. Quello che portano fuori torna nel tuo armadio."
	_dice(testo)


# --- quello che cambia nel Covo

var _INIZIA := "INIZIA LA SPEDIZIONE"
var _MISSIONE := "MISSIONE"
var _CONTI := "SPEDIZIONI %d, USCITI %d, PERSI %d"
var _CON_SQUADRA: Array = ["camerata", "armeria", "magazzino", "cortile"]
func _missioni() -> Array: return Estrazione.STORIE
func _proposta() -> Dictionary: return Estrazione.STORIE.pick_random()
func _nuova_scena() -> ComandoScena: return ComandoScena.new()
func _vestiti_miei() -> Array: return armadio.posti.slice(0, Battle.IN_SQUADRA).duplicate(true)   # il sesto posto conta solo in tre
func _doti_di(_i: int) -> Dictionary: return {}


static func _somma(d: Dictionary) -> int: return d.values().reduce(func(a: int, b: int) -> int: return a + b, 0)


func _aggiorna() -> void:
	scena.aggiorna(armadio)
	for b in cose: b.queue_free()
	cose.clear()
	for x in scena.armi: _cosa("armeria", x.nome, x.scatola, x.prima, _prendi_arma, _numeri(x.nome))
	for x in scena.roba: var v: Dictionary = Carte.ELENCO[x.id]; _cosa("magazzino", x.id, x.scatola, true, _prendi_roba, "%s: %s %s. %s" % [v.nome, v.valore, v.unita.to_lower(), v.testo])
	_segui(); _ridisegna()


func _cosa(stanza: String, quale: Variant, scatola: AABB, prima: bool, premi: Callable, dice: String) -> void:
	var b := _casella(_sopra, Callable(self, "_niente"), premi.bind(quale)); b.draw.disconnect(_niente); b.draw.connect(func() -> void: _disegna_cosa(b, quale, prima)); b.mouse_entered.connect(_dice.bind(dice)); b.focus_entered.connect(_dice.bind(dice)); b.mouse_exited.connect(_consiglio)
	b.set_meta("cosa", quale); b.set_meta("stanza", stanza); b.set_meta("scatola", scatola); b.visible = scena.vista == stanza; cose.append(b)


func _niente() -> void: pass


func _ridisegna() -> void:
	for b: Button in operatori + slot + soldati + fogli + cose + stanze.values() + schede.values(): b.queue_redraw()
	_carta.queue_redraw(); _squadra.queue_redraw()


func _bottone_disegnato(i: int, k: int) -> Button: return slot[i * (2 + Estrazione.TASCHE) + k]


## Una targhetta scura con il bordo verde a sinistra: nome sopra, una riga sotto.
func _targa(su: CanvasItem, p: Vector2, titolo: String, sotto: String, acceso: bool, corpo := 20) -> void:
	var w := maxf(Stile.largo(Stile.TITOLI, titolo, corpo), Stile.largo(Stile.PIANO, sotto, corpo - 5) if sotto != "" else 0.0) + 26; var h := corpo + 12.0 + (corpo if sotto != "" else 0); var r := Rect2(p - Vector2(w / 2, 0), Vector2(w, h))
	su.draw_rect(r, Color(0.02, 0.028, 0.025, 0.93 if acceso else 0.80)); su.draw_rect(Rect2(r.position, Vector2(4, h)), VERDE if acceso else Color(VERDE, 0.55)); if acceso: su.draw_rect(r, Color(VERDE, 0.7), false, 1.0)
	Stile.scrivi(su, Stile.TITOLI, titolo, r.position + Vector2(15, corpo + 3), corpo, VERDE if acceso else Stile.CHIARO, 3)
	if sotto != "": Stile.scrivi(su, Stile.PIANO, sotto, r.position + Vector2(15, corpo * 2 + 3), corpo - 5, Stile.CHIARO if acceso else Stile.GRIGIO, 3)


func _angoli(b: Button, c: Color) -> void:
	var l := minf(minf(b.size.x, b.size.y) * 0.22, 26.0)
	for q: Array in [[Vector2.ZERO, 1, 1], [Vector2(b.size.x, 0), -1, 1], [Vector2(0, b.size.y), 1, -1], [b.size, -1, -1]]: b.draw_line(q[0], q[0] + Vector2(l * q[1], 0), c, 2.5); b.draw_line(q[0], q[0] + Vector2(0, l * q[2]), c, 2.5)


func _sotto_mouse(b: Button) -> bool: return b.is_hovered() or b.has_focus()


func _disegna_stanza(s: String) -> void:
	var b: Button = stanze[s]; var si := _sotto_mouse(b); var sotto := _sotto(s)
	if si: b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(VERDE, 0.06)); _angoli(b, VERDE)
	_targa(b, Vector2(b.size.x / 2, b.size.y - 54 if s == "cortile" else -26.0), NOMI[s], sotto, si, 18)


func _sotto(s: String) -> String:
	var sotto := ""
	match s:
		"camerata": var fermi := armadio.ultimi.count(false); sotto = ("cinque operatori" if Battle.IN_SQUADRA < 6 else "sei operatori") if fermi == 0 else ("una branda vuota" if fermi == 1 else "%d brande vuote" % fermi)
		"armeria": var n := _somma(armadio.armi); sotto = "ancora vuota" if n == 0 else ("1 arma" if n == 1 else "%d armi" % n)
		"magazzino": var n := _somma(armadio.roba); sotto = ("" if armadio.soldi > 0 else "ancora vuoto") if n == 0 else ("1 cosa" if n == 1 else "%d cose" % n); if armadio.soldi > 0: sotto += ("  ·  " if n > 0 else "") + ("1 sacco di soldi" if armadio.soldi == 1 else "%d sacchi di soldi" % armadio.soldi)
		"ufficio": sotto = "la missione" if _online() else "scegli la missione"
		"cortile": sotto = "da qui si parte"
	return sotto


func _disegna_scheda(s: String) -> void:
	var b: Button = schede[s]; var qui: bool = scena != null and scena.vista == s; var si := _sotto_mouse(b); var r := Rect2(Vector2.ZERO, b.size)
	b.draw_rect(r, Color(0.05, 0.075, 0.065, 0.95) if qui else Color(Stile.FONDO, 0.92)); b.draw_rect(Rect2(0, 0, b.size.x, 3), VERDE if qui else Color(VERDE, 0.55 if si else 0.18)); if si: b.draw_rect(r, Color(VERDE, 0.6), false, 1.0)
	var t: String = "LA BASE" if s == "base" else NOMI[s]; var corpo := 17
	while corpo > 10 and Stile.largo(Stile.TITOLI, t, corpo) > b.size.x - 12: corpo -= 1
	Stile.centro(b, Stile.TITOLI, t, b.size / 2 + Vector2(0, 7), corpo, VERDE if qui else (Stile.CHIARO if si else Stile.GRIGIO), 3)


func _disegna_soldato(i: int) -> void:
	var b := soldati[i]; var si := _sotto_mouse(b); if si or i == scelto: _angoli(b, VERDE if i == scelto else Stile.CHIARO)
	_targa(b, Vector2(b.size.x / 2, b.size.y + 4), _nome(i).to_upper(), "", i == scelto or si, 14)


func _disegna_foglio(i: int) -> void:
	var b := fogli[i]; var qui: bool = storia.get("id", "") == _missioni()[i].id
	if qui or _sotto_mouse(b): _angoli(b, VERDE if qui else Stile.CHIARO)


func _disegna_cosa(b: Button, quale: Variant, prima: bool) -> void:
	var si := _sotto_mouse(b); if si: b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(VERDE, 0.07)); _angoli(b, VERDE)
	if not prima and not si: return
	var n: int = armadio.armi.get(quale, 0) if quale is String else armadio.roba.get(quale, 0); var t: String = Armeria.ARMI[quale].nome if quale is String else Carte.ELENCO[quale].nome.to_upper()
	if n < 1: return
	t += "  x%d" % n if n > 1 else ""; var corpo := 13
	while corpo > 9 and Stile.largo(Stile.TITOLI, t, corpo) + 20 > b.size.x: corpo -= 1
	_targa(b, Vector2(b.size.x / 2, b.size.y - 12), t, "", si, corpo)


func _disegna_carta() -> void:
	if scena == null or armadio == null: return
	if _in_viaggio(): _disegna_viaggio(); return
	var c := _carta; var v := scena.vista
	for i in 8: c.draw_rect(Rect2(0, i * 15, size.x, 15), Color(0.0, 0.004, 0.003, 0.55 * (1.0 - i / 8.0)))
	Stile.scrivi(c, Stile.TITOLI, NOMI[v], Vector2(BORDO + 6, 56), 42, VERDE if v == "base" else Stile.CHIARO, 6)
	var conti := _CONTI % [armadio.conti.spedizioni, armadio.conti.usciti, armadio.conti.caduti]; Stile.scrivi(c, Stile.PIANO, conti, Vector2(size.x - BORDO - 6 - Stile.largo(Stile.PIANO, conti, 17), 40), 17, Stile.GRIGIO, 4)
	_scrivi_soldi()
	Stile.scrivi(c, Stile.PIANO, _MISSIONE, Vector2(BORDO + 8, 86), 15, Stile.GRIGIO, 4); Stile.scrivi(c, Stile.TITOLI, storia.titolo, Vector2(BORDO + 16 + Stile.largo(Stile.PIANO, _MISSIONE, 15), 86), 16, Stile.ORO, 4)
	if v == "ufficio": _disegna_missione()
	var y := size.y - SOTTO - (ALTO + 22 if _con_squadra() else (162.0 if v == "ufficio" else 14.0)); var w := Stile.largo(Stile.PIANO, _nota, 17); var x := BORDO if _con_squadra() else (size.x - w - 32) / 2
	c.draw_rect(Rect2(x, y - 22, w + 32, 34), Color(0.02, 0.028, 0.025, 0.86)); c.draw_rect(Rect2(x, y - 22, 4, 34), Stile.ORO if _avviso > 0.0 else Color(VERDE, 0.7)); Stile.scrivi(c, Stile.PIANO, _nota, Vector2(x + 16, y), 17, Stile.CHIARO, 3)


func _scrivi_soldi() -> void:
	if armadio.soldi > 0: var s := "SACCHI DI SOLDI %d" % armadio.soldi; Stile.scrivi(_carta, Stile.PIANO, s, Vector2(size.x - BORDO - 6 - Stile.largo(Stile.PIANO, s, 17), 64), 17, Stile.ORO, 4)


## Due bande nere, la missione o chi e tornato, e come si salta.
func _disegna_viaggio() -> void:
	var c := _carta; var g := scena.viaggio; var banda := size.y * 0.085; c.draw_rect(Rect2(0, 0, size.x, banda), Color.BLACK); c.draw_rect(Rect2(0, size.y - banda, size.x, banda), Color.BLACK)
	var salta := "Clicca per saltare"; Stile.scrivi(c, Stile.PIANO, salta, Vector2(size.x - BORDO - Stile.largo(Stile.PIANO, salta, 15), size.y - banda / 2 + 5), 15, Stile.GRIGIO, 0)
	if g.buio > 0.9: return
	if not _tornano:
		Stile.scrivi(c, Stile.PIANO, "LA SQUADRA PARTE", Vector2(BORDO + 8, size.y - banda - 52), 17, Stile.GRIGIO, 5); Stile.scrivi(c, Stile.TITOLI, storia.titolo, Vector2(BORDO + 8, size.y - banda - 20), 30, Stile.ORO, 6); return
	var k := size.x / scena.size.x; var vivi := g.salvi.count(true)
	var titolo: String = "NON È TORNATO NESSUNO" if vivi == 0 else ("TORNATI TUTTI" if vivi == Battle.IN_SQUADRA else "TORNATI IN %d SU %d" % [vivi, Battle.IN_SQUADRA])
	if g.t > 1.0: Stile.scrivi(c, Stile.TITOLI, titolo, Vector2(BORDO + 8, size.y - banda - 22), 34, VERDE if vivi == Battle.IN_SQUADRA else (Stile.ORO if vivi > 0 else Stile.POCA), 6)
	for i in g.salvi.size():
		if (g.salvi[i] and not g.arrivati[i]) or (not g.salvi[i] and g.t < 3.6 and vivi > 0): continue
		var r := scena.rettangolo(AABB(g.posto(i) + Vector3(-0.30, 0, -0.1), Vector3(0.60, 1.38, 0.2))); var p := Vector2(r.get_center().x, r.position.y - 26 if g.salvi[i] else r.end.y - r.size.y * 0.80 - 28) * k
		var nome := _nome(i).to_upper(); var w := Stile.largo(Stile.TITOLI, nome, 14) + 20; var q := Rect2(p - Vector2(w / 2, 0), Vector2(w, 22)); var tinta := VERDE if g.salvi[i] else Stile.POCA
		c.draw_rect(q, Color(0.02, 0.028, 0.025, 0.86)); c.draw_rect(Rect2(q.position, Vector2(3, 22)), tinta); Stile.scrivi(c, Stile.TITOLI, nome, q.position + Vector2(11, 16), 14, Stile.CHIARO if g.salvi[i] else tinta, 3)


func _disegna_missione() -> void:
	var c := _carta; var w := minf(1180.0, size.x - 80); var r := Rect2((size.x - w) / 2, size.y - SOTTO - 138, w, 128); c.draw_rect(r, Color(Stile.FONDO, 0.95)); c.draw_rect(r, Color(VERDE, 0.4), false, 1.0); c.draw_rect(Rect2(r.position, Vector2(5, r.size.y)), VERDE)
	Stile.scrivi(c, Stile.TITOLI, storia.titolo, r.position + Vector2(24, 38), 24, VERDE, 4); c.draw_multiline_string_outline(Stile.PIANO, r.position + Vector2(24, 68), Lingua.t(storia.testo), HORIZONTAL_ALIGNMENT_LEFT, w - 48, 17, 3, 3, Color(0, 0, 0, 0.8)); c.draw_multiline_string(Stile.PIANO, r.position + Vector2(24, 68), Lingua.t(storia.testo), HORIZONTAL_ALIGNMENT_LEFT, w - 48, 17, 3, Stile.CHIARO)


func _disegna_fondo_squadra() -> void: var y := size.y - SOTTO - ALTO - 10; _squadra.draw_rect(Rect2(0, y, size.x, ALTO + SOTTO + 10), Color(0.012, 0.017, 0.015, 0.90)); _squadra.draw_rect(Rect2(0, y, size.x, 2), Color(VERDE, 0.35))


func _disegna_operatore(i: int) -> void:
	var b := operatori[i]; var r := Rect2(Vector2.ZERO, b.size); var mio := i == scelto; var ruolo: int = Estrazione.ASPETTI[i]; var perso: bool = i < armadio.ultimi.size() and not armadio.ultimi[i]
	b.draw_rect(r, Color(0.05, 0.075, 0.065, 0.96) if mio else Color(Stile.FONDO, 0.96)); b.draw_texture_rect_region(Stile.ritratto(ruolo, 0), Rect2(4, 4, 84, r.size.y - 8), Rect2(0, 30, 304, 253), Color.WHITE if mio or _sotto_mouse(b) else Color(0.68, 0.70, 0.70))
	b.draw_rect(r, VERDE if mio else (Stile.CHIARO if _sotto_mouse(b) else Color(0.42, 0.45, 0.48, 0.6)), false, 2.5 if mio else 1.0); var corpo := 19; var nome := "%d  %s" % [i + 1, _nome(i).to_upper()]
	while Stile.largo(Stile.TITOLI, nome, corpo) > r.size.x - 106: corpo -= 1
	var a: Dictionary = Armeria.ARMI[_in_mano(armadio.posti[i])]; Stile.scrivi(b, Stile.TITOLI, nome, Vector2(98, 28), corpo, VERDE if mio else Stile.CHIARO, 4); Stile.scrivi(b, Stile.PIANO, "vita %d" % (Estrazione.VITA + _doti_di(i).get("vita", 0)) + "  ·  " + "passo %d" % maxi(1, Estrazione.PASSO + a.passo + _doti_di(i).get("passo", 0)), Vector2(98, 48), 14, Stile.GRIGIO, 3)
	var di := _di_chi(i)
	if di.is_empty(): Stile.scrivi(b, Stile.PIANO, "SI VESTE" if mio else ("perso l'ultima volta" if perso else ""), Vector2(98, 67), 13, VERDE if mio else Stile.POCA, 3)
	else: b.draw_rect(Rect2(98, 53, 10, 14), di[1]); Stile.scrivi(b, Stile.TITOLI, di[0], Vector2(114, 66), 13 if Stile.largo(Stile.TITOLI, di[0], 13) < r.size.x - 122 else 10, di[1], 3)
	if not _mio(i): b.draw_rect(r, Color(0.0, 0.004, 0.003, 0.45))


func _fondo(b: Button, pieno: bool, c := Stile.ORO) -> void:
	var r := Rect2(Vector2.ZERO, b.size); var sopra := _sotto_mouse(b) and pieno
	b.draw_rect(r, Color(0.09, 0.10, 0.11, 0.95) if pieno else Color(Stile.FONDO, 0.6)); b.draw_rect(r, c if sopra else (Color(c, 0.45) if pieno else Color(0.42, 0.45, 0.48, 0.3)), false, 1.5 if sopra else 1.0)


func _disegna_arma(i: int, k: int) -> void:
	var b := _bottone_disegnato(i, k)
	if not _mio(i):
		_fondo(b, false)
		if k == 0: Stile.centro(b, Stile.PIANO, "lo veste %s" % _chi_lo_veste(i), b.size / 2 + Vector2(0, 5), 13, Color(Stile.GRIGIO, 0.8))
		return
	var n: String = armadio.posti[i][["arma", "altra"][k]]; _fondo(b, n != "")
	if n == "" and k == 1: Stile.centro(b, Stile.PIANO, "seconda arma", b.size / 2 + Vector2(0, 5), 13, Color(Stile.GRIGIO, 0.6)); return
	var vera := n if n != "" else Estrazione.SERVIZIO; FotoArma.disegna(b, vera, Vector2(b.size.x / 2, 19), Vector2(b.size.x - 26, 31), 0.0, Color.WHITE if n != "" else Color(0.55, 0.57, 0.6)); var t: String = Armeria.ARMI[vera].nome if n != "" else "di servizio"
	Stile.centro(b, Stile.TITOLI if n != "" else Stile.PIANO, t, Vector2(b.size.x / 2, 47), 12, Stile.CHIARO if n != "" else Stile.GRIGIO, 3)


func _disegna_tasca(i: int, k: int) -> void:
	var b := _bottone_disegnato(i, 2 + k)
	if not _mio(i): _fondo(b, false); return
	var r: Array = armadio.posti[i].roba; var pieno := k < r.size(); var c := CartaVista.colore(r[k]) if pieno else Stile.ORO; _fondo(b, pieno, c)
	if not pieno: Stile.centro(b, Stile.PIANO, "tasca", b.size / 2 + Vector2(0, 5), 12, Color(Stile.GRIGIO, 0.5)); return
	var foto := _immagine(r[k]); var m := foto.get_size(); var q := b.size - Vector2(4, 4); b.draw_texture_rect_region(foto, Rect2(Vector2(2, 2), q), Rect2(0, m.y * 0.36 - m.x * q.y / q.x / 2, m.x, m.x * q.y / q.x), Color(0.62, 0.62, 0.62))
	var t: String = Carte.ELENCO[r[k]].nome; var corpo := 13
	while corpo > 9 and Stile.largo(Stile.PIANO, t, corpo) > b.size.x - 6: corpo -= 1
	Stile.centro(b, Stile.PIANO, t, b.size / 2 + Vector2(0, 5), corpo, Color.WHITE, 5)


## Tenute da parte: una texture che nessuno tiene sparisce prima di essere disegnata, e resta un rettangolo bianco.
static var _immagini := {}
static func _immagine(id: int) -> Texture2D:
	if not _immagini.has(id): _immagini[id] = load("res://carte/immagini/%s.jpg" % CartaVista.ASPETTO[id][0])
	return _immagini[id]


## Quella che avra in mano entrando: se ha un fucile, quello (BattagliaEstrazione._veste).
static func _in_mano(p: Dictionary) -> String:
	if p.arma == "": return Estrazione.SERVIZIO
	return p.altra if not Munizioni.lunga(p.arma) and Munizioni.lunga(p.altra) else p.arma

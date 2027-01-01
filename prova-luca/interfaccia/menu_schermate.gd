extends "res://interfaccia/menu.gd"
## Il menu con le schermate in rilievo per le modalita (interfaccia/schermate/). menu.gd resta il padrone di testi, tasti e percorsi: qui si leggono i bottoni che
## ha appena messo nel pannello e si mostrano sul metallo. Chi aggiunge una modalita o un tasto lavora solo in menu.gd: se per quei tasti non c'e un disegno, si vede il pannello di prima.

static var PROPRIE := {"aiuto": SchermataManuale, "opzioni": SchermataOpzioni, "crediti": SchermataCrediti}
const SFONDO := 0.55                 # quanto si disegna il Magazzino dietro mentre una schermata lo copre
var schermata: SchermataModalita
var _chiesta := ""                   # l'ultima finestra aperta
var _nitido := 0.0                   # la risoluzione scelta nelle opzioni, da rimettere


func _build_ui() -> void:
	super(); panel.visibility_changed.connect(func() -> void: if not panel.visible: _togli())
	nomi.visibility_changed.connect(func() -> void: if not nomi.visible and schermata != null: schermata.scegli())
	SchermataModalita.scalda("gioca7")


func _open_panel(t: String, tema := "coop", sottotitolo := "") -> void:
	var prima := schermata != null; super(t, tema, sottotitolo); _chiesta = tema; _togli(); _vecchio(true)
	if SchermataModalita.DATI.has(tema) or tema == "gioca": panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); _vecchio(false); _monta.call_deferred(tema, not prima)


func _vecchio(si: bool) -> void: (panel.get_child(0) as Control).visible = si


## I bottoni li ha messi menu.gd nel frattempo: premere sul metallo e premere loro.
func _monta(tema: String, da_zero: bool) -> void:
	if schermata != null or not panel.visible or tema != _chiesta: return
	var voci := []
	if tema in PROPRIE: voci = _voci_di(tema)
	else: for b in panel_body.get_children(): if b is Button and not b.is_queued_for_deletion(): voci.append([b.text, b.pressed.emit, b.disabled])
	if SchermataModalita.disegno(tema, voci.size()) == "" or voci == [null]: panel.add_theme_stylebox_override("panel", _style(banda.colore("fondo"), banda.colore("bordo"), 3)); _vecchio(true); return
	schermata = PROPRIE[tema].new() if tema in PROPRIE else SchermataModalita.new(); if tema in ["aiuto", "crediti"]: schermata.testi = _testi()
	panel.get_parent().add_child(schermata); panel.get_parent().move_child(schermata, panel.get_index() + 1); schermata.prepara(tema, voci, vivo.mappa)
	for t in panel_body.get_children(): if t is Teste and not t.is_queued_for_deletion(): schermata.metti_teste(t)
	schermata.indietro.connect(func() -> void: close_btn.pressed.emit()); schermata.apri(da_zero, not _coperta())
	vivo.scene.visible = false   # dietro al pannello non si vedono: non si disegnano
	vivo.process_mode = Node.PROCESS_MODE_DISABLED   # e non si animano: camera, pedine e polvere fermi finche la schermata e aperta (FPS)
	if _nitido == 0.0: _nitido = get_viewport().scaling_3d_scale; get_viewport().scaling_3d_scale = _nitido * SFONDO


## Sopra c'e un'altra finestra (nomi, mappa, avversario, squadra, stanza): tastiera ed Esc sono sue.
func _coperta() -> bool: return [nomi, impostazioni, selezione, avversario, squadra, stanza].any(func(f: Control) -> bool: return f.visible)


## Come si gioca e Crediti prendono i paragrafi scritti in menu.gd; Opzioni i suoi comandi, se sono quelli che la console sa mostrare.
func _testi() -> Array[String]:
	var t: Array[String] = []; for l in panel_body.get_children(): if l is Label and not l.is_queued_for_deletion(): t.append(l.text)
	return t


func _voci_di(tema: String) -> Array:
	if tema == "aiuto": return SchermataManuale.CAPITOLI.map(func(c: Array) -> Array: return [c[0], Callable(), false])
	if tema == "crediti": return []
	var veri := panel_body.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()); var conta := func(che: Callable) -> int: return veri.filter(che).size()
	var solite: bool = conta.call(func(n: Node) -> bool: return n is HSlider) == 2 and conta.call(func(n: Node) -> bool: return n is CheckBox) == 3 and conta.call(func(n: Node) -> bool: return n is Button and not n is CheckBox) == 1 and panel_body.find_children("Voci*", "OptionButton", true, false).size() >= 1
	return SchermataOpzioni.voci(impostazioni.apri) if solite else [null]


func _togli() -> void:
	if vivo != null: vivo.scene.visible = true; vivo.process_mode = Node.PROCESS_MODE_INHERIT
	if schermata != null: schermata.visible = false; schermata.queue_free(); schermata = null
	if _nitido > 0.0 and is_inside_tree(): get_viewport().scaling_3d_scale = _nitido; _nitido = 0.0


func _exit_tree() -> void: _togli()


func _unhandled_input(ev: InputEvent) -> void:
	if schermata != null and not _coperta() and ev.is_action_pressed("ui_cancel"): get_viewport().set_input_as_handled(); close_btn.pressed.emit()

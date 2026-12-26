extends "res://interfaccia/menu.gd"
## Il menu con le schermate in rilievo per le modalita (interfaccia/schermate/). menu.gd resta il padrone di testi, tasti e percorsi: qui si leggono i bottoni che
## ha appena messo nel pannello e si mostrano sul metallo. Chi aggiunge una modalita o un tasto lavora solo in menu.gd: se per quei tasti non c'e un disegno, si vede il pannello di prima.

const SFONDO := 0.55                 # quanto si disegna il Magazzino dietro mentre una schermata lo copre
var schermata: SchermataModalita
var _chiesta := ""                   # l'ultima finestra aperta
var _nitido := 0.0                   # la risoluzione scelta nelle opzioni, da rimettere


func _build_ui() -> void:
	super(); panel.visibility_changed.connect(func() -> void: if not panel.visible: _togli())
	nomi.visibility_changed.connect(func() -> void: if not nomi.visible and schermata != null: schermata.scegli())
	SchermataModalita.scalda("gioca4")


func _open_panel(t: String, tema := "coop", sottotitolo := "") -> void:
	var prima := schermata != null; super(t, tema, sottotitolo); _chiesta = tema; _togli(); _vecchio(true)
	if SchermataModalita.DATI.has(tema) or tema == "gioca": panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); _vecchio(false); _monta.call_deferred(tema, not prima)


func _vecchio(si: bool) -> void: (panel.get_child(0) as Control).visible = si


## I bottoni li ha messi menu.gd nel frattempo: premere sul metallo e premere loro.
func _monta(tema: String, da_zero: bool) -> void:
	if schermata != null or not panel.visible or tema != _chiesta: return
	var voci := []; for b in panel_body.get_children(): if b is Button and not b.is_queued_for_deletion(): voci.append([b.text, b.pressed.emit, b.disabled])
	if SchermataModalita.disegno(tema, voci.size()) == "": panel.add_theme_stylebox_override("panel", _style(banda.colore("fondo"), banda.colore("bordo"), 3)); _vecchio(true); return
	schermata = SchermataModalita.new(); panel.get_parent().add_child(schermata); panel.get_parent().move_child(schermata, panel.get_index() + 1); schermata.prepara(tema, voci, vivo.mappa); schermata.indietro.connect(func() -> void: close_btn.pressed.emit()); schermata.apri(da_zero, not _coperta())
	vivo.scene.visible = false   # dietro al pannello non si vedono: non si disegnano
	if _nitido == 0.0: _nitido = get_viewport().scaling_3d_scale; get_viewport().scaling_3d_scale = _nitido * SFONDO


## Sopra c'e un'altra finestra (nomi, mappa, avversario, squadra, stanza): tastiera ed Esc sono sue.
func _coperta() -> bool: return [nomi, selezione, avversario, squadra, stanza].any(func(f: Control) -> bool: return f.visible)


func _togli() -> void:
	if vivo != null: vivo.scene.visible = true
	if schermata != null: schermata.visible = false; schermata.queue_free(); schermata = null
	if _nitido > 0.0 and is_inside_tree(): get_viewport().scaling_3d_scale = _nitido; _nitido = 0.0


func _exit_tree() -> void: _togli()


func _unhandled_input(ev: InputEvent) -> void:
	if schermata != null and not _coperta() and ev.is_action_pressed("ui_cancel"): get_viewport().set_input_as_handled(); close_btn.pressed.emit()

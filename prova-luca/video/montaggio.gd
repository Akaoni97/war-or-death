class_name Montaggio
extends ColorRect
## Dopo una registrazione: mette insieme le riprese e dice dove sono. Si apre da solo nel menu se c'e qualcosa da montare, anche se il gioco si era chiuso male.

var titolo := Label.new()
var testo := Label.new()
var barra := ProgressBar.new()
var apri := Button.new()
var fine := Button.new()
var fatti := PackedStringArray()


## Le riprese di una cartella: [numero, inizio, misura]
static func riprese(c: String) -> Array:
	var r := []
	for f in DirAccess.get_files_at(c):
		if not f.ends_with(".json"): continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(c.path_join(f))); var n := int(f.trim_prefix("presa_"))
		if d is Dictionary and d.has("inizio") and FileAccess.file_exists(c.path_join("presa_%d.grz" % n)): r.append([n, int(d.inizio), Vector2i(int(d.l), int(d.a))])
	r.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); return r


static func da_montare() -> PackedStringArray:
	var r := PackedStringArray()
	if not DirAccess.dir_exists_absolute(ModoVideo.CARTELLA): return r
	for d in DirAccess.get_directories_at(ModoVideo.CARTELLA): r.append(ModoVideo.CARTELLA.path_join(d))
	return r


static func butta(c: String) -> void:
	for f in DirAccess.get_files_at(c): if f.begins_with("presa_") or f == "suono.avi": DirAccess.remove_absolute(c.path_join(f))
	DirAccess.remove_absolute(c)


## Nel menu, quando non si sta registrando.
static func controlla(ui: Node) -> Montaggio:
	if ModoVideo.attivo(): return null
	var c := da_montare(); var piene := PackedStringArray()
	for x in c:
		if not riprese(x).is_empty(): piene.append(x)
		elif Filmato.chiuso(x.path_join("suono.avi")): butta(x)
	if piene.is_empty(): return null
	var m := Montaggio.new(); ui.add_child(m); m.lavora(piene); return m


func _ready() -> void:
	color = Color(0.03, 0.04, 0.055, 0.97); set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); add_child(centro); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new(); col.custom_minimum_size.x = 860; col.add_theme_constant_override("separation", 22); centro.add_child(col)
	titolo.text = "MONTO I TUOI VIDEO"; titolo.add_theme_font_size_override("font_size", 38); testo.text = "Metto insieme immagini e suono. Non chiudere il gioco."; testo.add_theme_font_size_override("font_size", 19); testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l: Label in [titolo, testo]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; col.add_child(l)
	barra.max_value = 1.0; barra.step = 0.001; barra.custom_minimum_size.y = 26; col.add_child(barra)
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 15); col.add_child(r)
	apri.text = "Apri la cartella"; apri.pressed.connect(func() -> void: OS.shell_show_in_file_manager(fatti[0] if not fatti.is_empty() else ModoVideo.uscita())); fine.text = "Chiudi"; fine.pressed.connect(queue_free)
	for b: Button in [apri, fine]: b.custom_minimum_size.y = 54; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 20); b.visible = false; r.add_child(b)


func lavora(cartelle: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(ModoVideo.uscita()); var male := false
	for c in cartelle:
		var audio := c.path_join("suono.avi"); var t := 0.0; var lungo := -1; var fermo := 0.0
		while not Filmato.chiuso(audio) and fermo < 8.0:      # l'altro gioco sta ancora chiudendo; se si e bloccato il file non cresce piu
			await get_tree().create_timer(0.25).timeout; t += 0.25; var ora := _peso(audio); fermo = fermo + 0.25 if ora == lungo else 0.0; lungo = ora
		var l := riprese(c); var bene := true
		for i in l.size():
			var nome := ModoVideo.uscita().path_join("WOD_%s_%d" % [c.get_file().replace("T", "_"), l[i][0]])
			var nuovi: PackedStringArray = await Filmato.monta(c.path_join("presa_%d.grz" % l[i][0]), l[i][1], l[i][2], audio, nome, func(q: float) -> void: barra.value = (i + q) / l.size(); await get_tree().process_frame)
			if nuovi.is_empty(): bene = false
			fatti.append_array(nuovi)
		if bene: butta(c)
		else: male = true
	barra.visible = false; apri.visible = not fatti.is_empty(); fine.visible = true; fine.grab_focus()
	titolo.text = "VIDEO PRONTI" if not fatti.is_empty() else "NON RIESCO A MONTARE I VIDEO"
	testo.text = "\n".join(Array(fatti).map(func(f: String) -> String: return f.get_file())) if not fatti.is_empty() else ""
	if male: testo.text += "\nControlla lo spazio sul disco: le riprese restano da parte e ci riprovo alla prossima apertura."


func _peso(p: String) -> int: var f := FileAccess.open(p, FileAccess.READ); return f.get_length() if f != null else 0


func _input(ev: InputEvent) -> void: if fine.visible and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); queue_free()

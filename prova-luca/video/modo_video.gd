class_name ModoVideo
extends Node
## Modalita video (Nicholas, 28/12/2026): il gioco si riapre col registratore di Godot, che conta il tempo a fotogrammi (60 al secondo esatti) e non a orologio.
## Se il PC e lento il gioco rallenta, il filmato no. F8 comincia e finisce una ripresa: qui se ne salvano i fotogrammi, il suono lo scrive Godot,
## e alla chiusura il gioco si riapre e li monta (Montaggio, Filmato). Nel reel e nell'orizzontale il filmato ha una camera sua, senza scritte ne caselle.

enum Formato { REEL, LARGO, SCHERMO }
const NOMI := ["Reel verticale", "Orizzontale", "Come sullo schermo"]
const MISURE := [Vector2i(1080, 1920), Vector2i(1920, 1080), Vector2i.ZERO]
const CARTELLA := "user://video_grezzi"
const NASCOSTO := 1 << 19            # lo strato che la camera del filmato non vede: caselle (mappe/caselle.gdshaderinc) e anello del soldato scelto
const QUALITA := 0.95                # del jpeg di ogni fotogramma
const POSTO := 3 * 1024 * 1024 * 1024
const INSIEME := 3                   # fotogrammi compressi nello stesso momento

static var cartella := ""            # quella di questa registrazione

var formato := Formato.REEL
var massima := true
var registra := false
var quadri := 0
var prese := 0
var _vista: SubViewport
var _cam: Camera3D
var _file: FileAccess
var _coda: Array[Dictionary] = []
var _attesa := 0                     # la seconda vista ha bisogno di un paio di fotogrammi per essere pronta
var _misura := Vector2i.ZERO
var _prima := {}
var _tasto := false
var _ultimo := 0
var _strato := CanvasLayer.new()
var _segno := Segno.new()


static func _arg(nome: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with(nome + "="): return a.trim_prefix(nome + "=")
	return ""


static func attivo() -> bool: return _arg("--modo-video") != ""
static func uscita() -> String: var v := OS.get_system_dir(OS.SYSTEM_DIR_MOVIES); return v.path_join("WAR OR DEATH") if v.is_absolute_path() else ProjectSettings.globalize_path("user://video")


## Riapre questo stesso gioco con altri argomenti e chiude questo.
static func _riapri(motore: Array, gioco: Array) -> bool:
	var a := PackedStringArray(motore)
	if not OS.has_feature("template"): a.append_array(["--path", ProjectSettings.globalize_path("res://")])
	a.append("--"); a.append_array(PackedStringArray(gioco)); return OS.create_process(OS.get_executable_path(), a) > 0


static func comincia(f: int, alta: bool, albero: SceneTree) -> bool:
	var c := CARTELLA.path_join(Time.get_datetime_string_from_system().replace(":", "-")); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(c))
	var via := _riapri(["--write-movie", ProjectSettings.globalize_path(c.path_join("suono.avi")), "--fixed-fps", str(Filmato.FPS), "--disable-vsync"], ["--salta-intro", "--modo-video=%d" % f, "--alta=%d" % int(alta), "--cartella=" + c])
	if via: albero.quit()
	return via


## La chiama il menu quando si apre: una volta sola, poi il nodo resta per tutta la partita.
static func aggancia(albero: SceneTree) -> void:
	if not attivo() or albero.root.has_node("ModoVideo"): return
	var m := ModoVideo.new(); m.name = "ModoVideo"; albero.root.add_child.call_deferred(m)


func _ready() -> void:
	formato = clampi(int(_arg("--modo-video")), 0, 2) as Formato; massima = _arg("--alta") != "0"; cartella = _arg("--cartella"); process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 1000
	_strato.layer = 95; add_child(_strato); _segno.modo = self; _segno.mouse_filter = Control.MOUSE_FILTER_IGNORE; _strato.add_child(_segno); _segno.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RenderingServer.frame_post_draw.connect(_cattura)
	if formato == Formato.SCHERMO and DisplayServer.get_name() != "headless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## Senza orologio un PC veloce manderebbe il gioco piu in fretta del vero: qui lo si tiene a 60.
func _process(_dt: float) -> void:
	var manca := _ultimo + 1000000 / Filmato.FPS - Time.get_ticks_usec()
	if manca > 0 and DisplayServer.get_name() != "headless": OS.delay_usec(manca)
	_ultimo = Time.get_ticks_usec()
	var giu := Input.is_key_pressed(KEY_F8)
	if giu and not _tasto:
		if registra: ferma()
		else: parti()
	_tasto = giu
	if registra: _segui()


func _partita() -> Node: var s := get_tree().current_scene; return s if s != null and "rig" in s and "battle" in s and s.battle != null else null


func parti() -> bool:
	if registra: return false
	var cam := get_viewport().get_camera_3d()
	if _partita() == null or cam == null: _segno.dici("SI REGISTRA IN PARTITA"); return false
	if _libero() < POSTO: _segno.dici("SERVONO ALMENO 3 GB LIBERI SUL DISCO"); return false
	var r := get_tree().root; _misura = MISURE[formato] if formato != Formato.SCHERMO else Vector2i(r.get_texture().get_size())
	_prima = {scala = r.scaling_3d_scale, bordi = r.msaa_3d}
	if formato == Formato.SCHERMO: r.scaling_3d_scale = 1.5 if massima else 1.0; r.msaa_3d = Viewport.MSAA_4X if massima else Viewport.MSAA_2X
	else:
		_vista = SubViewport.new(); _vista.size = _misura; _vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS; _vista.handle_input_locally = false; _vista.gui_disable_input = true
		_vista.scaling_3d_scale = 1.5 if massima else 1.0; _vista.msaa_3d = Viewport.MSAA_4X if massima else Viewport.MSAA_2X; _vista.positional_shadow_atlas_size = 4096
		_vista.anisotropic_filtering_level = Viewport.ANISOTROPY_16X; _vista.mesh_lod_threshold = 0.5
		_cam = Camera3D.new(); _vista.add_child(_cam); add_child(_vista); _cam.current = true
		r.scaling_3d_scale = 0.5; r.msaa_3d = Viewport.MSAA_DISABLED      # quella da guardare mentre si gioca puo essere piu leggera
	prese += 1; quadri = 0; _attesa = 3; _file = FileAccess.open(cartella.path_join("presa_%d.grz" % prese), FileAccess.WRITE)
	if _file == null: _rimetti(); _segno.dici("NON RIESCO A SCRIVERE SUL DISCO"); return false
	registra = true; _segui(); _segno.queue_redraw(); return true


func ferma(detto := "") -> void:
	if not registra: return
	registra = false; while not _coda.is_empty(): _scrivi()
	_file.close(); _file = null; _rimetti()
	if quadri == 0: DirAccess.remove_absolute(ProjectSettings.globalize_path(cartella.path_join("presa_%d.grz" % prese))); DirAccess.remove_absolute(ProjectSettings.globalize_path(cartella.path_join("presa_%d.json" % prese)))
	_segno.dici(detto if detto != "" else "RIPRESA SALVATA")


func _rimetti() -> void:
	var r := get_tree().root; r.scaling_3d_scale = _prima.scala; r.msaa_3d = _prima.bordi
	if is_instance_valid(_vista): _vista.queue_free()
	_vista = null; _cam = null; var p := _partita()
	if p != null and "select_ring" in p and p.select_ring.layers == NASCOSTO: p.select_ring.layers = 1


## La camera del filmato fa quello che fa quella che si sta guardando, anche nella Regia e nel colpo decisivo.
func _segui() -> void:
	var c := get_viewport().get_camera_3d(); var p := _partita()
	if c == null or p == null: ferma(); return
	if _cam == null: return
	_cam.global_transform = c.global_transform; _cam.fov = c.fov; _cam.near = c.near; _cam.far = c.far; _cam.projection = c.projection; _cam.size = c.size; _cam.h_offset = c.h_offset; _cam.v_offset = c.v_offset
	_cam.environment = c.environment; _cam.attributes = c.attributes; _cam.cull_mask = c.cull_mask & ~NASCOSTO
	if "select_ring" in p and p.select_ring.layers == 1: p.select_ring.layers = NASCOSTO


func _cattura() -> void:
	if not registra: return
	if _attesa > 0: _attesa -= 1; return
	var t := _vista.get_texture() if _vista != null else get_tree().root.get_texture()
	if Vector2i(t.get_size()) != _misura: ferma.call_deferred(); return
	if quadri == 0:
		var f := FileAccess.open(cartella.path_join("presa_%d.json" % prese), FileAccess.WRITE); f.store_string(JSON.stringify({inizio = Engine.get_process_frames(), l = _misura.x, a = _misura.y, formato = formato}))
	var img := t.get_image(); var d := {}; d.id = WorkerThreadPool.add_task(func() -> void: d.jpg = img.save_jpg_to_buffer(QUALITA)); _coda.append(d); quadri += 1
	while _coda.size() > INSIEME: _scrivi()
	if quadri % 120 == 0 and _libero() < POSTO / 3: ferma.call_deferred("DISCO QUASI PIENO: RIPRESA SALVATA")


func _scrivi() -> void:
	var d: Dictionary = _coda.pop_front(); WorkerThreadPool.wait_for_task_completion(d.id); _file.store_32(d.jpg.size()); _file.store_buffer(d.jpg)


func _libero() -> int: var d := DirAccess.open(cartella); return d.get_space_left() if d != null else 0


## Si chiude il gioco: se c'e qualcosa da montare lo si riapre subito, ed e il menu a pensarci.
func _exit_tree() -> void:
	ferma()
	if prese > 0 and not Montaggio.riprese(cartella).is_empty(): _riapri([], ["--salta-intro"])


class Segno extends Control:
	var modo: ModoVideo
	var _detto := ""
	var _vita := 0.0
	func dici(t: String) -> void: _detto = t; _vita = 2.2; queue_redraw()
	func _process(dt: float) -> void: _vita = maxf(0.0, _vita - dt); visible = not (modo.registra and modo.formato == Formato.SCHERMO); queue_redraw()      # li finirebbe nel filmato
	func _draw() -> void:
		var f := ThemeDB.fallback_font; var rec := modo.registra; var in_gioco := modo._partita() != null
		if modo.formato == Formato.REEL and in_gioco:
			var w := size.y * 9.0 / 16.0; for x in [(size.x - w) / 2, (size.x + w) / 2]: draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1, 0.75, 0.36, 0.55 if rec else 0.28), 2.0)
		var t := _detto if _vita > 0.0 else ("REC  %d:%02d" % [modo.quadri / 3600, modo.quadri / 60 % 60] if rec else ("F8  REGISTRA" if in_gioco else "MODALITÀ VIDEO  ·  in partita premi F8"))
		t = Lingua.t(t); var largo := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 62; var r := Rect2(14, 104, largo, 36) if in_gioco else Rect2((size.x - largo) / 2, 8, largo, 36)
		draw_rect(r, Color(0.02, 0.03, 0.04, 0.86)); draw_circle(r.position + Vector2(22, 18), 7, Color(1, 0.16, 0.12) if rec else Color(0.55, 0.57, 0.58)); draw_string(f, r.position + Vector2(42, 25), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.96, 0.95, 0.90))

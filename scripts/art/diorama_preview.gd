extends Node3D
## Anteprima della grafica, separata dal gioco: apri scenes/diorama_preview.tscn e premi F6.
## Tasto destro o Q/E ruota, rotella zoom, N nebbia, C celle evidenziate, F3 FPS.

const REACH := Color(0.25, 0.95, 0.70)
const TARGET := Color(1.0, 0.22, 0.12)
const SELECTED := Color(1.0, 0.82, 0.25)

@onready var _pivot: Node3D = $Pivot
@onready var _camera: Camera3D = $Pivot/Camera
@onready var _perf: Label = $Hud/Perf

var battle: Battle
var diorama := Diorama.new()
var fog := true
var marked := true

var _zoom := 17.0


func _ready() -> void:
	# Partita vera, con gli operatori gia a contatto per vedere tutto insieme.
	battle = Battle.first_slice(1)
	var cells: Array[Vector2i] = [Vector2i(1, 6), Vector2i(4, 5), Vector2i(3, 8), Vector2i(3, 3), Vector2i(5, 1),
		Vector2i(12, 3), Vector2i(8, 5), Vector2i(10, 1), Vector2i(8, 7), Vector2i(12, 7)]
	for i in cells.size():
		battle.units[i].cell = cells[i]
	add_child(diorama)
	diorama.build(battle.board)
	for unit in battle.units:
		var mini := Miniature.new()
		add_child(mini)
		mini.setup(unit.role, unit.team)
		mini.position = diorama.to_world(unit.cell)
		mini.rotation.y = -PI / 2 if unit.team == 0 else PI / 2
	_place_camera()
	repaint()


func repaint() -> void:
	var lit := {}
	for y in battle.board.size.y:
		for x in battle.board.size.x:
			var cell := Vector2i(x, y)
			for unit in battle.living(0):
				if not fog or battle.board.has_line_of_sight(unit.cell, cell):
					lit[cell] = true
	var marks := {}
	if marked:
		var unit := battle.units[1]
		var blocked: Dictionary[Vector2i, bool] = {}
		for other in battle.units:
			blocked[other.cell] = true
		blocked.erase(unit.cell)
		for cell in battle.board.reachable(unit.cell, Unit.MOVE[unit.role], blocked):
			marks[cell] = REACH
		marks[unit.cell] = SELECTED
		marks[battle.units[6].cell] = TARGET
	diorama.paint(lit, marks)


func _process(delta: float) -> void:
	var turn := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	_pivot.rotate_y(turn * 1.6 * delta)
	if _perf.visible:
		_perf.text = "%d FPS   %d draw call   %s" % [Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_video_adapter_name()]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_pivot.rotate_y(-event.relative.x * 0.006)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(_zoom * 0.9, 5.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(_zoom / 0.9, 26.0)
		_place_camera()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_N: fog = not fog
			KEY_C: marked = not marked
			KEY_F3: _perf.visible = not _perf.visible
		repaint()


func _place_camera() -> void:
	_camera.rotation = Vector3(deg_to_rad(-54), 0, 0)
	_camera.position = _camera.basis.z * _zoom

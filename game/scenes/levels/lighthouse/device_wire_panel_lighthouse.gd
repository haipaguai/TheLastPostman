extends Node
## L3 wire panel (#21 The Witness 3x3 one-stroke wire puzzle), modal overlay.
## Not an Interactable: instantiated by the power box script (L2) or integrator
## via new() + add_child(), then open_panel() is called.

const _GRID_SIZE: int = 3
const _CELL_SIZE: int = 44
const _CELL_GAP: int = 8
const _GRID_ORIGIN: Vector2i = Vector2i(232, 92)
const _START: Vector2i = Vector2i(2, 0)
const _END: Vector2i = Vector2i(0, 2)

const PANEL_TEXTURE_PATH := "res://assets/art/props/lighthouse/wire_panel.png"

const _COLOR_DEFAULT: Color = Color(0.18, 0.2, 0.24, 0.45)
const _COLOR_OBSTACLE: Color = Color(0.8, 0.25, 0.25, 0.75)
const _COLOR_START: Color = Color(0.3, 0.55, 0.4, 0.7)
const _COLOR_END: Color = Color(0.85, 0.75, 0.35, 0.7)
const _COLOR_PATH: Color = Color(0.35, 0.55, 0.85, 0.7)
const _COLOR_CURRENT: Color = Color(0.65, 0.8, 1.0, 0.85)

# direction index: 0=up, 1=right, 2=down, 3=left; delta in (row, col)
const _DIRS: Array[Vector2i] = [
	Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1)
]
const _OBSTACLES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 2)]

var _is_open: bool = false
var _cur: Vector2i = _START
var _dir_idx: int = 0
var _path: Array[Vector2i] = [_START]
var _message: String = ""

var _layer: CanvasLayer = null
var _panel_bg: TextureRect = null
var _cells: Array[ColorRect] = []
var _title_label: Label = null
var _hint_label: Label = null
var _status_label: Label = null


func _ready() -> void:
	if _layer == null:
		_build_ui()


func open_panel() -> void:
	if GameState.wire_linked:
		return
	if _is_open:
		return
	if _layer == null:
		_build_ui()
	_cur = _START
	_dir_idx = 0
	_path = [_START]
	_message = ""
	_is_open = true
	_layer.visible = true
	_refresh_visual()
	var c := get_tree().get_first_node_in_group("level_controller")
	if c != null and c.has_method("set_modal_open"):
		c.call("set_modal_open", true)


func _close_panel() -> void:
	_is_open = false
	if _layer != null:
		_layer.visible = false
	var c := get_tree().get_first_node_in_group("level_controller")
	if c != null and c.has_method("set_modal_open"):
		c.call("set_modal_open", false)


func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("move_left"):
		_dir_idx = (_dir_idx + 3) % 4
		_refresh_visual()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("move_right"):
		_dir_idx = (_dir_idx + 1) % 4
		_refresh_visual()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_advance()
		return


func _advance() -> void:
	var d := _DIRS[_dir_idx]
	var next := _cur + d
	if not _in_bounds(next) or _OBSTACLES.has(next):
		_message = StoryDB.get_ui("lighthouse_wire_broken")
		_cur = _START
		_path = [_START]
		_refresh_visual()
		return
	if next == _END:
		_cur = next
		_path.append(next)
		_message = StoryDB.get_ui("lighthouse_wire_done")
		GameState.wire_linked = true
		GameState.lighthouse_powered = true
		GameState.notify_changed()
		_refresh_visual()
		_close_panel()
		return
	_cur = next
	_path.append(next)
	_message = ""
	_refresh_visual()


func _in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.x < _GRID_SIZE and p.y >= 0 and p.y < _GRID_SIZE


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "WirePanelLayer"
	_layer.layer = 20
	_layer.visible = false
	add_child(_layer)

	var backdrop := ColorRect.new()
	backdrop.position = Vector2i(0, 0)
	backdrop.size = Vector2i(640, 360)
	backdrop.color = Color(0.05, 0.06, 0.08, 0.98)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(backdrop)

	# 接线面板底图（128×128），居中覆盖 3×3 格子；格子高亮半透明叠在其上
	var panel_tex: Texture2D = load(PANEL_TEXTURE_PATH)
	if panel_tex != null:
		_panel_bg = TextureRect.new()
		var grid_center := Vector2i(
			_GRID_ORIGIN.x + (_CELL_SIZE + _CELL_GAP) * (_GRID_SIZE - 1) / 2 + _CELL_SIZE / 2,
			_GRID_ORIGIN.y + (_CELL_SIZE + _CELL_GAP) * (_GRID_SIZE - 1) / 2 + _CELL_SIZE / 2
		)
		_panel_bg.position = grid_center - Vector2i(64, 64)
		_panel_bg.size = Vector2i(128, 128)
		_panel_bg.texture = panel_tex
		_panel_bg.stretch_mode = TextureRect.STRETCH_SCALE
		_panel_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_panel_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(_panel_bg)

	_title_label = Label.new()
	_title_label.position = Vector2i(120, 36)
	_title_label.size = Vector2i(400, 32)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.text = StoryDB.get_ui("lighthouse_wire_title")
	_layer.add_child(_title_label)

	_hint_label = Label.new()
	_hint_label.position = Vector2i(60, 262)
	_hint_label.size = Vector2i(520, 40)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 14)
	_hint_label.text = StoryDB.get_ui("lighthouse_wire_hint")
	_layer.add_child(_hint_label)

	_status_label = Label.new()
	_status_label.position = Vector2i(120, 306)
	_status_label.size = Vector2i(400, 28)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 16)
	_status_label.text = ""
	_layer.add_child(_status_label)

	_cells.clear()
	for r in _GRID_SIZE:
		for c in _GRID_SIZE:
			var cell := ColorRect.new()
			cell.position = Vector2i(
				_GRID_ORIGIN.x + c * (_CELL_SIZE + _CELL_GAP),
				_GRID_ORIGIN.y + r * (_CELL_SIZE + _CELL_GAP)
			)
			cell.size = Vector2i(_CELL_SIZE, _CELL_SIZE)
			cell.color = _COLOR_DEFAULT
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_layer.add_child(cell)
			_cells.append(cell)


func _refresh_visual() -> void:
	if _cells.is_empty():
		return
	for r in _GRID_SIZE:
		for c in _GRID_SIZE:
			var cell := Vector2i(r, c)
			var rect := _cells[r * _GRID_SIZE + c]
			if _OBSTACLES.has(cell):
				rect.color = _COLOR_OBSTACLE
			elif cell == _END:
				rect.color = _COLOR_END
			elif cell == _cur:
				rect.color = _COLOR_CURRENT
			elif _path.has(cell):
				rect.color = _COLOR_PATH
			elif cell == _START:
				rect.color = _COLOR_START
			else:
				rect.color = _COLOR_DEFAULT
	if _status_label != null:
		_status_label.text = _message
	if _hint_label != null:
		_hint_label.text = StoryDB.get_ui("lighthouse_wire_hint")

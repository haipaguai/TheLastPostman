extends CanvasLayer
## puzzle_one_stroke：F1K 厨房门「一笔画」线锁面板（契约见 puzzle_contract.md）。
## 自包含纯代码建 UI：Dim + Panel；signal solved / canceled；
## open_puzzle / close_puzzle / is_open / restart；layer=8。
## 图为 7 顶点 11 边的欧拉回路（全偶度），起点任意，一笔走完所有边即过关。

signal solved
signal canceled

## 一条完整欧拉路径：相邻两点之间必有边，每条边恰用一次。
const SOLUTION: Array[int] = [0, 1, 2, 4, 3, 1, 4, 6, 5, 3, 2, 0]
const EDGE_COUNT: int = 11
const BOARD_SIZE: Vector2 = Vector2(200, 180)
const _POINT_RADIUS: float = 7.0
const _CLICK_RADIUS: float = 9.0

## 无向边 (i, j)，i < j，序号与 SOLUTION 对应。
var edges: Array[Vector2i] = [
	Vector2i(0, 1),
	Vector2i(0, 2),
	Vector2i(1, 2),
	Vector2i(1, 3),
	Vector2i(2, 4),
	Vector2i(3, 4),
	Vector2i(3, 5),
	Vector2i(5, 6),
	Vector2i(6, 4),
	Vector2i(1, 4),
	Vector2i(2, 3),
]

## 已走顶点序列；起笔前为空。
var trail: Array[int] = []
## 当前所在顶点，未起笔为 -1。
var current_point: int = -1
## 过关状态（测试钩子 is_solved() 返回它）。
var solved_flag: bool = false

var _start_point: int = -1
var _used: Array[bool] = []
var _solved_emitted: bool = false

var _dim: ColorRect
var _panel: Panel
var _title: Label
var _hint: Label
var _board: Control
var _status: Label
var _btn_restart: Button
var _btn_close: Button

## 顶点在棋盘局部坐标（与 _point_local 同序）。
var _point_local: Array[Vector2] = [
	Vector2(100, 24),
	Vector2(34, 82),
	Vector2(166, 82),
	Vector2(34, 166),
	Vector2(166, 166),
	Vector2(82, 128),
	Vector2(118, 128),
]


func _ready() -> void:
	layer = 8
	visible = false
	_used.resize(edges.size())
	_build_ui()
	_refresh_status()


# ---------------------------------------------------------------- 公开接口

func open_puzzle() -> void:
	restart()
	visible = true


func close_puzzle() -> void:
	visible = false


func is_open() -> bool:
	return visible


func restart() -> void:
	trail.clear()
	current_point = -1
	_start_point = -1
	solved_flag = false
	_solved_emitted = false
	_used.fill(false)
	_refresh_status()
	if _board != null:
		_board.queue_redraw()


# ---------------------------------------------------------------- 测试钩子

func get_point_screen_pos(i: int) -> Vector2:
	return _board.get_global_rect().position + _point_local[i]


func get_done_edge_count() -> int:
	var n := 0
	for used in _used:
		if used:
			n += 1
	return n


func get_edge_count() -> int:
	return EDGE_COUNT


func is_solved() -> bool:
	return solved_flag


# ---------------------------------------------------------------- 内部逻辑

func _input(event: InputEvent) -> void:
	## Esc 取消（在 _input 里消费并标记 handled，抢在 HUD 的 Esc/暂停菜单之前）。
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_emit_cancel()


func _emit_cancel() -> void:
	if not visible or solved_flag:
		return
	canceled.emit()


func _edge_between(a: int, b: int) -> int:
	for i in range(edges.size()):
		if (edges[i].x == a and edges[i].y == b) or (edges[i].x == b and edges[i].y == a):
			return i
	return -1


func _point_at(local: Vector2) -> int:
	for i in range(_point_local.size()):
		if local.distance_to(_point_local[i]) <= _CLICK_RADIUS:
			return i
	return -1


func _has_free_edge(v: int) -> bool:
	for i in range(edges.size()):
		if edges[i].x == v or edges[i].y == v:
			if not _used[i]:
				return true
	return false


func _on_board_gui_input(event: InputEvent) -> void:
	if solved_flag:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var v := _point_at(event.position)
		if v == -1:
			return
		if current_point == -1:
			current_point = v
			_start_point = v
			trail.append(v)
		else:
			var ei := _edge_between(current_point, v)
			if ei == -1 or _used[ei]:
				return
			_used[ei] = true
			current_point = v
			trail.append(v)
		_check_solved()
		_refresh_status()
		_board.queue_redraw()


func _check_solved() -> void:
	if solved_flag:
		return
	if get_done_edge_count() == EDGE_COUNT:
		solved_flag = true
		if not _solved_emitted:
			_solved_emitted = true
			solved.emit()


func _refresh_status() -> void:
	if _status == null:
		return
	if solved_flag:
		_status.text = StoryDB.get_ui("house_puzzle_one_stroke_done")
	elif current_point != -1 and not _has_free_edge(current_point):
		_status.text = StoryDB.get_ui("house_puzzle_one_stroke_stuck")
	else:
		var progress_fmt := StoryDB.get_ui("house_puzzle_one_stroke_progress")
		_status.text = progress_fmt.format([get_done_edge_count(), EDGE_COUNT])


# ---------------------------------------------------------------- 自绘

func _on_board_draw() -> void:
	for i in range(edges.size()):
		var a: Vector2 = _point_local[edges[i].x]
		var b: Vector2 = _point_local[edges[i].y]
		if _used[i]:
			_board.draw_line(a, b, Color(0.62, 0.86, 0.56), 3.0, true)
		else:
			_board.draw_line(a, b, Color(0.34, 0.29, 0.22), 2.0, true)
	for i in range(_point_local.size()):
		var p: Vector2 = _point_local[i]
		var is_cur := i == current_point
		var r := _POINT_RADIUS if not is_cur else 9.0
		var fill := Color(0.18, 0.13, 0.09)
		var outline := Color(0.52, 0.43, 0.28)
		if is_cur:
			fill = Color(0.62, 0.86, 0.56)
			outline = Color(0.94, 0.88, 0.74)
		_board.draw_circle(p, r, fill)
		_board.draw_arc(p, r, 0.0, TAU, 24, outline, 1.5, true)
		if i == _start_point and _start_point != -1:
			_board.draw_arc(p, r + 3.0, 0.0, TAU, 24, Color(0.80, 0.66, 0.42), 1.5, true)


# ---------------------------------------------------------------- UI 搭建

func _build_ui() -> void:
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.size = Vector2(640, 360)
	_dim.color = Color(0.02, 0.02, 0.03, 0.78)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_panel = Panel.new()
	_panel.name = "Panel"
	_panel.position = Vector2(170, 35)
	_panel.size = Vector2(300, 290)
	_panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(_panel)

	_title = Label.new()
	_title.position = Vector2(10, 8)
	_title.size = Vector2(280, 20)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 16)
	_title.add_theme_color_override("font_color", Color(0.94, 0.88, 0.74))
	_title.text = StoryDB.get_ui("house_puzzle_one_stroke_title")
	_panel.add_child(_title)

	_hint = Label.new()
	_hint.position = Vector2(10, 30)
	_hint.size = Vector2(280, 18)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.add_theme_color_override("font_color", Color(0.72, 0.66, 0.55))
	_hint.text = StoryDB.get_ui("house_puzzle_one_stroke_hint")
	_panel.add_child(_hint)

	_board = Control.new()
	_board.name = "Board"
	_board.position = Vector2(50, 54)
	_board.size = BOARD_SIZE
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.gui_input.connect(_on_board_gui_input)
	_board.draw.connect(_on_board_draw)
	_panel.add_child(_board)

	_status = Label.new()
	_status.position = Vector2(10, 238)
	_status.size = Vector2(280, 16)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 11)
	_status.add_theme_color_override("font_color", Color(0.72, 0.66, 0.55))
	_panel.add_child(_status)

	_btn_restart = Button.new()
	_btn_restart.position = Vector2(60, 260)
	_btn_restart.size = Vector2(100, 24)
	_btn_restart.focus_mode = Control.FOCUS_NONE
	_btn_restart.text = StoryDB.get_ui("house_puzzle_one_stroke_restart")
	_style_button(_btn_restart)
	_btn_restart.pressed.connect(restart)
	_panel.add_child(_btn_restart)

	_btn_close = Button.new()
	_btn_close.position = Vector2(160, 260)
	_btn_close.size = Vector2(100, 24)
	_btn_close.focus_mode = Control.FOCUS_NONE
	_btn_close.text = StoryDB.get_ui("house_puzzle_one_stroke_close")
	_style_button(_btn_close)
	_btn_close.pressed.connect(_emit_cancel)
	_panel.add_child(_btn_close)


func _make_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.09, 0.08, 0.97)
	sb.border_color = Color(0.60, 0.50, 0.34)
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	return sb


func _style_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.16, 0.135, 0.1)
	normal.border_color = Color(0.42, 0.35, 0.24)
	normal.set_border_width_all(1)
	normal.corner_radius_top_left = 3
	normal.corner_radius_top_right = 3
	normal.corner_radius_bottom_left = 3
	normal.corner_radius_bottom_right = 3

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.26, 0.21, 0.15)
	hover.border_color = Color(0.62, 0.5, 0.34)
	hover.set_border_width_all(1)
	hover.corner_radius_top_left = 3
	hover.corner_radius_top_right = 3
	hover.corner_radius_bottom_left = 3
	hover.corner_radius_bottom_right = 3

	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.18, 0.14, 0.09)
	pressed.border_color = Color(0.8, 0.66, 0.42)
	pressed.set_border_width_all(1)
	pressed.corner_radius_top_left = 3
	pressed.corner_radius_top_right = 3
	pressed.corner_radius_bottom_left = 3
	pressed.corner_radius_bottom_right = 3

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", normal)
	btn.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
	btn.add_theme_color_override("font_hover_color", Color(0.90, 0.86, 0.76))
	btn.add_theme_color_override("font_pressed_color", Color(0.90, 0.86, 0.76))
	btn.add_theme_color_override("font_focus_color", Color(0.90, 0.86, 0.76))
	btn.add_theme_font_size_override("font_size", 11)

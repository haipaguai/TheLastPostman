extends CanvasLayer
## puzzle_minesweeper：F2R 二楼右间门锁「5×5 简单扫雷（铜钉阵）」面板。
## 自包含纯代码 UI，无需 .tscn；接口遵循住宅关谜题统一契约：
##   open_puzzle / close_puzzle / is_open / restart；signal solved / canceled。
## 状态：state 0=进行中，1=胜利，2=踩雷反馈中；mines 为已布雷格序号，首次翻开前为空。
## 0-连锁：已实现——翻开数字为 0 的格子时，自动连锁翻开相邻 0 及其边缘数字格。

signal solved
signal canceled

const SIZE: int = 5
const CELL_COUNT: int = 25
const MINE_COUNT: int = 4
const SAFE_COUNT: int = CELL_COUNT - MINE_COUNT
const CELL: int = 28
const BOARD_SIZE: int = SIZE * CELL
const BOOM_DELAY: float = 0.7

var mines: Array[int] = []
var revealed: Array = []
var state: int = 0
var board_seed: int = -1

var _generation: int = 0
var _solved_emitted: bool = false
var _boom_idx: int = -1
var _hover_idx: int = -1
var _ui_built: bool = false
var _opened: bool = false

var _dim: ColorRect
var _panel: Panel
var _title: Label
var _hint: Label
var _board: Control
var _status: Label
var _btn_restart: Button
var _btn_close: Button


func _ready() -> void:
	layer = 8
	revealed = []
	for i in range(CELL_COUNT):
		revealed.append(false)
	_ensure_ui()
	if not _opened:
		visible = false
	_refresh_status()
	_board.queue_redraw()


func open_puzzle() -> void:
	_ensure_ui()
	_generation += 1
	_reset_board()
	_opened = true
	visible = true


func close_puzzle() -> void:
	_generation += 1
	_opened = false
	visible = false


func is_open() -> bool:
	return visible


func restart() -> void:
	if state == 1:
		return
	_ensure_ui()
	_generation += 1
	_reset_board()


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	_build_ui()


func _reset_board() -> void:
	state = 0
	mines.clear()
	for i in range(CELL_COUNT):
		if i >= revealed.size():
			revealed.append(false)
		else:
			revealed[i] = false
	_boom_idx = -1
	_hover_idx = -1
	_solved_emitted = false
	if _status != null:
		_refresh_status()
	if _board != null:
		_board.queue_redraw()


# ---------------------------------------------------------------- UI 构建

func _build_ui() -> void:
	_dim = ColorRect.new()
	_dim.size = Vector2(640, 360)
	_dim.color = Color(0.02, 0.02, 0.03, 0.78)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	var panel_size := Vector2(260, 286)
	_panel = Panel.new()
	_panel.size = panel_size
	_panel.position = Vector2((640.0 - panel_size.x) / 2.0, (360.0 - panel_size.y) / 2.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.09, 0.08, 0.97)
	panel_style.border_color = Color(0.60, 0.50, 0.34)
	panel_style.border_width_left = 2
	panel_style.border_width_right = 2
	panel_style.border_width_top = 2
	panel_style.border_width_bottom = 2
	panel_style.corner_radius_top_left = 6
	panel_style.corner_radius_top_right = 6
	panel_style.corner_radius_bottom_left = 6
	panel_style.corner_radius_bottom_right = 6
	_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_panel)

	_title = Label.new()
	_title.position = Vector2(10, 12)
	_title.size = Vector2(240, 22)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", Color(0.94, 0.88, 0.74))
	_title.add_theme_font_size_override("font_size", 16)
	_title.text = StoryDB.get_ui("house_puzzle_mine_title")
	_panel.add_child(_title)

	_hint = Label.new()
	_hint.position = Vector2(10, 38)
	_hint.size = Vector2(240, 16)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", Color(0.72, 0.66, 0.55))
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.text = StoryDB.get_ui("house_puzzle_mine_hint")
	_panel.add_child(_hint)

	_board = Control.new()
	_board.position = Vector2((panel_size.x - BOARD_SIZE) / 2.0, 62)
	_board.size = Vector2(BOARD_SIZE, BOARD_SIZE)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.gui_input.connect(_on_board_gui_input)
	_board.draw.connect(_on_board_draw)
	_panel.add_child(_board)

	_status = Label.new()
	_status.position = Vector2(10, 214)
	_status.size = Vector2(240, 16)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", Color(0.72, 0.66, 0.55))
	_status.add_theme_font_size_override("font_size", 11)
	_panel.add_child(_status)

	_btn_restart = Button.new()
	_btn_restart.position = Vector2(25, 242)
	_btn_restart.size = Vector2(105, 26)
	_btn_restart.focus_mode = Control.FOCUS_NONE
	_btn_restart.text = StoryDB.get_ui("house_puzzle_mine_restart")
	_btn_restart.pressed.connect(_on_restart_pressed)
	_panel.add_child(_btn_restart)

	_btn_close = Button.new()
	_btn_close.position = Vector2(130, 242)
	_btn_close.size = Vector2(105, 26)
	_btn_close.focus_mode = Control.FOCUS_NONE
	_btn_close.text = StoryDB.get_ui("house_puzzle_mine_close")
	_btn_close.pressed.connect(_on_close_pressed)
	_panel.add_child(_btn_close)

	_style_buttons()


func _style_buttons() -> void:
	for btn in [_btn_restart, _btn_close]:
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.16, 0.135, 0.1)
		normal.border_color = Color(0.42, 0.35, 0.24)
		normal.border_width_left = 1
		normal.border_width_right = 1
		normal.border_width_top = 1
		normal.border_width_bottom = 1
		normal.corner_radius_top_left = 3
		normal.corner_radius_top_right = 3
		normal.corner_radius_bottom_left = 3
		normal.corner_radius_bottom_right = 3
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(0.26, 0.21, 0.15)
		hover.border_color = Color(0.62, 0.5, 0.34)
		hover.border_width_left = 1
		hover.border_width_right = 1
		hover.border_width_top = 1
		hover.border_width_bottom = 1
		hover.corner_radius_top_left = 3
		hover.corner_radius_top_right = 3
		hover.corner_radius_bottom_left = 3
		hover.corner_radius_bottom_right = 3
		var pressed := StyleBoxFlat.new()
		pressed.bg_color = Color(0.18, 0.14, 0.09)
		pressed.border_color = Color(0.8, 0.66, 0.42)
		pressed.border_width_left = 1
		pressed.border_width_right = 1
		pressed.border_width_top = 1
		pressed.border_width_bottom = 1
		pressed.corner_radius_top_left = 3
		pressed.corner_radius_top_right = 3
		pressed.corner_radius_bottom_left = 3
		pressed.corner_radius_bottom_right = 3
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
		btn.add_theme_color_override("font_hover_color", Color(0.90, 0.86, 0.76))
		btn.add_theme_color_override("font_pressed_color", Color(0.90, 0.86, 0.76))
		btn.add_theme_color_override("font_focus_color", Color(0.90, 0.86, 0.76))
		btn.add_theme_font_size_override("font_size", 11)


# ---------------------------------------------------------------- 交互逻辑

func _on_board_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var idx := _idx_at(event.position)
		if idx != _hover_idx:
			_hover_idx = idx
			_board.queue_redraw()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var idx := _idx_at(event.position)
		if idx >= 0:
			try_click(idx)


func _idx_at(pos: Vector2) -> int:
	var col := int(pos.x / CELL)
	var row := int(pos.y / CELL)
	if col < 0 or col >= SIZE or row < 0 or row >= SIZE:
		return -1
	return row * SIZE + col


func try_click(idx: int) -> void:
	if not visible:
		return
	if state == 1 or state == 2:
		return
	if revealed[idx]:
		return
	if mines.is_empty():
		_lay_mines(idx)
	if mines.has(idx):
		_boom(idx)
		return
	_reveal_flood(idx)
	_refresh_status()
	_board.queue_redraw()
	_check_win()


func _reveal_flood(start: int) -> void:
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var cur: int = queue.pop_back()
		if revealed[cur]:
			continue
		revealed[cur] = true
		if _count_mines(cur) == 0:
			for n in _neighbors(cur):
				if not revealed[n] and not mines.has(n):
					queue.append(n)


func _check_win() -> void:
	if opened_safe_count() == SAFE_COUNT:
		state = 1
		if not _solved_emitted:
			_solved_emitted = true
			solved.emit()
	_refresh_status()
	_board.queue_redraw()


func _boom(idx: int) -> void:
	state = 2
	_boom_idx = idx
	_refresh_status()
	_board.queue_redraw()
	var gen := _generation
	var timer := get_tree().create_timer(BOOM_DELAY)
	timer.timeout.connect(func():
		if gen != _generation:
			return
		if not visible:
			return
		_reset_board()
	)


func _lay_mines(safe_idx: int) -> void:
	var rng := RandomNumberGenerator.new()
	if board_seed >= 0:
		rng.seed = board_seed
	else:
		rng.randomize()
	var excluded: Dictionary = {}
	excluded[safe_idx] = true
	for n in _neighbors(safe_idx):
		excluded[n] = true
	var candidates: Array[int] = []
	for i in range(CELL_COUNT):
		if not excluded.has(i):
			candidates.append(i)
	for i in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp
	mines.clear()
	for k in range(MINE_COUNT):
		mines.append(candidates[k])


func _neighbors(idx: int) -> Array[int]:
	var r := idx / SIZE
	var c := idx % SIZE
	var out: Array[int] = []
	for dr: int in [-1, 0, 1]:
		for dc: int in [-1, 0, 1]:
			if dr == 0 and dc == 0:
				continue
			var nr: int = r + dr
			var nc: int = c + dc
			if nr >= 0 and nr < SIZE and nc >= 0 and nc < SIZE:
				out.append(nr * SIZE + nc)
	return out


func _count_mines(idx: int) -> int:
	var n := 0
	for m in mines:
		if m in _neighbors(idx):
			n += 1
	return n


# ---------------------------------------------------------------- 键盘 / 按钮

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		_emit_cancel()


func _emit_cancel() -> void:
	if not visible:
		return
	if state == 1:
		return
	canceled.emit()


func _on_restart_pressed() -> void:
	if state == 1:
		return
	restart()


func _on_close_pressed() -> void:
	if state == 1:
		return
	_emit_cancel()
	close_puzzle()


# ---------------------------------------------------------------- 状态文案

func _refresh_status() -> void:
	if _status == null:
		return
	if state == 2:
		_status.text = StoryDB.get_ui("house_puzzle_mine_boom")
	elif state == 1:
		_status.text = StoryDB.get_ui("house_puzzle_mine_done")
	else:
		_status.text = StoryDB.get_ui("house_puzzle_mine_progress").format([opened_safe_count(), SAFE_COUNT])


# ---------------------------------------------------------------- 棋盘绘制

func _on_board_draw() -> void:
	for idx in range(CELL_COUNT):
		var r := idx / SIZE
		var c := idx % SIZE
		var rect := Rect2(c * CELL, r * CELL, CELL - 1, CELL - 1)
		if revealed[idx]:
			_draw_revealed(rect, idx)
		else:
			_draw_unrevealed(rect, idx)


func _draw_unrevealed(rect: Rect2, idx: int) -> void:
	var frame := Color(0.52, 0.43, 0.28)
	var face := Color(0.36, 0.24, 0.14)
	if idx == _hover_idx and state != 1:
		face = Color(0.45, 0.32, 0.18)
	if mines.has(idx) and state == 2:
		_board.draw_rect(rect, Color(0.45, 0.16, 0.14))
		var center := rect.get_center()
		_board.draw_circle(center, 4.0, Color(0.80, 0.66, 0.42))
		return
	_board.draw_rect(rect, frame)
	var inner := Rect2(rect.position + Vector2(2, 2), rect.size - Vector2(4, 4))
	_board.draw_rect(inner, face)
	var center := rect.get_center()
	_board.draw_circle(center, 4.0, Color(0.80, 0.66, 0.42))
	_board.draw_circle(center, 1.6, Color(0.55, 0.44, 0.26))


func _draw_revealed(rect: Rect2, idx: int) -> void:
	if idx == _boom_idx:
		_board.draw_rect(rect, Color(0.72, 0.26, 0.22))
		_draw_text(rect, "X", Color(0.94, 0.88, 0.74))
		return
	_board.draw_rect(rect, Color(0.055, 0.05, 0.045))
	_board.draw_rect(rect, Color(0.20, 0.18, 0.15), false, 1.0)
	var n := _count_mines(idx)
	if n > 0:
		_draw_text(rect, str(n), _number_color(n))


func _draw_text(rect: Rect2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var y := rect.position.y + (rect.size.y + 14.0) / 2.0
	_board.draw_string(font, Vector2(rect.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, color)


func _number_color(n: int) -> Color:
	match n:
		1: return Color(0.45, 0.72, 0.86)
		2: return Color(0.62, 0.86, 0.56)
		3: return Color(0.86, 0.42, 0.36)
		4: return Color(0.72, 0.56, 0.86)
		_: return Color(0.80, 0.66, 0.42)


# ---------------------------------------------------------------- 测试钩子

func get_cell_screen_pos(idx: int) -> Vector2:
	var r := idx / SIZE
	var c := idx % SIZE
	var local := Vector2(c * CELL + CELL / 2.0, r * CELL + CELL / 2.0)
	return _board.get_global_rect().position + local


func is_won() -> bool:
	return state == 1


func get_safe_cells() -> Array[int]:
	if mines.is_empty():
		return []
	var out: Array[int] = []
	for i in range(CELL_COUNT):
		if not mines.has(i):
			out.append(i)
	out.sort()
	return out


func opened_safe_count() -> int:
	var n := 0
	for i in range(CELL_COUNT):
		if revealed[i] and not mines.has(i):
			n += 1
	return n

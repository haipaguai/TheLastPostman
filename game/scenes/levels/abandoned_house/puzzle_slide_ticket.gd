extends CanvasLayer
## F2L 二楼左间门锁：3×3 像素风数字华容道（火车票谜面）。
## 契约：extends CanvasLayer；signal solved/canceled；open_puzzle/close_puzzle/is_open/restart；
## layer=8；Dim+Panel；文案走 StoryDB.get_ui；gui_input 判定；Esc 取消；附测试钩子。
## 贴图未 import（load 返回 null）时走占位色块分支，点击判定与求解逻辑不依赖贴图存在。

signal solved
signal canceled

const GRID: int = 3
const CELL: int = 48
const TICKET_TEX_PATH: String = "res://assets/art/props/abandoned_house/ticket_f2l.png"
const SOLVED: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8]
const SHUFFLE_STEPS: int = 80

var tiles: Array[int] = SOLVED.duplicate()
var move_count: int = 0
var _solved_emitted: bool = false

var _tex: Texture2D = null
var _hover_cell: int = -1

var _dim: ColorRect
var _panel: Panel
var _title: Label
var _hint: Label
var _progress: Label
var _board: Control
var _ref_label: Label
var _ref_tex: TextureRect
var _restart_btn: Button
var _close_btn: Button


func _ready() -> void:
	layer = 8
	visible = false
	_tex = load(TICKET_TEX_PATH)
	_build_ui()


# ── 开关 ──────────────────────────────────────────────────────

func open_puzzle() -> void:
	restart()
	visible = true


func close_puzzle() -> void:
	visible = false
	_hover_cell = -1
	if _board != null:
		_board.queue_redraw()


func is_open() -> bool:
	return visible


func restart() -> void:
	_shuffle()
	move_count = 0
	_solved_emitted = false
	_refresh()


func is_solved() -> bool:
	return _solved_emitted


# ── 局面操作 ──────────────────────────────────────────────────

## 点击逻辑内部入口：点击 cell（与空格四邻相邻则滑入）。返回是否发生移动。
func try_move(cell: int) -> bool:
	if not visible or _solved_emitted:
		return false
	if cell < 0 or cell >= GRID * GRID:
		return false
	var blank := tiles.find(8)
	if cell == blank:
		return false
	if not _neighbors(blank).has(cell):
		return false
	var tmp: int = tiles[blank]
	tiles[blank] = tiles[cell]
	tiles[cell] = tmp
	move_count += 1
	_refresh()
	if tiles == SOLVED:
		_solved_emitted = true
		_refresh()
		solved.emit()
	return true


func get_blank_cell() -> int:
	return tiles.find(8)


func get_cell_screen_pos(cell: int) -> Vector2:
	var col := cell % GRID
	var row := cell / GRID
	var local := Vector2(col * CELL + CELL / 2.0, row * CELL + CELL / 2.0)
	return _board.get_global_rect().position + local


## 从当前 tiles 出发，BFS 求「依次点击的格子序号」序列；按序点完即回到 SOLVED。
func get_solution_moves() -> Array[int]:
	return _bfs_solution(tiles.duplicate())


# ── 打乱（80 步合法随机移动，避免立刻回退；若走完仍是完成态则继续走）──

func _shuffle() -> void:
	tiles = SOLVED.duplicate()
	var last_blank := -1
	for _i in SHUFFLE_STEPS:
		var blank := tiles.find(8)
		var opts: Array[int] = []
		for n in _neighbors(blank):
			if n != last_blank:
				opts.append(n)
		if opts.is_empty():
			opts = _neighbors(blank)
		var pick: int = opts[randi() % opts.size()]
		var tmp: int = tiles[blank]
		tiles[blank] = tiles[pick]
		tiles[pick] = tmp
		last_blank = blank
	while tiles == SOLVED:
		var blank := tiles.find(8)
		var ns := _neighbors(blank)
		var pick: int = ns[randi() % ns.size()]
		var tmp: int = tiles[blank]
		tiles[blank] = tiles[pick]
		tiles[pick] = tmp


func _neighbors(cell: int) -> Array[int]:
	var res: Array[int] = []
	var col := cell % GRID
	var row := cell / GRID
	if row > 0:
		res.append(cell - GRID)
	if row < GRID - 1:
		res.append(cell + GRID)
	if col > 0:
		res.append(cell - 1)
	if col < GRID - 1:
		res.append(cell + 1)
	return res


# ── BFS 求解 ──────────────────────────────────────────────────

func _key(a: Array[int]) -> String:
	var parts: Array[String] = []
	for v in a:
		parts.append(str(v))
	return ",".join(parts)


func _decode(key: String) -> Array[int]:
	var arr: Array[int] = []
	for s in key.split(","):
		arr.append(int(s))
	return arr


func _bfs_solution(start: Array[int]) -> Array[int]:
	if start == SOLVED:
		return []
	var start_key := _key(start)
	var solved_key := _key(SOLVED)
	var prev := {}  # 目标 key -> [前驱 key, 点击的格子]
	var q: Array[String] = [start_key]
	prev[start_key] = []
	while not q.is_empty():
		var key: String = q.pop_front()
		if key == solved_key:
			break
		var state := _decode(key)
		var blank := state.find(8)
		for n in _neighbors(blank):
			var ns := state.duplicate()
			var tmp: int = ns[blank]
			ns[blank] = ns[n]
			ns[n] = tmp
			var nk := _key(ns)
			if not prev.has(nk):
				prev[nk] = [key, n]
				q.append(nk)
	var moves: Array[int] = []
	var cur := solved_key
	while cur != start_key:
		var p: Array = prev[cur]
		moves.append(p[1])
		cur = p[0]
	moves.reverse()
	return moves


# ── UI 构建 ───────────────────────────────────────────────────

func _build_ui() -> void:
	_dim = ColorRect.new()
	_dim.size = Vector2(640, 360)
	_dim.color = Color(0.02, 0.02, 0.03, 0.78)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_panel = Panel.new()
	_panel.position = Vector2(170, 36)
	_panel.size = Vector2(300, 252)
	var sb_panel := StyleBoxFlat.new()
	sb_panel.bg_color = Color(0.10, 0.09, 0.08, 0.97)
	sb_panel.border_width_left = 2
	sb_panel.border_width_top = 2
	sb_panel.border_width_right = 2
	sb_panel.border_width_bottom = 2
	sb_panel.border_color = Color(0.60, 0.50, 0.34)
	sb_panel.corner_radius_top_left = 6
	sb_panel.corner_radius_top_right = 6
	sb_panel.corner_radius_bottom_right = 6
	sb_panel.corner_radius_bottom_left = 6
	_panel.add_theme_stylebox_override("panel", sb_panel)
	add_child(_panel)

	_title = Label.new()
	_title.text = StoryDB.get_ui("house_puzzle_slide_title")
	_title.add_theme_color_override("font_color", Color(0.94, 0.88, 0.74))
	_title.add_theme_font_size_override("font_size", 16)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.position = Vector2(10, 8)
	_title.size = Vector2(280, 24)
	_panel.add_child(_title)

	_hint = Label.new()
	_hint.text = StoryDB.get_ui("house_puzzle_slide_hint")
	_hint.add_theme_color_override("font_color", Color(0.72, 0.66, 0.55))
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(10, 34)
	_hint.size = Vector2(280, 18)
	_panel.add_child(_hint)

	_board = Control.new()
	_board.position = Vector2(24, 60)
	_board.size = Vector2(CELL * GRID, CELL * GRID)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_board.gui_input.connect(_on_board_gui_input)
	_board.draw.connect(_on_board_draw)
	_panel.add_child(_board)

	_ref_label = Label.new()
	_ref_label.text = StoryDB.get_ui("house_puzzle_slide_ref")
	_ref_label.add_theme_color_override("font_color", Color(0.72, 0.66, 0.55))
	_ref_label.add_theme_font_size_override("font_size", 11)
	_ref_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ref_label.position = Vector2(196, 60)
	_ref_label.size = Vector2(54, 16)
	_panel.add_child(_ref_label)

	_ref_tex = TextureRect.new()
	_ref_tex.position = Vector2(196, 78)
	_ref_tex.size = Vector2(54, 54)
	_ref_tex.texture = _tex
	_ref_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ref_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ref_tex.stretch_mode = TextureRect.STRETCH_SCALE
	var sb_ref := StyleBoxFlat.new()
	sb_ref.bg_color = Color(0.055, 0.05, 0.045)
	sb_ref.border_width_left = 1
	sb_ref.border_width_top = 1
	sb_ref.border_width_right = 1
	sb_ref.border_width_bottom = 1
	sb_ref.border_color = Color(0.60, 0.50, 0.34)
	sb_ref.corner_radius_top_left = 2
	sb_ref.corner_radius_top_right = 2
	sb_ref.corner_radius_bottom_right = 2
	sb_ref.corner_radius_bottom_left = 2
	_ref_tex.add_theme_stylebox_override("panel", sb_ref)
	_panel.add_child(_ref_tex)

	_progress = Label.new()
	_progress.add_theme_color_override("font_color", Color(0.72, 0.66, 0.55))
	_progress.add_theme_font_size_override("font_size", 11)
	_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress.position = Vector2(10, 214)
	_progress.size = Vector2(280, 18)
	_panel.add_child(_progress)

	_restart_btn = Button.new()
	_restart_btn.text = StoryDB.get_ui("house_puzzle_slide_restart")
	_restart_btn.position = Vector2(48, 236)
	_restart_btn.size = Vector2(92, 26)
	_style_button(_restart_btn)
	_restart_btn.pressed.connect(_on_restart_pressed)
	_panel.add_child(_restart_btn)

	_close_btn = Button.new()
	_close_btn.text = StoryDB.get_ui("house_puzzle_slide_close")
	_close_btn.position = Vector2(160, 236)
	_close_btn.size = Vector2(92, 26)
	_style_button(_close_btn)
	_close_btn.pressed.connect(_on_close_pressed)
	_panel.add_child(_close_btn)

	_refresh()


func _style_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.16, 0.135, 0.1)
	normal.border_width_left = 1
	normal.border_width_top = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.border_color = Color(0.42, 0.35, 0.24)
	normal.corner_radius_top_left = 3
	normal.corner_radius_top_right = 3
	normal.corner_radius_bottom_right = 3
	normal.corner_radius_bottom_left = 3
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.26, 0.21, 0.15)
	hover.border_width_left = 1
	hover.border_width_top = 1
	hover.border_width_right = 1
	hover.border_width_bottom = 1
	hover.border_color = Color(0.62, 0.50, 0.34)
	hover.corner_radius_top_left = 3
	hover.corner_radius_top_right = 3
	hover.corner_radius_bottom_right = 3
	hover.corner_radius_bottom_left = 3
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.18, 0.14, 0.09)
	pressed.border_width_left = 1
	pressed.border_width_top = 1
	pressed.border_width_right = 1
	pressed.border_width_bottom = 1
	pressed.border_color = Color(0.80, 0.66, 0.42)
	pressed.corner_radius_top_left = 3
	pressed.corner_radius_top_right = 3
	pressed.corner_radius_bottom_right = 3
	pressed.corner_radius_bottom_left = 3
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
	btn.add_theme_color_override("font_hover_color", Color(0.90, 0.86, 0.76))
	btn.add_theme_color_override("font_pressed_color", Color(0.90, 0.86, 0.76))
	btn.add_theme_color_override("font_focus_color", Color(0.90, 0.86, 0.76))
	btn.add_theme_font_size_override("font_size", 11)
	btn.focus_mode = Control.FOCUS_NONE


# ── 交互 ──────────────────────────────────────────────────────

func _on_restart_pressed() -> void:
	restart()


func _on_close_pressed() -> void:
	_emit_cancel()


func _emit_cancel() -> void:
	if _solved_emitted or not visible:
		return
	canceled.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_emit_cancel()


func _on_board_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover_cell = _cell_at(event.position)
		_board.queue_redraw()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var c := _cell_at(event.position)
		if c >= 0:
			try_move(c)


func _cell_at(pos: Vector2) -> int:
	if pos.x < 0 or pos.x >= CELL * GRID or pos.y < 0 or pos.y >= CELL * GRID:
		return -1
	var col := int(pos.x / CELL)
	var row := int(pos.y / CELL)
	return row * GRID + col


# ── 绘制 ──────────────────────────────────────────────────────

func _on_board_draw() -> void:
	# 棋盘底：内凹暗木
	_board.draw_rect(Rect2(0, 0, CELL * GRID, CELL * GRID), Color(0.07, 0.06, 0.05))
	for cell in GRID * GRID:
		var col := cell % GRID
		var row := cell / GRID
		var rect := Rect2(col * CELL, row * CELL, CELL, CELL)
		var id: int = tiles[cell]
		if id == 8:
			_board.draw_rect(rect, Color(0.055, 0.05, 0.045))
			_board.draw_rect(rect, Color(0.52, 0.43, 0.28), false, 1.0)
		else:
			if _tex != null:
				var src := Rect2((id % GRID) * CELL, (id / GRID) * CELL, CELL, CELL)
				_board.draw_texture_rect_region(_tex, rect, src)
			else:
				var f := 0.16 + 0.055 * float(id % 5)
				_board.draw_rect(rect, Color(f, f * 0.92, f * 0.78))
				_board.draw_string(ThemeDB.fallback_font,
					rect.get_center() - Vector2(6, 1), str(id),
					HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color(0.80, 0.75, 0.62))
		# 1px 暗缝
		_board.draw_line(Vector2(rect.position.x, rect.end.y - 1),
			Vector2(rect.end.x, rect.end.y - 1), Color(0.03, 0.03, 0.02), 1.0)
		_board.draw_line(Vector2(rect.end.x - 1, rect.position.y),
			Vector2(rect.end.x - 1, rect.end.y), Color(0.03, 0.03, 0.02), 1.0)
	# hover：可滑动相邻格黄铜描边
	if _hover_cell >= 0 and not _solved_emitted:
		var blank := tiles.find(8)
		if _neighbors(blank).has(_hover_cell):
			var hc := _hover_cell % GRID
			var hr := _hover_cell / GRID
			_board.draw_rect(Rect2(hc * CELL, hr * CELL, CELL, CELL),
				Color(0.80, 0.66, 0.42), false, 2.0)
	# 外框黄铜细边
	_board.draw_rect(Rect2(0, 0, CELL * GRID, CELL * GRID),
		Color(0.60, 0.50, 0.34), false, 1.5)


func _refresh() -> void:
	if _progress != null:
		if _solved_emitted:
			_progress.text = StoryDB.get_ui("house_puzzle_slide_done")
		else:
			_progress.text = StoryDB.get_ui("house_puzzle_slide_progress").format([move_count])
	if _board != null:
		_board.queue_redraw()

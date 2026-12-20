extends CanvasLayer
## 森林 A 段「被撕碎的寻人启事」：2 列 × 3 行碎片拼图 + 完整启事查看两种模式。
## 点击/键盘选中两块碎片交换，归位后锁定并给出吸附反馈；全部归位发出 completed。
## Esc / 关闭按钮发出 canceled（不自行隐藏，由 forest.gd 调 close_ui）。
## 只管界面与输入，不读写 GameState；可见文案全部来自 StoryDB.get_ui。

signal completed
signal canceled

const COLS: int = 2
const ROWS: int = 3
const COUNT: int = 6
const TILE_SIZE: int = 64

var _order: Array[int] = [0, 1, 2, 3, 4, 5]
var _locked: Array[bool] = [false, false, false, false, false, false]
var _selected: int = -1
var _cursor: int = 0
var _view_mode: bool = false
var _solved: bool = false
var _started: bool = false

@onready var dim: ColorRect = $Dim
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/Title
@onready var hint_label: Label = $Panel/Hint
@onready var progress_label: Label = $Panel/Progress
@onready var grid: GridContainer = $Panel/Grid
@onready var poster_view: TextureRect = $Panel/PosterView
@onready var view_caption: Label = $Panel/ViewCaption
@onready var close_btn: Button = $Panel/CloseBtn
@onready var key_hint: Label = $Panel/KeyHint

var _tile_buttons: Array[Button] = []
var _piece_tex: Array[Texture2D] = []

var _sb_normal: StyleBoxFlat
var _sb_hover: StyleBoxFlat
var _sb_selected: StyleBoxFlat
var _sb_locked: StyleBoxFlat
var _sb_cursor: StyleBoxFlat


func _ready() -> void:
	_make_styleboxes()
	for i in COUNT:
		var tile: Button = grid.get_node("Tile%d" % i) as Button
		_tile_buttons.append(tile)
		_piece_tex.append(tile.icon)
		tile.pressed.connect(_on_tile_pressed.bind(i))
	close_btn.pressed.connect(_on_cancel)
	title_label.text = StoryDB.get_ui("forest_photo_title")
	hint_label.text = StoryDB.get_ui("forest_photo_hint")
	progress_label.text = StoryDB.get_ui("forest_photo_progress").format([get_locked_count()])
	key_hint.text = StoryDB.get_ui("forest_photo_key_hint")
	close_btn.text = StoryDB.get_ui("forest_photo_close")
	visible = false


# ── 开关 ──────────────────────────────────────────────────────

func open_puzzle(forced_order: Array = []) -> void:
	_view_mode = false
	_solved = false
	_started = true
	_selected = -1
	_cursor = 0
	if forced_order.size() == COUNT and _is_permutation(forced_order):
		_order.clear()
		for v in forced_order:
			_order.append(int(v))
	else:
		_order = _shuffle_derangement()
	_locked.clear()
	for i in COUNT:
		_locked.append(false)
	visible = true
	poster_view.visible = false
	view_caption.visible = false
	grid.visible = true
	hint_label.visible = true
	progress_label.visible = true
	key_hint.visible = true
	title_label.text = StoryDB.get_ui("forest_photo_title")
	hint_label.text = StoryDB.get_ui("forest_photo_hint")
	key_hint.text = StoryDB.get_ui("forest_photo_key_hint")
	close_btn.text = StoryDB.get_ui("forest_photo_close")
	_refresh()


func open_view() -> void:
	_view_mode = true
	_solved = false
	_started = true
	_selected = -1
	_cursor = 0
	visible = true
	grid.visible = false
	hint_label.visible = false
	progress_label.visible = false
	key_hint.visible = false
	poster_view.visible = true
	view_caption.visible = true
	title_label.text = StoryDB.get_ui("forest_photo_view_title")
	close_btn.text = StoryDB.get_ui("forest_photo_view_close")
	view_caption.text = StoryDB.get_ui("forest_photo_view_caption")
	_refresh()


func close_ui() -> void:
	visible = false


func _on_cancel() -> void:
	if not visible or _solved:
		return
	canceled.emit()


# ── 只读查询（供 forest.gd 与冒烟测试调用）──────────────────────

func is_view_mode() -> bool:
	return _view_mode


func is_solved() -> bool:
	return _solved


func get_order() -> Array[int]:
	return _order.duplicate()


func get_selected() -> int:
	return _selected


func get_cursor() -> int:
	return _cursor


func is_tile_locked(pos: int) -> bool:
	return pos >= 0 and pos < COUNT and _locked[pos]


func get_locked_count() -> int:
	var n: int = 0
	for i in COUNT:
		if _locked[i]:
			n += 1
	return n


# ── 选块 / 交换 ───────────────────────────────────────────────

func _on_tile_pressed(i: int) -> void:
	select_or_swap(i)


func select_or_swap(pos: int) -> void:
	if _view_mode or not visible or _solved:
		return
	if pos < 0 or pos >= COUNT or _locked[pos]:
		return
	if _selected == -1:
		_selected = pos
		_cursor = pos
		_refresh()
		return
	if _selected == pos:
		_selected = -1
		_refresh()
		return
	var first: int = _selected
	var tmp: int = _order[first]
	_order[first] = _order[pos]
	_order[pos] = tmp
	_selected = -1
	_cursor = pos
	for i in [first, pos]:
		if _order[i] == i:
			_locked[i] = true
			_snap_feedback(_tile_buttons[i])
	_refresh()
	if _check_solved():
		_solved = true
		_refresh()
		completed.emit()


func activate_cursor() -> void:
	select_or_swap(_cursor)


func _move_cursor(dx: int, dy: int) -> void:
	var col: int = _cursor % COLS
	var row: int = _cursor / COLS
	col = clampi(col + dx, 0, COLS - 1)
	row = clampi(row + dy, 0, ROWS - 1)
	_cursor = row * COLS + col
	_refresh()


func _check_solved() -> bool:
	for i in COUNT:
		if _order[i] != i:
			return false
	return true


# ── 输入 ──────────────────────────────────────────────────────

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_on_cancel()
			return
		if _view_mode:
			return
		match event.keycode:
			KEY_LEFT, KEY_A:
				get_viewport().set_input_as_handled()
				_move_cursor(-1, 0)
			KEY_RIGHT, KEY_D:
				get_viewport().set_input_as_handled()
				_move_cursor(1, 0)
			KEY_UP, KEY_W:
				get_viewport().set_input_as_handled()
				_move_cursor(0, -1)
			KEY_DOWN, KEY_S:
				get_viewport().set_input_as_handled()
				_move_cursor(0, 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				get_viewport().set_input_as_handled()
				activate_cursor()
			_:
				if event.is_action_pressed("interact"):
					get_viewport().set_input_as_handled()
					activate_cursor()


# ── 洗牌（保证无碎片在原位的错排）──────────────────────────────

func _is_permutation(arr: Array) -> bool:
	if arr.size() != COUNT:
		return false
	var seen: Array[bool] = [false, false, false, false, false, false]
	for v in arr:
		if not (v is int) or v < 0 or v >= COUNT:
			return false
		if seen[v]:
			return false
		seen[v] = true
	return true


func _shuffle_derangement() -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result: Array[int] = []
	while true:
		result.clear()
		for i in COUNT:
			result.append(i)
		result.shuffle()
		var ok: bool = true
		for i in COUNT:
			if result[i] == i:
				ok = false
				break
		if ok:
			return result
	return result


# ── 界面刷新与样式 ────────────────────────────────────────────

func _refresh() -> void:
	for i in COUNT:
		var tile: Button = _tile_buttons[i]
		tile.icon = _piece_tex[_order[i]]
		var sb_normal: StyleBoxFlat = _sb_normal
		var sb_hover: StyleBoxFlat = _sb_hover
		var modulate: Color = Color(1, 1, 1, 1)
		if _locked[i]:
			sb_normal = _sb_locked
			sb_hover = _sb_locked
			modulate = Color(1.05, 1.05, 0.95, 1.0)
		elif _selected == i:
			sb_normal = _sb_selected
			sb_hover = _sb_selected
			modulate = Color(1.15, 1.1, 1.0, 1.0)
		elif _cursor == i:
			sb_normal = _sb_cursor
			sb_hover = _sb_hover
			modulate = Color(1.08, 1.05, 1.0, 1.0)
		tile.add_theme_stylebox_override("normal", sb_normal)
		tile.add_theme_stylebox_override("hover", sb_hover)
		tile.add_theme_stylebox_override("pressed", sb_normal)
		tile.modulate = modulate
	progress_label.text = StoryDB.get_ui("forest_photo_progress").format([get_locked_count()])


func _snap_feedback(btn: Button) -> void:
	if btn == null:
		return
	btn.modulate = Color(1.4, 1.3, 1.0, 1.0)
	var tw: Tween = create_tween()
	tw.tween_property(btn, "modulate", Color(1.05, 1.05, 0.95, 1.0), 0.15)


func _make_styleboxes() -> void:
	_sb_normal = _make_box(Color(0.055, 0.05, 0.045, 1), Color(0.52, 0.43, 0.28, 1), 2, 4)
	_sb_hover = _make_box(Color(0.095, 0.085, 0.07, 1), Color(0.7, 0.58, 0.38, 1), 2, 4)
	_sb_selected = _make_box(Color(0.2, 0.15, 0.08, 1), Color(0.95, 0.78, 0.35, 1), 4, 4)
	_sb_locked = _make_box(Color(0.12, 0.13, 0.08, 1), Color(0.72, 0.82, 0.5, 1), 3, 4)
	_sb_cursor = _make_box(Color(0.075, 0.068, 0.055, 1), Color(0.78, 0.66, 0.44, 1), 1, 4)


func _make_box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.border_color = border
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	return sb

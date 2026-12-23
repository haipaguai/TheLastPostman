extends CanvasLayer
## lighthouse_chess_panel：L2 木梯前象棋残局门禁面板（CanvasLayer，复用滚轮锁配色与按钮样式）。
## 只负责界面 / 输入 / 走子判定；不读写 GameState，开关与状态由 lighthouse.gd 控制器处理。
## 信号 solved（一步将死）/ canceled（退出）；方法 open_board() / close_board()。

signal solved
signal canceled

const RULES_PATH := "res://scenes/levels/lighthouse/lighthouse_chess_rules.gd"
const BOARD_TEX := "res://assets/art/ui/xiangqi/board.png"
const PIECE_TEX := {
	"K": "res://assets/art/ui/xiangqi/piece_shuai.png",
	"R": "res://assets/art/ui/xiangqi/piece_ju.png",
	"P": "res://assets/art/ui/xiangqi/piece_bing.png",
	"k": "res://assets/art/ui/xiangqi/piece_jiang.png",
	"a": "res://assets/art/ui/xiangqi/piece_shi.png",
}
const GLYPH := {"K": "帅", "R": "车", "P": "兵", "k": "将", "a": "士"}

@onready var title_label: Label = $Panel/Title
@onready var subtitle_label: Label = $Panel/Subtitle
@onready var status_label: Label = $Panel/Status
@onready var hint_more: Label = $Panel/HintMore
@onready var reset_btn: Button = $Panel/ResetBtn
@onready var close_btn: Button = $Panel/CloseBtn
@onready var board_rect: TextureRect = $Panel/Board
@onready var piece_layer: Control = $Panel/PieceLayer
@onready var cursor: Panel = $Panel/Cursor
@onready var select_mark: Panel = $Panel/SelectMark

var _rules
var _board: Dictionary = {}
var _selected: Variant = null
var _cursor_sq: Vector2i = Vector2i(4, 9)
var _fail_count: int = 0
var _locked: bool = false
var _textures: Dictionary = {}


func _ready() -> void:
	_rules = load(RULES_PATH)
	title_label.text = _ui_or("lighthouse_chess_title", "老李的残局")
	subtitle_label.text = _ui_or("lighthouse_chess_subtitle", "红先，一步将死")
	status_label.text = _ui_or("lighthouse_chess_status_ready", "红方走棋。点红子，再点落点。")
	hint_more.visible = false
	reset_btn.text = _ui_or("lighthouse_chess_reset", "重摆")
	close_btn.text = _ui_or("lighthouse_chess_close", "先不下了")
	reset_btn.pressed.connect(_on_reset_pressed)
	close_btn.pressed.connect(_on_cancel)
	if ResourceLoader.exists(BOARD_TEX):
		board_rect.texture = load(BOARD_TEX)
	visible = false


func _ui_or(key: String, fallback: String) -> String:
	var s: String = StoryDB.get_ui(key)
	return fallback if s.is_empty() else s


# ── 开关 ──────────────────────────────────────────────────────

func open_board() -> void:
	_board = _rules.initial_board()
	_selected = null
	_cursor_sq = Vector2i(4, 9)
	_fail_count = 0
	_locked = false
	status_label.text = _ui_or("lighthouse_chess_status_ready", "红方走棋。点红子，再点落点。")
	hint_more.visible = false
	visible = true
	_refresh()


func close_board() -> void:
	visible = false


# ── 输入：键盘 + 鼠标 ──────────────────────────────────────────

func _input(event: InputEvent) -> void:
	if not visible or _locked:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_on_cancel()
			KEY_LEFT, KEY_A:
				get_viewport().set_input_as_handled()
				_move_cursor(Vector2i(-1, 0))
			KEY_RIGHT, KEY_D:
				get_viewport().set_input_as_handled()
				_move_cursor(Vector2i(1, 0))
			KEY_UP, KEY_W:
				get_viewport().set_input_as_handled()
				_move_cursor(Vector2i(0, -1))
			KEY_DOWN, KEY_S:
				get_viewport().set_input_as_handled()
				_move_cursor(Vector2i(0, 1))
			KEY_E, KEY_SPACE, KEY_ENTER:
				get_viewport().set_input_as_handled()
				_confirm()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var sq := _mouse_to_sq(event.position)
		if sq.x >= 0:
			get_viewport().set_input_as_handled()
			_cursor_sq = sq
			_handle_target(sq)


func _move_cursor(d: Vector2i) -> void:
	var f := clampi(_cursor_sq.x + d.x, 0, 8)
	var r := clampi(_cursor_sq.y + d.y, 0, 9)
	_cursor_sq = Vector2i(f, r)
	_refresh()


func _confirm() -> void:
	_handle_target(_cursor_sq)


func _mouse_to_sq(pos: Vector2) -> Vector2i:
	# event.position 是屏幕(视口)坐标；PieceLayer 左上角即棋盘贴图原点（Panel 偏移 + 282,24）
	var local := pos - piece_layer.global_position
	var f := clampi(roundi((local.x - 16.0) / 30.0), 0, 8)
	var r := clampi(roundi((local.y - 16.0) / 30.0), 0, 9)
	var cx := 16.0 + 30.0 * f
	var cy := 16.0 + 30.0 * r
	if abs(local.x - cx) > 15.0 or abs(local.y - cy) > 15.0:
		return Vector2i(-1, -1)
	return Vector2i(f, r)


func _on_cancel() -> void:
	if _locked:
		return
	if _selected != null:
		_selected = null
		_refresh()
		return
	canceled.emit()


func _on_reset_pressed() -> void:
	_board = _rules.initial_board()
	_selected = null
	status_label.text = _ui_or("lighthouse_chess_status_ready", "红方走棋。点红子，再点落点。")
	_refresh()


# ── 走子逻辑 ──────────────────────────────────────────────────

func _handle_target(sq: Vector2i) -> void:
	var piece: String = _board.get(sq, "")
	if _selected == null:
		if piece != "" and _rules.is_red_piece(piece):
			_selected = sq
			_refresh()
		else:
			status_label.text = _ui_or("lighthouse_chess_illegal", "这一步走不过去。")
		return
	if sq == _selected:
		_selected = null
		_refresh()
		return
	if _rules.is_red_piece(piece):
		_selected = sq
		_refresh()
		return
	var legal: Array = _rules.legal_moves(_board, _selected)
	if legal.has(sq):
		_try_move(_selected, sq)
	else:
		status_label.text = _ui_or("lighthouse_chess_illegal", "这一步走不过去。")


func _try_move(from: Vector2i, to: Vector2i) -> void:
	var nb: Dictionary = _rules.apply_move(_board, from, to)
	if _rules.is_checkmate(nb):
		_board = nb
		_selected = null
		_locked = true
		status_label.text = _ui_or("lighthouse_chess_win", "将死！红方胜。")
		_refresh()
		await get_tree().create_timer(0.9).timeout
		if is_inside_tree() and visible:
			solved.emit()
		return
	# 合法但非杀：重摆回初始局面，不计半局
	_fail_count += 1
	_board = _rules.initial_board()
	_selected = null
	status_label.text = _ui_or("lighthouse_chess_fail", "这一步不成——红方要一步将死。棋子重新摆好了。")
	if _fail_count >= 2:
		hint_more.visible = true
	_refresh()


# ── 绘制刷新 ──────────────────────────────────────────────────

func _refresh() -> void:
	for child in piece_layer.get_children():
		child.queue_free()
	for sq in _board:
		var code: String = _board[sq]
		var piece: Node = _make_piece(code)
		piece.position = _piece_pos(sq)
		piece_layer.add_child(piece)
	if _selected != null:
		for to in _rules.legal_moves(_board, _selected):
			var dot := ColorRect.new()
			dot.size = Vector2(8, 8)
			dot.position = Vector2(16 + 30 * to.x - 4, 16 + 30 * to.y - 4)
			dot.color = Color(1.0, 0.86, 0.52, 0.85)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			piece_layer.add_child(dot)
	# Cursor / SelectMark 挂在 Panel 下（棋盘区之外），坐标要补上 PieceLayer 在 Panel 内的偏移 (282,24)
	var board_origin: Vector2 = piece_layer.position
	cursor.position = board_origin + _piece_pos(_cursor_sq)
	cursor.visible = true
	if _selected != null:
		select_mark.position = board_origin + _piece_pos(_selected)
		select_mark.visible = true
	else:
		select_mark.visible = false


func _piece_pos(sq: Vector2i) -> Vector2:
	return Vector2(16 + 30 * sq.x - 14, 16 + 30 * sq.y - 14)


func _make_piece(code: String) -> Node:
	var tex := _get_piece_texture(code)
	if tex != null:
		var sp := Sprite2D.new()
		sp.texture = tex
		# _piece_pos 返回 28×28 贴图左上角；Sprite2D 默认 centered=true，关掉才能与 Cursor/SelectMark 共用一套坐标
		sp.centered = false
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		return sp
	var panel := Panel.new()
	panel.size = Vector2(28, 28)
	var label := Label.new()
	label.text = GLYPH.get(code, "?")
	label.size = Vector2(28, 28)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return panel


func _get_piece_texture(code: String) -> Texture2D:
	if _textures.has(code):
		return _textures[code]
	var path: String = PIECE_TEX.get(code, "")
	var tex: Texture2D = null
	if not path.is_empty() and ResourceLoader.exists(path):
		tex = load(path)
	_textures[code] = tex
	return tex

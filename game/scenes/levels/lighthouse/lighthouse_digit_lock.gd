extends CanvasLayer
## 灯塔关值班小间四位数字滚轮锁（密码 1386，来自海图上四个铅笔圈：从码头往外数）。
## 四个滚轮各自 0-9：点击滚轮 +1、点 ▲/▼ 上下拨动、键盘 ←→ 选位 ↑↓ 拨动或直接按数字键。
## 对出 1386 立即发出 unlocked（数字对了直接打开，无需确认键）；Esc/「先不开了」发出 canceled。
## 只管界面与输入，不读写 GameState；开锁与给灯油流程由 lighthouse.gd 控制器控制。

signal unlocked
signal canceled
signal digit_changed

const CODE: String = "1386"
const WHEEL_COUNT: int = 4

var _digits: Array[int] = [0, 0, 0, 0]
var _selected: int = 0
var _done: bool = false
var _wheel_btns: Array[Button] = []
var _up_btns: Array[Button] = []
var _down_btns: Array[Button] = []

@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/Title
@onready var hint_label: Label = $Panel/Hint
@onready var key_hint: Label = $Panel/KeyHint
@onready var close_btn: Button = $Panel/CloseBtn


func _ready() -> void:
	title_label.text = _ui_or("lighthouse_lock_title", "值班小间的滚轮锁")
	hint_label.text = _ui_or("lighthouse_lock_hint", "拨动滚轮，对准四位数字")
	key_hint.text = _ui_or("lighthouse_lock_key_hint", "← → 选位 · ↑ ↓ 拨动 · 也可点滚轮")
	close_btn.text = _ui_or("lighthouse_lock_close", "先不开了")
	close_btn.pressed.connect(_on_cancel)
	for i in WHEEL_COUNT:
		var up_btn: Button = panel.get_node("Up%d" % i) as Button
		var wb: Button = panel.get_node("Wheel%d" % i) as Button
		var down_btn: Button = panel.get_node("Down%d" % i) as Button
		_up_btns.append(up_btn)
		_wheel_btns.append(wb)
		_down_btns.append(down_btn)
		up_btn.pressed.connect(_on_up_pressed.bind(i))
		down_btn.pressed.connect(_on_down_pressed.bind(i))
		wb.pressed.connect(_on_wheel_pressed.bind(i))
	visible = false


func _ui_or(key: String, fallback: String) -> String:
	var s: String = StoryDB.get_ui(key)
	return fallback if s.is_empty() else s


# ── 开关 ──────────────────────────────────────────────────────

func open_lock() -> void:
	_done = false
	_selected = 0
	_digits = [0, 0, 0, 0]
	visible = true
	_refresh()


func close_lock() -> void:
	visible = false


func _on_cancel() -> void:
	if _done or not visible:
		return
	canceled.emit()


# ── 拨动 ──────────────────────────────────────────────────────

func _on_up_pressed(i: int) -> void:
	_select(i)
	_change_digit(i, 1)


func _on_down_pressed(i: int) -> void:
	_select(i)
	_change_digit(i, -1)


func _on_wheel_pressed(i: int) -> void:
	_select(i)
	_change_digit(i, 1)


func _select(i: int) -> void:
	_selected = posmod(i, WHEEL_COUNT)
	_refresh()


func _change_digit(i: int, delta: int) -> void:
	if _done:
		return
	_digits[i] = posmod(_digits[i] + delta, 10)
	_refresh()
	_pulse(i)
	digit_changed.emit()
	_check_unlock()


func _set_digit(i: int, value: int) -> void:
	if _done:
		return
	if _digits[i] == value:
		return
	_digits[i] = posmod(value, 10)
	_refresh()
	_pulse(i)
	digit_changed.emit()
	_check_unlock()


func _check_unlock() -> void:
	if _done:
		return
	var s: String = "%d%d%d%d" % [_digits[0], _digits[1], _digits[2], _digits[3]]
	if s == CODE:
		_done = true
		unlocked.emit()


func _refresh() -> void:
	for i in WHEEL_COUNT:
		if i >= _wheel_btns.size():
			break
		var wb: Button = _wheel_btns[i]
		wb.text = str(_digits[i])
		var col: Color = Color(1.0, 0.86, 0.52, 1.0) if i == _selected else Color(0.9, 0.86, 0.76, 1.0)
		wb.add_theme_color_override("font_color", col)
		wb.add_theme_color_override("font_hover_color", col)
		wb.add_theme_color_override("font_pressed_color", col)
		wb.add_theme_color_override("font_focus_color", col)
		wb.modulate = Color(1.12, 1.08, 1.0, 1.0) if i == _selected else Color(1, 1, 1, 1)


func _pulse(i: int) -> void:
	if i < 0 or i >= _wheel_btns.size():
		return
	var wb: Button = _wheel_btns[i]
	wb.modulate = Color(1.45, 1.32, 1.0, 1.0)
	var tw: Tween = create_tween()
	tw.tween_property(wb, "modulate", Color(1.12, 1.08, 1.0, 1.0) if i == _selected else Color(1, 1, 1, 1), 0.12)


# ── 键盘：Esc 关闭 / ←→ 选位 / ↑↓ 拨动 / 0-9 直接置数 ────────────

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		match kc:
			KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_on_cancel()
			KEY_LEFT, KEY_A:
				get_viewport().set_input_as_handled()
				_select(_selected - 1)
			KEY_RIGHT, KEY_D:
				get_viewport().set_input_as_handled()
				_select(_selected + 1)
			KEY_UP, KEY_W:
				get_viewport().set_input_as_handled()
				_on_up_pressed(_selected)
			KEY_DOWN, KEY_S:
				get_viewport().set_input_as_handled()
				_on_down_pressed(_selected)
			KEY_0, KEY_KP_0:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 0)
			KEY_1, KEY_KP_1:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 1)
			KEY_2, KEY_KP_2:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 2)
			KEY_3, KEY_KP_3:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 3)
			KEY_4, KEY_KP_4:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 4)
			KEY_5, KEY_KP_5:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 5)
			KEY_6, KEY_KP_6:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 6)
			KEY_7, KEY_KP_7:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 7)
			KEY_8, KEY_KP_8:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 8)
			KEY_9, KEY_KP_9:
				get_viewport().set_input_as_handled()
				_set_digit(_selected, 9)

extends CanvasLayer

signal modal_changed(is_open: bool)

const JOY_RADIUS: float = 28.0
const JOY_CENTER: Vector2 = Vector2(48.0, 48.0)

@onready var letter_count_label: Label = $LetterCount
@onready var prompt_label: Label = $Prompt
@onready var dialogue_box: Panel = $DialogueBox
@onready var dialogue_label: Label = $DialogueBox/DialogueLabel
@onready var dialogue_hint: Label = $DialogueBox/ContinueHint
@onready var letter_box: Panel = $LetterBox
@onready var letter_title: Label = $LetterBox/LetterTitle
@onready var letter_body: Label = $LetterBox/Body
@onready var letter_hint: Label = $LetterBox/ContinueHint
@onready var result_box: Panel = $ResultBox
@onready var result_title: Label = $ResultBox/RatingTitle
@onready var result_detail: Label = $ResultBox/RatingDetail
@onready var result_hint: Label = $ResultBox/ResultHint
@onready var controls: Control = $Controls
@onready var joystick_base: TextureRect = $Controls/JoystickBase
@onready var joystick_knob: TextureRect = $Controls/JoystickBase/Knob
@onready var interact_button: TextureRect = $Controls/InteractButton
@onready var menu_button: Button = $MenuButton
@onready var pause_menu: Control = $PauseMenu
@onready var pause_title: Label = $PauseMenu/MenuPanel/Title
@onready var pause_resume_btn: Button = $PauseMenu/MenuPanel/ResumeBtn
@onready var pause_prev_btn: Button = $PauseMenu/MenuPanel/PrevBtn
@onready var pause_skip_btn: Button = $PauseMenu/MenuPanel/SkipBtn
@onready var pause_main_btn: Button = $PauseMenu/MenuPanel/MainMenuBtn

var _dialogue_lines: Array = []
var _dialogue_index: int = 0
var _dialogue_active: bool = false
var _letter_active: bool = false
var _result_active: bool = false
var _pause_open: bool = false
var _last_prompt: String = ""
var _joystick_dragging: bool = false
var _joystick_axis: float = 0.0


func _ready() -> void:
	# 文案在 _ready 时从 StoryDB 取（StoryDB 在 LevelManager 之后加载，HUD 实例化时已就绪）
	menu_button.text = StoryDB.get_ui("menu_pause_button")
	if menu_button.text.is_empty():
		menu_button.text = "菜单"
	pause_title.text = StoryDB.get_ui("menu_pause_title")
	pause_resume_btn.text = StoryDB.get_ui("menu_resume")
	pause_prev_btn.text = StoryDB.get_ui("menu_prev_level")
	pause_skip_btn.text = StoryDB.get_ui("menu_skip_level")
	pause_main_btn.text = StoryDB.get_ui("menu_main_menu")
	menu_button.pressed.connect(open_pause)
	pause_resume_btn.pressed.connect(_on_pause_resume)
	pause_prev_btn.pressed.connect(_on_pause_prev)
	pause_skip_btn.pressed.connect(_on_pause_skip)
	pause_main_btn.pressed.connect(_on_pause_main_menu)
	joystick_base.gui_input.connect(_on_joystick_gui_input)
	interact_button.gui_input.connect(_on_interact_button_gui_input)
	pause_menu.visible = false
	_pause_open = false
	_reset_joystick()
	_refresh_controls()


func set_letter_count(taken: int, total: int) -> void:
	letter_count_label.text = StoryDB.get_ui("hud_letters").format([taken, total])


func set_prompt(text: String) -> void:
	_last_prompt = text
	_refresh_prompt()


func show_dialogue(id: String) -> void:
	if id.begins_with("letter:"):
		show_letter(id.substr(7))
		return
	var lines: Array = StoryDB.get_lines(id)
	if lines.is_empty():
		return
	_force_close_pause()
	_close_letter_box()
	_close_result_box()
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_active = true
	dialogue_box.visible = true
	dialogue_label.text = String(_dialogue_lines[0])
	dialogue_hint.text = StoryDB.get_ui("dialogue_continue")
	_sync_modal()


func show_letter(letter_id: String) -> void:
	var letter: Dictionary = StoryDB.get_letter(letter_id)
	if letter.is_empty():
		return
	_force_close_pause()
	_close_dialogue_box()
	_close_result_box()
	letter_title.text = String(letter.get("title", ""))
	letter_body.text = String(letter.get("body", ""))
	letter_hint.text = StoryDB.get_ui("dialogue_continue")
	letter_box.visible = true
	_letter_active = true
	_sync_modal()


func show_result(rating: String, time_sec: float, hidden_hits: int, hidden_total: int) -> void:
	_force_close_pause()
	_close_dialogue_box()
	_close_letter_box()
	result_box.visible = true
	_result_active = true
	result_title.text = StoryDB.get_ui("rating_title").format([rating])
	result_detail.text = StoryDB.get_ui("rating_detail").format([int(round(time_sec)), hidden_hits, hidden_total])
	result_hint.text = StoryDB.get_ui("result_switching")
	_sync_modal()


func is_result_open() -> bool:
	return _result_active


func set_result_hint(text: String) -> void:
	result_hint.text = text


func dismiss_result() -> void:
	if not _result_active:
		return
	_close_result_box()
	_sync_modal()


# ── 输入：Esc 暂停 / 键盘交互 / 鼠标点击场景物件 ──────────────────

func _unhandled_input(event: InputEvent) -> void:
	var esc: bool = event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE)
	if esc:
		if LevelManager.is_input_blocked():
			return
		if _pause_open:
			close_pause()
		else:
			open_pause()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _pause_open or _is_modal_open() or LevelManager.is_input_blocked():
			return
		_on_world_click(event.position)
		return

	if not event.is_action_pressed("interact"):
		return
	if _pause_open:
		get_viewport().set_input_as_handled()
		return
	if _result_active:
		get_viewport().set_input_as_handled()
		return
	if _dialogue_active:
		get_viewport().set_input_as_handled()
		_advance_dialogue()
	elif _letter_active:
		get_viewport().set_input_as_handled()
		_close_letter_box()
		_sync_modal()


func _get_player() -> Node:
	var cs: Node = get_tree().current_scene
	if cs == null:
		return null
	var p: Node = cs.get_node_or_null("Player")
	if p == null:
		p = cs.find_child("Player", true, false)
	return p


func _on_world_click(screen_pos: Vector2) -> void:
	var p: Node = _get_player()
	if p == null or not p.has_method("try_interact_at"):
		return
	var world: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	p.call("try_interact_at", world)


# ── 虚拟摇杆 ────────────────────────────────────────────────────

func _on_joystick_gui_input(event: InputEvent) -> void:
	if _pause_open or _is_modal_open() or LevelManager.is_input_blocked():
		_reset_joystick()
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_joystick_dragging = true
				_update_joystick(event.position)
			else:
				_reset_joystick()
	elif event is InputEventMouseMotion:
		if _joystick_dragging:
			_update_joystick(event.position)


func _update_joystick(local_pos: Vector2) -> void:
	var v: Vector2 = local_pos - JOY_CENTER
	if v.length() > JOY_RADIUS:
		v = v.normalized() * JOY_RADIUS
	joystick_knob.position = JOY_CENTER + v - Vector2(24.0, 24.0)
	_joystick_axis = clampf(v.x / JOY_RADIUS, -1.0, 1.0)
	_apply_virtual_axis()


func _set_joystick_axis(a: float) -> void:
	_joystick_axis = clampf(a, -1.0, 1.0)
	_apply_virtual_axis()


func _apply_virtual_axis() -> void:
	var p: Node = _get_player()
	if p != null and p.has_method("set_virtual_axis"):
		p.call("set_virtual_axis", _joystick_axis)


func _reset_joystick() -> void:
	_joystick_dragging = false
	_joystick_axis = 0.0
	if joystick_knob != null:
		joystick_knob.position = JOY_CENTER - Vector2(24.0, 24.0)
	_apply_virtual_axis()


# ── 交互按钮（触屏/鼠标）─────────────────────────────────────────

func _on_interact_button_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			interact_button.modulate = Color(0.8, 0.8, 0.8, 1)
			if _pause_open or _is_modal_open() or LevelManager.is_input_blocked():
				return
			var p: Node = _get_player()
			if p != null and p.has_method("trigger_interact"):
				p.call("trigger_interact")
		else:
			interact_button.modulate = Color(1, 1, 1, 1)


# ── 暂停菜单 ────────────────────────────────────────────────────

func open_pause() -> void:
	if _pause_open or LevelManager.is_input_blocked():
		return
	_pause_open = true
	_reset_joystick()
	pause_prev_btn.disabled = not LevelManager.can_go_prev()
	pause_prev_btn.tooltip_text = StoryDB.get_ui("menu_prev_disabled") if pause_prev_btn.disabled else ""
	pause_menu.visible = true
	_sync_modal()


func close_pause() -> void:
	if not _pause_open:
		return
	_pause_open = false
	pause_menu.visible = false
	_sync_modal()


func _force_close_pause() -> void:
	if _pause_open:
		_pause_open = false
		pause_menu.visible = false
		_reset_joystick()


func _on_pause_resume() -> void:
	close_pause()


func _on_pause_prev() -> void:
	if LevelManager.is_input_blocked():
		return
	if not LevelManager.can_go_prev():
		return
	_force_close_pause()
	LevelManager.back_to_prev_level()


func _on_pause_skip() -> void:
	if LevelManager.is_input_blocked():
		return
	_force_close_pause()
	LevelManager.skip_current_level()


func _on_pause_main_menu() -> void:
	if LevelManager.is_input_blocked():
		return
	_force_close_pause()
	LevelManager.transit_to_main_menu()


func _is_modal_open() -> bool:
	return _dialogue_active or _letter_active or _result_active or _pause_open


func _advance_dialogue() -> void:
	_dialogue_index += 1
	if _dialogue_index >= _dialogue_lines.size():
		_close_dialogue_box()
		_sync_modal()
	else:
		dialogue_label.text = String(_dialogue_lines[_dialogue_index])


func _close_dialogue_box() -> void:
	dialogue_box.visible = false
	_dialogue_active = false
	_dialogue_lines = []
	_dialogue_index = 0


func _close_letter_box() -> void:
	letter_box.visible = false
	_letter_active = false


func _close_result_box() -> void:
	result_box.visible = false
	_result_active = false


func _sync_modal() -> void:
	var open: bool = _is_modal_open()
	LevelManager.set_timer_paused(open)
	modal_changed.emit(open)
	_refresh_prompt()
	_refresh_controls()


func _refresh_prompt() -> void:
	if _is_modal_open():
		prompt_label.visible = false
		return
	if _last_prompt.is_empty():
		prompt_label.visible = false
		return
	prompt_label.text = StoryDB.get_ui("prompt_format").format([_last_prompt])
	prompt_label.visible = true


func _refresh_controls() -> void:
	if controls == null:
		return
	var show_ctrl: bool = not _is_modal_open()
	controls.visible = show_ctrl
	if not show_ctrl:
		_reset_joystick()
	if menu_button != null:
		menu_button.visible = not _pause_open
	if controls.visible:
		_apply_virtual_axis()
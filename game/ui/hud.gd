extends CanvasLayer

signal modal_changed(is_open: bool)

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
@onready var interact_button: TextureRect = $Controls/InteractButton
@onready var menu_button: Button = $MenuButton
@onready var pause_menu: Control = $PauseMenu
@onready var pause_title: Label = $PauseMenu/MenuPanel/Title
@onready var pause_resume_btn: Button = $PauseMenu/MenuPanel/ResumeBtn
@onready var pause_prev_btn: Button = $PauseMenu/MenuPanel/PrevBtn
@onready var pause_skip_btn: Button = $PauseMenu/MenuPanel/SkipBtn
@onready var pause_main_btn: Button = $PauseMenu/MenuPanel/MainMenuBtn
@onready var pause_dev_btn: Button = $PauseMenu/MenuPanel/DevBtn

var _dialogue_lines: Array = []
var _dialogue_index: int = 0
var _dialogue_active: bool = false
var _letter_active: bool = false
var _result_active: bool = false
var _pause_open: bool = false
var _last_prompt: String = ""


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
	pause_dev_btn.text = StoryDB.get_ui("menu_dev_mode")
	menu_button.pressed.connect(open_pause)
	pause_resume_btn.pressed.connect(_on_pause_resume)
	pause_prev_btn.pressed.connect(_on_pause_prev)
	pause_skip_btn.pressed.connect(_on_pause_skip)
	pause_main_btn.pressed.connect(_on_pause_main_menu)
	pause_dev_btn.pressed.connect(_on_pause_dev)
	interact_button.gui_input.connect(_on_interact_button_gui_input)
	pause_menu.visible = false
	_pause_open = false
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
	if DevPanel.is_open():
		return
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
		if _pause_open or LevelManager.is_input_blocked():
			return
		# 没有屏幕交互按钮时，点击/触屏也可推进对白、关闭信件面板（与交互键等价）
		if _dialogue_active:
			get_viewport().set_input_as_handled()
			_advance_dialogue()
			return
		if _letter_active:
			get_viewport().set_input_as_handled()
			_close_letter_box()
			_sync_modal()
			return
		if _result_active:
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


func _on_pause_dev() -> void:
	if LevelManager.is_input_blocked():
		return
	_force_close_pause()
	DevPanel.open_panel()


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
	controls.visible = not _is_modal_open()
	if menu_button != null:
		menu_button.visible = not _pause_open

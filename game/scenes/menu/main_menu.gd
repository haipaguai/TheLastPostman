extends Control
## 主菜单（启动场景）：开始游戏 / 继续上次游戏 / 设置
## 设置面板（主菜单内）：回到上一关 / 跳过当前关卡 / 返回

@onready var title_label: Label = $Title
@onready var subtitle_label: Label = $Subtitle
@onready var continue_btn: Button = $Menu/ContinueBtn
@onready var start_btn: Button = $Menu/StartBtn
@onready var settings_btn: Button = $Menu/SettingsBtn
@onready var dev_btn: Button = $Menu/DevBtn
@onready var settings_panel: Control = $SettingsPanel
@onready var settings_title: Label = $SettingsPanel/Panel/Title
@onready var level_info: Label = $SettingsPanel/Panel/LevelInfo
@onready var prev_btn: Button = $SettingsPanel/Panel/PrevBtn
@onready var skip_btn: Button = $SettingsPanel/Panel/SkipBtn
@onready var back_btn: Button = $SettingsPanel/Panel/BackBtn
@onready var controls_hint: Label = $SettingsPanel/Panel/ControlsHint


func _ready() -> void:
	title_label.text = StoryDB.get_ui("menu_title")
	if title_label.text.is_empty():
		title_label.text = "最后的邮递员"
	subtitle_label.text = StoryDB.get_ui("menu_subtitle")
	start_btn.text = StoryDB.get_ui("menu_start")
	continue_btn.text = StoryDB.get_ui("menu_continue")
	settings_btn.text = StoryDB.get_ui("menu_settings")
	dev_btn.text = StoryDB.get_ui("menu_dev_mode")
	settings_title.text = StoryDB.get_ui("settings_title")
	prev_btn.text = StoryDB.get_ui("menu_prev_level")
	skip_btn.text = StoryDB.get_ui("menu_skip_level")
	back_btn.text = StoryDB.get_ui("menu_back")
	controls_hint.text = StoryDB.get_ui("settings_controls_hint")
	if controls_hint.text.is_empty():
		controls_hint.text = "A/D 移动，E 交互"
	start_btn.pressed.connect(_on_start)
	continue_btn.pressed.connect(_on_continue)
	settings_btn.pressed.connect(_open_settings)
	dev_btn.pressed.connect(_on_dev)
	prev_btn.pressed.connect(_on_prev)
	skip_btn.pressed.connect(_on_skip)
	back_btn.pressed.connect(_on_back)
	settings_panel.visible = false
	continue_btn.visible = LevelManager.has_save()
	BgmManager.restart_for_menu(0.5)


func _unhandled_input(event: InputEvent) -> void:
	if DevPanel.is_open():
		return
	if event.is_action_pressed("ui_cancel") and settings_panel.visible:
		_close_settings()
		get_viewport().set_input_as_handled()


func _tel_log(event: String, data: Dictionary = {}) -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	if t != null and is_instance_valid(t):
		t.call("log_event", event, data)


func _on_dev() -> void:
	if LevelManager.is_input_blocked():
		return
	_tel_log("menu_click", {"btn": "dev", "has_save": LevelManager.has_save()})
	DevPanel.open_panel()


func _on_start() -> void:
	if LevelManager.is_input_blocked():
		return
	_tel_log("menu_click", {"btn": "start", "has_save": LevelManager.has_save()})
	LevelManager.start_new_game()


func _on_continue() -> void:
	if LevelManager.is_input_blocked():
		return
	if not LevelManager.has_save():
		continue_btn.visible = false
		return
	_tel_log("menu_click", {"btn": "continue", "has_save": true})
	LevelManager.continue_game()


func _open_settings() -> void:
	if LevelManager.is_input_blocked():
		return
	var key: String = LevelManager.resolve_level_key()
	var has: bool = not key.is_empty() and LevelManager.has_save()
	prev_btn.disabled = not has or not LevelManager.can_go_prev(key)
	skip_btn.disabled = not has
	if has:
		var nm: String = StoryDB.get_ui("level_name_" + key)
		if nm.is_empty():
			nm = key
		level_info.text = nm
	else:
		level_info.text = StoryDB.get_ui("menu_no_save")
		if level_info.text.is_empty():
			level_info.text = "暂无存档"
	settings_panel.visible = true
	_tel_log("menu_click", {"btn": "settings", "has_save": has})
	_tel_log("settings_open", {"has_save": has})


func _on_back() -> void:
	_tel_log("menu_click", {"btn": "back", "has_save": LevelManager.has_save()})
	_close_settings()


func _close_settings() -> void:
	if not settings_panel.visible:
		return
	settings_panel.visible = false
	_tel_log("settings_close", {})


func _on_prev() -> void:
	if LevelManager.is_input_blocked():
		return
	var key: String = LevelManager.resolve_level_key()
	if not LevelManager.can_go_prev(key):
		return
	_tel_log("menu_click", {"btn": "prev", "has_save": LevelManager.has_save()})
	settings_panel.visible = false
	LevelManager.back_to_prev_level(key)


func _on_skip() -> void:
	if LevelManager.is_input_blocked():
		return
	var key: String = LevelManager.resolve_level_key()
	if key.is_empty() or not LevelManager.has_save():
		return
	_tel_log("menu_click", {"btn": "skip", "has_save": true})
	settings_panel.visible = false
	LevelManager.skip_current_level(key)

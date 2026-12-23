extends Node
## 全局关卡管理：关卡表、计时、黑屏「行动中」转场、自动存档/读档、回退/跳过关卡。
## 转场：全屏黑色遮罩 + 居中「行动中」文案（StoryDB ui.transition_acting，不硬编码），
##       遮挡输入并暂停计时；转场期间 transitioning=true，玩家/虚拟控件/HUD 用 is_input_blocked() 判断。

const LEVELS: Dictionary = {
	"old_post_office": "res://scenes/levels/old_post_office/old_post_office.tscn",
	"forest": "res://scenes/levels/forest/forest.tscn",
	"abandoned_house": "res://scenes/levels/abandoned_house/abandoned_house.tscn",
	"lighthouse": "res://scenes/levels/lighthouse/lighthouse.tscn",
}
const LEVEL_ORDER: Array[String] = ["old_post_office", "forest", "abandoned_house", "lighthouse"]
const MAIN_MENU_SCENE := "res://scenes/menu/main_menu.tscn"
## 灯塔关通关后的「尾章」独立场景（两张插画 + 片尾结算），由 enter_epilogue() 切入
const EPILOGUE_SCENE := "res://scenes/levels/lighthouse/epilogue/lighthouse_epilogue.tscn"
const SAVE_PATH := "user://save.json"

var elapsed_time: float = 0.0
var timer_paused: bool = false

## 当前所在关卡 key（在主菜单时保留上一次所在/存档关卡，供设置面板使用）
var current_level_key: String = ""
var transitioning: bool = false

var _saving_enabled: bool = false
## 开发者调试：为 true 时抑制一切自动存档写入（不影响 save_progress() 手动调用），默认 false 不干扰正常游玩
var save_suppressed: bool = false
var _trans_layer: CanvasLayer = null
var _trans_rect: ColorRect = null
var _trans_label: Label = null

## 埋点：是否处于关卡内 / 下一次进入与离开的 source、reason（由各入口设置，goto/goto_main_menu 消费）
var _level_active: bool = false
var _pending_enter_source: String = ""
var _pending_exit_reason: String = ""
var _last_enter_source: String = ""


func _ready() -> void:
	set_process(false)
	_build_transition_layer()
	if not GameState.state_changed.is_connected(_on_state_changed):
		GameState.state_changed.connect(_on_state_changed)


func _process(delta: float) -> void:
	if timer_paused:
		return
	elapsed_time += delta


# ── 转场遮罩 ──────────────────────────────────────────────────

func _build_transition_layer() -> void:
	_trans_layer = CanvasLayer.new()
	_trans_layer.name = "TransitionLayer"
	_trans_layer.layer = 120
	_trans_layer.visible = false
	add_child(_trans_layer)

	_trans_rect = ColorRect.new()
	_trans_rect.name = "Black"
	_trans_rect.color = Color(0, 0, 0, 1)
	_trans_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_trans_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trans_rect.modulate = Color(1, 1, 1, 0)
	_trans_layer.add_child(_trans_rect)

	_trans_label = Label.new()
	_trans_label.name = "ActingLabel"
	_trans_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trans_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trans_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_trans_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trans_label.add_theme_font_size_override("font_size", 26)
	_trans_label.add_theme_color_override("font_color", Color(0.93, 0.89, 0.78, 1))
	_trans_label.modulate = Color(1, 1, 1, 0)
	_trans_layer.add_child(_trans_label)


func _fade_to_black(dur: float, show_label: bool = true) -> void:
	_trans_layer.visible = true
	_trans_rect.modulate = Color(1, 1, 1, 0)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_trans_rect, "modulate:a", 1.0, maxf(dur, 0.01))
	if show_label:
		var txt: String = StoryDB.get_ui("transition_acting")
		if txt.is_empty():
			txt = "行动中"
		_trans_label.text = txt
		_trans_label.modulate = Color(1, 1, 1, 0)
		tw.tween_property(_trans_label, "modulate:a", 1.0, maxf(dur, 0.01))
	else:
		# 尾章等叙事转场：只黑屏淡入，不显示「行动中」
		_trans_label.text = ""
		_trans_label.modulate = Color(1, 1, 1, 0)
	await tw.finished


func _fade_from_black(dur: float) -> void:
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_trans_rect, "modulate:a", 0.0, maxf(dur, 0.01))
	tw.tween_property(_trans_label, "modulate:a", 0.0, maxf(dur, 0.01))
	await tw.finished
	_trans_layer.visible = false


func is_input_blocked() -> bool:
	return transitioning


# ── 埋点辅助（Telemetry 缺失/失效时静默跳过，不影响流程）────────────

func _tel_log(event: String, data: Dictionary = {}) -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	if t != null and is_instance_valid(t):
		t.call("log_event", event, data)


func _tel_bulk_hint(source: String) -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	if t != null and is_instance_valid(t):
		t.call("set_bulk_hint", source)


## 供 DevPanel 跳转设置下一次 level_enter 的 source（new/continue/prev/skip/menu/restart/debug）
func set_pending_enter_source(src: String) -> void:
	_pending_enter_source = src


## 供 DevPanel 设置下一次 level_exit 的 reason（complete/skip/prev/menu/restart）
func set_pending_exit_reason(reason: String) -> void:
	_pending_exit_reason = reason


func get_last_enter_source() -> String:
	return _last_enter_source


## 新场景 _ready 初始化房间/分段时的 via：skip / teleport（debug 跳转）/ restart / init
func get_room_via_for_init() -> String:
	match _last_enter_source:
		"skip":
			return "skip"
		"debug":
			return "teleport"
		"restart":
			return "restart"
	return "init"


## 带黑屏「行动中」转场切换关卡（淡入→停留→切场景→淡出）
func transit_to_level(level_key: String, hold: float = 0.55, reset_timer: bool = true, fade_in: float = 0.3, fade_out: float = 0.28) -> void:
	if transitioning:
		return
	if not LEVELS.has(level_key):
		push_error("LevelManager: 未知关卡 key '%s'" % level_key)
		return
	transitioning = true
	timer_paused = true
	await _fade_to_black(fade_in)
	await get_tree().create_timer(maxf(hold, 0.01), true).timeout
	goto(level_key, reset_timer)
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade_from_black(fade_out)
	transitioning = false


## 带黑屏转场执行一次回调（用于关卡内房间/分段切换），回调在遮罩全黑时调用
func transition_then(fn: Callable, hold: float = 0.45, fade_in: float = 0.28, fade_out: float = 0.25) -> void:
	if transitioning:
		return
	transitioning = true
	timer_paused = true
	await _fade_to_black(fade_in)
	await get_tree().create_timer(maxf(hold, 0.01), true).timeout
	fn.call()
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade_from_black(fade_out)
	transitioning = false


## 原始切场景（无转场，供转场全黑时或兼容旧调用）；会自动记录当前关卡并存档
func goto(level_key: String, reset_timer: bool = true) -> void:
	if not LEVELS.has(level_key):
		push_error("LevelManager: 未知关卡 key '%s'" % level_key)
		return
	var prev_key: String = current_level_key
	var src: String = _pending_enter_source
	if src.is_empty():
		src = "restart" if (prev_key == level_key and _level_active) else "menu"
	if _level_active and not prev_key.is_empty():
		var reason: String = _pending_exit_reason
		if reason.is_empty():
			reason = "restart" if prev_key == level_key else "complete"
		_tel_log("level_exit", {"level": prev_key, "reason": reason})
	_pending_exit_reason = ""
	_pending_enter_source = ""
	_last_enter_source = src
	current_level_key = level_key
	if reset_timer:
		elapsed_time = 0.0
	timer_paused = false
	set_process(true)
	get_tree().change_scene_to_file(LEVELS[level_key])
	_saving_enabled = true
	_level_active = true
	_tel_log("level_enter", {"level": level_key, "source": src})
	if not save_suppressed:
		save_progress()


## 返回主菜单（直接切，不带转场；需要转场用 transit_to_main_menu）
func goto_main_menu() -> void:
	if _level_active and not current_level_key.is_empty():
		var reason: String = _pending_exit_reason
		if reason.is_empty():
			var gs: Node = get_node_or_null("/root/GameState")
			var completed: bool = gs != null and bool(gs.get("game_completed"))
			reason = "complete" if completed else "menu"
		_tel_log("level_exit", {"level": current_level_key, "reason": reason})
	_level_active = false
	_pending_exit_reason = ""
	_pending_enter_source = ""
	_saving_enabled = false
	timer_paused = true
	set_process(false)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func transit_to_main_menu(hold: float = 0.55, fade_in: float = 0.3, fade_out: float = 0.28, show_label: bool = true) -> void:
	if transitioning:
		return
	transitioning = true
	timer_paused = true
	await _fade_to_black(fade_in, show_label)
	await get_tree().create_timer(maxf(hold, 0.01), true).timeout
	goto_main_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade_from_black(fade_out)
	transitioning = false


## 灯塔关通关后进入「尾章」：黑屏淡入（无「行动中」字样）→ 切到独立尾章场景 → 淡出黑幕。
## 尾章场景自己负责叙事淡入与片尾结算；返回主菜单时用 transit_to_main_menu(..., show_label=false)。
func enter_epilogue(hold: float = 0.35, fade_in: float = 0.5, fade_out: float = 0.55) -> void:
	if transitioning:
		return
	if not ResourceLoader.exists(EPILOGUE_SCENE):
		push_error("LevelManager: 尾章场景缺失 %s" % EPILOGUE_SCENE)
		return
	transitioning = true
	timer_paused = true
	_saving_enabled = false
	await _fade_to_black(fade_in, false)
	await get_tree().create_timer(maxf(hold, 0.01), true).timeout
	get_tree().change_scene_to_file(EPILOGUE_SCENE)
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade_from_black(fade_out)
	transitioning = false


# ── 存档 ──────────────────────────────────────────────────────

func _on_state_changed() -> void:
	if save_suppressed:
		return
	if _saving_enabled and not transitioning and LEVELS.has(current_level_key):
		save_progress()


func save_progress() -> void:
	if not LEVELS.has(current_level_key):
		return
	var data: Dictionary = {
		"version": 1,
		"level": current_level_key,
		"elapsed": elapsed_time,
		"state": GameState.serialize(),
		"timestamp": Time.get_unix_time_from_system(),
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("LevelManager: 无法写入存档 %s" % SAVE_PATH)
		return
	f.store_string(JSON.stringify(data))
	f.close()


func read_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


func has_save() -> bool:
	var d: Dictionary = read_save()
	return not d.is_empty() and LEVELS.has(String(d.get("level", "")))


func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var dir: DirAccess = DirAccess.open("user://")
		if dir != null:
			dir.remove("save.json")


func get_saved_level_key() -> String:
	var d: Dictionary = read_save()
	return String(d.get("level", ""))


func load_save() -> bool:
	var d: Dictionary = read_save()
	if d.is_empty() or not LEVELS.has(String(d.get("level", ""))):
		return false
	current_level_key = String(d["level"])
	elapsed_time = float(d.get("elapsed", 0.0))
	var st = d.get("state", {})
	if typeof(st) == TYPE_DICTIONARY:
		GameState.restore_from_dict(st)
	return true


func start_new_game() -> void:
	_saving_enabled = false
	_level_active = false
	_pending_enter_source = "new"
	_pending_exit_reason = ""
	_tel_bulk_hint("new_game")
	GameState.reset_all()
	clear_save()
	transitioning = false
	await transit_to_level("old_post_office")


func continue_game() -> bool:
	if transitioning:
		return false
	_tel_bulk_hint("continue")
	if not load_save():
		return false
	_level_active = false
	_pending_enter_source = "continue"
	_pending_exit_reason = ""
	var key: String = current_level_key
	await transit_to_level(key, 0.55, false)
	return true


# ── 回到上一关 / 跳过当前关卡 ─────────────────────────────────

func resolve_level_key(level_key: String = "") -> String:
	if not level_key.is_empty():
		return level_key
	if not current_level_key.is_empty():
		return current_level_key
	return get_saved_level_key()


func can_go_prev(level_key: String = "") -> bool:
	return LEVEL_ORDER.find(resolve_level_key(level_key)) > 0


func back_to_prev_level(level_key: String = "") -> bool:
	if transitioning:
		return false
	var key: String = resolve_level_key(level_key)
	var idx: int = LEVEL_ORDER.find(key)
	if idx <= 0:
		return false
	var prev: String = LEVEL_ORDER[idx - 1]
	_saving_enabled = false
	_pending_enter_source = "prev"
	_pending_exit_reason = "prev"
	_tel_log("level_rollback", {"from": key, "to": prev, "elapsed_ms": int(elapsed_time * 1000.0)})
	_tel_bulk_hint("prev")
	GameState.reset_level_fields(prev)
	_saving_enabled = false
	await transit_to_level(prev)
	return true


func skip_current_level(level_key: String = "") -> bool:
	if transitioning:
		return false
	var key: String = resolve_level_key(level_key)
	var idx: int = LEVEL_ORDER.find(key)
	if idx < 0:
		return false
	_saving_enabled = false
	_tel_log("level_skip", {"level": key, "elapsed_ms": int(elapsed_time * 1000.0)})
	_pending_exit_reason = "skip"
	_tel_bulk_hint("skip")
	GameState.apply_skip_state(key)
	if idx + 1 >= LEVEL_ORDER.size():
		# 灯塔：直接标记全篇完成并存档，回主菜单
		current_level_key = "lighthouse"
		if not save_suppressed:
			save_progress()
		_saving_enabled = false
		var t: Node = get_node_or_null("/root/Telemetry")
		if t != null and t.has_method("log_game_complete"):
			t.call("log_game_complete", elapsed_time, "", true)
		await transit_to_main_menu()
		return true
	var next_key: String = LEVEL_ORDER[idx + 1]
	_pending_enter_source = "skip"
	_tel_bulk_hint("skip")
	GameState.reset_level_fields(next_key)
	_saving_enabled = false
	await transit_to_level(next_key)
	return true


# ── 评级 ──────────────────────────────────────────────────────

func compute_rating(hidden_keys: Array, hidden_total: int, t_a: float, t_b: float) -> String:
	# hidden_total == 0 时表示隐藏点尚未接入（森林关切片）：只按用时判 A/B/C
	if hidden_total == 0:
		if elapsed_time <= t_a:
			return "A"
		if elapsed_time <= t_b:
			return "B"
		return "C"

	var hits: int = 0
	for key in hidden_keys:
		if GameState.hidden_found.has(key):
			hits += 1

	var ratio: float = 0.0
	if hidden_total > 0:
		ratio = float(hits) / float(hidden_total)

	if ratio == 1.0 and elapsed_time <= t_a:
		return "A"
	if ratio >= 0.5 and elapsed_time <= t_b:
		return "B"
	return "C"


func set_timer_paused(p: bool) -> void:
	timer_paused = p


func set_save_suppressed(v: bool) -> void:
	save_suppressed = v


func is_save_suppressed() -> bool:
	return save_suppressed

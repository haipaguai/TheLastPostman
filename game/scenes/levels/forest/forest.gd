extends Node2D
## 森林关控制器：入口 → 塌棚(推箱/看门牌/拆木板) → 断桥(修桥) → 对岸(秀兰/交信) → 评级 → 出口进住宅。
## 松耦合对接（缺件时 push_warning 优雅跳过）：
##   Player：节点名 "Player"，信号 prompt_changed(text)，方法 set_input_enabled(bool) / refresh_prompt()。
##   HUD：节点名 "HUD"，方法 set_prompt(text) / show_dialogue(id) / show_result(rating, time, hits, total) /
##        set_result_hint(text) / is_result_open() / dismiss_result()，信号 modal_changed(is_open)。
## 契约方法：switch_room / set_modal_open / get_current_room；本关无房间切换。

enum FlowPhase { IDLE, LETTER_OPEN, DELIVERED_LINE, DONE }

const HIDDEN_KEYS: Array = ["forest_notice", "forest_net", "forest_stove"]
const FOREST_T_A: float = 150.0
const FOREST_T_B: float = 300.0

var _phase: int = FlowPhase.IDLE

var _player: Node = null
var _hud: Node = null
var _sign_label: Label = null
var _bridge_blocker: StaticBody2D = null
var _bridge_fixed: ColorRect = null
var _gap_visual: ColorRect = null
var _planked_visual: ColorRect = null
var _npc: Node = null

var _result_shown_at: int = 0


func _ready() -> void:
	add_to_group("level_controller")

	_player = get_node_or_null("Player")
	_hud = get_node_or_null("HUD")
	_sign_label = get_node_or_null("CollapsedShed/Sign") as Label
	_bridge_blocker = get_node_or_null("BrokenBridge/BridgeBlocker") as StaticBody2D
	_bridge_fixed = get_node_or_null("BrokenBridge/BridgeFixed") as ColorRect
	_gap_visual = get_node_or_null("BrokenBridge/GapVisual") as ColorRect
	_planked_visual = get_node_or_null("BrokenBridge/PlankedVisual") as ColorRect
	_npc = get_node_or_null("FarBank/NpcXiulan")

	# 直接以 forest 为启动场景运行时，确保计时器处于运行状态（走 LevelManager.goto 时已是运行态）
	if not LevelManager.is_processing():
		LevelManager.elapsed_time = 0.0
		LevelManager.timer_paused = false
		LevelManager.set_process(true)

	# 门牌「渔港三号」：修桥前就可见，文本取 StoryDB
	if _sign_label != null:
		_sign_label.text = StoryDB.get_ui("forest_sign")

	_connect_player()
	_connect_hud()
	_connect_interactables()

	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func _connect_player() -> void:
	if _player == null:
		push_warning("Forest: 缺少 Player 节点，玩家移动与提示刷新不可用")
		return
	if _hud != null and _player.has_signal("prompt_changed") and _hud.has_method("set_prompt"):
		_player.connect("prompt_changed", Callable(_hud, "set_prompt"))


func _connect_hud() -> void:
	if _hud == null:
		push_warning("Forest: 缺少 HUD 节点，提示/对白/信件/评级面板不可用")
		return
	if _hud.has_signal("modal_changed"):
		_hud.connect("modal_changed", _on_modal_changed)


func _connect_interactables() -> void:
	for node in get_tree().get_nodes_in_group("interactables"):
		if not is_ancestor_of(node):
			continue
		if node.has_signal("interacted"):
			node.connect("interacted", _on_interacted)
		if node.has_signal("dialogue_requested"):
			node.connect("dialogue_requested", _on_dialogue_requested)
		if node.has_signal("delivery_completed"):
			node.connect("delivery_completed", _on_delivery_completed)


# ── 统一契约方法 ──────────────────────────────────────────────

func switch_room(_room_name: String, _player_pos: Vector2) -> void:
	pass


func set_modal_open(open: bool) -> void:
	if open:
		LevelManager.set_timer_paused(true)
		if _player != null and _player.has_method("set_input_enabled"):
			_player.call("set_input_enabled", false)
		if _hud != null and _hud.has_method("set_prompt"):
			_hud.call("set_prompt", "")
	else:
		LevelManager.set_timer_paused(false)
		if _player != null and _player.has_method("set_input_enabled"):
			_player.call("set_input_enabled", true)
		_refresh_prompt()


func get_current_room() -> String:
	return "forest"


# ── 交互 / 对话 / 交付时序 ─────────────────────────────────────

func _on_interacted(_object_id: String) -> void:
	_sync_from_state()
	if _player != null and _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")


func _on_dialogue_requested(dialogue_id: String) -> void:
	if dialogue_id.begins_with("letter:"):
		_phase = FlowPhase.LETTER_OPEN
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", dialogue_id)
	else:
		push_warning("Forest: HUD 不可用，无法显示 '%s'" % dialogue_id)
		if _phase == FlowPhase.LETTER_OPEN:
			_phase = FlowPhase.IDLE


func _on_modal_changed(is_open: bool) -> void:
	if is_open:
		if _player != null and _player.has_method("set_input_enabled"):
			_player.call("set_input_enabled", false)
		return
	# 面板关闭后必须恢复玩家输入，否则会卡死在原地
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", true)
	match _phase:
		FlowPhase.LETTER_OPEN:
			if _npc != null and _npc.has_method("notify_letter_panel_closed"):
				_npc.call("notify_letter_panel_closed")
		FlowPhase.DELIVERED_LINE:
			_phase = FlowPhase.DONE
			_show_rating()
		_:
			_refresh_prompt()


func _on_delivery_completed() -> void:
	if _phase == FlowPhase.DONE:
		return
	_phase = FlowPhase.DELIVERED_LINE
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", "forest_delivered")
	else:
		_phase = FlowPhase.DONE
		_show_rating()


# ── 结算评级 ──────────────────────────────────────────────────

func _show_rating() -> void:
	var hits: int = 0
	for key in HIDDEN_KEYS:
		if GameState.hidden_found.has(key):
			hits += 1
	var rating: String = LevelManager.compute_rating(HIDDEN_KEYS, HIDDEN_KEYS.size(), FOREST_T_A, FOREST_T_B)
	if _hud != null and _hud.has_method("show_result"):
		_hud.call("show_result", rating, LevelManager.elapsed_time, hits, HIDDEN_KEYS.size())
		if _hud.has_method("set_result_hint"):
			_hud.call("set_result_hint", StoryDB.get_ui("result_forest_done"))
		_result_shown_at = Time.get_ticks_msec()
	else:
		push_warning("Forest: HUD 不可用，无法显示评级面板")
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", false)


func _input(event: InputEvent) -> void:
	# 结算面板不阻塞进程：按交互键关闭面板，继续走到出口进入住宅
	if _hud == null:
		return
	if not _hud.has_method("is_result_open") or not bool(_hud.call("is_result_open")):
		return
	if not event.is_action_pressed("interact"):
		return
	if Time.get_ticks_msec() - _result_shown_at <= 400:
		return
	if _hud.has_method("dismiss_result"):
		_hud.call("dismiss_result")
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", true)
	_refresh_prompt()
	get_viewport().set_input_as_handled()


# ── 状态同步（桥视觉 + 提示刷新）──────────────────────────────

func _sync_from_state() -> void:
	if GameState.bridge_repaired:
		_apply_bridge_repaired()
	elif GameState.bridge_crank >= 1:
		_apply_bridge_planked()
	else:
		_apply_bridge_broken()
	if _player != null and _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")


func _apply_bridge_repaired() -> void:
	if _bridge_blocker != null:
		for child in _bridge_blocker.get_children():
			if child is CollisionShape2D:
				(child as CollisionShape2D).set_deferred("disabled", true)
	if _bridge_fixed != null:
		_bridge_fixed.visible = true
	if _gap_visual != null:
		_gap_visual.visible = false
	if _planked_visual != null:
		_planked_visual.visible = false


func _apply_bridge_planked() -> void:
	# 板卡上但还翘着
	if _planked_visual != null:
		_planked_visual.visible = true
	if _gap_visual != null:
		_gap_visual.visible = false
	if _bridge_fixed != null:
		_bridge_fixed.visible = false


func _apply_bridge_broken() -> void:
	if _planked_visual != null:
		_planked_visual.visible = false
	if _gap_visual != null:
		_gap_visual.visible = true
	if _bridge_fixed != null:
		_bridge_fixed.visible = false


# ── 提示刷新 ──────────────────────────────────────────────────

func _refresh_prompt() -> void:
	if _player == null:
		return
	var target = _player.get("_current_target")
	var text: String = ""
	if target != null and is_instance_valid(target) and target.has_method("get_prompt"):
		text = String(target.call("get_prompt"))
	_set_prompt(text)


func _set_prompt(text: String) -> void:
	if _hud != null and _hud.has_method("set_prompt"):
		_hud.call("set_prompt", text)

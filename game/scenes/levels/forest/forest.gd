extends Node2D
## 森林关垂直切片场景控制：从左到右动线 入口 → 塌棚(拆木板) → 断桥(修桥) → 对岸(秀兰/交信) → 评级。
## 与序章共用层的对接约定（松耦合，缺件时 push_warning 优雅跳过）：
##   Player：节点名 "Player"，信号 prompt_changed(text)，方法 set_input_enabled(bool)，
##           只读属性 _current_target（用于状态变化后刷新提示）。
##   HUD：节点名 "HUD"，方法 set_prompt(text) / show_dialogue(id)（"letter:<id>" 走信件面板）/ show_result(rating, time_sec, hidden_hits, hidden_total)，
##        信号 modal_changed(is_open)（打开对白/信件/评级面板时为 true；关闭对白/信件面板时为 false）。
##   交互物件：Interactable 子类，信号 interacted(object_id) / dialogue_requested(dialogue_id)。
## 计时由 HUD 在模态面板开关时调用 LevelManager.set_timer_paused 控制。

enum FlowPhase { IDLE, LETTER_OPEN, DELIVERED_LINE, DONE }

const FOREST_T_A: float = 150.0
const FOREST_T_B: float = 300.0

var _phase: int = FlowPhase.IDLE

var _player: Node = null
var _hud: Node = null
var _sign_label: Label = null
var _bridge_blocker: StaticBody2D = null
var _bridge_fixed: ColorRect = null
var _gap_visual: ColorRect = null
var _plank: Node = null
var _bridge_point: Node = null
var _npc: Node = null


func _ready() -> void:
	_player = get_node_or_null("Player")
	_hud = get_node_or_null("HUD")
	_sign_label = get_node_or_null("CollapsedShed/Sign") as Label
	_bridge_blocker = get_node_or_null("BrokenBridge/BridgeBlocker") as StaticBody2D
	_bridge_fixed = get_node_or_null("BrokenBridge/BridgeFixed") as ColorRect
	_gap_visual = get_node_or_null("BrokenBridge/GapVisual") as ColorRect
	_plank = get_node_or_null("CollapsedShed/Plank")
	_bridge_point = get_node_or_null("BrokenBridge/BridgeRepairPoint")
	_npc = get_node_or_null("FarBank/NpcXiulan")

	# 直接以 forest 为启动场景运行时，确保计时器处于运行状态（走 LevelManager.goto 时已是运行态）
	if not LevelManager.is_processing():
		LevelManager.elapsed_time = 0.0
		LevelManager.timer_paused = false
		LevelManager.set_process(true)

	# 门牌「渔港三号」：修桥前就可见、不可交互，文本取 StoryDB
	if _sign_label != null:
		_sign_label.text = StoryDB.get_ui("forest_sign")

	_connect_player()
	_connect_hud()
	_connect_interactable(_plank)
	_connect_interactable(_bridge_point)
	_connect_interactable(_npc)

	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func _connect_player() -> void:
	if _player == null:
		push_warning("Forest: 缺少 Player 节点，玩家移动与提示刷新不可用")
		return
	if _player.has_signal("prompt_changed"):
		_player.connect("prompt_changed", _on_player_prompt_changed)


func _connect_hud() -> void:
	if _hud == null:
		push_warning("Forest: 缺少 HUD 节点，提示/对白/信件/评级面板不可用")
		return
	if _hud.has_signal("modal_changed"):
		_hud.connect("modal_changed", _on_modal_changed)


func _connect_interactable(obj: Node) -> void:
	if obj == null:
		push_warning("Forest: 缺少交互物件节点")
		return
	if obj.has_signal("interacted"):
		obj.connect("interacted", _on_interacted)
	if obj.has_signal("dialogue_requested"):
		obj.connect("dialogue_requested", _on_dialogue_requested)
	if obj.has_signal("delivery_completed"):
		obj.connect("delivery_completed", _on_delivery_completed)


func _sync_from_state() -> void:
	if GameState.bridge_repaired:
		_apply_bridge_repaired()
	_refresh_prompt()


func _apply_bridge_repaired() -> void:
	if _bridge_blocker != null:
		for child in _bridge_blocker.get_children():
			if child is CollisionShape2D:
				(child as CollisionShape2D).set_deferred("disabled", true)
	if _bridge_fixed != null:
		_bridge_fixed.visible = true
	if _gap_visual != null:
		_gap_visual.visible = false


func _on_interacted(object_id: String) -> void:
	# 无木板按交互键只给提示（物件自己发 dialogue_requested），这里只在真正修好时切换桥
	if object_id == "device_bridge_repair_forest":
		if GameState.bridge_repaired:
			_apply_bridge_repaired()
	elif object_id == "item_plank_forest":
		# 木板拆下后，木桥修理点提示由「桥板缺了一块」变为「修桥」
		pass
	_refresh_prompt()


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
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", not is_open)
	if is_open:
		return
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


func _show_rating() -> void:
	# TODO: 隐藏点 3 个待接入后改传 3（hidden_keys 传本关 3 个隐藏点 key，hidden_total 传 3）
	var rating: String = LevelManager.compute_rating([], 0, FOREST_T_A, FOREST_T_B)
	if _hud != null and _hud.has_method("show_result"):
		_hud.call("show_result", rating, LevelManager.elapsed_time, 0, 0)
		var result_hint: Label = _hud.get_node_or_null("ResultBox/ResultHint") as Label
		if result_hint != null:
			result_hint.text = StoryDB.get_ui("result_forest_done")
	else:
		push_warning("Forest: HUD 不可用，无法显示评级面板")
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", false)


func _refresh_prompt() -> void:
	if _player == null:
		return
	var target = _player.get("_current_target")
	var text: String = ""
	if target != null and is_instance_valid(target) and target.has_method("get_prompt"):
		text = String(target.call("get_prompt"))
	_set_prompt(text)


func _on_player_prompt_changed(text: String) -> void:
	_set_prompt(text)


func _set_prompt(text: String) -> void:
	if _hud != null and _hud.has_method("set_prompt"):
		_hud.call("set_prompt", text)
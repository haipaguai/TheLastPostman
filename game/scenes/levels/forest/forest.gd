extends Node2D
## 森林关控制器：入口 → 塌棚(推箱/看门牌/拆木板) → 断桥(修桥) → 对岸(秀兰/交信) → 评级 → 出口进住宅。
## 场景拆为两段独立分段（segments/forest_seg_a.tscn、forest_seg_b.tscn），控制器一次只实例化一段挂到
## SegmentHolder；跨段走 LevelManager.transition_then 黑屏转场，回调里 free 旧段、实例化新段并重置边界/相机。
## 松耦合对接（缺件时 push_warning 优雅跳过）：
##   Player：节点名 "Player"，信号 prompt_changed(text)，方法 set_input_enabled(bool) / refresh_prompt()。
##   HUD：节点名 "HUD"，方法 set_prompt(text) / show_dialogue(id) / show_result(rating, time, hits, total) /
##        set_result_hint(text) / is_result_open() / dismiss_result()，信号 modal_changed(is_open)。
## 契约方法：switch_room / set_modal_open / get_current_room；本关无房间切换。

enum FlowPhase { IDLE, LETTER_OPEN, DELIVERED_LINE, DONE }

const HIDDEN_KEYS: Array = ["forest_notice", "forest_net", "forest_stove"]
const FOREST_T_A: float = 150.0
const FOREST_T_B: float = 300.0

const SEG_A_PATH: String = "res://scenes/levels/forest/segments/forest_seg_a.tscn"
const SEG_B_PATH: String = "res://scenes/levels/forest/segments/forest_seg_b.tscn"
const SEG_A: int = 0
const SEG_B: int = 1
## A 段右边界触发阈值（修桥后可走到）；B 段左边界返回阈值
const SEG_A_EXIT_X: float = 612.0
const SEG_B_RETURN_X: float = 30.0

const _TEX_BROKEN: Texture2D = preload("res://assets/art/props/forest/bridge_broken.png")
const _TEX_PLANKED: Texture2D = preload("res://assets/art/props/forest/bridge_planked.png")
const _TEX_REPAIRED: Texture2D = preload("res://assets/art/props/forest/bridge_repaired.png")

var _phase: int = FlowPhase.IDLE

var _player: Node = null
var _hud: Node = null
var _segment_root: Node = null
var _seg: int = SEG_A
var _sign_label: Label = null
var _bridge_blocker: StaticBody2D = null
var _bridge_sprite: Sprite2D = null
var _npc: Node = null

var _result_shown_at: int = 0


func _ready() -> void:
	add_to_group("level_controller")

	_player = get_node_or_null("Player")
	_hud = get_node_or_null("HUD")

	# 直接以 forest 为启动场景运行时，确保计时器处于运行状态（走 LevelManager.goto 时已是运行态）
	if not LevelManager.is_processing():
		LevelManager.elapsed_time = 0.0
		LevelManager.timer_paused = false
		LevelManager.set_process(true)

	_load_segment(SEG_A)

	_connect_player()
	_connect_hud()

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
		# 旧段 queue_free 尚未执行的同一帧内可能新旧段并存，先判 is_connected 防重复连接报错
		if node.has_signal("interacted") and not node.is_connected("interacted", _on_interacted):
			node.connect("interacted", _on_interacted)
		if node.has_signal("dialogue_requested") and not node.is_connected("dialogue_requested", _on_dialogue_requested):
			node.connect("dialogue_requested", _on_dialogue_requested)
		if node.has_signal("delivery_completed") and not node.is_connected("delivery_completed", _on_delivery_completed):
			node.connect("delivery_completed", _on_delivery_completed)


# ── 分段实例化 / 跨段切换 ────────────────────────────────────────

func _load_segment(which: int) -> void:
	var holder := get_node_or_null("SegmentHolder")
	if holder == null:
		holder = Node2D.new()
		holder.name = "SegmentHolder"
		add_child(holder)
	# 释放旧段（信号随节点销毁自动断开）
	for child in holder.get_children():
		child.queue_free()

	var path: String = SEG_A_PATH if which == SEG_A else SEG_B_PATH
	var pack: PackedScene = load(path)
	if pack == null:
		push_warning("Forest: 分段场景加载失败 %s" % path)
		return
	var seg := pack.instantiate()
	holder.add_child(seg)
	_segment_root = seg
	_seg = which

	# 重解析本段内引用（旧段已 free，不能缓存）
	_sign_label = seg.get_node_or_null("CollapsedShed/Sign") as Label
	_bridge_blocker = seg.get_node_or_null("BrokenBridge/BridgeBlocker") as StaticBody2D
	_bridge_sprite = seg.get_node_or_null("BrokenBridge/BridgeSprite") as Sprite2D
	_npc = seg.get_node_or_null("FarBank/NpcXiulan")

	# 门牌「渔港三号」：修桥前就可见，文本取 StoryDB
	if _sign_label != null:
		_sign_label.text = StoryDB.get_ui("forest_sign")

	if _player != null:
		# 落点：A 段入口；B 段桥右侧可走区域，避开 BridgeBlocker（世界 x 约 [22,78]）
		var entry: Vector2 = Vector2(48, 300) if which == SEG_A else Vector2(110, 300)
		_player.position = entry
		# 世界宽度严格 640：角色半宽 16，左右各留 24；修桥前右行由 BridgeBlocker/塌棚阻挡件限制
		_player.min_x = 24.0
		_player.max_x = 616.0
		var cam := _player.get_node_or_null("Camera2D")
		if cam != null:
			cam.limit_left = 0
			cam.limit_right = 640
			cam.limit_top = 0
			cam.limit_bottom = 360

	_connect_interactables()
	_sync_from_state()


func _physics_process(_delta: float) -> void:
	if LevelManager.transitioning or _player == null:
		return
	if _seg == SEG_A:
		if GameState.bridge_repaired and _player.position.x >= SEG_A_EXIT_X:
			_request_segment_switch(SEG_B)
	else:
		if _player.position.x <= SEG_B_RETURN_X:
			_request_segment_switch(SEG_A)


func _request_segment_switch(target: int) -> void:
	if LevelManager.transitioning:
		return
	# 黑屏转场：全黑时回调 _apply_segment，防重入由 transitioning 保证
	LevelManager.transition_then(Callable(self, "_apply_segment").bind(target))


func _apply_segment(target: int) -> void:
	_load_segment(target)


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


## 开发者调试入口：直接切到指定分段（1=A，2=B），复用正常 _load_segment 初始化
func debug_enter_segment(which: int) -> void:
	_load_segment(SEG_A if which <= 1 else SEG_B)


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
	if _bridge_sprite != null:
		_bridge_sprite.texture = _TEX_REPAIRED


func _apply_bridge_planked() -> void:
	# 板卡上但还翘着
	if _bridge_sprite != null:
		_bridge_sprite.texture = _TEX_PLANKED


func _apply_bridge_broken() -> void:
	if _bridge_sprite != null:
		_bridge_sprite.texture = _TEX_BROKEN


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

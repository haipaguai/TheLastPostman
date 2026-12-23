extends Node2D
## 森林关控制器：A 段（入口/公告板）→ B 段（小屋/秀兰/灶台/木箱/荒草/木梯/屋顶）→ 修好屋顶后向右进住宅。
## 场景拆为两段独立分段（segments/forest_seg_a.tscn、forest_seg_b.tscn），控制器一次只实例化一段挂到
## SegmentHolder；跨段走 LevelManager.transition_then 黑屏转场，回调里 free 旧段、实例化新段并重置边界/相机。
##
## 重构后的森林谜题链（状态全在 GameState）：
##   1) A 段公告板（forest_notice_lines，可重复读）读出四个数字：9 户→1 户、7 旬、连下 3 天雨 → 9173
##   2) A 段路边的木箱（Lockbox，四位转盘锁 9173）：对上 → forest_box_opened + has_plank_forest（木板）
##   3) 进 B 段与秀兰说话 → 交信 → 她拜托修屋顶（forest_roof_requested）
##   4) 屋右侧荒草（Grass）：有木板 → 拨开荒草，露出倒伏在草里的旧木梯（forest_ladder_found）
##   5) 木梯（LadderBottom）：扶起梯子靠到屋檐（forest_ladder_placed，朝屋顶漏水一侧斜靠）→ 爬上梯子（forest_on_roof，主角切换为背面视角并固定在梯顶落点，禁止左右移动）
##   6) 屋顶唯一最右侧漏点（LeakRight）：固定在梯顶落点即可用木板补好 → forest_roof_repaired + forest_puzzle_done
##   7) 从屋檐边（LadderTop）顺梯子下去 → 恢复侧面视角与左右移动，B 段右侧空气墙解除，向右走进住宅，结算评级
##
## 可选支线（不阻塞主线，计入评级隐藏收集 forest_photo）：
##   A 段旧木牌（PhotoBoard）与 6 张散落纸片：捡齐 6 片后可在木牌处拼合寻人启事（拼图小游戏），完成后记入 hidden_found。
##
## 边界：A 段向右到 SEG_A_EXIT_X 无条件下切 B 段；B 段左侧 SEG_B_RETURN_X 回 A 段，回 A 时落在 A 段右侧（SEG_A_RETURN_X）朝左；
##       B 段未完成谜题时右侧是空气墙（max_x=SEG_B_AIRWALL_X），forest_puzzle_done 后放行走到 SEG_B_EXIT_X 进住宅；
##       角色在屋顶时固定在梯顶落点（min_x=max_x=ROOF_FIXED_X）且屏蔽左右输入，只能补漏或顺梯下屋顶。
##
## 松耦合对接（缺件时 push_warning 优雅跳过）：
##   Player：节点名 "Player"，信号 prompt_changed(text)，方法 set_input_enabled(bool) / refresh_prompt() /
##           set_floor_y(y) / set_horizontal_locked(bool) / min_x / max_x。
##   HUD：节点名 "HUD"，方法 set_prompt(text) / show_dialogue(id) / show_result(rating, time, hits, total) /
##        set_result_hint(text) / is_result_open() / dismiss_result()，信号 modal_changed(is_open)。
## 契约方法：switch_room / set_modal_open / get_current_room；本关无房间切换。

enum FlowPhase { IDLE, LETTER_OPEN, DELIVERED_LINE, ROOF_FIXED_LINE, DONE }

const HIDDEN_KEYS: Array = ["forest_notice", "forest_net", "forest_stove", "forest_photo"]
const FOREST_T_A: float = 150.0
const FOREST_T_B: float = 300.0

const SEG_A_PATH: String = "res://scenes/levels/forest/segments/forest_seg_a.tscn"
const SEG_B_PATH: String = "res://scenes/levels/forest/segments/forest_seg_b.tscn"
const SEG_A: int = 0
const SEG_B: int = 1
## A 段右边界触发阈值（无条件下切到 B）
const SEG_A_EXIT_X: float = 612.0
## 从 B 段返回 A 段时的落点：A 段右侧（朝左，不从左边冒出来）
const SEG_A_RETURN_X: float = 600.0
## B 段左边界返回阈值
const SEG_B_RETURN_X: float = 30.0
## B 段右边界：未完成谜题时的空气墙位置 / 已完成谜题时的向右出口触发阈值
const SEG_B_AIRWALL_X: float = 600.0
const SEG_B_MAX_X_DONE: float = 640.0
const SEG_B_EXIT_X: float = 612.0
## 地面高度（B 段小屋地面线，也用于从屋顶下梯后的落点）
const GROUND_Y: float = 300.0
## 森林关角色比例：32×48 帧 → 57.6×86.4 px，高于 A 段告示板（48×32 × 2.53125 ≈ 81 px）
const FOREST_PLAYER_SCALE: float = 1.8
## 屋顶固定站位：站立 y、固定 x（爬梯后固定在梯顶落点，禁止左右移动）、上梯落点、下梯落点
const ROOF_STAND_Y: float = 178.0
const ROOF_FIXED_X: float = 448.0
const ROOF_ENTER_POS: Vector2 = Vector2(448.0, 178.0)
const LADDER_DESCEND_POS: Vector2 = Vector2(470.0, 300.0)

var _phase: int = FlowPhase.IDLE

var _player: Node = null
var _hud: Node = null
var _segment_root: Node = null
var _seg: int = SEG_A
var _npc: Node = null
var _lockbox: Node = null
var _lock_ui: CanvasLayer = null
var _lock_open: bool = false
var _photo_ui: CanvasLayer = null
var _photo_open: bool = false

var _result_shown_at: int = 0


func _ready() -> void:
	add_to_group("level_controller")

	_player = get_node_or_null("Player")
	_hud = get_node_or_null("HUD")
	_lock_ui = get_node_or_null("ForestLock")
	_photo_ui = get_node_or_null("ForestPhotoPuzzle")

	# 角色放大到至少与告示板同高（1.8× ≈ 86 px > 告示板 81 px）；入组供屋顶漏点判断主角横向位置
	if _player != null:
		_player.add_to_group("player")
		if _player.has_method("set_body_scale"):
			_player.call("set_body_scale", FOREST_PLAYER_SCALE)

	# 直接以 forest 为启动场景运行时，确保计时器处于运行状态（走 LevelManager.goto 时已是运行态）
	if not LevelManager.is_processing():
		LevelManager.elapsed_time = 0.0
		LevelManager.timer_paused = false
		LevelManager.set_process(true)

	_connect_lock_ui()
	_connect_photo_ui()
	_load_segment(SEG_A, false, LevelManager.get_room_via_for_init())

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


func _connect_lock_ui() -> void:
	if _lock_ui == null:
		push_warning("Forest: 缺少 ForestLock 节点，木箱数字锁界面不可用")
		return
	if _lock_ui.has_signal("unlocked"):
		_lock_ui.connect("unlocked", _on_lock_unlocked)
	if _lock_ui.has_signal("canceled"):
		_lock_ui.connect("canceled", _on_lock_canceled)


func _connect_photo_ui() -> void:
	if _photo_ui == null:
		push_warning("Forest: 缺少 ForestPhotoPuzzle 节点，寻人启事拼图界面不可用")
		return
	if _photo_ui.has_signal("completed"):
		_photo_ui.connect("completed", _on_photo_completed)
	if _photo_ui.has_signal("canceled"):
		_photo_ui.connect("canceled", _on_photo_canceled)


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
		if node.has_signal("lock_requested") and not node.is_connected("lock_requested", _on_lock_requested):
			node.connect("lock_requested", _on_lock_requested)
		if node.has_signal("climb_requested") and not node.is_connected("climb_requested", _on_climb_requested):
			node.connect("climb_requested", _on_climb_requested)
		if node.has_signal("descend_requested") and not node.is_connected("descend_requested", _on_descend_requested):
			node.connect("descend_requested", _on_descend_requested)
		if node.has_signal("photo_requested") and not node.is_connected("photo_requested", _on_photo_requested):
			node.connect("photo_requested", _on_photo_requested)


# ── 分段实例化 / 跨段切换 ────────────────────────────────────────

func _load_segment(which: int, from_right: bool = false, via: String = "walk") -> void:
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
	_npc = seg.get_node_or_null("FarBank/NpcXiulan")
	_lockbox = seg.get_node_or_null("Lockbox")

	if _player != null:
		# 落点：A 段入口（首次/从左侧进入）；从 B 段返回 A 段时落在 A 段右侧（朝左）；
		#       B 段一律从左侧落脚点进入；一律回地面并退出背面视角
		if bool(GameState.forest_on_roof):
			GameState.set_forest_on_roof(false)
		if _player.has_method("set_back_view"):
			_player.call("set_back_view", false)
		if _player.has_method("set_horizontal_locked"):
			_player.call("set_horizontal_locked", false)
		if _player.has_method("set_floor_y"):
			_player.call("set_floor_y", GROUND_Y)
		var entry: Vector2 = Vector2(48, 300)
		if which == SEG_A:
			if from_right:
				entry = Vector2(SEG_A_RETURN_X, 300)
		else:
			entry = Vector2(110, 300)
		_player.position = entry
		if _player.has_method("set_facing_right"):
			_player.call("set_facing_right", not (which == SEG_A and from_right))
		# 世界宽度严格 640：角色左右各留边距
		_player.min_x = 24.0
		_apply_player_bounds()
		var cam := _player.get_node_or_null("Camera2D")
		if cam != null:
			cam.limit_left = 0
			cam.limit_right = 640
			cam.limit_top = 0
			cam.limit_bottom = 360

	_connect_interactables()
	_sync_from_state()
	_tel_room_enter("seg_a" if which == SEG_A else "seg_b", via)


func _tel_room_enter(seg_name: String, via: String) -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	if t != null and is_instance_valid(t):
		t.call("log_event", "room_enter", {"level": "forest", "room": seg_name, "via": via})


## 右侧是否放行：只看森林谜题（修好屋顶）是否完成
func _can_exit_right() -> bool:
	return GameState.forest_puzzle_done


## 边界：屋顶模式固定在梯顶落点（min_x=max_x=ROOF_FIXED_X，不能左右移动）；地面按 A/B 段和通关状态设右边界
func _apply_player_bounds() -> void:
	if _player == null:
		return
	if GameState.forest_on_roof:
		_player.min_x = ROOF_FIXED_X
		_player.max_x = ROOF_FIXED_X
		return
	if _seg == SEG_A:
		_player.max_x = 616.0
	elif _can_exit_right():
		_player.max_x = SEG_B_MAX_X_DONE
	else:
		_player.max_x = SEG_B_AIRWALL_X


func _physics_process(_delta: float) -> void:
	if LevelManager.transitioning or _player == null:
		return
	if GameState.forest_on_roof or _lock_open or _photo_open:
		return
	if _seg == SEG_A:
		if _player.position.x >= SEG_A_EXIT_X:
			_request_segment_switch(SEG_B)
	else:
		if _player.position.x <= SEG_B_RETURN_X:
			_request_segment_switch(SEG_A)
		elif _can_exit_right() and _player.position.x >= SEG_B_EXIT_X:
			_exit_to_house()


func _request_segment_switch(target: int) -> void:
	if LevelManager.transitioning:
		return
	# 黑屏转场：全黑时回调 _apply_segment，防重入由 transitioning 保证
	LevelManager.transition_then(Callable(self, "_apply_segment").bind(target))


func _apply_segment(target: int) -> void:
	# 从 B 段返回 A 段时，落点放在 A 段右侧（_seg 仍是旧段）
	var from_right: bool = (target == SEG_A and _seg == SEG_B)
	_load_segment(target, from_right, "walk")


## B 段修好屋顶后向右走通：黑屏转场进入住宅关
func _exit_to_house() -> void:
	if LevelManager.transitioning:
		return
	LevelManager.transit_to_level("abandoned_house")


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
	_load_segment(SEG_A if which <= 1 else SEG_B, false, "teleport")


# ── 木箱四位转盘锁（9173）──────────────────────────────────────

func _on_lock_requested() -> void:
	if _lock_open or _lock_ui == null:
		return
	if GameState.forest_box_opened:
		return
	_lock_open = true
	_lock_ui.call("open_lock")
	set_modal_open(true)


func _on_lock_canceled() -> void:
	if not _lock_open:
		return
	_lock_open = false
	_lock_ui.call("close_lock")
	set_modal_open(false)


func _on_lock_unlocked() -> void:
	if not _lock_open:
		return
	_lock_open = false
	_lock_ui.call("close_lock")
	# 开箱得木板：forest_box_opened + has_plank_forest
	GameState.open_forest_box()
	set_modal_open(false)
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", "forest_box_open")
	_refresh_prompt()


# ── 寻人启事拼图（可选支线，不阻塞主线）─────────────────────────

func _on_photo_requested() -> void:
	if _photo_open or _photo_ui == null:
		return
	# 未捡齐 6 片且拼图尚未完成时，不打开拼图界面
	if not GameState.forest_photo_done and GameState.forest_photo_pieces < 6:
		return
	_photo_open = true
	if GameState.forest_photo_done:
		_photo_ui.call("open_view")
	else:
		_photo_ui.call("open_puzzle")
	set_modal_open(true)


func _on_photo_canceled() -> void:
	if not _photo_open:
		return
	_photo_open = false
	_photo_ui.call("close_ui")
	set_modal_open(false)
	_refresh_prompt()


func _on_photo_completed() -> void:
	if not _photo_open:
		return
	_photo_open = false
	_photo_ui.call("close_ui")
	GameState.complete_forest_photo()
	set_modal_open(false)
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", "forest_photo_complete")
	_refresh_prompt()


# ── 梯子：上屋顶 / 下屋顶 ─────────────────────────────────────

func _on_climb_requested() -> void:
	if not GameState.forest_ladder_placed or GameState.forest_on_roof:
		return
	GameState.set_forest_on_roof(true)
	if _player != null:
		if _player.has_method("set_back_view"):
			_player.call("set_back_view", true)
		if _player.has_method("set_floor_y"):
			_player.call("set_floor_y", ROOF_STAND_Y)
		_player.position = ROOF_ENTER_POS
		# 上梯/屋顶阶段：固定在梯顶落点并屏蔽左右输入（速度归零、背面待机帧），交互/提示保持可用
		if _player.has_method("set_horizontal_locked"):
			_player.call("set_horizontal_locked", true)
		_apply_player_bounds()
		if _player.has_method("refresh_prompt"):
			_player.call("refresh_prompt")


func _on_descend_requested() -> void:
	if not GameState.forest_on_roof:
		return
	GameState.set_forest_on_roof(false)
	if _player != null:
		if _player.has_method("set_back_view"):
			_player.call("set_back_view", false)
		if _player.has_method("set_floor_y"):
			_player.call("set_floor_y", GROUND_Y)
		_player.position = LADDER_DESCEND_POS
		# 下梯后解除水平移动锁，恢复正常左右移动
		if _player.has_method("set_horizontal_locked"):
			_player.call("set_horizontal_locked", false)
		_player.min_x = 24.0
		_apply_player_bounds()
		if _player.has_method("refresh_prompt"):
			_player.call("refresh_prompt")


# ── 交互 / 对话 / 交付时序 ─────────────────────────────────────

func _on_interacted(_object_id: String) -> void:
	_sync_from_state()
	if _player != null and _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")


func _on_dialogue_requested(dialogue_id: String) -> void:
	if dialogue_id.begins_with("letter:"):
		_phase = FlowPhase.LETTER_OPEN
	elif dialogue_id == "forest_roof_fixed":
		_phase = FlowPhase.ROOF_FIXED_LINE
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", dialogue_id)
	else:
		push_warning("Forest: HUD 不可用，无法显示 '%s'" % dialogue_id)
		if _phase == FlowPhase.LETTER_OPEN:
			_phase = FlowPhase.IDLE
		elif _phase == FlowPhase.ROOF_FIXED_LINE:
			_phase = FlowPhase.DONE
			_show_rating()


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
			# 交信后的叮嘱看完 → 秀兰拜托修屋顶（右侧仍然空气墙，等修好屋顶才放行）
			_phase = FlowPhase.IDLE
			GameState.request_roof_repair()
		FlowPhase.ROOF_FIXED_LINE:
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
		_phase = FlowPhase.IDLE
		GameState.request_roof_repair()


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
	# 结算面板不阻塞进程：按交互键关闭面板，下梯子后继续向右走进入住宅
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


# ── 状态同步（边界 + 提示刷新）────────────────────────────────

func _sync_from_state() -> void:
	_apply_player_bounds()
	if _player != null and _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")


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
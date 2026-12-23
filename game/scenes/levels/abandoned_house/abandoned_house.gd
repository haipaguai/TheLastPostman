extends Node2D
## 住宅关控制器：F1 客厅 → F1K 厨房 / F2 二楼走廊 → F2L 左间(大姐房) / F2R 右间(小妹房) → F3 三楼走廊 → F3R 陈晚房。
## 重构：七个独立房间场景（rooms/room_f1,f1k,f2,f2l,f2r,f3,f3r.tscn），控制器一次只实例化一个；
## 房间切换走 LevelManager.transition_then 黑屏转场，旧房间实例在切换时释放。
## 松耦合对接（缺件时 push_warning 优雅跳过）：
##   Player：节点名 "Player"，信号 prompt_changed(text)，方法 set_input_enabled(bool) / set_floor_y(y) / refresh_prompt()。
##   HUD：节点名 "HUD"，方法 set_prompt(text) / show_dialogue(id) / show_result(rating, time, hits, total) /
##        set_result_hint(text) / is_result_open() / dismiss_result()，信号 modal_changed(is_open)。
## 契约方法：switch_room / set_modal_open / get_current_room。
## 新主线流程：四把门锁（厨房 / 左间 / 右间为 item 旧物锁，三层最里间为 family 认人锁）；首次进入
## F1K / F2L / F2R / F3R 各弹一次进门旁白；墙上的信只展示对白、不触发结算，仅木盒放信 letter:letter_02
## 进入「关信 → house_after_letter → 评级」流程。
## 小游戏门（本轮新增）：F1K / F2L / F2R 三道 item 锁在放入旧物后不直接开锁——门先弹引子对白
## （place_dialogue_id）再发 puzzle_requested(kind)，本控制器弹出对应小游戏面板（script 见 PUZZLE_SCRIPTS）：
##   one_stroke（一笔画）/ slide_ticket（3×3 数字华容道·火车票）/ minesweeper（5×5 扫雷）。
## 面板是模态：open 时 set_modal_open(true)（暂停计时 + 锁玩家输入 + 清提示），面板 layer 8 盖在 HUD 之上并吃掉
## 全屏鼠标；solved → 回调来源门 on_puzzle_solved()（写 puzzle_flag + unlock_flag + 开锁音效 + 隐藏挂锁）→ 解除模态；
## canceled（「先不开了」/ Esc）→ 关面板保持锁着、旧物不消耗，可再次点门重开面板。

enum FlowPhase { IDLE, LETTER_OPEN, DELIVERED_LINE, DONE }

const HIDDEN_KEYS: Array = ["house_ticket", "house_calendar"]
const HOUSE_T_A: float = 240.0
const HOUSE_T_B: float = 420.0
const ROOM_NAMES: Array[String] = ["F1", "F1K", "F2", "F2L", "F2R", "F3", "F3R"]
## 旧版单字母房间名 → 新楼层式房间名（兼容旧存档 / 旧调用方 / 调试脚本里残留的 "A".."G"）。
const LEGACY_ROOM_ALIASES: Dictionary = {
	"A": "F1", "B": "F1K", "C": "F2", "D": "F2L", "E": "F2R", "F": "F3", "G": "F3R",
}
const ROOM_SCENE_DIR := "res://scenes/levels/abandoned_house/rooms/"
## 角色相对房间背景的比例：与森林关角色一致（1.8×，可见身高约 86px），全住宅 7 房间统一。
const HOUSE_PLAYER_SCALE: float = 1.8
## 门锁小游戏面板：puzzle_kind → 面板脚本（纯代码 CanvasLayer，契约 open_puzzle/close_puzzle/is_open/solved/canceled）
const PUZZLE_SCRIPTS: Dictionary = {
	"one_stroke": "res://scenes/levels/abandoned_house/puzzle_one_stroke.gd",
	"slide_ticket": "res://scenes/levels/abandoned_house/puzzle_slide_ticket.gd",
	"minesweeper": "res://scenes/levels/abandoned_house/puzzle_minesweeper.gd",
}

var _player: Node = null
var _hud: Node = null
var _current_room: Node2D = null
var _current_room_key: String = "F1"
var _modal_open: bool = false
var _puzzle_panels: Dictionary = {}   # kind → 面板节点（按需实例化并缓存，挂在控制器下）
var _pending_puzzle: String = ""      # 引子对白关闭后待弹出的面板 kind
var _active_puzzle: String = ""       # 当前打开的面板 kind（"" = 无）
var _puzzle_source: Node = null       # 发起本次小游戏的门节点（过关后回调其 on_puzzle_solved）
var _phase: int = FlowPhase.IDLE
var _result_shown_at: int = 0
var _ending_started: bool = false


func _ready() -> void:
	add_to_group("level_controller")

	_player = get_node_or_null("Player")
	_hud = get_node_or_null("HUD")

	# 直接以住宅场景启动时，确保计时器处于运行状态（走 LevelManager.goto 时已是运行态）
	if not LevelManager.is_processing():
		LevelManager.elapsed_time = 0.0
		LevelManager.timer_paused = false
		LevelManager.set_process(true)

	if _player != null:
		_player.set("z_index", 10)
		if _player.has_method("set_body_scale"):
			_player.call("set_body_scale", HOUSE_PLAYER_SCALE)
		# 角色放大后半宽 = 16*scale，收窄可行走范围，保证走到两端时身体不出 640 画面
		var half_w: float = 16.0 * HOUSE_PLAYER_SCALE
		if "min_x" in _player:
			_player.set("min_x", half_w)
		if "max_x" in _player:
			_player.set("max_x", 640.0 - half_w)

	_connect_global_signals()
	# 初始房间 F1（客厅）直接实例化，不走转场
	_swap_room("F1", Vector2(120, 300), LevelManager.get_room_via_for_init())

	if _hud != null and _hud.has_method("set_letter_count"):
		_hud.call("set_letter_count", GameState.remaining_letter_count(), 3)

	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", "house_intro")


# ── 信号接线 ──────────────────────────────────────────────────

func _connect_global_signals() -> void:
	if _player != null and _hud != null and _player.has_signal("prompt_changed") and _hud.has_method("set_prompt"):
		_player.connect("prompt_changed", Callable(_hud, "set_prompt"))
	if _hud != null and _hud.has_signal("modal_changed"):
		_hud.connect("modal_changed", _on_hud_modal_changed)
	if not GameState.state_changed.is_connected(_on_state_changed):
		GameState.state_changed.connect(_on_state_changed)


func _connect_room_signals(room: Node2D) -> void:
	for node in get_tree().get_nodes_in_group("interactables"):
		if not room.is_ancestor_of(node):
			continue
		if node.has_signal("dialogue_requested") and not node.is_connected("dialogue_requested", _on_dialogue_requested):
			node.connect("dialogue_requested", _on_dialogue_requested)
		if node.has_signal("interacted") and not node.is_connected("interacted", _on_interacted):
			node.connect("interacted", _on_interacted)
		if node.has_signal("opened") and not node.is_connected("opened", _on_interacted):
			node.connect("opened", _on_interacted)
		# 小游戏门：放旧物后门发 puzzle_requested(kind)，控制器负责开对应面板（bind 门节点，过关后回调它）
		if node.has_signal("puzzle_requested") and not node.is_connected("puzzle_requested", _on_puzzle_requested):
			node.connect("puzzle_requested", _on_puzzle_requested.bind(node))


# ── 房间实例化与切换 ──────────────────────────────────────────

func _room_scene_path(key: String) -> String:
	return ROOM_SCENE_DIR + "room_%s.tscn" % key.to_lower()


func _swap_room(key: String, player_pos: Vector2, via: String = "door") -> void:
	# 保险：切房前若还有小游戏面板开着/待弹，先收起（不触发开锁）
	if _active_puzzle != "":
		_close_puzzle_panel(_active_puzzle)
		_active_puzzle = ""
		_puzzle_source = null
	_pending_puzzle = ""
	if _current_room != null and is_instance_valid(_current_room):
		var old := _current_room
		_current_room = null
		if old.get_parent() == self:
			remove_child(old)
		old.queue_free()

	var packed: PackedScene = load(_room_scene_path(key))
	if packed == null:
		push_warning("House: 房间场景加载失败 " + _room_scene_path(key))
		return

	var room: Node2D = packed.instantiate()
	add_child(room)
	_current_room = room
	_current_room_key = key
	_connect_room_signals(room)

	if _player != null:
		_player.position = player_pos
		if _player.has_method("set_floor_y"):
			_player.call("set_floor_y", player_pos.y)
		_player.velocity.x = 0.0

	if not _modal_open:
		if _player != null and _player.has_method("set_input_enabled"):
			_player.call("set_input_enabled", true)
		if _player != null and _player.has_method("refresh_prompt"):
			_player.call("refresh_prompt")

	if _hud != null:
		if _hud.has_method("set_letter_count"):
			_hud.call("set_letter_count", GameState.remaining_letter_count(), 3)
		if _hud.has_method("set_prompt"):
			_hud.call("set_prompt", "")

	_on_room_entered(key)
	_tel_room_enter(key, via)


func _tel_room_enter(key: String, via: String) -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	if t != null and is_instance_valid(t):
		t.call("log_event", "room_enter", {"level": "abandoned_house", "room": key, "via": via})


# ── 首次进门旁白 ──────────────────────────────────────────────

func _on_room_entered(key: String) -> void:
	var narration_id: String = ""
	var first_enter: bool = false
	match key:
		"F1K":
			first_enter = not GameState.f1k_entered
			GameState.f1k_entered = true
			narration_id = "house_f1k_enter"
		"F2L":
			first_enter = not GameState.f2l_entered
			GameState.f2l_entered = true
			narration_id = "house_f2l_enter"
		"F2R":
			first_enter = not GameState.f2r_entered
			GameState.f2r_entered = true
			narration_id = "house_f2r_enter"
		"F3R":
			first_enter = not GameState.f3r_entered
			GameState.f3r_entered = true
			narration_id = "house_f3r_enter"
	if first_enter:
		GameState.notify_changed()
		if narration_id != "" and _hud != null and _hud.has_method("show_dialogue"):
			_hud.call("show_dialogue", narration_id)


# ── 统一契约方法 ──────────────────────────────────────────────

func switch_room(room_name: String, player_pos: Vector2, via: String = "door") -> void:
	if LevelManager.is_input_blocked():
		return
	var key := _normalize_key(room_name)
	if ROOM_NAMES.find(key) < 0:
		return
	LevelManager.transition_then(func(): _swap_room(key, player_pos, via))


func set_modal_open(open: bool) -> void:
	_modal_open = open
	LevelManager.set_timer_paused(open)
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", not open)
	if _hud != null:
		if open:
			_hud.call("set_prompt", "")
		else:
			_refresh_prompt()


func get_current_room() -> String:
	return _current_room_key


## 规范房间 key：去空白 / 转大写 / 去 "ROOM_" 前缀；命中新 key 直接返回，
## 否则按 LEGACY_ROOM_ALIASES 把旧单字母名（A..G，含旧存档残留）映射为新楼层式 key；未知值原样返回（调用方按 ROOM_NAMES 过滤，安全忽略不崩）。
func _normalize_key(raw: String) -> String:
	var s: String = raw.strip_edges().to_upper()
	if s.begins_with("ROOM_"):
		s = s.trim_prefix("ROOM_")
	if ROOM_NAMES.has(s):
		return s
	if LEGACY_ROOM_ALIASES.has(s):
		return String(LEGACY_ROOM_ALIASES[s])
	return s


# ── 交互 / 对话 / 交付时序 ─────────────────────────────────────

func _on_interacted(_object_id: String) -> void:
	_refresh_prompt()


func _on_dialogue_requested(dialogue_id: String) -> void:
	# 只有木盒放信 letter:letter_02 进入「关信 → house_after_letter → 结算」流程；
	# 其它 letter:xxx（如墙上的信 letter:house_wall_letter）只展示对白，不改 _phase、不触发评级。
	if dialogue_id == "letter:letter_02":
		_phase = FlowPhase.LETTER_OPEN
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", dialogue_id)
	else:
		if _phase == FlowPhase.LETTER_OPEN:
			_phase = FlowPhase.IDLE


func _on_hud_modal_changed(is_open: bool) -> void:
	if is_open:
		if _player != null and _player.has_method("set_input_enabled"):
			_player.call("set_input_enabled", false)
		return
	if _modal_open:
		return
	# 小游戏门的引子对白刚关掉：立刻弹出对应小游戏面板（维持模态，不先恢复输入）
	if _pending_puzzle != "":
		var kind: String = _pending_puzzle
		_pending_puzzle = ""
		if _open_puzzle(kind):
			return
		_puzzle_source = null
	# 面板关闭后必须恢复玩家输入，否则会卡死在原地
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", true)
	match _phase:
		FlowPhase.LETTER_OPEN:
			_phase = FlowPhase.IDLE
			if GameState.letter_2_delivered:
				_phase = FlowPhase.DELIVERED_LINE
				if _hud != null and _hud.has_method("show_dialogue"):
					_hud.call("show_dialogue", "house_after_letter")
				else:
					_phase = FlowPhase.DONE
					_show_rating()
		FlowPhase.DELIVERED_LINE:
			_phase = FlowPhase.DONE
			_show_rating()
		_:
			_phase = FlowPhase.IDLE
			_refresh_prompt()


func _on_state_changed() -> void:
	_refresh_prompt()


# ── 门锁小游戏面板（一笔画 / 数字华容道 / 5×5 扫雷）─────────────────

## 门放旧物后发来 puzzle_requested(kind)：记下来源门；对白已弹则等对白关掉（_on_hud_modal_changed）再开面板，否则立刻开。
func _on_puzzle_requested(kind: String, door: Node) -> void:
	if _active_puzzle != "" or not PUZZLE_SCRIPTS.has(kind):
		return
	_puzzle_source = door
	_pending_puzzle = kind
	var dialogue_open: bool = _hud != null and bool(_hud.get("_dialogue_active"))
	if not dialogue_open:
		var k: String = _pending_puzzle
		_pending_puzzle = ""
		if not _open_puzzle(k):
			_puzzle_source = null


func _ensure_puzzle_panel(kind: String) -> Node:
	if _puzzle_panels.has(kind):
		var cached = _puzzle_panels[kind]
		if cached != null and is_instance_valid(cached):
			return cached
	var script: Script = load(String(PUZZLE_SCRIPTS[kind])) as Script
	if script == null:
		push_warning("House: 小游戏面板脚本加载失败 %s" % kind)
		return null
	var panel: Node = script.new()
	panel.name = "Puzzle_" + kind
	add_child(panel)
	if panel.has_signal("solved") and not panel.is_connected("solved", _on_puzzle_solved):
		panel.connect("solved", _on_puzzle_solved)
	if panel.has_signal("canceled") and not panel.is_connected("canceled", _on_puzzle_canceled):
		panel.connect("canceled", _on_puzzle_canceled)
	_puzzle_panels[kind] = panel
	return panel


func _open_puzzle(kind: String) -> bool:
	if _active_puzzle != "":
		return false
	var panel: Node = _ensure_puzzle_panel(kind)
	if panel == null:
		return false
	_active_puzzle = kind
	if panel.has_method("open_puzzle"):
		panel.call("open_puzzle")
	set_modal_open(true)
	return true


## 当前是否有小游戏面板开着（冒烟/调试用）
func is_puzzle_open() -> bool:
	return _active_puzzle != ""


## 取小游戏面板节点（仅已实例化的；冒烟/截图用）
func get_puzzle_panel(kind: String) -> Node:
	if _puzzle_panels.has(kind):
		var p = _puzzle_panels[kind]
		if p != null and is_instance_valid(p):
			return p
	return null


## 小游戏过关：收起面板 → 回调来源门 on_puzzle_solved()（写 puzzle_flag + unlock_flag + 开锁音效 + 隐藏挂锁）→ 解除模态。
func _on_puzzle_solved() -> void:
	if _active_puzzle == "":
		return
	var kind: String = _active_puzzle
	var door: Node = _puzzle_source
	_active_puzzle = ""
	_puzzle_source = null
	_close_puzzle_panel(kind)
	if door != null and is_instance_valid(door) and door.has_method("on_puzzle_solved"):
		door.call("on_puzzle_solved")
	set_modal_open(false)


## 小游戏取消（「先不开了」/ Esc）：收起面板、保持锁着、解除模态；旧物不消耗，可再次点门重开。
func _on_puzzle_canceled() -> void:
	if _active_puzzle == "":
		return
	var kind: String = _active_puzzle
	_active_puzzle = ""
	_puzzle_source = null
	_close_puzzle_panel(kind)
	set_modal_open(false)


func _close_puzzle_panel(kind: String) -> void:
	if kind == "" or not _puzzle_panels.has(kind):
		return
	var p = _puzzle_panels[kind]
	if p != null and is_instance_valid(p) and p.has_method("close_puzzle"):
		p.call("close_puzzle")


# ── 结算评级 ──────────────────────────────────────────────────

func _show_rating() -> void:
	var hits: int = 0
	for key in HIDDEN_KEYS:
		if GameState.hidden_found.has(key):
			hits += 1
	var rating: String = LevelManager.compute_rating(HIDDEN_KEYS, HIDDEN_KEYS.size(), HOUSE_T_A, HOUSE_T_B)
	if _hud != null and _hud.has_method("show_result"):
		_hud.call("show_result", rating, LevelManager.elapsed_time, hits, HIDDEN_KEYS.size())
		if _hud.has_method("set_result_hint"):
			_hud.call("set_result_hint", StoryDB.get_ui("result_house_done"))
		_result_shown_at = Time.get_ticks_msec()
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", false)


func _input(event: InputEvent) -> void:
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


# ── 提示刷新 ──────────────────────────────────────────────────

func _refresh_prompt() -> void:
	if _modal_open:
		return
	if _player == null:
		return
	if _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")
		return
	var target = _player.get("_current_target")
	var text: String = ""
	if target != null and is_instance_valid(target) and target.has_method("get_prompt"):
		text = String(target.call("get_prompt"))
	if _hud != null and _hud.has_method("set_prompt"):
		_hud.call("set_prompt", text)

extends Node2D
## 住宅关控制器：A 客厅 → B 厨房 / C 二层走廊 → D/E 错房 / F 三层走廊 → G 陈晚房。
## 松耦合对接（缺件时 push_warning 优雅跳过）：
##   Player：节点名 "Player"，信号 prompt_changed(text)，方法 set_input_enabled(bool) / set_floor_y(y) / refresh_prompt()。
##   HUD：节点名 "HUD"，方法 set_prompt(text) / show_dialogue(id) / show_result(rating, time, hits, total) /
##        set_result_hint(text) / is_result_open() / dismiss_result()，信号 modal_changed(is_open)。
## 契约方法：switch_room / set_modal_open / get_current_room。

enum FlowPhase { IDLE, LETTER_OPEN, DELIVERED_LINE, DONE }

const HIDDEN_KEYS: Array = ["house_quilt", "house_ticket", "house_calendar", "house_passage", "house_diary_complete"]
const HOUSE_T_A: float = 240.0
const HOUSE_T_B: float = 420.0
const ROOM_NAMES: Array[String] = ["A", "B", "C", "D", "E", "F", "G"]
const HOUSE_DIR := "res://scenes/levels/abandoned_house/"
const DOOR_TEX_A := "res://assets/art/props/abandoned_house/door_room_a.png"
const DOOR_TEX_B := "res://assets/art/props/abandoned_house/door_room_b.png"
const DOOR_TEX_C := "res://assets/art/props/abandoned_house/door_room_c.png"
## 各房门 id → 门贴图（二层左/右、三层最里间各对应 a/b/c；出口、厨房、楼梯口复用 a 通用门）
const DOOR_TEX_BY_ID: Dictionary = {
	"door_room_2f_left": DOOR_TEX_A,
	"door_room_2f_left_out": DOOR_TEX_A,
	"door_room_2f_right": DOOR_TEX_B,
	"door_room_2f_right_out": DOOR_TEX_B,
	"door_room_3f": DOOR_TEX_C,
	"door_room_3f_out": DOOR_TEX_C,
}

var _player: Node = null
var _hud: Node = null
var _rooms: Dictionary = {}
var _current_room: String = "A"
var _modal_open: bool = false
var _phase: int = FlowPhase.IDLE
var _result_shown_at: int = 0
var _ending_started: bool = false

var _room_bg: Dictionary = {
	"A": Color(0.17, 0.15, 0.14),
	"B": Color(0.15, 0.16, 0.14),
	"C": Color(0.14, 0.14, 0.16),
	"D": Color(0.16, 0.14, 0.15),
	"E": Color(0.16, 0.14, 0.15),
	"F": Color(0.14, 0.14, 0.16),
	"G": Color(0.17, 0.15, 0.13),
}

var _entries: Dictionary = {
	"A": [
		{"path": "door_house_room.gd", "pos": Vector2(32, 280), "id": "door_house_exit",
			"door": {"prompt_id": "door_house_exit", "condition": "letter_2_delivered",
				"locked_dialogue_id": "house_exit_locked", "locked_prompt_id": "door_house_exit_locked",
				"action": "goto_lighthouse"}},
		{"path": "door_house_room.gd", "pos": Vector2(128, 280), "id": "door_kitchen_house",
			"door": {"prompt_id": "door_kitchen_house", "target_room": "B", "target_position": Vector2(100, 300)}},
		{"path": "item_calendar_house.gd", "pos": Vector2(86, 140), "id": "item_calendar_house"},
		{"path": "item_photo_1_group_house.gd", "pos": Vector2(270, 250), "id": "item_photo_1_group_house"},
		{"path": "container_drawer_living_house.gd", "pos": Vector2(300, 270), "id": "container_drawer_living_house"},
		{"path": "container_photo_frame_house.gd", "pos": Vector2(380, 140), "id": "container_photo_frame_house"},
		{"path": "device_candle_house.gd", "pos": Vector2(440, 262), "id": "device_candle_house"},
		{"path": "container_desk_drawer_house.gd", "pos": Vector2(540, 268), "id": "container_desk_drawer_house"},
		{"path": "item_diary_house.gd", "pos": Vector2(528, 250), "id": "item_diary_house", "prio": 1},
		{"path": "door_house_room.gd", "pos": Vector2(612, 280), "id": "door_stairs_1f_up",
			"door": {"prompt_id": "door_stairs_1f_up", "target_room": "C", "target_position": Vector2(100, 300)}},
	],
	"B": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_kitchen_back",
			"door": {"prompt_id": "door_kitchen_back", "target_room": "A", "target_position": Vector2(160, 300)}},
		{"path": "container_closet_kitchen_house.gd", "pos": Vector2(420, 260), "id": "container_closet_kitchen_house"},
		{"path": "door_passage_house.gd", "pos": Vector2(420, 260), "id": "door_passage_house"},
	],
	"C": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_stairs_2f_down",
			"door": {"prompt_id": "door_stairs_2f_down", "target_room": "A", "target_position": Vector2(580, 300)}},
		{"path": "door_house_room.gd", "pos": Vector2(180, 255), "id": "door_room_2f_left", "prio": 1,
			"door": {"prompt_id": "door_room_2f_left", "target_room": "D", "target_position": Vector2(100, 300)}},
		{"path": "item_ornament_2f_left_house.gd", "pos": Vector2(180, 210), "id": "item_ornament_2f_left_house",
			"extras": {"shape_offset": Vector2(64, 70), "interact_size": Vector2(56, 80)}},
		{"path": "item_photo_2_portrait_house.gd", "pos": Vector2(320, 250), "id": "item_photo_2_portrait_house"},
		{"path": "door_house_room.gd", "pos": Vector2(460, 255), "id": "door_room_2f_right", "prio": 1,
			"door": {"prompt_id": "door_room_2f_right", "target_room": "E", "target_position": Vector2(100, 300)}},
		{"path": "item_ornament_2f_right_house.gd", "pos": Vector2(460, 210), "id": "item_ornament_2f_right_house",
			"extras": {"shape_offset": Vector2(64, 70), "interact_size": Vector2(56, 80)}},
		{"path": "door_house_room.gd", "pos": Vector2(612, 280), "id": "door_stairs_2f_up",
			"door": {"prompt_id": "door_stairs_2f_up", "target_room": "F", "target_position": Vector2(100, 300)}},
	],
	"D": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_room_2f_left_out",
			"door": {"prompt_id": "door_room_2f_left_out", "target_room": "C", "target_position": Vector2(210, 300)}},
		{"path": "item_quilt_house.gd", "pos": Vector2(300, 250), "id": "item_quilt_house"},
	],
	"E": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_room_2f_right_out",
			"door": {"prompt_id": "door_room_2f_right_out", "target_room": "C", "target_position": Vector2(480, 300)}},
		{"path": "item_pillow_house.gd", "pos": Vector2(300, 245), "id": "item_pillow_house"},
	],
	"F": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_stairs_3f_down",
			"door": {"prompt_id": "door_stairs_3f_down", "target_room": "C", "target_position": Vector2(580, 300)}},
		{"path": "item_photo_3_sisters_house.gd", "pos": Vector2(140, 160), "id": "item_photo_3_sisters_house"},
		{"path": "door_house_room.gd", "pos": Vector2(480, 255), "id": "door_room_3f", "prio": 1,
			"door": {"prompt_id": "door_room_3f", "target_room": "G", "target_position": Vector2(100, 300),
				"enter_flag": "correct_room_found"}},
		{"path": "item_ornament_3f_house.gd", "pos": Vector2(480, 205), "id": "item_ornament_3f_house",
			"extras": {"shape_offset": Vector2(64, 70), "interact_size": Vector2(56, 80)}},
	],
	"G": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_room_3f_out",
			"door": {"prompt_id": "door_room_3f_out", "target_room": "F", "target_position": Vector2(500, 300)}},
		{"path": "container_wooden_box_house.gd", "pos": Vector2(404, 246), "id": "container_wooden_box_house"},
	],
}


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

	_build_rooms()
	_connect_signals()

	if _hud != null and _hud.has_method("set_letter_count"):
		_hud.call("set_letter_count", GameState.letters_taken.size(), 3)

	switch_room("A", Vector2(120, 300))
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", "house_intro")


# ── 房间与物件搭建 ──────────────────────────────────────────────

func _build_rooms() -> void:
	for room_name in ROOM_NAMES:
		var room := Node2D.new()
		room.name = room_name
		var bg := ColorRect.new()
		bg.offset_right = 640.0
		bg.offset_bottom = 360.0
		bg.color = _room_bg[room_name]
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		room.add_child(bg)
		var floor := ColorRect.new()
		floor.offset_top = 288.0
		floor.offset_right = 640.0
		floor.offset_bottom = 360.0
		floor.color = Color(0.24, 0.17, 0.12)
		floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		room.add_child(floor)
		add_child(room)
		_rooms[room_name] = room

		var entries: Array = _entries[room_name]
		for entry in entries:
			_spawn_entry(room, entry)

		if room_name == "C":
			var marker := Marker2D.new()
			marker.name = "passage_exit_house"
			marker.position = Vector2(80, 290)
			room.add_child(marker)


func _spawn_entry(room: Node2D, entry: Dictionary) -> void:
	var script: Script = load(HOUSE_DIR + String(entry["path"]))
	if script == null:
		push_warning("House: 脚本加载失败 %s" % String(entry["path"]))
		return
	var node: Node2D = script.new()
	node.position = entry["pos"]
	node.set("object_id", String(entry["id"]))
	if String(entry["path"]) == "door_house_room.gd":
		node.set("texture_path", DOOR_TEX_BY_ID.get(String(entry["id"]), DOOR_TEX_A))
	if entry.has("prio"):
		node.set("interact_priority", int(entry["prio"]))
	if entry.has("door"):
		var d: Dictionary = entry["door"]
		if d.has("prompt_id"):
			node.set("prompt_id", String(d["prompt_id"]))
		if d.has("locked_prompt_id"):
			node.set("locked_prompt_id", String(d["locked_prompt_id"]))
		if d.has("locked_dialogue_id"):
			node.set("locked_dialogue_id", String(d["locked_dialogue_id"]))
		if d.has("condition"):
			node.set("condition", String(d["condition"]))
		if d.has("target_room"):
			node.set("target_room", String(d["target_room"]))
		if d.has("target_position"):
			node.set("target_position", d["target_position"])
		if d.has("enter_flag"):
			node.set("enter_flag", String(d["enter_flag"]))
		if d.has("action"):
			node.set("action", String(d["action"]))
	if entry.has("extras"):
		var ex: Dictionary = entry["extras"]
		if ex.has("shape_offset"):
			node.set("shape_offset", ex["shape_offset"])
		if ex.has("interact_size"):
			node.set("interact_size", ex["interact_size"])
	room.add_child(node)


func _connect_signals() -> void:
	if _player != null and _hud != null and _player.has_signal("prompt_changed") and _hud.has_method("set_prompt"):
		_player.connect("prompt_changed", Callable(_hud, "set_prompt"))
	if _hud != null and _hud.has_signal("modal_changed"):
		_hud.connect("modal_changed", _on_hud_modal_changed)

	for node in get_tree().get_nodes_in_group("interactables"):
		if not is_ancestor_of(node):
			continue
		if node.has_signal("dialogue_requested"):
			node.connect("dialogue_requested", _on_dialogue_requested)
		if node.has_signal("interacted"):
			node.connect("interacted", _on_interacted)

	GameState.state_changed.connect(_on_state_changed)


# ── 统一契约方法 ──────────────────────────────────────────────

func switch_room(room_name: String, player_pos: Vector2) -> void:
	if not _rooms.has(room_name):
		return
	_current_room = room_name
	for name in _rooms:
		_rooms[name].visible = (name == room_name)
	if _player != null:
		_player.position = player_pos
		if _player.has_method("set_floor_y"):
			_player.call("set_floor_y", player_pos.y)
	if not _modal_open:
		if _player != null and _player.has_method("set_input_enabled"):
			_player.call("set_input_enabled", true)
		if _player != null and _player.has_method("refresh_prompt"):
			_player.call("refresh_prompt")
	if _hud != null and _hud.has_method("set_prompt"):
		_hud.call("set_prompt", "")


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
	return _current_room


# ── 交互 / 对话 / 交付时序 ─────────────────────────────────────

func _on_interacted(_object_id: String) -> void:
	_refresh_prompt()


func _on_dialogue_requested(dialogue_id: String) -> void:
	if dialogue_id.begins_with("letter:"):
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

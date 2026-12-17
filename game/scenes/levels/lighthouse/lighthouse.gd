extends Node2D
## 灯塔关控制器：L1 一层 → L2 灯室 → L3 塔顶；结局信箱演出后展示结算。
## 松耦合对接（缺件时 push_warning 优雅跳过）：
##   Player：节点名 "Player"，信号 prompt_changed(text)，方法 set_input_enabled(bool) /
##           set_floor_y(float) / refresh_prompt()。
##   HUD：节点名 "HUD"，方法 set_prompt(text) / show_dialogue(id) / show_result(...) /
##        set_result_hint(text) / is_result_open() / dismiss_result()，信号 modal_changed(is_open)。
## 契约方法：switch_room / set_modal_open / get_current_room；本节点加入组 "level_controller"。

const HIDDEN_KEYS: Array = ["lighthouse_notice", "lighthouse_telescope", "lighthouse_mailbox_early", "lighthouse_symbols"]
const RESULT_T_A: float = 180.0
const RESULT_T_B: float = 360.0

## 反光镜三格光斑停靠点（mirror_angle 1/2/3），坐标为光斑中心
const _SPOT_POSITIONS: Array[Vector2] = [
	Vector2(244, 140),
	Vector2(560, 250),
	Vector2(420, 262),
]
const _SPOT_SIZE: Vector2 = Vector2(32, 32)

const BG_TEXTURE_PATH := "res://assets/art/bg/lighthouse_bg.png"
const GROUND_TEXTURE_PATH := "res://assets/art/tiles/lighthouse/lighthouse_tileset.png"
const SPOT_TEXTURE_PATH := "res://assets/art/fx/light_spot.png"
const BEAM_TEXTURE_PATH := "res://assets/art/fx/lamp_beam.png"
const LAMP_OFF_TEXTURE_PATH := "res://assets/art/props/lighthouse/lamp_off.png"
const LAMP_ON_TEXTURE_PATH := "res://assets/art/props/lighthouse/lamp_on.png"

var _player: Node = null
var _hud: Node = null
var _current_room: String = "L1"

var _rooms: Dictionary = {}
var _light_spot: CanvasItem = null
var _lamp_beam: CanvasItem = null
var _lamp: Sprite2D = null

var _lamp_off_tex: Texture2D = null
var _lamp_on_tex: Texture2D = null

var _result_shown_at: int = 0
var _result_open: bool = false


func _ready() -> void:
	add_to_group("level_controller")

	_player = get_node_or_null("Player")
	_hud = get_node_or_null("HUD")

	# 直接以灯塔场景运行时，确保计时器处于运行状态（走 LevelManager.goto 时已是运行态）
	if not LevelManager.has_method("is_processing") or not LevelManager.is_processing():
		LevelManager.elapsed_time = 0.0
		LevelManager.timer_paused = false
		LevelManager.set_process(true)

	_lamp_off_tex = load(LAMP_OFF_TEXTURE_PATH)
	_lamp_on_tex = load(LAMP_ON_TEXTURE_PATH)

	_build_rooms()
	_connect_player()
	_connect_hud()
	_connect_interactables()

	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


# ── 房间与谜题物件搭建（代码创建，位置先于 add_child 设置）───────────

func _build_rooms() -> void:
	_make_room("L1")
	_make_room("L2")
	_make_room("L3")

	# L1 · 灯塔一层
	_add_puzzle("L1", "res://scenes/levels/lighthouse/device_oil_lamp_lighthouse.gd", Vector2(100, 200))
	_add_puzzle("L1", "res://scenes/levels/lighthouse/device_power_box_lighthouse.gd", Vector2(240, 240))
	_add_puzzle("L1", "res://scenes/levels/lighthouse/container_drawer_lighthouse.gd", Vector2(470, 272))
	_add_puzzle("L1", "res://scenes/levels/lighthouse/item_notice_lighthouse.gd", Vector2(560, 170))
	_add_puzzle("L1", "res://scenes/levels/lighthouse/door_tower_entrance_lighthouse.gd", Vector2(48, 280))
	_add_lamp_room_door("L1", Vector2(612, 280), "L2", Vector2(90, 300))

	# L2 · 灯室
	_add_puzzle("L2", "res://scenes/levels/lighthouse/item_painting_sun_lighthouse.gd", Vector2(200, 140))
	_add_puzzle("L2", "res://scenes/levels/lighthouse/item_painting_wave_lighthouse.gd", Vector2(244, 140))
	_add_puzzle("L2", "res://scenes/levels/lighthouse/item_painting_boat_lighthouse.gd", Vector2(288, 140))
	_add_puzzle("L2", "res://scenes/levels/lighthouse/device_mirror_lighthouse.gd", Vector2(300, 280))
	_add_puzzle("L2", "res://scenes/levels/lighthouse/item_duty_log_lighthouse.gd", Vector2(420, 262))
	_add_puzzle("L2", "res://scenes/levels/lighthouse/item_telescope_lighthouse.gd", Vector2(560, 250))
	_add_puzzle("L2", "res://scenes/levels/lighthouse/item_toolbox_lighthouse.gd", Vector2(500, 298))
	_add_puzzle("L2", "res://scenes/levels/lighthouse/device_weight_lift_lighthouse.gd", Vector2(546, 306))
	_add_puzzle("L2", "res://scenes/levels/lighthouse/door_top_deck_lighthouse.gd", Vector2(610, 240))
	_add_lamp_room_door("L2", Vector2(40, 280), "L1", Vector2(580, 300))

	# L3 · 塔顶平台
	_add_puzzle("L3", "res://scenes/levels/lighthouse/container_top_mailbox_lighthouse.gd", Vector2(320, 240))
	_add_puzzle("L3", "res://scenes/levels/lighthouse/door_top_deck_lighthouse.gd", Vector2(48, 280))

	var l2: Node2D = _rooms["L2"]

	# 动态光斑（L2 内纯视觉节点，随 mirror_angle 停靠）
	var spot_tex: Texture2D = load(SPOT_TEXTURE_PATH)
	if spot_tex != null:
		var spot := Sprite2D.new()
		spot.texture = spot_tex
		spot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spot.visible = false
		_light_spot = spot
		l2.add_child(spot)
	else:
		var spot := ColorRect.new()
		spot.size = _SPOT_SIZE
		spot.color = Color(1.0, 0.9, 0.5, 0.55)
		spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spot.visible = false
		_light_spot = spot
		l2.add_child(spot)

	# 塔灯光束占位视觉（L2 顶部，通电后可见）
	var beam_tex: Texture2D = load(BEAM_TEXTURE_PATH)
	if beam_tex != null:
		var beam := TextureRect.new()
		beam.position = Vector2(120, 0)
		beam.size = Vector2(400, 56)
		beam.texture = beam_tex
		beam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		beam.stretch_mode = TextureRect.STRETCH_SCALE
		beam.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		beam.modulate = Color(1.0, 0.85, 0.4, 0.28)
		beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beam.visible = false
		_lamp_beam = beam
		l2.add_child(beam)
	else:
		var beam := ColorRect.new()
		beam.position = Vector2(120, 0)
		beam.size = Vector2(400, 56)
		beam.color = Color(1.0, 0.85, 0.4, 0.28)
		beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beam.visible = false
		_lamp_beam = beam
		l2.add_child(beam)

	# L2 塔灯本体（通电切 lamp_on，否则 lamp_off）
	_lamp = Sprite2D.new()
	_lamp.texture = _lamp_off_tex
	_lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lamp.position = Vector2(320, 36)
	l2.add_child(_lamp)

	# 初始只显示 L1（出生点 90,300）
	for id in _rooms:
		_rooms[id].visible = (id == "L1")


func _make_room(room_id: String) -> void:
	var room := Node2D.new()
	room.name = room_id
	add_child(room)
	_rooms[room_id] = room

	var bg_tex: Texture2D = load(BG_TEXTURE_PATH)
	if bg_tex != null:
		var bg := TextureRect.new()
		bg.position = Vector2.ZERO
		bg.size = Vector2(640, 360)
		bg.texture = bg_tex
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		room.add_child(bg)
	else:
		var bg := ColorRect.new()
		bg.size = Vector2(640, 360)
		bg.color = Color(0.12, 0.13, 0.16, 1)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		room.add_child(bg)

	var ground_tex: Texture2D = load(GROUND_TEXTURE_PATH)
	if ground_tex != null:
		var ground := TextureRect.new()
		ground.position = Vector2(0, 300)
		ground.size = Vector2(640, 60)
		ground.texture = ground_tex
		ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ground.stretch_mode = TextureRect.STRETCH_SCALE
		ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		room.add_child(ground)
	else:
		var ground := ColorRect.new()
		ground.position = Vector2(0, 300)
		ground.size = Vector2(640, 60)
		ground.color = Color(0.25, 0.22, 0.18, 1)
		ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		room.add_child(ground)


func _add_puzzle(room_id: String, script_path: String, pos: Vector2) -> Node2D:
	var script = load(script_path)
	if script == null:
		push_warning("Lighthouse: 脚本加载失败 %s" % script_path)
		return null
	var node: Node2D = script.new()
	node.position = pos
	_rooms[room_id].add_child(node)
	return node


func _add_lamp_room_door(room_id: String, pos: Vector2, target: String, target_pos: Vector2) -> void:
	var script = load("res://scenes/levels/lighthouse/door_lamp_room_lighthouse.gd")
	if script == null:
		push_warning("Lighthouse: 灯室门脚本加载失败")
		return
	var node: Node2D = script.new()
	node.position = pos
	node.set("target_room", target)
	node.set("target_position", target_pos)
	_rooms[room_id].add_child(node)


# ── 节点连接 ──────────────────────────────────────────────────

func _connect_player() -> void:
	if _player == null:
		push_warning("Lighthouse: 缺少 Player 节点，玩家移动与提示刷新不可用")
		return
	if _hud != null and _player.has_signal("prompt_changed") and _hud.has_method("set_prompt"):
		_player.connect("prompt_changed", Callable(_hud, "set_prompt"))


func _connect_hud() -> void:
	if _hud == null:
		push_warning("Lighthouse: 缺少 HUD 节点，提示/对白/信件/评级面板不可用")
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
		if node.has_signal("ending_finished"):
			node.connect("ending_finished", _on_ending_finished)


# ── 统一契约方法 ──────────────────────────────────────────────

func switch_room(room_id: String, pos: Vector2) -> void:
	if not _rooms.has(room_id):
		push_warning("Lighthouse: 未知房间 '%s'" % room_id)
		return
	_current_room = room_id
	for id in _rooms:
		_rooms[id].visible = (id == room_id)
	if _player != null:
		_player.position = pos
		if _player.has_method("set_floor_y"):
			_player.call("set_floor_y", pos.y)
	_refresh_prompt()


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
	return _current_room


# ── 交互 / 对话时序 ────────────────────────────────────────────

func _on_interacted(_object_id: String) -> void:
	_sync_from_state()
	if _player != null and _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")


func _on_dialogue_requested(dialogue_id: String) -> void:
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", dialogue_id)
	else:
		push_warning("Lighthouse: HUD 不可用，无法显示 '%s'" % dialogue_id)


func _on_modal_changed(is_open: bool) -> void:
	if is_open:
		if _player != null and _player.has_method("set_input_enabled"):
			_player.call("set_input_enabled", false)
		return
	if not _result_open:
		# 面板关闭后必须恢复玩家输入，否则会卡死在原地
		if _player != null and _player.has_method("set_input_enabled"):
			_player.call("set_input_enabled", true)
		_refresh_prompt()


# ── 结局结算 ──────────────────────────────────────────────────

func _on_ending_finished() -> void:
	if _result_open:
		return
	_show_rating()


func _show_rating() -> void:
	var hits: int = 0
	for key in HIDDEN_KEYS:
		if GameState.hidden_found.has(key):
			hits += 1
	var rating: String = LevelManager.compute_rating(HIDDEN_KEYS, HIDDEN_KEYS.size(), RESULT_T_A, RESULT_T_B)
	if _hud != null and _hud.has_method("show_result"):
		_hud.call("show_result", rating, LevelManager.elapsed_time, hits, HIDDEN_KEYS.size())
		if _hud.has_method("set_result_hint"):
			_hud.call("set_result_hint", StoryDB.get_ui("result_lighthouse_done"))
		_result_shown_at = Time.get_ticks_msec()
		_result_open = true
	else:
		push_warning("Lighthouse: HUD 不可用，无法显示评级面板")
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", false)


func _input(event: InputEvent) -> void:
	# 结算面板不阻塞进程：按交互键关闭面板，留在当前房间继续
	if _hud == null or not _result_open:
		return
	if not _hud.has_method("is_result_open") or not bool(_hud.call("is_result_open")):
		return
	if not event.is_action_pressed("interact"):
		return
	if Time.get_ticks_msec() - _result_shown_at <= 400:
		return
	if _hud.has_method("dismiss_result"):
		_hud.call("dismiss_result")
	_result_open = false
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", true)
	_refresh_prompt()
	get_viewport().set_input_as_handled()


# ── 状态同步（光斑 / 灯束视觉 + 提示刷新）────────────────────────

func _sync_from_state() -> void:
	var powered := GameState.lighthouse_powered

	if _light_spot != null:
		_light_spot.visible = powered and GameState.mirror_angle >= 1
		var idx: int = clampi(GameState.mirror_angle, 1, _SPOT_POSITIONS.size()) - 1
		var center: Vector2 = _SPOT_POSITIONS[idx]
		var spot_size := _SPOT_SIZE
		if _light_spot is Sprite2D and (_light_spot as Sprite2D).texture != null:
			spot_size = (_light_spot as Sprite2D).texture.get_size()
		_light_spot.position = center - spot_size * 0.5

	if _lamp_beam != null:
		_lamp_beam.visible = powered
		var beam_color := Color(1.0, 0.85, 0.4, 0.28) if powered else Color(0.2, 0.2, 0.22, 0.15)
		if _lamp_beam is TextureRect:
			(_lamp_beam as TextureRect).modulate = beam_color
		elif _lamp_beam is ColorRect:
			(_lamp_beam as ColorRect).color = beam_color

	if _lamp != null:
		_lamp.texture = _lamp_on_tex if powered else _lamp_off_tex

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

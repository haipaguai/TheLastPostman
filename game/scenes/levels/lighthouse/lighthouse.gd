extends Node2D
## 灯塔关控制器：L1 一层 → L2 灯室 → L3 塔顶；结局信箱演出后展示结算。
## 楼层为三个独立 .tscn（rooms/lighthouse_l1~l3.tscn），控制器一次只实例化一层；
## 楼层切换走 LevelManager.transition_then 黑屏转场。
## 松耦合对接（缺件时 push_warning 优雅跳过）：
##   Player：节点名 "Player"，信号 prompt_changed(text)，方法 set_input_enabled(bool) /
##           set_floor_y(float) / refresh_prompt()。
##   HUD：节点名 "HUD"，方法 set_prompt(text) / show_dialogue(id) / show_result(...) /
##        set_result_hint(text) / is_result_open() / dismiss_result()，信号 modal_changed(is_open)。
## 契约方法：switch_room / set_modal_open / get_current_room；本节点加入组 "level_controller"。

const HIDDEN_KEYS: Array = ["lighthouse_notice", "lighthouse_telescope", "lighthouse_mailbox_early", "lighthouse_symbols"]
const RESULT_T_A: float = 180.0
const RESULT_T_B: float = 360.0
## 角色相对灯塔背景的比例：L1 木门高约 120px（略小于住宅门），在建议区间内取 1.5×（可见身高约 72px ≈ 门高 60%），
## 与住宅 1.6× 保持相近的「角色/门」比例，全灯塔 3 层统一。
const LIGHTHOUSE_PLAYER_SCALE: float = 1.5

## 反光镜三格光斑停靠点（mirror_angle 1/2/3），坐标为光斑中心
const _SPOT_POSITIONS: Array[Vector2] = [
	Vector2(244, 140),
	Vector2(560, 250),
	Vector2(420, 262),
]
const _SPOT_SIZE: Vector2 = Vector2(32, 32)

const ROOM_SCENES: Dictionary = {
	"L1": "res://scenes/levels/lighthouse/rooms/lighthouse_l1.tscn",
	"L2": "res://scenes/levels/lighthouse/rooms/lighthouse_l2.tscn",
	"L3": "res://scenes/levels/lighthouse/rooms/lighthouse_l3.tscn",
}

const SPOT_TEXTURE_PATH := "res://assets/art/fx/light_spot.png"
const BEAM_TEXTURE_PATH := "res://assets/art/fx/lamp_beam.png"
const LAMP_OFF_TEXTURE_PATH := "res://assets/art/props/lighthouse/lamp_off.png"
const LAMP_ON_TEXTURE_PATH := "res://assets/art/props/lighthouse/lamp_on.png"

var _player: Node = null
var _hud: Node = null
var _current_room: String = "L1"

var _room: Node2D = null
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

	# 角色比例适配灯塔背景，并保证放大后仍绘制在楼层道具之上
	if _player != null:
		_player.set("z_index", 10)
		if _player.has_method("set_body_scale"):
			_player.call("set_body_scale", LIGHTHOUSE_PLAYER_SCALE)
		# 角色放大后半宽 = 16*scale，收窄可行走范围，保证走到两端时身体不出 640 画面
		var half_w: float = 16.0 * LIGHTHOUSE_PLAYER_SCALE
		if "min_x" in _player:
			_player.set("min_x", half_w)
		if "max_x" in _player:
			_player.set("max_x", 640.0 - half_w)

	_connect_player()
	_connect_hud()

	# 初始层 L1 直接实例化，不走转场
	_swap_room("L1", Vector2(90, 300))

	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


# ── 楼层实例化与切换 ──────────────────────────────────────────

func switch_room(room_name: String, pos: Vector2) -> void:
	# 转场期间防重入：玩家/HUD 控件也已由 is_input_blocked 失效
	if LevelManager.is_input_blocked():
		return
	var key := _normalize(room_name)
	if not ROOM_SCENES.has(key):
		push_warning("Lighthouse: 未知房间 '%s'" % room_name)
		return
	if key == _current_room:
		return
	LevelManager.transition_then(func(): _swap_room(key, pos))


func _swap_room(key: String, pos: Vector2) -> void:
	# 释放旧层实例（旧层交互物随 free 自动断开信号）
	if _room != null and is_instance_valid(_room):
		_room.free()
	_room = null
	_light_spot = null
	_lamp_beam = null
	_lamp = null

	var packed: PackedScene = load(ROOM_SCENES[key])
	if packed == null:
		push_warning("Lighthouse: 楼层场景加载失败 %s" % ROOM_SCENES[key])
		return
	_room = packed.instantiate()
	add_child(_room)
	_current_room = key

	# L2 视觉停靠点（光斑 / 光束 / 塔灯本体）挂在当前层实例上
	_attach_fx(key)

	if _player != null:
		_player.position = pos
		if _player.has_method("set_floor_y"):
			_player.call("set_floor_y", pos.y)
		if "velocity" in _player:
			_player.velocity.x = 0.0

	_connect_interactables()
	_refresh_letter_count()
	_sync_from_state()
	_refresh_prompt()


func _attach_fx(key: String) -> void:
	if key != "L2" or _room == null:
		return

	# 动态光斑（L2 内纯视觉节点，随 mirror_angle 停靠）
	var spot_tex: Texture2D = load(SPOT_TEXTURE_PATH)
	if spot_tex != null:
		var spot := Sprite2D.new()
		spot.texture = spot_tex
		spot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spot.visible = false
		_light_spot = spot
		_room.add_child(spot)
	else:
		var spot := ColorRect.new()
		spot.size = _SPOT_SIZE
		spot.color = Color(1.0, 0.9, 0.5, 0.55)
		spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spot.visible = false
		_light_spot = spot
		_room.add_child(spot)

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
		_room.add_child(beam)
	else:
		var beam := ColorRect.new()
		beam.position = Vector2(120, 0)
		beam.size = Vector2(400, 56)
		beam.color = Color(1.0, 0.85, 0.4, 0.28)
		beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beam.visible = false
		_lamp_beam = beam
		_room.add_child(beam)

	# L2 塔灯本体（通电切 lamp_on，否则 lamp_off）
	_lamp = Sprite2D.new()
	_lamp.texture = _lamp_off_tex
	_lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lamp.position = Vector2(320, 36)
	_room.add_child(_lamp)


## 兼容 "L1" / "L2" / "L3" / "lighthouse_l1" 等写法
func _normalize(room_name: String) -> String:
	var k := room_name.strip_edges().to_upper()
	k = k.trim_prefix("LIGHTHOUSE_")
	if k.begins_with("L") and k.length() == 2 and k[1].is_valid_int():
		return "L" + k[1]
	return k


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
	if _room == null:
		return
	for node in get_tree().get_nodes_in_group("interactables"):
		if not _room.is_ancestor_of(node):
			continue
		if node.has_signal("interacted"):
			node.connect("interacted", _on_interacted)
		if node.has_signal("dialogue_requested"):
			node.connect("dialogue_requested", _on_dialogue_requested)
		if node.has_signal("ending_finished"):
			node.connect("ending_finished", _on_ending_finished)


# ── 统一契约方法 ──────────────────────────────────────────────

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

func _refresh_letter_count() -> void:
	if _hud != null and _hud.has_method("set_letter_count"):
		_hud.call("set_letter_count", GameState.letters_taken.size(), 3)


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

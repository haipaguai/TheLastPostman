extends Node2D
## 灯塔关控制器：L1 值班间 → L2 灯室 → L3 塔顶；结局信箱演出后切入「尾章」场景（片尾结算在尾章里）。
## 楼层为三个独立 .tscn（rooms/lighthouse_l1~l3.tscn），控制器一次只实例化一层；
## 楼层切换走 LevelManager.transition_then 黑屏转场。
## 重构稿 v1 流程（状态全在 GameState）：
##   L1：布告板《交班条》/ 海图 1386 → 四位滚轮锁开值班小间取灯油；抽屉拿火柴；窗边隐藏点；
##       上楼口软门禁（火柴 + 灯油没带齐只给提示，不切房间 —— 楼上无下行梯，防卡死）。
##   L2：灯座三步（添油 → 点芯 → 转透镜四格：画①海 → 画②船 → 画③岸 → 值班台）；
##       值班日志折角 → 控制器在对话关闭后弹 letter_03 信纸；灯油罐标志物（箱角空罐）；
##       上塔顶木梯 = 象棋残局门禁（未解 → 开残局面板；已解但没拿到信 → 提示不切房间；都满足 → L3）。
##   L3：塔顶信箱投信 → 结局演出「都送到了。」→ LevelManager.enter_epilogue() 进尾章；旗杆隐藏点。
## 松耦合对接（缺件时 push_warning 优雅跳过）：
##   Player：节点名 "Player"，信号 prompt_changed(text)，方法 set_input_enabled(bool) /
##           set_floor_y(float) / refresh_prompt()。
##   HUD：节点名 "HUD"，方法 set_prompt(text) / show_dialogue(id) / show_letter(id)，
##       信号 modal_changed(is_open)。
##   LighthouseLock：节点名 "LighthouseLock"（lighthouse_digit_lock.tscn），方法 open_lock() / close_lock()，
##        信号 unlocked / canceled（值班小间滚轮锁，CODE 1386）。
##   ChessPanel：节点名 "ChessPanel"（lighthouse_chess_panel.tscn），方法 open_board() / close_board()，
##        信号 solved / canceled（L2 木梯前象棋残局门禁）。
## 契约方法：switch_room / set_modal_open / get_current_room；本节点加入组 "level_controller"。

## 角色相对灯塔背景的比例：与森林关角色一致（1.8×，可见身高约 86px），全灯塔 3 层统一。
const LIGHTHOUSE_PLAYER_SCALE: float = 1.8

## 透镜四格光斑停靠点（lens_turns 1/2/3/4），坐标为光斑中心：画①海 → 画②船 → 画③岸 → 值班台（木箱顶日志）
const _SPOT_POSITIONS: Array[Vector2] = [
	Vector2(223, 209),
	Vector2(269, 206),
	Vector2(309, 217),
	Vector2(416, 262),
]
const _SPOT_SIZE: Vector2 = Vector2(32, 32)

const ROOM_SCENES: Dictionary = {
	"L1": "res://scenes/levels/lighthouse/rooms/lighthouse_l1.tscn",
	"L2": "res://scenes/levels/lighthouse/rooms/lighthouse_l2.tscn",
	"L3": "res://scenes/levels/lighthouse/rooms/lighthouse_l3.tscn",
}

const SPOT_TEXTURE_PATH := "res://assets/art/fx/light_spot.png"
const BEAM_TEXTURE_PATH := "res://assets/art/fx/lamp_beam.png"
const GLOW_TEXTURE_PATH := "res://assets/art/fx/lens_glow.png"
const UNLOCK_SFX_PATH := "res://assets/audio/sfx/drawer_lock_unlock.wav"
## L2 大透镜中心（叠 lens_glow.png 用；背景实测 + 美术合成微调）
const LENS_GLOW_CENTER: Vector2 = Vector2(320, 75)
const LENS_GLOW_ALPHA: float = 0.92

var _player: Node = null
var _hud: Node = null
var _lock_ui: CanvasLayer = null
var _chess_ui: CanvasLayer = null
var _current_room: String = "L1"

var _room: Node2D = null
var _light_spot: CanvasItem = null
var _lamp_beam: CanvasItem = null
var _lens_glow: Sprite2D = null

var _lock_open: bool = false
var _chess_open: bool = false
## 值班日志掀开折角后：对话关闭时再弹的信件 id
var _pending_letter: String = ""
var _last_turns: int = 0
var _glow_time: float = 0.0

## 结局演出结束、已交给 LevelManager.enter_epilogue() 切尾章（之后不再恢复玩家输入）
var _ending_started: bool = false


func _ready() -> void:
	add_to_group("level_controller")

	_player = get_node_or_null("Player")
	_hud = get_node_or_null("HUD")
	_lock_ui = get_node_or_null("LighthouseLock")
	_chess_ui = get_node_or_null("ChessPanel")

	# 直接以灯塔场景运行时，确保计时器处于运行状态（走 LevelManager.goto 时已是运行态）
	if not LevelManager.has_method("is_processing") or not LevelManager.is_processing():
		LevelManager.elapsed_time = 0.0
		LevelManager.timer_paused = false
		LevelManager.set_process(true)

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
	_connect_lock_ui()
	_connect_chess_ui()

	# 初始层 L1 直接实例化，不走转场
	_swap_room("L1", Vector2(90, 300), LevelManager.get_room_via_for_init())

	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()

	# 开场独白（原挂在已弃用的塔门脚本上，改由控制器进入 L1 时直接播）
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", "lighthouse_intro")


# ── 楼层实例化与切换 ──────────────────────────────────────────

func switch_room(room_name: String, pos: Vector2, via: String = "door") -> void:
	# 转场期间防重入：玩家/HUD 控件也已由 is_input_blocked 失效
	if LevelManager.is_input_blocked():
		return
	var key := _normalize(room_name)
	if not ROOM_SCENES.has(key):
		push_warning("Lighthouse: 未知房间 '%s'" % room_name)
		return
	if key == _current_room:
		return
	LevelManager.transition_then(func(): _swap_room(key, pos, via))


func _tel_room_enter(key: String, via: String) -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	if t != null and is_instance_valid(t):
		t.call("log_event", "room_enter", {"level": "lighthouse", "room": key, "via": via})


func _swap_room(key: String, pos: Vector2, via: String = "door") -> void:
	# 释放旧层实例（旧层交互物随 free 自动断开信号）
	if _room != null and is_instance_valid(_room):
		_room.free()
	_room = null
	_light_spot = null
	_lamp_beam = null
	_lens_glow = null
	_pending_letter = ""
	_glow_time = 0.0

	var packed: PackedScene = load(ROOM_SCENES[key])
	if packed == null:
		push_warning("Lighthouse: 楼层场景加载失败 %s" % ROOM_SCENES[key])
		return
	_room = packed.instantiate()
	add_child(_room)
	_current_room = key

	# L2 视觉停靠点（透镜光晕 / 光束 / 光斑）挂在当前层实例上
	_attach_fx(key)
	_last_turns = clampi(GameState.lens_turns, 0, _SPOT_POSITIONS.size())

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
	_tel_room_enter(key, via)


func _attach_fx(key: String) -> void:
	if key != "L2" or _room == null:
		return

	# 透镜暖光晕（灯亮时出现，_process 里做呼吸）
	if ResourceLoader.exists(GLOW_TEXTURE_PATH):
		var glow_tex: Texture2D = load(GLOW_TEXTURE_PATH)
		if glow_tex != null:
			var glow := Sprite2D.new()
			glow.texture = glow_tex
			glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			glow.centered = false
			glow.position = LENS_GLOW_CENTER - glow_tex.get_size() * 0.5
			glow.modulate = Color(1.0, 1.0, 1.0, LENS_GLOW_ALPHA)
			glow.visible = false
			_lens_glow = glow
			_room.add_child(glow)

	# 动态光斑（L2 内纯视觉节点，随 lens_turns 停靠四站）
	var spot_tex: Texture2D = load(SPOT_TEXTURE_PATH) if ResourceLoader.exists(SPOT_TEXTURE_PATH) else null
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

	# 塔灯光束占位视觉（L2 顶部，灯亮后可见）
	var beam_tex: Texture2D = load(BEAM_TEXTURE_PATH) if ResourceLoader.exists(BEAM_TEXTURE_PATH) else null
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


func _connect_lock_ui() -> void:
	if _lock_ui == null:
		push_warning("Lighthouse: 缺少 LighthouseLock 节点，值班小间滚轮锁界面不可用")
		return
	if _lock_ui.has_signal("unlocked"):
		_lock_ui.connect("unlocked", _on_lock_unlocked)
	if _lock_ui.has_signal("canceled"):
		_lock_ui.connect("canceled", _on_lock_canceled)


func _connect_chess_ui() -> void:
	if _chess_ui == null:
		push_warning("Lighthouse: 缺少 ChessPanel 节点，L2 木梯前象棋残局门禁不可用")
		return
	if _chess_ui.has_signal("solved"):
		_chess_ui.connect("solved", _on_chess_solved)
	if _chess_ui.has_signal("canceled"):
		_chess_ui.connect("canceled", _on_chess_canceled)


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
		if node.has_signal("lock_requested"):
			node.connect("lock_requested", _on_lock_requested)
		if node.has_signal("chess_requested"):
			node.connect("chess_requested", _on_chess_requested)


# ── L2 木梯前象棋残局门禁 ──────────────────────────────────────

func _on_chess_requested() -> void:
	if _chess_open or _chess_ui == null:
		return
	if GameState.lighthouse_chess_solved:
		return
	_chess_open = true
	_chess_ui.call("open_board")
	set_modal_open(true)


func _on_chess_canceled() -> void:
	if not _chess_open:
		return
	_chess_open = false
	_chess_ui.call("close_board")
	set_modal_open(false)


func _on_chess_solved() -> void:
	if not _chess_open:
		return
	_chess_open = false
	_chess_ui.call("close_board")
	# 解开残局 → 木梯放行（状态先落，提示/门禁随后即时生效）
	GameState.lighthouse_chess_solved = true
	GameState.notify_changed()
	_play_unlock_sfx()
	set_modal_open(false)
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", "lighthouse_chess_solved_lines")
	_refresh_prompt()


# ── 值班小间四位滚轮锁（1386）──────────────────────────────────

func _on_lock_requested() -> void:
	if _lock_open or _lock_ui == null:
		return
	if GameState.lighthouse_closet_open:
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
	# 开锁即得灯油：lighthouse_closet_open + has_lighthouse_oil
	GameState.open_lighthouse_closet()
	_play_unlock_sfx()
	set_modal_open(false)
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", "lighthouse_closet_open_lines")
	_refresh_prompt()


func _play_unlock_sfx() -> void:
	if not ResourceLoader.exists(UNLOCK_SFX_PATH):
		return
	var stream: AudioStream = load(UNLOCK_SFX_PATH) as AudioStream
	if stream == null:
		return
	var sfx := AudioStreamPlayer.new()
	sfx.stream = stream
	# 挂到当前场景：换房释放门节点后声音不中断；场景为空时挂自身兜底
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = self
	parent.add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()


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
		_deferred_refresh_prompt()


func get_current_room() -> String:
	return _current_room


# ── 交互 / 对话时序 ────────────────────────────────────────────

func _on_interacted(_object_id: String) -> void:
	_sync_from_state()
	if _player != null and _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")


func _on_dialogue_requested(dialogue_id: String) -> void:
	# 值班日志掀开折角的独白看完后弹 letter_03 信纸（等对话关闭再弹，见 _on_modal_changed）
	if dialogue_id == "lighthouse_log_fold_lines":
		_pending_letter = "letter_03"
	if _hud != null and _hud.has_method("show_dialogue"):
		_hud.call("show_dialogue", dialogue_id)
	else:
		push_warning("Lighthouse: HUD 不可用，无法显示 '%s'" % dialogue_id)


func _on_modal_changed(is_open: bool) -> void:
	if is_open:
		if _player != null and _player.has_method("set_input_enabled"):
			_player.call("set_input_enabled", false)
		return
	if _ending_started:
		return
	# 折角独白结束 → 弹信纸（show_letter 会再次发 modal_changed(true) 锁住输入）
	if not _pending_letter.is_empty():
		var letter_id := _pending_letter
		_pending_letter = ""
		if _hud != null and _hud.has_method("show_letter"):
			_hud.call("show_letter", letter_id)
		elif _hud != null and _hud.has_method("show_dialogue"):
			_hud.call("show_dialogue", "letter:" + letter_id)
		return
	# 面板关闭后必须恢复玩家输入，否则会卡死在原地
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", true)
	_refresh_prompt()
	# 关闭面板的同一帧里交互区重叠列表可能尚未刷新：等一个物理帧再选一次目标
	_deferred_refresh_prompt()


# ── 结局 → 尾章 ────────────────────────────────────────────────

func _on_ending_finished() -> void:
	# 信箱演出（闪回 →「都送到了。」）结束：不再弹结算面板，整段交给独立尾章场景
	#（两张插画 + 极简字幕 + 片尾结算 + 返回主菜单），由 LevelManager.enter_epilogue() 黑屏切入。
	if _ending_started:
		return
	_ending_started = true
	_pending_letter = ""
	if _player != null and _player.has_method("set_input_enabled"):
		_player.call("set_input_enabled", false)
	if _hud != null and _hud.has_method("set_prompt"):
		_hud.call("set_prompt", "")
	LevelManager.enter_epilogue()


# ── 状态同步（光斑四站 / 透镜光晕 / 灯束视觉 + 画作闪亮 + 提示刷新）──

func _sync_from_state() -> void:
	var turns: int = clampi(GameState.lens_turns, 0, _SPOT_POSITIONS.size())
	var powered := GameState.lighthouse_powered

	if _light_spot != null:
		_light_spot.visible = turns >= 1
		if turns >= 1:
			var center: Vector2 = _SPOT_POSITIONS[turns - 1]
			# Sprite2D 默认 centered=true（position 即中心）；ColorRect 左上角对齐需回退半尺寸
			if _light_spot is Sprite2D:
				_light_spot.position = center
			else:
				_light_spot.position = center - _SPOT_SIZE * 0.5

	if _lamp_beam != null:
		_lamp_beam.visible = powered
		var beam_color := Color(1.0, 0.85, 0.4, 0.28) if powered else Color(0.2, 0.2, 0.22, 0.15)
		if _lamp_beam is TextureRect:
			(_lamp_beam as TextureRect).modulate = beam_color
		elif _lamp_beam is ColorRect:
			(_lamp_beam as ColorRect).color = beam_color

	if _lens_glow != null:
		_lens_glow.visible = powered
		if powered:
			_lens_glow.modulate = Color(1.0, 1.0, 1.0, LENS_GLOW_ALPHA)

	# 透镜刚转过一格（1..3 站）：对应那幅画短暂变亮
	if turns > _last_turns and turns <= 3:
		_flash_painting(turns - 1)
	_last_turns = turns

	if _player != null and _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")


func _process(delta: float) -> void:
	if _lens_glow == null or not is_instance_valid(_lens_glow) or not _lens_glow.visible:
		return
	_glow_time += delta
	var a: float = LENS_GLOW_ALPHA * (0.80 + 0.20 * sin(_glow_time * 2.4))
	_lens_glow.modulate = Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0))


## 光斑落到某幅画上时，在画框处叠一层短暂暖光（约 1.25s 淡出）
func _flash_painting(idx: int) -> void:
	if _room == null or idx < 0 or idx >= 3:
		return
	var pos: Vector2 = _SPOT_POSITIONS[idx]
	var flash: CanvasItem
	var tex: Texture2D = load(SPOT_TEXTURE_PATH) if ResourceLoader.exists(SPOT_TEXTURE_PATH) else null
	if tex != null:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.scale = Vector2(3.4, 3.4)
		sp.position = pos
		sp.modulate = Color(1.0, 0.9, 0.58, 0.85)
		flash = sp
	else:
		var cr := ColorRect.new()
		cr.size = Vector2(56, 56)
		cr.position = pos - Vector2(28, 28)
		cr.color = Color(1.0, 0.9, 0.58, 0.9)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cr.modulate = Color(1, 1, 1, 0.5)
		flash = cr
	_room.add_child(flash)
	var tw: Tween = create_tween()
	tw.tween_property(flash, "modulate", Color(1.0, 0.9, 0.58, 0.0), 1.25)
	tw.tween_callback(flash.queue_free)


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


## 等一个物理帧后重新选目标并刷新提示（关闭面板/信件后的兜底，避免同帧重叠区未刷新导致提示为空）
func _deferred_refresh_prompt() -> void:
	await get_tree().physics_frame
	if not is_inside_tree() or _player == null:
		return
	if _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")
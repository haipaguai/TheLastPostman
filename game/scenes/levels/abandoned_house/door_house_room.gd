extends Interactable
## door_house_room：住宅通用门脚本（房间切换 / 出口跳灯塔）。
## 条件不满足时锁门：弹出 locked 对白；条件满足后切换房间。
## 另支持新主线门锁："" 无锁 / "item" 旧物锁 / "family" 认人锁。
## item 锁的两种开门方式：
##   puzzle_kind == ""：放入旧物即开锁（老流程：_unlock_now + place_dialogue_id）；
##   puzzle_kind != ""：放入旧物后不直接开锁——先弹 place_dialogue_id 引子对白，再发 puzzle_requested(kind)，
##     由关卡控制器弹出对应小游戏面板（one_stroke / slide_ticket / minesweeper）；过关后控制器回调
##     on_puzzle_solved()：写 puzzle_flag（f1k/f2l/f2r_puzzle_done）+ _unlock_now()（unlock_flag=true + 开锁音效 + 隐藏挂锁）。
##     取消/关闭面板则保持锁着，旧物不消耗，可再次交互重开面板。
## 状态只读写 GameState；文案只走 StoryDB。

signal puzzle_requested(kind: String)

@export var prompt_id: String = ""
@export var locked_prompt_id: String = ""
@export var locked_dialogue_id: String = ""
@export var condition: String = ""
@export var target_room: String = ""
@export var target_position: Vector2 = Vector2(100, 300)
@export var enter_flag: String = ""
@export var action: String = "switch"
@export var interact_size: Vector2 = Vector2(56, 80)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 64)
@export var visual_color: Color = Color(0.45, 0.3, 0.18)
@export var texture_path: String = "res://assets/art/props/abandoned_house/door_room_a.png"
## 纯视觉层偏移/缩放：只挪 Sprite2D 外观，交互判定（InteractArea）位置与尺寸不变。
@export var visual_offset: Vector2 = Vector2.ZERO
@export var visual_scale: Vector2 = Vector2.ONE
## false = 不生成门扇贴图，只保留交互判定（用于直接嵌在背景美术里的楼梯口等热区）。
@export var show_visual: bool = true
## 透视门洞（可选）：visual_quad 为门扇主体四角（场景坐标 TL,TR,BR,BL），visual_uv_rect 为贴图内
## 门扇主体 bbox（像素，右/下开区间）。非空时改用 Polygon2D 按 UV 透视贴合，忽略 visual_offset / visual_scale。
@export var visual_quad: PackedVector2Array = PackedVector2Array()
@export var visual_uv_rect: Rect2 = Rect2()

## 新主线门锁："" 无锁；"item" 旧物锁（持有 item_flag 对应旧物即放入开门）；"family" 认人锁（F1K/F2L/F2R 三间都进过才开）
@export var lock_kind: String = ""
@export var unlock_flag: String = ""        # 开锁后置 true 的 GameState 布尔字段（f1k_unlocked / f2l_unlocked / f2r_unlocked / correct_room_found）
@export var item_flag: String = ""          # item 锁需要的旧物字段（has_match / has_ticket / has_pillow）
@export var lock_prompt_id: String = ""    # 锁着时提示（「门锁着」）
@export var place_prompt_id: String = ""  # 持有旧物、未开锁时提示（「把火柴盒放到门前」）
@export var lock_dialogue_id: String = "" # 锁着时交互弹出的对白（门锁着 / 刻字）
@export var place_dialogue_id: String = "" # 放旧物后弹出的对白（有 puzzle_kind 时作小游戏引子对白）
## 门锁小游戏：非空时 item 锁放入旧物后不直接开锁，改弹小游戏面板（"one_stroke" / "slide_ticket" / "minesweeper"）
@export var puzzle_kind: String = ""
## 小游戏通过后置 true 的 GameState 布尔字段（f1k_puzzle_done / f2l_puzzle_done / f2r_puzzle_done）
@export var puzzle_flag: String = ""
## 门锁贴图（锁着时显示在门上的小挂锁，开锁后隐藏）
@export var lock_visual: bool = false
@export var lock_texture_path: String = "res://assets/art/props/abandoned_house/door_lock.png"
@export var lock_offset: Vector2 = Vector2.ZERO
@export var lock_scale: Vector2 = Vector2(1.5, 1.5)
const UNLOCK_SFX: String = "res://assets/audio/sfx/drawer_lock_unlock.wav"
var _lock_sprite: Sprite2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "door_house_room"
	if interact_type.is_empty():
		interact_type = "door"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	if _find_child_of_type(self, "CollisionShape2D") == null:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = interact_size
		cs.shape = rect
		cs.position = shape_offset
		add_child(cs)
	if show_visual and not _has_visual():
		_ensure_visual()
	if lock_visual:
		_setup_lock_visual()


func _condition_met() -> bool:
	if condition.is_empty():
		return true
	if condition == "letter_2_delivered":
		return GameState.letter_2_delivered
	var value: Variant = GameState.get(condition)
	return value != null and bool(value)


func _lock_unlocked() -> bool:
	if lock_kind.is_empty():
		return true
	if unlock_flag.is_empty():
		return false
	var value: Variant = GameState.get(unlock_flag)
	return value != null and bool(value)


func _has_lock_item() -> bool:
	if item_flag.is_empty():
		return false
	var value: Variant = GameState.get(item_flag)
	return value != null and bool(value)


func _lock_blocking() -> bool:
	# 当前是否处于「锁着、不能进」状态
	if lock_kind.is_empty():
		return false
	if lock_kind == "item":
		return not _lock_unlocked()
	if lock_kind == "family":
		return not _lock_unlocked() and not GameState.house_family_met()
	return false


func get_prompt() -> String:
	if not _condition_met():
		# 条件不满足（如出口门 letter_2_delivered）优先返回 locked_prompt_id
		if not locked_prompt_id.is_empty():
			return StoryDB.get_prompt(locked_prompt_id)
	elif lock_kind == "item" and not _lock_unlocked():
		if _has_lock_item():
			# 持有旧物、未开锁：提示放入门前（空则回退锁着提示）
			if not place_prompt_id.is_empty():
				return StoryDB.get_prompt(place_prompt_id)
			return StoryDB.get_prompt(lock_prompt_id)
		return StoryDB.get_prompt(lock_prompt_id)
	elif lock_kind == "family" and _lock_blocking():
		return StoryDB.get_prompt(lock_prompt_id)
	return StoryDB.get_prompt(prompt_id)


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not _condition_met():
		if locked_dialogue_id != "":
			dialogue_requested.emit(locked_dialogue_id)
		return
	if lock_kind == "item" and not _lock_unlocked():
		if not _has_lock_item():
			if lock_dialogue_id != "":
				dialogue_requested.emit(lock_dialogue_id)
			return
		if not puzzle_kind.is_empty():
			# 小游戏门：先弹引子对白，再请求控制器弹面板；此时不开锁（等 on_puzzle_solved 回调）
			if not place_dialogue_id.is_empty():
				dialogue_requested.emit(place_dialogue_id)
			puzzle_requested.emit(puzzle_kind)
			return
		_unlock_now()
		if place_dialogue_id != "":
			dialogue_requested.emit(place_dialogue_id)
		return
	if lock_kind == "family" and not _lock_unlocked():
		if not GameState.house_family_met():
			if lock_dialogue_id != "":
				dialogue_requested.emit(lock_dialogue_id)
			return
		_unlock_now()
		# 认人锁：推门即开锁进房，下面继续走正常切房（enter_flag 不再需要）
	if enter_flag != "":
		GameState.set(enter_flag, true)
		GameState.notify_changed()
	if action == "goto_lighthouse":
		LevelManager.transit_to_level("lighthouse")
		return
	var controller := get_tree().get_first_node_in_group("level_controller")
	if controller != null and controller.has_method("switch_room"):
		controller.call("switch_room", target_room, target_position)


## 小游戏通过（由关卡控制器在面板 solved 后回调）：写谜题完成标记 + 开锁（unlock_flag=true、开锁音效、隐藏挂锁）。
## 返回是否本次真正开锁。
func on_puzzle_solved() -> bool:
	if lock_kind != "item" or _lock_unlocked():
		return false
	if not puzzle_flag.is_empty():
		GameState.set(puzzle_flag, true)
	_unlock_now()
	return true


func _unlock_now() -> void:
	if unlock_flag != "":
		GameState.set(unlock_flag, true)
		GameState.notify_changed()
	_play_unlock_sfx()
	_refresh_lock_visual()


func _play_unlock_sfx() -> void:
	var stream: AudioStream = load(UNLOCK_SFX) as AudioStream
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	# 挂到当前场景：换房释放门节点后声音不中断；场景为空时挂自身兜底
	var parent := get_tree().current_scene
	if parent == null:
		parent = self
	parent.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _refresh_lock_visual() -> void:
	if _lock_sprite != null:
		_lock_sprite.visible = _lock_blocking()


func _setup_lock_visual() -> void:
	var tex: Texture2D = load(lock_texture_path)
	if tex != null:
		_lock_sprite = Sprite2D.new()
		_lock_sprite.name = "Lock"
		_lock_sprite.texture = tex
		_lock_sprite.centered = true
		_lock_sprite.texture_filter = 1
		_lock_sprite.position = lock_offset
		_lock_sprite.scale = lock_scale
		add_child(_lock_sprite)
		if not GameState.state_changed.is_connected(_refresh_lock_visual):
			GameState.state_changed.connect(_refresh_lock_visual)
	_refresh_lock_visual()


func _ensure_visual() -> void:
	if texture_path != "":
		var tex: Texture2D = load(texture_path)
		if tex != null:
			# 透视贴合：门扇主体四角 → 背景门洞四边形（局部坐标 = 场景坐标 - 节点位置）
			if visual_quad.size() == 4 and visual_uv_rect.size.x > 0.0 and visual_uv_rect.size.y > 0.0:
				var poly := Polygon2D.new()
				poly.texture = tex
				poly.texture_filter = 1
				poly.polygon = PackedVector2Array([
					visual_quad[0] - position, visual_quad[1] - position,
					visual_quad[2] - position, visual_quad[3] - position,
				])
				var u0: float = visual_uv_rect.position.x
				var v0: float = visual_uv_rect.position.y
				var u1: float = visual_uv_rect.end.x
				var v1: float = visual_uv_rect.end.y
				poly.uv = PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])
				add_child(poly)
				return
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.centered = true
			sp.texture_filter = 1
			sp.position = visual_offset
			sp.scale = visual_scale
			add_child(sp)
			return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5 + visual_offset
	cr.size = visual_size * visual_scale
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect or c is Polygon2D:
			return true
	return false


func _find_child_of_type(node: Node, type_name: String):
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

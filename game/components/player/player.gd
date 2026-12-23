extends CharacterBody2D

@export var speed: float = 120.0
@export var min_x: float = 24.0
@export var max_x: float = 616.0
@export var input_enabled: bool = true
## 行走动画每帧时长（秒）
@export var walk_frame_time: float = 0.11

signal prompt_changed(text: String)

@onready var interact_area: Area2D = $InteractArea
@onready var _sprite: Sprite2D = $Visual

# 贴图 5 列 × 2 行：上排 row=0 朝左，下排 row=1 朝右；每排第 0 格待机，1~4 格行走
const SHEET_COLS: int = 5
const ROW_LEFT: int = 0
const ROW_RIGHT: int = 1
## 背面视角贴图（5 列 × 1 行，每帧 32×48：第 0 格待机、1~4 格行走）；用于爬上屋顶后背对镜头补漏
const TEX_BACK_PATH: String = "res://assets/art/characters/player/player_back_sheet.png"

var _current_target: Area2D = null
var _initial_y: float = 0.0
var _facing_right: bool = true
var _anim_time: float = 0.0
## 角色相对场景背景的整体比例（由关卡控制器设置；只缩放 Visual 与 InteractArea）
var body_scale: float = 1.0
## 背面视角开关（屋顶修漏）：切到背面贴图，不随左右移动翻转
var _back_view: bool = false
## 水平移动锁（森林关爬梯/屋顶阶段）：只屏蔽左右移动输入，交互/提示/待机动画保持正常
var _horizontal_locked: bool = false
var _normal_tex: Texture2D = null
var _back_tex: Texture2D = null


func _ready() -> void:
	_initial_y = position.y
	_normal_tex = _sprite.texture if _sprite != null else null
	if ResourceLoader.exists(TEX_BACK_PATH):
		_back_tex = load(TEX_BACK_PATH) as Texture2D
	_apply_body_scale()
	_update_sprite(true)


## 背面视角：传 true 时使用 player_back_sheet.png（5×1 背面帧），false 恢复原左右朝向贴图。
func set_back_view(on: bool) -> void:
	if _back_view == on:
		return
	if on and _back_tex == null:
		push_warning("Player: 缺少背面贴图 %s，退回原贴图" % TEX_BACK_PATH)
		return
	_back_view = on
	if _sprite != null:
		if on:
			_sprite.texture = _back_tex
			_sprite.vframes = 1
			_sprite.hframes = SHEET_COLS
		else:
			if _normal_tex != null:
				_sprite.texture = _normal_tex
			_sprite.hframes = SHEET_COLS
			_sprite.vframes = 2
		_sprite.flip_h = false
		_sprite.frame = 0
	_update_sprite(true)


func is_back_view() -> bool:
	return _back_view


## 直接设置朝向（切段落点用：从右侧返回 A 段时朝左）
func set_facing_right(v: bool) -> void:
	_facing_right = v
	_update_sprite(true)


## 水平移动锁：锁定时忽略左右输入（速度归零、停在原地、保持待机帧与当前朝向），
## 但不影响交互键/提示/背面视角；解锁定后恢复正常左右移动。
func set_horizontal_locked(locked: bool) -> void:
	if _horizontal_locked == locked:
		return
	_horizontal_locked = locked
	if locked:
		velocity.x = 0.0
		_anim_time = 0.0
		_update_sprite(true)


func is_horizontal_locked() -> bool:
	return _horizontal_locked


## 给角色设置整体比例：只缩放 Visual 与 InteractArea，不动 Player 节点本身（相机/坐标/边界不受影响）。
## 脚底始终锚定在原地面线（player.y + 32）：放大时身体向上长高，不悬空也不下陷。
func set_body_scale(s: float) -> void:
	body_scale = clampf(s, 0.25, 4.0)
	_apply_body_scale()


func get_body_scale() -> float:
	return body_scale


func _apply_body_scale() -> void:
	if _sprite != null:
		_sprite.scale = Vector2(body_scale, body_scale)
		# sprite 单帧 32×48 居中：半高 24*body_scale；原地面线为脚底 y+32（scale=1 时 Visual.y=+8）
		_sprite.position.y = 32.0 - 24.0 * body_scale
	if interact_area != null:
		interact_area.scale = Vector2(body_scale, body_scale)


func _can_control() -> bool:
	return input_enabled and not LevelManager.is_input_blocked()


func _physics_process(delta: float) -> void:
	if _can_control():
		var axis: float = 0.0
		if not _horizontal_locked:
			axis = Input.get_axis("move_left", "move_right")
		velocity.x = axis * speed
		if absf(axis) > 0.01:
			_facing_right = axis > 0.0
			_anim_time += delta
	else:
		velocity.x = 0.0

	move_and_slide()

	position.x = clamp(position.x, min_x, max_x)
	position.y = _initial_y

	_update_sprite(false)

	if _can_control():
		_update_target()
	else:
		_clear_target()


func _update_sprite(force: bool) -> void:
	if _sprite == null:
		return
	var moving: bool = input_enabled and not _horizontal_locked and absf(velocity.x) > 1.0
	if _back_view:
		# 背面表只有 1 行：0 待机，1~4 行走；不翻转
		var col_b: int = 0
		if moving:
			col_b = 1 + int(_anim_time / maxf(walk_frame_time, 0.01)) % 4
		else:
			_anim_time = 0.0
		_sprite.flip_h = false
		if force or _sprite.frame != col_b:
			_sprite.frame = col_b
		return
	var row: int = ROW_RIGHT if _facing_right else ROW_LEFT
	var col: int = 0
	if moving:
		col = 1 + int(_anim_time / maxf(walk_frame_time, 0.01)) % 4
	else:
		_anim_time = 0.0
	var target: int = row * SHEET_COLS + col
	if force or _sprite.frame != target:
		_sprite.frame = target


func _update_target() -> void:
	var best: Area2D = null
	var best_dist: float = INF
	var best_prio: int = -999999
	for area in interact_area.get_overlapping_areas():
		if not _is_valid_target(area):
			continue
		var prio: int = 0
		if area.has_method("get_interact_priority"):
			prio = int(area.call("get_interact_priority"))
		var dist: float = global_position.distance_squared_to(area.global_position)
		if prio > best_prio or (prio == best_prio and dist < best_dist):
			best_prio = prio
			best_dist = dist
			best = area

	if best != _current_target:
		_current_target = best
		if _current_target != null and is_instance_valid(_current_target):
			prompt_changed.emit(_current_target.get_prompt())
		else:
			prompt_changed.emit("")


func _clear_target() -> void:
	if _current_target != null:
		_current_target = null
		prompt_changed.emit("")


func _is_valid_target(area) -> bool:
	if area == null or not is_instance_valid(area) or not area.is_inside_tree():
		return false
	if not (area is Interactable):
		return false
	# 注意：visible 只是节点自身开关；隐藏房间/隐藏父节点下的交互物必须用 is_visible_in_tree() 排除，
	# 否则住宅/灯塔多房间并存时，未激活房间的同坐标交互物会被错误选中（如 B 厨房后门误触发 F 走廊楼梯门）。
	if not area.is_visible_in_tree():
		return false
	if not area.monitorable:
		return false
	if not area.can_interact():
		return false
	return true


func _guarded() -> bool:
	return input_enabled and not LevelManager.is_input_blocked()


func _unhandled_input(event: InputEvent) -> void:
	if not _guarded():
		return
	if not event.is_action_pressed("interact"):
		return
	if _current_target == null or not is_instance_valid(_current_target):
		return
	if not _is_valid_target(_current_target):
		return
	# 交互可能触发切场景（如出口门），节点会立刻离树，先取 viewport 防 null
	var vp: Viewport = get_viewport()
	_current_target.interact()
	if vp != null and is_instance_valid(vp):
		vp.set_input_as_handled()


## 供 HUD 交互按钮（鼠标/触屏）调用：触发当前目标交互
func trigger_interact() -> bool:
	if not _guarded():
		return false
	if _current_target == null or not is_instance_valid(_current_target):
		return false
	if not _is_valid_target(_current_target):
		return false
	var vp: Viewport = get_viewport()
	_current_target.interact()
	if vp != null and is_instance_valid(vp):
		vp.set_input_as_handled()
	return true


## 玩家是否在 obj 的交互可达范围内（基于现有 InteractArea 的物理重叠 + 宽松包围盒兜底）
func _is_within_reach(obj: Area2D) -> bool:
	if interact_area != null and interact_area.get_overlapping_areas().has(obj):
		return true
	# InteractArea 碰撞矩形：相对玩家 x∈[-56,0], y∈[-56,0]；给 obj 半个身位容差（随 body_scale 等比放宽）
	var s: float = body_scale
	var d: Vector2 = obj.global_position - global_position
	return d.x >= -88.0 * s and d.x <= 40.0 * s and d.y >= -88.0 * s and d.y <= 40.0 * s


## 鼠标/触屏直接点击场景物件：玩家在交互范围内时触发该物件 interact
func try_interact_at(world_pos: Vector2, click_radius: float = 30.0) -> bool:
	if not _guarded():
		return false
	var best: Area2D = null
	var best_dist: float = INF
	for n in get_tree().get_nodes_in_group("interactables"):
		if not (n is Area2D):
			continue
		var area: Area2D = n
		if not _is_valid_target(area):
			continue
		if not _is_within_reach(area):
			continue
		var dist: float = area.global_position.distance_to(world_pos)
		# 物件碰撞体半宽/半径（若无则用默认 16）
		var r: float = click_radius
		for c in area.get_children():
			if c is CollisionShape2D and (c as CollisionShape2D).shape is RectangleShape2D:
				var sz: Vector2 = ((c as CollisionShape2D).shape as RectangleShape2D).size
				r = maxf(click_radius, maxf(sz.x, sz.y) * 0.5 + 6.0)
				break
		if dist <= r and dist < best_dist:
			best_dist = dist
			best = area
	if best == null:
		_tel_click("click_miss", {})
		return false
	_current_target = best
	var hit_id: String = ""
	if "object_id" in best:
		hit_id = String(best.get("object_id"))
	_tel_click("click_hit", {"object_id": hit_id})
	if best.has_method("get_prompt"):
		prompt_changed.emit(String(best.call("get_prompt")))
	var vp: Viewport = get_viewport()
	best.interact()
	if vp != null and is_instance_valid(vp):
		vp.set_input_as_handled()
	return true


func _tel_click(event: String, data: Dictionary) -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	if t != null and is_instance_valid(t):
		t.call("log_event", event, data)


func set_input_enabled(b: bool) -> void:
	input_enabled = b
	if not b:
		velocity.x = 0.0
		_anim_time = 0.0
		_update_sprite(false)
		_clear_target()


## 房间/楼层切换时同步角色所在“地面高度”，避免被 _initial_y 拉回旧位置
func set_floor_y(y: float) -> void:
	_initial_y = y
	position.y = y


## 刷新当前目标提示（状态变化后由关卡控制器调用）
func refresh_prompt() -> void:
	if _current_target != null and is_instance_valid(_current_target) and _is_valid_target(_current_target):
		prompt_changed.emit(_current_target.get_prompt())
		return
	_update_target()
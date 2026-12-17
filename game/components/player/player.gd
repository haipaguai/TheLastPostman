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

var _current_target: Area2D = null
var _initial_y: float = 0.0
var _facing_right: bool = true
var _anim_time: float = 0.0


func _ready() -> void:
	_initial_y = position.y
	_update_sprite(true)


func _physics_process(delta: float) -> void:
	if input_enabled:
		var axis: float = Input.get_axis("move_left", "move_right")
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

	if input_enabled:
		_update_target()
	else:
		_clear_target()


func _update_sprite(force: bool) -> void:
	if _sprite == null:
		return
	var moving: bool = input_enabled and absf(velocity.x) > 1.0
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


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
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
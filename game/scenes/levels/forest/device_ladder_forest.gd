extends Interactable
## device_ladder_forest：秀兰屋旁的旧木梯，两个节点共用同一脚本（export role 区分）：
##   role="bottom"：未发现时隐藏；木板拨开荒草后，梯子横倒在草丛里（lying 姿态，found_pos，草层压在上方遮掩）；
##                  交互「扶起木梯」→ 扶起并斜靠到屋檐漏水一侧（upright 姿态，placed_pos，梯顶搭在右侧屋面上、朝向右侧屋顶漏点）；
##                  已靠好时提示「爬上梯子」（交互即上屋顶，梯子本身不可行走）。
##   role="top"：梯子靠好且角色在屋顶（forest_on_roof）时出现在屋檐边，提示「顺着梯子下去」。
## 状态只读 GameState；爬梯/下梯的坐标、背面视角、屋顶固定站位与镜头由 forest.gd 统一处理。

signal climb_requested
signal descend_requested

@export var role: String = "bottom"
@export var found_pos: Vector2 = Vector2(548, 298)
@export var placed_pos: Vector2 = Vector2(470, 300)

## 倒伏姿态（横躺在草丛里，梯顶朝右）
const LYING_ROT_DEG: float = 90.0
const LYING_SCALE: Vector2 = Vector2(1.0, 1.0)
const LYING_VISUAL_POS: Vector2 = Vector2(0.0, -8.0)
const LYING_SHAPE_SIZE: Vector2 = Vector2(112.0, 34.0)
const LYING_SHAPE_POS: Vector2 = Vector2(0.0, -8.0)

## 立起靠檐姿态：水平翻转后梯顶朝左（朝屋顶漏水一侧）并向左倾 17°，顶部正好搭在右侧屋面边缘
const UPRIGHT_ROT_DEG: float = -17.0
const UPRIGHT_SCALE: Vector2 = Vector2(1.0, 1.34)
const UPRIGHT_VISUAL_POS: Vector2 = Vector2(-16.0, -72.3)
const UPRIGHT_SHAPE_SIZE: Vector2 = Vector2(34.0, 150.0)
const UPRIGHT_SHAPE_POS: Vector2 = Vector2(0.0, -76.0)

@onready var _visual: Sprite2D = get_node_or_null("Visual")
@onready var _shape_node: CollisionShape2D = get_node_or_null("Shape")


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_ladder_forest" if role == "bottom" else "device_ladder_forest_top"
	if interact_type.is_empty():
		interact_type = "device"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if role == "top":
		if not (GameState.forest_ladder_placed and GameState.forest_on_roof):
			return ""
		return StoryDB.get_prompt("device_ladder_forest_down")
	if not GameState.forest_ladder_found:
		return ""
	if not GameState.forest_ladder_placed:
		return StoryDB.get_prompt("device_ladder_forest_place")
	if GameState.forest_on_roof:
		return ""
	return StoryDB.get_prompt("device_ladder_forest_climb")


func can_interact() -> bool:
	if role == "top":
		return GameState.forest_ladder_placed and GameState.forest_on_roof
	return GameState.forest_ladder_found and not GameState.forest_on_roof


func _do_interact() -> void:
	if role == "top":
		descend_requested.emit()
		return
	if not GameState.forest_ladder_placed:
		# 主角自己把倒伏的梯子扶起来并靠到屋檐
		GameState.place_forest_ladder()
		dialogue_requested.emit("forest_ladder_place")
		return
	climb_requested.emit()


func _sync_from_state() -> void:
	if role == "top":
		var on := GameState.forest_ladder_placed and GameState.forest_on_roof
		visible = on
		monitorable = on
		return
	var found := GameState.forest_ladder_found
	visible = found
	monitorable = found
	if found:
		var placed := GameState.forest_ladder_placed
		position = placed_pos if placed else found_pos
		_apply_pose(placed)


func _apply_pose(placed: bool) -> void:
	if _visual != null:
		if placed:
			_visual.flip_h = true
			_visual.rotation_degrees = UPRIGHT_ROT_DEG
			_visual.scale = UPRIGHT_SCALE
			_visual.position = UPRIGHT_VISUAL_POS
		else:
			_visual.flip_h = false
			_visual.rotation_degrees = LYING_ROT_DEG
			_visual.scale = LYING_SCALE
			_visual.position = LYING_VISUAL_POS
	if _shape_node != null:
		if _shape_node.shape is RectangleShape2D:
			var rect: RectangleShape2D = _shape_node.shape
			rect.size = UPRIGHT_SHAPE_SIZE if placed else LYING_SHAPE_SIZE
		_shape_node.position = UPRIGHT_SHAPE_POS if placed else LYING_SHAPE_POS
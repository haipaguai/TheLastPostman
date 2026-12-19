extends Interactable
## device_ladder_forest：秀兰屋旁的旧木梯，两个节点共用同一脚本（export role 区分）：
##   role="bottom"：未发现时隐藏；拨开草丛后出现在墙根（found_pos），提示「把梯子靠到屋檐」；
##                  靠好后移到屋檐下（placed_pos），地面提示「爬上梯子」。
##   role="top"：梯子靠好且角色在屋顶（forest_on_roof）时出现在屋檐边，提示「顺着梯子下去」。
## 状态只读 GameState；爬梯/下梯/靠梯的坐标与镜头由 forest.gd 统一处理。

signal climb_requested
signal descend_requested

@export var role: String = "bottom"
@export var found_pos: Vector2 = Vector2(556, 300)
@export var placed_pos: Vector2 = Vector2(508, 300)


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
		position = placed_pos if GameState.forest_ladder_placed else found_pos
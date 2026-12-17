extends Interactable
## door_top_deck：L2 最右吊梯口（door，主线 #13 收尾），同一脚本在 L3 塔顶左侧作为"下楼"返回门。
## 方向由 level_controller.get_current_room() 判断：L3 → 下楼回 L2；L2 → 上塔顶（需 weight_on）。
## 契约：节点不存状态，状态只读写 GameState.weight_on；文案只走 StoryDB。

@export var interact_size: Vector2 = Vector2(64, 96)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 64)
@export var visual_color: Color = Color(0.5, 0.45, 0.35)

var _visual_color_locked: Color = Color(0.38, 0.35, 0.28)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "door_top_deck"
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
	if not _has_visual():
		var cr := ColorRect.new()
		cr.color = visual_color
		cr.position = -visual_size * 0.5
		cr.size = visual_size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cr)
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func _current_room() -> String:
	var c := get_tree().get_first_node_in_group("level_controller")
	if c != null and c.has_method("get_current_room"):
		return String(c.call("get_current_room"))
	return "L2"


func get_prompt() -> String:
	if _current_room() == "L3":
		return StoryDB.get_prompt("door_top_deck_down")
	return StoryDB.get_prompt("door_top_deck")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	var controller := get_tree().get_first_node_in_group("level_controller")
	if _current_room() == "L3":
		if controller != null and controller.has_method("switch_room"):
			controller.call("switch_room", "L2", Vector2(580, 300))
		return
	if not GameState.weight_on:
		dialogue_requested.emit("lighthouse_top_deck_locked")
		return
	if controller != null and controller.has_method("switch_room"):
		controller.call("switch_room", "L3", Vector2(90, 300))


func _on_state_changed() -> void:
	var on := GameState.weight_on
	for c in get_children():
		if c is ColorRect:
			c.color = visual_color if on else _visual_color_locked


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

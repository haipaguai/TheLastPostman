extends Interactable
## item_window_lighthouse：L1 窗边「看窗外」（item，隐藏点 lighthouse_window，替代不可达的信箱提前开点）。
## 读写 GameState.hidden_found（trigger_hidden("lighthouse_window")）；无贴图（背景已画窗），只保留碰撞热区；文案只走 StoryDB。

@export var interact_size: Vector2 = Vector2(30, 110)
@export var shape_offset: Vector2 = Vector2(0, 55)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_window_lighthouse"
	if interact_type.is_empty():
		interact_type = "item"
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
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	return StoryDB.get_prompt("item_window_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.trigger_hidden("lighthouse_window"):
		dialogue_requested.emit("lighthouse_window_lines")
	else:
		dialogue_requested.emit("lighthouse_window_again_lines")


func _on_state_changed() -> void:
	monitorable = true


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

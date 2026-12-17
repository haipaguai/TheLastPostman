extends Interactable
## door_passage_house：B 厨房壁橱后的暗门（door），与壁橱同位置 (420,260)。
## 仅在 GameState.house_passage_open 后出现且可交互；交互后由控制器切到 C 二楼走廊 (80,290)。
## 状态只读写 GameState；文案只走 StoryDB。

@export var interact_size: Vector2 = Vector2(40, 56)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(40, 56)
@export var visual_color: Color = Color(0.08, 0.08, 0.09)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "door_passage_house"
	if interact_type.is_empty():
		interact_type = "door"
	# 比壁橱优先：默认优先级设为 1
	if interact_priority == 0:
		interact_priority = 1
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


func get_prompt() -> String:
	if not GameState.house_passage_open:
		return ""
	return StoryDB.get_prompt("door_passage_house")


func can_interact() -> bool:
	return GameState.house_passage_open


func _do_interact() -> void:
	if not GameState.house_passage_open:
		return
	var controller := get_tree().get_first_node_in_group("level_controller")
	if controller != null and controller.has_method("switch_room"):
		controller.call("switch_room", "C", Vector2(80, 290))


func _on_state_changed() -> void:
	var open := GameState.house_passage_open
	visible = open
	if is_inside_tree():
		set_deferred("monitorable", open)
	else:
		monitorable = open


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false


func _find_child_of_type(node: Node, type_name: String):
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

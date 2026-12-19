extends Interactable
## door_passage_house：F1K 厨房壁橱后的暗门（door），与壁橱同位置 (420,260)。
## 仅在 GameState.house_passage_open 后出现且可交互；交互后由控制器切到 F2 二楼走廊 (80,290)。
## 状态只读写 GameState；文案只走 StoryDB。

@export var interact_size: Vector2 = Vector2(40, 56)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(40, 56)
@export var visual_color: Color = Color(0.08, 0.08, 0.09)
@export var texture_path: String = "res://assets/art/props/abandoned_house/closet_passage_open.png"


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
		_ensure_visual()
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
		controller.call("switch_room", "F2", Vector2(80, 290))


func _on_state_changed() -> void:
	var open := GameState.house_passage_open
	visible = open
	if is_inside_tree():
		set_deferred("monitorable", open)
	else:
		monitorable = open


func _ensure_visual() -> void:
	if texture_path != "":
		var tex: Texture2D = load(texture_path)
		if tex != null:
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.centered = true
			sp.texture_filter = 1
			add_child(sp)
			return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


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

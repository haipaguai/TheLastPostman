extends Interactable
## door_tower_entrance_lighthouse：L1 塔门（door）。首次交互播放开场独白，不切房。
## 契约：节点不存状态（仅记录独白是否已播的展示标记）；文案只走 StoryDB。

@export var interact_size: Vector2 = Vector2(64, 96)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(40, 72)
@export var visual_color: Color = Color(0.35, 0.3, 0.25)

var _intro_played: bool = false


func _ready() -> void:
	if object_id.is_empty():
		object_id = "door_tower_entrance_lighthouse"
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


func get_prompt() -> String:
	return StoryDB.get_prompt("door_tower_entrance_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not _intro_played:
		_intro_played = true
		dialogue_requested.emit("lighthouse_intro")


func _on_state_changed() -> void:
	monitorable = true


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

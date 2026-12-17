extends Interactable
## item_ornament_2f_right_house：二楼走廊右门上方的红绳小铜镜（item）。
## 契约见 CONTRACT.md §4：extends Interactable，文案只走 StoryDB，节点不存状态。
## #17 三扇门前挂饰：铜镜晃一晃但没有声音，镜子不会响。可重复拨。

@export var interact_size: Vector2 = Vector2(48, 80)
@export var shape_offset: Vector2 = Vector2(0, 70)
@export var visual_size: Vector2 = Vector2(16, 24)
@export var visual_color: Color = Color(0.72, 0.62, 0.42)
@export var texture_path: String = "res://assets/art/props/abandoned_house/ornament_mirror.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_ornament_2f_right_house"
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
	if not _has_visual():
		_ensure_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	return StoryDB.get_prompt("item_ornament_2f_right_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	dialogue_requested.emit("house_ornament_mirror_lines")


func _on_state_changed() -> void:
	pass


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

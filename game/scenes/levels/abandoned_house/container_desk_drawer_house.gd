extends Interactable
## container_desk_drawer_house：客厅写字台右侧抽屉（container，H2 主线）。
## 契约：节点不存状态，状态读写 GameState.diary_found；文案只走 StoryDB。
## 首次交互取出被雨水泡糊的日记页（线索 house_diary_wet）；再交互提示抽屉已空。

@export var interact_size: Vector2 = Vector2(32, 24)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 24)
@export var visual_color: Color = Color(0.5, 0.38, 0.26)
@export var texture_path: String = "res://assets/art/props/abandoned_house/counter_drawer_small.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_desk_drawer_house"
	if interact_type.is_empty():
		interact_type = "container"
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
	if not GameState.diary_found:
		return StoryDB.get_prompt("container_desk_drawer_house")
	return StoryDB.get_prompt("container_desk_drawer_house_empty")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.diary_found:
		GameState.diary_found = true
		GameState.add_clue("house_diary_wet")
		dialogue_requested.emit("house_diary_found")
		_on_state_changed()
	else:
		dialogue_requested.emit("house_drawer_empty")


func _on_state_changed() -> void:
	monitorable = true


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

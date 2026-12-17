extends Interactable
## container_stove_forest：秀兰屋外的灶台（container，隐藏点 forest_stove）。
## 契约：节点不存状态，状态读写 GameState；文案只走 StoryDB。
## 首次交互记一次 hidden_found["forest_stove"]；交付前后对白不同；可重复交互重听。

@export var interact_size: Vector2 = Vector2(32, 32)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 32)
@export var visual_color: Color = Color(0.4, 0.34, 0.3)
## 隐藏点被发现后灶面略亮（可选视觉反馈）
@export var visual_color_found: Color = Color(0.45, 0.39, 0.35)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_stove_forest"
	if interact_type.is_empty():
		interact_type = "container"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	if _find_collision_shape() == null:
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
	return StoryDB.get_prompt("container_stove_forest")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.hidden_found.has("forest_stove"):
		GameState.trigger_hidden("forest_stove")
	if GameState.letter_1_delivered:
		dialogue_requested.emit("forest_stove_after")
	else:
		dialogue_requested.emit("forest_stove_before")
	_on_state_changed()


func _on_state_changed() -> void:
	# 隐藏点保持可交互（可重听）；记录后视觉略亮。
	var found := GameState.hidden_found.has("forest_stove")
	for c in get_children():
		if c is ColorRect:
			c.color = visual_color_found if found else visual_color
		elif c is Sprite2D:
			(c as Sprite2D).modulate = Color(1.15, 1.15, 1.15) if found else Color.WHITE
	monitorable = true


func _find_collision_shape() -> CollisionShape2D:
	for c in get_children():
		if c is CollisionShape2D:
			return c
	return null


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false

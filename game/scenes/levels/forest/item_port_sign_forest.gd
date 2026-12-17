extends Interactable
## item_port_sign_forest：棚檐下的旧门牌「渔港三号」（item）。
## 契约见 course/2_关卡与挑战设计/交互物件清单/00_基类与状态变量.md：
## object_id / interact_type / get_prompt() / can_interact() / interact() / interacted(object_id)。
## 节点不存状态，是否看过门牌一律读写 GameState.sign_read；文案只走 StoryDB。
## 前置：木箱推满（crate_pushed == 2）才够得着；看过之后把 forest_sign 记入线索。

@export var interact_size: Vector2 = Vector2(48, 16)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(48, 16)
@export var visual_color: Color = Color(0.35, 0.25, 0.15)
@export var visual_color_read: Color = Color(0.5, 0.38, 0.24)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_port_sign_forest"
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
		var cr := ColorRect.new()
		cr.color = visual_color
		cr.position = -visual_size * 0.5
		cr.size = visual_size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cr)
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.crate_pushed < 2:
		return StoryDB.get_prompt("item_port_sign_forest_high")
	if not GameState.sign_read:
		return StoryDB.get_prompt("item_port_sign_forest")
	return StoryDB.get_prompt("item_port_sign_forest_done")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.crate_pushed < 2:
		dialogue_requested.emit("forest_sign_high")
		return
	GameState.sign_read = true
	GameState.add_clue("forest_sign")
	GameState.notify_changed()
	dialogue_requested.emit("forest_sign_read")
	_on_state_changed()


func _on_state_changed() -> void:
	# 看过之后把门牌色块稍微提亮，表示已经看清
	for c in get_children():
		if c is ColorRect:
			(c as ColorRect).color = visual_color_read if GameState.sign_read else visual_color
		elif c is Sprite2D:
			(c as Sprite2D).modulate = Color(1.2, 1.2, 1.2) if GameState.sign_read else Color.WHITE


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

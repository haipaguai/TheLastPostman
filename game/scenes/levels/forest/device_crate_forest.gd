extends Interactable
## device_crate_forest：塌棚左的旧木箱（device），推箱垫脚（#12）。
## 契约见 course/2_关卡与挑战设计/交互物件清单/00_基类与状态变量.md：
## object_id / interact_type / get_prompt() / can_interact() / interact() / interacted(object_id)。
## 节点不存状态，推动格数一律读写 GameState.crate_pushed；文案只走 StoryDB。
## 纯状态位移：position.x = _base_x + step_px * crate_pushed，不做物理推箱。

@export var step_px: int = 32
@export var max_push: int = 2

@export var interact_size: Vector2 = Vector2(32, 32)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 32)
@export var visual_color: Color = Color(0.55, 0.4, 0.24)

var _base_x: float = 0.0


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_crate_forest"
	if interact_type.is_empty():
		interact_type = "device"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	_base_x = position.x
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
	if GameState.crate_pushed < max_push:
		return StoryDB.get_prompt("device_crate_forest")
	return StoryDB.get_prompt("device_crate_forest_done")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.crate_pushed < max_push:
		GameState.crate_pushed += 1
		GameState.notify_changed()
		if GameState.crate_pushed >= max_push:
			dialogue_requested.emit("forest_crate_settled")
		_on_state_changed()
	else:
		# 已卡稳：重听一句独白，不再改状态
		dialogue_requested.emit("forest_crate_settled")


func _on_state_changed() -> void:
	var pushed: int = clampi(GameState.crate_pushed, 0, max_push)
	position.x = _base_x + step_px * pushed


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

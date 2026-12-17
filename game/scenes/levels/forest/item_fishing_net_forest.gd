extends Interactable
## item_fishing_net_forest：棚角旧渔网（item，一次性隐藏点 forest_net）。
## 契约见 CONTRACT.md：object_id / interact_type / get_prompt() / can_interact() / _do_interact()。
## 节点不存状态，状态只读写 GameState.hidden_found；文案只走 StoryDB。

const HIDDEN_KEY := "forest_net"
const DARKEN_FACTOR := 0.75

@export var interact_size: Vector2 = Vector2(32, 32)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 24)
@export var visual_color: Color = Color(0.24, 0.36, 0.38)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_fishing_net_forest"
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
	if GameState.hidden_found.has(HIDDEN_KEY):
		return ""
	return StoryDB.get_prompt("item_fishing_net_forest")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.hidden_found.has(HIDDEN_KEY):
		return
	GameState.trigger_hidden(HIDDEN_KEY)
	dialogue_requested.emit("forest_net_lines")
	_on_state_changed()


func _on_state_changed() -> void:
	if not GameState.hidden_found.has(HIDDEN_KEY):
		return
	# 一次性隐藏点：视觉略变暗，随后不再可被交互
	for c in get_children():
		if c is ColorRect:
			c.color = visual_color * DARKEN_FACTOR
		elif c is Sprite2D:
			(c as Sprite2D).modulate = Color(DARKEN_FACTOR, DARKEN_FACTOR, DARKEN_FACTOR)
	set_deferred("monitorable", false)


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

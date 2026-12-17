extends Interactable
## container_drawer_lighthouse：L1 值班室桌抽屉（container，主线 #7 取件）。
## 契约：节点不存状态，状态读写 GameState.has_match / has_copper_wire / has_fuse_tube；文案只走 StoryDB。
## 每次交互只取一件：火柴（若住宅已拿过则自动跳过）→ 裸铜丝 → 空保险丝管 → 抽屉空了。

@export var interact_size: Vector2 = Vector2(32, 24)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 24)
@export var visual_color: Color = Color(0.5, 0.38, 0.26)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_drawer_lighthouse"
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
		var cr := ColorRect.new()
		cr.color = visual_color
		cr.position = -visual_size * 0.5
		cr.size = visual_size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cr)
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if not GameState.has_match or not GameState.has_copper_wire or not GameState.has_fuse_tube:
		return StoryDB.get_prompt("container_drawer_lighthouse")
	return StoryDB.get_prompt("container_drawer_lighthouse_empty")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.has_match:
		GameState.has_match = true
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_drawer_match")
		_on_state_changed()
		return
	if not GameState.has_copper_wire:
		GameState.has_copper_wire = true
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_drawer_wire")
		_on_state_changed()
		return
	if not GameState.has_fuse_tube:
		GameState.has_fuse_tube = true
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_drawer_tube")
		_on_state_changed()
		return
	dialogue_requested.emit("lighthouse_drawer_empty")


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

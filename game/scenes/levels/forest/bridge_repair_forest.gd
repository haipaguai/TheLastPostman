extends Interactable
## device_bridge_repair_forest：断桥修理点（device）。
## 状态只读写 GameState.has_wood / bridge_crank / bridge_repaired；文案只走 StoryDB。
## 交互流程：装木板（crank 0→1）→ 转绞盘两次（1→2→3），达到 3 即 bridge_repaired=true。

@export var interact_size: Vector2 = Vector2(56, 72)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var crank_visual_size: Vector2 = Vector2(32, 32)
@export var visual_color_broken: Color = Color(0.8, 0.7, 0.5, 1.0)
@export var visual_color_planked: Color = Color(0.8, 0.6, 0.3, 1.0)
@export var visual_color_repaired: Color = Color(0.5, 0.8, 0.5, 1.0)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_bridge_repair_forest"
	if interact_type.is_empty():
		interact_type = "device"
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
		cr.color = visual_color_broken
		cr.position = -crank_visual_size * 0.5
		cr.size = crank_visual_size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cr)
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if GameState.bridge_repaired:
		return ""
	if not GameState.has_wood and GameState.bridge_crank == 0:
		return StoryDB.get_prompt("device_bridge_repair_forest_no_wood")
	if GameState.has_wood and GameState.bridge_crank == 0:
		return StoryDB.get_prompt("device_bridge_repair_forest_plank")
	return StoryDB.get_prompt("device_bridge_repair_forest_crank")


func can_interact() -> bool:
	# 无木板时也可交互给提示，不锁死
	return not GameState.bridge_repaired


func _do_interact() -> void:
	if GameState.bridge_repaired:
		return
	if not GameState.has_wood:
		dialogue_requested.emit("forest_bridge_missing_plank")
		return
	if GameState.bridge_crank >= 3:
		return
	GameState.bridge_crank += 1
	if GameState.bridge_crank == 1 and not GameState.bridge_repaired:
		dialogue_requested.emit("forest_bridge_planked")
	elif GameState.bridge_crank == 2:
		dialogue_requested.emit("forest_bridge_crank")
	elif GameState.bridge_crank == 3:
		GameState.bridge_repaired = true
		GameState.notify_changed()
		dialogue_requested.emit("forest_bridge_repaired")
	_sync_from_state()


func _sync_from_state() -> void:
	# 外部重入兜底：crank 已满 3 但 repaired 仍为 false 时补齐；仅在确实翻转时 emit
	if GameState.bridge_crank >= 3 and not GameState.bridge_repaired:
		GameState.bridge_repaired = true
		GameState.notify_changed()
	var m := not GameState.bridge_repaired
	if is_inside_tree():
		set_deferred("monitorable", m)
	else:
		monitorable = m
	_sync_visual()


func _sync_visual() -> void:
	var color: Color
	if GameState.bridge_repaired:
		color = visual_color_repaired
	elif GameState.bridge_crank > 0:
		color = visual_color_planked
	else:
		color = visual_color_broken
	for c in get_children():
		if c is ColorRect:
			c.color = color
		elif c is Sprite2D:
			(c as Sprite2D).modulate = color
		elif c is Label:
			c.modulate = color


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

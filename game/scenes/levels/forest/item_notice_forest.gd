extends Interactable
## item_notice_forest：入口藤蔓后的撤退告示牌（item，首次交互记录一次性隐藏点 forest_notice）。
## 告示可重复阅读：首次拨开藤蔓记录隐藏点并切换告示样式，之后每次交互都重新展示 forest_notice_lines。
## 契约见 CONTRACT.md：object_id / interact_type / get_prompt() / can_interact() / _do_interact()。
## 节点不存状态，状态只读写 GameState.hidden_found；文案只走 StoryDB。

const HIDDEN_KEY := "forest_notice"

@export var interact_size: Vector2 = Vector2(48, 32)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(48, 32)
@export var visual_color: Color = Color(0.2, 0.42, 0.24)
@export var notice_size: Vector2 = Vector2(32, 24)
@export var notice_color: Color = Color(0.85, 0.8, 0.66)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_notice_forest"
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
	# 告示可重复读：拨开藤蔓后依然显示提示
	return StoryDB.get_prompt("item_notice_forest")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	# 首次交互才记录隐藏点；之后每次交互都重新展示告示内容，方便玩家反复核对四位数字
	if not GameState.hidden_found.has(HIDDEN_KEY):
		GameState.trigger_hidden(HIDDEN_KEY)
		_on_state_changed()
	dialogue_requested.emit("forest_notice_lines")


func _on_state_changed() -> void:
	if not GameState.hidden_found.has(HIDDEN_KEY):
		return
	# 首次发现后藤蔓退去，视觉切换为告示牌样式；但仍保持可交互（可重复阅读）
	for c in get_children():
		if c is ColorRect:
			c.color = notice_color
			c.size = notice_size
			c.position = -notice_size * 0.5
		elif c is Sprite2D:
			(c as Sprite2D).modulate = Color(0.8, 0.8, 0.8)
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

extends Interactable
## item_rule_sign_office：柜台后墙旧告示牌（item，#22 Baba Is You 改写规则隐藏点）。
## 契约：节点不存状态，状态读写 GameState；文案只走 StoryDB。
## 未取小木牌：独白读出告示原文；已取木牌且未挪：交互后 office_sign_moved = true，
## 告示文本改写，触发隐藏点 office_rule_sign 并记线索；挪过后不可再被选中。

@export var interact_size: Vector2 = Vector2(48, 24)
@export var shape_offset: Vector2 = Vector2.ZERO

var _sign_label: Label = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_rule_sign_office"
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
	_sign_label = get_node_or_null("SignLabel") as Label
	_refresh_sign_label()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.office_sign_moved:
		return ""
	if not GameState.clues_found.has("office_word_plate"):
		return StoryDB.get_prompt("item_rule_sign_office")
	return StoryDB.get_prompt("item_rule_sign_office_move")


func can_interact() -> bool:
	return not GameState.office_sign_moved


func _do_interact() -> void:
	if not GameState.clues_found.has("office_word_plate"):
		dialogue_requested.emit("office_rule_sign_text")
		return
	GameState.office_sign_moved = true
	GameState.trigger_hidden("office_rule_sign")
	GameState.add_clue("office_rule_sign")
	GameState.notify_changed()
	_refresh_sign_label()
	dialogue_requested.emit("office_rule_sign_moved_lines")
	# 视觉保留（改写后的告示仍可见），但不再参与选中
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)


func _on_state_changed() -> void:
	monitorable = not GameState.office_sign_moved


func _refresh_sign_label() -> void:
	if _sign_label == null:
		return
	if GameState.office_sign_moved:
		_sign_label.text = StoryDB.get_ui("office_sign_text_open")
	else:
		_sign_label.text = StoryDB.get_ui("office_sign_text_locked")


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

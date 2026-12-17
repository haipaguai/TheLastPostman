extends Interactable
## item_word_plate_office：告示牌旁钉子上挂的小木牌「能开」（item，#22 整合新增）。
## 契约：节点不存状态，状态读写 GameState；文案只走 StoryDB。
## 取下后记线索 office_word_plate（注意：它不是隐藏点，不调用 trigger_hidden），
## 节点隐藏并禁用。

@export var interact_size: Vector2 = Vector2(24, 20)
@export var shape_offset: Vector2 = Vector2.ZERO

var _plate_label: Label = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_word_plate_office"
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
	_plate_label = get_node_or_null("PlateLabel") as Label
	if _plate_label != null:
		_plate_label.text = StoryDB.get_ui("office_plate_text")
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.clues_found.has("office_word_plate"):
		return ""
	return StoryDB.get_prompt("item_word_plate_office")


func can_interact() -> bool:
	return not GameState.clues_found.has("office_word_plate")


func _do_interact() -> void:
	GameState.add_clue("office_word_plate")
	GameState.notify_changed()
	dialogue_requested.emit("office_word_plate_taken")
	_hide_and_disable()


func _on_state_changed() -> void:
	if GameState.clues_found.has("office_word_plate"):
		_hide_and_disable()


func _hide_and_disable() -> void:
	visible = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

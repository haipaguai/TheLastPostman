extends Interactable
## item_painting_shore_lighthouse：L2 后墙右画框·岸（item，符号对照三幅之一）。
## 读写 GameState.clues_found（add_clue("symbol_shore")）、symbols_solved、hidden_found（trigger_hidden("lighthouse_symbols")）。
## 无贴图（三联画框已画进背景），只保留碰撞热区；文案只走 StoryDB。

const CLUE_KEY := "symbol_shore"
const LABEL := "shore"

@export var interact_size: Vector2 = Vector2(30, 56)
@export var shape_offset: Vector2 = Vector2(0, 66)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_painting_shore_lighthouse"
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
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if not GameState.log_page_folded:
		return StoryDB.get_prompt("item_painting_lighthouse_look")
	if GameState.has_clue(CLUE_KEY):
		return StoryDB.get_prompt("item_painting_lighthouse_done")
	return StoryDB.get_prompt("item_painting_lighthouse_match")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.log_page_folded:
		dialogue_requested.emit("lighthouse_painting_%s_look" % LABEL)
		return
	if GameState.has_clue(CLUE_KEY):
		dialogue_requested.emit("lighthouse_painting_again")
		return
	GameState.add_clue(CLUE_KEY)
	GameState.symbols_solved += 1
	GameState.notify_changed()
	if GameState.symbols_solved >= 3:
		GameState.trigger_hidden("lighthouse_symbols")
		dialogue_requested.emit("lighthouse_symbols_complete_lines")
	else:
		dialogue_requested.emit("lighthouse_painting_%s_match" % LABEL)


func _on_state_changed() -> void:
	monitorable = true


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

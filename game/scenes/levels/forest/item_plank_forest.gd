extends Interactable
## item_plank_forest：塌棚上的木板（item）。
## 契约见 course/2_关卡与挑战设计/交互物件清单/00_基类与状态变量.md：
## object_id / interact_type / get_prompt() / can_interact() / interact() / interacted(object_id)。
## 节点不存状态，成败一律读写 GameState.has_wood；文案只走 StoryDB。
## 前置：木箱推满（crate_pushed == 2）踩上去才够得着棚顶木板。


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_plank_forest"
	if interact_type.is_empty():
		interact_type = "item"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if GameState.has_wood:
		return ""
	if GameState.crate_pushed < 2:
		return StoryDB.get_prompt("item_plank_forest_high")
	return StoryDB.get_prompt("item_plank_forest_ready")


func can_interact() -> bool:
	return not GameState.has_wood


func _do_interact() -> void:
	if GameState.has_wood:
		return
	if GameState.crate_pushed < 2:
		dialogue_requested.emit("forest_plank_high")
		return
	GameState.take_wood()
	dialogue_requested.emit("forest_plank_taken")
	_sync_from_state()


func _sync_from_state() -> void:
	if GameState.has_wood:
		visible = false
		set_deferred("monitorable", false)
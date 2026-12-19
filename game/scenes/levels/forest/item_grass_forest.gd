extends Interactable
## item_grass_forest：小屋右侧墙根的荒草，遮住了藏着的旧木梯。
## 有木板（has_plank_forest）时交互 → 用木板拨开荒草，露出梯子（forest_ladder_found=true）；
## 没木板时只有徒手拨不开的独白。草丛拨开后节点隐藏、不再可交互。

func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_grass_forest"
	if interact_type.is_empty():
		interact_type = "item"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if GameState.forest_ladder_found:
		return ""
	if GameState.has_plank_forest:
		return StoryDB.get_prompt("item_grass_forest_plank")
	return StoryDB.get_prompt("item_grass_forest")


func can_interact() -> bool:
	return not GameState.forest_ladder_found and not GameState.forest_on_roof


func _do_interact() -> void:
	if GameState.forest_ladder_found:
		return
	if GameState.has_plank_forest:
		GameState.find_forest_ladder()
		dialogue_requested.emit("forest_ladder_found")
	else:
		dialogue_requested.emit("forest_grass_plain")


func _sync_from_state() -> void:
	var hidden_now := GameState.forest_ladder_found
	visible = not hidden_now
	monitorable = not hidden_now
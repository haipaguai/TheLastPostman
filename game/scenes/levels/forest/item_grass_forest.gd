extends Interactable
## item_grass_forest：小屋右侧墙根的荒草，倒伏的旧木梯就藏在草丛里（草层压在梯子上方做遮掩）。
## 有木板（has_plank_forest）时交互 → 用木板拨开荒草，露出横躺在草里的旧梯子（forest_ladder_found=true）；
## 没木板时只有徒手拨不开的独白。拨开后草丛仍留在原处遮住梯子中段，只是不再可交互。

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
	# 草丛始终可见：找梯子前遮蔽梯子，找梯子后仍压在倒伏的梯子中段做遮掩；仅切换是否可交互
	visible = true
	monitorable = not GameState.forest_ladder_found
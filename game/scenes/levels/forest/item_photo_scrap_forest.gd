extends Interactable
## item_photo_scrap_forest：被撕碎的寻人启事纸片（item，共 6 片，piece_index 1..6）。
## 节点不存状态，状态只读写 GameState.forest_photo_pieces / forest_photo_done；文案只走 StoryDB。
## 前 5 片拾取只更新提示与进度，集齐第 6 片时弹对白 forest_photo_all_picked。

@export var piece_index: int = 1


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_photo_scrap_%d_forest" % piece_index
	if interact_type.is_empty():
		interact_type = "item"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	if interact_priority == 0:
		interact_priority = 1
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if GameState.is_forest_photo_picked(piece_index) or GameState.forest_photo_done:
		return ""
	var next_n: int = clampi(GameState.forest_photo_pieces + 1, 1, GameState.FOREST_PHOTO_TOTAL)
	return StoryDB.get_prompt("item_photo_scrap_forest").format([next_n])


func can_interact() -> bool:
	return not GameState.is_forest_photo_picked(piece_index) and not GameState.forest_photo_done


func _do_interact() -> void:
	if GameState.is_forest_photo_picked(piece_index) or GameState.forest_photo_done:
		return
	if GameState.pick_forest_photo_piece(piece_index):
		if GameState.forest_photo_pieces >= GameState.FOREST_PHOTO_TOTAL:
			dialogue_requested.emit("forest_photo_all_picked")
		_sync_from_state()


func _sync_from_state() -> void:
	var gone: bool = GameState.is_forest_photo_picked(piece_index) or GameState.forest_photo_done
	visible = not gone
	monitorable = not gone

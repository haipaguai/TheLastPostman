extends Interactable
## device_photo_board_forest：森林 A 段公告木牌（device）。
## 未集齐 6 片时交互提示集齐进度；已集齐时交互打开拼图，完成后可再次查看完整寻人启事。
## 信号 photo_requested 由 forest.gd 连接：已集齐 → 打开拼图；forest_photo_done → 查看完整图。
## 节点不存状态，状态只读写 GameState；文案只走 StoryDB。

signal photo_requested

@export var texture_empty: Texture2D
@export var texture_full: Texture2D

@onready var _visual: Sprite2D = get_node_or_null("Visual")


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_photo_board_forest"
	if interact_type.is_empty():
		interact_type = "device"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if GameState.forest_photo_done:
		return StoryDB.get_prompt("device_photo_board_forest_done")
	if GameState.forest_photo_pieces >= GameState.FOREST_PHOTO_TOTAL:
		return StoryDB.get_prompt("device_photo_board_forest_ready")
	return StoryDB.get_prompt("device_photo_board_forest_incomplete").format([GameState.forest_photo_pieces])


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.forest_photo_done or GameState.forest_photo_pieces >= GameState.FOREST_PHOTO_TOTAL:
		photo_requested.emit()
	else:
		dialogue_requested.emit("forest_photo_board_hint")


func _sync_from_state() -> void:
	if _visual != null:
		_visual.texture = texture_full if GameState.forest_photo_done else texture_empty
	monitorable = true
	visible = true

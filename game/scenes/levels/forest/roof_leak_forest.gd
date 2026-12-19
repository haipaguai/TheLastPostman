extends Interactable
## roof_leak_forest：小屋屋顶的漏雨处（共 3 处，export leak_index = 1..3）。
## 角色在屋顶（forest_on_roof）且身上有木板（has_plank_forest）时可交互：用木板盖住这一处。
## 3 处都补好后 GameState.patch_forest_leak() 会同时置 forest_roof_repaired / forest_puzzle_done，
## 本脚本在最后一处时请求对白 forest_roof_fixed（forest.gd 据此结算评级）。

@export var leak_index: int = 1

@onready var _hole: Sprite2D = get_node_or_null("HoleVisual")
@onready var _patch: Sprite2D = get_node_or_null("PatchVisual")


func _ready() -> void:
	if object_id.is_empty():
		object_id = "roof_leak_forest_%d" % leak_index
	if interact_type.is_empty():
		interact_type = "device"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if not _is_ready_to_patch():
		return ""
	return StoryDB.get_prompt("roof_leak_forest")


func can_interact() -> bool:
	return _is_ready_to_patch()


func _is_ready_to_patch() -> bool:
	return GameState.forest_on_roof and GameState.has_plank_forest and not GameState.is_forest_leak_patched(leak_index)


func _do_interact() -> void:
	if not _is_ready_to_patch():
		return
	var done := GameState.patch_forest_leak(leak_index)
	if done:
		dialogue_requested.emit("forest_roof_fixed")
	else:
		dialogue_requested.emit("forest_roof_leak_pat")


func _sync_from_state() -> void:
	var patched := GameState.is_forest_leak_patched(leak_index)
	if _hole != null:
		_hole.visible = not patched
	if _patch != null:
		_patch.visible = patched
	monitorable = _is_ready_to_patch()
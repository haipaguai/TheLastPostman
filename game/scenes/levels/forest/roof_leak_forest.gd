extends Interactable
## roof_leak_forest：小屋屋顶最右侧唯一漏雨点。
## 角色在屋顶（forest_on_roof，固定在梯顶落点不可左右移动）且身上有木板（has_plank_forest）时，
## 横向距离 <= reach_x（固定点 x=448 与漏点 x=450 相距 2px，满足）即可用木板盖住并补好屋顶；
## 补好后 GameState.patch_forest_leak() 会同时置 forest_roof_repaired / forest_puzzle_done，
## 本脚本随即请求对白 forest_roof_fixed（forest.gd 据此结算评级）。

@export var leak_index: int = 1
## 屋顶补漏的横向可达距离（px）：固定站位 x=448 距漏点 x=450 仅 2px，28 足够触发；不会误触及远处物件
@export var reach_x: float = 28.0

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


## 主角是否在漏点旁（取 Player 所在 "player" 组；无主角节点时不做距离限制，便于单元自检）
func _is_near_player() -> bool:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null:
		return true
	return absf((p as Node2D).global_position.x - global_position.x) <= reach_x


func _is_ready_to_patch() -> bool:
	if not GameState.forest_on_roof or not GameState.has_plank_forest:
		return false
	if GameState.is_forest_leak_patched():
		return false
	return _is_near_player()


func _do_interact() -> void:
	if not _is_ready_to_patch():
		return
	var done := GameState.patch_forest_leak()
	if done:
		dialogue_requested.emit("forest_roof_fixed")
	else:
		dialogue_requested.emit("forest_roof_leak_pat")


func _sync_from_state() -> void:
	var patched := GameState.is_forest_leak_patched()
	if _hole != null:
		_hole.visible = not patched
	if _patch != null:
		_patch.visible = patched
	# 在屋顶且本处未补时保持可检测；距离由 can_interact()/_is_ready_to_patch() 逐帧判断
	monitorable = GameState.forest_on_roof and not patched
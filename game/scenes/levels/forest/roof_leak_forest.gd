extends Interactable
## roof_leak_forest：小屋屋顶的漏雨处（共 3 处，export leak_index = 1..3）。
## 角色在屋顶（forest_on_roof）且身上有木板（has_plank_forest）时，必须走到对应漏点旁（横向距离 <= reach_x）
## 并按照 1→2→3 的顺序依次用木板盖住：主角在屋顶需移动三次（左→中→右）。
## 3 处都补好后 GameState.patch_forest_leak() 会同时置 forest_roof_repaired / forest_puzzle_done，
## 本脚本在最后一处时请求对白 forest_roof_fixed（forest.gd 据此结算评级）。

@export var leak_index: int = 1
## 屋顶补漏的横向可达距离（px）：漏点间距 54 / 46 px，取 28 保证站在一处够不到另一处，必须移动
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


## 补漏顺序：前面的漏点都补好之后才轮到本处（1→2→3）
func _is_next_leak() -> bool:
	for i in range(1, leak_index):
		if not GameState.is_forest_leak_patched(i):
			return false
	return true


## 主角是否已走到本漏点旁（取 Player 所在 "player" 组；无主角节点时不做距离限制，便于单元自检）
func _is_near_player() -> bool:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null:
		return true
	return absf((p as Node2D).global_position.x - global_position.x) <= reach_x


func _is_ready_to_patch() -> bool:
	if not GameState.forest_on_roof or not GameState.has_plank_forest:
		return false
	if GameState.is_forest_leak_patched(leak_index):
		return false
	if not _is_next_leak():
		return false
	return _is_near_player()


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
	# 在屋顶且本处未补时保持可检测；顺序与距离由 can_interact()/_is_ready_to_patch() 逐帧判断
	monitorable = GameState.forest_on_roof and not patched
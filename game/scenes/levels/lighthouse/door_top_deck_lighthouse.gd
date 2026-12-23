extends Interactable
## door_top_deck：L2 最右吊梯口（door），同一脚本在 L3 塔顶左侧作为「下楼」返回门。
## 方向由 level_controller.get_current_room() 判断：L3 → 下楼回 L2；L2 → 上塔顶。
## v2 门禁：L2 先解象棋残局（chess_requested），再确认拿到信；文案只走 StoryDB。

signal chess_requested

const TEX_LADDER_RAISED := "res://assets/art/props/lighthouse/ladder_raised.png"
const TEX_LADDER_LOWERED := "res://assets/art/props/lighthouse/ladder_lowered.png"

@export var interact_size: Vector2 = Vector2(64, 96)
@export var shape_offset: Vector2 = Vector2.ZERO
## 自定义贴图（空串 = 沿用 TEX_LADDER_LOWERED）
@export var visual_texture: String = ""
@export var visual_offset: Vector2 = Vector2.ZERO
@export var visual_scale: Vector2 = Vector2.ONE
## true 时只保留交互区、不生成梯子贴图（交互点对齐背景里已画好的木梯时用）
@export var hide_visual: bool = false

var _tex_raised: Texture2D = null
var _tex_lowered: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "door_top_deck"
	if interact_type.is_empty():
		interact_type = "door"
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
	_tex_raised = load(TEX_LADDER_RAISED)
	_tex_lowered = load(TEX_LADDER_LOWERED)
	if not visual_texture.is_empty() and ResourceLoader.exists(visual_texture):
		var custom_tex: Texture2D = load(visual_texture)
		if custom_tex != null:
			_tex_lowered = custom_tex
	if not hide_visual and not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func _current_room() -> String:
	var c := get_tree().get_first_node_in_group("level_controller")
	if c != null and c.has_method("get_current_room"):
		return String(c.call("get_current_room"))
	return "L2"


func get_prompt() -> String:
	if _current_room() == "L3":
		return StoryDB.get_prompt("door_top_deck_down")
	if not GameState.lighthouse_chess_solved:
		return StoryDB.get_prompt("door_top_deck_chess")
	return StoryDB.get_prompt("door_top_deck")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	var controller := get_tree().get_first_node_in_group("level_controller")
	if _current_room() == "L3":
		if controller != null and controller.has_method("switch_room"):
			controller.call("switch_room", "L2", Vector2(536, 300))
		return
	# L2 门禁：先解残局，再确认拿到信
	if not GameState.lighthouse_chess_solved:
		chess_requested.emit()
		return
	if not GameState.letter_3_found:
		dialogue_requested.emit("lighthouse_top_blocked_lines")
		return
	if controller != null and controller.has_method("switch_room"):
		controller.call("switch_room", "L3", Vector2(90, 300))


func _build_visual() -> void:
	if _tex_lowered == null:
		return
	var sp := Sprite2D.new()
	sp.texture = _tex_lowered
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = visual_offset - _tex_lowered.get_size() * 0.5 * visual_scale
	sp.scale = visual_scale
	add_child(sp)


func _on_state_changed() -> void:
	for c in get_children():
		if c is Sprite2D:
			(c as Sprite2D).texture = _tex_lowered
			(c as Sprite2D).modulate = Color.WHITE
	monitorable = true


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

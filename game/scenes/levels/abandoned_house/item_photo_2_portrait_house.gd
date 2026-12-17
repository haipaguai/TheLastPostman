extends Interactable
## item_photo_2_portrait_house：二楼走廊小桌上的单人照（item，#4 Gorogoa 叠放）。
## 契约：节点不存状态，状态只读写 GameState.clues_found（house_photo_2 / house_overlay_scarf）
## 与 GameState.family_photo_found；文案只走 StoryDB。
## 看单人照 → 与合影叠放确认红围巾是同一条，二女儿即陈晚；可重听对白。

const CLUE_PHOTO_2 := "house_photo_2"
const CLUE_OVERLAY_SCARF := "house_overlay_scarf"

@export var interact_size: Vector2 = Vector2(56, 40)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(48, 32)
@export var visual_color: Color = Color(0.82, 0.74, 0.58)
@export var visual_color_done: Color = Color(0.68, 0.62, 0.52)
@export var texture_path: String = "res://assets/art/props/abandoned_house/photo_2_portrait.png"
## 叠放成功后叠加的红围巾高亮
@export var texture_path_overlay: String = "res://assets/art/props/abandoned_house/photo_overlay_scarf.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_photo_2_portrait_house"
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
	if not _has_visual():
		_ensure_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.has_clue(CLUE_OVERLAY_SCARF):
		return StoryDB.get_prompt("item_photo_2_portrait_house_done")
	if GameState.has_clue(CLUE_PHOTO_2) and GameState.family_photo_found:
		return StoryDB.get_prompt("item_photo_2_portrait_house_overlay")
	return StoryDB.get_prompt("item_photo_2_portrait_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	# 已叠放确认：重听完成对白
	if GameState.has_clue(CLUE_OVERLAY_SCARF):
		dialogue_requested.emit("house_photo_2_done_lines")
		return
	# 首次看单人照
	if not GameState.has_clue(CLUE_PHOTO_2):
		GameState.add_clue(CLUE_PHOTO_2)
		if GameState.family_photo_found:
			GameState.add_clue(CLUE_OVERLAY_SCARF)
			dialogue_requested.emit("house_overlay_scarf_lines")
		else:
			dialogue_requested.emit("house_photo_2_first")
		_on_state_changed()
		return
	# 已看过单人照但尚未叠放
	if not GameState.family_photo_found:
		dialogue_requested.emit("house_photo_2_need_group")
		return
	GameState.add_clue(CLUE_OVERLAY_SCARF)
	dialogue_requested.emit("house_overlay_scarf_lines")
	_on_state_changed()


func _on_state_changed() -> void:
	var done := GameState.has_clue(CLUE_OVERLAY_SCARF)
	var tint := Color(0.82, 0.78, 0.70) if done else Color.WHITE
	for c in get_children():
		if c.name == "Overlay":
			c.visible = done
		elif c is Sprite2D or c is TextureRect:
			c.modulate = tint
		elif c is ColorRect:
			c.color = visual_color_done if done else visual_color


func _ensure_visual() -> void:
	var tex: Texture2D = load(texture_path) if texture_path != "" else null
	if tex != null:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = true
		sp.texture_filter = 1
		add_child(sp)
		var ov: Texture2D = load(texture_path_overlay) if texture_path_overlay != "" else null
		if ov != null:
			var sp_ov := Sprite2D.new()
			sp_ov.name = "Overlay"
			sp_ov.texture = ov
			sp_ov.centered = true
			sp_ov.texture_filter = 1
			sp_ov.z_index = 1
			add_child(sp_ov)
		return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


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

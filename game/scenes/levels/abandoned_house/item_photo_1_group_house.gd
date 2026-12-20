extends Interactable
## item_photo_1_group_house：一层客厅窗下矮桌上的三姐妹与母亲老合影（item）。
## 契约：节点不存状态，状态只读写 GameState.family_photo_found / clues_found；文案只走 StoryDB。
## 首次交互认出红围巾二女儿并记录线索 house_photo_group；之后可重听对白。
## 视觉：48×32 贴图 centered 在节点 pos，摆在矮桌桌面上（节点 pos = 桌面上方 16px，底边正好落在桌沿）。

@export var interact_size: Vector2 = Vector2(56, 40)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(48, 32)
@export var visual_color: Color = Color(0.82, 0.74, 0.58)
@export var visual_color_done: Color = Color(0.68, 0.62, 0.52)
@export var texture_path: String = "res://assets/art/props/abandoned_house/family_photo.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_photo_1_group_house"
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
	if GameState.family_photo_found:
		return StoryDB.get_prompt("item_photo_1_group_house_done")
	return StoryDB.get_prompt("item_photo_1_group_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.family_photo_found:
		GameState.family_photo_found = true
		GameState.add_clue("house_photo_group")
		dialogue_requested.emit("house_photo_1_lines")
		_on_state_changed()
	else:
		dialogue_requested.emit("house_photo_1_done_lines")


func _on_state_changed() -> void:
	var found := GameState.family_photo_found
	var tint := Color(0.82, 0.78, 0.70) if found else Color.WHITE
	for c in get_children():
		if c is Sprite2D or c is TextureRect:
			c.modulate = tint
		elif c is ColorRect:
			c.color = visual_color_done if found else visual_color


func _ensure_visual() -> void:
	if texture_path != "":
		var tex: Texture2D = load(texture_path)
		if tex != null:
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.centered = true
			sp.texture_filter = 1
			add_child(sp)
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

extends Interactable
## item_photo_2_portrait_house：二楼走廊小桌上的单人照（item，纯氛围线索）。
## 契约：节点不存状态，状态只读写线索表 house_photo_2（经 has_clue/add_clue）；文案只走 StoryDB。
## 看照片 → 背面题「晚」；去掉全部 Gorogoa 叠放逻辑（family_photo_found / house_overlay_scarf / overlay 贴图）。

const CLUE_PHOTO_2 := "house_photo_2"

@export var interact_size: Vector2 = Vector2(56, 40)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(48, 32)
@export var visual_color: Color = Color(0.82, 0.74, 0.58)
@export var visual_color_done: Color = Color(0.68, 0.62, 0.52)
@export var texture_path: String = "res://assets/art/props/abandoned_house/photo_2_portrait.png"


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
	if _find_collision_shape() == null:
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
	return StoryDB.get_prompt("item_photo_2_portrait_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.has_clue(CLUE_PHOTO_2):
		GameState.add_clue(CLUE_PHOTO_2)
		GameState.notify_changed()
		dialogue_requested.emit("house_photo_2_first")
		_on_state_changed()
	else:
		dialogue_requested.emit("house_photo_2_again")


func _on_state_changed() -> void:
	var done := GameState.has_clue(CLUE_PHOTO_2)
	var tint := Color(0.82, 0.78, 0.70) if done else Color.WHITE
	for c in get_children():
		if c is Sprite2D or c is TextureRect:
			c.modulate = tint
		elif c is ColorRect:
			c.color = visual_color_done if done else visual_color


func _find_collision_shape() -> CollisionShape2D:
	for c in get_children():
		if c is CollisionShape2D:
			return c
	return null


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

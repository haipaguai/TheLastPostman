extends Interactable
## item_pillow_house：小妹房枕头（item，干扰词条「枕头」）。
## 契约：节点不存状态，成败一律读写 GameState；文案只走 StoryDB。
## 首次交互获得词条；之后可重听。

@export var interact_size: Vector2 = Vector2(32, 24)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(24, 16)
@export var visual_color: Color = Color(0.75, 0.72, 0.66)
@export var visual_color_found: Color = Color(0.8, 0.77, 0.7)
@export var texture_path: String = "res://assets/art/props/abandoned_house/pillow.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_pillow_house"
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
	return StoryDB.get_prompt("item_pillow_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.has_word_token("枕头"):
		GameState.add_word_token("枕头")
		GameState.add_clue("house_word_pillow")
		GameState.notify_changed()
		dialogue_requested.emit("house_pillow_lines")
		_on_state_changed()
	else:
		dialogue_requested.emit("house_pillow_again")


func _on_state_changed() -> void:
	var found := GameState.has_word_token("枕头")
	var tint := Color(1.06, 1.03, 0.96) if found else Color.WHITE
	for c in get_children():
		if c is Sprite2D or c is TextureRect:
			c.modulate = tint
		elif c is ColorRect:
			c.color = visual_color_found if found else visual_color
	monitorable = true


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

extends Interactable
## item_wall_letter_house：二楼走廊墙上的信（item，主线线索，可反复看全文）。
## 契约：节点不存状态，成败一律读写 GameState；文案只走 StoryDB。
## 首读置 GameState.wall_letter_read；之后再次交互仍走 HUD 信纸面板复用展示。

@export var interact_size: Vector2 = Vector2(50, 60)
## 挂墙物件：交互碰撞体相对节点位置上移
@export var shape_offset: Vector2 = Vector2(0, 46)
@export var visual_size: Vector2 = Vector2(32, 40)
@export var visual_color: Color = Color(0.86, 0.8, 0.66)
@export var texture_path: String = "res://assets/art/props/abandoned_house/wall_letter.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_wall_letter_house"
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
	return StoryDB.get_prompt("item_wall_letter_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.wall_letter_read:
		GameState.wall_letter_read = true
		GameState.notify_changed()
	# 无论首读还是复读，都复用 HUD 信纸面板展示全文
	dialogue_requested.emit("letter:house_wall_letter")


func _on_state_changed() -> void:
	var read := GameState.wall_letter_read
	var tint := Color(0.88, 0.86, 0.8) if read else Color.WHITE
	for c in get_children():
		if c is Sprite2D or c is TextureRect or c is ColorRect:
			c.modulate = tint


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
	# 贴图尚未生成时回退 ColorRect 占位，不崩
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

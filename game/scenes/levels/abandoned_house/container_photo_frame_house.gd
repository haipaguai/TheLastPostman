extends Interactable
## container_photo_frame_house：客厅右墙空挂框内嵌着的相框（container，背后取火车票，主线信物）。
## 契约：节点不存状态，成败一律读写 GameState；文案只走 StoryDB。
## 首次交互记下隐藏点 house_ticket 并获得火车票 has_ticket；保留旧彩蛋词条「相框」；之后可重听对白。
## 外观：贴图 centered 在节点 pos，可用 visual_offset / visual_scale 把 48×40 贴图缩放贴合背景挂框内框
## （house_room_f1.png 右墙空框内沿 x 466..533, y 146..175 → pos(499.5,160.5) + scale(67/48, 29/40)）。

@export var interact_size: Vector2 = Vector2(64, 80)
## 挂墙物件：交互碰撞体相对节点位置上移
@export var shape_offset: Vector2 = Vector2(0, 90)
@export var visual_size: Vector2 = Vector2(48, 40)
## 纯视觉层偏移/缩放：只挪 Sprite2D 外观，交互判定（InteractArea）位置与尺寸不变。
@export var visual_offset: Vector2 = Vector2.ZERO
@export var visual_scale: Vector2 = Vector2.ONE
@export var visual_color: Color = Color(0.5, 0.4, 0.3)
@export var visual_color_found: Color = Color(0.58, 0.47, 0.35)
@export var texture_path: String = "res://assets/art/props/abandoned_house/photo_frame.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_photo_frame_house"
	if interact_type.is_empty():
		interact_type = "container"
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
	return StoryDB.get_prompt("container_photo_frame_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.has_ticket:
		# 保留隐藏点记录；trigger_hidden 内部已防重复，这里先判断更明确
		if not GameState.hidden_found.has("house_ticket"):
			GameState.trigger_hidden("house_ticket")
		# 旧彩蛋数据不破坏：保留线索 house_word_frame 与词条「相框」
		GameState.add_clue("house_word_frame")
		GameState.add_word_token("相框")
		GameState.has_ticket = true
		GameState.notify_changed()
		dialogue_requested.emit("house_ticket_lines")
		_on_state_changed()
	else:
		dialogue_requested.emit("house_ticket_again")


func _on_state_changed() -> void:
	var found := GameState.has_ticket or GameState.hidden_found.has("house_ticket")
	var tint := Color(1.06, 1.02, 0.92) if found else Color.WHITE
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
			sp.position = visual_offset
			sp.scale = visual_scale
			add_child(sp)
			return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5 + visual_offset
	cr.size = visual_size * visual_scale
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false

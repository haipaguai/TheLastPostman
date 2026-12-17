extends Interactable
## container_wooden_box_house：G 陈晚房床头多层机械木盒（container，#9 多层机械盒 + #18 三证校验放信）。
## 契约：节点不存状态，状态读写 GameState；文案只走 StoryDB。
## 三态：搭扣未开 → 搭扣开/滑盖合 → 盖开空盒；三证齐（合影 + 红围巾叠放 + 日记烤干）才放信。

@export var interact_size: Vector2 = Vector2(32, 32)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 32)
@export var visual_color: Color = Color(0.8, 0.7, 0.5, 1.0)
## 搭扣弹开（滑盖仍合）：木色稍亮
@export var visual_color_latch: Color = Color(0.85, 0.75, 0.55, 1.0)
## 滑盖推开：露内格深色
@export var visual_color_open: Color = Color(0.35, 0.28, 0.2, 1.0)
## 已放信：半透明变暗
@export var visual_color_done: Color = Color(0.55, 0.5, 0.45, 0.5)
@export var texture_path_closed: String = "res://assets/art/props/abandoned_house/wooden_box.png"
@export var texture_path_latched: String = "res://assets/art/props/abandoned_house/wooden_box_unlatched.png"
@export var texture_path_open: String = "res://assets/art/props/abandoned_house/wooden_box_open.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_wooden_box_house"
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
	if GameState.letter_2_delivered:
		return ""
	if not GameState.box_latch_open:
		return StoryDB.get_prompt("container_wooden_box_house")
	if not GameState.box_lid_open:
		return StoryDB.get_prompt("container_wooden_box_house_lid")
	return StoryDB.get_prompt("container_wooden_box_house_put")


func can_interact() -> bool:
	return not GameState.letter_2_delivered


func _do_interact() -> void:
	if GameState.letter_2_delivered:
		return
	# 第一步：拨开搭扣
	if not GameState.box_latch_open:
		GameState.box_latch_open = true
		GameState.notify_changed()
		dialogue_requested.emit("house_box_latch")
		_on_state_changed()
		return
	# 第二步：推开滑盖，空盒露内格，记词条「木盒」
	if not GameState.box_lid_open:
		GameState.box_lid_open = true
		GameState.add_word_token("木盒")
		GameState.add_clue("house_word_box")
		GameState.notify_changed()
		dialogue_requested.emit("house_box_lid")
		_on_state_changed()
		return
	# 第三步：三证校验（认人 family_photo_found ＋ 对名 house_overlay_scarf ＋ 对房 diary_dried）
	var three_proofs: bool = GameState.family_photo_found \
		and GameState.has_clue("house_overlay_scarf") \
		and GameState.diary_dried
	if not three_proofs:
		dialogue_requested.emit("house_box_need_three")
		return
	GameState.letter_2_delivered = true
	GameState.notify_changed()
	dialogue_requested.emit("letter:letter_02")
	_on_state_changed()


func _box_texture() -> Texture2D:
	var path := texture_path_closed
	if GameState.letter_2_delivered or GameState.box_lid_open:
		path = texture_path_open
	elif GameState.box_latch_open:
		path = texture_path_latched
	return load(path) if path != "" else null


func _on_state_changed() -> void:
	var color: Color = visual_color
	var size: Vector2 = visual_size
	if GameState.letter_2_delivered:
		color = visual_color_done
	elif GameState.box_lid_open:
		color = visual_color_open
		size = Vector2(visual_size.x, visual_size.y * 0.8)
	elif GameState.box_latch_open:
		color = visual_color_latch
	var tex: Texture2D = _box_texture()
	var tint := Color(0.6, 0.58, 0.55, 0.6) if GameState.letter_2_delivered else Color.WHITE
	for c in get_children():
		if c is Sprite2D or c is TextureRect:
			c.texture = tex
			c.modulate = tint
		elif c is ColorRect:
			c.color = color
			c.size = size
			c.position = -size * 0.5
	# 已放信后不再参与交互探测；树内用 deferred 安全切换
	if GameState.letter_2_delivered:
		set_deferred("monitorable", false)
	else:
		set_deferred("monitorable", true)


func _find_collision_shape() -> CollisionShape2D:
	for c in get_children():
		if c is CollisionShape2D:
			return c
	return null


func _ensure_visual() -> void:
	var tex: Texture2D = _box_texture()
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

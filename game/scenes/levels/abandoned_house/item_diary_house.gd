extends Interactable
## item_diary_house：写字台桌面日记页本体（item，#19 词条填空核心）。
## 契约：节点不存状态，成败一律读写 GameState；文案只走 StoryDB。
## 可见性跟随 diary_found；湿灰 → 干黄 → 补全金 三态占位视觉。
## 未找到时 visible=false、monitorable=false，get_prompt() 返回 ""。

@export var interact_size: Vector2 = Vector2(32, 40)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 40)
## 湿纸（泡糊未烤干）：灰
@export var visual_color_wet: Color = Color(0.55, 0.55, 0.55)
## 烤干显字：黄
@export var visual_color_dried: Color = Color(0.85, 0.75, 0.45)
## 补全：金
@export var visual_color_complete: Color = Color(0.9, 0.75, 0.25)
@export var texture_path: String = "res://assets/art/props/abandoned_house/diary_page.png"
## 补全后叠加的词条纸签
@export var texture_path_slip: String = "res://assets/art/props/common/word_slip.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_diary_house"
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
	if not GameState.diary_found:
		return ""
	if not GameState.diary_dried:
		return StoryDB.get_prompt("item_diary_house")
	if GameState.diary_complete:
		return StoryDB.get_prompt("item_diary_house")
	return StoryDB.get_prompt("item_diary_house_fill")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.diary_found:
		return
	if not GameState.diary_dried:
		dialogue_requested.emit("house_diary_wet_read")
		return
	if GameState.diary_complete:
		dialogue_requested.emit("house_diary_complete_read")
		return
	if GameState.has_word_token("被子") and GameState.has_word_token("木盒"):
		GameState.diary_complete = true
		GameState.trigger_hidden("house_diary_complete")
		GameState.notify_changed()
		dialogue_requested.emit("house_diary_complete_lines")
		_on_state_changed()
	else:
		dialogue_requested.emit("house_diary_fill_wrong")


func _on_state_changed() -> void:
	if not GameState.diary_found:
		visible = false
		set_deferred("monitorable", false)
		return
	visible = true
	monitorable = true
	var col := visual_color_wet
	var tint := Color(0.85, 0.85, 0.85)
	if GameState.diary_complete:
		col = visual_color_complete
		tint = Color(1.0, 0.88, 0.45)
	elif GameState.diary_dried:
		col = visual_color_dried
		tint = Color(1.0, 0.92, 0.7)
	var slip_visible := GameState.diary_complete
	for c in get_children():
		if c.name == "Slip":
			c.visible = slip_visible
		elif c is Sprite2D or c is TextureRect:
			c.modulate = tint
		elif c is ColorRect:
			c.color = col


func _ensure_visual() -> void:
	var tex: Texture2D = load(texture_path) if texture_path != "" else null
	if tex != null:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = true
		sp.texture_filter = 1
		add_child(sp)
		var slip: Texture2D = load(texture_path_slip) if texture_path_slip != "" else null
		if slip != null:
			var sp_slip := Sprite2D.new()
			sp_slip.name = "Slip"
			sp_slip.texture = slip
			sp_slip.centered = true
			sp_slip.texture_filter = 1
			sp_slip.position = Vector2(0, -6)
			add_child(sp_slip)
		return
	var cr := ColorRect.new()
	cr.color = visual_color_wet
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _find_collision_shape() -> CollisionShape2D:
	for c in get_children():
		if c is CollisionShape2D:
			return c
	return null


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false

extends Interactable
## item_quilt_house：F2L 大姐房床铺（item，隐藏点 house_quilt ＋ 词条「被子」）。
## 契约：节点不存状态，成败一律读写 GameState；文案只走 StoryDB。
## 首次交互触发隐藏点并获得词条；之后可重听。
## 视觉：独立木床贴图 bed_f2l.png（150×92，centered 在节点 pos：左半空床板 + 右半仅剩的一床被子），
## 摆在 F2L 后墙右侧地板上；交互热区覆盖床面，站到床前可选中（见 house_room_base.gd ENTRIES["F2L"]）。

@export var interact_size: Vector2 = Vector2(132, 72)
@export var shape_offset: Vector2 = Vector2(0, 8)
@export var visual_size: Vector2 = Vector2(150, 92)
@export var visual_color: Color = Color(0.6, 0.55, 0.48)
@export var visual_color_found: Color = Color(0.7, 0.62, 0.5)
@export var texture_path: String = "res://assets/art/props/abandoned_house/bed_f2l.png"
## 触发隐藏点后叠在床沿的词条纸签
@export var texture_path_slip: String = "res://assets/art/props/common/word_slip.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_quilt_house"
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
	return StoryDB.get_prompt("item_quilt_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.hidden_found.has("house_quilt"):
		GameState.trigger_hidden("house_quilt")
		GameState.add_word_token("被子")
		GameState.add_clue("house_word_quilt")
		GameState.notify_changed()
		dialogue_requested.emit("house_quilt_lines")
		_on_state_changed()
	else:
		dialogue_requested.emit("house_quilt_again")


func _on_state_changed() -> void:
	var found := GameState.hidden_found.has("house_quilt")
	var tint := Color(1.06, 1.02, 0.94) if found else Color.WHITE
	for c in get_children():
		if c.name == "Slip":
			c.visible = found
		elif c is Sprite2D or c is TextureRect:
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
			sp_slip.position = Vector2(34, -10)
			add_child(sp_slip)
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

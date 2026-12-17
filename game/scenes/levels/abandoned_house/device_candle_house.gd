extends Interactable
## device_candle_house：客厅斗柜上的铜烛台（device，H2 主线 #6 + #16）。
## 契约：节点不存状态，状态读写 GameState.candle_lit / diary_found / diary_dried；文案只走 StoryDB。
## 两步：有火柴 → 点亮烛台；已点亮且持有湿日记 → 凑近烛火烤干显字。
## 不做模态叠层：烤干过程用 dialogues 多句对白呈现。

@export var interact_size: Vector2 = Vector2(32, 40)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 40)
## 烛火熄灭时的占位色（灰白）
@export var visual_color_off: Color = Color(0.75, 0.75, 0.75)
## 烛火点亮时的占位色（暖黄）
@export var visual_color_on: Color = Color(1.0, 0.8, 0.35)
@export var texture_path_off: String = "res://assets/art/props/abandoned_house/candle_stand_off.png"
@export var texture_path_on: String = "res://assets/art/props/abandoned_house/candle_stand_on.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_candle_house"
	if interact_type.is_empty():
		interact_type = "device"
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
	if not GameState.candle_lit:
		return StoryDB.get_prompt("device_candle_house")
	if GameState.diary_found and not GameState.diary_dried:
		return StoryDB.get_prompt("device_candle_house_dry")
	return StoryDB.get_prompt("device_candle_house_idle")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.candle_lit:
		if not GameState.has_match:
			dialogue_requested.emit("house_candle_no_match")
			return
		GameState.candle_lit = true
		GameState.notify_changed()
		dialogue_requested.emit("house_candle_lit")
		_on_state_changed()
		return
	if GameState.diary_found and not GameState.diary_dried:
		GameState.diary_dried = true
		GameState.add_clue("house_diary")
		dialogue_requested.emit("house_diary_dried")
		_on_state_changed()
		return
	dialogue_requested.emit("house_candle_idle")


func _on_state_changed() -> void:
	var on := GameState.candle_lit
	var tex_off: Texture2D = load(texture_path_off) if texture_path_off != "" else null
	var tex_on: Texture2D = load(texture_path_on) if texture_path_on != "" else null
	for c in get_children():
		if c is Sprite2D or c is TextureRect:
			c.texture = tex_on if on else tex_off
		elif c is ColorRect:
			c.color = visual_color_on if on else visual_color_off
	monitorable = true


func _ensure_visual() -> void:
	var tex: Texture2D = load(texture_path_off) if texture_path_off != "" else null
	if tex != null:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = true
		sp.texture_filter = 1
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color_off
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

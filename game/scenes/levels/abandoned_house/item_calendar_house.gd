extends Interactable
## item_calendar_house：A 客厅墙面左（86,140）停在冬月初三的旧日历（item，隐藏点 house_calendar）。
## 契约见 CONTRACT.md：object_id / interact_type / get_prompt() / can_interact() / _do_interact()。
## 节点不存状态，是否发现隐藏点一律读写 GameState.hidden_found；文案只走 StoryDB。
## 日历挂在墙上够不着那么高：节点位置仍为关卡表坐标，交互碰撞体下移覆盖可达区。

const HIDDEN_KEY := "house_calendar"

@export var interact_size: Vector2 = Vector2(64, 80)
@export var shape_offset: Vector2 = Vector2(0, 90)
@export var visual_size: Vector2 = Vector2(32, 40)
@export var visual_color: Color = Color(0.85, 0.82, 0.72)
@export var visual_color_found: Color = Color(0.93, 0.90, 0.80)
@export var texture_path: String = "res://assets/art/props/abandoned_house/calendar.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_calendar_house"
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
	return StoryDB.get_prompt("item_calendar_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.hidden_found.has(HIDDEN_KEY):
		GameState.trigger_hidden(HIDDEN_KEY)
		dialogue_requested.emit("house_calendar_lines")
	else:
		dialogue_requested.emit("house_calendar_again")
	_on_state_changed()


func _on_state_changed() -> void:
	# 已发现隐藏点后视觉略亮（贴图走 modulate，占位色块走颜色）
	var found := GameState.hidden_found.has(HIDDEN_KEY)
	var tint := Color(1.08, 1.05, 0.92) if found else Color.WHITE
	for c in get_children():
		if c is Sprite2D or c is TextureRect:
			c.modulate = tint
		elif c is ColorRect:
			(c as ColorRect).color = visual_color_found if found else visual_color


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

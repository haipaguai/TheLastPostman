extends Interactable
## item_calendar_house：客厅最右墙面（铜铃旁）停在冬月初三的旧日历（item，隐藏点 house_calendar）。
## 契约见 CONTRACT.md：object_id / interact_type / get_prompt() / can_interact() / _do_interact()。
## 节点不存状态，是否发现隐藏点一律读写 GameState.hidden_found；文案只走 StoryDB。
## 日历挂在右墙高处够不着：节点位置为关卡表坐标，交互碰撞体下移覆盖可达区。
## 右墙是透视侧墙：visual_quad 给出墙面上的四边形四角（场景坐标 TL,TR,BR,BL）+ visual_uv_rect 整张贴图
## (0,0,32,40)，用 Polygon2D 按 UV 贴合墙面透视；未给 quad 时退回 centered Sprite2D（可用 visual_offset/visual_scale）。

const HIDDEN_KEY := "house_calendar"

@export var interact_size: Vector2 = Vector2(64, 80)
@export var shape_offset: Vector2 = Vector2(0, 90)
@export var visual_size: Vector2 = Vector2(32, 40)
@export var visual_offset: Vector2 = Vector2.ZERO
@export var visual_scale: Vector2 = Vector2.ONE
## 透视贴合（可选，场景坐标）：非空时改用 Polygon2D 按 UV 贴图，忽略 visual_offset / visual_scale。
@export var visual_quad: PackedVector2Array = PackedVector2Array()
@export var visual_uv_rect: Rect2 = Rect2()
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
		if c is ColorRect:
			(c as ColorRect).color = visual_color_found if found else visual_color
		elif c is Sprite2D or c is TextureRect or c is Polygon2D:
			c.modulate = tint


func _ensure_visual() -> void:
	if texture_path != "":
		var tex: Texture2D = load(texture_path)
		if tex != null:
			# 透视贴合：四边形四角（场景坐标）→ 本地坐标 = 场景坐标 - 节点位置
			if visual_quad.size() == 4 and visual_uv_rect.size.x > 0.0 and visual_uv_rect.size.y > 0.0:
				var poly := Polygon2D.new()
				poly.texture = tex
				poly.texture_filter = 1
				poly.polygon = PackedVector2Array([
					visual_quad[0] - position, visual_quad[1] - position,
					visual_quad[2] - position, visual_quad[3] - position,
				])
				var u0: float = visual_uv_rect.position.x
				var v0: float = visual_uv_rect.position.y
				var u1: float = visual_uv_rect.end.x
				var v1: float = visual_uv_rect.end.y
				poly.uv = PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])
				add_child(poly)
				return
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
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect or c is Polygon2D:
			return true
	return false


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

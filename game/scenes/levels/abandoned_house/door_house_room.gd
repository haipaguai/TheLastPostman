extends Interactable
## door_house_room：住宅通用门脚本（房间切换 / 出口跳灯塔）。
## 条件不满足时锁门：弹出 locked 对白；条件满足后切换房间。
## 状态只读写 GameState；文案只走 StoryDB。

@export var prompt_id: String = ""
@export var locked_prompt_id: String = ""
@export var locked_dialogue_id: String = ""
@export var condition: String = ""
@export var target_room: String = ""
@export var target_position: Vector2 = Vector2(100, 300)
@export var enter_flag: String = ""
@export var action: String = "switch"
@export var interact_size: Vector2 = Vector2(56, 80)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 64)
@export var visual_color: Color = Color(0.45, 0.3, 0.18)
@export var texture_path: String = "res://assets/art/props/abandoned_house/door_room_a.png"
## 纯视觉层偏移/缩放：只挪 Sprite2D 外观，交互判定（InteractArea）位置与尺寸不变。
@export var visual_offset: Vector2 = Vector2.ZERO
@export var visual_scale: Vector2 = Vector2.ONE
## false = 不生成门扇贴图，只保留交互判定（用于直接嵌在背景美术里的楼梯口等热区）。
@export var show_visual: bool = true
## 透视门洞（可选）：visual_quad 为门扇主体四角（场景坐标 TL,TR,BR,BL），visual_uv_rect 为贴图内
## 门扇主体 bbox（像素，右/下开区间）。非空时改用 Polygon2D 按 UV 透视贴合，忽略 visual_offset / visual_scale。
@export var visual_quad: PackedVector2Array = PackedVector2Array()
@export var visual_uv_rect: Rect2 = Rect2()


func _ready() -> void:
	if object_id.is_empty():
		object_id = "door_house_room"
	if interact_type.is_empty():
		interact_type = "door"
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
	if show_visual and not _has_visual():
		_ensure_visual()


func _condition_met() -> bool:
	if condition.is_empty():
		return true
	if condition == "letter_2_delivered":
		return GameState.letter_2_delivered
	var value: Variant = GameState.get(condition)
	return value != null and bool(value)


func get_prompt() -> String:
	if _condition_met() or locked_prompt_id.is_empty():
		return StoryDB.get_prompt(prompt_id)
	return StoryDB.get_prompt(locked_prompt_id)


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not _condition_met():
		if locked_dialogue_id != "":
			dialogue_requested.emit(locked_dialogue_id)
		return
	if enter_flag != "":
		GameState.set(enter_flag, true)
		GameState.notify_changed()
	if action == "goto_lighthouse":
		LevelManager.transit_to_level("lighthouse")
		return
	var controller := get_tree().get_first_node_in_group("level_controller")
	if controller != null and controller.has_method("switch_room"):
		controller.call("switch_room", target_room, target_position)


func _ensure_visual() -> void:
	if texture_path != "":
		var tex: Texture2D = load(texture_path)
		if tex != null:
			# 透视贴合：门扇主体四角 → 背景门洞四边形（局部坐标 = 场景坐标 - 节点位置）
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


func _find_child_of_type(node: Node, type_name: String):
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null

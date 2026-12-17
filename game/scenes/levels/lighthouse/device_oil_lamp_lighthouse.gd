extends Interactable
## device_oil_lamp_lighthouse：L1 楼梯口墙面挂式煤油灯（device，主线 #14 传火）。
## 契约：节点不存状态，状态读写 GameState.lamp_lit / has_match；文案只走 StoryDB。
## 无火柴 → 提示手里没有火；有火柴 → 点燃，楼梯与通知可见。

const TEX_OFF := "res://assets/art/props/lighthouse/oil_lamp_off.png"
const TEX_ON := "res://assets/art/props/lighthouse/oil_lamp_on.png"

@export var interact_size: Vector2 = Vector2(48, 80)
@export var shape_offset: Vector2 = Vector2(0, 80)
@export var visual_size: Vector2 = Vector2(32, 48)
## 未点灯时的占位色（暗灰）
@export var visual_color_off: Color = Color(0.32, 0.32, 0.36)
## 点亮时的占位色（暖黄）
@export var visual_color_on: Color = Color(1.0, 0.78, 0.32)

var _tex_off: Texture2D = null
var _tex_on: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_oil_lamp_lighthouse"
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
	_tex_off = load(TEX_OFF)
	_tex_on = load(TEX_ON)
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if not GameState.lamp_lit:
		return StoryDB.get_prompt("device_oil_lamp_lighthouse")
	return StoryDB.get_prompt("device_oil_lamp_lighthouse_lit")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.lamp_lit:
		dialogue_requested.emit("lighthouse_lamp_already")
		return
	if not GameState.has_match:
		dialogue_requested.emit("lighthouse_lamp_no_match")
		return
	GameState.lamp_lit = true
	GameState.notify_changed()
	dialogue_requested.emit("lighthouse_lamp_lit")
	_on_state_changed()


func _build_visual() -> void:
	if _tex_off != null:
		var sp := Sprite2D.new()
		sp.texture = _tex_off
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = -_tex_off.get_size() * 0.5
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color_off
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _on_state_changed() -> void:
	var on := GameState.lamp_lit
	for c in get_children():
		if c is Sprite2D:
			(c as Sprite2D).texture = _tex_on if on else _tex_off
		elif c is ColorRect:
			(c as ColorRect).color = visual_color_on if on else visual_color_off
	monitorable = true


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

extends Interactable
## device_mirror_lighthouse：L2 灯室 (300,280) 落地黄铜反光镜（device，主线 #15）。
## 契约：节点不存状态，状态读写 GameState.lighthouse_powered / mirror_angle / mirror_aimed；文案只走 StoryDB。
## 通电后每交互一次 mirror_angle +1，满 3 格对齐值班台；光斑（light_spot）位置由集成者负责，本脚本只管占位视觉转向。

const TEX_MIRROR := "res://assets/art/props/lighthouse/mirror_stand.png"

@export var interact_size: Vector2 = Vector2(40, 40)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(40, 40)
## 通电后占位色（黄铜）
@export var visual_color: Color = Color(0.72, 0.6, 0.3)
## 未通电时占位色（灰暗）
@export var visual_color_dark: Color = Color(0.35, 0.33, 0.28)

var _tex_mirror: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_mirror_lighthouse"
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
	_tex_mirror = load(TEX_MIRROR)
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if not GameState.lighthouse_powered:
		return StoryDB.get_prompt("device_mirror_lighthouse_dark")
	if GameState.mirror_aimed or GameState.mirror_angle >= 3:
		return StoryDB.get_prompt("device_mirror_lighthouse_aimed")
	return StoryDB.get_prompt("device_mirror_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.lighthouse_powered:
		dialogue_requested.emit("lighthouse_mirror_dark")
		return
	if GameState.mirror_angle >= 3:
		if not GameState.mirror_aimed:
			GameState.mirror_aimed = true
			GameState.notify_changed()
			_on_state_changed()
			dialogue_requested.emit("lighthouse_mirror_aimed_lines")
		else:
			dialogue_requested.emit("lighthouse_mirror_aimed_again")
		return
	GameState.mirror_angle += 1
	if GameState.mirror_angle >= 3:
		GameState.mirror_aimed = true
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_mirror_aimed_lines")
	else:
		GameState.notify_changed()
		if GameState.mirror_angle == 1:
			dialogue_requested.emit("lighthouse_mirror_turn_1")
		elif GameState.mirror_angle == 2:
			dialogue_requested.emit("lighthouse_mirror_turn_2")
	_on_state_changed()


func _build_visual() -> void:
	if _tex_mirror != null:
		var sp := Sprite2D.new()
		sp.texture = _tex_mirror
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = -_tex_mirror.get_size() * 0.5
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _on_state_changed() -> void:
	var powered := GameState.lighthouse_powered
	var angle_rad := deg_to_rad(90.0 * GameState.mirror_angle)
	for c in get_children():
		if c is Sprite2D:
			# 只旋转视觉子节点，不旋转自身 position / 碰撞体，保证可被交互
			c.rotation = angle_rad
			c.modulate = Color.WHITE if powered else Color(0.55, 0.55, 0.55)
		elif c is ColorRect:
			# 只旋转视觉子节点，不旋转自身 position / 碰撞体，保证可被交互
			c.rotation = angle_rad
			c.color = visual_color if powered else visual_color_dark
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

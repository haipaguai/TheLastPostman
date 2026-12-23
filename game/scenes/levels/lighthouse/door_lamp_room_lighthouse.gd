extends Interactable
## door_lamp_room_lighthouse：L1 ↔ L2 灯室楼梯门（door）。
## 方向由导出 target_room / target_position 配置（L1 实例 → L2，L2 实例 → L1）。
## v2：L1 上楼口软门禁（火柴 + 灯油带齐才放行）；target_room=="L1" 分支保留原逻辑；文案只走 StoryDB。

const TEX_DOOR := "res://assets/art/props/abandoned_house/door_room_a.png"

@export var target_room: String = ""
@export var target_position: Vector2 = Vector2(90, 300)
@export var interact_size: Vector2 = Vector2(64, 96)
@export var shape_offset: Vector2 = Vector2.ZERO
## 自定义贴图（空串 = 沿用 TEX_DOOR）
@export var visual_texture: String = ""
@export var visual_offset: Vector2 = Vector2.ZERO
@export var visual_scale: Vector2 = Vector2.ONE
## true 时只保留交互区、不生成门贴图（用于把交互点挪到背景里已画好的楼梯口等位置）
@export var hide_visual: bool = false

var _tex_door: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "door_lamp_room_lighthouse"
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
	if not visual_texture.is_empty() and ResourceLoader.exists(visual_texture):
		_tex_door = load(visual_texture)
	else:
		_tex_door = load(TEX_DOOR)
	if not hide_visual and not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if target_room == "L1":
		return StoryDB.get_prompt("door_lamp_room_lighthouse_down")
	return StoryDB.get_prompt("door_lamp_room_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	var controller := get_tree().get_first_node_in_group("level_controller")
	# L1 上楼口软门禁：火柴 + 灯油两样带齐才放行，否则只给提示独白（防上楼后回不来）
	if target_room == "L2":
		var ready := (GameState.has_match or GameState.wick_lit) and (GameState.has_lighthouse_oil or GameState.oil_poured)
		if not ready:
			dialogue_requested.emit("lighthouse_stairs_blocked_lines")
			return
	if controller != null and controller.has_method("switch_room"):
		controller.call("switch_room", target_room, target_position)


func _build_visual() -> void:
	if _tex_door == null:
		return
	var sp := Sprite2D.new()
	sp.texture = _tex_door
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = visual_offset - _tex_door.get_size() * 0.5 * visual_scale
	sp.scale = visual_scale
	add_child(sp)


func _on_state_changed() -> void:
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

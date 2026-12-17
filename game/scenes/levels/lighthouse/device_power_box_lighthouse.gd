extends Interactable
## device_power_box_lighthouse：灯塔一层墙上的铁皮配电箱（device，L2 主线 #7 合成保险丝 + #21 接线入口）。
## 契约：节点不存状态，状态读写 GameState.has_copper_wire / has_fuse_tube / has_fuse / fuse_installed / wire_linked / lighthouse_powered；文案只走 StoryDB。
## 流程：缺料 → 铜丝+空管合成保险丝 → 装入配电箱 → 打开 3×3 接线面板（L3 脚本）→ 塔灯通电。

const TEX_OFF := "res://assets/art/props/lighthouse/power_switch_off.png"
const TEX_ON := "res://assets/art/props/lighthouse/power_switch_on.png"
const TEX_FUSE := "res://assets/art/props/lighthouse/fuse.png"

@export var interact_size: Vector2 = Vector2(56, 80)
@export var shape_offset: Vector2 = Vector2(0, 60)
@export var visual_size: Vector2 = Vector2(32, 32)
## 未通电占位色（铁皮灰）
@export var visual_color_off: Color = Color(0.4, 0.42, 0.45)
## 通电占位色（暖绿）
@export var visual_color_on: Color = Color(0.55, 0.85, 0.55)

var _tex_off: Texture2D = null
var _tex_on: Texture2D = null
var _tex_fuse: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_power_box_lighthouse"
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
	_tex_fuse = load(TEX_FUSE)
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.lighthouse_powered:
		return StoryDB.get_prompt("device_power_box_lighthouse_done")
	if GameState.fuse_installed:
		return StoryDB.get_prompt("device_power_box_lighthouse_wire")
	if GameState.has_fuse:
		return StoryDB.get_prompt("device_power_box_lighthouse_install")
	if GameState.has_copper_wire and GameState.has_fuse_tube:
		return StoryDB.get_prompt("device_power_box_lighthouse_craft")
	return StoryDB.get_prompt("device_power_box_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.lighthouse_powered:
		dialogue_requested.emit("lighthouse_power_done_lines")
		return
	if GameState.fuse_installed:
		if not GameState.wire_linked:
			_open_wire_panel()
		else:
			dialogue_requested.emit("lighthouse_power_done_lines")
		return
	if GameState.has_fuse:
		GameState.fuse_installed = true
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_fuse_installed")
		_on_state_changed()
		return
	if GameState.has_copper_wire and GameState.has_fuse_tube:
		GameState.has_fuse = true
		GameState.has_copper_wire = false
		GameState.has_fuse_tube = false
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_fuse_crafted")
		_on_state_changed()
		return
	dialogue_requested.emit("lighthouse_power_missing")


func _open_wire_panel() -> void:
	var panel_script = load("res://scenes/levels/lighthouse/device_wire_panel_lighthouse.gd")
	if panel_script != null:
		var panel = panel_script.new()
		add_child(panel)
		if panel.has_method("open_panel"):
			panel.call("open_panel")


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


func _state_texture() -> Texture2D:
	if GameState.lighthouse_powered:
		return _tex_on
	if GameState.fuse_installed:
		return _tex_fuse
	return _tex_off


func _on_state_changed() -> void:
	var on := GameState.lighthouse_powered
	for c in get_children():
		if c is Sprite2D:
			var tex := _state_texture()
			c.texture = tex
			if tex != null:
				c.position = -tex.get_size() * 0.5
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

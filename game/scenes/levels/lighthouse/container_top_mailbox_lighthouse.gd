extends Interactable
## container_top_mailbox_lighthouse：L3 塔顶信箱（container，#23 结局闪回 + H3 提前开信箱分支）。
## 契约：节点不存状态，状态读写 GameState；文案只走 StoryDB。

signal ending_finished

const TEX_MAILBOX := "res://assets/art/props/lighthouse/mailbox_top.png"

@export var interact_size: Vector2 = Vector2(64, 80)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 48)
@export var visual_color: Color = Color(0.45, 0.4, 0.35)

var _playing: bool = false
var _overlay: CanvasLayer = null
var _flashback_block: ColorRect = null
var _flashback_label: Label = null
var _subtitle: Label = null
var _final_label: Label = null

var _tex_mailbox: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_top_mailbox_lighthouse"
	if interact_type.is_empty():
		interact_type = "container"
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
	_tex_mailbox = load(TEX_MAILBOX)
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.letter_3_delivered:
		return ""
	if not GameState.letter_3_found:
		return StoryDB.get_prompt("container_top_mailbox_lighthouse_look")
	return StoryDB.get_prompt("container_top_mailbox_lighthouse")


func can_interact() -> bool:
	return not GameState.letter_3_delivered and not _playing


func _do_interact() -> void:
	if GameState.letter_3_delivered or _playing:
		return
	# H3：未拿到第三封信先上塔顶开信箱
	if not GameState.letter_3_found:
		if GameState.trigger_hidden("lighthouse_mailbox_early"):
			dialogue_requested.emit("lighthouse_mailbox_early_lines")
		else:
			dialogue_requested.emit("lighthouse_mailbox_early_again")
		return
	_play_ending()


func _play_ending() -> void:
	_playing = true
	dialogue_requested.emit("lighthouse_mailbox_placed_lines")

	_ensure_overlay()
	_overlay.visible = true
	_subtitle.text = StoryDB.get_ui("lighthouse_ending_flashback")
	var c := get_tree().get_first_node_in_group("level_controller")
	if c != null and c.has_method("set_modal_open"):
		c.call("set_modal_open", true)

	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree():
		return

	_flashback_block.visible = false
	_flashback_label.visible = false
	_final_label.text = StoryDB.get_ui("lighthouse_ending_subtitle")
	_final_label.visible = true

	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return

	GameState.letter_3_delivered = true
	GameState.game_completed = true
	GameState.notify_changed()
	_overlay.visible = false
	_playing = false
	if c != null and c.has_method("set_modal_open"):
		c.call("set_modal_open", false)
	_on_state_changed()
	ending_finished.emit()


func _build_visual() -> void:
	if _tex_mailbox != null:
		var sp := Sprite2D.new()
		sp.texture = _tex_mailbox
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = -_tex_mailbox.get_size() * 0.5
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _on_state_changed() -> void:
	var color: Color = visual_color
	if GameState.letter_3_delivered:
		color = Color(0.3, 0.27, 0.24, 0.5)
	for child in get_children():
		if child is Sprite2D:
			(child as Sprite2D).modulate = Color(1.0, 1.0, 1.0, 0.5) if GameState.letter_3_delivered else Color.WHITE
		elif child is ColorRect:
			child.color = color
	if GameState.letter_3_delivered:
		set_deferred("monitorable", false)
	else:
		set_deferred("monitorable", true)


func _ensure_overlay() -> void:
	if _overlay != null:
		return
	_overlay = CanvasLayer.new()
	_overlay.layer = 20
	_overlay.visible = false
	add_child(_overlay)

	var mask := ColorRect.new()
	mask.size = Vector2(640, 360)
	mask.color = Color(0.01, 0.01, 0.02, 0.96)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(mask)

	_flashback_block = ColorRect.new()
	_flashback_block.size = Vector2(240, 120)
	_flashback_block.position = Vector2(200, 120)
	_flashback_block.color = Color(0.35, 0.28, 0.18, 1.0)
	_flashback_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_flashback_block)

	_flashback_label = Label.new()
	_flashback_label.position = Vector2(20, 48)
	_flashback_label.size = Vector2(200, 24)
	_flashback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.add_child(_flashback_label)

	_subtitle = Label.new()
	_subtitle.position = Vector2(40, 300)
	_subtitle.size = Vector2(560, 32)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.add_child(_subtitle)

	_final_label = Label.new()
	_final_label.position = Vector2(40, 150)
	_final_label.size = Vector2(560, 60)
	_final_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_label.add_theme_font_size_override("font_size", 32)
	_final_label.visible = false
	_overlay.add_child(_final_label)


func _find_collision_shape() -> CollisionShape2D:
	for child in get_children():
		if child is CollisionShape2D:
			return child
	return null


func _has_visual() -> bool:
	for child in get_children():
		if child is ColorRect or child is Label or child is Sprite2D or child is TextureRect:
			return true
	return false

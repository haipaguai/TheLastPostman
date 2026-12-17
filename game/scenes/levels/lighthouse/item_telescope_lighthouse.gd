extends Interactable
## item_telescope_lighthouse：L2 窗边望远镜（item，#3 Superliminal 强制透视对齐隐藏点）。
## 契约：节点不存状态，成败一律读写 GameState；文案只走 StoryDB。
## 未通电时给出黑暗对白；通电后进入模态望远镜视野，三档横移，angle==2 船灯对齐窗框缺口触发隐藏点。

const TEX_TELESCOPE := "res://assets/art/props/lighthouse/telescope.png"

@export var interact_size: Vector2 = Vector2(48, 32)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(48, 32)
@export var visual_color: Color = Color(0.66, 0.55, 0.32)

## 三档视野横移偏移（x 像素）
const _VIEW_OFFSETS: Array[float] = [0.0, -60.0, -120.0]

var _layer: CanvasLayer = null
var _sea_layer: Control = null
var _caption_label: Label = null
var _is_open: bool = false

var _tex_telescope: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_telescope_lighthouse"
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
	_tex_telescope = load(TEX_TELESCOPE)
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if not GameState.lighthouse_powered:
		return StoryDB.get_prompt("item_telescope_lighthouse_dark")
	return StoryDB.get_prompt("item_telescope_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.lighthouse_powered:
		dialogue_requested.emit("lighthouse_telescope_dark")
		return
	_open_view()


func _build_visual() -> void:
	if _tex_telescope != null:
		var sp := Sprite2D.new()
		sp.texture = _tex_telescope
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = -_tex_telescope.get_size() * 0.5
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _on_state_changed() -> void:
	monitorable = true


# ── 模态视野叠层 ──

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 20
	_layer.visible = false
	add_child(_layer)

	# 全屏底
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.06, 0.12, 1.0)
	bg.position = Vector2.ZERO
	bg.size = Vector2(640, 360)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bg)

	# 海景层（随档位整体横移）
	_sea_layer = Control.new()
	_sea_layer.position = Vector2.ZERO
	_sea_layer.size = Vector2(640, 360)
	_sea_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_sea_layer)

	# 海平线
	var horizon := ColorRect.new()
	horizon.color = Color(0.06, 0.12, 0.2, 1.0)
	horizon.position = Vector2(0, 250)
	horizon.size = Vector2(640, 80)
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sea_layer.add_child(horizon)

	# 远处船灯（angle==2 时随海景层落到窗框缺口正中）
	var lamp := ColorRect.new()
	lamp.color = Color(1.0, 0.9, 0.5)
	lamp.position = Vector2(440, 185)
	lamp.size = Vector2(10, 10)
	lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sea_layer.add_child(lamp)

	# 近处窗框（静态，4 段 ColorRect 拼出中空矩形，缺口中心 320,190）
	var frame_color := Color(0.4, 0.32, 0.18, 1.0)
	var frame_left := ColorRect.new()
	frame_left.color = frame_color
	frame_left.position = Vector2(260, 100)
	frame_left.size = Vector2(16, 180)
	frame_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(frame_left)
	var frame_right := ColorRect.new()
	frame_right.color = frame_color
	frame_right.position = Vector2(364, 100)
	frame_right.size = Vector2(16, 180)
	frame_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(frame_right)
	var frame_top := ColorRect.new()
	frame_top.color = frame_color
	frame_top.position = Vector2(260, 100)
	frame_top.size = Vector2(120, 16)
	frame_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(frame_top)
	var frame_bottom := ColorRect.new()
	frame_bottom.color = frame_color
	frame_bottom.position = Vector2(260, 264)
	frame_bottom.size = Vector2(120, 16)
	frame_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(frame_bottom)

	# 顶部标题
	var title := Label.new()
	title.text = StoryDB.get_ui("lighthouse_telescope_title")
	title.position = Vector2(20, 16)
	title.size = Vector2(600, 24)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(title)

	# 底部操作提示
	var hint := Label.new()
	hint.text = StoryDB.get_ui("lighthouse_telescope_hint")
	hint.position = Vector2(20, 42)
	hint.size = Vector2(600, 20)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(hint)

	# 底部字幕
	_caption_label = Label.new()
	_caption_label.position = Vector2(20, 320)
	_caption_label.size = Vector2(600, 24)
	_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_caption_label)


func _open_view() -> void:
	if _layer == null:
		_build_ui()
	_is_open = true
	_layer.visible = true
	_refresh_view()
	var c := get_tree().get_first_node_in_group("level_controller")
	if c != null and c.has_method("set_modal_open"):
		c.call("set_modal_open", true)


func _close_view() -> void:
	_is_open = false
	if _layer != null:
		_layer.visible = false
	var c := get_tree().get_first_node_in_group("level_controller")
	if c != null and c.has_method("set_modal_open"):
		c.call("set_modal_open", false)


func _refresh_view() -> void:
	var angle: int = clampi(GameState.telescope_angle, 0, _VIEW_OFFSETS.size() - 1)
	_sea_layer.position.x = _VIEW_OFFSETS[angle]
	if angle == 2:
		_caption_label.text = StoryDB.get_ui("lighthouse_telescope_msg_aligned")
	else:
		_caption_label.text = StoryDB.get_ui("lighthouse_telescope_msg_blur")


func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if GameState.telescope_angle < 2:
			GameState.telescope_angle += 1
			if GameState.telescope_angle == 2:
				GameState.trigger_hidden("lighthouse_telescope")
			GameState.notify_changed()
			_refresh_view()
		else:
			_close_view()


func _find_collision_shape() -> CollisionShape2D:
	for c in get_children():
		if c is CollisionShape2D:
			return c
	return null


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false

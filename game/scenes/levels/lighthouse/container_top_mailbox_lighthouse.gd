extends Interactable
## container_top_mailbox_lighthouse：L3 塔顶信箱（container，#23 结局闪回 + H3 提前开信箱分支）。
## 契约：节点不存状态，状态读写 GameState；文案只走 StoryDB。

signal ending_finished

const TEX_MAILBOX := "res://assets/art/props/lighthouse/mailbox_top.png"
const FLASHBACK_TEX := "res://assets/art/epilogue/flashback_01_old_keeper.png"
const FILM_SHADER := "res://assets/shaders/old_film_overlay.gdshader"
const FLASH_FADE_IN := 0.5
const FLASH_HOLD := 0.85
const FLASH_FADE_OUT := 0.45
const FINAL_HOLD := 1.2
const FLASH_ZOOM := 1.035

@export var interact_size: Vector2 = Vector2(64, 80)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 48)
@export var visual_color: Color = Color(0.45, 0.4, 0.35)

var _playing: bool = false
var _overlay: CanvasLayer = null
var _flash_slide: TextureRect = null
var _film: ColorRect = null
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
	# 防御复位：第二次播放时把可见性 / 透明度 / 缩放全部拉回初始态
	_flash_slide.visible = true
	_film.visible = true
	_subtitle.visible = true
	_flash_slide.modulate = Color(1, 1, 1, 0)
	_film.modulate = Color(1, 1, 1, 0)
	_subtitle.modulate = Color(1, 1, 1, 0)
	_flash_slide.scale = Vector2.ONE
	_final_label.visible = false
	_overlay.visible = true
	var c := get_tree().get_first_node_in_group("level_controller")
	if c != null and c.has_method("set_modal_open"):
		c.call("set_modal_open", true)

	# 淡入 0.5s：三条透明度并行；同时另起一条 1.8s 缓慢推近到 FLASH_ZOOM
	var tw_in := create_tween()
	tw_in.set_parallel(true)
	tw_in.set_ease(Tween.EASE_OUT)
	tw_in.set_trans(Tween.TRANS_SINE)
	tw_in.tween_property(_flash_slide, "modulate:a", 1.0, FLASH_FADE_IN)
	tw_in.tween_property(_film, "modulate:a", 1.0, FLASH_FADE_IN)
	tw_in.tween_property(_subtitle, "modulate:a", 1.0, FLASH_FADE_IN)
	var tw_zoom := create_tween()
	tw_zoom.tween_property(_flash_slide, "scale", Vector2(FLASH_ZOOM, FLASH_ZOOM),
		FLASH_FADE_IN + FLASH_HOLD + FLASH_FADE_OUT)
	await get_tree().create_timer(FLASH_FADE_IN).timeout
	if not is_inside_tree():
		return

	await get_tree().create_timer(FLASH_HOLD).timeout
	if not is_inside_tree():
		return

	# 淡出 0.45s：三条透明度并行回 0
	var tw_out := create_tween()
	tw_out.set_parallel(true)
	tw_out.set_ease(Tween.EASE_OUT)
	tw_out.set_trans(Tween.TRANS_SINE)
	tw_out.tween_property(_flash_slide, "modulate:a", 0.0, FLASH_FADE_OUT)
	tw_out.tween_property(_film, "modulate:a", 0.0, FLASH_FADE_OUT)
	tw_out.tween_property(_subtitle, "modulate:a", 0.0, FLASH_FADE_OUT)
	await get_tree().create_timer(FLASH_FADE_OUT).timeout
	if not is_inside_tree():
		return

	_flash_slide.visible = false
	_film.visible = false
	_subtitle.visible = false
	_final_label.modulate = Color.WHITE
	_final_label.visible = true

	await get_tree().create_timer(FINAL_HOLD).timeout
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

	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.position = Vector2.ZERO
	bg.size = Vector2(640, 360)
	bg.color = Color(0.01, 0.01, 0.02, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(bg)

	_flash_slide = TextureRect.new()
	_flash_slide.name = "FlashSlide"
	_flash_slide.position = Vector2.ZERO
	_flash_slide.size = Vector2(640, 360)
	_flash_slide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flash_slide.stretch_mode = TextureRect.STRETCH_SCALE
	_flash_slide.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_flash_slide.pivot_offset = Vector2(320, 180)
	_flash_slide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(FLASHBACK_TEX):
		_flash_slide.texture = load(FLASHBACK_TEX) as Texture2D
	else:
		_flash_slide.texture = null
		push_warning("ContainerTopMailbox: 闪回插画缺失 %s" % FLASHBACK_TEX)
	_overlay.add_child(_flash_slide)

	_film = ColorRect.new()
	_film.name = "FilmOverlay"
	_film.position = Vector2.ZERO
	_film.size = Vector2(640, 360)
	_film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(FILM_SHADER):
		var mat := ShaderMaterial.new()
		mat.shader = load(FILM_SHADER) as Shader
		_film.material = mat
	_overlay.add_child(_film)

	_subtitle = Label.new()
	_subtitle.name = "Subtitle"
	_subtitle.position = Vector2(40, 296)
	_subtitle.size = Vector2(560, 40)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_font_size_override("font_size", 16)
	_subtitle.add_theme_color_override("font_color", Color(0.94, 0.9, 0.79, 1))
	_subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_subtitle.add_theme_constant_override("outline_size", 4)
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_subtitle)

	_final_label = Label.new()
	_final_label.name = "FinalLabel"
	_final_label.position = Vector2(40, 150)
	_final_label.size = Vector2(560, 60)
	_final_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_final_label.add_theme_font_size_override("font_size", 32)
	_final_label.visible = false
	_final_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_final_label)

	_subtitle.text = StoryDB.get_ui("lighthouse_ending_flashback")
	_final_label.text = StoryDB.get_ui("lighthouse_ending_subtitle")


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

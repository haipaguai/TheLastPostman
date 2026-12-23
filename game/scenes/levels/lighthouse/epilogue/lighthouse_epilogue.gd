extends CanvasLayer
## 灯塔关「尾章」：投信结局字幕「都送到了。」之后的独立片尾场景（由 LevelManager.enter_epilogue() 黑屏切入）。
## 流程：两张 640×360 插画（淡入 0.9s → 停留 4.2s → 淡出 0.8s + 极轻微推近 + 老胶片叠加，沿用序章片头 IntroSlides 的观感）
##   → 片尾结算卡（全篇完 / 评级 / 用时 / 隐藏点）→ 按交互键返回主菜单（transit_to_main_menu，无「行动中」字样）。
## 交互：交互键 / Esc / 鼠标左键 跳过当前一张；结算卡出现 0.5s 后 交互键 / Esc 返回主菜单。
## 评级口径与灯塔关一致：隐藏点 4 个（lighthouse_notice / lighthouse_symbols / lighthouse_window / lighthouse_flag）。

const SLIDES: Array[Dictionary] = [
	{"tex": "res://assets/art/epilogue/epilogue_01_lighthouse_sea.png", "sub": "lighthouse_epilogue_subtitle_1"},
	{"tex": "res://assets/art/epilogue/epilogue_02_muddy_road.png", "sub": "lighthouse_epilogue_subtitle_2"},
]
const HIDDEN_KEYS: Array = ["lighthouse_notice", "lighthouse_symbols", "lighthouse_window", "lighthouse_flag"]
const RESULT_T_A: float = 180.0
const RESULT_T_B: float = 360.0

const FADE_IN: float = 0.9
const HOLD: float = 4.2
const FADE_OUT: float = 0.8
const ZOOM: float = 1.035
const TOTAL: float = FADE_IN + HOLD + FADE_OUT
const END_INPUT_DELAY_MS: int = 500

@onready var _slide: TextureRect = $Slide
@onready var _film: ColorRect = $FilmOverlay
@onready var _subtitle: Label = $Subtitle
@onready var _skip_hint: Label = $SkipHint
@onready var _end_card: Control = $EndCard
@onready var _end_title: Label = $EndCard/EndTitle
@onready var _end_rating: Label = $EndCard/EndRating
@onready var _end_detail: Label = $EndCard/EndDetail
@onready var _end_hint: Label = $EndCard/EndHint

## "slide"（插画轮播）/ "end"（片尾结算卡）/ "leaving"（正在回主菜单）
var _phase: String = "slide"
var _index: int = 0
var _time: float = 0.0
var _end_shown_at: int = 0


func _ready() -> void:
	LevelManager.timer_paused = true
	_end_card.visible = false
	_end_card.modulate = Color(1, 1, 1, 0)
	_skip_hint.text = StoryDB.get_ui("lighthouse_epilogue_skip_hint")
	_load_slide(0)


func _load_slide(index: int) -> void:
	_index = index
	_time = 0.0
	_phase = "slide"
	var data: Dictionary = SLIDES[index]
	var path: String = String(data["tex"])
	if ResourceLoader.exists(path):
		_slide.texture = load(path) as Texture2D
	else:
		_slide.texture = null
		push_warning("LighthouseEpilogue: 插画缺失 %s" % path)
	_slide.modulate = Color(1, 1, 1, 0)
	_slide.scale = Vector2.ONE
	_slide.pivot_offset = Vector2(320, 180)
	# 老胶片叠加层（颗粒/雪花/扫描线/暗角）随插画一起淡入淡出，两卡之间回到纯黑
	_film.modulate = Color(1, 1, 1, 0)
	_subtitle.text = StoryDB.get_ui(String(data["sub"]))
	_subtitle.modulate = Color(1, 1, 1, 0)
	_skip_hint.modulate = Color(1, 1, 1, 0)


func _process(delta: float) -> void:
	if _phase != "slide":
		return
	_time += delta
	var raw: float = 1.0
	if _time <= FADE_IN:
		raw = _time / FADE_IN
	elif _time > FADE_IN + HOLD:
		raw = 1.0 - clampf((_time - FADE_IN - HOLD) / FADE_OUT, 0.0, 1.0)
	var a: float = smoothstep(0.0, 1.0, clampf(raw, 0.0, 1.0))
	_slide.modulate = Color(1, 1, 1, a)
	_film.modulate = Color(1, 1, 1, a)
	_subtitle.modulate = Color(1, 1, 1, a)
	_skip_hint.modulate = Color(1, 1, 1, 0.55 * a)
	# 缓入缓出的极缓慢推近，避免画面边缘出现突兀位移/抖动
	var zoom_t: float = smoothstep(0.0, 1.0, clampf(_time / TOTAL, 0.0, 1.0))
	var z: float = 1.0 + (ZOOM - 1.0) * zoom_t
	_slide.scale = Vector2(z, z)
	if _time >= TOTAL:
		_advance()


## 当前插画结束（自然播完或被跳过）：切下一张，或进入片尾结算卡
func _advance() -> void:
	if _phase != "slide":
		return
	if _index + 1 < SLIDES.size():
		_load_slide(_index + 1)
	else:
		_show_end_card()


func _show_end_card() -> void:
	BgmManager.fade_out_and_stop(2.0)
	_phase = "end"
	_slide.visible = false
	_film.visible = false
	_subtitle.visible = false
	_skip_hint.visible = false
	var hits: int = 0
	for key in HIDDEN_KEYS:
		if GameState.hidden_found.has(key):
			hits += 1
	var rating: String = LevelManager.compute_rating(HIDDEN_KEYS, HIDDEN_KEYS.size(), RESULT_T_A, RESULT_T_B)
	_end_title.text = StoryDB.get_ui("result_lighthouse_done")
	if _end_title.text.is_empty():
		_end_title.text = "全篇完"
	_end_rating.text = _fmt("rating_title", "评级 {0}", [rating])
	_end_detail.text = _fmt("rating_detail", "用时 {0} 秒 · 隐藏 {1}/{2}",
		[int(round(LevelManager.elapsed_time)), hits, HIDDEN_KEYS.size()])
	_end_hint.text = StoryDB.get_ui("lighthouse_epilogue_hint")
	_end_card.visible = true
	_end_shown_at = Time.get_ticks_msec()
	var tw: Tween = create_tween()
	tw.tween_property(_end_card, "modulate", Color(1, 1, 1, 1), 0.6)


func _fmt(key: String, fallback: String, args: Array) -> String:
	var s: String = StoryDB.get_ui(key)
	if s.is_empty():
		s = fallback
	# 与 HUD.show_result 同口径：ui 文案用 {0}/{1} 占位，走 String.format
	return s.format(args)


func _is_advance_event(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("interact") or event.keycode == KEY_ESCAPE:
			return true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		return true
	return false


func _input(event: InputEvent) -> void:
	if _phase == "leaving":
		return
	# 进场黑幕淡出（LevelManager 转场）期间不接受输入
	if LevelManager.is_input_blocked():
		return
	if not _is_advance_event(event):
		return
	if _phase == "slide":
		_advance()
	elif _phase == "end":
		if Time.get_ticks_msec() - _end_shown_at < END_INPUT_DELAY_MS:
			return
		_leaving()
	get_viewport().set_input_as_handled()


## 片尾结算 → 回主菜单：黑屏淡出（无「行动中」字样）→ main_menu
func _leaving() -> void:
	_phase = "leaving"
	LevelManager.transit_to_main_menu(0.35, 0.35, 0.28, false)
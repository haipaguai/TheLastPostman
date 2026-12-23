extends Node
## 开发者模式调试面板（自动加载 DevPanel）：F9 随时开关；主菜单与游戏内暂停菜单也有入口按钮。
## 功能：关卡/房间/分段跳转、当前关快捷（跳过/回上一关/重置）、GameState 状态开关、玩家坐标/计时调试、存档抑制。
## 约束：不污染正常游玩与正式存档——打开面板即暂停计时并锁玩家输入、默认抑制自动存档（仅"手动写入存档"才写 save.json）。
## 所有界面文字来自 StoryDB ui（dev_* key），不硬编码中文。

const LEVEL_ORDER: Array[String] = ["old_post_office", "forest", "abandoned_house", "lighthouse"]
const HOUSE_ROOMS: Array[String] = ["F1", "F1K", "F2", "F2L", "F2R", "F3", "F3R"]
const LIGHTHOUSE_FLOORS: Array[String] = ["L1", "L2", "L3"]
const TABS: Array[String] = ["jump", "level", "state", "player"]

## 每个关卡可调试的 GameState 字段（ints 的值为最大档位，点击循环 +1）
const LEVEL_FIELDS: Dictionary = {
	"old_post_office": {
		"bools": ["prologue_done", "has_lens", "office_sign_moved"],
		"letters": ["letter_01", "letter_02", "letter_03"],
		"ints": {},
		"hidden": ["office_front_door", "office_route_map", "office_rule_sign"],
		"clues": ["office_lens", "office_route_map", "office_word_plate", "office_rule_sign"],
		"words": [],
	},
	"forest": {
		"bools": ["forest_box_opened", "has_plank_forest", "forest_roof_requested", "forest_ladder_found",
			"forest_ladder_placed", "forest_on_roof", "forest_roof_repaired", "forest_leak_1",
			"forest_puzzle_done", "letter_1_delivered", "xiulan_talked",
			"sign_read", "has_wood", "bridge_repaired",
			"forest_photo_done", "forest_photo_picked_1", "forest_photo_picked_2", "forest_photo_picked_3",
			"forest_photo_picked_4", "forest_photo_picked_5", "forest_photo_picked_6"],
		"letters": [],
		"ints": {"crate_pushed": 2, "bridge_crank": 3, "forest_photo_pieces": 6},
		"hidden": ["forest_notice", "forest_net", "forest_stove", "forest_photo"],
		"clues": ["forest_sign"],
		"words": [],
	},
	"abandoned_house": {
		"bools": ["family_photo_found", "has_match", "candle_lit", "diary_found", "diary_dried",
			"diary_complete", "correct_room_found", "chime_heard", "box_latch_open", "box_lid_open",
			"house_passage_open", "letter_2_delivered"],
		"letters": [],
		"ints": {},
		"hidden": ["house_quilt", "house_ticket", "house_calendar", "house_passage", "house_diary_complete"],
		"clues": ["house_photo_group", "house_photo_2", "house_overlay_scarf", "house_photo_3",
			"house_overlay_room", "house_word_quilt", "house_word_pillow", "house_chime",
			"house_word_box", "house_diary", "house_diary_wet", "house_word_frame"],
		"words": ["相框", "木盒", "被子", "枕头"],
	},
	"lighthouse": {
		"bools": ["lighthouse_closet_open", "has_lighthouse_oil", "oil_poured", "wick_lit",
			"lighthouse_match_taken", "lighthouse_chess_solved", "lighthouse_powered", "mirror_aimed", "log_page_folded",
			"letter_3_found", "letter_3_delivered", "game_completed"],
		"letters": [],
		"ints": {"lens_turns": 4, "symbols_solved": 3},
		"hidden": ["lighthouse_notice", "lighthouse_symbols", "lighthouse_window", "lighthouse_flag"],
		"clues": ["lighthouse_handover", "lighthouse_map", "lighthouse_log_signs", "symbol_sea", "symbol_boat", "symbol_shore"],
		"words": [],
	},
}

var _is_open: bool = false
var _layer: CanvasLayer = null
var _root: Control = null
var _tab_buttons: Dictionary = {}
var _pages: Dictionary = {}
var _tab: String = "jump"
var _state_level: String = ""
var _scroll: ScrollContainer = null
var _footer_status: Label = null
var _save_btn: Button = null
var _player_info: Label = null
var _player_info2: Label = null
var _timer_btn: Button = null
var _x_input: LineEdit = null
var _telemetry_info: Label = null
var _telemetry_msg: Label = null
var _refresh_acc: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func is_open() -> bool:
	return _is_open


# ── 开关 ────────────────────────────────────────────────────────

func toggle_panel() -> void:
	if _is_open:
		close_panel()
	else:
		open_panel()


func open_panel(tab: String = "") -> void:
	if _is_open:
		return
	if tab != "" and TABS.has(tab):
		_tab = tab
	# 状态页默认跟随当前所在关卡（不在关卡中时保持上次选择）
	var cur_key: String = _current_key()
	if cur_key != "":
		_state_level = cur_key
	var hud: Node = _get_hud()
	if hud != null and bool(hud.get("_pause_open")):
		hud.call("_force_close_pause")
	# 调试期间默认暂停自动存档（不污染正式 save.json）；计时暂停、玩家锁输入
	LevelManager.set_save_suppressed(true)
	LevelManager.set_timer_paused(true)
	var p: Node = _get_player()
	if p != null and p.has_method("set_input_enabled"):
		p.call("set_input_enabled", false)
	_is_open = true
	# 打开开发者面板即标记为调试会话：本会话后续事件 is_dev=true
	var tel: Node = get_node_or_null("/root/Telemetry")
	if tel != null and tel.has_method("mark_dev_session"):
		tel.call("mark_dev_session")
	_layer.visible = true
	_select_tab(_tab)
	_refresh_footer()
	if _footer_status != null:
		_footer_status.text = StoryDB.get_ui("dev_ready")
	_grab_tab_focus.call_deferred()


func close_panel() -> void:
	if not _is_open:
		return
	_is_open = false
	_layer.visible = false
	# 恢复：HUD 模态/转场仍在进行时保持暂停与锁定，否则恢复计时与玩家输入
	var hud: Node = _get_hud()
	var modal: bool = false
	if hud != null and hud.has_method("_is_modal_open"):
		modal = bool(hud.call("_is_modal_open"))
	if not modal and not LevelManager.transitioning and hud != null:
		LevelManager.set_timer_paused(false)
		var p: Node = _get_player()
		if p != null and p.has_method("set_input_enabled"):
			p.call("set_input_enabled", true)
			if p.has_method("refresh_prompt"):
				p.call("refresh_prompt")


func _hide_for_transition() -> void:
	if not _is_open:
		return
	_is_open = false
	_layer.visible = false


func _grab_tab_focus() -> void:
	if not _is_open:
		return
	var b: Button = _tab_buttons.get(_tab)
	if b != null and is_instance_valid(b):
		b.grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		toggle_panel()
		get_viewport().set_input_as_handled()
		return
	if not _is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_panel()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _is_open or _tab != "player":
		return
	_refresh_acc += delta
	if _refresh_acc >= 0.12:
		_refresh_acc = 0.0
		_update_player_info()


# ── UI 构建 ─────────────────────────────────────────────────────

func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.085, 0.105, 0.97)
	sb.border_color = Color(0.72, 0.64, 0.48, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	return sb


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "DevLayer"
	_layer.layer = 150
	add_child(_layer)

	_root = Control.new()
	_root.name = "DevRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(_root)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.02, 0.03, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel := Panel.new()
	panel.name = "Panel"
	panel.position = Vector2(6, 4)
	panel.size = Vector2(628, 352)
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(panel)

	var title := Label.new()
	title.name = "Title"
	title.text = StoryDB.get_ui("dev_title")
	title.position = Vector2(12, 5)
	title.size = Vector2(360, 22)
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78, 1.0))
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(title)

	var close_btn := _make_btn(panel, StoryDB.get_ui("dev_close"), Callable(self, "close_panel"), 64.0, 22.0, 11)
	close_btn.name = "CloseBtn"
	close_btn.position = Vector2(552, 5)
	close_btn.size = Vector2(64, 22)
	close_btn.focus_mode = Control.FOCUS_ALL

	# 分页按钮
	var tab_names: Array[String] = ["dev_tab_jump", "dev_tab_level", "dev_tab_state", "dev_tab_player"]
	var tab_x: float = 12.0
	for i in TABS.size():
		var tkey: String = TABS[i]
		var tb := Button.new()
		tb.name = "Tab_" + tkey
		tb.text = StoryDB.get_ui(tab_names[i])
		tb.toggle_mode = true
		tb.focus_mode = Control.FOCUS_ALL
		tb.position = Vector2(tab_x, 29)
		tb.size = Vector2(82, 22)
		tb.add_theme_font_size_override("font_size", 11)
		tb.pressed.connect(_select_tab.bind(tkey))
		panel.add_child(tb)
		_tab_buttons[tkey] = tb
		tab_x += 86.0

	var hint := Label.new()
	hint.text = StoryDB.get_ui("dev_close_hint")
	hint.position = Vector2(456, 29)
	hint.size = Vector2(160, 22)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.62, 0.66, 0.62, 1.0))
	panel.add_child(hint)

	# 滚动翻页按钮（触屏/鼠标/键盘均可滚动长分页）
	var up_btn := _make_btn(panel, StoryDB.get_ui("dev_scroll_up"), Callable(self, "_on_scroll_btn").bind(-150), 46.0, 22.0, 10)
	up_btn.name = "ScrollUpBtn"
	up_btn.position = Vector2(360, 29)
	up_btn.size = Vector2(46, 22)
	var down_btn := _make_btn(panel, StoryDB.get_ui("dev_scroll_down"), Callable(self, "_on_scroll_btn").bind(150), 46.0, 22.0, 10)
	down_btn.name = "ScrollDownBtn"
	down_btn.position = Vector2(408, 29)
	down_btn.size = Vector2(46, 22)

	# 内容滚动区
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.position = Vector2(8, 54)
	_scroll.size = Vector2(612, 262)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	panel.add_child(_scroll)

	for tkey in TABS:
		var page := VBoxContainer.new()
		page.name = "Page_" + tkey
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.custom_minimum_size = Vector2(594, 0)
		page.add_theme_constant_override("separation", 5)
		page.visible = false
		_scroll.add_child(page)
		_pages[tkey] = page

	# 底部：自动存档开关 / 手动保存 / 状态提示
	_save_btn = _make_btn(panel, "", Callable(self, "_on_toggle_save"), 236.0, 24.0, 10)
	_save_btn.name = "SaveBtn"
	_save_btn.position = Vector2(10, 322)
	_save_btn.size = Vector2(236, 24)
	var manual_btn := _make_btn(panel, StoryDB.get_ui("dev_save_manual"), Callable(self, "_on_manual_save"), 118.0, 24.0, 10)
	manual_btn.name = "ManualSaveBtn"
	manual_btn.position = Vector2(252, 322)
	manual_btn.size = Vector2(118, 24)

	_footer_status = Label.new()
	_footer_status.name = "Status"
	_footer_status.position = Vector2(376, 322)
	_footer_status.size = Vector2(244, 24)
	_footer_status.clip_text = true
	_footer_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_footer_status.add_theme_font_size_override("font_size", 10)
	_footer_status.add_theme_color_override("font_color", Color(0.78, 0.84, 0.72, 1.0))
	panel.add_child(_footer_status)

	_layer.visible = false


func _make_btn(parent: Node, text: String, cb: Callable, w: float = 0.0, h: float = 26.0, fs: int = 11) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", fs)
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _make_toggle(parent: Node, text: String, on: bool, cb: Callable, w: float, h: float = 24.0, fs: int = 10) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", fs)
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _make_label(parent: Node, text: String, fs: int = 11, color: Color = Color(0.85, 0.82, 0.72, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _clear_page(page: VBoxContainer) -> void:
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()


func _select_tab(tkey: String) -> void:
	if not TABS.has(tkey):
		return
	_tab = tkey
	for k in _tab_buttons.keys():
		(_tab_buttons[k] as Button).button_pressed = (k == tkey)
	for k in _pages.keys():
		(_pages[k] as VBoxContainer).visible = (k == tkey)
	_scroll.scroll_vertical = 0
	match tkey:
		"jump":
			_fill_jump_page()
		"level":
			_fill_level_page()
		"state":
			_fill_state_page()
		"player":
			_fill_player_page()


func _refresh_footer() -> void:
	if _save_btn != null:
		_save_btn.text = StoryDB.get_ui("dev_save_off") if LevelManager.save_suppressed else StoryDB.get_ui("dev_save_on")


func _on_scroll_btn(dy: int) -> void:
	if _scroll == null:
		return
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	var max_sv: int = maxi(0, int(bar.max_value) - int(_scroll.size.y))
	_scroll.scroll_vertical = clampi(_scroll.scroll_vertical + dy, 0, max_sv)


# ── 页 1：关卡/房间/分段跳转 ─────────────────────────────────────

func _fill_jump_page() -> void:
	var page: VBoxContainer = _pages["jump"]
	_clear_page(page)
	_telemetry_info = null
	_telemetry_msg = null
	_make_label(page, StoryDB.get_ui("dev_jump_title"), 12)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	page.add_child(grid)

	_make_btn(grid, StoryDB.get_ui("dev_jump_main_menu"), Callable(self, "_on_jump_main_menu"), 144.0, 26.0, 11)
	_make_btn(grid, StoryDB.get_ui("dev_jump_office"), _on_jump_btn.bind("old_post_office", "", -1), 144.0, 26.0, 11)
	_make_btn(grid, StoryDB.get_ui("dev_jump_forest_a"), _on_jump_btn.bind("forest", "", 0), 144.0, 26.0, 11)
	_make_btn(grid, StoryDB.get_ui("dev_jump_forest_b"), _on_jump_btn.bind("forest", "", 1), 144.0, 26.0, 11)

	for r in HOUSE_ROOMS:
		var label: String = StoryDB.get_ui("dev_jump_house_room").format([r])
		_make_btn(grid, label, _on_jump_btn.bind("abandoned_house", r, -1), 144.0, 26.0, 11)
	for f in LIGHTHOUSE_FLOORS:
		var label: String = StoryDB.get_ui("dev_jump_lighthouse_floor").format([f])
		_make_btn(grid, label, _on_jump_btn.bind("lighthouse", f, -1), 144.0, 26.0, 11)

	_make_label(page, StoryDB.get_ui("dev_jump_note"), 10, Color(0.62, 0.66, 0.62, 1.0))

	# ── 遥测 / Telemetry（本地匿名埋点，导出到 user:// 并显示绝对路径）──
	_make_label(page, StoryDB.get_ui("dev_telemetry_title"), 12)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 6)
	page.add_child(trow)
	_make_btn(trow, StoryDB.get_ui("dev_telemetry_export_json"), Callable(self, "_on_telemetry_export").bind("json"), 160.0, 26.0, 11)
	_make_btn(trow, StoryDB.get_ui("dev_telemetry_export_csv"), Callable(self, "_on_telemetry_export").bind("csv"), 160.0, 26.0, 11)
	_make_btn(trow, StoryDB.get_ui("dev_telemetry_clear"), Callable(self, "_on_telemetry_clear"), 120.0, 26.0, 11)
	_telemetry_info = _make_label(page, "", 10, Color(0.78, 0.84, 0.72, 1.0))
	_telemetry_msg = _make_label(page, StoryDB.get_ui("dev_telemetry_hint"), 9, Color(0.86, 0.90, 0.80, 1.0))
	_telemetry_msg.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_telemetry_msg.custom_minimum_size = Vector2(580.0, 0.0)
	_update_telemetry_info()


func _tel_log(event: String, data: Dictionary = {}) -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	if t != null and is_instance_valid(t):
		t.call("log_event", event, data)


func _update_telemetry_info() -> void:
	if _telemetry_info == null or not is_instance_valid(_telemetry_info):
		return
	var n: int = 0
	var total: int = 0
	var t: Node = get_node_or_null("/root/Telemetry")
	if t != null and t.has_method("read_events"):
		var evs: Array = t.call("read_events")
		total = evs.size()
		var sid: String = String(t.get("_session_id"))
		for e in evs:
			if typeof(e) == TYPE_DICTIONARY and String((e as Dictionary).get("session", "")) == sid:
				n += 1
	var fmt: String = StoryDB.get_ui("dev_telemetry_count")
	if fmt.is_empty():
		fmt = "{0}/{1}"
	_telemetry_info.text = fmt.format([n, total])


func _set_telemetry_msg(text: String) -> void:
	if _telemetry_msg != null and is_instance_valid(_telemetry_msg):
		_telemetry_msg.text = text


func _on_telemetry_export(kind: String) -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	_tel_log("menu_click", {"btn": "export_json" if kind == "json" else "export_csv"})
	if t == null:
		_set_telemetry_msg(StoryDB.get_ui("dev_telemetry_missing"))
		return
	var abs_path: String = ""
	if kind == "json" and t.has_method("export_json"):
		abs_path = String(t.call("export_json"))
	elif kind == "csv" and t.has_method("export_csv"):
		abs_path = String(t.call("export_csv"))
	if abs_path.is_empty():
		_set_telemetry_msg(StoryDB.get_ui("dev_telemetry_export_fail"))
	else:
		var fmt: String = StoryDB.get_ui("dev_telemetry_exported")
		if fmt.is_empty():
			fmt = "{0}"
		_set_telemetry_msg(fmt.format([abs_path]))
	_update_telemetry_info()


func _on_telemetry_clear() -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	_tel_log("menu_click", {"btn": "export_clear"})
	if t != null and t.has_method("clear"):
		t.call("clear")
	_set_telemetry_msg(StoryDB.get_ui("dev_telemetry_cleared"))
	_update_telemetry_info()


func _on_jump_btn(level_key: String, room: String, seg: int) -> void:
	_do_jump(level_key, room, seg)


# ── 页 2：当前关快捷 ────────────────────────────────────────────

func _fill_level_page() -> void:
	var page: VBoxContainer = _pages["level"]
	_clear_page(page)
	var key: String = _current_key()
	var cur_text: String = StoryDB.get_ui("dev_cur_now")
	var name_text: String = StoryDB.get_ui("level_name_" + key) if key != "" else StoryDB.get_ui("dev_cur_none")
	if cur_text.is_empty():
		cur_text = "{0}"
	_make_label(page, cur_text.format([name_text]), 12)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	page.add_child(row1)
	var skip_btn := _make_btn(row1, StoryDB.get_ui("dev_cur_skip"), Callable(self, "_on_skip_current"), 190.0, 28.0, 11)
	skip_btn.disabled = key == ""
	var prev_btn := _make_btn(row1, StoryDB.get_ui("dev_cur_prev"), Callable(self, "_on_prev_level"), 190.0, 28.0, 11)
	prev_btn.disabled = key == "" or not LevelManager.can_go_prev(key)
	var reset_btn := _make_btn(row1, StoryDB.get_ui("dev_cur_reset"), Callable(self, "_on_reset_current"), 180.0, 28.0, 11)
	reset_btn.disabled = key == ""

	_make_label(page, StoryDB.get_ui("dev_cur_note"), 10, Color(0.62, 0.66, 0.62, 1.0))


func _on_skip_current() -> void:
	_do_skip_current()


func _on_prev_level() -> void:
	_do_prev_level()


func _on_reset_current() -> void:
	_do_reset_current()


# ── 页 3：GameState 状态调试 ────────────────────────────────────

func _fill_state_keep_scroll() -> void:
	var sv: int = _scroll.scroll_vertical
	_fill_state_page()
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = sv


func _fill_state_page() -> void:
	var page: VBoxContainer = _pages["state"]
	_clear_page(page)
	if not LEVEL_FIELDS.has(_state_level):
		_state_level = _current_key()
		if _state_level == "":
			_state_level = "old_post_office"

	var sel_row := HBoxContainer.new()
	sel_row.add_theme_constant_override("separation", 4)
	page.add_child(sel_row)
	_make_label(sel_row, StoryDB.get_ui("dev_state_target"), 11)
	for lv in LEVEL_ORDER:
		var key: String = lv
		var sel := _make_toggle(sel_row, StoryDB.get_ui("level_name_" + key), key == _state_level,
			Callable(self, "_on_select_state_level").bind(key), 102.0, 22.0, 10)
		sel.name = "Sel_" + key

	if not LEVEL_FIELDS.has(_state_level):
		_make_label(page, StoryDB.get_ui("dev_state_empty"), 11)
		return
	var fields: Dictionary = LEVEL_FIELDS[_state_level]

	_make_label(page, StoryDB.get_ui("dev_state_bool"), 11)
	var g_bool := GridContainer.new()
	g_bool.columns = 3
	g_bool.add_theme_constant_override("h_separation", 4)
	g_bool.add_theme_constant_override("v_separation", 3)
	page.add_child(g_bool)
	for f in fields["bools"]:
		var field: String = f
		var on: bool = bool(GameState.get(field))
		var txt: String = ("[x] " if on else "[ ] ") + field
		_make_toggle(g_bool, txt, on, Callable(self, "_on_toggle_bool").bind(field), 192.0, 22.0, 10)

	var ints: Dictionary = fields["ints"]
	if not ints.is_empty():
		_make_label(page, StoryDB.get_ui("dev_state_int"), 11)
		var g_int := GridContainer.new()
		g_int.columns = 3
		g_int.add_theme_constant_override("h_separation", 4)
		g_int.add_theme_constant_override("v_separation", 3)
		page.add_child(g_int)
		for f in ints.keys():
			var field: String = f
			var mx: int = int(ints[f])
			var v: int = clampi(int(GameState.get(field)), 0, mx)
			_make_btn(g_int, "%s = %d / %d  (+1)" % [field, v, mx], Callable(self, "_on_cycle_int").bind(field, mx), 192.0, 22.0, 10)

	if not (fields["letters"] as Array).is_empty():
		_make_label(page, StoryDB.get_ui("dev_state_letters"), 11)
		var g_let := GridContainer.new()
		g_let.columns = 3
		g_let.add_theme_constant_override("h_separation", 4)
		g_let.add_theme_constant_override("v_separation", 3)
		page.add_child(g_let)
		for f in fields["letters"]:
			var field: String = f
			var on: bool = GameState.letters_taken.has(field)
			var txt: String = ("[x] " if on else "[ ] ") + field
			_make_toggle(g_let, txt, on, Callable(self, "_on_toggle_letter").bind(field), 192.0, 22.0, 10)

	_make_label(page, StoryDB.get_ui("dev_state_hidden"), 11)
	var g_hid := GridContainer.new()
	g_hid.columns = 3
	g_hid.add_theme_constant_override("h_separation", 4)
	g_hid.add_theme_constant_override("v_separation", 3)
	page.add_child(g_hid)
	for f in fields["hidden"]:
		var field: String = f
		var on: bool = GameState.hidden_found.has(field)
		var txt: String = ("[x] " if on else "[ ] ") + field
		_make_toggle(g_hid, txt, on, Callable(self, "_on_toggle_hidden").bind(field), 192.0, 22.0, 10)

	_make_label(page, StoryDB.get_ui("dev_state_clue"), 11)
	var g_clue := GridContainer.new()
	g_clue.columns = 3
	g_clue.add_theme_constant_override("h_separation", 4)
	g_clue.add_theme_constant_override("v_separation", 3)
	page.add_child(g_clue)
	for f in fields["clues"]:
		var field: String = f
		var on: bool = GameState.clues_found.has(field)
		var txt: String = ("[x] " if on else "[ ] ") + field
		_make_toggle(g_clue, txt, on, Callable(self, "_on_toggle_clue").bind(field), 192.0, 22.0, 10)

	if not (fields["words"] as Array).is_empty():
		_make_label(page, StoryDB.get_ui("dev_state_word"), 11)
		var g_word := GridContainer.new()
		g_word.columns = 4
		g_word.add_theme_constant_override("h_separation", 4)
		g_word.add_theme_constant_override("v_separation", 3)
		page.add_child(g_word)
		for f in fields["words"]:
			var field: String = f
			var on: bool = GameState.word_tokens.has(field)
			var txt: String = ("[x] " if on else "[ ] ") + field
			_make_toggle(g_word, txt, on, Callable(self, "_on_toggle_word").bind(field), 142.0, 22.0, 10)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	page.add_child(actions)
	_make_btn(actions, StoryDB.get_ui("dev_state_unlock_all"), Callable(self, "_on_unlock_all_state"), 160.0, 26.0, 11)
	_make_btn(actions, StoryDB.get_ui("dev_state_reset"), Callable(self, "_on_reset_level_state"), 160.0, 26.0, 11)


func _on_select_state_level(level_key: String) -> void:
	_state_level = level_key
	_fill_state_keep_scroll()


func _on_toggle_bool(field: String) -> void:
	GameState.set(field, not bool(GameState.get(field)))
	# 单个纸片 bool 切换后，由 GameState 按 6 个 bool 纠偏计数，避免 pieces 与 picked 不一致
	if field.begins_with("forest_photo_picked_"):
		GameState.sync_forest_photo_count()
	GameState.notify_changed()
	_fill_state_keep_scroll()


func _on_cycle_int(field: String, max_val: int) -> void:
	var v: int = int(GameState.get(field))
	v = (clampi(v, 0, max_val) + 1) % (max_val + 1)
	if field == "forest_photo_pieces":
		GameState.set_forest_photo_count_debug(v)
	else:
		GameState.set(field, v)
	GameState.notify_changed()
	_fill_state_keep_scroll()


func _on_toggle_letter(letter_id: String) -> void:
	if GameState.letters_taken.has(letter_id):
		GameState.letters_taken.erase(letter_id)
	else:
		GameState.letters_taken.append(letter_id)
	GameState.notify_changed()
	_fill_state_keep_scroll()


func _on_toggle_hidden(key: String) -> void:
	if GameState.hidden_found.has(key):
		GameState.hidden_found.erase(key)
	else:
		GameState.hidden_found.append(key)
	GameState.notify_changed()
	_fill_state_keep_scroll()


func _on_toggle_clue(key: String) -> void:
	if GameState.clues_found.has(key):
		GameState.clues_found.erase(key)
	else:
		GameState.clues_found.append(key)
	GameState.notify_changed()
	_fill_state_keep_scroll()


func _on_toggle_word(token: String) -> void:
	if GameState.word_tokens.has(token):
		GameState.word_tokens.erase(token)
	else:
		GameState.word_tokens.append(token)
	GameState.notify_changed()
	_fill_state_keep_scroll()


func _on_unlock_all_state() -> void:
	if not LEVEL_FIELDS.has(_state_level):
		return
	var fields: Dictionary = LEVEL_FIELDS[_state_level]
	for f in fields["bools"]:
		GameState.set(f, true)
	for f in fields["ints"].keys():
		GameState.set(f, int(fields["ints"][f]))
	for f in fields["hidden"]:
		if not GameState.hidden_found.has(f):
			GameState.hidden_found.append(f)
	for f in fields["clues"]:
		if not GameState.clues_found.has(f):
			GameState.clues_found.append(f)
	for f in fields["words"]:
		if not GameState.word_tokens.has(f):
			GameState.word_tokens.append(f)
	for f in fields["letters"]:
		if not GameState.letters_taken.has(f):
			GameState.letters_taken.append(f)
	GameState.notify_changed()
	_fill_state_keep_scroll()


func _on_reset_level_state() -> void:
	if not LEVEL_FIELDS.has(_state_level):
		return
	GameState.reset_level_fields(_state_level)
	GameState.notify_changed()
	_fill_state_keep_scroll()


# ── 页 4：玩家调试 ──────────────────────────────────────────────

func _fill_player_page() -> void:
	var page: VBoxContainer = _pages["player"]
	_clear_page(page)
	_player_info = null
	_player_info2 = null
	_timer_btn = null
	_x_input = null
	var p: Node = _get_player()
	if p == null:
		_make_label(page, StoryDB.get_ui("dev_player_not_in_level"), 12)
		return

	_make_label(page, StoryDB.get_ui("dev_player_info"), 12)
	_player_info = _make_label(page, "", 11, Color(0.86, 0.92, 0.80, 1.0))
	_player_info2 = _make_label(page, "", 11, Color(0.86, 0.92, 0.80, 1.0))

	_make_label(page, StoryDB.get_ui("dev_player_tune"), 11)
	var move_row := HBoxContainer.new()
	move_row.add_theme_constant_override("separation", 4)
	page.add_child(move_row)
	_make_btn(move_row, "-32", Callable(self, "_on_nudge").bind(-32.0), 60.0, 24.0, 11)
	_make_btn(move_row, "-8", Callable(self, "_on_nudge").bind(-8.0), 54.0, 24.0, 11)
	_make_btn(move_row, "+8", Callable(self, "_on_nudge").bind(8.0), 54.0, 24.0, 11)
	_make_btn(move_row, "+32", Callable(self, "_on_nudge").bind(32.0), 60.0, 24.0, 11)
	_make_btn(move_row, StoryDB.get_ui("dev_player_to_min"), Callable(self, "_on_teleport_edge").bind(true), 92.0, 24.0, 11)
	_make_btn(move_row, StoryDB.get_ui("dev_player_to_max"), Callable(self, "_on_teleport_edge").bind(false), 92.0, 24.0, 11)

	var tele_row := HBoxContainer.new()
	tele_row.add_theme_constant_override("separation", 4)
	page.add_child(tele_row)
	_make_label(tele_row, StoryDB.get_ui("dev_player_tele"), 11)
	_x_input = LineEdit.new()
	_x_input.custom_minimum_size = Vector2(76, 24)
	_x_input.add_theme_font_size_override("font_size", 11)
	_x_input.text = str(int(round(float(p.get("position").x))))
	_x_input.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tele_row.add_child(_x_input)
	_make_btn(tele_row, StoryDB.get_ui("dev_player_go"), Callable(self, "_on_teleport_input"), 60.0, 24.0, 11)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	page.add_child(act_row)
	_timer_btn = _make_btn(act_row, StoryDB.get_ui("dev_player_timer_resume"), Callable(self, "_on_toggle_timer"), 150.0, 26.0, 11)
	_make_btn(act_row, StoryDB.get_ui("dev_player_deliver"), Callable(self, "_on_deliver_letter"), 150.0, 26.0, 11)

	_update_player_info()


func _room_label_for_info() -> String:
	var cs: Node = get_tree().current_scene
	if cs == null:
		return "-"
	var seg_val = cs.get("_seg")
	if seg_val != null:
		return "A" if int(seg_val) == 0 else "B"
	if cs.has_method("get_current_room"):
		var r: String = String(cs.call("get_current_room"))
		if r == "forest":
			return "A/B"
		return r
	return "-"


func _update_player_info() -> void:
	if _player_info == null or not is_instance_valid(_player_info):
		return
	if _timer_btn != null and is_instance_valid(_timer_btn):
		_timer_btn.text = StoryDB.get_ui("dev_player_timer_resume") if LevelManager.timer_paused else StoryDB.get_ui("dev_player_timer")
	var p: Node = _get_player()
	if p == null:
		return
	var pos: Vector2 = p.global_position
	var info_txt: String = StoryDB.get_ui("dev_player_pos")
	if info_txt.is_empty():
		info_txt = "x={0} y={1} [{2}, {3}] floor_y={4}"
	_player_info.text = info_txt.format([
		"%.0f" % pos.x, "%.0f" % pos.y,
		"%.0f" % float(p.get("min_x")), "%.0f" % float(p.get("max_x")),
		"%.0f" % float(p.get("_initial_y")),
	])
	var loc_txt: String = StoryDB.get_ui("dev_player_loc")
	if loc_txt.is_empty():
		loc_txt = "{0} / {1} / {2}s / transitioning={3}"
	_player_info2.text = loc_txt.format([
		LevelManager.current_level_key, _room_label_for_info(),
		"%.1f" % LevelManager.elapsed_time, str(LevelManager.transitioning),
	])


func _on_nudge(dx: float) -> void:
	var p: Node = _get_player()
	if p == null:
		return
	var min_x: float = float(p.get("min_x"))
	var max_x: float = float(p.get("max_x"))
	var nx: float = clampf(float(p.global_position.x) + dx, min_x, max_x)
	p.global_position.x = nx
	if p.has_method("refresh_prompt"):
		p.call("refresh_prompt")
	_update_player_info()


func _on_teleport_input() -> void:
	var p: Node = _get_player()
	if p == null or _x_input == null:
		return
	var txt: String = _x_input.text.strip_edges()
	if not txt.is_valid_float() and not txt.is_valid_int():
		return
	_teleport_to(float(txt))


func _on_teleport_edge(to_min: bool) -> void:
	var p: Node = _get_player()
	if p == null:
		return
	_teleport_to(float(p.get("min_x")) if to_min else float(p.get("max_x")))


func _teleport_to(x: float) -> void:
	var p: Node = _get_player()
	if p == null:
		return
	var min_x: float = float(p.get("min_x"))
	var max_x: float = float(p.get("max_x"))
	var nx: float = clampf(x, min_x, max_x)
	p.global_position.x = nx
	p.velocity.x = 0.0
	if p.has_method("refresh_prompt"):
		p.call("refresh_prompt")
	if _x_input != null and is_instance_valid(_x_input):
		_x_input.text = str(int(round(nx)))
	_update_player_info()


func _on_toggle_timer() -> void:
	LevelManager.set_timer_paused(not LevelManager.timer_paused)
	_update_player_info()


func _on_deliver_letter() -> void:
	var key: String = _current_key()
	match key:
		"forest":
			GameState.deliver_letter_1()
		"abandoned_house":
			GameState.letter_2_delivered = true
			GameState.notify_changed()
		"lighthouse":
			GameState.letter_3_found = true
			GameState.letter_3_delivered = true
			GameState.notify_changed()
		"old_post_office":
			for id in ["letter_01", "letter_02", "letter_03"]:
				if not GameState.letters_taken.has(id):
					GameState.letters_taken.append(id)
			GameState.notify_changed()
	if _footer_status != null:
		_footer_status.text = StoryDB.get_ui("dev_player_delivered")


# ── 底部：存档控制 ──────────────────────────────────────────────

func _on_toggle_save() -> void:
	LevelManager.set_save_suppressed(not LevelManager.save_suppressed)
	_refresh_footer()
	if _footer_status != null:
		_footer_status.text = StoryDB.get_ui("dev_save_off") if LevelManager.save_suppressed else StoryDB.get_ui("dev_save_on")


func _on_manual_save() -> void:
	if _footer_status == null:
		return
	var key: String = LevelManager.current_level_key
	if key == "" or not LEVEL_FIELDS.has(key):
		_footer_status.text = StoryDB.get_ui("dev_save_no_level")
		return
	LevelManager.save_progress()
	_footer_status.text = StoryDB.get_ui("dev_save_done")


# ── 跳转 / 快捷操作（走 LevelManager 正常路径）────────────────────

func _on_jump_main_menu() -> void:
	_do_jump_main_menu()


func _do_jump_main_menu() -> void:
	if LevelManager.transitioning:
		return
	_hide_for_transition()
	LevelManager.set_save_suppressed(true)
	LevelManager.set_pending_exit_reason("menu")
	await LevelManager.transit_to_main_menu()


func _do_jump(level_key: String, room: String, seg: int) -> void:
	if LevelManager.transitioning:
		return
	_hide_for_transition()
	LevelManager.set_save_suppressed(true)
	LevelManager.set_pending_enter_source("debug")
	LevelManager.set_pending_exit_reason("menu")
	await LevelManager.transit_to_level(level_key)
	await get_tree().process_frame
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	_dismiss_dialogue(scene)
	_state_level = level_key
	match level_key:
		"forest":
			if seg == 1 and scene.has_method("debug_enter_segment"):
				scene.call("debug_enter_segment", 2)
		"abandoned_house":
			if room != "" and room != "F1" and scene.has_method("switch_room"):
				var spawn: Vector2 = Vector2(120.0 if room == "F1" else 100.0, 300.0)
				scene.call("switch_room", room, spawn, "teleport")
				await _wait_transition_done()
				_dismiss_dialogue(scene)
		"lighthouse":
			if room != "" and room != "L1" and scene.has_method("switch_room"):
				scene.call("switch_room", room, Vector2(90.0, 300.0), "teleport")
				await _wait_transition_done()
				_dismiss_dialogue(scene)


func _do_skip_current() -> void:
	if LevelManager.transitioning:
		return
	var key: String = _current_key()
	if key == "":
		return
	_hide_for_transition()
	LevelManager.set_save_suppressed(true)
	await LevelManager.skip_current_level(key)
	await _wait_transition_done()
	if key != "lighthouse" and get_tree().current_scene != null:
		_dismiss_dialogue(get_tree().current_scene)


func _do_prev_level() -> void:
	if LevelManager.transitioning:
		return
	var key: String = _current_key()
	if key == "" or not LevelManager.can_go_prev(key):
		return
	_hide_for_transition()
	LevelManager.set_save_suppressed(true)
	await LevelManager.back_to_prev_level(key)
	await _wait_transition_done()
	if get_tree().current_scene != null:
		_dismiss_dialogue(get_tree().current_scene)


func _do_reset_current() -> void:
	if LevelManager.transitioning:
		return
	var key: String = _current_key()
	if key == "":
		return
	_hide_for_transition()
	LevelManager.set_save_suppressed(true)
	GameState.reset_level_fields(key)
	await get_tree().process_frame
	LevelManager.goto(key, true)
	await get_tree().process_frame
	await get_tree().process_frame
	if get_tree().current_scene != null:
		_dismiss_dialogue(get_tree().current_scene)


func _wait_transition_done() -> void:
	# 用真实时间轮询（headless 下帧率远高于 60fps，不能按帧数设上限）
	var guard: int = 0
	while LevelManager.transitioning and guard < 400:
		await get_tree().create_timer(0.05, true).timeout
		guard += 1
	await get_tree().process_frame


func _dismiss_dialogue(scene: Node) -> void:
	if scene == null or not is_instance_valid(scene):
		return
	var hud: Node = scene.get_node_or_null("HUD")
	if hud == null:
		return
	if bool(hud.get("_dialogue_active")):
		if hud.has_method("_close_dialogue_box"):
			hud.call("_close_dialogue_box")
		if hud.has_method("_sync_modal"):
			hud.call("_sync_modal")


# ── 小工具 ──────────────────────────────────────────────────────

func _current_key() -> String:
	var k: String = LevelManager.current_level_key
	if k == "":
		k = LevelManager.get_saved_level_key()
	return k if LEVEL_FIELDS.has(k) else ""


func _get_player() -> Node:
	var cs: Node = get_tree().current_scene
	if cs == null:
		return null
	var p: Node = cs.get_node_or_null("Player")
	if p == null:
		p = cs.find_child("Player", true, false)
	return p


func _get_hud() -> Node:
	var cs: Node = get_tree().current_scene
	if cs == null:
		return null
	return cs.get_node_or_null("HUD")
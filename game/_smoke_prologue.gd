extends SceneTree
## 临时序章冒烟测试（跑完即删）：从开场独白到后门切森林。
## 新流程：三封信收纳在柜台抽屉里 → 拉开抽屉一次拿齐并依次展示 letter_01/02/03 → 收尾独白（顺带旧放大镜）
## → 隐藏点照旧（邮路图 / 告示牌+木牌 / 前门）→ 后门切森林。

var fails: Array[String] = []
var GS: Node = null
var LM: Node = null


func check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		print("FAIL: ", msg)
		fails.append(msg)


func press_interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	root.push_input(ev)
	var ev2 := InputEventAction.new()
	ev2.action = "interact"
	ev2.pressed = false
	root.push_input(ev2)


func advance_all_dialogue() -> void:
	var hud = current_scene.get_node("HUD") if current_scene != null else null
	var guard := 0
	while hud != null and hud._dialogue_active and guard < 12:
		press_interact()
		await process_frame
		guard += 1


func wait_seconds(s: float) -> void:
	await create_timer(s).timeout


func goto_x(p, x: float) -> void:
	p.position.x = x
	for i in 8:
		await physics_frame


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	GS = root.get_node("GameState")
	LM = root.get_node("LevelManager")
	LM.save_suppressed = true
	GS.reset_all()
	change_scene_to_file("res://scenes/levels/old_post_office/old_post_office.tscn")
	for i in 5:
		await process_frame

	var sc = current_scene
	check(sc != null and sc.name == "OldPostOffice", "序章场景加载")
	if sc == null or sc.name != "OldPostOffice":
		print("ABORT")
		quit(1)
		return
	var hud = sc.get_node("HUD")
	var player = sc.get_node("Player")
	var intro = sc.get_node("IntroSlides")
	var slide_rect = intro.get_node("Slide")
	var film = intro.get_node("FilmOverlay")

	# ── 片头黑白照片轮播：4 张，淡入淡出 + 缓慢推近 + 老胶片噪点叠加，可自动切换/交互键跳过 ──
	check(intro.visible and sc._intro_playing, "片头照片轮播开始")
	check(film != null and film.material is ShaderMaterial, "片头老胶片噪点叠加层存在且挂载着色器")
	check(not sc.get_node("Interactables/ItemRouteMapOffice/Visual").visible, "墙上邮路图占位色块已隐藏（不再遮挡全家福）")
	check(slide_rect.texture != null and not player.input_enabled, "第一张片头照片已加载且玩家锁定")
	check(sc._intro_index == 0, "当前为第一张片头")
	sc._intro_time = 5.0
	await process_frame
	await process_frame
	check(sc._intro_index == 1 and sc._intro_playing, "片头轮播自动切到第二张")
	check(intro.visible and slide_rect.texture != null, "第二张片头照片已加载")
	check(film.modulate.a > 0.0, "片头叠加层随照片一起淡入")
	press_interact()
	await process_frame
	await process_frame
	check(not intro.visible and not sc._intro_playing, "交互键可跳过片头")
	check(hud._dialogue_active and hud.dialogue_box.visible, "片头后弹出开场独白")
	await advance_all_dialogue()
	check(not hud._dialogue_active, "开场独白可关闭")
	check(player.input_enabled, "独白关闭后恢复输入")
	check(not GS.has_lens, "初始 has_lens=false")
	check(hud.get_node_or_null("Controls/InteractButton") == null, "全局已移除屏幕 E 交互按钮")

	# ── 公示板全家福：靠近可交互，交互后放大展示，再按交互关闭 ──
	await goto_x(player, 515.0)
	var photo_tgt = player._current_target
	check(photo_tgt != null and photo_tgt.object_id == "item_family_photo_office", "515 处选中公示板全家福（target=%s）" % (photo_tgt.object_id if photo_tgt != null else "null"))
	if photo_tgt != null and photo_tgt.object_id == "item_family_photo_office":
		press_interact()
		await process_frame
		await process_frame
		var viewer = sc.get_node("PhotoViewer")
		check(viewer.visible and viewer.get_node("Photo").texture != null, "交互后放大展示全家福")
		check(not player.input_enabled, "看照片时玩家输入锁定")
		press_interact()
		await process_frame
		await process_frame
		check(not viewer.visible, "再按交互关闭照片展示")
		check(player.input_enabled, "关闭照片后恢复输入")
		await goto_x(player, 160.0)
		check(player.input_enabled, "关闭照片后可正常移动状态")

	# ── 无放大镜看邮路图（墙上物件直接触发节点交互，验证状态逻辑） ──
	var map_node = sc.get_node("Interactables/ItemRouteMapOffice")
	map_node.call("interact")
	await process_frame
	check(hud._dialogue_active, "无镜看地图给独白")
	await advance_all_dialogue()
	check(not GS.hidden_found.has("office_route_map"), "无镜不触发邮路图隐藏点")

	# ── 抽屉数字锁（密码 0910）：交互先弹滚轮锁，Esc 可退出，对上 0910 直接开锁取信 ──
	await goto_x(player, 292.0)
	var tgt = player._current_target
	check(tgt != null and tgt.object_id == "container_desk_drawer_office", "292 处选中抽屉（target=%s）" % (tgt.object_id if tgt != null else "null"))
	var lock_ui = sc.get_node("DrawerLock")
	if tgt != null and tgt.object_id == "container_desk_drawer_office":
		press_interact()
		await process_frame
		check(lock_ui.visible and sc._lock_open, "未解锁时交互抽屉弹出四位数字滚轮锁")
		check(not player.input_enabled, "数字锁打开时玩家输入锁定")
		check(GS.letters_taken.is_empty() and not GS.has_lens, "锁未开时拿不到信与放大镜")
		# Esc 可先关掉锁，再交互重新打开
		var esc_ev := InputEventKey.new()
		esc_ev.keycode = KEY_ESCAPE
		esc_ev.pressed = true
		root.push_input(esc_ev)
		await process_frame
		await process_frame
		check(not lock_ui.visible and not sc._lock_open, "Esc 可关闭数字锁界面")
		check(player.input_enabled, "关闭数字锁后恢复输入")
		check(GS.letters_taken.is_empty(), "关掉锁后仍未取信")
		for i in 4:
			await physics_frame
		press_interact()
		await process_frame
		check(lock_ui.visible and sc._lock_open, "再次交互可重新打开数字锁")
		# 拨错数字（0010）不会开锁
		lock_ui.call("_on_wheel_pressed", 2)
		await process_frame
		check(lock_ui.visible and GS.letters_taken.is_empty(), "拨错数字（0010）不会开锁")
		# 第 2 位拨 9 次 → 0910（0→9 需向上 9 次），对上即直接开锁
		for i in 9:
			lock_ui.call("_on_up_pressed", 1)
		await process_frame
		await process_frame
		check(not lock_ui.visible and not sc._lock_open, "对上 0910 后数字锁立即关闭")
		check(GS.clues_found.has("office_drawer_unlocked"), "解锁后记录 office_drawer_unlocked")
		check(sc.get_node("SfxUnlock").stream != null, "开锁音效已挂载")
		check(sc.get_node("SfxTick").stream != null, "拨轮音效已挂载")
		check(hud._dialogue_active and hud.dialogue_box.visible, "开锁后直接取信并先出对白 office_drawer_open")
		check(GS.letters_taken.size() == 3, "开锁后一次拿齐三封信（%d/3）" % GS.letters_taken.size())
		check(GS.has_lens and GS.clues_found.has("office_lens"), "顺带拿到旧放大镜 has_lens=true + office_lens")
		check(hud.letter_count_label.text == "信 3/3", "HUD 显示 信 3/3")
		await advance_all_dialogue()

		# 依次展示三封信
		var want_titles: Array = ["渔港三号 · 秀兰 收", "镇中 陈宅 · 陈晚 收", "交到最后还留在这里的人"]
		for i in 3:
			check(hud.letter_box.visible and hud._letter_active, "第 %d 封信面板弹出" % (i + 1))
			check(hud.letter_title.text == want_titles[i], "第 %d 封标题正确（%s）" % [i + 1, hud.letter_title.text])
			press_interact()
			await process_frame
			await process_frame
		check(hud._dialogue_active and hud.dialogue_box.visible, "三封信展示完弹收尾独白 office_lens_found")
		await advance_all_dialogue()
		check(not hud._dialogue_active and not hud._letter_active, "取信展示流程可正常结束")
		check(player.input_enabled, "取信展示结束后恢复输入")

		# 抽屉二次交互：空了
		await goto_x(player, 292.0)
		tgt = player._current_target
		check(tgt != null and tgt.object_id == "container_desk_drawer_office", "抽屉仍在可交互")
		if tgt != null:
			press_interact()
			await process_frame
			check(hud._dialogue_active, "抽屉二次交互给「抽屉空了」")
			await advance_all_dialogue()
			check(not hud._dialogue_active, "抽屉二次交互提示可关闭")

	# ── 带镜看邮路图 ──
	map_node.call("interact")
	await wait_seconds(2.0)
	await process_frame
	check(GS.hidden_found.has("office_route_map"), "带镜触发隐藏点 office_route_map")
	check(GS.clues_found.has("office_route_map"), "线索 office_route_map")
	check(hud._dialogue_active, "带镜读图独白弹出")
	await advance_all_dialogue()
	check(player.input_enabled, "读图演出后恢复输入")

	# ── 告示牌小木牌 ──
	var plate_node = sc.get_node("Interactables/ItemWordPlateOffice")
	plate_node.call("interact")
	await process_frame
	await advance_all_dialogue()
	check(GS.clues_found.has("office_word_plate"), "线索 office_word_plate")
	var sign_node = sc.get_node("Interactables/ItemRuleSignOffice")
	sign_node.call("interact")
	await process_frame
	await advance_all_dialogue()
	check(GS.office_sign_moved, "告示已改写 office_sign_moved")
	check(GS.hidden_found.has("office_rule_sign"), "隐藏点 office_rule_sign")

	# ── 前门隐藏点 ──
	await goto_x(player, 48.0)
	tgt = player._current_target
	check(tgt != null and tgt.object_id == "door_front_office", "48 处选中前门（target=%s）" % (tgt.object_id if tgt != null else "null"))
	if tgt != null and tgt.object_id == "door_front_office":
		press_interact()
		await process_frame
		check(GS.hidden_found.has("office_front_door"), "隐藏点 office_front_door")
		await advance_all_dialogue()

	# ── 后门：三封信已齐 → 评级并切森林 ──
	await goto_x(player, 592.0)
	tgt = player._current_target
	check(tgt != null and tgt.object_id == "door_back_office", "592 处选中后门（target=%s）" % (tgt.object_id if tgt != null else "null"))
	if tgt != null and tgt.object_id == "door_back_office":
		press_interact()
		await process_frame
		await wait_seconds(2.5)
		check(current_scene == null or current_scene.name != "OldPostOffice" or LM.transitioning, "后门开启触发切关")
		await wait_seconds(2.5)
		check(GS.prologue_done, "prologue_done=true")
		check(LM.current_level_key == "forest", "切到 forest（当前 %s）" % LM.current_level_key)

	if fails.is_empty():
		print("ALL PASS")
	else:
		print("FAILS: ", fails)
	quit(0 if fails.is_empty() else 1)
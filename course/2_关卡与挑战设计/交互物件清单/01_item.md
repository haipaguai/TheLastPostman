# 01 item（拾取或查看后记入线索）

| id | 关卡 | 物件 | 交互提示 | 条件 → 结果 | 状态 | 切片 |
| --- | --- | --- | --- | --- | --- | --- |
| `item_letter_01_office` | 序章 | 信 letter_01（信封：渔港三号 · 秀兰 收）| 拿起这封信 | 无 → 收入邮包，HUD 提示「信 1/3」| `letters_taken` ＋ letter_01 | 后续 |
| `item_letter_02_office` | 序章 | 信 letter_02（信封：镇中 陈宅 · 陈晚 收）| 拿起这封信 | 无 → 收入邮包 | `letters_taken` ＋ letter_02 | 后续 |
| `item_letter_03_office` | 序章 | 信 letter_03（信封：交到最后还留在这里的人）| 拿起这封信 | 无 → 收入邮包 | `letters_taken` ＋ letter_03 | 后续 |
| `item_word_plate_office` | 序章 | 告示牌旁钉子上挂的小木牌「能开」（#22 整合新增）| 取下小木牌 | 无 → 收入邮包，节点隐藏 | `clues_found` ＋ `office_word_plate` | 整合新增 |
| `item_rule_sign_office` | 序章 | 柜台后墙旧告示牌「前门 从外面钉死」（#22 整合新增）| 看告示牌 / 把木牌挪到告示上 | 未取木牌 → 独白读出告示原文；<br>已取木牌 → 告示文字变「前门 从外面能开」＋ 独白「钉死门的不是钉子，是镇上已经没人了」 | `office_sign_moved = true`；`hidden_found` ＋ `office_rule_sign`；`clues_found` ＋ `office_rule_sign` | 整合新增 |
| `item_route_map_office` | 序章 | 墙上的旧邮路图（隐藏，需放大镜 #8）| 看墙上的地图 / 戴上放大镜看地图 | 无 `has_lens` →「纸面受潮，字迹看不清」＋ `interaction_failed`；<br>有 `has_lens` → 叠镜片框与红线图层，独白读出「渔港三号、镇中陈宅、灯塔」| `hidden_found` ＋ `office_route_map`；`clues_found` ＋ `office_route_map` | 整合变更 |
| `item_plank_forest` | 森林 | 塌棚棚顶的旧木板 | 棚顶太高，够不着 / 踩着木箱拆下木板 | `crate_pushed == 2` → 拆下木板，木桥修理点提示随之改变；否则提示 ＋ `interaction_failed` | `has_wood = true` | ✅（整合变更：加垫脚条件）|
| `item_port_sign_forest` | 森林 | 棚檐下的旧木门牌「渔港三号」（#12 整合新增）| 门牌挂得太高，够不着 / 踩着木箱看门牌 | `crate_pushed == 2` → 读出「渔港三号」，独白「桥那头就是渔港三号」；否则提示 ＋ `interaction_failed` | `sign_read = true`；`clues_found` ＋ `forest_sign` | 整合新增 |
| `item_notice_forest` | 森林 | 入口藤蔓后的撤退告示牌（隐藏）| 拨开藤蔓 | 无 → 独白：全镇撤离、渔港封闭 | `hidden_found` ＋ `forest_notice` | 后续 |
| `item_fishing_net_forest` | 森林 | 塌棚角落的旧渔网（隐藏）| 看旧渔网 | 无 → 独白：这棚原是渔家旧棚 | `hidden_found` ＋ `forest_net` | 后续 |
| `item_photo_1_group_house` | 住宅 | 合影：三姐妹与母亲（客厅茶几）| 看照片 / 照片收好了 | 首次 → 认出围红围巾的是二女儿 | `family_photo_found = true`；`clues_found` ＋ `house_photo_group` | 后续 |
| `item_photo_2_portrait_house` | 住宅 | 单人照：红围巾的姑娘，背面题「晚」（二楼走廊小桌）| 看照片 / 把两张照片叠在一起 / 照片收好了 | 首次 → 读出「晚」；<br>已看且 `family_photo_found` → 叠放（#4），红围巾重合高亮，独白「二女儿就是陈晚」 | `clues_found` ＋ `house_photo_2`；叠放后 ＋ `house_overlay_scarf` | 整合变更 |
| `item_photo_3_sisters_house` | 住宅 | 屋里照：红围巾姑娘身后挂着贝壳风铃（三楼走廊）| 看照片 / 和单人照叠在一起 / 照片收好了 | 首次 → 读出房间特征；<br>已看且 `clues_found` 含 `house_photo_2` → 叠放（#4），风铃处高亮，独白「她的房里挂着一串贝壳风铃」 | `clues_found` ＋ `house_photo_3`；叠放后 ＋ `house_overlay_room` | 整合变更 |
| `item_calendar_house` | 住宅 | 一楼停在「冬月初三」的日历（隐藏）| 看日历 | 无 → 独白 | `hidden_found` ＋ `house_calendar` | 后续 |
| `item_quilt_house` | 住宅 | 大姐房空出来的半边床板（隐藏，兼词条「被子」）| 看床铺 / 被子只剩一床 | 无 → 独白「被子只剩一床，被抱走了」＋ 获得词条「被子」| `hidden_found` ＋ `house_quilt`；`word_tokens` ＋ `被子`；`clues_found` ＋ `house_word_quilt` | 整合变更 |
| `item_pillow_house` | 住宅 | 小妹房床上的旧枕头（#19 整合新增）| 看枕头 | 无 → 获得词条「枕头」（干扰词条）| `word_tokens` ＋ `枕头`；`clues_found` ＋ `house_word_pillow` | 整合新增 |
| `item_ornament_2f_left_house` | 住宅 | 二楼左门上的铜铃挂饰（#17 整合新增）| 拨一下挂饰 | 无 → 闷闷的铜铃声，独白「是铃铛，不是风铃」| — | 整合新增 |
| `item_ornament_2f_right_house` | 住宅 | 二楼右门上的小铜镜挂饰（#17 整合新增）| 拨一下挂饰 | 无 → 没有声音，独白「镜子不会响」| — | 整合新增 |
| `item_ornament_3f_house` | 住宅 | 三楼门上的贝壳风铃（#17 整合新增）| 拨一下挂饰 | 无 → 清脆贝壳声，独白「听见响的那间，就是我的」| `chime_heard = true`；`clues_found` ＋ `house_chime` | 整合新增 |
| `item_diary_house` | 住宅 | 写字台上的日记页（`diary_found` 后出现，#16/#19 整合新增）| 看日记 / 读日记 / 把词条按进日记空处 | 未 `diary_dried` →「纸泡糊了，字迹晕成一团，得弄干」；<br>已烤干未读完 → 独白读出房间线索、木盒线索与两处缺词；<br>持有词条 → 逐个按进空格：`被子` 填第一空、`木盒` 填第二空；<br>带错词 →「这词放进这儿不通」＋ `interaction_failed`；两空齐 → 触发隐藏点 | `diary_complete = true`；`hidden_found` ＋ `house_diary_complete`；`clues_found` ＋ `house_diary` | 整合新增 |
| `item_notice_lighthouse` | 灯塔 | 一层墙上的撤离通知（隐藏）| 看通知 | 无 → 独白：撤离日期、留一人值守 | `hidden_found` ＋ `lighthouse_notice` | 后续 |
| `item_duty_log_lighthouse` | 灯塔 | 灯室值班日志（#5 整合变更）| 翻开值班日志 / 掀开折角 / 日志摊开着 | 未 `mirror_aimed` →「太暗了，看不清」＋ `interaction_failed`；<br>`mirror_aimed && !log_page_folded` → 翻开日志、纸角折起，页边三个符号可见；<br>`log_page_folded && !letter_3_found` → 掀开折角露出 letter_03，弹信件面板 | `log_page_folded = true`；`clues_found` ＋ `lighthouse_log_signs`；`letter_3_found = true` | 整合变更 |
| `item_telescope_lighthouse` | 灯塔 | 灯室望远镜（隐藏，#3 整合变更）| 望向海面 | 未通电 →「海面黑得看不见东西」＋ `interaction_failed`；<br>通电 → 进入视野，每次交互视野横移一格（`telescope_angle` 0→1→2→0）；角度 = 2 时船灯与窗框缺口对齐 → 独白「船正朝灯光驶来」；未对齐 →「雾里什么都看不清」 | `hidden_found` ＋ `lighthouse_telescope` | 整合变更 |
| `item_painting_sun_lighthouse` | 灯塔 | 灯室墙上小画：太阳（#20 整合新增）| 看墙上的小画 / 对照日志上的符号 / 已经对过了 | 无 `clues_found` 含 `lighthouse_log_signs` → 独白「墙上挂着一幅手绘太阳的小画」；<br>有 → 对照成功 `symbols_solved` +1；三幅全对 → 日志背面透出铅笔字并触发隐藏点 | `clues_found` ＋ `symbol_sun`；全部后 ＋ `lighthouse_log_back`；`hidden_found` ＋ `lighthouse_symbols` | 整合新增 |
| `item_painting_wave_lighthouse` | 灯塔 | 灯室墙上小画：波浪（#20 整合新增）| 看墙上的小画 / 对照日志上的符号 / 已经对过了 | 同上（`symbol_wave`）| 同上 | 整合新增 |
| `item_painting_boat_lighthouse` | 灯塔 | 灯室墙上小画：小船（#20 整合新增）| 看墙上的小画 / 对照日志上的符号 / 已经对过了 | 同上（`symbol_boat`）| 同上 | 整合新增 |
| `item_toolbox_lighthouse` | 灯塔 | 灯室角落的旧铁皮工具箱（#13 整合新增）| 把工具箱搬上压板 / 工具箱已经压在板上了 | 无 → 工具箱移到压板上，`weight_on = true` | `weight_on = true`；`puzzle_completed` | 整合新增 |
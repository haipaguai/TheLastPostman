# 03 container（取出 / 放入）

| id | 关卡 | 容器 | 交互提示 | 条件 → 结果 | 状态 | 切片 |
| --- | --- | --- | --- | --- | --- | --- |
| `container_desk_drawer_office` | 序章 | 柜台下方小抽屉（#8 整合新增）| 拉开抽屉 / 抽屉空了 | 无 → 拿到旧放大镜，独白「擦擦还能用」；再交互 →「抽屉空了」| `has_lens = true`；`clues_found` ＋ `office_lens` | 整合新增 |
| `container_stove_forest` | 森林 | 老太太屋外的灶台（隐藏）| 看看灶上 | 无 →「灶上温着两副碗筷」；交付前后独白不同 | `hidden_found` ＋ `forest_stove` | 后续 |
| `container_drawer_living_house` | 住宅 | 客厅茶几侧面小抽屉（#6 整合新增）| 拉开抽屉 / 抽屉空了 | 无 → 拿到一盒火柴；再交互 →「抽屉空了」| `has_match = true` | 整合新增 |
| `container_closet_kitchen_house` | 住宅 | 厨房旧百叶壁橱（#10 整合新增）| 推开壁橱 / 壁橱后面是暗门 | 无 → 门打开露出暗门，独白「后面是空的，有条暗门」 | `house_passage_open = true`；`hidden_found` ＋ `house_passage` | 整合新增 |
| `container_desk_drawer_house` | 住宅 | 写字台抽屉 | 拉开抽屉 / 抽屉空了 | 无 → 取出一页被雨泡糊的日记纸，写字台桌面出现 `item_diary_house`；再交互 →「抽屉空了」| `diary_found = true`；`clues_found` ＋ `house_diary_wet` | 后续 |
| `container_photo_frame_house` | 住宅 | 客厅相框（背后，隐藏，兼词条「相框」）| 看相框背后 | 无 → 发现南下火车票 ＋ 获得词条「相框」（干扰词条）| `hidden_found` ＋ `house_ticket`；`word_tokens` ＋ `相框`；`clues_found` ＋ `house_word_frame` | 整合变更 |
| `container_wooden_box_house` | 住宅 | 陈晚床头的木盒 ★核心（#9 + #18 整合变更）| 拨开搭扣 / 推开滑盖 / 放进木盒 | 只在正确房间出现。<br>① `!box_latch_open` → 拨开铜搭扣（`wooden_box_unlatched.png`）；<br>② `box_latch_open && !box_lid_open` → 推开滑盖露出空盒（`wooden_box_open.png`）＋ 获得词条「木盒」；<br>③ `box_lid_open` → **三证校验**：`family_photo_found` ＋ `clues_found` 含 `house_overlay_scarf` ＋ `diary_dried`；<br>　缺任一 →「我还没法确定这间房是谁的」＋ `interaction_failed`；<br>　三证齐 → 弹出信件面板读 letter_02 → 关面板后结算 | `box_latch_open` → `box_lid_open` → `letter_2_delivered = true`；`word_tokens` ＋ `木盒`；`clues_found` ＋ `house_word_box` | 后续（整合变更）|
| `container_drawer_lighthouse` | 灯塔 | 一层值班室抽屉（#7 整合变更）| 拉开抽屉 / 抽屉空了 | 每次交互按序取出一件：<br>① `!has_match` → 一盒火柴；<br>② `!has_copper_wire` → 半截裸铜丝；<br>③ `!has_fuse_tube` → 烧断的空保险丝管；<br>④ 全有 →「抽屉空了」| `has_match` / `has_copper_wire` / `has_fuse_tube` 依次置 true | 整合变更 |
| `container_top_mailbox_lighthouse` | 灯塔 | 塔顶信箱 ★核心（#23 整合变更）| 放进信箱 / 看看信箱 | 持有 letter_03：放进信箱 → 未读则先弹信件面板读 letter_03 → 信落进信箱 → 静停约 3 秒（闪回：老李当年把一叠信放进信箱 → 回到现在）→ 字幕「都送到了。」→ 结算；<br>未持有时交互 → 看到一叠相同信封，每封写着「交到最后还留在这里的人」| `letter_3_delivered = true`；`game_completed = true`；`hidden_found` ＋ `lighthouse_mailbox_early` | 后续（整合变更）|
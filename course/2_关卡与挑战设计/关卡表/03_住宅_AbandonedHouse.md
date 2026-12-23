# 03 住宅 AbandonedHouse

| 项 | 内容 |
| --- | --- |
| 目标 | 在无人的陈宅里靠照片和日记认出二女儿陈晚的房间，把 letter_02 放进她床头的木盒（提示是「放进木盒」，不是「送出信件」）|
| 动线几步 | **11 步**：① 进入陈宅一层客厅，楼上三间卧室的门牌都被摘了 ② 茶几合影「看照片」认出红围巾二女儿（`family_photo_found`）③ 客厅茶几抽屉「拉开抽屉」拿到火柴（`has_match`）④ 客厅烛台「点亮烛台」（`candle_lit`）⑤ 上二楼走廊小桌看单人照，再「把两张照片叠在一起」（#4 Gorogoa，`clues_found` 追加 `house_overlay_scarf`）⑥ 二楼走廊拨三扇门挂饰：左门铜铃闷响、右门铜镜无声、三楼门贝壳风铃清脆（#17 纸嫁衣，`chime_heard`）⑦ 回一楼写字台抽屉「拉开抽屉」拿到被雨泡糊的日记页（`diary_found`）⑧ 带着日记回烛台「把日记凑近烛火」烤干显字（#16 纸嫁衣 + #6 锈湖，`diary_dried`）⑨ 推开三楼最里间（`correct_room_found`）⑩ 床头木盒三步：拨开搭扣 → 推开滑盖 → 三证校验后「放进木盒」（#9 The Room + #18 奥伯拉丁，`letter_2_delivered`）⑪ 读 letter_02 → 结算评级 → 离开陈宅 goto 灯塔 |
| 谜题怎么推 | 推理为主、机关为辅，无钥匙无密码，允许做错：**认人**（合影里围红围巾的是二女儿）→ **对名**（单人照同一条红围巾、背面题「晚」，两张照片叠放后红围巾重合 → 二女儿＝陈晚）→ **对房**（屋里照的床头贝壳风铃 ＋ 烤干日记里「我的门前挂着一串会响的贝壳风铃」→ 三楼最里间；推错二楼房间不锁死、不扣分，只多花时间，房内陈设反可用来排除）→ **放信**（木盒要拨搭扣、推滑盖，且三证齐了才让放；提示是「放进木盒」而非「送出信件」）。日记页要先在烛火上烤干才看得清——先找到火柴、点亮烛台，烤干这一步才有意义 |
| 隐藏点 | 5 个：① 大姐房半边床板（`house_quilt`，同时获得词条「被子」）② 客厅相框背后的南下火车票（`house_ticket`，同时获得词条「相框」）③ 一楼停在「冬月初三」的日历（`house_calendar`）④ 厨房壁橱暗门直通二楼走廊（`house_passage`）⑤ 缺字日记补词（`house_diary_complete`）|

## 一、具体解密过程（按动线）

| 步 | 位置 / 物件 | 玩家看到 | 操作与解密过程 | 状态 / 埋点 |
| --- | --- | --- | --- | --- |
| 1 | 一层客厅 | 三间卧室的门牌都被摘了；茶几、相框、烛台、写字台、日历 | 开场独白：上楼的门都长一样，门牌全被摘了 | — |
| 2 | 合影 `item_photo_1_group_house`（茶几）| 三姐妹与母亲的老照片 | 交互「看照片」→ 认出中间围红围巾的是二女儿 → 再交互「照片收好了」 | `family_photo_found = true`；`clues_found` ＋ `house_photo_group` |
| 3 | 茶几抽屉 `container_drawer_living_house` | 茶几侧面的小抽屉 | 交互「拉开抽屉」→ 拿到一盒火柴；再交互「抽屉空了」 | `has_match = true` |
| 4 | 烛台 `device_candle_house` | 铜烛台上半截白蜡烛 | 有火柴未点：交互「点亮烛台」→ 火焰亮起，暖光照在相框玻璃上（`candle_stand_on.png`）；无火柴：提示「要点火才行」＋ `interaction_failed` | `candle_lit = true` |
| 5 | 二楼走廊小桌 `item_photo_2_portrait_house` | 单人照：红围巾的姑娘，背面题「晚」 | 首次交互「看照片」→ 读出背面「晚」字；<br>已有 `family_photo_found` 且已看单人照：提示变「把两张照片叠在一起」→ 叠放动画，红围巾处重合高亮（`photo_overlay_scarf.png`）→ 独白「红围巾是同一条——二女儿就是陈晚」 | `clues_found` ＋ `house_photo_2`、`house_overlay_scarf` |
| 6 | 门前挂饰（#17）| 二楼左门挂铜铃、右门挂小铜镜；三楼最里间门挂贝壳风铃 | 每扇门旁各有一个挂饰独立交互：<br>· 铜铃 `item_ornament_2f_left_house`「拨一下挂饰」→ 闷闷的铜铃声，独白「是铃铛，不是风铃」；<br>· 铜镜 `item_ornament_2f_right_house`「拨一下挂饰」→ 没声音，「镜子不会响」；<br>· 贝壳风铃 `item_ornament_3f_house`「拨一下挂饰」→ 清脆贝壳声，独白「听见响的那间，就是我的」 | `chime_heard = true`；`clues_found` ＋ `house_chime` |
| 6b | 三楼走廊墙上 `item_photo_3_sisters_house` | 屋里照：红围巾姑娘身后挂着贝壳风铃 | 「看照片」→ 读出房间特征；<br>已看单人照后提示「和单人照叠在一起」→ 叠放后风铃处高亮（`photo_overlay_chime.png`）→ 独白「她的房里挂着一串贝壳风铃」 | `clues_found` ＋ `house_photo_3`、`house_overlay_room` |
| 7 | 写字台抽屉 `container_desk_drawer_house`（一楼）| 写字台右侧抽屉 | 交互「拉开抽屉」→ 取出一页被雨水泡糊的日记纸（纸上只有晕开的淡墨团）→ 桌面出现 `item_diary_house`（`diary_page.png`）；再交互「抽屉空了」 | `diary_found = true`；`clues_found` ＋ `house_diary_wet` |
| 8 | 烛台 `device_candle_house` | 已点亮的烛火 | 持有湿日记且 `candle_lit`：提示变「把日记凑近烛火」→ 烤干渐显文字（#16 显影）：<br>①「姐的信要是来了，就放进我床头的木盒」<br>②「我的门前挂着一串会响的贝壳风铃」<br>③ 两句缺词：「把我的＿＿抱到你床上睡」「信来了就放进＿＿」 | `diary_dried = true`；`clues_found` ＋ `house_diary` |
| 9 | 三楼门 `door_room_3f`（480,255）| 门牌被摘的木门，门边挂着贝壳风铃 | 交互「推门」→ 进入陈晚房，`correct_room_found = true`（进错二楼两间不锁死、不扣分，只多花时间） | `correct_room_found = true` |
| 10a | 床头木盒 `container_wooden_box_house`（#9）| 床头小木盒，铜搭扣扣着 | `!box_latch_open`：交互「拨开搭扣」→ 搭扣弹开（`wooden_box_unlatched.png`），`box_latch_open = true` | `box_latch_open = true` |
| 10b | 床头木盒 | 搭扣打开、滑盖还合着 | `box_latch_open && !box_lid_open`：交互「推开滑盖」→ 盒盖滑开露出空内部（`wooden_box_open.png`），`box_lid_open = true`；同时记下盒样，获得词条「木盒」 | `box_lid_open = true`；`word_tokens` ＋ `木盒` |
| 10c | 床头木盒 | 盒盖打开 | 提示「放进木盒」→ **三证校验**（#18）：`family_photo_found` ＋ `clues_found` 含 `house_overlay_scarf` ＋ `diary_dried`；<br>缺任一：交互 →「我还没法确定这间房是谁的」＋ `interaction_failed`；<br>三证齐：交互「放进木盒」→ 弹信件面板读 letter_02 | `letter_2_delivered = true`；`letter_read` |
| 11 | 关信件面板 / 陈宅大门 `door_house_exit` | 结算评级；独白收束 | 关面板 → 结算评级 → 交互大门「离开陈宅」→ 切灯塔 | `level_exit`；`goto("lighthouse")` |

## 二、谜题整合说明

### #4 Gorogoa 画中世界 · 画格拼接 → 两张照片叠放（主线线索）
- **原型**：拖动、叠放画格让窗对门、让同一个红围巾/铃铛跨格重合，推动因果链。
- **谜面元素**：两张 48×32 照片（合影、单人照）与一张屋里照；叠放后叠层分别出现红围巾高亮（`photo_overlay_scarf.png`）与贝壳风铃光轮廓（`photo_overlay_chime.png`）；提示文字从「看照片」变为「把两张照片叠在一起」。
- **解密过程**：看合影 → 看单人照 → 回看单人照时交互叠放 → 红围巾重合 → 确认「陈晚」；看屋里照 → 与单人照叠放 → 确认房间特征「贝壳风铃」。
- **转译要点**：照片自动收在邮包，不设拖拽 UI；在同一物件上按交互即完成叠放。

### #6 锈湖点烛显字 ＋ #16 纸嫁衣火烤显影 → 烛台两步（主线）
- **原型**：锈湖用火柴点烛让暗处的字显影；纸嫁衣用烛火烤、水浸、镜照让纸面显出字迹。
- **谜面元素**：茶几抽屉里的火柴盒（`matchbox.png`）；成对烛台（`candle_stand_off/on.png`）；写字台抽屉里晕墨的湿日记；烤干时文字逐行渐显的 UI 面板；缺词空格用下划线表示。
- **解密过程**：拿火柴 → 点亮烛台 → 拿到湿日记 → 回烛台「把日记凑近烛火」→ 显字（含房间线索、木盒线索、两处缺词）。
- **转译要点**：只做「持有火柴 → 点亮」与「已点亮且持有日记 → 烤干」两个条件分支；不出现明火操作失误。

### #9 未上锁的房间 · 多层机械盒 → 床头木盒三步（主线）
- **原型**：滑盖、锁扣、暗格多层面板逐层拨开，每层只露出下一点线索。
- **谜面元素**：三态木盒：`wooden_box.png`（扣着）→ `wooden_box_unlatched.png`（搭扣弹开）→ `wooden_box_open.png`（滑盖推开露空盒）；提示文字依次为「拨开搭扣」→「推开滑盖」→「放进木盒」。
- **解密过程**：进陈晚房 → 走到床头木盒 → 按三次交互逐步打开 → 合盖/拨扣各有小动画与音效。
- **转译要点**：三段状态布尔（`box_latch_open`、`box_lid_open`、`letter_2_delivered`），节点不自己记。

### #17 纸嫁衣 · 顺序交互与民俗配对 → 三扇门前挂饰（主线）
- **原型**：按诗句顺序敲铃、门联缺字、纸人点睛、供品按辈分摆，错不锁死，重来即可。
- **谜面元素**：二楼左门铜铃（红绳）、二楼右门小铜镜（红绳）、三楼门贝壳风铃（细绳 + 贝壳）；三种挂饰造型与声音明显区分（闷响 / 无声 / 清脆）；日记写「我的门前挂着一串会响的贝壳风铃」。
- **解密过程**：烤干日记读到提示 → 分别走到三扇门前「拨一下挂饰」→ 只有贝壳风铃发出清脆声并提示「听见响的那间，就是我的」→ 推三楼最里间的门。推错二楼两间房不锁死，房内陈设可用于排除。
- **转译要点**：单键即可；音效用三选一短音（铜铃闷响 / 静音 / 风铃清响）。

### #18 奥伯拉丁的回归 · 三证锁定 → 「放进木盒」前校验（主线规则）
- **原型**：观察死者衣着、口音、岗位图，凑齐三证才在名单上锁定答案；错误不扣分只是不确认。
- **谜面元素**：木盒提示始终是「放进木盒」；三证 = 合影（`family_photo_found`）＋ 红围巾叠放（`clues_found` 含 `house_overlay_scarf`）＋ 烤干日记（`diary_dried`）；缺证时只回一句「我还没法确定这间房是谁的」并写 `interaction_failed`。
- **解密过程**：三证不齐也允许按交互 → 不给放，提示缺什么维度（人未确认 / 名字未确认 / 房内提示未读到）→ 证齐才收信。
- **转译要点**：不改交互，只加校验分支；不锁死房间，不扣分。

### #19 金偶像谜案 · 词条填空 → 缺字日记补词（隐藏点 `house_diary_complete`）
- **原型**：在场景收集关键词，拖进带空格的句子，填对即还原经过。
- **谜面元素**：日记烤干后露出两处空格「把我的＿＿抱到你床上睡」「信来了就放进＿＿」；四条词条纸签 `word_slip.png`：**被子**（大姐房床铺 `item_quilt_house` 触发）、**木盒**（陈晚房木盒推盖后 `box_lid_open`）、**枕头**（小妹房 `item_pillow_house`）、**相框**（客厅相框 `container_photo_frame_house`）；前两真后两干扰。
- **解密过程**：走到四件物件前交互 → 获得对应词条（`word_tokens`）→ 回一楼写字台日记 `item_diary_house` 交互「把词条按进日记空处」→ 携带词条按顺序填入匹配的空格；两空填对 → 日记补全 → 触发隐藏点；带错词交互只提示「这词放进这儿不通」＋ `interaction_failed`。
- **转译要点**：不做拖拽，交互即按「持有词条 ∩ 空缺匹配」自动填空。

### #10 Portal · 传送门捷径 → 厨房壁橱暗门（隐藏点 `house_passage`）
- **原型**：两扇互通的传送门，进一扇从另一扇出来，用作空间捷径。
- **谜面元素**：厨房角落旧百叶壁橱（成对 `closet_passage_closed/open.png`）；推开后露出黑洞洞的通道口；进入后瞬移停在二楼走廊暗门出口（`passage_exit_house`，80,290），暗门在二楼一侧平时被柜门遮住。
- **解密过程**：一层厨房交互壁橱「推开壁橱」→ 发现通到二楼走廊的暗门 → 交互「钻进暗门」→ 切到二楼走廊（缩短从一楼到二楼的路，并触发隐藏点）。
- **转译要点**：`container_closet_kitchen_house` 只改 `house_passage_open = true` 并触发隐藏点；瞬移由 `door_passage_house` 执行 `player.position = passage_exit.position`。

## 三、美术与交互物件摆放（每屏 640×360，按区域逐屏）

住宅共 7 个 640×360 场景（A–G），下表坐标为每屏内中心点坐标；美术资源相对 `game/assets/art/`，带「新增」的见 `谜题整合美术资源补充清单.md`。

### A · 一层客厅
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 最左墙 | 现有门贴图 | `door_house_exit`（door）| (32, 280) | 离开陈宅 | 需 `letter_2_delivered` |
| 左墙 | tileset 门框 + 门贴图（可复用 `door_room_a.png`）| `door_kitchen_house`（door）| (128, 280) | 走进厨房 | 通 B 厨房 |
| 墙面左 | 新增 `props/abandoned_house/calendar.png`（32×40），日期文字用 Label 叠加 | `item_calendar_house`（item）| (86, 140) | 看日历 | 停在冬月初三（隐藏点）|
| 茶几 240–340 | 现有 `props/abandoned_house/family_photo.png`（48×32）| `item_photo_1_group_house`（item）| (270, 250) | 看照片 | 茶几台面上 |
| 茶几侧 | 新增 `props/abandoned_house/counter_drawer_small.png`（32×24）| `container_drawer_living_house`（container）| (300, 270) | 拉开抽屉 / 抽屉空了 | 茶几侧面，`has_match` 后提示变「抽屉空了」|
| 墙面中右 | 新增 `props/abandoned_house/photo_frame.png`（48×40）| `container_photo_frame_house`（container）| (380, 140) | 看相框背后 | 挂在墙上的旧木相框；触发火车票隐藏点 ＋ 词条「相框」|
| 斗柜上 | 新增 `props/abandoned_house/candle_stand_off.png` / `candle_stand_on.png`（各32×40）| `device_candle_house`（device）| (440, 262) | 点亮烛台 / 把日记凑近烛火 / 烛火轻轻晃着 | 站在斗柜上（底边 y≈288）；`candle_lit` 切 on 图 |
| 写字台 | tileset 桌子色块 | `container_desk_drawer_house`（container）| (540, 268) | 拉开抽屉 / 抽屉空了 | 抽屉；`diary_found` 后节点提示改「抽屉空了」|
| 写字台桌面 | 新增 `props/common/word_slip.png` 复用（20×14）＋ 现有 `diary_page.png`（32×40）| `item_diary_house`（item）| (528, 250) | 读日记 / 把词条按进日记空处 | `diary_found` 后显示；`diary_dried` 后可读；词条填空面板入口（#19）|
| 右侧楼梯口 | tileset 楼梯 | `door_stairs_1f_up`（door）| (612, 280) | 上楼 | 通 C 二楼走廊 |

### B · 一层厨房
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 左墙 | 现有门贴图 | `door_kitchen_back`（door）| (40, 280) | 回到客厅 | 回 A |
| 后墙右 | 新增 `props/abandoned_house/closet_passage_closed.png` / `closet_passage_open.png`（各48×64）| `container_closet_kitchen_house`（container）| (420, 260) | 推开壁橱 / 壁橱后面是暗门 | `house_passage_open` 切 open 图；触发隐藏点 `house_passage` |
| 暗门（open 后）| 复用上述 open 图 | `door_passage_house`（door）| (420, 260) | 钻进暗门 | 需 `house_passage_open`；交互后传送到 C 的 `passage_exit_house` |
| 其余 | tileset 灶台/水缸装饰 | — | — | — | 纯陈设 |

### C · 二层走廊
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 左端楼梯口 | tileset 楼梯 | `door_stairs_2f_down`（door）| (40, 280) | 下楼 | 回 A |
| 左端暗门出口 | 无（Marker2D）| `passage_exit_house`（Marker2D，非交互）| (80, 290) | — | 仅 `house_passage_open` 后 `door_passage_house` 传送到此 |
| 左侧门 | 现有 `door_room_a.png`（32×64）| `door_room_2f_left`（door）| (180, 255) | 推门 | 进 D 大姐房（错房可进、不扣分）|
| 左门上方 | 新增 `props/abandoned_house/ornament_bell.png`（16×24）| `item_ornament_2f_left_house`（item）| (180, 210) | 拨一下挂饰 | 红绳铜铃，闷响 |
| 走廊小桌 | tileset 小桌 + 新增 `props/abandoned_house/photo_2_portrait.png`（48×32）| `item_photo_2_portrait_house`（item）| (320, 250) | 看照片 / 把两张照片叠在一起 | 放在小桌上看；叠放显示 `photo_overlay_scarf.png` |
| 右侧门 | 现有 `door_room_b.png`（32×64）| `door_room_2f_right`（door）| (460, 255) | 推门 | 进 E 小妹房（错房可进、不扣分）|
| 右门上方 | 新增 `props/abandoned_house/ornament_mirror.png`（16×24）| `item_ornament_2f_right_house`（item）| (460, 210) | 拨一下挂饰 | 红绳小铜镜，无声 |
| 右端楼梯口 | tileset 楼梯 | `door_stairs_2f_up`（door）| (612, 280) | 上三楼 | 通 F 三层走廊 |

### D · 二层左间（大姐房）
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 左侧门 | 现有 `door_room_a.png` | `door_room_2f_left`（door，返回）| (40, 280) | 出门 | 回 C |
| 床 | 现有 `bed.png`（64×48）| `item_quilt_house`（item）| (300, 250) | 看床铺 | 半边床板空着，被子只剩一床；触发 `house_quilt` ＋ 词条「被子」（词条签 `word_slip.png` 显示在床沿）|

### E · 二层右间（小妹房）
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 左侧门 | 现有 `door_room_b.png` | `door_room_2f_right`（door，返回）| (40, 280) | 出门 | 回 C |
| 床 | 现有 `bed.png`（64×48）＋ 新增 `props/abandoned_house/pillow.png`（24×16）| `item_pillow_house`（item）| (300, 245) | 看枕头 | 词条「枕头」（干扰词条）|

### F · 三层走廊
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 左端楼梯口 | tileset 楼梯 | `door_stairs_3f_down`（door）| (40, 280) | 下楼 | 回 C |
| 墙面左 | 新增 `props/abandoned_house/photo_3_sisters.png`（48×32）| `item_photo_3_sisters_house`（item）| (140, 160) | 看照片 / 和单人照叠在一起 | 挂在走廊墙上；叠放显示 `photo_overlay_chime.png` |
| 右侧门（最里间）| 现有 `door_room_c.png`（32×64）| `door_room_3f`（door）| (480, 255) | 推门 | 进 G 陈晚房，`correct_room_found = true` |
| 门上方 | 新增 `props/abandoned_house/ornament_chime.png`（24×24）| `item_ornament_3f_house`（item）| (480, 205) | 拨一下挂饰 | 贝壳风铃，清脆响 → `chime_heard` |

### G · 三层最里间（陈晚房）
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 左侧门 | 现有 `door_room_c.png` | `door_room_3f`（door，返回）| (40, 280) | 出门 | 回 F |
| 门内上方 | 新增 `props/abandoned_house/ornament_chime.png`（24×24，静态装饰）| — | (300, 120) | — | 床头旁挂一串贝壳风铃（与照片、日记互证）|
| 床 360–424 | 现有 `bed.png`（64×48）| — | (360, 250) | — | 床头靠墙 |
| 床头柜 | 现有 `wooden_box.png` / 新增 `wooden_box_unlatched.png` / 现有 `wooden_box_open.png`（各32×32）| `container_wooden_box_house`（container）| (404, 246) | 拨开搭扣 / 推开滑盖 / 放进木盒 | 三态依次切图；盖开后给词条「木盒」；放信走三证校验 |

**楼层动线**：A 客厅 →（右楼梯）C 二楼走廊 →（左/右门）D/E 错房 或（右楼梯）F 三楼走廊 → G 陈晚房；A →（厨房门）B 厨房 →（壁橱暗门）C 二楼走廊。

## 四、隐藏点（5 个）

| key | 触发物件 | 条件 | 玩家看到 / 独白 | 埋点 |
| --- | --- | --- | --- | --- |
| `house_quilt` | `item_quilt_house` | 进入大姐房 | 半边空床板＋「被子只剩一床，被抱走了」；同时获得词条「被子」 | `clue_found` |
| `house_ticket` | `container_photo_frame_house` | 无 | 相框背后的南下火车票（日期在冬月初三前）；同时获得词条「相框」 | `clue_found` |
| `house_calendar` | `item_calendar_house` | 无 | 日历停在「冬月初三」 | `clue_found` |
| `house_passage` | `container_closet_kitchen_house` | 无 | 壁橱后是通往二楼的暗门；`house_passage_open = true` | `clue_found` |
| `house_diary_complete` | `item_diary_house` | `diary_dried` 且两次填空都正确（持有「被子」「木盒」）| 日记补全，独白读通姐姐嘱托 | `clue_found` |

## 五、本关状态变量

| 变量 | 初始 | 含义 |
| --- | --- | --- |
| `family_photo_found: bool` | false | 已看合影认出红围巾二女儿 |
| `has_match: bool` | false | 拿到火柴（客厅茶几抽屉）|
| `candle_lit: bool` | false | 客厅烛台已点亮（#6）|
| `diary_found: bool` | false | 已拿到湿日记页 |
| `diary_dried: bool` | false | 日记已在烛火上烤干显字（#16）|
| `word_tokens: Array[String]` | [] | 已收集词条：`被子` `木盒` `枕头` `相框` |
| `diary_complete: bool` | false | 两处缺词填对（#19 隐藏点）|
| `correct_room_found: bool` | false | 已进入三楼陈晚房 |
| `chime_heard: bool` | false | 已拨响三楼贝壳风铃（#17）|
| `box_latch_open: bool` | false | 木盒搭扣已拨开（#9）|
| `box_lid_open: bool` | false | 木盒滑盖已推开（#9）|
| `house_passage_open: bool` | false | 厨房壁橱暗门已推开（#10 隐藏点）|
| `letter_2_delivered: bool` | false | letter_02 已放进木盒 |
| `clues_found` | [] | 追加：`house_photo_group` `house_photo_2` `house_photo_3` `house_overlay_scarf` `house_overlay_room` `house_diary_wet` `house_diary` `house_chime` `house_word_quilt` `house_word_box` `house_word_pillow` `house_word_frame` |
| `hidden_found` | [] | 追加：`house_quilt` `house_ticket` `house_calendar` `house_passage` `house_diary_complete` |
# 01 序章 OldPostOffice

| 项 | 内容 |
| --- | --- |
| 目标 | 在停摆的旧邮局里认领三封未寄出的信（letter_01 / 02 / 03），从后门出发去森林 |
| 动线几步 | **5 步**：① 开场独白，人在分拣室，可左右移动 ② 分拣台左侧抽屉交互「拉开抽屉」拿到旧放大镜（`has_lens`，可选但被独白暗示）③ 走到分拣台，把三封信依次拿起（`letters_taken` 1→2→3）④ 可选：戴放大镜看墙上旧邮路图（隐藏点 `office_route_map`）⑤ 走到后门，三封信齐了才开 → 推门 → `LevelManager.goto("forest")` |
| 谜题怎么推 | 教学关，无推理门槛。核心门槛仍是「三封信拿齐后门才开」。整合 **#8 未上锁的房间·目镜**：同一个物件在不同持有状态下提示不同——没有放大镜看邮路图只得到「纸面受潮，字迹看不清」，拿到放大镜后再看才读出三个地名。整合 **#22 Baba Is You·改写规则** 做隐藏彩蛋：告示牌「前门 从外面钉死」旁挂着「能开」小木牌，挪过去后告示变成「前门 从外面能开」，门却纹丝不动——独白点题「钉死门的不是钉子，是镇上已经没人了」 |
| 隐藏点 | 3 个：① 前门（`office_front_door`）② 放大镜下的旧邮路图（`office_route_map`）③ 告示牌彩蛋（`office_rule_sign`）|

## 一、具体解密过程（按动线）

| 步 | 位置 / 物件 | 玩家看到 | 操作与解密过程 | 状态 / 埋点 |
| --- | --- | --- | --- | --- |
| 1 | 分拣室开场 | 灰尘、停摆的旧邮局；分拣台上压着三封信 | 开场独白 `prologue_intro`；独白末句提示「柜台抽屉里好像落着个旧物件」 | — |
| 2 | 柜台抽屉 `container_desk_drawer_office` | 柜台下方一个铜拉手小抽屉 | 交互「拉开抽屉」→ 独白「一把旧放大镜，镜片蒙了灰，擦擦还能用」→ 收入邮包；再交互「抽屉空了」 | `has_lens = true`；`clues_found` ＋ `office_lens` |
| 3 | 分拣台三封信 `item_letter_01/02/03_office` | 三封磨毛边的信封，正面收件地可见 | 依次交互「拿起这封信」→ HUD「信 1/3 → 2/3 → 3/3」；提示文字在拿走后消失 | `letters_taken` ＋ letter_01/02/03 |
| 4 | 墙上旧邮路图 `item_route_map_office`（隐藏点）| 墙上受潮发黄的旧地图 | 无 `has_lens`：交互 →「纸面受潮，字迹看不清」＋ `interaction_failed`；<br>有 `has_lens`：交互「戴上放大镜看地图」→ 画面叠一层镜片框 + 红线图层，独白读出「渔港三号 → 镇中陈宅 → 灯塔」三个地名与顺序 | 隐藏点 `office_route_map`；`clues_found` ＋ `office_route_map` |
| 5 | 后门 `door_back_office` | 通往后院的门 | 未带齐三封：交互「推开后门」→ 提示「三封信还没带齐」＋ `interaction_failed`；<br>三封齐：交互 → 开门 → 切森林 | `prologue_done = true`；`level_exit` |
| H1 | 前门 `door_front_office`（隐藏点）| 邮局正门，门缝里能看到外面钉的木板 | 交互「推前门」→ 打不开 → 独白 `front_door_locked`（门从外面钉死，战后全镇撤离、邮局关门） | 隐藏点 `office_front_door` |
| H2 | 告示牌 `item_rule_sign_office` ＋ 小木牌 `item_word_plate_office`（隐藏点）| 柜台后墙木告示牌上写着「前门 从外面钉死」；旁边钉子挂一块小木牌「能开」 | ① 看告示牌 → 独白读出告示原文；<br>② 交互小木牌「取下小木牌」→ 放进邮包；<br>③ 回到告示牌交互「把木牌挪到告示上」→ 告示文字变为「前门 从外面能开」→ 门毫无动静 → 独白「钉死门的不是钉子，是镇上已经没人了」 | `office_sign_moved = true`；隐藏点 `office_rule_sign` |

## 二、谜题整合说明

### #8 未上锁的房间 · 目镜看隐藏符号 → 放大镜看邮路图（隐藏点）
- **原型**：主角得到目镜，罩上后能看到肉眼不可见的指纹、刻痕与发光符号；没有目镜时场景平平无奇。
- **谜面元素**：抽屉里的旧放大镜（视觉焦点：铜拉手抽屉 + 一点金属灰光）；受潮地图；戴上后画面叠加黄铜镜框 + 暗红线图层；红线连接三个圆点，分别画着码头、房屋、灯塔剪影（无文字）。
- **解密过程**：拿放大镜 → 走到地图前交互 → 独白读出「渔港三号、镇中陈宅、灯塔，信要一封一封送」→ 触发隐藏点；同时这也是后三关目标的最早预告。
- **转译要点**：不做拖拽镜片，交互即切换「是否持有放大镜」的条件分支。

### #22 Baba Is You · 改写规则 → 告示牌彩蛋（隐藏点）
- **原型**：场景中散落「墙 IS STOP」等词块，推来推去改写规则，让规则对自己有利。
- **谜面元素**：墙上木告示牌（Label 叠加文字「前门 从外面钉死」）；旁边钉子上一块小木牌（Label 叠加「能开」）；挪动后告示文字重排为「前门 从外面能开」。
- **解密过程**：取小木牌 → 回告示牌交互挪字 → 文字变化 → 推前门依旧打不开 → 一句独白回收「钉死的不是门」。
- **转译要点**：只保留「取一块字牌+贴到另一句上」两步，不做自由推字；主线不需要它，纯隐藏点。

## 三、美术与交互物件摆放（单屏 640×360）

坐标以现有 `game/scenes/levels/old_post_office/old_post_office.tscn` 为基准（中心点坐标，可在 ±16 px 内微调）。美术资源路径相对 `game/assets/art/`；带「新增」的见 `谜题整合美术资源补充清单.md`。

| 区域 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 左墙 | 现有门贴图（door_front 视觉）| `door_front_office`（door）| (48, 256) | 推前门 | 保持现状；前门钉死状态可在门板上加一条斜钉木板装饰（可用 tileset 木条） |
| 柜台下方 | 新增 `props/old_post_office/counter_drawer.png`（32×24）| `container_desk_drawer_office`（container）| (424, 272) | 拉开抽屉 / 抽屉空了 | 贴在柜台正面右下，铜拉手朝外；`has_lens` 后抽屉可显示为微开 |
| 分拣台面 | 现有 `props/old_post_office/letter_01_envelope.png` 等（32×24）| `item_letter_01_office` / `02` / `03`（item）| (232,236) / (320,236) / (408,236) | 拿起这封信 | 保持现状；拿走后隐藏 |
| 后墙偏左 | 新增 `props/old_post_office/rule_sign.png`（48×24）| `item_rule_sign_office`（item）| (370, 120) | 看告示牌 / 把木牌挪到告示上 | 挂在墙面 1/3 高度；告示正文用 Label 叠在牌面中央；挪牌后替换文本 |
| 告示牌右下 | 新增 `props/old_post_office/word_plate.png`（16×12）| `item_word_plate_office`（item）| (404, 138) | 取下小木牌 | 由一根短绳挂在钉子上的位置，取下后节点隐藏；木牌文字「能开」用 Label 叠加 |
| 后墙偏右 | 现有地图底图（64×48）+ 新增 `props/old_post_office/route_map_lens.png`（64×48）| `item_route_map_office`（item）| (480, 128) | 看墙上的地图 / 戴上放大镜看地图 | 平时只显示底图；`has_lens` 后交互时激活红线叠加层，并在屏幕中央叠一层 `ui/lens_frame.png`（64×48）约 1.5 秒 |
| 右墙 | 现有门贴图 | `door_back_office`（door）| (592, 256) | 推开后门 | 保持现状 |
| 屏幕中央（叠层）| 新增 `ui/lens_frame.png`（64×48）| —（纯 UI 叠层）| 居中 | — | 仅看地图时显示，黄铜椭圆镜框、中心透明 |

**横向动线（左 → 右）**：前门 (48) → 柜台抽屉 (424,272) → 分拣台三信 (232 / 320 / 408, 236) → 告示牌 (370,120) ＋ 小木牌 (404,138) → 邮路图 (480,128) → 后门 (592,256)。

## 四、隐藏点（3 个）

| key | 触发物件 | 条件 | 玩家看到 / 独白 | 埋点 |
| --- | --- | --- | --- | --- |
| `office_front_door` | `door_front_office` | 无（随时可推）| 「门从外面钉死了……」战后撤离 | `clue_found` |
| `office_route_map` | `item_route_map_office` | `has_lens == true` | 放大镜下读出三个地名与红线顺序 | `clue_found` |
| `office_rule_sign` | `item_rule_sign_office` | 取过小木牌（`clues_found` 含 `office_word_plate`）| 告示变「前门 从外面能开」，独白点题 | `clue_found` |

## 五、本关状态变量

| 变量 | 初始 | 含义 |
| --- | --- | --- |
| `letters_taken: Array[String]` | `[]` | 已拿到的信 id；后门开启条件 `size() == 3` |
| `prologue_done: bool` | `false` | 已离开序章 |
| `has_lens: bool` | `false` | 已拿到旧放大镜（#8）|
| `office_sign_moved: bool` | `false` | 已把「能开」木牌挪到告示上（#22 隐藏点）|
| `clues_found: Array[String]` | `[]` | 本关追加：`office_lens` `office_route_map` `office_word_plate` `office_rule_sign` |
| `hidden_found: Array[String]` | `[]` | 本关追加：`office_front_door` `office_route_map` `office_rule_sign` |
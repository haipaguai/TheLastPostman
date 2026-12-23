# 02 door（房间 / 楼层 / 关卡切换）

| id | 关卡 | 门 | 交互提示 | 条件 → 结果 | 状态 | 切片 |
| --- | --- | --- | --- | --- | --- | --- |
| `door_front_office` | 序章 | 邮局前门（从外面钉死，隐藏）| 推前门 | 永远打不开 → 提示「门从外面钉死了」＋独白 | `hidden_found` ＋ `office_front_door` | 后续 |
| `door_back_office` | 序章 | 后门（通森林）| 推开后门 | `letters_taken.size() == 3` → `LevelManager.goto("forest")`；否则「三封信还没带齐」| `prologue_done = true` | 后续 |
| `door_forest_exit` | 森林 | 林间小路出口（通住宅）| 继续赶路 | `letter_1_delivered` → 结算后 `goto("abandoned_house")` | — | 后续（切片止于结算）|
| `door_kitchen_house` | 住宅 | 客厅→厨房门（整合新增）| 走进厨房 | 无 → 切到 B 厨房场景 | — | 整合新增 |
| `door_kitchen_back` | 住宅 | 厨房→客厅门（整合新增）| 回到客厅 | 无 → 切回 A 客厅场景 | — | 整合新增 |
| `door_stairs_1f_up` | 住宅 | 一层客厅右侧楼梯口（整合新增）| 上楼 | 无 → 切到 C 二楼走廊 | — | 整合新增 |
| `door_stairs_2f_down` | 住宅 | 二楼走廊左端楼梯口（整合新增）| 下楼 | 无 → 切回 A 一层客厅 | — | 整合新增 |
| `door_stairs_2f_up` | 住宅 | 二楼走廊右端楼梯口（整合新增）| 上三楼 | 无 → 切到 F 三楼走廊 | — | 整合新增 |
| `door_stairs_3f_down` | 住宅 | 三楼走廊左端楼梯口（整合新增）| 下楼 | 无 → 切回 C 二楼走廊 | — | 整合新增 |
| `door_passage_house` | 住宅 | 厨房壁橱暗门（#10 整合新增）| 钻进暗门 | `house_passage_open == true` → 玩家瞬移到 C 二楼走廊的 `passage_exit_house`（80,290）；否则提示「壁橱门关着」＋ `interaction_failed` | — | 整合新增 |
| `door_room_2f_left` | 住宅 | 二楼左间（大姐房，门牌被摘）| 推门 / 出门 | 无 → 进错房间，不锁死、不扣分（房间内同一门返回走廊）| — | 后续 |
| `door_room_2f_right` | 住宅 | 二楼右间（小妹房，门牌被摘）| 推门 / 出门 | 无 → 进错房间，不锁死、不扣分（房间内同一门返回走廊）| — | 后续 |
| `door_room_3f` | 住宅 | 三楼最里间（陈晚房，门牌被摘）| 推门 / 出门 | 无 → 进入正确房间 | `correct_room_found = true` | 后续 |
| `door_house_exit` | 住宅 | 陈宅大门（通灯塔）| 离开陈宅 | `letter_2_delivered` → 结算后 `goto("lighthouse")` | — | 后续 |
| `door_tower_entrance` | 灯塔 | 灯塔塔门 | 推开塔门 | 无 → 进入塔内，开场独白「灯果然还黑着」| — | 后续 |
| `door_lamp_room` | 灯塔 | 一层→灯室的楼梯（#14 整合变更）| 上楼去灯室 / 下楼 | 未 `lamp_lit`：给「楼梯间太黑，看不见台阶」＋ `interaction_failed`；<br>已 `lamp_lit`：切到灯室场景（灯室内同门可下楼回一层）| — | 整合变更 |
| `door_top_deck` | 灯塔 | 灯室→塔顶的吊梯口（#13 整合变更）| 上塔顶 / 下楼 | 未 `weight_on`：给「吊梯还悬在半空，得找重物压住配重板」＋ `interaction_failed`；<br>已 `weight_on`：切到塔顶平台（信箱所在）| — | 整合变更 |
| `passage_exit_house` | 住宅 | 二楼走廊暗门出口（Marker2D，非交互节点）| — | `door_passage_house` 的传送落点；仅 `house_passage_open` 后可见 | — | 整合新增 |
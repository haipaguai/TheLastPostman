# 02 森林 Forest

| 项 | 内容 |
| --- | --- |
| 目标 | 把 letter_01 送到「渔港三号」：推箱垫脚拆木板，修好断桥，穿过森林，把信交给守在屋里烧水的秀兰 |
| 动线几步 | **8 步**：① 从邮局后门进入森林，右行到断桥（过不去）② 折回左侧塌棚，把棚左的旧木箱向右推 2 格（`crate_pushed` 0→2）③ 踩着木箱看棚檐下的「渔港三号」门牌（`sign_read`），再拆下棚顶木板（`has_wood`）④ 回断桥修理点，把木板卡上转轴（`bridge_crank` 0→1）⑤ 继续交互转绞盘 2 次（`bridge_crank` → 3，`bridge_repaired`），桥面落平 ⑥ 过桥深入森林，与老太太对话（「我等他回来」）→ 交互「把信交给她」（`letter_1_delivered`）⑦ 打开信件面板读 letter_01 → 交付成功 → 结算评级 ⑧ 结算后继续赶路 → `goto("abandoned_house")` |
| 谜题怎么推 | 单链因果：断桥缺一块桥板，但木料在棚顶够不着 → 先推木箱垫脚（#12 Limbo 推箱）→ 踩箱看门牌（目的地预告）并拆下木板 → 木板卡上桥头转轴，再转绞盘 3 格让横梁落平（#1 纪念碑谷 旋转接通），**不是找钥匙**。门牌让玩家修桥前就看见「目的地就在桥那头」，解谜目标和叙事目标重合。交付是三关里唯一一次交给活人：交互提示「把信交给她」，读完信才算交付完成 |
| 隐藏点 | 3 个：① 入口藤蔓后的撤退告示牌（`forest_notice`）② 塌棚角落的旧渔网（`forest_net`）③ 老太太屋外的灶台（`forest_stove`）|

## 一、具体解密过程（按动线）

| 步 | 位置 / 物件 | 玩家看到 | 操作与解密过程 | 状态 / 埋点 |
| --- | --- | --- | --- | --- |
| 1 | 入口 (48,300) → 断桥 (850,300) | 木桥中间断了一块，桥下黑沟；提示「桥板缺了一块，脚下就是黑漆漆的沟」 | 交互断桥 → 提示「左边塌棚堆着旧木料，拆一块下来兴许能补上」＋ `interaction_failed`；断桥碰撞挡住去路 | — |
| 2 | 塌棚木箱 `device_crate_forest` (232,288) | 棚左地上一个带铁角和小轮的旧木箱；棚顶木板挂得高 | 交互「把木箱往右推」→ 箱子右移 1 格（+32 px），`crate_pushed` 0→1；再交互一次 → 到棚檐正下（296,288），`crate_pushed` = 2 → 提示「木箱卡稳了」 | `crate_pushed` 0→2 |
| 3 | 棚顶木板 `item_plank_forest` (384,266) | 悬在棚顶的旧木板 | 未垫脚（`crate_pushed < 2`）：交互 →「棚顶太高，够不着」＋ `interaction_failed`；<br>已垫脚：交互「踩着木箱拆下木板」→ 木板收入邮包，节点隐藏 | `has_wood = true`；`item_collected` |
| 3b | 棚檐门牌 `item_port_sign_forest` (360,150) | 钉在棚檐下的旧木门牌，被木板半挡 | 未垫脚：交互 →「门牌挂得太高，够不着」＋ `interaction_failed`；<br>已垫脚：交互「踩着木箱看门牌」→ 读出「渔港三号」→ 独白「桥那头就是渔港三号」 | `sign_read = true`；`clues_found` ＋ `forest_sign` |
| 4 | 断桥修理点 `device_bridge_repair_forest` (850,300) | 桥头新立了一副旧铁绞盘（转轮 + 摇柄）| 无木板：交互 →「桥板缺了一块」＋ `interaction_failed`；<br>有木板且 `bridge_crank == 0`：交互「把木板卡上转轴」→ 木板卡进缺口（视觉切 `bridge_planked.png`），绞盘转 1 格，`bridge_crank = 1` | `has_wood` → `bridge_crank = 1`；`puzzle_completed`（第一步不计）|
| 5 | 断桥修理点 `device_bridge_repair_forest` | 木板一头翘着，绞盘绳索绷紧 | `bridge_crank` 1 或 2：交互「转动绞盘」→ 每次 +1，播绞盘音效 + 横梁/板面下沉动画；`bridge_crank == 3` 时板面落平，切 `bridge_repaired.png`，关闭桥头拦路碰撞，提示变「桥修好了，可以过桥」 | `bridge_crank` → 3；`bridge_repaired = true`；`puzzle_completed` |
| 6 | 对岸屋前 `npc_xiulan_forest` (1180,300) | 坐在小木凳上烧水的老太太（`old_lady.png`）| 首次交互「和她说说话」→ 对白 `xiulan_first`「我等他回来」；再次交互提示变「把信交给她」→ 交付 letter_01，弹信件面板读信 | `letter_1_delivered = true`；`letter_read` |
| 7 | 读完信关面板 | 独白 `forest_delivered`「信……是阿念写来的。他平安就好。」 | 关面板 → 结算评级面板 | `level_exit` |
| 8 | 出口 `door_forest_exit` (1540,290) | 林间小路继续向前 | `letter_1_delivered` → 交互「继续赶路」→ 切住宅 | `goto("abandoned_house")` |

## 二、谜题整合说明

### #12 Limbo 地狱边境 · 推箱垫脚 → 推木箱够棚顶（主线）
- **原型**：推拉箱子垫脚、踩跷跷板够高处；无文字，靠场景摆放教学。
- **谜面元素**：带铁皮包角和小轮的旧木箱（暗示可推）；棚顶木板明显高于角色头顶；棚檐下门牌隐约可见；木箱地面滑轨痕迹可用 2 格浅色地板提示推动路线。
- **解密过程**：走到木箱左侧 → 交互「把木箱往右推」（每按一次 +32 px，状态 +1）→ 两次后木箱停在棚檐下 → 走到箱子旁，木板/门牌提示由「够不着」变为可交互。
- **转译要点**：不做物理推箱，纯状态位移（`crate_pushed` 0/1/2，`position.x = 232 + 32 × crate_pushed`）。

### #1 纪念碑谷 · 旋转手轮接通断桥 → 绞盘转 3 格落平桥板（主线）
- **原型**：转动带手轮的机关，立柱带动错位平台，断成两截的路径在旋转后接成一条路。
- **谜面元素**：桥头旧铁绞盘（圆形转轮 + 摇柄）；桥面缺口；每次转动一格，木板/横梁随绳索逐格下沉；转满 3 格对齐瞬间「咔」一声并让桥面变平。
- **解密过程**：有木板后到桥头 → 第 1 次交互「把木板卡上转轴」（板卡上、略翘、绞盘 +1）→ 第 2、3 次交互「转动绞盘」，每按一次转一格 → 第 3 格落平，`bridge_repaired = true`，拦路碰撞关闭。
- **转译要点**：原型「自由旋转」降为「交互一次转一格」；不要求玩家找角度，只有「转满」一个解。

### 备选（不并行）
- **#2 视错觉投影连通**：把断桥的「绞盘 3 格」换成「倒木（前景）与桥墩（背景）错位，交互推倒木一格，两段在 640×360 画面上首尾相接后启用碰撞」。成本中，作为砍掉绞盘动画时的替换方案，二选一。

## 三、美术与交互物件摆放（横向卷轴 1600×360）

坐标沿用以现有 `game/scenes/levels/forest/forest.tscn`（中心点坐标，±16 px 可调）。地面 y=324，地面物件中心 y≈300。

| 区域 (x) | 美术资源（相对 `game/assets/art/`）| 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 入口 48 | 背景 `bg/forest_bg.png` 或现有色块 | —（出生点 Marker2D）| (48,300) | — | 玩家出生；右侧 120–150 有一棵老树（Tree1）|
| 入口藤蔓 128 | 新增 `props/forest/vine_notice.png`（48×32）| `item_notice_forest`（item）| (128, 262) | 拨开藤蔓 | 挂在 Tree1 树干/藤蔓上，交互后独白（隐藏点）|
| 塌棚 280–440 | 现有 `props/forest/shed_collapsed.png`（96×64）覆盖棚体 | — | (360,300) | — | 棚体居中 280–440，棚檐高约 y=150 |
| 棚左地面 | 新增 `props/forest/crate.png`（32×32）| `device_crate_forest`（device）| (232, 288) → 推至 (296, 288) | 把木箱往右推 / 木箱卡稳了 | 初始 x=232；`crate_pushed=1` 时 x=264；=2 时 x=296 紧贴棚檐左下方 |
| 棚檐下 | 现有 `props/forest/port_sign.png`（48×16）+ Label「渔港三号」| `item_port_sign_forest`（item）| (360, 150) | 门牌挂得太高 / 踩着木箱看门牌 | 钉在棚檐下沿；`sign_read` 后 Label 继续常显 |
| 棚顶 | 现有 `props/forest/plank.png`（32×16）| `item_plank_forest`（item）| (384, 266) | 棚顶太高，够不着 / 踩着木箱拆下木板 | 现有位置；`has_wood` 后隐藏 |
| 棚角 | 新增 `props/forest/fishing_net.png`（32×24）| `item_fishing_net_forest`（item）| (426, 290) | 看旧渔网 | 叠在棚体右下角（隐藏点）|
| 断桥 758–942 | 现有 `bridge_broken.png`（96×48）；中间状态新增 `bridge_planked.png`（96×48）；修好现有 `bridge_repaired.png`（96×48）| — | (850,300) | — | `bridge_crank==0` 显示 broken；1–2 显示 planked；3 显示 repaired；`GapVisual` 与 `BridgeBlocker` 按原脚本同步 |
| 桥头左墩 | 新增 `props/forest/bridge_crank.png`（32×32）| `device_bridge_repair_forest`（device）| (782, 300) | 桥板缺了一块 / 把木板卡上转轴 / 转动绞盘 / 桥修好了 | 立在桥左墩旁，摇柄朝玩家来路；交互区覆盖桥头 ±48 px（现有 BridgeRepairPoint 位置不动）|
| 对岸 1210–1390 | 现有屋体（背景色块/后续替换）| — | (1300,300) | — | 屋窗暖黄光保持 |
| 屋前 | 现有 `characters/npc/old_lady.png`（64×48）| `npc_xiulan_forest`（npc）| (1180, 300) | 和她说说话 / 把信交给她 | 保持现状 |
| 屋右侧 | 新增 `props/forest/stove.png`（32×32）＋ 现有 `props/forest/bowl.png`（16×16，×2）| `container_stove_forest`（container）| (1412, 300) | 看看灶上 | 灶台贴屋右墙，两副碗叠放在灶面 (1412, 284)（隐藏点）|
| 出口 1540 | 路牌/树丛（tileset）| `door_forest_exit`（door）| (1540, 290) | 继续赶路 | 结算后交互切住宅 |

## 四、隐藏点（3 个）

| key | 触发物件 | 条件 | 玩家看到 / 独白 | 埋点 |
| --- | --- | --- | --- | --- |
| `forest_notice` | `item_notice_forest` | 无 | 藤蔓后撤退告示牌：全镇撤离、渔港封闭 | `clue_found` |
| `forest_net` | `item_fishing_net_forest` | 无 | 棚角旧渔网：棚子原是渔家旧棚 | `clue_found` |
| `forest_stove` | `container_stove_forest` | 无（交付前后独白不同）| 灶上温着两副碗筷，呼应「别把我的碗收起来」 | `clue_found` |

## 五、本关状态变量

| 变量 | 初始 | 含义 |
| --- | --- | --- |
| `crate_pushed: int` | 0 | 木箱向右推动格数（0→2，#12）|
| `sign_read: bool` | false | 踩箱看过「渔港三号」门牌 |
| `has_wood: bool` | false | 已拆下棚顶木板 |
| `bridge_crank: int` | 0 | 绞盘已转格数（0→3，#1）；=3 时 `bridge_repaired = true` |
| `bridge_repaired: bool` | false | 桥已修好，可通行 |
| `letter_1_delivered: bool` | false | letter_01 已交付秀兰 |
| `clues_found` / `hidden_found` | [] | `clues_found` 追加 `forest_sign`；`hidden_found` 追加 `forest_notice` `forest_net` `forest_stove` |

## 六、对现有垂直切片的影响

现有已实现的 3 个交互 id（`item_plank_forest`、`device_bridge_repair_forest`、`npc_xiulan_forest`）全部保留，只扩展条件分支：`item_plank_forest` 增加 `crate_pushed == 2` 前置；`device_bridge_repair_forest` 由「一次修好」扩展为「装板 + 转 3 格」；新增 `device_crate_forest` 与 `item_port_sign_forest` 两个节点及对应资源。
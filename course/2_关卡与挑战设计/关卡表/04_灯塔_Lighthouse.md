# 04 灯塔 Lighthouse（含结局）

| 项 | 内容 |
| --- | --- |
| 目标 | 恢复灯塔电源让灯亮起，在灯室值班日志的折页夹层里找到第三封信 letter_03，把配重吊梯放下，走上塔顶把信放进信箱，触发结局 |
| 动线几步 | **12 步**：① 推开塔门进塔（灯还黑着），一层配电箱提示「缺一根保险丝」② 值班室抽屉依次取：一盒火柴（`has_match`）、半截铜丝（`has_copper_wire`）、烧断的空保险丝管（`has_fuse_tube`）③ 楼梯口油灯「点燃油灯」（#14 塞尔达传火，`lamp_lit`），楼梯能看清了 ④ 上灯室：太暗——值班日志「太暗了，看不清」、反光镜没光 ⑤ 回一层配电箱：交互「把铜丝缠上保险丝管」（#7 机械迷城，`has_fuse`）→「装上保险丝」（`fuse_installed`）→「按箱盖的图接线」，完成 3×3 一笔画接线面板（#21 The Witness，`wire_linked` → `lighthouse_powered`），塔灯亮起 ⑥ 回灯室：反光镜转 3 格（#15 塔罗斯的法则，`mirror_angle` 0→3，`mirror_aimed`），光斑落到值班台 ⑦ 值班日志「翻开值班日志」→ 纸角折起（#5 纸境，`log_page_folded`）→「掀开折角」→ 露出油纸包着的 letter_03（`letter_3_found`）⑧ 读 letter_03 ⑨ 灯室搬工具箱上配重压板（#13 INSIDE，`weight_on`），吊梯放下 ⑩ 灯室门「上塔顶」（`door_top_deck`）⑪ 塔顶信箱交互「放进信箱」→ 读信确认 → 信落进信箱 → 静停约 3 秒（#23 幽灵诡计式闪回：老李当年把一叠信放进信箱 → 回到现在）→ 字幕「都送到了。」→ `letter_3_delivered`、`game_completed` → 结算 ⑫ 结算后结束 |
| 谜题怎么推 | 四段式。**前段「点亮楼梯」**：抽屉里凑齐火柴、铜丝、空保险丝管，先点油灯才看得见上灯室的路；**中段「修电笔」**：铜丝+空管合成保险丝 → 装进配电箱 → 按箱盖内侧示意图完成 3×3 一笔画接线 → 塔灯亮；**后段「把光引到纸上」**：灯亮后反光镜还要转 3 格把光斑引到值班台，日志才看得清，翻开后还要掀开折起的纸角才露出夹层里的信；**收尾「伏笔回收」**：森林「把信交给她」→ 住宅「放进木盒」→ 灯塔「放进信箱」，同一个按键、同一个「放进」动作；信放进信箱后不再弹任何交互提示，画面静停约 3 秒，再出字幕「都送到了。」，不给「下一关」 |
| 隐藏点 | 4 个：① 一层墙上撤离通知（`lighthouse_notice`）② 灯室望远镜对齐船灯与窗框缺口（`lighthouse_telescope`，#3 Superliminal）③ 没拿到第三封信就先上塔顶开信箱（`lighthouse_mailbox_early`）④ 日志页边三个符号对照灯室三幅小画（`lighthouse_symbols`，#20 巴别塔圣歌）|

## 一、具体解密过程（按动线）

| 步 | 位置 / 物件 | 玩家看到 | 操作与解密过程 | 状态 / 埋点 |
| --- | --- | --- | --- | --- |
| 1 | 塔门 `door_tower_entrance`（48,280）| 锈蚀的灯塔塔门 | 交互「推开塔门」→ 进入塔内一层 → 开场独白「灯果然还黑着」 | — |
| 2 | 一层值班室抽屉 `container_drawer_lighthouse`（470,272）| 值班桌的旧抽屉 | 每次交互「拉开抽屉」按序取出一件：<br>① 一盒火柴（若住宅已拿过火柴则跳过并直接给下一件）<br>② 一截裸铜丝<br>③ 一根烧断的空玻璃保险丝管<br>④ 「抽屉空了」 | `has_match`、`has_copper_wire`、`has_fuse_tube` 依次置 true |
| 3 | 楼梯口油灯 `device_oil_lamp_lighthouse`（100,200）| 墙上蒙尘的旧煤油灯（`oil_lamp_off.png`）| 无火柴：交互「点燃油灯」→「手里没有火」＋ `interaction_failed`；<br>有火柴：交互「点燃油灯」→ 火焰亮起（`oil_lamp_on.png`），照亮楼梯与墙上撤离通知 | `lamp_lit = true` |
| 4 | 灯室门 `door_lamp_room`（612,280）| 通往灯室的楼梯 | 未点油灯：交互「上楼去灯室」→「楼梯间太黑，看不见台阶」＋ `interaction_failed`；<br>已点油灯：交互 → 进入灯室 | — |
| 5 | 灯室（昏暗）| 值班台、反光镜、三幅墙上小画、窗边望远镜都只剩轮廓 | · 值班日志 `item_duty_log_lighthouse`「翻开值班日志」→「太暗了，看不清」＋ `interaction_failed`；<br>· 反光镜 `device_mirror_lighthouse`「转动反光镜」→「灯还没亮，镜子里只有黑」；<br>· 望远镜 `item_telescope_lighthouse`「望向海面」→「海面黑得看不见东西」；<br>· 三幅小画 `item_painting_*_lighthouse`「看墙上的小画」→ 独白：太阳、浪、船三个手绘符号 | — |
| 6 | 一层配电箱 `device_power_box_lighthouse`（240,240）| 铁皮配电箱，箱门半开 | 按持有状态依次解锁三段：<br>· 既无 `has_fuse` 也没有（铜丝+空管）：交互「配电箱缺一根保险丝」＋ `interaction_failed`；<br>· 有铜丝+空管 且无 `has_fuse`：交互「把铜丝缠上保险丝管」→ 修好一根保险丝；<br>· 有 `has_fuse` 未装：交互「装上保险丝」→ `fuse_installed = true`；<br>· 已装未接线：交互「按箱盖的图接线」→ 打开接线面板（#21） | `has_fuse` → `fuse_installed` |
| 6b | 接线面板 `device_wire_panel_lighthouse`（模态 UI）| 3×3 九宫格：左下总闸圆标、右上灯泡圆标、中间两格红色圆点障碍（`wire_panel.png`）| 从总闸出发，在相邻格之间逐格连线到灯泡：每按一次交互在格间前进/按方向选择，走进红点或走出格 → 提示「线断了，重来」并退回起点（写 `interaction_failed`，不惩罚）；连到灯泡 → 面板亮 → 灯光亮起，回到场景 `lamp_on.png` + `lamp_beam.png`，`lighthouse_powered = true` | `wire_linked = true` → `lighthouse_powered = true`；`puzzle_completed` |
| 7 | 灯室反光镜 `device_mirror_lighthouse`（300,280）| 可转动的黄铜反光镜（`mirror_stand.png`）| 通电后交互「转动反光镜」：每按一次 `mirror_angle` +1，镜架旋转 90°，光斑（`light_spot.png`）依次移动：<br>角度 1 → 光斑落在墙上三幅小画上，三幅画被照亮；<br>角度 2 → 光斑掠过窗边望远镜；<br>角度 3 → 光斑落到值班台 → `mirror_aimed = true`，提示「值班台亮了」；再交互提示「光已经照到值班台」 | `mirror_angle` 0→3；`mirror_aimed = true` |
| 8 | 值班日志 `item_duty_log_lighthouse`（420,262）| 值班台上摊着一本旧硬壳日志，纸页泛黄，其中一页纸角折起 | `mirror_aimed` 后交互「翻开值班日志」→ 纸页翻开（`duty_log_open.png`），页边有三个手绘符号（太阳、浪、船）→ `log_page_folded = true`，`clues_found` ＋ `lighthouse_log_signs`；<br>再次交互提示变「掀开折角」→ 掀开折角露出油纸包着的 letter_03 → 弹信件面板 | `log_page_folded` → `letter_3_found = true`；`letter_read` |
| 9 | 灯室工具箱 `item_toolbox_lighthouse`（500,298）| 角落一只沉重旧铁皮工具箱；旁边地面一块连着吊索的配重压板（`weight_platform.png`），吊梯悬在半空（`ladder_raised.png`）| 交互「把工具箱搬上压板」→ 工具箱移到压板上，压板下沉，吊梯放下（`ladder_lowered.png`） | `weight_on = true` |
| 10 | 塔顶门 `door_top_deck`（610,240）| 通塔顶的吊梯口 | 无 `weight_on`：交互「上塔顶」→「吊梯还悬在半空，得找重物压住配重板」＋ `interaction_failed`；<br>有 `weight_on`：交互 → 进入塔顶平台 | — |
| 11 | 塔顶信箱 `container_top_mailbox_lighthouse`（320,240）| 生锈铁皮信箱，投信口塞着一叠旧信封 | 持 letter_03：交互「放进信箱」→ 若尚未读信则先弹信件面板读 letter_03 → 信落进信箱 → 静停约 3 秒：画面闪回（老李当年在值班台写下一叠同样的信、一封封塞进信箱）→ 回到现在 → 画面静停 → 字幕「都送到了。」→ `letter_3_delivered = true`、`game_completed = true` → 结算 | `letter_3_delivered`、`game_completed`；`puzzle_completed` |
| H3 | 提前开信箱 `container_top_mailbox_lighthouse` | 未拿信先上塔顶 | 无 letter_03：交互提示「看看信箱」→ 看到里面塞着一叠相同的信封，每封都写着「交到最后还留在这里的人」 | 隐藏点 `lighthouse_mailbox_early` |

## 二、隐藏点解密过程

| 步 | 物件 | 操作与解密 | 状态 |
| --- | --- | --- | --- |
| H1 | 一层撤离通知 `item_notice_lighthouse`（560,170，`notice_paper.png`）| 交互「看通知」→ 独白：撤离日期、全镇撤空、「灯塔留一人值守」→ 隐藏点；点油灯后独白会多一句「油灯是老李留的」 | `lighthouse_notice` |
| H2 | 灯室望远镜 `item_telescope_lighthouse`（560,250，`telescope.png`，#3 Superliminal）| 需 `lighthouse_powered`。交互「望向海面」→ 进入望远镜视野：海面 + 近处窗框 + 远处一点船灯；每按一次交互视野横移一格（`telescope_angle` 0→1→2 循环）。当角度 = 2 时船灯正好与窗框缺口对齐 → 独白「船正朝灯光驶来」→ 隐藏点；其余角度只有独白「雾里什么都看不清」 | `lighthouse_telescope` |
| H3 | 塔顶信箱提前交互 | 见 §一 步 11 下方的 H3 行 | `lighthouse_mailbox_early` |
| H4 | 三幅小画 `item_painting_sun/wave/boat_lighthouse`（200/244/288,140，#20 巴别塔圣歌）| 前置：`log_page_folded`（日志翻开后页边能看到三个手绘符号，`clues_found` 含 `lighthouse_log_signs`）。<br>依次走到三幅小画前交互「对照日志上的符号」→ 每次对照成功 `symbols_solved` +1（`clues_found` 记 `symbol_sun` / `symbol_wave` / `symbol_boat`）；<br>三幅全对 → 独白「三个符号对上了：太阳、浪、船——日志背面透出一行铅笔字：给最后还留在这里的人」→ 隐藏点 | `symbols_solved` 0→3；`lighthouse_symbols` |

## 三、谜题整合说明

### #7 机械迷城 · 零件拼装 → 铜丝+空管合成保险丝（主线）
- **原型**：拾取零件拼出工具，再对位使用。
- **谜面元素**：值班室抽屉三次取出：火柴盒（`matchbox.png` 复用）→ 半截铜丝（`copper_wire.png`）→ 烧断的空保险丝管（`fuse_tube.png`）；配电箱前交互合成 `fuse.png`（缠好铜丝的保险丝）。
- **解密过程**：抽屉取齐 → 回配电箱交互「把铜丝缠上保险丝管」→ 提示变「装上保险丝」。
- **转译要点**：合成在配电箱前按交互自动完成，不做道具栏拖放。

### #14 塞尔达传说 · 火把传火 → 楼梯口油灯（主线）
- **原型**：火把点燃火盆/火炬照亮并开启前路。
- **谜面元素**：成对煤油灯 `oil_lamp_off.png` / `oil_lamp_on.png`（墙上，32×48）；「点燃油灯」提示；点亮后楼梯由暗变亮，同时把墙上撤离通知照出来。
- **解密过程**：抽屉取火柴 → 走到一层楼梯口油灯交互「点燃油灯」→ `lamp_lit = true` → 楼梯门可交互上楼。
- **转译要点**：只作开关条件，不做火焰携带。

### #21 The Witness · 网格一笔画 → 配电箱接线面板（主线）
- **原型**：方格面板上一笔画线，规则由环境/示例教学；画对发光，画错震动。
- **谜面元素**：`wire_panel.png`（128×128）：3×3 九宫格凹槽、左下圆形总闸标记、右上小灯泡标记、中间两格红色圆点障碍；无任何文字数字；规则示例直接画在配电箱箱盖内侧（同一张图的缩略版）。
- **解密过程**：装好保险丝后交互配电箱 → 打开面板（模态）→ 从总闸出发逐格连线 → 踩到红点/出界则「线断了，重来」并退回起点 → 连到灯泡即完成 → 合闸灯亮。
- **转译要点**：方向输入用交互键在相邻格间循环选择（单键走格），不引入滑动；路径长度 5 格左右即可。

### #15 塔罗斯的法则 · 激光与反射 → 反光镜对准值班台（主线）
- **原型**：激光经连接器转向射入接收器开门，可被阻挡，光路一目了然。
- **谜面元素**：`mirror_stand.png`（48×48）；暖黄光斑 `fx/light_spot.png`（32×32）；三个角度各照亮一样东西（三幅小画 → 望远镜 → 值班台）；对准时值班台亮起，提示变「值班台亮了」。
- **解密过程**：通电后反复交互「转动反光镜」3 次 → 光斑移到值班台 → `mirror_aimed = true` → 值班日志可读。
- **转译要点**：转动即状态 +1，光斑位置 = 预设坐标数组[mirror_angle]。

### #5 纸境 · 折叠纸面 → 值班日志折角夹层（主线）
- **原型**：在折痕处翻折纸页改变结构，露出下一页/新路径。
- **谜面元素**：`duty_log.png`（合上）→ `duty_log_open.png`（摊开，一页纸角折起）→ 掀开折角后露出油纸包着的 `letter_03_envelope.png`。
- **解密过程**：日志第一次交互「翻开值班日志」→ 纸角折起，露出页边三个符号（接 #20）；第二次交互「掀开折角」→ 夹层里的信露出来 → 读信。
- **转译要点**：两次交互两个状态（`log_page_folded`、`letter_3_found`）。

### #13 INSIDE · 压板配重 → 配重压板放下吊梯（主线）
- **原型**：把重物放上压板、借配重让另一头的升降装置升起/落下。
- **谜面元素**：`toolbox.png`（32×24 旧铁皮工具箱）、`weight_platform.png`（48×16 铁质压板连着吊索）、成对吊梯 `ladder_raised.png` / `ladder_lowered.png`（32×64）。
- **解密过程**：灯室角落交互工具箱「把工具箱搬上压板」→ 压板下沉、吊梯放下 → 塔顶门可交互。
- **转译要点**：一次交互完成搬运，不引入拖重物。

### #20 巴别塔圣歌 · 符号破译 → 日志符号对照三幅小画（隐藏点）
- **原型**：反复见到的符号与场景互证，全部对上后词典定格给出真义。
- **谜面元素**：灯室墙面三幅小木框画 `wall_painting_sun/wave/boat.png`（32×32，分别画太阳、波浪、小船，无文字）；日志页边三个相同手绘符号；三幅对完后日志背面透出铅笔字。
- **解密过程**：翻开日志（`log_page_folded`）→ 读提示「页边有三个符号」→ 依次到三幅小画前交互「对照日志上的符号」→ 三幅全对 → 触发隐藏点，独白读出日志背面一行字。
- **转译要点**：不做词典 UI，三幅小画即三个验证点；对错反馈是「这个对不上」＋ `interaction_failed`。

### #3 Superliminal · 强制透视对齐 → 望远镜对船灯（隐藏点）
- **原型**：把远处物体与近处参照对齐，制造原本不存在的通路/发现。
- **谜面元素**：`telescope.png`（48×32 黄铜望远镜）；视野内的近处窗框缺口 + 远处船灯；每次交互视野横移一格，对齐时船灯正好嵌进窗框缺口。
- **解密过程**：通电后到望远镜交互「望向海面」→ 视野三档循环 → 角度 2 对齐 → 看见船朝灯光驶来 → 触发隐藏点。
- **转译要点**：三档 `telescope_angle`，对齐即触发；纯视觉，不影响主线。

### #23 Outer Wilds / 幽灵诡计 · 回溯叙事 → 结局闪回（叙事演出）
- **原型**：幽灵诡计在死亡瞬间回溯改写因果；Outer Wilds 把「知道」当钥匙。
- **谜面元素**：信箱投信口的一叠旧信封；闪回 2 秒静帧（老李在值班台写信 → 把一叠信塞进信箱）；回到现在后画面静停 3 秒 → 字幕「都送到了。」。
- **解密过程**：没有新操作；信放进信箱即自动演出。
- **转译要点**：纯镜头/字幕脚本，不改任何状态机；信息继承沿用现有 `GameState`（重进关卡线索不清零，评级只重计时）。

## 四、美术与交互物件摆放（每屏 640×360，按区域逐屏）

灯塔共 3 个 640×360 场景（一层、灯室、塔顶；塔外为背景图 `bg/lighthouse_bg.png`）。坐标为每屏内中心点坐标；美术资源相对 `game/assets/art/`，带「新增」的见 `谜题整合美术资源补充清单.md`。

### L1 · 灯塔一层（塔内）
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 最左 | 现有 `bg/lighthouse_bg.png` 仅塔外用；室内用 `tiles/lighthouse/lighthouse_tileset.png` | `door_tower_entrance`（door，入口）| (48, 280) | 推开塔门 | 进入时玩家出生在 (90,300) |
| 墙左中 | 新增 `props/lighthouse/oil_lamp_off.png` / `oil_lamp_on.png`（各32×48）| `device_oil_lamp_lighthouse`（device）| (100, 200) | 点燃油灯 / 油灯亮着 | 挂在楼梯口左侧墙面；`lamp_lit` 切 on 图 |
| 墙中左 | 现有 `props/lighthouse/power_switch_off.png` / `power_switch_on.png`（各32×32）| `device_power_box_lighthouse`（device）| (240, 240) | 配电箱缺一根保险丝 / 把铜丝缠上保险丝管 / 装上保险丝 / 按箱盖的图接线 / 灯已经亮着 | 挂在墙上；`lighthouse_powered` 切 on 图；接线面板从该处弹出（模态）|
| 右侧值班桌 | 新增 `props/abandoned_house/counter_drawer_small.png` 复用（32×24）| `container_drawer_lighthouse`（container）| (470, 272) | 拉开抽屉 / 抽屉空了 | 值班桌前沿；可取三次 |
| 墙右 | 新增 `props/lighthouse/notice_paper.png`（32×40）| `item_notice_lighthouse`（item）| (560, 170) | 看通知 | 贴墙（隐藏点）|
| 最右楼梯口 | `tiles/lighthouse/lighthouse_tileset.png` 金属楼梯 | `door_lamp_room`（door）| (612, 280) | 上楼去灯室 | 需 `lamp_lit`，否则提示太黑 |

### L2 · 灯室
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 最左楼梯口 | tileset 金属楼梯 | `door_lamp_room`（door，返回）| (40, 280) | 下楼 | 回 L1 |
| 后墙三幅小画 | 新增 `props/lighthouse/wall_painting_sun.png` / `wave.png` / `boat.png`（各32×32）| `item_painting_sun_lighthouse` / `item_painting_wave_lighthouse` / `item_painting_boat_lighthouse`（item）| (200,140) / (244,140) / (288,140) | 看墙上的小画 / 对照日志上的符号 | 三只小木框横排在值班台上方的墙；昏暗时变暗，光斑照过后变亮（#20）|
| 地面中左 | 新增 `props/lighthouse/mirror_stand.png`（48×48）| `device_mirror_lighthouse`（device）| (300, 280) | 转动反光镜 / 光已经照到值班台 | 落地黄铜反光镜，镜面朝上；转头方向随 `mirror_angle` |
| 值班台 | 现有 `props/lighthouse/duty_log.png`（32×32）→ 新增 `duty_log_open.png`（32×40）| `item_duty_log_lighthouse`（item）| (420, 262) | 翻开值班日志 / 掀开折角 | 放在值班台上；`mirror_aimed` 前提示「太暗了，看不清」；翻开后切 open 图 |
| 光斑（动态）| 新增 `fx/light_spot.png`（32×32）| —（纯视觉节点）| 三处停靠点：(244,140) → (560,250) → (420,262) | — | 随 `mirror_angle` 1/2/3 移动到对应坐标，最后停在值班台 |
| 窗边右侧 | 新增 `props/lighthouse/telescope.png`（48×32）| `item_telescope_lighthouse`（item）| (560, 250) | 望向海面 | 窗边三脚架望远镜；通电后可用（隐藏点）|
| 地面右 | 新增 `props/lighthouse/toolbox.png`（32×24）| `item_toolbox_lighthouse`（item）| (500, 298) | 把工具箱搬上压板 | 初始在角落地面 |
| 地面右下 | 新增 `props/lighthouse/weight_platform.png`（48×16）| `device_weight_lift_lighthouse`（device，信息点）| (546, 306) | 压板是空的 / 压板被压得吱呀响 | 压板上暂时放工具箱；`weight_on` 后工具箱视觉移到 (546, 292) |
| 最右吊梯口 | 新增 `props/lighthouse/ladder_raised.png` / `ladder_lowered.png`（各32×64）| `door_top_deck`（door）| (610, 240) | 上塔顶 | 无 `weight_on` 时梯子悬在半空（raised）；有则放下（lowered）|

### L3 · 塔顶平台
| 区域/位置 | 美术资源 | 交互物件 id（类型）| 建议坐标 (x,y) | 交互提示 | 摆放与显示说明 |
| --- | --- | --- | --- | --- | --- |
| 中部 | 现有 `props/lighthouse/mailbox_top.png`（32×48）| `container_top_mailbox_lighthouse`（container）| (320, 240) | 放进信箱 / 看看信箱 | 生锈铁皮信箱；结局演出在此触发（#23 闪回叠层用全屏遮罩 + 字幕，无需新图）|
| 左侧返回 | tileset 门洞 | `door_top_deck`（door，返回）| (48, 280) | 下楼 | 回 L2（回不回去均可，结局已在信箱）|

## 五、隐藏点（4 个）

| key | 触发物件 | 条件 | 玩家看到 / 独白 | 埋点 |
| --- | --- | --- | --- | --- |
| `lighthouse_notice` | `item_notice_lighthouse` | 无 | 撤离日期、「灯塔留一人值守」 | `clue_found` |
| `lighthouse_telescope` | `item_telescope_lighthouse` | `lighthouse_powered` 且 `telescope_angle == 2` | 船灯与窗框缺口对齐，看见船朝灯光驶来 | `clue_found` |
| `lighthouse_mailbox_early` | `container_top_mailbox_lighthouse` | 未持有 letter_03 | 信箱里一叠相同信封 | `clue_found` |
| `lighthouse_symbols` | `item_painting_sun/wave/boat_lighthouse` | `log_page_folded`，三幅各对照一次（`symbols_solved == 3`）| 日志背面透出铅笔字「给最后还留在这里的人」 | `clue_found` |

## 六、本关状态变量

| 变量 | 初始 | 含义 |
| --- | --- | --- |
| `lamp_lit: bool` | false | 一层楼梯口油灯已点燃（#14）|
| `has_copper_wire: bool` | false | 拿到半截铜丝（#7）|
| `has_fuse_tube: bool` | false | 拿到空保险丝管（#7）|
| `has_fuse: bool` | false | 已合成可用保险丝（#7，成功后消耗铜丝与空管）|
| `fuse_installed: bool` | false | 保险丝已装进配电箱 |
| `wire_linked: bool` | false | 接线面板 3×3 一笔画完成（#21）|
| `lighthouse_powered: bool` | false | 塔灯已通电亮起 |
| `mirror_angle: int` | 0 | 反光镜已转格数（0→3，#15）|
| `mirror_aimed: bool` | false | 光斑已落到值班台（`mirror_angle == 3`）|
| `log_page_folded: bool` | false | 值班日志已翻开、纸角折起（#5）|
| `letter_3_found: bool` | false | 已掀开折角取得 letter_03 |
| `weight_on: bool` | false | 工具箱已搬上压板，吊梯放下（#13）|
| `telescope_angle: int` | 0 | 望远镜视野档位（0/1/2 循环，#3 隐藏点）|
| `symbols_solved: int` | 0 | 已对照成功的符号数（0→3，#20 隐藏点）|
| `letter_3_delivered: bool` | false | letter_03 已放进塔顶信箱 |
| `game_completed: bool` | false | 结局完成 |
| `clues_found` | [] | 追加：`lighthouse_log_signs` `symbol_sun` `symbol_wave` `symbol_boat` `lighthouse_log_back` |
| `hidden_found` | [] | 追加：`lighthouse_notice` `lighthouse_telescope` `lighthouse_mailbox_early` `lighthouse_symbols` |

> 共用变量：`has_match`（住宅或灯塔值班室抽屉取得，两关共用不重置）。
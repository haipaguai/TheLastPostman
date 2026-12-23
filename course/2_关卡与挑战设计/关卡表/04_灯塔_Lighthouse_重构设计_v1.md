# 04・灯塔 Lighthouse・新流程设计（重构稿 v1）

> 状态：
>
> **设计稿，待指导确认，未改任何游戏代码**
>
> 。旧版设计仍见 
>
> `04_灯塔_Lighthouse.md`
>
> 。
> 基准：L1/L2/L3 三张新背景图（640×360）+ 当前 
>
> `lighthouse_room_base.gd`
>
>  里仅存的两处通行交互（L1 楼梯口 (400,268)、L2 木梯 (536,244)）+ L3 已放回放大 2 倍的信箱 (320,240)。



***

## 0. 一句话

**老李走前不是修不好灯，是亲手把灯拆开了，把「火、油、光」三样东西分开放好，留了一张《交班条》给下一个来的人。玩家照着交班条把三样东西归位、点亮塔灯，光斑照回值班台后翻开值班簿，在折角里拿到第三封信，上塔顶投进信箱。**



***

## 1. 对前 3 章新设计的对位（沿用同一套 "关卡语法"）



| 关卡         | 给线索 / 规矩的那张纸                         | 锁 / 机关                     | 实体操作链                                               | 送达动作         |
| ---------- | ------------------------------------ | -------------------------- | --------------------------------------------------- | ------------ |
| 序章         | 公示板全家福上散落的铅笔数字 **0910**              | 四位滚轮数字锁（柜台抽屉）              | 开锁 → 三封信依次入包                                        | 领信出发         |
| 森林         | 藤蔓后告示：9 户→1 户、7 旬、连下 3 天雨 → **9173** | 四位滚轮数字锁（屋前木箱）              | 木板 → 拨草见梯 → 扶梯 → 上屋顶 → 补漏 → 秀兰道谢                    | 把信交给她（活人）    |
| 住宅         | 墙上的信（陈晚写的认门规矩）                       | 四把 "信物锁"：火柴 / 车票 / 枕头 / 认人 | 看三间房 → 三楼最里间 → 木盒拨扣、推盖 → 放进木盒                       | 放进木盒         |
| **灯塔（本稿）** | **布告板上的《交班条》+ 右墙海图**                 | **四位滚轮数字锁（值班小间门）+ 灯座三步**   | **拿火柴、开小间取灯油 → 灯座添油、点芯 → 转透镜四格（光走过 海→船→岸 → 回到值班台）** | **把信放进塔顶信箱** |

三条沿用前 3 章的硬规矩：



1. **线索全部在场景里**：数字锁的密码藏在海图上（像 0910 在照片里、9173 在告示里），不弹 "请输入密码" 式的题外 UI；只复用已有的四位滚轮锁面板。

2. **不卡死、可做错、可反悔**：灯座顺序错了只说一句原因；滚轮锁 Esc 可退出；上下楼自由，不设门禁。

3. **交互点全部贴在背景已画好的东西上**：布告板、工作台、海图、中间木门、罐架、楼梯、大透镜、三幅画、木箱、木梯、楼梯井、信箱、旗杆 —— 不新增与背景不匹配的占位贴图。



***

## 2. 场景架构（三层・物件与坐标）

坐标是 640×360 屏内中心点；"依托"= 该交互点贴着的背景已绘元素（坐标由新背景实测估算，落地时 ±8px 微调）。**标 ★ 的是新增交互点，其余是已存在或调整位置的。**

### L1・一层（值班间 / 门厅）



| 物件                              | 类型        | 建议坐标            | 依托（背景里的东西）          | 交互提示         | 作用                                             |
| ------------------------------- | --------- | --------------- | ------------------- | ------------ | ---------------------------------------------- |
| `item_corkboard_lighthouse` ★   | item      | (60, 172)       | 左侧木架下的软木板（左半张大纸）    | 看布告板         | **主线线索纸《交班条》**：三样东西的位置 + 滚轮锁的读法 + 光路顺序         |
| `item_notice_lighthouse` ★      | item      | (101, 143)      | 同一块软木板右上角那张小纸       | 看那张通知        | 隐藏点 `lighthouse_notice`：《撤离通知》"灯塔留一人值守"        |
| `container_drawer_lighthouse`   | container | (110, 252)      | 左侧工作台桌沿（台面下）        | 拉开抽屉 / 抽屉空了  | 拿 **火柴**（复用 `has_match`）                       |
| `item_map_lighthouse` ★         | item      | (591, 155)      | 右墙挂的旧海图             | 看墙上的海图       | **四位数字线索**（见 §4.1）                             |
| `container_closet_lighthouse` ★ | container | (307, 182)      | **背景正中的那扇木门**（值班小间） | 推推这扇门 / 值班小间 | **四位滚轮数字锁** → 开锁取 **灯油**（`has_lighthouse_oil`） |
| `door_lamp_room_lighthouse`     | door      | (400, 268)（无贴图） | 背景右侧木楼梯底部           | 上楼去灯室        | → L2 (90, 300)（已实现，保留）                         |
| （可选氛围）窗                         | —         | (185, 145)      | 背景中左的窗（望得见海和远处一点灯光） | 看窗外          | 纯独白：雾、海、远处的灯                                   |

### L2・灯室



| 物件                                            | 类型     | 建议坐标                                | 依托               | 交互提示                                  | 作用                                       |
| --------------------------------------------- | ------ | ----------------------------------- | ---------------- | ------------------------------------- | ---------------------------------------- |
| `device_lighthouse_lamp` ★（灯座 + 透镜）           | device | (322, 158) 交互区约 200×110 覆盖透镜下缘      | 顶部中央的大透镜及吊环      | 看看灯座 / 给灯座添油 / 点燃灯芯 / 转动透镜 / 光已经照到值班台 | **主线点灯三步**：添油 → 点芯 → 转透镜 4 格             |
| `item_painting_sea_lighthouse` ★              | item   | (223, 209)                          | 后墙左画框：灰蓝的海、礁石与白浪 | 看墙上的画 / 对照日志上的记号                      | 画①「海」；光斑第 1 格落点；隐藏点 `lighthouse_symbols` |
| `item_painting_boat_lighthouse` ★             | item   | (269, 206)                          | 后墙中画框：泛黄纸上的双桅帆船  | 同上                                    | 画②「船」；光斑第 2 格落点                          |
| `item_painting_shore_lighthouse` ★            | item   | (309, 217)                          | 后墙右画框：绿树与岸上的屋子   | 同上                                    | 画③「岸」；光斑第 3 格落点                          |
| `item_duty_log_lighthouse`                    | item   | (416, 262)                          | 中右那堆木箱的箱顶（值班台）   | 翻开值班日志 / 掀开折角 / 值班日志                  | 光斑落到值班台后可读 → 折角 → **letter\_03**         |
| `door_lamp_room_lighthouse` ★                 | door   | (100, 284)（无贴图）                     | 左侧地板的下楼楼梯井 + 栏杆  | 下楼                                    | → L1 (400, 300)（补齐 L1↔L2 往返）             |
| `door_top_deck_lighthouse`                    | door   | (536, 244)（无贴图）                     | 右侧靠墙的木梯（中段）      | 上塔顶                                   | → L3 (90, 300)（已实现，保留）                   |
| `light_spot` / `lens_glow` / `lamp_beam`（纯视觉） | fx     | 随状态                                 | —                | —                                     | 光斑四站：画① → 画② → 画③ → 值班台；点着后透镜发光 + 光束     |
| （可选氛围）大窗 / 木桶 / 阀门管道                          | —      | (118,175) / (212, 272) / (618, 250) | 背景左侧大窗、桶、右侧管道阀门  | 看看 / 拧拧                               | 纯独白，无状态（阀门若想参与谜题见 §4.5 变体）               |

### L3・塔顶平台



| 物件                                 | 类型        | 建议坐标               | 依托           | 交互提示        | 作用                                                 |
| ---------------------------------- | --------- | ------------------ | ------------ | ----------- | -------------------------------------------------- |
| `container_top_mailbox_lighthouse` | container | (320, 240) ×2（已实现） | 平台中央浅色木板     | 放进信箱 / 看看信箱 | 结局；没拿信先看 = 隐藏点 `lighthouse_mailbox_early`          |
| `door_top_deck_lighthouse` ★       | door      | (140, 286)（无贴图）    | 左下舱口 + 往下的木梯 | 下楼          | → L2 (536, 300)（补齐 L2↔L3 往返；上一轮按要求撤掉的梯子交互以无贴图方式加回） |
| `item_flag_lighthouse` ★           | item      | (562, 165)         | 右侧旗杆上褪色的旗    | 看看那面旗       | 隐藏点 `lighthouse_flag`                              |

**动线**（全自由，无单向门、无门禁）：



```
          L1 一层                           L2 灯室                         L3 塔顶
  ┌──────────────────────────┐    ┌───────────────────────────┐   ┌───────────────┐
  │ 布告板→交班条             │    │  大透镜/灯座：添油→点芯→转 │   │               │
  │ 抽屉→火柴                 │    │   ①海 ②船 ③岸 → 值班台    │   │   信箱(320,240)│
  │ 海图→四位密码 → 小间门锁  │ →  │  三幅画（看/对照）         │ ↔ │   旗杆(562,165)│
  │ 小间→灯油                 │ ↔  │  值班日志（箱顶 416,262）  │   │               │
  │ 楼梯口 (400,268) ─────────┼────┤  楼梯井 (100,284) 下楼    │   │  舱口 (140,286)│
  └──────────────────────────┘    │  木梯 (536,244) 上塔顶 ────┼───┤  下楼         │
                                   └───────────────────────────┘   └───────────────┘
```



***

## 3. 主线流程（金路径 11 步，玩家视角）



| 步  | 位置 / 物件                                     | 玩家看到                              | 操作与解密过程                                                                                                                                                                                | 状态 / 埋点                                                                                         |
| -- | ------------------------------------------- | --------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| 1  | L1 开场（出生 (90,300)）                          | 灯黑着，一层值班间：布告板、工作台、海图、一扇关着的木门、右侧楼梯 | 开场独白 `lighthouse_intro` 改：「灯果然还黑着。门厅里一股潮味，布告板上钉满了纸。」                                                                                                                                   | —                                                                                               |
| 2  | 布告板 `item_corkboard_lighthouse`             | 软木板上钉着七八张纸，最左那张是铅笔写的《交班条》         | 交互「看布告板」→ 读出《交班条》全文（§6.2）：火柴在工作台抽屉、灯油在值班小间（四位滚轮锁，数在海图上，从码头往外数）、透镜歪了要转四格（光依次照见海→船→岸→回到值班台）                                                                                              | `clues_found` ＋ `lighthouse_handover`                                                           |
| 3  | 工作台抽屉 `container_drawer_lighthouse`         | 工作台桌沿一只旧抽屉                        | 交互「拉开抽屉」→ 拿到一盒受潮的火柴 `has_match = true`；再交互「抽屉空了」                                                                                                                                       | `has_match`                                                                                     |
| 4  | 海图 `item_map_lighthouse`                    | 右墙挂着一张旧海图，图上用铅笔圈了四个地方             | 交互「看墙上的海图」→ 读出四个圈的位置与数字（自上而下 6、8、3、1；最底下靠码头的是 1）→ 结合《交班条》"从码头往外数"→ **1386**                                                                                                            | `clues_found` ＋ `lighthouse_map`                                                                |
| 5  | 值班小间门 `container_closet_lighthouse`         | 一扇厚木门，门缝里透不出光，门上挂着一把四位铁皮滚轮锁       | 交互「推推这扇门」→ 弹滚轮锁面板（复用四位滚轮 UI，CODE `1386`）→ 拨对立刻「咔哒」开锁 → 独白：门后是间放备件的小间，靠门木架上搁着一只没开封的灯油 → `has_lighthouse_oil = true`；Esc 可退，再按可重开                                                        | `lighthouse_closet_open`、`has_lighthouse_oil`；`puzzle_completed`                                |
| 6  | 楼梯口 (400,268)                               | 木楼梯通往上头                           | 交互「上楼去灯室」→ 切 L2                                                                                                                                                                        | 已有                                                                                              |
| 7  | L2 灯室 → 大透镜 / 灯座 `device_lighthouse_lamp`   | 头顶悬着巨大的透镜，灯座里干着；后墙三幅画（海 / 船 / 岸）  | 三步状态机：・无油交互「看看灯座」→「灯座是干的，油槽见了底」（`interaction_failed`）・有油交互「给灯座添油」→ 注油，灯芯吃透油（`oil_poured`）・交互「点燃灯芯」→ 无火柴提示；有火柴 → 火苗立起（`wick_lit`），光还困在透镜里・交互「转动透镜」×4：光斑落 画①海 → 画②船 → 画③岸 → 值班台；到第 4 格灯亮 | `oil_poured`、`wick_lit`、`lens_turns` 0→4、`mirror_aimed`、`lighthouse_powered`；`puzzle_completed` |
| 8  | 值班日志 `item_duty_log_lighthouse`（箱顶 416,262） | 箱顶摊着一本旧硬壳日志，纸页泛黄，有一页纸角折着          | 未照到值班台：交互「翻开值班日志」→「太暗了，看不清纸上的字」（`interaction_failed`）照到后：「翻开值班日志」→ 页边三个铅笔记号（浪 / 帆 / 屋顶），纸角折着（`log_page_folded`）再交互「掀开折角」→ 油纸包里露出一封信 → 弹信件面板读新 letter\_03                               | `log_page_folded` → `letter_3_found`；`letter_read`                                              |
| 9  | 木梯 (536,244)                                | 靠墙的木梯通向塔顶天窗                       | 交互「上塔顶」→ 切 L3                                                                                                                                                                          | 已有                                                                                              |
| 10 | 塔顶信箱 (320,240)                              | 放大的生锈铁皮信箱，投信口塞着一叠旧信封              | 持信交互「放进信箱」→（未读则先读信）→ 信落进信箱 → 静停约 3 秒，闪回「多年前，看灯的老李把一叠信塞进信箱」→ 回到现在 → 字幕「都送到了。」→ 结算                                                                                                       | `letter_3_delivered`、`game_completed`；`puzzle_completed`                                        |
| 11 | 结算后                                         | —                                 | 本关即结局，不设下一关                                                                                                                                                                            | —                                                                                               |

> 玩家也可以先上 L2/L3 再回来做 L1：三幅画、值班日志、木梯、信箱都能先看，只给 "太暗 / 干着 / 信箱一叠信" 的预埋伏笔，不卡任何一步。



***

## 4. 核心谜题机制说明

### 4.1 海图四位数字砖 → 滚轮锁（对应 序章 0910 / 森林 9173）



* **谜面**：《交班条》第二条 ——「小间的门我上了把四位滚轮锁。数我抄在海图上了。我圈了四个地方，按出港的路，从码头往外，一个地方一个数。」

* **看海图** 读出（`lighthouse_map_lines`）：

> 「海图上用铅笔圈了四个地方，一圈一个数：
> 最上头的圈，是 6；往下是 8；再往下是 3；
> 最底下、紧挨着码头的那个圈，是 1。
> —— 老李的字：从码头往外数。」



* **解**：码头在图的下方 → 自下而上读 → **1 3 8 6**（`1386`）。

* **锁定**：复用 `forest_digit_lock.gd` 的 4 轮 UI（新皮 / 换 CODE，或抽成通用 `digit_lock` 场景，CODE 由外部传入）。

* **反馈**：没开锁时门提示「推推这扇门」；开锁瞬间播 `drawer_lock_unlock.wav`（已有）；开锁后提示变「值班小间」。

* **容错**：Esc / 「先不开了」退出，随时可再拨；拨错只重置回 0000（沿用现有行为）。

* **实现建议**：数字只出现在对话与解法里，不加贴图；若想给玩家 "看得见" 的线索，可在海图右墙加一层 32×40 的铅笔圈小贴图 `map_marks.png`（可选美术）。

### 4.2 灯座三步（对应 森林 修屋顶的实体操作链）

一个节点、三阶段，全部只读 `GameState`：



| 阶段   | 条件                                 | 提示       | 交互后                            | 独白                                                                                                 |
| ---- | ---------------------------------- | -------- | ------------------------------ | -------------------------------------------------------------------------------------------------- |
| 0 干着 | `oil_poured == false` 且无油          | 看看灯座     | 不变                             | `lighthouse_lamp_dry`：灯座是干的，油槽见了底。得找灯油来。                                                           |
| 0→1  | 有 `has_lighthouse_oil`             | 给灯座添油    | `oil_poured = true`（消耗油）       | `lighthouse_lamp_oil`：灯油顺着油槽注进去，灯芯慢慢吃透了油。                                                          |
| 1→2  | `oil_poured` 且 `wick_lit == false` | 点燃灯芯     | 无火柴：失败独白；有火柴：`wick_lit = true` | `lighthouse_lamp_no_match`：灯芯浸了油，可手里没有火。`lighthouse_lamp_lit`：火柴凑近灯芯，噗的一声，火苗立起来了。光还困在透镜里 —— 透镜是歪的。 |
| 2→3  | `wick_lit` 且 `lens_turns < 4`      | 转动透镜     | `lens_turns += 1`              | 见 4.3                                                                                              |
| 3    | `lens_turns == 4`                  | 光已经照到值班台 | 无                              | `lighthouse_lamp_aimed_again`                                                                      |

### 4.3 透镜四格光路（对应旧版 "反光镜 3 格"，扩成 4 格，与三幅画绑定）



* 每转一格，`light_spot.png`（32×32，已有）跳到下一站，并让对应那幅画短暂变亮（画框上加亮 / 叠暖光，可用简单 modulate 或贴图）：



| `lens_turns` | 光斑落点坐标         | 被照亮的画 | 独白                                                           |
| ------------ | -------------- | ----- | ------------------------------------------------------------ |
| 1            | 画① (223, 209)  | 海     | `lighthouse_lens_turn_1`：透镜转过一格，光斑落在左边的画上 —— 是海。             |
| 2            | 画② (269, 206)  | 船     | `lighthouse_lens_turn_2`：再转一格，光斑挪到中间那幅 —— 一条船。               |
| 3            | 画③ (309, 217)  | 岸     | `lighthouse_lens_turn_3`：第三格，光斑照到了右边的画 —— 岸上的屋子。             |
| 4            | 值班台 (416, 262) | 值班簿   | `lighthouse_lens_turn_4`：最后一格。三幅画都亮过了，光斑稳稳落回值班台。值班簿上的字，看得清了。 |



* 第 4 格同时 `mirror_aimed = true`、`lighthouse_powered = true`；视觉：`lens_glow.png`（新增，约 190×170 暖光晕，叠在背景大透镜上，可做成两帧 / 呼吸）+ `lamp_beam.png`（复用或按新透镜重画）+ 光斑停在值班台。

* **为什么是 4 格**：交班条写 "先照见海，再照见船，最后照见岸。三幅都照过，光自会回到值班台"—— 玩家看到三幅画依次被点亮、第 4 下回到值班台，心里有数；不会出现 "少转一格 / 多转一格" 的卡壳（到第 4 格提示就变成 "光已经照到值班台"）。

* **叙事**：光走过「海 → 船 → 岸」= 船回家的路，也正好呼应新的 letter\_03（"船看见光，就知道岸在哪边"）。

### 4.4 值班日志折角（沿用旧机制 #5，位置改到箱顶）



* 显示 `duty_log.png`（32×32，已有）在箱顶 (416, 262)；翻开后切 `duty_log_open.png`（32×40，已有）。

* ① 太暗 → ② 翻开（`log_page_folded`）→ ③ 掀开折角（`letter_3_found`，弹信件）→ ④ 已读完只回一句 "日志摊在灯下"。

### 4.5 三幅画与符号对照（隐藏点 `lighthouse_symbols`，#20 巴别塔圣歌）



* 未翻开日志前：三幅画各有独立交互「看墙上的画」→ 独白描述画面（海 / 船 / 岸），不触发任何进度。

* 翻开日志后（`log_page_folded`）：提示变为「对照日志上的记号」；每次对照成功 `symbols_solved += 1`，`clues_found` 记 `symbol_sea` / `symbol_boat` / `symbol_shore`；三幅全对 → 独白 `lighthouse_symbols_complete_lines` → 隐藏点 `lighthouse_symbols`。

* 日志页边的三个铅笔记号＝浪、帆、屋顶，与三幅画的画面元素一一对应。

* （备选：若想再深一点，可把 "转透镜时依次被照亮的顺序" 与 "页边三个记号的顺序" 互为提示 —— 转第一格照到海 = 浪的记号，第二格船 = 帆，第三格岸 = 屋顶；这样三条线索互相咬合。因此 4.3 的三条独白建议不要直接报出 "海、船、岸" 之外再多给提示。）

### 4.6 可选变体（供挑选用，不并入主线）



* **V1 阀门版**：L2 右侧管道阀门 (618, 250) 可做「拧开油路阀」，把 "添油" 从灯座挪到阀门（灯座只保留点芯 + 转透镜）。好处：多用一个背景已画的物件；坏处：多一步往返。

* **V2 望远镜版**：旧版隐藏点 `lighthouse_telescope`（窗边望远镜对齐船灯）若要保留，可在 L3 塔顶 / 或 L2 左侧大窗前加望远镜贴图 `telescope.png`（48×32，已有素材，但会叠在背景窗上，需确认风格是否违和）。

* **V3 旗子版**：把 L3 旗杆的旗换成 " 降半旗 + 补一个可升起的交互”，可作为隐藏点或结局前最后一个动作（本稿只当隐藏点）。



***

## 5. 隐藏点（4 个）



| key                        | 物件                                 | 条件                                                | 玩家看到 / 独白                                   | 埋点           |
| -------------------------- | ---------------------------------- | ------------------------------------------------- | ------------------------------------------- | ------------ |
| `lighthouse_notice`        | `item_notice_lighthouse` (101,143) | 无                                                 | 布告板右上角一张皱通知：「全镇撤离…… 灯塔留一人值守，灯不得熄。」落款比交班条早几天 | `clue_found` |
| `lighthouse_symbols`       | `item_painting_*_lighthouse`       | `log_page_folded` 后三幅各对照一次（`symbols_solved == 3`） | 三个记号对上：海、船、岸。日志背面透出一行铅笔字：「给最后还留在这里的人。」      | `clue_found` |
| `lighthouse_mailbox_early` | `container_top_mailbox_lighthouse` | 未拿到 letter\_03                                    | 「信箱的投信口塞着一叠旧信封，每一封都写着同一行字：交到最后还留在这里的人。」     | `clue_found` |
| `lighthouse_flag`（新）       | `item_flag_lighthouse` (562,165)   | 无                                                 | 「旗杆上的旗褪成了灰白，降在半腰。撤离那天升上去的旗，老李没再把它升回去。」      | `clue_found` |

> 与总览表 
>
> `00_总览与评级.md`
>
>  的差异：旧表为 
>
> `lighthouse_notice / lighthouse_telescope / lighthouse_mailbox_early / lighthouse_symbols`
>
> ；本稿用 
>
> `lighthouse_flag`
>
>  替换 
>
> `lighthouse_telescope`
>
> （新背景窗边没有望远镜，不再叠贴图）。若采纳需同步总览表一行。



***

## 6. 文案

### 6.1 新 letter\_03（替换 `game/data/letters.json` 里的 letter\_03）



```
{
  "id": "letter_03",
  "title": "交到最后还留在这里的人",
  "body": "给还留在这里的人：\n\n灯没坏。\n是我走前把它拆开了——火柴放进工作台的抽屉，灯油锁进小间，\n剩下那束光，我交给了墙上的三幅画。\n照着布告板上的交班条，你点得着。\n别怪它黑着。它只是等得太久。\n\n撤离那几夜，我把灯点到天亮，船看得见。\n往后，就劳你替我把灯点上：\n看一眼海，记一笔，把窗开着。\n\n塔顶的信箱里，我塞过很多封一样的话。\n这一封不往海上寄了——\n如果你是邮差：这封就算送到了。\n\n——看灯的老李\n冬月十五",
  "memory": "如果你是邮差：这封就算送到了。"
}
```



* 相比旧版：保留「看灯的老李 / 如果你是邮差：这封就算送到了 / 交到最后还留在这里的人 / 塔顶信箱里一叠同样的信」四个锚点；新增「灯没坏，是我拆开的」「火柴、灯油、三幅画」「把窗开着」（与住宅陈晚墙上信 "替我们把窗打开，透透气" 呼应）—— 信里写的三样东西正好就是玩家刚做完的三步谜题。

* 标题（信封）不是 "某某收" 而是那行铅笔字，维持原设定；`memory` 记忆句不变。

### 6.2 《交班条》（布告板主线文本，建议 key `lighthouse_handover_lines`）

> 给接手的人：
> 灯没坏，是我走前把它拆开了。三样东西分开放着：
> 一、火柴在工作台的抽屉里。
> 二、灯油在值班小间靠门的架上。小间的门我上了把四位滚轮锁 —— 数我抄在海图上了。我圈了四个地方，按出港的路，从码头往外，一个地方一个数。
> 三、灯室的透镜歪了。添了油、点了芯，还得转它：光会先落在墙上三幅画上 —— 先照见海，再照见船，最后照见岸。三幅都照过，光自会回到值班台。
> 灯亮了，值班簿上还有半班没记完。
> —— 老李　冬月十五

### 6.3 其余 prompts /dialogues 建议（新增或改写；旧 key 尽量沿用）

**prompts（交互提示）**



| key                                                         | 文案                          |
| ----------------------------------------------------------- | --------------------------- |
| `item_corkboard_lighthouse`                                 | 看布告板                        |
| `item_notice_lighthouse`                                    | 看那张通知                       |
| `item_map_lighthouse`                                       | 看墙上的海图                      |
| `container_closet_lighthouse_locked`                        | 推推这扇门                       |
| `container_closet_lighthouse`                               | 值班小间                        |
| `container_drawer_lighthouse` / `..._empty`                 | 拉开抽屉 / 抽屉空了（已有，沿用）          |
| `device_lighthouse_lamp_look`                               | 看看灯座                        |
| `device_lighthouse_lamp_oil`                                | 给灯座添油                       |
| `device_lighthouse_lamp_wick`                               | 点燃灯芯                        |
| `device_lighthouse_lamp_turn`                               | 转动透镜                        |
| `device_lighthouse_lamp_aimed`                              | 光已经照到值班台                    |
| `item_duty_log_lighthouse` / `_fold` / `_read`              | 翻开值班日志 / 掀开折角 / 值班日志        |
| `item_painting_lighthouse_look` / `_match` / `_done`        | 看墙上的画 / 对照日志上的记号 / 这幅已经对照过了 |
| `item_flag_lighthouse`                                      | 看看那面旗                       |
| （已有沿用）`door_lamp_room_lighthouse` / `_down`、`door_top_deck` | 上楼去灯室 / 下楼 / 上塔顶            |

**dialogues（关键独白）**



| key                                                              | 文案                                                                           |
| ---------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| `lighthouse_intro`（改写）                                           | 灯果然还黑着。门厅里一股潮味，布告板上钉满了纸。                                                     |
| `lighthouse_handover_lines`                                      | （§6.2 全文，分行）                                                                 |
| `lighthouse_notice_lines`（改写）                                    | 布告板右上角还有一张镇公所的通知，被潮气泡得发皱：「…… 全镇撤离，冬月十五前撤空。灯塔留一人值守，灯不得熄。」落款比交班条早几天。（隐藏点：撤离通知） |
| `lighthouse_drawer_match`（改写）                                    | 抽屉里有一盒受潮的火柴。擦一根，还能划着。收进邮包。                                                   |
| `lighthouse_drawer_empty`                                        | 抽屉空了。（沿用）                                                                    |
| `lighthouse_map_lines`                                           | 海图上用铅笔圈了四个地方，一圈一个数：最上头是 6，往下是 8，再往下是 3，最底下、紧挨着码头的那个圈是 1。边上有一行老李的小字：从码头往外数。   |
| `lighthouse_closet_open_lines`                                   | 咔哒一声，锁开了。门后是间放备件的小间：靠门的木架上搁着一只没开封的灯油，墙上钉着一排空钩子。                              |
| `lighthouse_closet_again_lines`                                  | 门开着。架上的灯油已经取走了。                                                              |
| `lighthouse_lamp_dry`                                            | 灯座是干的，油槽见了底。得找灯油来。                                                           |
| `lighthouse_lamp_jammed`                                         | 油还没加，灯芯是干的，点不着。                                                              |
| `lighthouse_lamp_oil`                                            | 灯油顺着油槽注进去，灯芯慢慢吃透了油。                                                          |
| `lighthouse_lamp_no_match`                                       | 灯芯浸了油，可手里没有火。                                                                |
| `lighthouse_lamp_lit`                                            | 火柴凑近灯芯，噗的一声，火苗立起来了。光还困在透镜里 —— 透镜是歪的。                                         |
| `lighthouse_lens_turn_1/2/3/4`                                   | 见 §4.3 表                                                                     |
| `lighthouse_lamp_aimed_again`                                    | 光斑稳稳停在值班台上。                                                                  |
| `lighthouse_log_dark`                                            | 太暗了，看不清纸上的字。得让光照到值班台。（沿用旧意）                                                  |
| `lighthouse_log_open_lines`（改写）                                  | 翻开值班日志，纸页泛黄。页边有三个铅笔记号：一道浪、一只帆、一座屋顶。有一页的纸角折着，底下像夹着什么。                         |
| `lighthouse_log_fold_lines`                                      | 掀开折角，油纸里包着一封信。信封上只有一行铅笔字：交到最后还留在这里的人。                                        |
| `lighthouse_log_read_again`                                      | 日志摊在灯下。半班没记完。                                                                |
| `lighthouse_painting_sea_look` / `_boat_look` / `_shore_look`    | 左边那幅画：灰蓝的海，几块礁石，浪头是白的。／ 中间那幅：一条双桅船，鼓着帆，往画外开。／ 右边那幅：岸上的屋子，屋顶压着烟，像是有人家。        |
| `lighthouse_painting_sea_match` / `_boat_match` / `_shore_match` | 浪的记号和左边这幅对上了。／ 帆的记号和中间这幅对上了。／ 屋顶的记号和右边这幅对上了。                                 |
| `lighthouse_symbols_complete_lines`                              | 三个记号都对上了：海、船、岸。日志背面透出一行铅笔字：给最后还留在这里的人。（隐藏点：日志符号对照）                           |
| `lighthouse_flag_lines`                                          | 旗杆上的旗褪成了灰白，降在半腰。撤离那天升上去的旗，老李没再把它升回去。（隐藏点：降下的旗）                               |
| `lighthouse_mailbox_early_lines` / `_again`                      | （沿用旧文案）                                                                      |
| `lighthouse_mailbox_placed_lines`                                | 信落进了信箱。（沿用）                                                                  |
| `lighthouse_ending_flashback` / `lighthouse_ending_subtitle`     | （沿用：多年前，看灯的老李把一叠信塞进信箱。／ 都送到了。）                                               |

**不再使用（可留档）**：`lighthouse_power_missing`、`lighthouse_fuse_crafted`、`lighthouse_fuse_installed`、`lighthouse_power_done_lines`、`lighthouse_mirror_dark`、`lighthouse_mirror_turn_1/2`、`lighthouse_mirror_aimed_lines`、`lighthouse_mirror_aimed_again`、`lighthouse_toolbox_moved`、`lighthouse_weight_empty_lines`、`lighthouse_weight_on_lines`、`lighthouse_top_deck_locked`、`lighthouse_painting_look_sun/wave/boat`、`lighthouse_painting_match_sun/wave/boat`、`lighthouse_painting_again`、`lighthouse_telescope_*`、`lighthouse_lamp_no_match`（旧义 "手里没有火" 可复用）、`lighthouse_lamp_lit`（旧义，改写成上面的新文案）、`lighthouse_lamp_already`、`lighthouse_lamp_room_dark`、`door_lamp_room_lighthouse_dark`、`ui/lighthouse_wire_*`、`ui/lighthouse_telescope_*`。



***

## 7. 状态变量



| 变量                                      | 类型 / 初值      | 含义                                                                                                                                  | 备注                                                                                          |
| --------------------------------------- | ------------ | ----------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| `has_match`                             | bool / false | 已拿到火柴（L1 工作台抽屉）                                                                                                                     | **复用**：住宅 / 灯塔共用的旧变量；若住宅已拿过则 L1 抽屉仍给（同一盒 "受潮火柴" 叙事可兼容：住宅拿的是 "火柴盒"，或住宅那把已放门前，此处按需在实现时决定是否绕过） |
| `lighthouse_closet_open`                | bool / false | 值班小间滚轮锁已开                                                                                                                           | 新                                                                                           |
| `has_lighthouse_oil`                    | bool / false | 已拿到灯油                                                                                                                               | 新                                                                                           |
| `oil_poured`                            | bool / false | 灯座已添油                                                                                                                               | 新                                                                                           |
| `wick_lit`                              | bool / false | 灯芯已点燃                                                                                                                               | 新                                                                                           |
| `lens_turns`                            | int / 0      | 透镜已转格数 0..4                                                                                                                         | 新（替代旧 `mirror_angle` 0..3）                                                                  |
| `mirror_aimed`                          | bool / false | 光斑已落到值班台（`lens_turns == 4`）                                                                                                         | **复用**（保留旧名，减少 item\_duty\_log 改动）                                                          |
| `lighthouse_powered`                    | bool / false | 塔灯已亮（= 第 4 格同时置位）                                                                                                                   | **复用**                                                                                      |
| `log_page_folded`                       | bool / false | 日志已翻开、纸角折起                                                                                                                          | 复用                                                                                          |
| `letter_3_found`                        | bool / false | 已掀开折角取得 letter\_03                                                                                                                  | 复用                                                                                          |
| `symbols_solved`                        | int / 0      | 已对照成功的画数 0..3                                                                                                                       | 复用                                                                                          |
| `letter_3_delivered` / `game_completed` | bool / false | 信已投入信箱 / 结局完成                                                                                                                       | 复用                                                                                          |
| `clues_found` 追加                        | —            | `lighthouse_handover` `lighthouse_map` `lighthouse_log_signs` `symbol_sea` `symbol_boat` `symbol_shore`                             | —                                                                                           |
| `hidden_found` 追加                       | —            | `lighthouse_notice` `lighthouse_symbols` `lighthouse_mailbox_early` `lighthouse_flag`                                               | —                                                                                           |
| 弃用（保留字段不删，避免存档 / 冒烟脚本崩）                 | —            | `lamp_lit` `has_copper_wire` `has_fuse_tube` `has_fuse` `fuse_installed` `wire_linked` `mirror_angle` `weight_on` `telescope_angle` | 新流程不再写入                                                                                     |



***

## 8. 旧实现对照（复用 / 改造 / 弃用）



| 旧脚本                                                                                                | 新去向                                                                                              |
| -------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| `door_lamp_room_lighthouse.gd`                                                                     | 保留；新增 L2 (100,284) 实例（无贴图）→ L1                                                                   |
| `door_top_deck_lighthouse.gd`                                                                      | 保留；新增 L3 (140,286) 实例（无贴图）→ L2                                                                   |
| `container_top_mailbox_lighthouse.gd`                                                              | 保留不动（已 2×，结局 / 提前看逻辑不变）                                                                          |
| `container_drawer_lighthouse.gd`                                                                   | 改造：只给火柴（去掉铜丝 / 空管分支），位置 (110,252)                                                                |
| `item_duty_log_lighthouse.gd`                                                                      | 改造：位置 (416,262)，文案换新；`mirror_aimed` 门控沿用                                                         |
| `device_mirror_lighthouse.gd`                                                                      | 改造为「灯座 + 透镜」主交互（`device_lighthouse_lamp`）：`oil_poured / wick_lit / lens_turns` 状态机 + 光斑四站 + 点亮视觉 |
| `item_painting_*_lighthouse.gd`（3 个）                                                               | 改造为热区挂三幅画（海 / 船 / 岸），只读 `log_page_folded` / `symbols_solved`                                     |
| `item_notice_lighthouse.gd`                                                                        | 改造为布告板右上角的《撤离通知》隐藏点 (101,143)                                                                    |
| `door_tower_entrance_lighthouse.gd`                                                                | 弃用（塔门已在上一轮撤掉）                                                                                    |
| `device_oil_lamp_lighthouse.gd`                                                                    | 弃用（新背景无油灯物件）                                                                                     |
| `device_power_box_lighthouse.gd`、`device_wire_panel_lighthouse.gd`、`lighthouse_digit_lock` 相关接线 UI | 弃用（保险丝 / 3×3 一笔画不再做）                                                                             |
| `item_toolbox_lighthouse.gd`、`device_weight_lift_lighthouse.gd`                                    | 弃用（吊梯配重取消，木梯直接上）                                                                                 |
| `item_telescope_lighthouse.gd` + `ui/lighthouse_telescope_*`                                       | 弃用（或按 §4.6 V2 保留）                                                                                |

**待新增（代码）**



* `lighthouse_digit_lock`：可直接复用 `forest_digit_lock`（把 CODE 抽成参数 / 常量 `1386`，面板标题「值班小间的滚轮锁」），或新建同构场景。

* `container_closet_lighthouse.gd`：门锁容器（锁前 → 开锁 → 给灯油）。

* `item_map_lighthouse.gd`、`item_corkboard_lighthouse.gd`、`item_flag_lighthouse.gd`：各～1 次对话即可（可合用通用只读 item 脚本）。

* `lighthouse.gd`：恢复 `lens_glow` / `lamp_beam` / `light_spot` 的 fx 挂载与随状态切换（上一轮删掉的 `_lamp` 不用回来，改挂整只透镜的光晕）。

**待新增（美术，尽量少）**



1. `fx/lens_glow.png`（约 190×170，暖黄光晕叠在背景大透镜上，灯亮时出现）—— 必需（旧 `lamp_on.png` 只有透镜中心 64×64，不够大）。

2. `fx/light_spot.png`（32×32 已有，复用）、`fx/lamp_beam.png`（已有，复用或按新透镜重画）。

3. （可选）`props/lighthouse/map_marks.png`（32×40，海图上四个铅笔圈）。

4. （可选）`props/lighthouse/duty_log.png` / `duty_log_open.png`（已有，直接用）。

5. （可选）`lighthouse_l1_door_ajar.png`（小间开锁后门缝微开的状态图，或不做、只靠对话）。



***

## 9. 通关口径 & 步数



* 通关条件：把 letter\_03 放进塔顶信箱（`letter_3_delivered` / `game_completed`）。

* 计时：进入 L1 起算；读信 / 对白 / 滚轮锁面板 / 看海图时暂停计时；重进关卡只重计时，不清线索。

* 隐藏度 H：4 个隐藏点全触发 = 100%。T\_A / T\_B 仍为占位（旧值 180 / 360），首轮实测后校准。

* 主线步数：读交班条 → 抽屉拿火柴 → 看海图 → 开小间 → 拿灯油 → 上楼 → 添油 → 点芯 → 转透镜 ×4 → 翻开日志 → 掀折角 → 上楼顶 → 放进信箱 ≈ 13–15 次交互（旧版约 17 次）。

## 10. 需要你拍板的点



1. 本稿骨架（交班条 / 海图 1386 / 灯座三步 / 透镜四格 / 日志折角 / 信箱）是否采纳？数字 `1386` 与四格光路是否合意？

2. 是否同意补齐 **L2→L1 (100,284)** 与 **L3→L2 (140,286)** 两个无贴图下行交互（现在 L2 不能下楼、L3 不能下楼）。

3. 第 4 个隐藏点用 **旗杆降旗 (**`lighthouse_flag`**)** 还是把旧 `lighthouse_telescope` 找地方加回来？

4. 值班台锚在木箱堆顶 **(416,262)** 是否可接受（新背景 L2 没有画桌子）。

5. 新 letter\_03 与《交班条》的措辞是否照用或再改。

***

## 11. 追加需求（v2）：象棋残局门禁 & 尾章

> 本节为 v2 增量；v1 未提到的行为保持不变。状态字段、文案 key、脚本与美术清单见 11.5；验收结果见 11.6（待 Organizer 回填）。

### 11.1 象棋残局门禁（L2 木梯上塔顶之前）

**局面**（红：帅 K + 车 R + 兵 P；黑：将 k + 双士 a）——「兵镇九宫 · 车沉底线」

坐标：`f = 0..8` 从左到右（a..i 列）；`r = 0..9` 从上到下（0 = 黑方底线，9 = 红方底线）。

| 棋子 | 代码 | 位置 (f, r) | 说明 |
| --- | --- | --- | --- |
| 红帅 | `K` | (4, 9) | e9 红方九宫 |
| 红车 | `R` | (0, 6) | a6 九路车 |
| 红兵 | `P` | (4, 2) | e2 已入黑方九宫（镇住宫心 (4,1) 与双士位） |
| 黑将 | `k` | (4, 0) | e0 |
| 黑士 | `a` | (3, 2) | c2 |
| 黑士 | `a` | (5, 2) | g2 |

```
r0  · · · · 将 · · · ·
r1  · · · · · · · · ·
r2  · · 士 · 兵 · 士 · ·
r3  · · · · · · · · ·
r4  · · · · · · · · ·
r5  · · · · · · · · ·
r6  车 · · · · · · · ·
r7  · · · · · · · · ·
r8  · · · · · · · · ·
r9  · · · · 帅 · · · ·
    a b c d e f g h i
```

- 初始局面合法：红方先走、黑将未被将军、红帅未被将军、将帅不照面（红兵挡在 e 列）。
- **唯一一步杀**：`车 (0,6) → (0,0)`（车九进六，红车一路直沉底线，横向照将；黑将 (3,0)/(5,0) 被车横线封住，(4,1) 被红兵 e2 锁住；双士在 c2/g2 只能走到 (4,1)，挡不住 0 路横线）。
- **合法着法共 21 个**：帅 (4,9) → (3,9)/(4,8)/(5,9)（3）；兵 (4,2) → (4,1)（1；⚠ (3,2)/(5,2) 虽可吃士，但兵离开 e 列会让将帅照面 → 非法，引擎必须拒绝）；车 (0,6) → (0,0)(0,1)(0,2)(0,3)(0,4)(0,5)(0,7)(0,8)(0,9)(1,6)(2,6)(3,6)(4,6)(5,6)(6,6)(7,6)(8,6)（17）。其中只有 (0,6)→(0,0) 是将死，其余 20 个均非杀。

**规则与判定**（引擎只实现红：帅/车/兵；黑：将/士）：

- 帅/将：四方向走 1 格，只能在自己九宫（黑 f∈3..5, r∈0..2；红 f∈3..5, r∈7..9），目标格不能有己方子。
- 车：四方向直线任意格，不能越子，可吃落点黑子。
- 兵（红）：向前 `r-1` 一格；若 `r <= 4`（已过河）还可左右 `f±1`。可吃落点黑子。
- 士（黑）：九宫内斜走 1 格 `(±1, ±1)`（为验证黑方应手用）。
- 将帅不可照面：同列且中间无任何棋子 → 非法局面（红走完后出现即该着法非法；黑方应手生成时同理）。
- 红方着法合法 ⇔ 走完后「红帅不被黑子攻击」且「将帅不照面」。
- 将死：红走完后黑将被将军，且黑方（将 + 士）没有任何合法应手。

**失败重摆与退出**：

- 玩家走任何**合法但非将死**的红着 → 判「这一步不成」，棋盘立刻重摆回初始局面（不模拟黑应手）。
- 玩家走**非法**着（不在合法着法内）→ 只提示「走不过去」，不重摆、不算失败。
- Esc /「先不下了」：随时退出，重进从初始局面开始（不存半局）。「重摆」按钮：重置回初始局面。

**面板 UI 要点**（`lighthouse_chess_panel.gd/.tscn`，参考 `lighthouse_digit_lock` 写法、配色与 StyleBox 复用）：

- 根节点名 `LighthouseChess`，`layer = 8`，`visible = false`；信号 `solved` / `canceled`；方法 `open_board()` / `close_board()`。不读写 GameState（控制器负责）。
- Dim 全屏 ColorRect `Color(0.02,0.02,0.03,0.78)`，mouse_filter=STOP；Panel 568×348（offset_left=36, top=6, right=604, bottom=354），底色 `Color(0.1,0.09,0.08,0.97)`、2px 边 `Color(0.6,0.5,0.34)`、圆角 6。
- 右侧棋盘：`Board`（TextureRect `res://assets/art/ui/xiangqi/board.png`，272×302）位置 `(282,24)`；`PieceLayer`（Control 272×302，同位置，mouse_filter=IGNORE）；棋子贴图 28×28，交叉点中心 `(16+30f, 16+30r)`，贴图内坐标 `(16+30f-14, 16+30r-14)`。
- 棋子贴图：`piece_shuai.png`（帅/K）、`piece_ju.png`（车/R）、`piece_bing.png`（兵/P）、`piece_jiang.png`（将/k）、`piece_shi.png`（士/a）；缺失时兜底（Label/ColorRect）不得崩。
- `Cursor`（Panel 28×28，透明底 + 2px 边 `Color(1.0,0.86,0.52,1)`，圆角 3）标方向键当前格；`SelectMark`（Panel 28×28，边 `Color(0.95,0.45,0.3,1)`）标已选红子；合法落点用 8×8 小色块 `Color(1.0,0.86,0.52,0.85)` 画在交叉点中心（`16+30f-4, 16+30r-4`）。
- 左侧栏（x 14..272）自上而下：`Title`（16px，`Color(0.94,0.88,0.74)`，ui `lighthouse_chess_title`）→ `Subtitle`（12px，`Color(0.72,0.66,0.55)`，`lighthouse_chess_subtitle`）→ `Status`（12px 自动换行，`Color(0.86,0.8,0.68)`，默认 `lighthouse_chess_status_ready`，交互后显示 fail / illegal / win 文案）→ `HintMore`（11px，`Color(0.95,0.8,0.5)`，初始隐藏，累计走错 ≥2 次后显示 `lighthouse_chess_hint_more`）→ `Rules`（10px 自动换行，`Color(0.55,0.5,0.42)`，`lighthouse_chess_rules`）→ 留白 → `ResetBtn`（`lighthouse_chess_reset`）→ `CloseBtn`（`lighthouse_chess_close`）→ `KeyHint`（9px 居中，`lighthouse_chess_key_hint`），互不重叠。
- 交互：方向键/WASD 移动光标（clamp 0..8 / 0..9）；交互键 / E / Space / Enter → 确认；Esc → 先取消选中，否则 `canceled.emit()`；鼠标左键落点语义同确认。所有被处理的输入 `set_input_as_handled()`。
- 走子：`apply_move` 后若 `is_checkmate` → 更新棋盘、Status=`lighthouse_chess_win`、锁定输入，0.9s 后 `solved.emit()`；否则 `_fail_count += 1`、棋盘重置、清选中、Status=`lighthouse_chess_fail`，≥2 次时 `HintMore.visible = true`。
- 控制器（Organizer 做）：`chess_requested` → 开面板 + `set_modal_open(true)`；`solved` → 关面板、`set_modal_open(false)`、`GameState.lighthouse_chess_solved = true; notify_changed()`、播 `drawer_lock_unlock.wav`、独白 `lighthouse_chess_solved_lines`；`canceled` → 关面板 + 关模态。

**新增状态字段**：

| 变量 | 类型 / 初值 | 含义 |
| --- | --- | --- |
| `lighthouse_chess_solved` | bool / false | 上塔顶前的象棋残局已解开（写入 `BOOL_FIELDS`；`reset_level_fields("lighthouse")` 归零；`apply_skip_state("lighthouse")` 置 true） |

### 11.2 灯油罐标志物（L2，值班日志旁）

- 美术：`game/assets/art/props/lighthouse/oil_can.png`（约 24..28 宽 × 32..38 高，RGBA 透明底，像素风旧铁皮灯油罐，长嘴 + 提手，灰蓝/暗铁色 + 一点油渍/布标或暖色点缀，与 L2 灰绿墙/木箱/金属桶同色系）。节点中心 `pos` 由美术在 (416,262) 值班日志右侧箱角/桶前/小木箱上选取（x∈[372,452]、y∈[248,274]）。
- 脚本：`item_oil_can_lighthouse.gd`，`object_id = "item_oil_can_lighthouse"`，`interact_type = "item"`，`interact_size = (28,44)`，`shape_offset = (0,0)`（可导出 `visual_offset`，默认 (0,0)）。贴图 Sprite2D 居中 nearest；`oil_poured` 后 `modulate = Color(0.86,0.86,0.86)`。
- 行为（只读，无状态写入，可重复看）：`wick_lit` → 独白 `lighthouse_oil_can_lit_lines`；`oil_poured` → `lighthouse_oil_can_poured_lines`；否则 → `lighthouse_oil_can_empty_lines`。

### 11.3 下行梯删除与单向流程兜底

- **删除**：L2→L1 (100,284)、L3→L2 (140,286) 两个下行梯子交互，连同 `door_down_l2.png` / `door_down_l3.png` 挂载与文件清理（Organizer 删）。L1→L2、L2→L3 单向向上。
- **三道兜底（已冻结）**：
  1. **L1→L2 软门禁**（`door_lamp_room_lighthouse.gd`）：`ready := (has_match or wick_lit) and (has_lighthouse_oil or oil_poured)`；`ready` → 原逻辑切 L2；否则独白 `lighthouse_stairs_blocked_lines`，不切房间。避免「上楼后才发现缺火柴/缺灯油又回不来」。
  2. **L2→L3 双条件**（`door_top_deck_lighthouse.gd`）：先解残局（`lighthouse_chess_solved`），再过 `letter_3_found` 检查（否则 `lighthouse_top_blocked_lines`），都满足才切 L3。未解谜前 prompt = `door_top_deck_chess`，解谜后 = `door_top_deck`。
  3. **读档/继续**：读档后仍从 L1 出生；`lighthouse_match_taken / has_match / has_lighthouse_oil / oil_poured / lighthouse_chess_solved / letter_3_found` 都在存档里，L1 门禁仍会放行，可重新走到 L2/L3。
- **隐藏点替换**：原 `lighthouse_mailbox_early`（未拿信提前开信箱）因 L3 不可提前到达而不可触发 → 替换为隐藏点 `lighthouse_window`（L1 窗边「看窗外」，脚本 `item_window_lighthouse.gd`，`interact_size=(30,110)`、`shape_offset=(0,55)`，节点位 (183,145)，无贴图）。`container_top_mailbox_lighthouse.gd` 的 early 分支代码与文案 key 保留（无害，不再可达）。
- `item_window_lighthouse.gd` 行为：`trigger_hidden("lighthouse_window")` 成功 → 独白 `lighthouse_window_lines`；否则 → `lighthouse_window_again_lines`。L1 全量 prio 自左向右递增：corkboard 1 / notice 2 / drawer 3 / window 4 / closet 5 / stairs 6 / map 1。

### 11.4 尾章（故事完结）

- 场景：`game/scenes/levels/lighthouse/epilogue/lighthouse_epilogue.tscn/.gd`（独立场景，由 `LevelManager.enter_epilogue()` 黑屏转场切入）。
- 卡 1：`epilogue_01_lighthouse_sea.png`（640×360，不透明）+ 字幕 `lighthouse_epilogue_subtitle_1`；卡 2：`epilogue_02_muddy_road.png`（640×360，不透明）+ 字幕 `lighthouse_epilogue_subtitle_2`；片尾结算卡：`result_lighthouse_done`「全篇完」+ `rating_title` + `rating_detail` + `lighthouse_epilogue_hint`；交互键 → `LevelManager.transit_to_main_menu()`。
- 每张：淡入 0.9s → 停留约 4.2s → 淡出 0.8s，轻微推近；老胶片叠加 `old_film_overlay.gdshader`（同序章 IntroSlides 做法）；交互键 / Esc / 点击可跳过当前卡。
- 评级：`LevelManager.compute_rating(HIDDEN_KEYS, 4, 180.0, 360.0)`，`HIDDEN_KEYS = ["lighthouse_notice", "lighthouse_symbols", "lighthouse_window", "lighthouse_flag"]`。
- 尾章插画（不嵌文字，字幕由 UI 叠加）：
  - `epilogue_01_lighthouse_sea.png`：夜色/暮色海边，邮差（背影/侧背影，墨绿/青绿邮差外套、深色裤、黄色雨靴、斜挎邮包、邮差帽）站在灯塔下岸崖上，望被光束照亮的大海，举手挥手；远处灯塔光柱扫过海面，海上一艘船剪影；暖光（灯）与冷夜（海/雾）对比。
  - `epilogue_02_muddy_road.png`：邮差踏在泥泞道路上的脚（黄色雨靴陷进泥里、泥水与脚印，裤脚/邮包带可入画），路向远处延伸进雾里/乡野；情绪安静、收束。

### 11.5 文件与文案清单

**本轮改动 / 新增代码文件（数据文案层）**：

| 文件 | 改动 |
| --- | --- |
| `game/scripts/systems/game_state.gd` | 新增 `lighthouse_chess_solved`；入 `BOOL_FIELDS`；`reset_level_fields("lighthouse")` 归零、hidden 清除清单含 `lighthouse_window`（保留 `lighthouse_mailbox_early`/`lighthouse_telescope` 兼容清除）；`apply_skip_state("lighthouse")` 置 true |
| `game/data/dialogues.json` | prompts +3、ui +15、dialogues 改写 `lighthouse_handover_lines` + 新增 8；其余 key 零变动 |
| `game/dev/dev_panel.gd` | `LEVEL_FIELDS["lighthouse"]`：bools 追加 `lighthouse_chess_solved`；hidden 改为 `lighthouse_notice / lighthouse_symbols / lighthouse_window / lighthouse_flag` |

**脚本（交互层，其它子代理负责）**：`lighthouse_chess_rules.gd`（纯静态规则引擎）、`lighthouse_chess_panel.gd/.tscn`、`item_oil_can_lighthouse.gd`、`item_window_lighthouse.gd`；改写 `door_top_deck_lighthouse.gd`、`door_lamp_room_lighthouse.gd`；尾章 `epilogue/lighthouse_epilogue.tscn/.gd`。

**美术清单**：

| 文件 | 尺寸 | 用途 |
| --- | --- | --- |
| `game/assets/art/ui/xiangqi/board.png` | 272×302 | 象棋棋盘（交叉点中心 `(16+30f, 16+30r)`，四周 16px 边，九宫斜线、楚河汉界） |
| `game/assets/art/ui/xiangqi/piece_shuai.png` | 28×28 | 帅（红字） |
| `game/assets/art/ui/xiangqi/piece_ju.png` | 28×28 | 车（红字） |
| `game/assets/art/ui/xiangqi/piece_bing.png` | 28×28 | 兵（红字） |
| `game/assets/art/ui/xiangqi/piece_jiang.png` | 28×28 | 将（黑字） |
| `game/assets/art/ui/xiangqi/piece_shi.png` | 28×28 | 士（黑字） |
| `game/assets/art/props/lighthouse/oil_can.png` | 约 24..28 × 32..38 | L2 灯油罐标志物 |
| `game/assets/art/epilogue/epilogue_01_lighthouse_sea.png` | 640×360 | 尾章卡 1：望海挥手 |
| `game/assets/art/epilogue/epilogue_02_muddy_road.png` | 640×360 | 尾章卡 2：泥泞道路 |

**新增文案 key 清单**：

- prompts：`door_top_deck_chess`、`item_oil_can_lighthouse`、`item_window_lighthouse`。
- ui：`lighthouse_chess_title`、`lighthouse_chess_subtitle`、`lighthouse_chess_rules`、`lighthouse_chess_status_ready`、`lighthouse_chess_hint_more`、`lighthouse_chess_illegal`、`lighthouse_chess_fail`、`lighthouse_chess_win`、`lighthouse_chess_reset`、`lighthouse_chess_close`、`lighthouse_chess_key_hint`、`lighthouse_epilogue_subtitle_1`、`lighthouse_epilogue_subtitle_2`、`lighthouse_epilogue_skip_hint`、`lighthouse_epilogue_hint`。
- dialogues：`lighthouse_chess_solved_lines`、`lighthouse_stairs_blocked_lines`、`lighthouse_top_blocked_lines`、`lighthouse_oil_can_empty_lines`、`lighthouse_oil_can_poured_lines`、`lighthouse_oil_can_lit_lines`、`lighthouse_window_lines`、`lighthouse_window_again_lines`；改写 `lighthouse_handover_lines`（新增「四、上塔顶的木梯前……」一段）。

### 11.6 验收结果（2026-12-20 回填）

- **导入**：`godot --headless --path game --import` 退出码 0，无 ERROR/WARNING；`.godot/imported` 与仓库内 `.import` 一一对应（缺 0）。
- **残局规则引擎基准（全部通过）**：初始 6 子；车 (0,6) 合法着法 17 个；帅 (4,9) 合法着法 3 个（(3,9)(4,8)(5,9)）；兵 (4,2) 仅 (4,1)（横吃双士照面非法）；黑将非红子返回空；初始局面黑未被将死；兵 (4,2)→(4,1) 是将军不是杀；全盘穷举唯一杀着 (0,6)→(0,0)（计 1 个）；(0,6)→(1,6) 非杀。
- **全流程冒烟**：临时脚本 `_smoke_lighthouse_v2.gd`（已删）**226 项断言全部 PASS，连续 2 次一致**（`smoke_lighthouse_v2.log`），覆盖：
  - 旧 `door_down_l2/l3.png` 已删、新贴图（board/5 枚棋子/oil_can/两张尾章插画）均已导入；
  - L1：7 物件站位窗口（含 `item_window_lighthouse` px=200）、空手 / 只有火柴两档被门禁拦（不切房、弹 `lighthouse_stairs_blocked_lines`）、窗隐藏点 `lighthouse_window` 首次 / 再次独白、布告板 / 通知 / 海图 / 抽屉 / 滚轮锁 1386、火柴 + 灯油齐后放行 L2；
  - L2：7 物件站位窗口（px=90 原左侧下梯位已无可交互物）、灯油罐落点 (444,270) + `oil_can.png` 居中 + 三态独白（empty → poured → lit）；
  - 残局面板：木梯提示 `看看木梯前的残局`、初始 6 子 / 光标 (4,9) 落在棋盘矩形内、6 枚 Sprite2D `centered=false` 对齐交叉点、无选中 Esc 取消、鼠标选车出 17 个合法点、非法落点只提示不重摆不计错、合法非杀（车 (0,5)）计错 1 并重摆、兵进一计错 2 后显示「兵镇九宫，车沉底线」、重摆按钮、Esc 先取消选中再关面板、键盘方向键 + E 走唯一杀着 → `lighthouse_chess_solved=true` + `lighthouse_chess_solved_lines` 独白 + 提示变 `上塔顶`、已解无信上塔顶弹 `lighthouse_top_blocked_lines` 不切房；
  - L2 灯座三步 + 透镜四格（光斑 4 站）、值班日志折角 → `letter_03`、三幅画对照 → `lighthouse_symbols`；
  - L3：仅 `container_top_mailbox_lighthouse` + `item_flag_lighthouse`（px=150 无物件）、旗杆隐藏点、投信结局 → `_ending_started` → `enter_epilogue()`（无「行动中」）→ 尾章；
  - 尾章：卡 1（`epilogue_01_lighthouse_sea.png` 640×360 + 字幕 1 + 滤镜 ShaderMaterial + 淡入 + 缓慢推近）→ E 跳卡 2（`epilogue_02_muddy_road.png` + 字幕 2 + 从黑淡入）→ E 进结算卡（全篇完 / 评级 A / 用时 · 隐藏 4/4 / 提示；<500ms 输入被忽略）→ E 黑屏淡出（无「行动中」）→ `main_menu.tscn`。
- **冒烟中顺手修掉的集成缺陷**：面板脚本 3 处坐标（`Cursor/SelectMark` 补 Board 在 Panel 内偏移 (282,24)；棋子 Sprite2D `centered=false` 与 `_piece_pos` 左上角同口径；`_mouse_to_sq` 改用 `piece_layer.global_position` 做视口→棋盘换算）；尾章 `_fmt` 由 `%` 改 `String.format`（与 `HUD.show_result` 同口径，`{0}/{1}` 占位）。
- **非 headless 实机截图（10 张 640×360，工作区 `shots_v2/`）**：`v2_l1_window.png`（窗下提示「看窗外」）、`v2_l1_stairs_blocked.png`（门禁独白「先别急着上去。」）、`v2_l2_oil_can.png`（亮灯灯室、灯油罐与提示）、`v2_chess_initial.png` / `v2_chess_selected.png`（选车 + 17 落点）/ `v2_chess_fail_hint.png`（失败反馈 + 加提示）/ `v2_chess_mate.png`（将死）、`v2_epilogue_1.png` / `v2_epilogue_2.png`（两张插画 + 字幕 + 胶片颗粒）、`v2_epilogue_end.png`（全篇完 / 评级 A / 用时 146 秒 · 隐藏 4/4）。
- **提交**：本轮回填后**未执行 `git commit`**，改动留在工作区待用户确认。

### 11.7 追加修订（v3）：结局闪回插画 & BGM 收尾（2026-12-21 回填）

**需求（用户提两处）**：① 投信后的结局闪回不能是 240×120 褐色占位方块，改为 640×360 闪回插画；② 结局/尾章两张照片播放期间 BGM 照常播，切片尾结算卡时渐弱淡出后再停，回主菜单从曲首重新起播并淡入。

**实现**
- **闪回插画**（美术）：新增 `game/assets/art/epilogue/flashback_01_old_keeper.png`（640×360 RGB）：穿褪色土褐旧棉袄、戴旧毡帽的花白胡须看灯人老李，站在塔顶平台木桶上的旧黄铜/木质信箱前，一手托一叠浅米色信封、一手把信塞进投信口（口内露信角），地上点亮马灯；木桩缆绳围栏、远景雾海礁石与渔村灯火；低饱和灰蓝暮色 + 胶片颗粒 + 暖褐回忆感，与 `epilogue_01/02` 同源并置不违和；无邮编差配色、无文字水印。
- **闪回接线**（`game/scenes/levels/lighthouse/container_top_mailbox_lighthouse.gd`）：删除 `_flashback_block` / `_flashback_label`；`_ensure_overlay()`（CanvasLayer layer 20）节点序为 `Bg`（640×360 近黑底）→ `FlashSlide`（TextureRect 640×360，`EXPAND_IGNORE_SIZE` + `STRETCH_SCALE` + `NEAREST`，pivot (320,180)）→ `FilmOverlay`（ColorRect + `old_film_overlay.gdshader`）→ `Subtitle`（(40,296) 560×40，16 号，字色 (0.94,0.9,0.79) 描边 (0,0,0,0.75) 4px）→ `FinalLabel`（(40,150) 560×60，32 号，初始隐藏）；贴图缺失时置 null + `push_warning`，**不建占位色块**。`_play_ending()` 时序：淡入 0.5s（`modulate:a` 并行推近 1.8s 到 `scale=1.035`）→ 停留 0.85s → 淡出 0.45s → 隐藏插画/胶片/字幕、`FinalLabel` 显示 `lighthouse_ending_subtitle`「都送到了。」1.2s → 原收尾顺序（`letter_3_delivered` → `game_completed` → `notify_changed()` → overlay 隐藏 → `_playing=false` → `set_modal_open(false)` → `_on_state_changed()` → `ending_finished.emit()`）。字幕仍走 `lighthouse_ending_flashback`。
- **BGM 状态机**（`game/scripts/systems/bgm_manager.gd`）：`MODE_IDLE/PLAYING/FADING/ENDED` + `SILENCE_DB=-60`；`_sync_playback()` 不再因 `GameState.game_completed == true` 停播（FADING/ENDED 下直接返回）；新增 `fade_out_and_stop(duration=2.0)`（`volume_db → -60` Tween，完成回调里 `stop()` + 音量复位 + `MODE_ENDED`）、`restart_for_menu(fade_in=0.5)`（打断淡出/接管 ENDED：`stop()` → 音量复位 → `play(0.0)` → 从 `VOLUME_DB-24` 淡入 0.5s 到 `VOLUME_DB`）、`get_mode()`。
- **调用点**：`lighthouse_epilogue.gd` 的 `_show_end_card()` 首行 `BgmManager.fade_out_and_stop(2.0)`；`main_menu.gd` 的 `_ready()` 末尾 `BgmManager.restart_for_menu(0.5)`。

**验收结果**
- **导入**：`godot --headless --path game --import` 退出码 0，无 ERROR/WARNING；`flashback_01_old_keeper.png.import` 已生成，`.godot/imported` 缺 0。
- **全流程冒烟 v3**：临时脚本 `_smoke_v3.gd`（已删）**85 项断言全部 PASS，连续 2 次一致**（`smoke_v3.log` / `smoke_v3_run2.log`），覆盖：
  - 闪回：overlay 为 `TextureRect`（贴图 `flashback_01_old_keeper.png` 640×360、满画布）；overlay 内 ColorRect 仅 `Bg` + `FilmOverlay` 两块且均全屏、**无任何局部占位色块**；信箱本体走 Sprite2D 贴图分支；字幕 = `lighthouse_ending_flashback`「多年前，看灯的老李把一叠信塞进信箱。」；淡入 0→1、推近 scale 1.013；1.8s 后闪回隐藏并切「都送到了。」→ `game_completed=true` → `enter_epilogue()`；
  - BGM：启动自动播（MODE_PLAYING，-8.0 dB）→ 闪回淡入/停留、「都送到了。」、`game_completed=true` 后、尾章卡 1 / 卡 2 期间均 `playing=true` 且音量 -8.0；卡 2 后按 E 切结算卡瞬间进入 `MODE_FADING`（0.45s 时 -11.25 dB、1.0s 时 -23.35 dB，仍在播）→ 约 2.0s 后 `MODE_ENDED`、已 stop、音量复位、结算卡仍停留；结算卡按 E → 主菜单加载即 `MODE_PLAYING`、`playback_position` 0.003（<0.6，曲首）、音量 -32.0 起步 → 0.5s 后 -8.00 且进度在走；
  - 回归：`continue_game()` / `load_save()`（进度续走不重头、进 `old_post_office.tscn`）、新开局 `reset_all()` + `transit_to_level("old_post_office")`（未重头、仍在播）、未通关中途 `transit_to_main_menu`（从曲首重播 + 淡入恢复）。
- **实机截图（非 headless，8 张 640×360，工作区 `shots_v3/`）**：`v3_l3_mailbox_prompt.png`（L3 信箱提示「放进信箱」）、`v3_flash_fadein.png`（闪回淡入中）、`v3_flash_full.png`（**闪回全显：老李在信箱前塞一叠信 + 字幕，无褐色方块**）、`v3_ending_final.png`（「都送到了。」）、`v3_epilogue_1.png` / `v3_epilogue_2.png`（尾章两张插画 + 字幕）、`v3_epilogue_end_fading.png`（结算卡「全篇完」；同一时刻 BGM `mode=2`、-24.2 dB 淡出中）、`v3_main_menu.png`（回主菜单，BGM 已从曲首重播淡入）。
- **说明**：headless 退出时终端打印的 `2 resources still in use at exit`（Ogg `AudioStreamOggVorbis` / `OggPacketSequence`）是「退出进程时 BGM 仍在播」的引擎级退出提示（脚本内直接 `quit(0)` 触发，改动前在播放中退出同样如此），不影响运行。
- **提交**：本轮回填后**未执行 `git commit`**；用户真实存档未被改写（SHA256 与备份一致）。
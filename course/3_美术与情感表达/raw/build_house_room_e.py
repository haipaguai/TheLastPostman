# -*- coding: utf-8 -*-
"""房间 F2R（二楼右间，原房间 E / 小妹房）背景重做（640×360 RGB 不透明 PNG），自包含可重复运行。

底图与素材：
- house_room_e_raw.png：raw 内景（床、床头壁架、挂布、右墙窗+黄窗帘、木箱、板凳、墙纸与光影）。
- house_room_e_src.png：Seedream 局部重绘底图（2048×1152）：把 raw 左墙那扇旧烘焙木门
  （旧门框+门板+透视斜面）整扇去掉，补成连续的旧花纹墙纸 + 踢脚线 + 木地板；其余内景与
  raw 对齐（非门区平均像素差仅 ~3/765）。脚本只在旧门擦除框内取它，其余仍用 raw 原像素。

背景门框（按左墙透视重画，替代旧版轴向矩形门框 + 上方浅色补丁）：
- 门洞四角 QUAD（TL,TR,BR,BL，640×360 坐标）：上沿、下沿均沿左墙透视向右上/右下收；
  下沿贴合左墙踢脚线底部的墙地交线 y_floor(x)=357.1-0.543x（门扇落在实地上）；
- 门套外沿 = 门洞外扩（竖框 FW=7px、门楣 FL=9px），内沿比门洞再外扩 SEAM=1.5px 形成
  1~2px 深暗凹缝；凹龛内部为干净深暗渐变（不含门板），门扇由游戏 Polygon2D 叠加。
- 门扇贴图 door_room_a.png 主体 bbox=(5,8)-(26,53)，按 QUAD 四角做透视贴合（UV 映射），
  与门框内沿严丝合缝；风格与 F1K / F2L / F3R 同一套（door_room_a + 旧木门套 + 深暗凹龛）。

用法：在本目录执行  python build_house_room_e.py
输出：game/assets/art/bg/house_room_f2r.png
"""
import os
import random
from PIL import Image, ImageDraw, ImageFilter

RAW_DIR = os.path.dirname(os.path.abspath(__file__))
BG_DIR = r"E:\a code\Android_Project_Develop\game\assets\art\bg"
RAW = os.path.join(RAW_DIR, "house_room_e_raw.png")
SRC = os.path.join(RAW_DIR, "house_room_e_src.png")
OUT = os.path.join(BG_DIR, "house_room_f2r.png")

W, H = 640, 360

# ---- 交付数据（与 house_room_base.gd ENTRIES["F2R"] 的 visual.quad / visual_uv_rect 严格一致） ----
DOORS = [
    {"id": "door_room_2f_right_out", "texture": "door_room_a.png",
     "quad": [[52, 152], [104, 170], [104, 301], [52, 329]], "uv_rect": [5, 8, 26, 53]},
]
QUAD = DOORS[0]["quad"]         # [TL, TR, BR, BL]（门洞内沿 = 门扇主体四角）
UV_RECT = tuple(DOORS[0]["uv_rect"])
FW = 7                          # 门套竖框宽
FL = 9                          # 门套门楣高
SEAM = 1.5                      # 门框内沿到门洞的深暗凹缝

# raw 旧门（门框+门板+投影）擦除框：框内取满帧重绘底图 SRC，边缘羽化
HOLE = (28, 38, 122, H)
FEATHER = 3

# 墙地交线（左墙踢脚线底部）：由 e_src 实测 y=330@x50、300@x105、292@x120 拟合
FLOOR_A, FLOOR_B = 357.1, -0.543


def y_floor(x: float) -> float:
    return FLOOR_A + FLOOR_B * x


# 旧木门套配色（取自 raw 门框与已验收 F1K/F2L/F3R 门套）
WOOD_LIT = (130, 116, 92)
WOOD_MID = (100, 87, 67)
WOOD_DK = (74, 63, 49)
WOOD_SHADOW = (56, 47, 37)
WOOD_EDGE = (43, 36, 29)
WOOD_HI = (152, 138, 112)
OPEN_TOP = (22, 25, 31)
OPEN_BOT = (35, 36, 39)

SEED = 20261220
rng = random.Random(SEED)


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def clamp(v):
    return max(0, min(255, int(round(v))))


def fill_poly(im: Image.Image, poly, color_fn) -> None:
    """用 color_fn(x, y) 逐像素填充多边形（硬边，与像素画风格一致）。"""
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    mp = mask.load()
    px = im.load()
    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    for y in range(max(0, int(min(ys))), min(H, int(max(ys)) + 1)):
        for x in range(max(0, int(min(xs))), min(W, int(max(xs)) + 1)):
            if mp[x, y]:
                px[x, y] = color_fn(x, y)


def build() -> Image.Image:
    raw = Image.open(RAW).convert("RGB")
    src = Image.open(SRC).convert("RGB").resize((W, H), Image.LANCZOS)

    # 1) 擦除 raw 左墙旧烘焙木门：擦除框内用满帧重绘底图（连续墙纸+踢脚线+地板），边缘羽化
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rectangle([HOLE[0], HOLE[1], HOLE[2] - 1, HOLE[3] - 1], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(FEATHER))
    im = Image.composite(src, raw, mask)
    px = im.load()

    tl, tr, br, bl = QUAD
    # 门框内沿（= 门洞外扩 SEAM：凹缝外沿）
    e_tl = (tl[0] - SEAM, tl[1] - SEAM)
    e_tr = (tr[0] + SEAM, tr[1] - SEAM)
    e_br = (br[0] + SEAM, br[1] + SEAM)
    e_bl = (bl[0] - SEAM, bl[1] + SEAM)
    # 门套外沿：竖框外扩 FW，门楣外扩 FL，底部落到墙地交线
    o_tl = (tl[0] - FW, tl[1] - FL)
    o_tr = (tr[0] + FW, tr[1] - FL)
    o_br = (tr[0] + FW, y_floor(tr[0] + FW))
    o_bl = (tl[0] - FW, y_floor(tl[0] - FW))

    # 2) 凹龛暗部（门洞四边外扩 3px，被门框内沿覆盖，只在门洞边缘透出 1~2px 深暗凹缝；
    #    下沿不越过墙地交线）
    ring = [(tl[0] - 3, tl[1] - 3), (tr[0] + 3, tr[1] - 3),
            (br[0] + 3, min(br[1] + 3, y_floor(br[0] + 3))),
            (bl[0] - 3, min(bl[1] + 3, y_floor(bl[0] - 3)))]
    top_y, bot_y = ring[0][1], ring[3][1]

    def recess_color(x, y):
        f = max(0.0, min(1.0, (y - top_y) / float(bot_y - top_y)))
        c = lerp(OPEN_TOP, OPEN_BOT, f)
        # 门楣下沿压暗
        if y < tl[1] + 6:
            c = lerp((14, 16, 20), c, max(0.0, min(1.0, (y - tl[1]) / 6.0)))
        return c

    fill_poly(im, ring, recess_color)

    # 3) 木门套三段（逐像素渐变 + 木纹颗粒）
    # 3a) 左竖框（受光侧：外亮内暗）
    def left_jamb(x, y):
        u = (x - o_tl[0]) / max(1.0, (e_tl[0] - o_tl[0]))
        u = max(0.0, min(1.0, u))
        c = lerp(WOOD_LIT, WOOD_DK, u * u)
        g = rng.randint(-7, 7) + (rng.randint(-9, 9) if rng.random() < 0.22 else 0)
        return tuple(clamp(ch + g) for ch in c)

    fill_poly(im, [o_tl, e_tl, e_bl, o_bl], left_jamb)

    # 3b) 右竖框（背光侧：内暗外略亮）
    def right_jamb(x, y):
        u = (x - e_tr[0]) / max(1.0, (o_tr[0] - e_tr[0]))
        u = max(0.0, min(1.0, u))
        c = lerp(WOOD_SHADOW, WOOD_MID, u)
        g = rng.randint(-6, 6) + (rng.randint(-8, 8) if rng.random() < 0.2 else 0)
        return tuple(clamp(ch + g) for ch in c)

    fill_poly(im, [e_tr, o_tr, o_br, e_br], right_jamb)

    # 3c) 门楣（上亮下暗，带横向木纹）
    def lintel(x, y):
        # 上沿 / 下沿直线插值出竖向比例 v（0 外上沿 → 1 内下沿）
        t_top = (o_tl[1] + (o_tr[1] - o_tl[1]) * (x - o_tl[0]) / (o_tr[0] - o_tl[0]))
        t_bot = (e_tl[1] + (e_tr[1] - e_tl[1]) * (x - e_tl[0]) / (e_tr[0] - e_tl[0]))
        v = (y - t_top) / max(1.0, (t_bot - t_top))
        v = max(0.0, min(1.0, v))
        c = lerp((116, 101, 78), (78, 66, 51), v)
        if v < 0.18:
            c = lerp(WOOD_HI, c, v / 0.18)
        g = rng.randint(-6, 6)
        return tuple(clamp(ch + g) for ch in c)

    fill_poly(im, [o_tl, o_tr, e_tr, e_tl], lintel)

    # 4) 压线：门框外沿高光（左竖框外沿、门楣上沿）、门框内沿暗缝线
    d = ImageDraw.Draw(im)
    d.line([o_tl, o_tr], fill=WOOD_HI, width=1)
    d.line([o_tl, (o_bl[0], int(round(o_bl[1])))], fill=(142, 128, 104), width=1)
    d.line([e_tl, e_tr], fill=WOOD_EDGE, width=1)
    d.line([e_tl, (e_bl[0], int(round(e_bl[1])))], fill=WOOD_EDGE, width=1)
    d.line([e_tr, (e_br[0], int(round(e_br[1])))], fill=WOOD_EDGE, width=1)

    # 5) 门槛投影：门扇下沿沿墙地交线，往地板侧压一条窄暗影
    for x in range(tl[0], tr[0] + 1):
        yb = bl[1] + (br[1] - bl[1]) * (x - tl[0]) / float(tr[0] - tl[0])
        for k, f in enumerate((0.30, 0.46, 0.62)):
            yy = int(round(yb)) + k
            if 0 <= yy < H:
                px[x, yy] = lerp(px[x, yy], (26, 22, 20), f)

    return im


def main() -> None:
    out = build()
    assert out.size == (W, H) and out.mode == "RGB"
    os.makedirs(BG_DIR, exist_ok=True)
    out.save(OUT, format="PNG")
    print("room_f2r done ->", OUT, out.size, out.mode)
    print("doors:", DOORS)


if __name__ == "__main__":
    main()
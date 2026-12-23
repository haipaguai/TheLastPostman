# -*- coding: utf-8 -*-
"""住宅关 房间 B（厨房）背景满帧重做（640×360 RGB 不透明 PNG）。

思路：
- 底图为 Seedream 生成的满帧厨房素材 house_room_b_src.png（墙/天花板/木地板铺满
  整个画幅，四边到边），本脚本在其上清理 AI 残留的旧门洞，并重画与引擎对齐的
  木门框 + 暗门洞；背景不烘焙门扇（门扇由游戏 Sprite2D 叠加）。
- 旧门洞擦除区 E 用邻近干净灰泥墙面 / 木地板取样铺补，三边羽化，不留矩形硬边。
- 门洞矩形严格等于 RECT = [106, 152, 162, 268]（宽 56、高 116，右/下开区间），
  木门框在门洞四周外扩 5px；门洞内部为干净深暗凹龛。

本房间门：
    {"id": "door_kitchen_back", "texture": "door_room_a.png",
     "rect": [106, 152, 162, 268]}
门扇贴图 door_room_a.png 主体不透明范围 (5,8)-(25,52)，21×45；引擎按
sx=56/21、sy=116/45 缩放后铺满该矩形。

用法：在本目录执行  python build_house_room_b.py
输出：game/assets/art/bg/house_room_b.png
"""
from PIL import Image, ImageDraw
import os
import random

W, H = 640, 360

RAW_DIR = os.path.dirname(os.path.abspath(__file__))
BG_DIR = r"E:\a code\Android_Project_Develop\game\assets\art\bg"
SRC_PATH = os.path.join(RAW_DIR, "house_room_b_src.png")
OUT_PATH = os.path.join(BG_DIR, "house_room_b.png")

# ---- 门洞矩形（背景坐标系，右/下开区间），位置不得移动 ----
RECT = [106, 152, 162, 268]
FRAME_W = 5

# AI 旧门洞 + 左侧石砌墙基 擦除范围
ERASE = (88, 100, 196, 282)
# 邻近干净灰泥墙面取样块（门左侧 AI 墙面）
WALL_DONOR = (72, 110, 104, 196)
# 干净木地板取样块
FLOOR_DONOR = (230, 285, 560, 340)
FLOOR_Y = 267

# ---- 门框 / 门洞配色（沿用已验收 B 房门框）----
FRAME_WOOD = (78, 64, 50)
FRAME_DARK = (52, 42, 34)
FRAME_HI = (92, 76, 58)
OPENING = (28, 30, 36)

SEED = 20261219


def reflect(i: int, n: int) -> int:
    """镜像重复索引（不做单向平铺，避免人字条纹）。"""
    if n <= 0:
        return 0
    m = 2 * n
    i %= m
    return i if i < n else m - i


def main() -> None:
    im = Image.open(SRC_PATH).convert("RGB")
    if im.size != (W, H):
        im = im.resize((W, H), Image.NEAREST)
    px = im.load()
    rng = random.Random(SEED)

    dw0, dt0, dw1, dt1 = WALL_DONOR
    dh, dw = dt1 - dt0, dw1 - dw0
    fw0, ft0, fw1, ft1 = FLOOR_DONOR
    fspan = ft1 - ft0 + 1

    def row_mean(y: int) -> tuple:
        """擦除区左右邻近墙面的逐行平均色（剔除门洞本身）。"""
        cols = []
        for x in list(range(72, 104)) + list(range(198, 226)):
            if 0 <= x < W:
                cols.append(px[x, y])
        if not cols:
            return (80, 86, 74)
        return tuple(sum(c[i] for c in cols) // len(cols) for i in range(3))

    def wall_color(x: int, y: int) -> tuple:
        sx = dw0 + reflect(x, dw)
        sy = dt0 + reflect(y, dh)
        base = px[sx, sy]
        mean = row_mean(y)
        c = tuple(round(base[i] * 0.55 + mean[i] * 0.45) for i in range(3))
        f = 1.0
        if y > 235:  # 靠近墙脚略压暗
            f = 1.0 - 0.14 * (y - 235) / (FLOOR_Y - 235)
        return tuple(max(0, min(255, round(ch * f + rng.randint(-8, 8)))) for ch in c)

    def floor_color(x: int, y: int) -> tuple:
        sy = ft0 + ((y - FLOOR_Y) % fspan)
        sx = fw0 + reflect(x, fw1 - fw0)
        base = px[sx, sy]
        f = 1.0 - 0.05 * (y - FLOOR_Y) / (H - FLOOR_Y)
        return tuple(max(0, min(255, round(ch * f + rng.randint(-5, 5)))) for ch in base)

    # 1) 擦除 AI 残留旧门洞 / 墙基，补成灰泥墙面与木地板
    x0, y0, x1, y1 = ERASE
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = floor_color(x, y) if y >= FLOOR_Y else wall_color(x, y)

    # 2) 擦除块三边羽化，向邻墙/邻地过渡，消除矩形硬边
    def blend(a, b, w):
        return tuple(round(a[i] * w + b[i] * (1 - w)) for i in range(3))

    edge_w = (0.35, 0.55, 0.72, 0.86, 0.94, 0.98)
    for y in range(y0, FLOOR_Y - 2):
        for k, w in enumerate(edge_w):
            px[x0 + k, y] = blend(px[x0 + k, y], px[x0 - 1, y], w)
            px[x1 - 1 - k, y] = blend(px[x1 - 1 - k, y], px[x1, y], w)
    for x in range(x0, x1):
        for k, w in enumerate(edge_w):
            px[x, y0 + k] = blend(px[x, y0 + k], px[x, y0 - 1], w)

    # 3) 墙脚 → 地板 自然过渡（擦除块内不留硬横线）
    for y in range(FLOOR_Y - 3, FLOOR_Y + 1):
        f = (y - (FLOOR_Y - 3)) / 4.0
        for x in range(x0, x1):
            floor = floor_color(x, y)
            wall = wall_color(x, y)
            px[x, y] = tuple(round(wall[i] * (1 - f) + floor[i] * f) for i in range(3))

    # 4) 画木门框 + 深暗门洞（门扇由引擎叠加，背景不含门扇）
    d = ImageDraw.Draw(im)
    L, T, R, B = RECT
    d.rectangle([L, T, R - 1, B - 1], fill=OPENING)
    d.rectangle([L - FRAME_W, T - FRAME_W, L - 1, B - 1], fill=FRAME_WOOD)
    d.rectangle([R, T - FRAME_W, R + FRAME_W - 1, B - 1], fill=FRAME_WOOD)
    d.rectangle([L - FRAME_W, T - FRAME_W, R + FRAME_W - 1, T - 1], fill=FRAME_WOOD)
    d.line([L, T, L, B - 1], fill=FRAME_DARK)
    d.line([R - 1, T, R - 1, B - 1], fill=FRAME_DARK)
    d.line([L - FRAME_W, T - FRAME_W, R + FRAME_W - 1, T - FRAME_W], fill=FRAME_HI)

    os.makedirs(BG_DIR, exist_ok=True)
    im.save(OUT_PATH, format="PNG")
    print("room_b done ->", OUT_PATH, im.size, im.mode)


if __name__ == "__main__":
    main()

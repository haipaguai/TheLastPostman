# -*- coding: utf-8 -*-
"""F2L 二楼左间「数字华容道」谜面贴图：144×144 RGBA 像素风旧火车票。

票面 3×3 格（每格 48×48），打乱后拼回即一张完整车票：
- 泛黄旧纸底（参考 calendar.png 色调：PAPER_HI/PAPER/PAPER_LO），纸面颗粒、折痕、污渍、撕裂锯齿边、打孔；
- 深红褐/墨色印字：大字「南」（去向）、「冬月初三」（日期）、车次「K 017」、编号「0031」；
- 右上角红色磨损印章，左下角铁轨象形，右下票根打孔线；
- 关键信息尽量落在格内，四边与每格都有纹理，保证拼图区分度。

复跑：py build_ticket_f2l.py
输出：game/assets/art/props/abandoned_house/ticket_f2l.png
预览：scratch/puzzle_slide/prev_ticket_x4.png（4× 最近邻放大，供目检）
"""
import os
import math
import random
from PIL import Image, ImageDraw, ImageFont

RAW_DIR = os.path.dirname(os.path.abspath(__file__))
ART_DIR = r"E:\a code\Android_Project_Develop\game\assets\art"
OUT_PATH = os.path.join(ART_DIR, "props", "abandoned_house", "ticket_f2l.png")
PREVIEW_DIR = r"C:\Users\HaiPaGuai\AppData\Local\Doubao\User Data\Default\.doubao\agent_mode\workspace" \
              r"\.sessions\38461137993224194\agents\o_000bmlCc6Wj\scratch\puzzle_slide"

W, H = 144, 144
CELL = 48
rng = random.Random(20261220)

# ---- 配色（对齐 calendar.png / 住宅旧纸）----
PAPER_HI = (238, 220, 166)
PAPER = (226, 203, 146)
PAPER_MID = (209, 187, 132)
PAPER_LO = (200, 173, 118)
EDGE_DARK = (150, 126, 84)
INK = (74, 58, 46)          # 墨色
INK_RED = (140, 66, 50)     # 深红褐印字
STAMP_RED = (168, 58, 44)
STAIN_OCHRE = (178, 150, 100)
STAIN_GREEN = (142, 142, 112)
RIM_DARK = (110, 88, 58)

# 系统黑体（simhei），阈值化出硬边，保持像素感
FONT_PATH = None
for fp in (r"C:\Windows\Fonts\simhei.ttf", r"C:\Windows\Fonts\Deng.ttf", r"C:\Windows\Fonts\msyh.ttc"):
    if os.path.exists(fp):
        FONT_PATH = fp
        break


def clamp(v, lo=0, hi=255):
    return max(lo, min(hi, int(round(v))))


def shade(c, f):
    return (clamp(c[0] * f), clamp(c[1] * f), clamp(c[2] * f))


def lerp(a, b, t):
    return (clamp(a[0] + (b[0] - a[0]) * t),
            clamp(a[1] + (b[1] - a[1]) * t),
            clamp(a[2] + (b[2] - a[2]) * t))


def bayer4(x, y):
    m = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    return (m[y & 3][x & 3] + 0.5) / 16.0


im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
px = im.load()

# ---- 1) 纸页底色：上亮下暗 + 颗粒 + 折痕 + 污渍 ----
for y in range(H):
    for x in range(W):
        t = y / float(H - 1)
        c = lerp(PAPER_HI, PAPER, min(1.0, t * 2.0))
        c = lerp(c, PAPER_LO, max(0.0, (t - 0.55) / 0.45))
        # 右上到左下的淡斜折痕
        if abs((x - 18) - (y - 10) * 1.05) < 1.0 and 12 < y < 128:
            c = shade(c, 0.95)
        # 右下灰绿霉斑（越靠右下越密）
        w = max(0.0, ((x - 72) / 72.0) + ((y - 72) / 72.0) - 0.55)
        if w > 0 and bayer4(x, y) < min(1.0, w * 1.8):
            g = STAIN_GREEN if (x + y) % 3 else (124, 126, 100)
            c = lerp(c, g, 0.6)
        # 左下赭渍
        w2 = max(0.0, (1.0 - x / 34.0) * (1.0 - (H - 1 - y) / 30.0))
        if w2 > 0 and bayer4(x + 2, y + 1) < w2 * 1.5:
            c = lerp(c, STAIN_OCHRE, 0.55)
        # 纸面颗粒
        n = rng.randint(-6, 6)
        c = (clamp(c[0] + n), clamp(c[1] + n), clamp(c[2] + n * 0.8))
        px[x, y] = (c[0], c[1], c[2], 255)

# ---- 2) 锯齿票边 + 角部撕裂（沿四边切出透明 V 口）----
for x in range(W):
    for y in range(H):
        if px[x, y][3] == 0:
            continue
        notch = 0
        if y < 3:
            notch = 2 if (x // 3) % 2 == 0 else 0
        if y >= H - 3:
            notch = 2 if (x // 3) % 2 == 0 else 0
        if x < 3:
            notch = max(notch, 2 if (y // 3) % 2 == 0 else 0)
        if x >= W - 3:
            notch = max(notch, 2 if (y // 3) % 2 == 0 else 0)
        if y < notch or y >= H - notch or x < notch or x >= W - notch:
            px[x, y] = (0, 0, 0, 0)

# 左上角、右下角对角撕缺
for y in range(H):
    for x in range(W):
        if px[x, y][3] == 0:
            continue
        if x + y < 5:
            px[x, y] = (0, 0, 0, 0)
        if (W - 1 - x) + (H - 1 - y) < 6:
            px[x, y] = (0, 0, 0, 0)

# 边缘磨损压暗（仍在纸面内的一圈）
for y in range(H):
    for x in range(W):
        if px[x, y][3] == 0:
            continue
        edge = 0
        if y < 4 or y >= H - 4:
            edge = 1
        if x < 4 or x >= W - 4:
            edge = 1
        if edge:
            c = px[x, y]
            px[x, y] = (clamp(c[0] * 0.86), clamp(c[1] * 0.86), clamp(c[2] * 0.84), 255)

# ---- 3) 打孔（左侧票根两个圆洞，透明 + 暗铜内缘）----
def punch_hole(cx, cy, r):
    for y in range(cy - r - 1, cy + r + 2):
        for x in range(cx - r - 1, cx + r + 2):
            if not (0 <= x < W and 0 <= y < H):
                continue
            d = math.sqrt((x - cx) ** 2 + (y - cy) ** 2)
            if d <= r:
                px[x, y] = (0, 0, 0, 0)
            elif d <= r + 1:
                px[x, y] = (RIM_DARK[0], RIM_DARK[1], RIM_DARK[2], 255)

punch_hole(13, 26, 3)
punch_hole(13, 118, 3)

# 左侧票根撕线（垂直虚线 + 小打孔）
for y in range(8, H - 8, 4):
    for x in (20, 21):
        if px[x, y][3] > 0:
            px[x, y] = (EDGE_DARK[0], EDGE_DARK[1], EDGE_DARK[2], 255)

# ---- 4) 文字 / 图元辅助 ----
def paste_text(text, cx, cy, size, color, threshold=100):
    """把 text 阈值化后居中贴到 (cx, cy)；返回实际像素尺寸。"""
    if FONT_PATH is None:
        return (0, 0)
    font = ImageFont.truetype(FONT_PATH, size)
    probe = Image.new("L", (size * len(text) + 4, size + 4), 0)
    pd = ImageDraw.Draw(probe)
    pd.text((2, 1), text, font=font, fill=255)
    bb = probe.getbbox()
    if bb is None:
        return (0, 0)
    tb = probe.crop(bb)
    tw, th = tb.size
    mask = tb.load()
    ox = cx - tw // 2
    oy = cy - th // 2
    for yy in range(th):
        for xx in range(tw):
            if mask[xx, yy] >= threshold:
                x, y = ox + xx, oy + yy
                if 0 <= x < W and 0 <= y < H and px[x, y][3] > 0:
                    n = rng.randint(-3, 3)
                    px[x, y] = (clamp(color[0] + n), clamp(color[1] + n), clamp(color[2] + n), 255)
    return (tw, th)


def ink_line(x0, y0, x1, y1, color=INK, thick=1):
    """水平/垂直短线段，可叠 1px 厚。"""
    for yy in range(y0, y1 + 1):
        for xx in range(x0, x1 + 1):
            if 0 <= xx < W and 0 <= yy < H and px[xx, yy][3] > 0:
                px[xx, yy] = (color[0], color[1], color[2], 255)


# ---- 5) 票面信息（关键信息落在格内，格界：x=48/96，y=48/96）----

# 顶部标题横墨线（跨整票，压在格界上不影响辨识）
ink_line(8, 15, W - 9, 15, INK_RED)

# 格 (1,0)：大字「南」去向
paste_text("南", 72, 30, 26, INK_RED)

# 格 (2,0)：红色磨损印章（圆环 + 星 + 磨损缺口）
seal_cx, seal_cy, seal_r = 120, 27, 13
for ang in range(0, 360):
    if rng.random() < 0.16:
        continue
    rad = math.radians(ang)
    x = int(round(seal_cx + seal_r * math.cos(rad)))
    y = int(round(seal_cy + seal_r * math.sin(rad)))
    if 0 <= x < W and 0 <= y < H and px[x, y][3] > 0:
        px[x, y] = (STAMP_RED[0], STAMP_RED[1], STAMP_RED[2], 210)
# 印章内小五角星（像素勾勒）
star = ["..#..", ".###.", "#####", ".###.", "..#.."]
for dy, row in enumerate(star):
    for dx, v in enumerate(row):
        if v == "#":
            x = seal_cx - 2 + dx
            y = seal_cy - 2 + dy
            if 0 <= x < W and 0 <= y < H and px[x, y][3] > 0:
                px[x, y] = (STAMP_RED[0], STAMP_RED[1], STAMP_RED[2], 200)

# 格 (0,1)：日期「冬月初三」两行
paste_text("冬月", 24, 62, 10, INK)
paste_text("初三", 24, 76, 10, INK)

# 格 (1,1)：车次「K 017」+ 铁轨象形
paste_text("K 017", 72, 64, 11, INK)
# 铁轨：两条轨 + 枕木
ink_line(56, 82, 88, 82, INK)
ink_line(56, 86, 88, 86, INK)
for sx in range(58, 88, 6):
    ink_line(sx, 80, sx, 88, INK)

# 格 (2,1)：条码式竖线 + 票价小字
bx = 107
while bx < 135:
    bw = rng.choice([1, 1, 2, 2, 3])
    ink_line(bx, 58, bx + bw - 1, 76, INK)
    bx += bw + rng.choice([1, 2])
paste_text("0.20", 120, 86, 9, INK)

# 格 (0,2)：铁轨象形（枕木 + 双轨），贴底部
ink_line(8, 108, 40, 108, INK)
ink_line(8, 113, 40, 113, INK)
for sx in range(10, 40, 6):
    ink_line(sx, 106, sx, 115, INK)

# 格 (1,2)：票根横向打孔虚线 + 编号「0031」
for x in range(52, 92, 4):
    ink_line(x, 110, x + 2, 110, EDGE_DARK)
paste_text("0031", 72, 124, 10, INK)

# 格 (2,2)：短轨段 + 右上角磨损缺口
ink_line(106, 118, 134, 118, INK)
ink_line(106, 122, 134, 122, INK)
for sx in range(108, 134, 6):
    ink_line(sx, 116, sx, 124, INK)
# 右上角小撕缺（三角，不压短轨）
for y in range(98, 108):
    for x in range(130, 144):
        if (x - 130) + (y - 98) < 8 and px[x, y][3] > 0:
            px[x, y] = (0, 0, 0, 0)

# ---- 6) 落盘 + 4× 预览 ----
os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
im.save(OUT_PATH)
print("saved", OUT_PATH, im.size)

try:
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    bg = Image.new("RGBA", (W + 16, H + 16), (66, 74, 60, 255))
    bg.alpha_composite(im, (8, 8))
    bg.resize((bg.size[0] * 4, bg.size[1] * 4), Image.NEAREST).save(
        os.path.join(PREVIEW_DIR, "prev_ticket_x4.png"))
    print("preview ok")
except Exception as e:
    print("preview skipped:", e)

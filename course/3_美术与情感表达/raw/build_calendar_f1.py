# -*- coding: utf-8 -*-
"""F1 客厅右墙旧日历贴图重建脚本（冬月初三，56×88 RGBA）。

背景：item_calendar_house 用 Polygon2D 把本贴图按右墙透视四边形贴合。
旧版 calendar.png（32×40）像素糊成一片、看不出日历内容；本脚本按约 1:1 屏幕像素重绘：
- 泛黄旧纸 + 顶部深红褐月份条（「冬月」）+ 7 列日期格（1..30 的 3×5 像素数字，'1' 用 2 宽窄体）
- 第 3 日（冬月初三）用红笔手绘圈出
- 保留旧贴图色调与做旧：纸页泛黄、右下角灰绿霉斑、底缘撕裂毛边、右上角卷角、顶部挂钉
- 边缘略暗、纸面带颗粒抖动，贴近 house_room_f1.png 的旧画风

在 raw 目录执行：python build_calendar_f1.py
输出：game/assets/art/props/abandoned_house/calendar.png（56×88 RGBA）
预览：scratch/f1probe2/prev/calendar_new_x6.png
"""
import os
import math
import random
from PIL import Image, ImageDraw, ImageFont

RAW_DIR = os.path.dirname(os.path.abspath(__file__))
ART_DIR = r"E:\a code\Android_Project_Develop\game\assets\art"
OUT_PATH = os.path.join(ART_DIR, "props", "abandoned_house", "calendar.png")
PREVIEW_DIR = r"C:\Users\HaiPaGuai\AppData\Local\Doubao\User Data\Default\.doubao\agent_mode\workspace" \
              r"\.sessions\38461137993224194\agents\o_000bmlCc6Wj\scratch\f1probe2\prev"

W, H = 56, 88
rng = random.Random(20261220)

# ---- 配色（取自旧 calendar.png 与 f1 背景墙面）----
PAPER_HI = (238, 220, 166)
PAPER = (226, 203, 146)
PAPER_LO = (200, 174, 118)
EDGE_DARK = (150, 126, 84)
STAIN_GREEN = (142, 142, 112)
STAIN_GREEN_D = (124, 126, 100)
STAIN_OCHRE = (178, 150, 100)
BAND_RED = (150, 86, 62)
BAND_RED_D = (116, 64, 48)
BAND_RED_L = (176, 110, 80)
INK = (80, 64, 52)
INK_DIM = (116, 98, 76)
INK_RED = (172, 56, 42)
CREAM = (238, 226, 184)
NAIL = (50, 40, 34)
NAIL_HI = (96, 82, 66)
NAIL_SH = (28, 22, 18)
BACK_PAPER = (212, 190, 140)
BACK_PAPER_D = (168, 144, 100)

# 3×5 像素数字；十位的 '1' 用 1px 窄竖（NARROW_1），双位数 1+1+3=5 或 3+0+3=6 宽，列间留 1px 缝
DIGITS = {
    "0": ["###", "#.#", "#.#", "#.#", "###"],
    "1": [".#.", "##.", ".#.", ".#.", "###"],
    "2": ["###", "..#", "###", "#..", "###"],
    "3": ["###", "..#", "###", "..#", "###"],
    "4": ["#.#", "#.#", "###", "..#", "..#"],
    "5": ["###", "#..", "###", "..#", "###"],
    "6": ["###", "#..", "###", "#.#", "###"],
    "7": ["###", "..#", "..#", "..#", "..#"],
    "8": ["###", "#.#", "###", "#.#", "###"],
    "9": ["###", "#.#", "###", "..#", "###"],
}
NARROW_1 = ["#", "#", "#", "#", "#"]


def clamp(v, lo=0, hi=255):
    return max(lo, min(hi, int(round(v))))


def shade(c, f):
    return (clamp(c[0] * f), clamp(c[1] * f), clamp(c[2] * f))


def lerp(a, b, t):
    return (clamp(a[0] + (b[0] - a[0]) * t), clamp(a[1] + (b[1] - a[1]) * t), clamp(a[2] + (b[2] - a[2]) * t))


# ---- 纸页轮廓 ----
X0, X1 = 2, 54          # 纸页左右（右开区间）
Y0, Y1 = 4, 84          # 纸页上下


def bottom_y(x):
    """底缘撕裂毛边：返回该列纸页的底边（不含）。"""
    if x <= 9:                       # 左下角撕缺一小块
        return 78 + (x - X0) // 2
    if x in (14, 15, 16):            # 小裂口
        return 82
    if x in (30, 31):
        return 83
    if x >= 47:                      # 右下角略短
        return 82 - (x - 47) // 4
    return 84 - (1 if (x * 7 + 3) % 11 == 0 else 0)


def in_dogear_cut(x, y):
    """右上角卷角：对角切线 (44,4)->(54,14) 的右上侧被翻走。"""
    return (x - 44) + (y - 4) > 10 and x >= 44 and y <= 14


def bayer4(x, y):
    m = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    return (m[y & 3][x & 3] + 0.5) / 16.0


im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
px = im.load()

# ---- 1) 纸页底色：上亮下暗 + 颗粒 + 霉斑 dither ----
for y in range(Y0, Y1):
    for x in range(X0, X1):
        if y >= bottom_y(x):
            continue
        if in_dogear_cut(x, y):
            continue
        t = (y - Y0) / float(Y1 - Y0)          # 0 顶 → 1 底
        c = lerp(PAPER_HI, PAPER, min(1.0, t * 2.2))
        c = lerp(c, PAPER_LO, max(0.0, (t - 0.55) / 0.45))
        # 右上到左下的一道淡淡斜向折痕阴影
        if abs((x - 6) - (y - 6) * 0.9) < 1.0 and 24 < y < 70:
            c = shade(c, 0.95)
        # 右下角灰绿霉斑（Bayer 抖动，越靠右下越密）
        w = max(0.0, ((x - 28) / 28.0) + ((y - 50) / 38.0) - 0.66)
        if w > 0 and bayer4(x, y) < min(1.0, w * 2.0):
            g = STAIN_GREEN if (x + y) % 3 else STAIN_GREEN_D
            c = lerp(c, g, 0.62)
        # 左下角潮湿赭渍
        w2 = max(0.0, (1.0 - (x - X0) / 16.0) * (1.0 - (Y1 - y) / 22.0))
        if w2 > 0 and bayer4(x + 2, y + 1) < w2 * 1.6:
            c = lerp(c, STAIN_OCHRE, 0.55)
        # 纸面颗粒
        n = rng.randint(-6, 6)
        c = (clamp(c[0] + n), clamp(c[1] + n), clamp(c[2] + n * 0.8))
        # 边缘磨损压暗
        if x == X0 or x == X1 - 1:
            c = lerp(c, EDGE_DARK, 0.55)
        elif y == bottom_y(x) - 1:
            c = lerp(c, EDGE_DARK, 0.45)
        elif y == Y0:
            c = shade(c, 1.05)
        px[x, y] = (c[0], c[1], c[2], 255)

# ---- 2) 右上卷角折片（翻过来的纸背）----
for y in range(4, 15):
    for x in range(44, X1):
        d = (x - 44) + (y - 4)
        if in_dogear_cut(x, y):
            continue
        # 折片三角形 (44,4) (54,14) (44,14) 内
        if d <= 10 and y <= 14 and (x - 44) <= (y - 4) * 1.0 + 1 and y >= 4:
            if d >= 8.8:
                c = BACK_PAPER_D
            else:
                c = BACK_PAPER if (x + y) % 4 else BACK_PAPER_D
            px[x, y] = (c[0], c[1], c[2], 255)
        if 9 < d <= 10.6 and y <= 14:
            px[x, y] = (110, 92, 62, 255)

# ---- 3) 顶部月份条（深红褐，含「冬月」）----
BAND_Y0, BAND_Y1 = 6, 22
for y in range(BAND_Y0, BAND_Y1):
    for x in range(X0 + 1, X1 - 1):
        if y >= bottom_y(x) or in_dogear_cut(x, y):
            continue
        if y == BAND_Y1 - 1:
            c = BAND_RED_D
        elif y == BAND_Y0:
            c = BAND_RED_L
        else:
            c = BAND_RED
        n = rng.randint(-4, 4)
        c = (clamp(c[0] + n), clamp(c[1] + n), clamp(c[2] + n))
        # 右上卷角压到的三角区域不画月份条
        if not (x >= 44 and (x - 44) + (y - 4) >= 4 and y <= 15):
            px[x, y] = (c[0], c[1], c[2], 255)

# 「冬月」用系统黑体 14px 位图化（阈值出硬边，保持像素感）
glyph_font = None
for fp in (r"C:\Windows\Fonts\simhei.ttf", r"C:\Windows\Fonts\Deng.ttf", r"C:\Windows\Fonts\msyh.ttc"):
    if os.path.exists(fp):
        try:
            glyph_font = ImageFont.truetype(fp, 14)
            break
        except Exception:
            glyph_font = None
text_im = Image.new("L", (44, 20), 0)
td = ImageDraw.Draw(text_im)
td.text((2, 1), "冬月", font=glyph_font, fill=255)
tb = text_im.point(lambda v: 255 if v >= 120 else 0)
tb = tb.crop(tb.getbbox())                     # 只取字迹范围（约 24×12）
tw, th = tb.size
tx0 = (X0 + X1) // 2 - tw // 2
ty0 = BAND_Y0 + (BAND_Y1 - 1 - BAND_Y0 - th) // 2 + 1
tpx = tb.load()
for yy in range(th):
    for xx in range(tw):
        if tpx[xx, yy] > 0:
            c = CREAM if (xx + yy) % 5 else (224, 208, 164)
            px[tx0 + xx, ty0 + yy] = (c[0], c[1], c[2], 255)

# ---- 4) 日期格：7 列 × 5 行，1..30；第 3 日红圈 ----
GRID_X0 = 4
CELL_W = 7
GRID_Y0 = 27
ROW_H = 12


def cell_xy(day):
    idx = day - 1
    r, c = idx // 7, idx % 7
    return GRID_X0 + c * CELL_W, GRID_Y0 + r * ROW_H


def draw_digit(pat, x, y, col):
    for dy, row in enumerate(pat):
        for dx, v in enumerate(row):
            if v == "#":
                n = rng.randint(-2, 2)
                cc = (clamp(col[0] + n), clamp(col[1] + n), clamp(col[2] + n))
                if 0 <= x + dx < W and 0 <= y + dy < H and px[x + dx, y + dy][3] > 0:
                    px[x + dx, y + dy] = (cc[0], cc[1], cc[2], 255)


# 先画红圈（手绘感：半径随角度轻微起伏，紧贴 3 号数字不压邻格）
cx0, cy0 = GRID_X0 + 2 * CELL_W + 3.5, GRID_Y0 + 2.5
for y in range(int(cy0 - 8), int(cy0 + 9)):
    for x in range(int(cx0 - 8), int(cx0 + 9)):
        if not (0 <= x < W and 0 <= y < H) or px[x, y][3] == 0:
            continue
        dx, dy = x - cx0, y - cy0
        ang = math.atan2(dy, dx)
        r = math.sqrt((dx / 5.0) ** 2 + (dy / 4.7) ** 2)
        wob = 0.07 * math.sin(3 * ang + 0.8) + 0.04 * math.sin(5 * ang)
        if 0.76 + wob <= r <= 0.99 + wob:
            px[x, y] = (INK_RED[0], INK_RED[1], INK_RED[2], 255)

# 再画日期数字（盖在圈线上保持可读）
for day in range(1, 31):
    cx, cy = cell_xy(day)
    s = str(day)
    if len(s) == 1:
        pat = DIGITS[s]
        draw_digit(pat, cx + (CELL_W - len(pat[0])) // 2, cy, INK)
    else:
        pt = NARROW_1 if s[0] == "1" else DIGITS[s[0]]
        po = DIGITS[s[1]]
        wt = len(pt[0])
        draw_digit(pt, cx, cy, INK)
        draw_digit(po, cx + wt + (1 if wt < 3 else 0), cy, INK)

# 行间极淡虚线（像旧日历的格子）
for r in range(1, 5):
    yy = GRID_Y0 + r * ROW_H - 2
    for x in range(GRID_X0, 52):
        if 0 <= yy < H and px[x, yy][3] > 0 and (x % 3 != 0) and rng.random() < 0.7:
            c = px[x, yy]
            px[x, yy] = (clamp(c[0] * 0.91), clamp(c[1] * 0.90), clamp(c[2] * 0.87), 255)

# 3 日数字略压重（视觉重心落在被圈住的那天）
cx3, cy3 = cell_xy(3)
for yy in range(cy3, cy3 + 5):
    for xx in range(cx3 + 2, cx3 + 5):
        c = px[xx, yy]
        if c[3] > 0 and c[0] < 130 and c[1] < 110:   # 墨色数字像素
            px[xx, yy] = (62, 46, 38, 255)

# ---- 5) 顶部挂钉（钉帽 + 钉脚，压住纸页上缘）----
for y in range(0, 3):
    for x in range(27, 30):
        px[x, y] = (NAIL[0], NAIL[1], NAIL[2], 255)
px[27, 0] = (NAIL_HI[0], NAIL_HI[1], NAIL_HI[2], 255)
px[29, 2] = (NAIL_SH[0], NAIL_SH[1], NAIL_SH[2], 255)
for y in range(3, 6):
    px[28, y] = (NAIL_SH[0], NAIL_SH[1], NAIL_SH[2], 255)
px[27, 3] = (NAIL[0], NAIL[1], NAIL[2], 255)
px[29, 3] = (NAIL[0], NAIL[1], NAIL[2], 255)

im.save(OUT_PATH)
print("saved", OUT_PATH, im.size)

# 预览：贴到 f1 右墙中部平均色底上放大 6×
try:
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    pv = Image.new("RGBA", (W + 8, H + 8), (120, 132, 106, 255))
    pv.alpha_composite(im, (4, 4))
    pv.resize((pv.size[0] * 6, pv.size[1] * 6), Image.NEAREST).save(os.path.join(PREVIEW_DIR, "calendar_new_x6.png"))
    print("preview ok")
except Exception as e:
    print("preview skipped:", e)
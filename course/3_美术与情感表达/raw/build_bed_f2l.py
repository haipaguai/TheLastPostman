# -*- coding: utf-8 -*-
"""F2L（二楼左间·大姐房）木床道具贴图构建脚本。

剧情：半边床板空着落薄灰，仅剩一床旧被子（另一床像是被人抱走了）。
画风对齐 house_room_f2l.png：低饱和木褐 / 米黄 / 橄榄灰绿，明显像素颗粒，
右侧窗光、右亮左暗；床下带接地暗影与接触阴影，无清晰描边、无矢量感。

输出：
- 正式贴图：game/assets/art/props/abandoned_house/bed_f2l.png（RGBA 透明底，150×92）
- 预览合成：scratch 目录（不进仓库），床贴到 f2l 背景副本上目检融合。

在 raw 目录执行：python build_bed_f2l.py
"""
import os
import math
import random
from PIL import Image, ImageDraw

RAW_DIR = os.path.dirname(os.path.abspath(__file__))
ART_DIR = r"E:\a code\Android_Project_Develop\game\assets\art"
BG_PATH = os.path.join(ART_DIR, "bg", "house_room_f2l.png")
OUT_PATH = os.path.join(ART_DIR, "props", "abandoned_house", "bed_f2l.png")

SCRATCH = r"C:\Users\HaiPaGuai\AppData\Local\Doubao\User Data\Default\.doubao\agent_mode\workspace" \
          r"\.sessions\38461137993224194\agents\o_000bmlCc6Wj\scratch\f2l_bed"

W, H = 150, 92
rng = random.Random(20261220)

# ---- 配色（取自 f2l 背景：木地板 / 旧木框 / 橄榄灰绿被面） ----
WOOD_DARK = (62, 48, 36)
WOOD_MID = (96, 76, 55)
WOOD_LIGHT = (128, 104, 74)
WOOD_EDGE = (44, 35, 27)
BOARD_DUST = (152, 141, 112)
BOARD_GAP = (100, 90, 70)
MATTE_LIGHT = (172, 162, 132)
BLANK_BASE = (116, 120, 92)
BLANK_SHADOW = (80, 84, 62)
BLANK_LIGHT = (150, 154, 120)
BLANK_HEM = (66, 69, 52)
SHADOW_COL = (44, 37, 30)

# 床体透视梯形：后缘（靠墙）窄而高，前缘（靠观众）宽而低
BACK_Y, FRONT_Y = 30, 72
BACK_L, BACK_R = 42, 108
FRONT_L, FRONT_R = 16, 134


def shade(c, f):
    return tuple(max(0, min(255, round(ch * f))) for ch in c)


def row_x(y):
    t = (y - BACK_Y) / (FRONT_Y - BACK_Y)
    return BACK_L + (FRONT_L - BACK_L) * t, BACK_R + (FRONT_R - BACK_R) * t


def build() -> Image.Image:
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    # 1) 接地暗影（整床外扩一圈，两级透明度做软边）
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.polygon([(8, 64), (142, 64), (148, 84), (2, 84)], fill=SHADOW_COL + (110,))
    sd.polygon([(12, 68), (138, 68), (142, 80), (6, 80)], fill=SHADOW_COL + (90,))
    im = Image.alpha_composite(im, shadow)
    px = im.load()

    # 2) 两侧床帮（外侧面，中暗木；上沿高光、底边暗线）
    for y in range(BACK_Y, FRONT_Y + 1):
        lx, rx = row_x(y)
        for x in range(round(lx) - 5, round(lx) + 1):
            px[x, y] = WOOD_DARK + (255,)
        for x in range(round(rx) - 1, round(rx) + 5):
            px[x, y] = WOOD_DARK + (255,)
        px[round(lx), y] = shade(WOOD_MID, 1.12) + (255,)
        px[round(rx), y] = shade(WOOD_MID, 1.12) + (255,)

    # 3) 床尾横档（前脸可见）
    fd = ImageDraw.Draw(im)
    fd.polygon([(FRONT_L, FRONT_Y - 2), (FRONT_R, FRONT_Y - 2),
                (FRONT_R + 3, 83), (FRONT_L - 3, 83)], fill=WOOD_MID + (255,))
    for x in (FRONT_L + 36, FRONT_L + 72):
        fd.line([(x, FRONT_Y), (x, 82)], fill=WOOD_EDGE + (255,))
    fd.line([(FRONT_L - 3, 82), (FRONT_R + 3, 82)], fill=WOOD_EDGE + (255,))
    fd.line([(FRONT_L, FRONT_Y - 2), (FRONT_R, FRONT_Y - 2)], fill=WOOD_LIGHT + (255,))

    # 4) 床头板：两立柱 + 中间木板（浅木色，露出床垫上方）+ 帽沿 + 柱头
    fd.rectangle([36, 4, 47, BACK_Y], fill=WOOD_MID + (255,))
    fd.rectangle([103, 4, 114, BACK_Y], fill=WOOD_MID + (255,))
    fd.rectangle([47, 10, 103, BACK_Y], fill=WOOD_MID + (255,))
    for x in range(56, 102, 12):
        fd.line([(x, 13), (x, BACK_Y - 1)], fill=WOOD_EDGE + (255,))
    # 板面上部弱光带（墙窗反照）
    for x in range(49, 102):
        px[x, 12] = shade(WOOD_LIGHT, 1.02) + (255,)
    # 帽沿（亮木外挑）
    fd.rectangle([33, 2, 50, 7], fill=WOOD_LIGHT + (255,))
    fd.rectangle([100, 2, 117, 7], fill=WOOD_LIGHT + (255,))
    # 柱头圆球
    for cx in (41, 108):
        fd.rectangle([cx - 3, -1, cx + 3, 4], fill=WOOD_MID + (255,))
        fd.point((cx - 1, 0), fill=WOOD_LIGHT + (255,))

    # 5) 床面：左半空床板（落灰），右半旧被子（厚、有褶皱体积）
    for y in range(BACK_Y, FRONT_Y + 1):
        lx, rx = row_x(y)
        lxi, rxi = round(lx), round(rx)
        cx = (lxi + rxi) // 2
        t = (y - BACK_Y) / (FRONT_Y - BACK_Y)
        for x in range(lxi, rxi + 1):
            side = (x - lxi) / max(1, rxi - lxi)
            light = 1.0 + 0.14 * (side - 0.35)
            if x < cx:
                plank = (x - lxi) % 16
                base = BOARD_DUST if plank > 2 else BOARD_GAP
                c = shade(base, light * rng.uniform(0.94, 1.06))
            else:
                # 被子褶皱：两条纵向软棱 + 一道折痕暗沟 + 进深方向缓起伏
                u = (x - cx) / max(1, rxi - cx)
                ridge1 = math.exp(-((u - 0.30) ** 2) / 0.018)
                ridge2 = math.exp(-((u - 0.74) ** 2) / 0.022)
                crease = math.exp(-((u - 0.52) ** 2) / 0.012)
                f = 1.0 + 0.12 * ridge1 + 0.10 * ridge2 - 0.15 * crease
                f *= 1 + 0.06 * math.sin(t * 5.0)
                c = shade(BLANK_BASE, f * light)
                if ridge1 > 0.6 or ridge2 > 0.6:
                    c = shade(BLANK_LIGHT, light)
                elif crease > 0.6:
                    c = shade(BLANK_SHADOW, light)
            px[x, y] = c + (255,)

    # 6) 被子左缘：卷起的厚被边（浅亮圆角带）
    for y in range(BACK_Y + 2, FRONT_Y - 2):
        lx, rx = row_x(y)
        cx = (round(lx) + round(rx)) // 2
        px[cx, y] = MATTE_LIGHT + (255,)
        px[cx + 1, y] = shade(BLANK_LIGHT, 1.02) + (255,)

    # 被子右垂边：搭在右床帮外侧面，带下摆折边
    for y in range(BACK_Y + 2, FRONT_Y - 2):
        lx, rx = row_x(y)
        rxo = round(rx)
        for x in range(rxo - 1, rxo + 5):
            px[x, y] = shade(BLANK_BASE, 0.92) + (255,)
        px[rxo + 4, y] = BLANK_HEM + (255,)

    # 床垫侧边薄边（床帮与床面之间的浅色沿条）
    for y in range(BACK_Y, FRONT_Y + 1):
        lx, rx = row_x(y)
        lxi, rxi = round(lx), round(rx)
        px[lxi + 1, y] = MATTE_LIGHT + (255,)
        px[rxi - 1, y] = shade(MATTE_LIGHT, 0.95) + (255,)

    # 被子前缘：卷起的厚被边（圆角折边）
    for y in (FRONT_Y - 2, FRONT_Y - 1):
        lx, rx = row_x(y)
        cx = (round(lx) + round(rx)) // 2
        for x in range(cx, round(rx)):
            px[x, y] = shade(BLANK_HEM, 1.05) + (255,)
    px[cx, FRONT_Y - 2] = BLANK_HEM + (255,)

    # 7) 空床板上零星落灰
    for _ in range(42):
        y = rng.randint(BACK_Y + 2, FRONT_Y - 3)
        lx, rx = row_x(y)
        x = rng.randint(round(lx), round((lx + rx) / 2))
        px[x, y] = shade(BOARD_DUST, rng.uniform(1.05, 1.18)) + (255,)

    # 8) 像素颗粒：每像素轻微抖动，消除平滑矢量感
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            if a > 0:
                px[x, y] = (shade((r, g, b), rng.uniform(0.93, 1.07)) + (255,))

    return im


def preview(bed: Image.Image, center=(380, 252)) -> str:
    os.makedirs(SCRATCH, exist_ok=True)
    bg = Image.open(BG_PATH).convert("RGBA")
    top_left = (center[0] - W // 2, center[1] - H // 2)
    bg.alpha_composite(bed, top_left)
    out = os.path.join(SCRATCH, "preview_f2l_bed.png")
    bg.convert("RGB").save(out, format="PNG")
    return out


def main() -> None:
    bed = build()
    assert bed.size == (W, H) and bed.mode == "RGBA"
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    bed.save(OUT_PATH, format="PNG")
    pv = preview(bed)
    print("bed_f2l done ->", OUT_PATH, bed.size)
    print("preview ->", pv)


if __name__ == "__main__":
    main()

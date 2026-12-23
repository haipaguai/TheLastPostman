# -*- coding: utf-8 -*-
"""序章 OldPostOffice 旧邮局背景后处理：raw -> 640x360 24bpp RGB 不透明 PNG。

流程：
1. raw 原图居中裁 16:9，NEAREST 缩放 640x360（保留 AI 出图的上墙/老窗/公告板）。
2. 墙脚对齐 y=288：y<288 为墙，y>=288 为地板；墙下半段程序化补成连续旧木板墙。
3. 程序化重绘走道带 y∈[286,324]：上下深色压条边线 + 略亮木板纹，全宽贯通；
   走道外侧地面压暗。
4. 左右门边只留暗墙凹影（不画门扇）；柜台一带背景压成素净墙脚/地面。

不运行 --import、不做 git、不改其它文件。
"""
import os
import random
from PIL import Image, ImageDraw

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"

W, H = 640, 360
WALL_SPLIT = 288          # 墙/地板分界线（踢脚线/墙脚）
ROAD_TOP, ROAD_BOT = 286, 324   # 走道带闭区间，共 39px，中线约 y=305
ROAD_EDGE = 2             # 上下深色边线厚度

random.seed(20261218)


def load_base():
    """读取 raw，居中裁 16:9，最近邻缩放 640x360 RGB。"""
    im = Image.open(os.path.join(RAW, "old_post_office_bg_raw.png")).convert("RGB")
    w, h = im.size
    target = 16 / 9
    if w / h > target:
        nw = int(h * target)
        x0 = (w - nw) // 2
        im = im.crop((x0, 0, x0 + nw, h))
    else:
        nh = int(w / target)
        y0 = (h - nh) // 2
        im = im.crop((0, y0, w, y0 + nh))
    return im.convert("RGB").resize((W, H), Image.NEAREST)


def shade(c, d):
    return tuple(max(0, min(255, v + d)) for v in c)


# ---------- 调色板（低饱和：灰绿 / 暗棕 / 雾蓝 / 旧纸黄） ----------
# 墙色从 AI 出图上半段采样；地板/走道用低饱和暗棕系程序化铺设。
FLOOR_OUT_BASE = (58, 52, 46)
FLOOR_OUT_SEAM = (43, 37, 33)

ROAD_BASE = (118, 94, 72)
ROAD_SEAM = (88, 70, 54)
ROAD_EDGE_C = (52, 40, 32)

BASEBOARD_C = (84, 66, 54)
BASEBOARD_HI = (102, 82, 66)


def main():
    base = load_base()
    px = base.load()

    # ---------- 1) 墙下半段（y 186..287）按 AI 上墙每列底色延续 ----------
    WALL_KEEP = 185          # 此 y 以上保留 AI 出图
    WALL_BLEND = 188         # 短过渡带结束行

    # 采样 AI 保留区每列平均色（y170..185，窗台下素墙），把竖板明暗顺势向下延续
    col_avg = []
    for x in range(W):
        rs = gs = bs = n = 0
        for y in range(170, 186):
            r, g, b = px[x, y]
            rs += r; gs += g; bs += b; n += 1
        col_avg.append((rs // n, gs // n, bs // n))

    for y in range(WALL_KEEP + 1, WALL_SPLIT):
        for x in range(W):
            base_c = col_avg[x]
            n = random.randint(-4, 4)
            c = shade(base_c, n)
            if y <= WALL_BLEND:
                t = (y - WALL_KEEP) / (WALL_BLEND - WALL_KEEP)
                old = px[x, y]
                c = tuple(int(old[i] * (1 - t) + c[i] * t) for i in range(3))
            px[x, y] = c

    # ---------- 2) 踢脚线 y 280..287 ----------
    for y in range(280, WALL_SPLIT):
        for x in range(W):
            if y == 280:
                px[x, y] = BASEBOARD_HI
            else:
                px[x, y] = BASEBOARD_C

    # ---------- 3) 地板层：y 288..359 全部重铺 ----------
    # 先铺走道外侧暗地板
    for y in range(WALL_SPLIT, H):
        for x in range(W):
            # 横向板缝：每 11px 一条
            seam = (y - WALL_SPLIT) % 11
            n = random.randint(-4, 4)
            if seam == 0:
                c = FLOOR_OUT_SEAM
            elif seam == 1:
                c = shade(FLOOR_OUT_BASE, 6)
            else:
                c = shade(FLOOR_OUT_BASE, n)
            # 越靠前景越暗
            if y >= 340:
                c = shade(c, -8)
            px[x, y] = c

    # ---------- 4) 走道带 y 286..324 ----------
    # 上边线 286..287；下边线 322..323；内部 288..321 亮木板；324 过渡
    for y in range(ROAD_TOP, ROAD_BOT + 1):
        for x in range(W):
            if y <= ROAD_TOP + ROAD_EDGE - 1:
                c = ROAD_EDGE_C                                   # 上压条
            elif y >= ROAD_BOT - ROAD_EDGE:
                c = ROAD_EDGE_C                                   # 下压条
            else:
                # 走道木板：横向板缝每 12px，木纹细条
                seam = (y - ROAD_TOP) % 12
                n = random.randint(-5, 5)
                if seam == 0:
                    c = ROAD_SEAM
                elif seam in (1, 2):
                    c = shade(ROAD_BASE, 8)
                else:
                    c = shade(ROAD_BASE, n)
                if y >= 320:
                    c = shade(c, -6)
            px[x, y] = c

    # 走道边线做左右贯通的实心横线（覆盖纹理噪点，保证边线连续）
    d = ImageDraw.Draw(base)
    for y in list(range(ROAD_TOP, ROAD_TOP + ROAD_EDGE)) + \
             list(range(ROAD_BOT - ROAD_EDGE + 1, ROAD_BOT + 1)):
        d.line((0, y, W - 1, y), fill=ROAD_EDGE_C)

    # ---------- 5) 左右门边暗墙凹影（只画暗影，不画门扇；横向羽化、淡化） ----------
    for (x0, x1) in ((32, 64), (576, 608)):
        for y in range(228, WALL_SPLIT):
            for x in range(x0, x1 + 1):
                edge = min(x - x0, x1 - x, 5)
                a = 0.6 if edge >= 5 else edge / 5
                old = px[x, y]
                px[x, y] = tuple(max(0, int(v - 12 * a)) for v in old)

    # 柜台一带背景（x 220..450, y 246..296）轻压暗成素净墙脚/地面，边缘羽化，不画柜台本体
    for y in range(246, 297):
        for x in range(220, 451):
            edge = min(x - 220, 450 - x, 8)
            a = 0.5 if edge >= 8 else edge / 8
            old = px[x, y]
            px[x, y] = tuple(max(0, int(v - 8 * a)) for v in old)

    # ---------- 6) 保存：24bpp RGB 不透明 ----------
    out = os.path.join(ART, "bg", "old_post_office_bg.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    base.convert("RGB").save(out, "PNG", bits=8)
    print("saved:", out, base.size)


if __name__ == "__main__":
    main()

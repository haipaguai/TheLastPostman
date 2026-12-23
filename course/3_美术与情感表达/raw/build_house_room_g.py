# -*- coding: utf-8 -*-
"""房间 G（三楼最里间）背景重做（640×360，RGB 不透明 PNG）。

以 house_room_g_raw.png 为底重绘：
1) 抹除 raw 左墙烘焙的旧门扇与旧门套，重画「木门框 + 干净深暗凹龛」，背景不含门扇；
2) 保留 raw 全部内景主体与光影：右墙大窗 + 双侧束起的青绿窗帘、扶手椅（搭绿毯）、
   五斗柜（花瓶插花 + 书）、墙上挂画、墙上挂纸、藤篮、剥落墙纸与破斑、木地板、冷青窗光；
3) 补丁墙面用右侧干净墙面窄捐赠带镜像克隆 + 大块柔和斑驳 + 颗粒噪点，三边羽化衔接，
   无克隆条纹 / 矩形硬边 / 色块跳变。

本房间门（door_room_3f_out，回 F 房）：
  贴图 door_room_c.png，门扇主体 bbox=(3,3)-(30,60)，27×57，画布中心 (16,32)。
  背景门洞矩形 rect（640×360 坐标，右/下开区间）：[50, 178, 110, 310]，
  宽 60、高 132；集成方按 sx=60/27、sy=132/57 反算贴图 transform。

自包含、可重复运行：仅依赖 Pillow，不使用 Seedream 素材；在 raw 目录执行
`python build_house_room_g.py` 即可重新生成，输出与交付 PNG 逐像素一致。
"""
from PIL import Image, ImageDraw, ImageFilter
import os
import random
import math

RAW_DIR = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
BG_DIR = r"E:\a code\Android_Project_Develop\game\assets\art\bg"
RAW_PATH = os.path.join(RAW_DIR, "house_room_g_raw.png")
OUT_PATH = os.path.join(BG_DIR, "house_room_g.png")

W, H = 640, 360

# ---- 交付门数据 ----
DOORS = [
    {"id": "door_room_3f_out", "texture": "door_room_c.png", "rect": [50, 178, 110, 310]},
]

# 门洞矩形（右下开区间）
L, T, R, B = 50, 178, 110, 310
FRAME_W = 7

# 旧门洞（旧门框 / 旧门扇）擦除范围
OLD = (30, 38, 128, 317)
# 右侧干净墙面窄捐赠带（≈一个纹样周期，避开椅背阴影）
DX0, DX1, DY0, DY1 = 132, 144, 55, 260
# 左侧干净墙面捐赠列
LX0, LX1 = 3, 33

# 门框配色（采样自 raw G 旧门框，灰褐旧木）
FRAME_LIT = (71, 68, 65)
FRAME_SHADOW = (46, 44, 46)
FRAME_LINTEL = (64, 60, 58)
FRAME_DARK = (36, 34, 36)
FRAME_HI = (76, 77, 75)
OPEN_TOP = (20, 22, 26)
OPEN_BOT = (30, 33, 36)

# 固定随机种子，保证重跑输出一致
rng = random.Random(435)


def median(seq):
    s = sorted(seq)
    return s[len(s) // 2]


def reflect(i, n):
    if n <= 0:
        return 0
    m = 2 * n
    i = i % m
    return i if i < n else m - i


def neighbor_base(px, y, x):
    """按水平位置插值左右邻墙中位色（剔除暗物件像素）。"""
    lcols = [px[xx, y] for xx in range(LX0, LX1)]
    rcols = [px[xx, y] for xx in range(121, 129)]
    lm = tuple(median([c[i] for c in lcols]) for i in range(3))
    rm = tuple(median([c[i] for c in rcols]) for i in range(3))
    f = max(0.0, min(1.0, (x - 32) / 92.0))
    return tuple(round(lm[i] * (1 - f) + rm[i] * f) for i in range(3))


def patch_wallpaper(im, raw):
    """擦除旧门洞，补回与邻墙衔接的墙纸墙面（斑驳 + 颗粒 + 羽化）。"""
    px = im.load()
    x0, y0, x1, y1 = OLD
    dw = DX1 - DX0
    dh = DY1 - DY0

    donor_img = raw.crop((DX0, DY0, DX1, DY1)).filter(ImageFilter.GaussianBlur(0.7))
    dpx = donor_img.load()

    def donor(x, y):
        p = min(reflect(x - DX0, dw), dw - 1)
        q = min(reflect(y - DY0, dh), dh - 1)
        return dpx[p, q]

    buf = [[None] * W for _ in range(H)]

    for y in range(y0, y1):
        for x in range(x0, x1):
            if y >= B:
                # 门槛以下：深色地板（取邻侧地板行纹理，避免镜像棋盘格）
                fr, fg, fb = px[x, 322]
                pl = 1 if (y - B) % 6 == 0 else 0
                buf[y][x] = tuple(
                    max(0, min(255, round(ch * (1 - pl * 0.18)) + rng.randint(-5, 5)))
                    for ch in (fr, fg, fb))
                continue
            base = neighbor_base(px, y, x)
            dr, dg, db = donor(x, y)
            r = round(base[0] * 0.35 + dr * 0.65)
            g = round(base[1] * 0.35 + dg * 0.65)
            b = round(base[2] * 0.35 + db * 0.65)
            buf[y][x] = [r, g, b]

    # 大块柔和斑驳（低 alpha 灰 / 橄榄 / 鼠尾草绿），打破均匀感
    mottles = []
    for _ in range(12):
        mx = rng.randint(x0 + 6, x1 - 6)
        my = rng.randint(y0 + 6, B - 6)
        mr = rng.randint(8, 18)
        mc = rng.choice([(86, 92, 80), (100, 104, 92), (76, 84, 78),
                         (108, 106, 94), (88, 96, 92)])
        mottles.append((mx, my, mr, mc))
    for y in range(y0, min(B, y1)):
        for x in range(x0, x1):
            c = buf[y][x]
            for mx, my, mr, mc in mottles:
                d = math.hypot(x - mx, y - my)
                if d < mr:
                    a = 0.16 * (1 - d / mr)
                    c = [round(c[i] * (1 - a) + mc[i] * a) for i in range(3)]
            buf[y][x] = c

    # 颗粒噪点（贴近邻墙颗粒）
    for y in range(y0, y1):
        for x in range(x0, x1):
            if buf[y][x] is None:
                continue
            buf[y][x] = tuple(
                max(0, min(255, ch + rng.randint(-7, 7))) for ch in buf[y][x])

    for y in range(y0, y1):
        for x in range(x0, x1):
            if buf[y][x] is not None:
                px[x, y] = buf[y][x]

    # 上 / 左 / 右三边 9px 羽化到邻墙
    def blend(a, b, w):
        return tuple(round(a[i] * w + b[i] * (1 - w)) for i in range(3))

    ew = (0.24, 0.36, 0.48, 0.60, 0.71, 0.81, 0.88, 0.93, 0.96, 0.98, 0.99, 0.995)
    for y in range(y0, B):
        for k, w in enumerate(ew):
            px[x0 + k, y] = blend(px[x0 + k, y], px[x0 - 1, y], w)
            px[x1 - 1 - k, y] = blend(px[x1 - 1 - k, y], px[x1, y], w)
    for x in range(x0, x1):
        for k, w in enumerate(ew):
            px[x, y0 + k] = blend(px[x, y0 + k], px[x, y0 - 1], w)


def draw_door(im):
    """画木门框 + 门洞暗部凹龛；不含任何门扇细节。"""
    d = ImageDraw.Draw(im)
    px = im.load()

    # 门洞暗部：上深下略亮的干净凹龛
    for y in range(T, B):
        f = (y - T) / (B - T)
        base = tuple(round(OPEN_TOP[i] + (OPEN_BOT[i] - OPEN_TOP[i]) * f) for i in range(3))
        for x in range(L, R):
            edge = (x - L) / max(1, R - L - 1)
            shade = 1.10 - 0.22 * edge
            px[x, y] = tuple(max(0, min(255, round(base[i] * shade))) for i in range(3))

    # 左右门套 + 门楣（外扩 7px）
    d.rectangle([L - FRAME_W, T - FRAME_W, L - 1, B - 1], fill=FRAME_LIT)
    d.rectangle([R, T - FRAME_W, R + FRAME_W - 1, B - 1], fill=FRAME_SHADOW)
    d.rectangle([L - FRAME_W, T - FRAME_W, R + FRAME_W - 1, T - 1], fill=FRAME_LINTEL)

    # 内侧阴影线 + 门楣上沿高光
    d.line([L, T, L, B - 1], fill=FRAME_DARK)
    d.line([R - 1, T, R - 1, B - 1], fill=FRAME_DARK)
    d.line([L, T - 1, R - 1, T - 1], fill=FRAME_DARK)
    d.line([L - FRAME_W, T - FRAME_W, R + FRAME_W - 1, T - FRAME_W], fill=FRAME_HI)

    # 木纹竖向细条（低幅度像素颗粒）
    for x in range(L - FRAME_W, L):
        if rng.random() < 0.5:
            col = tuple(max(0, min(255, ch + rng.randint(-10, 8))) for ch in FRAME_LIT)
            d.line([x, T - FRAME_W, x, B - 1], fill=col)
    for x in range(R, R + FRAME_W):
        if rng.random() < 0.5:
            col = tuple(max(0, min(255, ch + rng.randint(-8, 8))) for ch in FRAME_SHADOW)
            d.line([x, T - FRAME_W, x, B - 1], fill=col)


def main():
    raw = Image.open(RAW_PATH).convert("RGB")
    im = raw.copy()
    patch_wallpaper(im, raw)
    draw_door(im)
    im.save(OUT_PATH, format="PNG")
    print("room_g done ->", OUT_PATH)


if __name__ == "__main__":
    main()

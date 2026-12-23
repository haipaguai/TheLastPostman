# -*- coding: utf-8 -*-
"""
森林关两段背景全景构建脚本
================================
输入:
  forest_pano_raw.png  —— AI 生成的 32:9 超宽森林全景原图(2896×814, 未后处理)
输出:
  forest_pano_1280.png —— 对齐后 1280×360 全景(24bpp RGB, 不透明)
  game/assets/art/bg/forest_seg_a_bg.png —— 切片 A: 全景 x 0..639 (640×360)
  game/assets/art/bg/forest_seg_b_bg.png —— 切片 B: 全景 x 640..1279 (640×360)

处理流程:
  1. 中心裁剪到 32:9(1280:360) 比例
  2. NEAREST 缩放到 1280×360(硬像素, 无重采样模糊)
  3. 重绘路带上部残留 AI 棕色土带为开阔草地(y254..291)
  4. 程序化重绘贯穿全宽的土路带 y∈[292,336](顶/底 1px 压边 + 1px 压实行,
     压实土路纹理: 纵向明暗渐变 + 横向轮辙 + 零散脚印/碎石)
  5. 接缝两侧路带列轻度横向平滑, 保证 A 右列与 B 左列近似
  6. B 段小屋背后衬底(全景 x1058..1222, y166..290)羽化压暗成低对比灌木雾色
  7. 同一全景精确切片; A 右列与 B 左列本就是相邻像素, 接缝像素级连续

说明: 本脚本只产出背景成品与 raw/脚本, 不运行 Godot --import, 不做 git 操作,
不改动 scenes/scripts 与其它素材。
"""
import os
import random
from PIL import Image

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"

PANORAMA_W, PANORAMA_H = 1280, 360
ROAD_TOP, ROAD_BOT = 292, 336          # 土路带闭区间 [292,336], 高 45px
SEG_W = 640

# ---- 土路配色(低饱和, 暗棕 / 旧纸黄) ----
EDGE_TOP   = (70, 55, 42)   # 顶边压边(深棕)
EDGE_BOT   = (64, 51, 39)   # 底边压边(深棕)
PRESS_TOP  = (94, 75, 54)    # 顶缘压实行
PRESS_BOT  = (88, 70, 51)    # 底缘压实行
DIRT_LIGHT = (140, 115, 80)  # 路面亮部
DIRT_BASE  = (118, 95, 64)   # 路面基础
DIRT_DARK  = (98, 78, 55)    # 路面暗部
RUT        = (86, 68, 50)     # 轮辙
GRAVEL     = (126, 108, 80)   # 碎石颗粒(贴近路面基础色)


def mix(a, b, t):
    return tuple(round(a[i] * (1 - t) + b[i] * t) for i in range(3))


def shade(c, d):
    return tuple(max(0, min(255, round(v + d))) for v in c)


def center_crop_ratio(im, ratio):
    """中心裁剪到目标宽高比 ratio = w/h。"""
    w, h = im.size
    cur = w / h
    if cur > ratio:
        nw = int(round(h * ratio))
        x0 = (w - nw) // 2
        im = im.crop((x0, 0, x0 + nw, h))
    elif cur < ratio:
        nh = int(round(w / ratio))
        y0 = (h - nh) // 2
        im = im.crop((0, y0, w, y0 + nh))
    return im


def draw_road(canvas):
    """在全景上程序化铺 y292..336 的水平土路带, 全宽同一材质/宽度/边线。"""
    px = canvas.load()
    rng = random.Random(20261218)
    w = PANORAMA_W
    top, bot = ROAD_TOP, ROAD_BOT

    # 1) 路面主体: 纵向渐变(上亮下暗) + 像素级轻微噪点
    for y in range(top, bot + 1):
        t = (y - top) / (bot - top)
        for x in range(w):
            if y == top:
                c = EDGE_TOP
            elif y == top + 1:
                c = PRESS_TOP
            elif y == bot - 1:
                c = PRESS_BOT
            elif y == bot:
                c = EDGE_BOT
            else:
                c = mix(DIRT_LIGHT, DIRT_DARK, t)
                c = shade(c, round(rng.uniform(-4, 4)))
            px[x, y] = c

    # 2) 横向轮辙: 几条断裂的浅暗槽(贯穿感, 非连续硬线)
    for ry in (299, 307, 315, 323, 330):
        x = 0
        while x < w:
            run = rng.randint(24, 72)
            if rng.random() < 0.7:
                for xx in range(x, min(x + run, w)):
                    px[xx, ry] = shade(px[xx, ry], -8)
            x += run + rng.randint(10, 26)

    # 3) 零散脚印 / 踩踏斑块(两条磨损带内)
    for _ in range(150):
        fx = rng.randint(0, w - 3)
        fy = rng.randint(300, 332)
        fw = rng.choice((2, 3))
        fh = rng.choice((2, 3))
        for yy in range(fy, fy + fh):
            for xx in range(fx, fx + fw):
                px[xx, yy] = shade(px[xx, yy], -rng.randint(5, 10))

    # 4) 碎石 / 亮土颗粒(2px 小簇, 贴近基础色)
    for _ in range(180):
        gx = rng.randint(0, w - 2)
        gy = rng.randint(top + 2, bot - 2)
        c = GRAVEL if rng.random() < 0.5 else DIRT_LIGHT
        px[gx, gy] = c
        px[gx + 1, gy] = c


def smooth_seam(canvas):
    """接缝两侧路带内部列轻度横向平滑(两轮), 消除孤立亮/暗尖峰,
    保证 A 右列(x639)与 B 左列(x640)近似; 不改动顶/底边压边行。"""
    px = canvas.load()
    for _ in range(2):
        for y in range(ROAD_TOP + 2, ROAD_BOT - 1):
            for x in (SEG_W - 1, SEG_W):
                c = px[x, y]
                l = px[x - 1, y]
                r = px[x + 1, y]
                px[x, y] = tuple(round((c[i] + l[i] + r[i]) / 3) for i in range(3))


def repaint_ground(canvas):
    """重绘路带上部残留的 AI 棕色土带/锯齿阴影(y254..291)为开阔草地, 保留原有绿色灌草。"""
    px = canvas.load()
    rng = random.Random(42026)
    # 草地基底: 取上方 y236..256 草地平均色
    rs = gs = bs = n = 0
    for y in range(236, 257):
        for x in range(0, PANORAMA_W, 4):
            r, g, b = px[x, y]
            rs += r; gs += g; bs += b; n += 1
    grass = (rs // n, gs // n, bs // n)
    grass_dark = shade(grass, -18)
    grass_light = shade(grass, 12)

    for y in range(254, ROAD_TOP):
        ramp = min(1.0, (y - 254) / 8)  # 向下过渡权重
        for x in range(PANORAMA_W):
            c = px[x, y]
            green_bush = c[1] >= c[0] + 6  # 明显绿色灌草保留
            if not green_bush:
                base = grass if rng.random() < 0.7 else grass_dark
                if rng.random() < 0.12:
                    base = grass_light
                px[x, y] = mix(c, base, 0.85 * ramp)


def soften_house_backdrop(canvas):
    """B 段小屋背后衬底(全景约 x1060..1220, y170..291)羽化压暗成低对比灌木雾色,
    不画房子本体; 边缘 30px 羽化, 避免生硬矩形块。"""
    px = canvas.load()
    cx, cy = 1140, 228
    hw, hh, feather = 82, 62, 30
    for y in range(160, ROAD_TOP):
        for x in range(1040, 1241):
            mx = max(0.0, min(1.0, (hw - abs(x - cx)) / feather))
            my = max(0.0, min(1.0, (hh - abs(y - cy)) / feather))
            m = mx * my
            if m <= 0:
                continue
            c = px[x, y]
            px[x, y] = shade(mix(c, (96, 108, 96), 0.35 * m), -8 * m)


def main():
    raw_path = os.path.join(RAW, "forest_pano_raw.png")
    im = Image.open(raw_path).convert("RGB")

    # 1+2) 裁 32:9 -> Nearest 缩到 1280×360
    im = center_crop_ratio(im, PANORAMA_W / PANORAMA_H)
    pano = im.resize((PANORAMA_W, PANORAMA_H), Image.NEAREST)

    # 3) 重绘路带上部残留土带为草地
    repaint_ground(pano)

    # 路沿外侧两行: 与 AI 草地柔和过渡, 避免生硬贴边
    px = pano.load()
    for x in range(PANORAMA_W):
        c = px[x, ROAD_TOP - 1]
        px[x, ROAD_TOP - 1] = shade(mix(c, PRESS_TOP, 0.35), 0)
        c = px[x, ROAD_BOT + 1]
        px[x, ROAD_BOT + 1] = shade(mix(c, PRESS_BOT, 0.35), 0)

    # 4) 程序化土路带
    draw_road(pano)

    # 4.5) 接缝路带列轻度平滑, 保证 A/B 相邻列近似
    smooth_seam(pano)

    # 5) 小屋背景衬底羽化压暗
    soften_house_backdrop(pano)

    # 路面下方前景草地轻微压暗, 让路凸显
    for y in range(ROAD_BOT + 2, PANORAMA_H):
        for x in range(PANORAMA_W):
            px[x, y] = shade(px[x, y], -6)

    # 存对齐后全景
    pano_path = os.path.join(RAW, "forest_pano_1280.png")
    pano.save(pano_path, "PNG")

    # 5) 同一全景精确切片
    a = pano.crop((0, 0, SEG_W, PANORAMA_H))
    b = pano.crop((SEG_W, 0, PANORAMA_W, PANORAMA_H))
    a_path = os.path.join(ART, "bg", "forest_seg_a_bg.png")
    b_path = os.path.join(ART, "bg", "forest_seg_b_bg.png")
    a.save(a_path, "PNG")
    b.save(b_path, "PNG")

    print("OK panorama:", pano_path, pano.size, pano.mode)
    print("OK seg A   :", a_path, a.size, a.mode)
    print("OK seg B   :", b_path, b.size, b.mode)
    verify(pano, a, b)


def _lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def verify(pano, a, b):
    """像素校验: 拼回 diff=0; 接缝相邻列色差; 路带亮度高于下方草地。"""
    combo = Image.new("RGB", (PANORAMA_W, PANORAMA_H))
    combo.paste(a, (0, 0))
    combo.paste(b, (SEG_W, 0))
    pp, cp = pano.load(), combo.load()

    diff_px = 0
    for y in range(PANORAMA_H):
        for x in range(PANORAMA_W):
            if pp[x, y] != cp[x, y]:
                diff_px += 1
    print("[校验] 拼回全景差异像素数:", diff_px)

    ax, bx = a.load(), b.load()
    edge_diffs = []
    for y in range(ROAD_TOP, ROAD_BOT + 1):
        ca, cb = ax[SEG_W - 1, y], bx[0, y]
        edge_diffs.append(max(abs(ca[i] - cb[i]) for i in range(3)))
    print("[校验] 接缝路带相邻列 最大通道差: %d, 平均: %.2f" %
          (max(edge_diffs), sum(edge_diffs) / len(edge_diffs)))

    # 路带平均亮度 vs 带外下方草地(y340..358)
    pa = pano.load()
    road_lum = [_lum(pa[x, y]) for y in range(ROAD_TOP, ROAD_BOT + 1)
                for x in range(PANORAMA_W)]
    ground_lum = [_lum(pa[x, y]) for y in range(340, 359)
                  for x in range(PANORAMA_W)]
    print("[校验] 路带平均亮度: %.1f, 下方草地平均亮度: %.1f" %
          (sum(road_lum) / len(road_lum), sum(ground_lum) / len(ground_lum)))

    # 两端路带亮度一致性(A 左端 x0..15, B 右端 x1264..1279)
    def seg_lum(xs):
        vals = [_lum(pa[x, y]) for y in range(ROAD_TOP, ROAD_BOT + 1) for x in xs]
        return sum(vals) / len(vals)
    left = seg_lum(range(0, 16))
    right = seg_lum(range(PANORAMA_W - 16, PANORAMA_W))
    print("[校验] 路带左端平均亮度: %.1f, 右端平均亮度: %.1f, 差: %.1f" %
          (left, right, abs(left - right)))


if __name__ == "__main__":
    main()

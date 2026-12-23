# -*- coding: utf-8 -*-
"""P5 住宅 AbandonedHouse 补充美术成品构建脚本（NEAREST 缩放，RGBA 透明底；相框不透明）。"""
import os
from PIL import Image, ImageFilter, ImageDraw
from collections import deque

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"


def load_rgba(name):
    return Image.open(os.path.join(RAW, name)).convert("RGBA")


def bg_key(im, thresh=32):
    """边界连通抠图：去掉与边框底色相近的连通背景。返回 RGBA。"""
    im = im.copy()
    w, h = im.size
    px = im.load()
    rs = gs = bs = n = 0
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, a = px[x, y]
            if a < 20:
                rs += r; gs += g; bs += b; n += 1
    if n == 0:
        for x in range(w):
            for y in (0, h - 1):
                r, g, b, a = px[x, y]; rs += r; gs += g; bs += b; n += 1
    bg = (rs / n, gs / n, bs / n)

    def is_bg(c):
        return abs(c[0] - bg[0]) < thresh and abs(c[1] - bg[1]) < thresh and abs(c[2] - bg[2]) < thresh

    visited = [[False] * w for _ in range(h)]
    dq = deque()
    for x in range(w):
        for y in (0, h - 1):
            if a < 20 or is_bg(px[x, y]):
                visited[y][x] = True; dq.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y][x] and is_bg(px[x, y]):
                visited[y][x] = True; dq.append((x, y))
    while dq:
        x, y = dq.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                if px[nx, ny][3] < 20 or is_bg(px[nx, ny]):
                    visited[ny][nx] = True; dq.append((nx, ny))
    for y in range(h):
        for x in range(w):
            if visited[y][x]:
                r, g, b, a = px[x, y]; px[x, y] = (r, g, b, 0)
            else:
                r, g, b, a = px[x, y]
                if a < 30:
                    px[x, y] = (r, g, b, 0)
    return im


def bbox(im):
    w, h = im.size; px = im.load()
    xs = []; ys = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] > 0:
                xs.append(x); ys.append(y)
    if not xs:
        return None
    return min(xs), min(ys), max(xs) + 1, max(ys) + 1


def crop_subject(im):
    b = bbox(im)
    return im.crop(b) if b else im


def fit_pad(src, tw, th, margin=0.92):
    sw, sh = src.size
    s = min(tw / sw, th / sh) * margin
    nw = max(1, round(sw * s)); nh = max(1, round(sh * s))
    r = src.resize((nw, nh), Image.NEAREST)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(r, ((tw - nw) // 2, (th - nh) // 2), r)
    return canvas


def save(im, rel):
    p = os.path.join(ART, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    im.save(p, "PNG")
    return p


# ---------- M15/M16 烛台成对 32×40（并排切半） ----------
im = bg_key(load_rgba("candle_stand_raw.png"), thresh=40)
w, h = im.size
left = crop_subject(im.crop((0, 0, w // 2, h)))
right = crop_subject(im.crop((w // 2, 0, w, h)))
save(fit_pad(left, 32, 40), "props/abandoned_house/candle_stand_off.png")
save(fit_pad(right, 32, 40), "props/abandoned_house/candle_stand_on.png")

# ---------- M17 小抽屉 32×24（用重试 v1） ----------
im = bg_key(load_rgba("counter_drawer_small_raw_v1.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 32, 24), "props/abandoned_house/counter_drawer_small.png")

# ---------- M22 铜铃 16×24 ----------
im = bg_key(load_rgba("ornament_bell_raw.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 16, 24), "props/abandoned_house/ornament_bell.png")

# ---------- M23 小圆铜镜 16×24（剔除左右门边残留竖条） ----------
im = bg_key(load_rgba("ornament_mirror_raw.png"), thresh=40)
px = im.load(); w, h = im.size
band = int(0.14 * w)
for y in range(h):
    for x in range(w):
        if x < band or x > w - band:
            r, g, b, a = px[x, y]; px[x, y] = (r, g, b, 0)
im = crop_subject(im)
save(fit_pad(im, 16, 24), "props/abandoned_house/ornament_mirror.png")

# ---------- M24 贝壳风铃 24×24（用重试 v2 宽幅） ----------
im = bg_key(load_rgba("ornament_chime_raw_v2.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 24, 24), "props/abandoned_house/ornament_chime.png")

# ---------- M27 木盒搭扣拨开 32×32（参考 wooden_box.png 编辑） ----------
im = bg_key(load_rgba("wooden_box_unlatched_raw.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 32, 32), "props/abandoned_house/wooden_box_unlatched.png")

# ---------- M18 旧日历纸 32×40 ----------
im = bg_key(load_rgba("calendar_raw.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 32, 40), "props/abandoned_house/calendar.png")

# ---------- M19 旧木相框 48×40（不透明：透明底先合成旧墙纸底色） ----------
fr = Image.open(os.path.join(RAW, "photo_frame_raw.png")).convert("RGBA")
wall = Image.new("RGBA", fr.size, (116, 112, 98, 255))
wall.alpha_composite(fr)
fr = wall.convert("RGB").resize((48, 40), Image.NEAREST)
save(fr, "props/abandoned_house/photo_frame.png")

# ---------- M20 单人老照片 48×32 ----------
im = bg_key(load_rgba("photo_2_portrait_raw.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 48, 32), "props/abandoned_house/photo_2_portrait.png")

# ---------- M21 室内老照片 48×32 ----------
im = bg_key(load_rgba("photo_3_sisters_raw.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 48, 32), "props/abandoned_house/photo_3_sisters.png")

# ---------- M25 红围巾高光叠加层 48×32 ----------
im = bg_key(load_rgba("photo_overlay_scarf_raw.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 48, 32), "props/abandoned_house/photo_overlay_scarf.png")

# ---------- M26 贝壳风铃浅黄光轮廓叠加层 48×32（程序化描边 + 淡辉光） ----------
OW, OH = 48, 32
LINE = (255, 232, 144, 255)
GLOW = (255, 243, 196, 70)
ov_base = Image.new("RGBA", (OW, OH), (0, 0, 0, 0))
od = ImageDraw.Draw(ov_base)


def _fan(hx, hy, r):
    od.ellipse((hx - r, hy, hx + r, hy + 2 * r), outline=LINE, width=1)
    for k in (-0.6, 0, 0.6):
        rx = hx + int(round(k * r))
        od.line((hx, hy, rx, hy + 2 * r - 1), fill=LINE, width=1)


od.ellipse((21, 2, 27, 8), outline=LINE, width=1)      # 顶部挂绳环
od.point((24, 9), fill=LINE)                            # 绳结
od.line((24, 9, 10, 12), fill=LINE, width=1)           # 吊线
od.line((24, 9, 38, 12), fill=LINE, width=1)
od.line((24, 9, 24, 12), fill=LINE, width=1)
od.ellipse((8, 10, 40, 15), outline=LINE, width=1)     # 顶部圆环
_fan(13, 15, 6)                                        # 左扇贝壳
_fan(35, 15, 6)                                        # 右扇贝壳
od.rectangle((21, 15, 27, 27), outline=LINE, width=1)  # 中央小木管
_fan(24, 23, 3)                                        # 底部小贝壳

# raw 底稿保存（透明底描边）
ov_base.save(os.path.join(RAW, "photo_overlay_chime_raw_v3.png"))
# 辉光：描边 alpha 外扩 1px，半透明淡黄
glow_alpha = ov_base.split()[3].filter(ImageFilter.MaxFilter(3))
glow_alpha = glow_alpha.point(lambda a: a * 70 // 255)
glow = Image.new("RGBA", (OW, OH), GLOW)
glow.putalpha(glow_alpha)
ov = Image.alpha_composite(glow, ov_base)
save(ov, "props/abandoned_house/photo_overlay_chime.png")

# ---------- M28 旧布枕头 24×16 ----------
im = bg_key(load_rgba("pillow_raw.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 24, 16), "props/abandoned_house/pillow.png")

# ---------- M29/M30 壁橱通道成对 48×64（并排切半） ----------
im = bg_key(load_rgba("closet_passage_raw.png"), thresh=40)
w, h = im.size
left = crop_subject(im.crop((0, 0, w // 2, h)))
right = crop_subject(im.crop((w // 2, 0, w, h)))
save(fit_pad(left, 48, 64), "props/abandoned_house/closet_passage_closed.png")
save(fit_pad(right, 48, 64), "props/abandoned_house/closet_passage_open.png")

print("P5 house build done")

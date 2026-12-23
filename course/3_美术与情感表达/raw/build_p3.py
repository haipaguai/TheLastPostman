# -*- coding: utf-8 -*-
# P3 灯塔关 Lighthouse 成品后处理：raw -> game/assets/art
# 缩放一律 Image.NEAREST；参考 P0 build_f.py / build_tileset.py
import os
from PIL import Image
from collections import deque

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"


def load_rgba(name):
    return Image.open(os.path.join(RAW, name)).convert("RGBA")


def bg_key(im, thresh=32):
    """Remove border-connected background similar to border color. Returns RGBA."""
    im = im.copy()
    w, h = im.size
    px = im.load()
    seeds = []
    rs = gs = bs = n = 0
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, a = px[x, y]
            if a < 20:
                rs += r; gs += g; bs += b; n += 1
    if n == 0:
        for x in range(w):
            for y in (0, h - 1):
                r, g, b, a = px[x, y]
                rs += r; gs += g; bs += b; n += 1
    bg = (rs / n, gs / n, bs / n)

    def is_bg(c):
        return abs(c[0] - bg[0]) < thresh and abs(c[1] - bg[1]) < thresh and abs(c[2] - bg[2]) < thresh

    visited = [[False] * w for _ in range(h)]
    dq = deque()
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, a = px[x, y]
            if a < 20 or is_bg((r, g, b)):
                visited[y][x] = True; dq.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            r, g, b, a = px[x, y]
            if not visited[y][x] and (a < 20 or is_bg((r, g, b))):
                visited[y][x] = True; dq.append((x, y))
    while dq:
        x, y = dq.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, a = px[nx, ny]
                if a < 20 or is_bg((r, g, b)):
                    visited[ny][nx] = True; dq.append((nx, ny))
    for y in range(h):
        for x in range(w):
            if visited[y][x]:
                r, g, b, a = px[x, y]
                px[x, y] = (r, g, b, 0)
            else:
                r, g, b, a = px[x, y]
                if a < 30:
                    px[x, y] = (r, g, b, 0)
    return im


def bbox(im):
    w, h = im.size
    px = im.load()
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
    if b is None:
        return im
    return im.crop(b)


def fit_pad(src, tw, th, preserve=True):
    """Nearest resize to fit target; transparent canvas centered."""
    sw, sh = src.size
    if preserve:
        s = min(tw / sw, th / sh)
        nw = max(1, round(sw * s)); nh = max(1, round(sh * s))
    else:
        nw, nh = tw, th
    r = src.resize((nw, nh), Image.NEAREST)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(r, ((tw - nw) // 2, (th - nh) // 2), r)
    return canvas


def save(im, rel):
    p = os.path.join(ART, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    im.save(p, "PNG")
    return p


# ---------- L01 tileset 256x128 (8x4, 每格32x32) ----------
src = load_rgba("lighthouse_tileset_raw.png")
w, h = src.size
cols, rows = 4, 5
cw, ch = w // cols, h // rows
# (row, col) 选择：石砖墙3、石地面2、楼梯栏杆2、玻璃地板1、铁牌管线2
sel = [(0, 0), (0, 1), (0, 3),
       (1, 0), (2, 0),
       (1, 2), (2, 1),
       (2, 3),
       (3, 0), (3, 1)]
out = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
for idx, (r, c) in enumerate(sel):
    tile = src.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))
    tile = bg_key(tile, thresh=40)
    tile = tile.resize((32, 32), Image.NEAREST)
    cx = (idx % 8) * 32
    cy = (idx // 8) * 32
    out.paste(tile, (cx, cy), tile)
save(out, "tiles/lighthouse/lighthouse_tileset.png")

# ---------- L02/L03 电闸 off/on 各32x32，并排切半 ----------
im = bg_key(load_rgba("power_switch_raw.png"), thresh=40)
w, h = im.size
left = im.crop((0, 0, w // 2, h))
right = im.crop((w // 2, 0, w, h))
left = crop_subject(left)
right = crop_subject(right)
save(fit_pad(left, 32, 32), "props/lighthouse/power_switch_off.png")
save(fit_pad(right, 32, 32), "props/lighthouse/power_switch_on.png")

# ---------- L04 值班日志 32x32 ----------
im = bg_key(load_rgba("duty_log_raw.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 32, 32), "props/lighthouse/duty_log.png")

# ---------- L05 旧信封 32x24 ----------
im = bg_key(load_rgba("letter_03_envelope_raw.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 32, 24), "props/lighthouse/letter_03_envelope.png")

# ---------- L06 塔顶信箱 32x48（裁掉下方石质基座） ----------
im = load_rgba("mailbox_top_raw.png")
w, h = im.size
im = im.crop((0, 0, w, int(h * 0.58)))
im = bg_key(im, thresh=40)
im = crop_subject(im)
save(fit_pad(im, 32, 48), "props/lighthouse/mailbox_top.png")

# ---------- L07/L08 透镜灯 off/on 各64x64，并排切半 ----------
im = bg_key(load_rgba("lamp_raw.png"), thresh=40)
w, h = im.size
left = im.crop((0, 0, w // 2, h))
right = im.crop((w // 2, 0, w, h))
left = crop_subject(left)
right = crop_subject(right)
save(fit_pad(left, 64, 64), "props/lighthouse/lamp_off.png")
save(fit_pad(right, 64, 64), "props/lighthouse/lamp_on.png")

# ---------- L09 灯光光柱 128x128 透明底，alpha 硬阶梯 ----------
im = load_rgba("lamp_beam_raw_v1.png")
im = bg_key(im, thresh=40)
im = crop_subject(im)
px = im.load()
bw, bh = im.size
for y in range(bh):
    for x in range(bw):
        r, g, b, a = px[x, y]
        if a < 40:
            a = 0
        elif a < 100:
            a = 64
        elif a < 170:
            a = 128
        elif a < 220:
            a = 192
        else:
            a = 255
        px[x, y] = (r, g, b, a)
save(fit_pad(im, 128, 128), "fx/lamp_beam.png")

# ---------- L10 灯塔外景背景 640x360 不透明 ----------
im = Image.open(os.path.join(RAW, "lighthouse_bg_raw.png")).convert("RGBA")
b = bbox(im)
if b:
    im = im.crop(b)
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
im = im.convert("RGB").resize((640, 360), Image.NEAREST)
save(im, "bg/lighthouse_bg.png")

print("P3 done")

# -*- coding: utf-8 -*-
"""P2 住宅关 AbandonedHouse 成品构建脚本（NEAREST 缩放，RGBA 透明底）。"""
import os
import statistics
from PIL import Image
from collections import deque

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"


def load_rgba(name):
    return Image.open(os.path.join(RAW, name)).convert("RGBA")


def bg_key(im, thresh=32):
    """边界连通抠图：去掉与边框底色相近的连通背景。"""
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
        return abs(c[0]-bg[0]) < thresh and abs(c[1]-bg[1]) < thresh and abs(c[2]-bg[2]) < thresh

    visited = [[False]*w for _ in range(h)]
    dq = deque()
    for x in range(w):
        for y in (0, h-1):
            if is_bg(px[x, y]):
                visited[y][x] = True; dq.append((x, y))
    for y in range(h):
        for x in (0, w-1):
            if not visited[y][x] and is_bg(px[x, y]):
                visited[y][x] = True; dq.append((x, y))
    while dq:
        x, y = dq.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x+dx, y+dy
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx] and is_bg(px[nx, ny]):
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
    return min(xs), min(ys), max(xs)+1, max(ys)+1


def crop_subject(im):
    b = bbox(im)
    return im.crop(b) if b else im


def fit_pad(src, tw, th, margin=0.92):
    sw, sh = src.size
    s = min(tw/sw, th/sh) * margin
    nw = max(1, round(sw*s)); nh = max(1, round(sh*s))
    r = src.resize((nw, nh), Image.NEAREST)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(r, ((tw-nw)//2, (th-nh)//2), r)
    return canvas


def save(im, rel):
    p = os.path.join(ART, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    im.save(p, "PNG")
    return p


# ---------- H01 house_tileset.png 256×128 ----------
ts = Image.open(os.path.join(RAW, "house_tileset_raw.png")).convert("RGB")
tx0, ty0, tx1, ty1 = 212, 212, 1323, 1323
cols, rows = 4, 3
cw = (tx1-tx0)/cols; ch = (ty1-ty0)/rows
selected = [(0, 0), (0, 1), (0, 2), (0, 3),
            (1, 0), (1, 2), (1, 3),
            (2, 0), (2, 1), (2, 2)]
out = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
for idx, (r, c) in enumerate(selected):
    box = (int(tx0+c*cw), int(ty0+r*ch), int(tx0+(c+1)*cw), int(ty0+(r+1)*ch))
    cell = ts.crop(box)
    w, h = cell.size
    m = int(min(w, h)*0.06)
    cell = cell.crop((m, m, w-m, h-m))
    cell = cell.resize((32, 32), Image.NEAREST).convert("RGBA")
    ox = (idx % 8)*32; oy = (idx//8)*32
    out.paste(cell, (ox, oy), cell)
save(out, "tiles/abandoned_house/house_tileset.png")

# ---------- 门 H02/H03/H04 32×64 ----------
def door(raw, rel):
    im = bg_key(load_rgba(raw), thresh=40)
    im = crop_subject(im)
    save(fit_pad(im, 32, 64), rel)

door("door_room_a_raw_v1.png", "props/abandoned_house/door_room_a.png")
door("door_room_b_raw.png", "props/abandoned_house/door_room_b.png")
door("door_room_c_raw.png", "props/abandoned_house/door_room_c.png")

# ---------- H05 family_photo 48×32 ----------
im = bg_key(load_rgba("family_photo_raw_v1.png"), thresh=40)
im = crop_subject(im)
save(fit_pad(im, 48, 32), "props/abandoned_house/family_photo.png")

# ---------- H06 diary_page 32×40 ----------
im = bg_key(load_rgba("diary_page_raw.png"), thresh=40)
px = im.load(); w, h = im.size
light = [px[x, y][:3] for y in range(h) for x in range(w)
         if px[x, y][3] > 0 and sum(px[x, y][:3])/3 > 150]
paper = tuple(int(statistics.median([c[i] for c in light])) for i in range(3))
for y in range(h):
    for x in range(w):
        if px[x, y][3] > 0 and sum(px[x, y][:3])/3 < 120:
            px[x, y] = (paper[0], paper[1], paper[2], 255)
im = crop_subject(im)
save(fit_pad(im, 32, 40), "props/abandoned_house/diary_page.png")

# ---------- H07/H08 wooden_box 各 32×32（并排切半） ----------
im = bg_key(load_rgba("wooden_box_raw.png"), thresh=40)
w, h = im.size
left = crop_subject(im.crop((0, 0, w//2, h)))
right = crop_subject(im.crop((w//2, 0, w, h)))
save(fit_pad(left, 32, 32), "props/abandoned_house/wooden_box.png")
save(fit_pad(right, 32, 32), "props/abandoned_house/wooden_box_open.png")

# ---------- H09 bed 64×48 ----------
im = bg_key(load_rgba("bed_raw.png"), thresh=40)
px = im.load(); w, h = im.size
poly = [(0.05, 0.55), (0.10, 0.88), (0.42, 0.90), (0.62, 0.80),
        (0.80, 0.70), (0.80, 0.30), (0.45, 0.28), (0.08, 0.55)]

def in_poly(nx, ny):
    inside = False
    j = len(poly)-1
    for i in range(len(poly)):
        xi, yi = poly[i]; xj, yj = poly[j]
        if (yi > ny) != (yj > ny) and nx < (xj-xi)*(ny-yi)/(yj-yi)+xi:
            inside = not inside
        j = i
    return inside

def keep_bed(nx, ny):
    if ny < 0.28 and nx > 0.50: return False   # 右上挂画
    if ny > 0.55 and nx > 0.70: return False  # 右侧箱书杂物
    return in_poly(nx, ny)

for y in range(h):
    for x in range(w):
        if px[x, y][3] > 0 and not keep_bed(x/w, y/h):
            r, g, b, a = px[x, y]; px[x, y] = (r, g, b, 0)
im = crop_subject(im)
save(fit_pad(im, 64, 48), "props/abandoned_house/bed.png")

print("P2 build done")

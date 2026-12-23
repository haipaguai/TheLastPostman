# -*- coding: utf-8 -*-
# P1 序章 OldPostOffice 成品处理脚本
# 流程：原图 -> bg_key 边界连通抠图 -> alpha 清理 -> bbox 裁切主体 -> NEAREST fit_pad 到目标尺寸
# tileset：检测透明带切格 -> 每格 bbox 裁切 -> NEAREST 缩到 32x32 -> 重排进 256x128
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


def clean_alpha(im, min_alpha=80, erode=True):
    """去掉半透明残边；剔除孤立单像素噪点。"""
    im = im.copy()
    w, h = im.size
    px = im.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3] < min_alpha:
                px[x, y] = (0, 0, 0, 0)
    if erode:
        for _ in range(2):
            kill = []
            for y in range(h):
                for x in range(w):
                    if px[x, y][3] == 0:
                        continue
                    neighbors = 0
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = x + dx, y + dy
                            if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0:
                                neighbors += 1
                    if neighbors <= 3:  # 自身 + 至多两个邻居 => 孤立残点
                        kill.append((x, y))
            for x, y in kill:
                px[x, y] = (0, 0, 0, 0)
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
    if b is None:
        return im
    return im.crop(b)


def fit_pad(src, tw, th, margin=0):
    """Nearest resize to fit inner box; transparent canvas centered,留 margin 透明边距。"""
    sw, sh = src.size
    iw, ih = tw - 2 * margin, th - 2 * margin
    s = min(iw / sw, ih / sh)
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


def prop(raw, tw, th, rel, thresh=40, min_alpha=80, erode=2, margin=2):
    im = bg_key(load_rgba(raw), thresh=thresh)
    im = clean_alpha(im, min_alpha=min_alpha, erode=bool(erode))
    im = crop_subject(im)
    save(fit_pad(im, tw, th, margin=margin), rel)


def edge_trim(im, dark_sum=330, passes=2):
    """裁掉贴边的深色残边（污渍/阴影残留）。"""
    for _ in range(passes):
        b = bbox(im)
        if not b:
            return im
        x0, y0, x1, y1 = b
        px = im.load()
        kill = []
        for y in range(y0, y1):
            for x in (x0, x1 - 1):
                r, g, b, a = px[x, y]
                if a > 0 and r + g + b < dark_sum:
                    kill.append((x, y))
        for x in range(x0, x1):
            for y in (y0, y1 - 1):
                r, g, b, a = px[x, y]
                if a > 0 and r + g + b < dark_sum:
                    kill.append((x, y))
        for x, y in kill:
            px[x, y] = (0, 0, 0, 0)
    return im


def dark_shadow(im, thr=(110, 85, 60)):
    """去掉纸下深棕接触阴影（保留浅纸色）。"""
    px = im.load(); w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and r < thr[0] and g < thr[1] and b < thr[2]:
                px[x, y] = (0, 0, 0, 0)
    return im


def roster_grid(im, color=(74, 56, 40, 210)):
    """在排班表成品上补简单 1px 表格线（纸面空白无字），线框贴合纸张 bbox。"""
    b = bbox(im)
    x0, y0, x1, y1 = b
    x0 += 3; x1 -= 3; y0 += 3; y1 -= 3
    px = im.load()
    vx = (x0 + round((x1 - x0) / 3), x0 + round(2 * (x1 - x0) / 3))
    hy = [y0 + round((y1 - y0) * i / 6) for i in range(1, 6)]
    for x in (x0, x1) + vx:
        for y in range(y0, y1 + 1):
            if px[x, y][3] > 0:
                px[x, y] = color
    for y in (y0, y1) + tuple(hy):
        for x in range(x0, x1 + 1):
            if px[x, y][3] > 0:
                px[x, y] = color
    return im


# ---------- O02 柜台 96x48（v1 已去除文字） ----------
prop("counter_raw_v1.png", 96, 48, "props/old_post_office/counter.png", thresh=40)

# ---------- O03 旧信封 32x24 ----------
prop("letter_01_envelope_raw.png", 32, 24, "props/old_post_office/letter_01_envelope.png",
     thresh=40, min_alpha=120, erode=2)

# ---------- O04 便条纸 32x32（v1 已去除木板台面） ----------
im = bg_key(load_rgba("desk_note_raw_v1.png"), thresh=40)
im = clean_alpha(im, min_alpha=100, erode=2)
im = dark_shadow(im, thr=(112, 88, 62))
im = edge_trim(im, dark_sum=360)
im = crop_subject(im)
save(fit_pad(im, 32, 32, margin=2), "props/old_post_office/desk_note.png")

# ---------- O05 排班表 32x48（v1 已去除杂物） ----------
im = bg_key(load_rgba("duty_roster_raw_v1.png"), thresh=30)
im = clean_alpha(im, min_alpha=70, erode=1)
im = dark_shadow(im, thr=(120, 95, 65))
im = edge_trim(im)
im = crop_subject(im)
im = fit_pad(im, 32, 48, margin=2)
im = roster_grid(im)
save(im, "props/old_post_office/duty_roster.png")

# ---------- O06 老照片 32x32 ----------
prop("old_photo_raw.png", 32, 32, "props/old_post_office/old_photo.png", thresh=40)


# ---------- O01 邮局室内 tileset 256x128 ----------
im = load_rgba("post_office_tileset_raw.png")
w, h = im.size
px = im.load()
mask = [[px[x, y][3] > 0 for x in range(w)] for y in range(h)]


def bands(proj):
    res = []; s = None
    for i, v in enumerate(proj):
        if v > 0 and s is None:
            s = i
        elif v == 0 and s is not None:
            res.append((s, i - 1)); s = None
    if s is not None:
        res.append((s, len(proj) - 1))
    return res


rowproj = [sum(mask[y]) for y in range(h)]
rbands = bands(rowproj)
cells = []
for ri, (y0, y1) in enumerate(rbands):
    colproj = [sum(mask[y][x] for y in range(y0, y1 + 1)) for x in range(w)]
    for (x0, x1) in bands(colproj):
        if x1 - x0 + 1 < 30:  # 跳过分隔噪声
            continue
        cells.append((x0, y0, x1 + 1, y1 + 1))

print("tileset cells:", len(cells))

out = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
for idx, (x0, y0, x1, y1) in enumerate(cells):
    tile = im.crop((x0, y0, x1, y1))
    tile = clean_alpha(tile, min_alpha=60, erode=False)
    tile = crop_subject(tile)
    tw, th = tile.size
    aspect = tw / th
    if 0.8 <= aspect <= 1.25:
        tile = tile.resize((32, 32), Image.NEAREST)
    else:
        s = min(32 / tw, 32 / th)
        nw = max(1, round(tw * s)); nh = max(1, round(th * s))
        tile = tile.resize((nw, nh), Image.NEAREST)
    cx = (idx % 8) * 32; cy = (idx // 8) * 32
    out.paste(tile, (cx + (32 - tile.width) // 2, cy + (32 - tile.height) // 2), tile)

save(out, "tiles/old_post_office/post_office_tileset.png")
print("props + tileset done")

# -*- coding: utf-8 -*-
# P5 森林 M09-M14 成品处理脚本：bg_key 抠底 -> 裁剪主体 -> NEAREST fit_pad 到目标尺寸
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


# (raw 文件候选, 目标成品相对路径, 目标宽, 目标高, 抠图阈值)
TASKS = [
    (["crate_raw.png"], "props/forest/crate.png", 32, 32, 32),
    (["bridge_crank_raw.png"], "props/forest/bridge_crank.png", 32, 32, 32),
    (["bridge_planked_raw.png", "bridge_planked_raw_v1.png", "bridge_planked_raw_v2.png"],
     "props/forest/bridge_planked.png", 96, 48, 40),
    (["vine_notice_raw.png"], "props/forest/vine_notice.png", 48, 32, 40),
    (["fishing_net_raw.png"], "props/forest/fishing_net.png", 32, 24, 40),
    (["stove_raw.png"], "props/forest/stove.png", 32, 32, 40),
]

for cands, rel, tw, th, thresh in TASKS:
    raw_name = next((c for c in cands if os.path.exists(os.path.join(RAW, c))), None)
    if raw_name is None:
        print("SKIP (missing raw):", rel)
        continue
    im = bg_key(load_rgba(raw_name), thresh=thresh)
    im = crop_subject(im)
    out = fit_pad(im, tw, th)
    p = save(out, rel)
    print("OK:", raw_name, "->", p, out.size, out.mode)

print("p5 forest props done")

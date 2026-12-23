# -*- coding: utf-8 -*-
# P5 谜题整合补充美术（M01–M08）成品处理脚本
# 流程：原图 -> bg_key 边界连通抠图 -> alpha 清理 -> bbox 裁切主体 -> NEAREST fit_pad 到目标尺寸
# 规则沿用 build_p1.py；缩放一律 Image.NEAREST；PNG 输出。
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
                    if neighbors <= 3:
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


def neutral_shadow(im, bright=235, tol=16):
    """去掉中性灰接触阴影与残边（r≈g≈b），保留暖棕/牛皮纸色。"""
    px = im.load(); w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and abs(r - g) < tol and abs(g - b) < tol and r + g + b < bright * 3:
                px[x, y] = (0, 0, 0, 0)
    return im


def prop(raw, tw, th, rel, thresh=40, min_alpha=80, erode=2, margin=2):
    im = bg_key(load_rgba(raw), thresh=thresh)
    im = clean_alpha(im, min_alpha=min_alpha, erode=bool(erode))
    im = crop_subject(im)
    save(fit_pad(im, tw, th, margin=margin), rel)


# ---------- M01 火柴盒 24x16 ----------
im = bg_key(load_rgba("matchbox_raw.png"), thresh=40)
im = clean_alpha(im, min_alpha=100, erode=2)
im = neutral_shadow(im)
im = clean_alpha(im, min_alpha=100, erode=2)
im = crop_subject(im)
save(fit_pad(im, 24, 16, margin=1), "props/common/matchbox.png")

# ---------- M02 纸条 20x14 ----------
prop("word_slip_raw.png", 20, 14, "props/common/word_slip.png",
     thresh=40, min_alpha=100, erode=1, margin=1)

# ---------- M03 柜台抽屉 32x24（v1 抽屉半开，裁去柜体侧板与台面，只留抽屉盒体） ----------
im = bg_key(load_rgba("counter_drawer_raw_v1.png"), thresh=40)
im = clean_alpha(im, min_alpha=100, erode=2)
im = im.crop((620, 560, 1450, 980))
im = clean_alpha(im, min_alpha=100, erode=2)
im = crop_subject(im)
save(fit_pad(im, 32, 24, margin=2), "props/old_post_office/counter_drawer.png")

# ---------- M04 放大镜 16x16 ----------
prop("magnifying_glass_raw.png", 16, 16, "props/old_post_office/magnifying_glass.png",
     thresh=40, min_alpha=100, erode=2, margin=1)


# ---------- M05 邮路图层 64x48（只保留暗红路线+圆点+三个极小剪影，其余透明） ----------
def extract_overlay(im, area_lo=6000, area_hi=12000):
    px = im.load(); w, h = im.size
    red = [[False] * w for _ in range(h)]
    dark = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 20:
                continue
            if r > 95 and g < 70 and b < 70 and r - g > 35:
                red[y][x] = True
            elif r < 80 and g < 70 and b < 60 and r >= g >= b:
                dark[y][x] = True
    keep = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            if red[y][x]:
                keep[y][x] = True
    seen = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            if dark[y][x] and not seen[y][x]:
                q = deque([(x, y)]); seen[y][x] = True; comp = []
                while q:
                    cx, cy = q.popleft(); comp.append((cx, cy))
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and dark[ny][nx] and not seen[ny][nx]:
                            seen[ny][nx] = True; q.append((nx, ny))
                if area_lo <= len(comp) <= area_hi:
                    for cx, cy in comp:
                        keep[cy][cx] = True
    for y in range(h):
        for x in range(w):
            if not keep[y][x]:
                px[x, y] = (0, 0, 0, 0)
    return im


im = load_rgba("route_map_lens_raw_v1.png")
im = extract_overlay(im)
im = clean_alpha(im, min_alpha=80, erode=1)
im = crop_subject(im)
save(fit_pad(im, 64, 48, margin=2), "props/old_post_office/route_map_lens.png")

# ---------- M06 告示牌 48x24（去除藤蔓绿叶与灰绿污渍，只留暖棕木板） ----------
def warm_only(im, warm_gap=12):
    px = im.load(); w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and not (r >= g + warm_gap and g >= b):
                px[x, y] = (0, 0, 0, 0)
    return im


def keep_largest(im):
    px = im.load(); w, h = im.size
    seen = [[False] * w for _ in range(h)]
    best = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] > 0 and not seen[y][x]:
                q = deque([(x, y)]); seen[y][x] = True; comp = []
                while q:
                    cx, cy = q.popleft(); comp.append((cx, cy))
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0 and not seen[ny][nx]:
                            seen[ny][nx] = True; q.append((nx, ny))
                if len(comp) > len(best):
                    best = comp
    keep = set(best)
    for y in range(h):
        for x in range(w):
            if px[x, y][3] > 0 and (x, y) not in keep:
                px[x, y] = (0, 0, 0, 0)
    return im


im = bg_key(load_rgba("rule_sign_raw.png"), thresh=40)
im = warm_only(im)
im = keep_largest(im)
im = clean_alpha(im, min_alpha=100, erode=2)
im = crop_subject(im)
save(fit_pad(im, 48, 24, margin=2), "props/old_post_office/rule_sign.png")

# ---------- M07 小木牌 16x12（保留麻绳，不做侵蚀） ----------
prop("word_plate_raw.png", 16, 12, "props/old_post_office/word_plate.png",
     thresh=40, min_alpha=90, erode=0, margin=1)

# ---------- M08 镜框 64x48（清除镜框内部封闭浅色区域，只留镜框环+手柄） ----------
def clear_enclosed_fill(im, bright=150, neutral_tol=28, min_area=50):
    px = im.load(); w, h = im.size
    fill = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 30:
                fill[y][x] = True
            elif max(r, g, b) - min(r, g, b) < neutral_tol and r > bright:
                fill[y][x] = True
    visited = [[False] * w for _ in range(h)]
    from collections import deque as _dq
    for y in range(h):
        for x in range(w):
            if visited[y][x] or not fill[y][x]:
                continue
            comp = []; dq = _dq([(x, y)]); visited[y][x] = True; touch = False
            while dq:
                cx, cy = dq.popleft(); comp.append((cx, cy))
                if cx == 0 or cy == 0 or cx == w - 1 or cy == h - 1:
                    touch = True
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx] and fill[ny][nx]:
                        visited[ny][nx] = True; dq.append((nx, ny))
            if not touch and len(comp) >= min_area:
                for cx, cy in comp:
                    px[cx, cy] = (0, 0, 0, 0)
    return im


im = bg_key(load_rgba("lens_frame_raw.png"), thresh=40)
im = clear_enclosed_fill(im)
im = clean_alpha(im, min_alpha=100, erode=2)
im = crop_subject(im)
save(fit_pad(im, 64, 48, margin=2), "ui/lens_frame.png")

print("M01-M08 done")

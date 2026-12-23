# -*- coding: utf-8 -*-
# P5 灯塔关 Lighthouse 谜题整合美术成品后处理：raw -> game/assets/art
# 缩放一律 Image.NEAREST；参考 build_f.py / build_p3.py
import os
import math
from PIL import Image
from collections import deque

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"
# 开发预览暂存目录（不进项目目录）；FINAL=1 时写入 ART
STAGE = r"C:\Users\HaiPaGuai\AppData\Local\Doubao\User Data\Default\.doubao\agent_mode\workspace\.sessions\38460726043815426\agents\s_000zbdX2V7k\stage"
FINAL = os.environ.get("FINAL", "0") == "1"
OUT = ART if FINAL else STAGE
os.makedirs(OUT, exist_ok=True)


def load_rgba(name):
    return Image.open(os.path.join(RAW, name)).convert("RGBA")


def bg_key(im, thresh=32, bg_colors=None):
    """Remove border-connected background similar to border color. Returns RGBA."""
    im = im.copy()
    w, h = im.size
    px = im.load()
    if bg_colors is None:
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
        bg_colors = [(rs / n, gs / n, bs / n)]

    def match(c):
        return any(abs(c[0] - bc[0]) < thresh and abs(c[1] - bc[1]) < thresh
                   and abs(c[2] - bc[2]) < thresh for bc in bg_colors)

    visited = [[False] * w for _ in range(h)]
    dq = deque()
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, a = px[x, y]
            if a < 20 or match((r, g, b)):
                visited[y][x] = True; dq.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y][x]:
                r, g, b, a = px[x, y]
                if a < 20 or match((r, g, b)):
                    visited[y][x] = True; dq.append((x, y))
    while dq:
        x, y = dq.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, a = px[nx, ny]
                if a < 20 or match((r, g, b)):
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
    p = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    im.save(p, "PNG")
    return p


def single(raw, rel, tw, th, thresh=40, crop_box=None, bg_colors=None, bg_thresh=40):
    im = load_rgba(raw)
    if crop_box:
        im = im.crop(crop_box)
    im = bg_key(im, thresh=bg_thresh, bg_colors=bg_colors)
    im = crop_subject(im)
    save(fit_pad(im, tw, th), rel)


# ---------- M31 铜丝 24x16 ----------
single("copper_wire_raw.png", "props/lighthouse/copper_wire.png", 24, 16)

# ---------- M32 烧断保险丝管 24x16 ----------
single("fuse_tube_raw.png", "props/lighthouse/fuse_tube.png", 24, 16)

# ---------- M33 修好的保险丝 24x16（v1 原图） ----------
single("fuse_raw_v1.png", "props/lighthouse/fuse.png", 24, 16)

# ---------- M37 落地反光镜 48x48 ----------
single("mirror_stand_raw.png", "props/lighthouse/mirror_stand.png", 48, 48)

# ---------- M38 翻开值班日志 32x40（v1 原图，背景为灰绿色块） ----------
single("duty_log_open_raw_v1.png", "props/lighthouse/duty_log_open.png", 32, 40,
       bg_colors=[(127, 152, 142)], bg_thresh=36)

# ---------- M44 工具箱 32x24 ----------
single("toolbox_raw.png", "props/lighthouse/toolbox.png", 32, 24)

# ---------- M45 配重压板 48x16 ----------
single("weight_platform_raw.png", "props/lighthouse/weight_platform.png", 48, 16)

# ---------- M39 太阳画 32x32 ----------
single("wall_painting_sun_raw.png", "props/lighthouse/wall_painting_sun.png", 32, 32)

# ---------- M40 波浪画 32x32 ----------
single("wall_painting_wave_raw.png", "props/lighthouse/wall_painting_wave.png", 32, 32)

# ---------- M41 帆船画 32x32 ----------
single("wall_painting_boat_raw.png", "props/lighthouse/wall_painting_boat.png", 32, 32)

# ---------- M42 通知纸 32x40 ----------
single("notice_paper_raw.png", "props/lighthouse/notice_paper.png", 32, 40)

# ---------- M43 望远镜 48x32（v1 重试图：纯色背景孤立物件） ----------
single("telescope_raw_v1.png", "props/lighthouse/telescope.png", 48, 32)

# ---------- M34/M35 油灯 off/on 各 32x48，并排切半 ----------
im = bg_key(load_rgba("oil_lamp_raw.png"), thresh=40)
w, h = im.size
left = im.crop((0, 0, w // 2, h))
right = im.crop((w // 2, 0, w, h))
left = crop_subject(left)
right = crop_subject(right)
save(fit_pad(left, 32, 48), "props/lighthouse/oil_lamp_off.png")
save(fit_pad(right, 32, 48), "props/lighthouse/oil_lamp_on.png")

# ---------- M46/M47 吊梯 raised/lowered 各 32x64，并排切半 ----------
im = load_rgba("ladder_raw.png")
w, h = im.size
im = im.crop((0, 0, w, int(h * 0.88)))  # 去掉底部泥土地草皮条
im = bg_key(im, thresh=40)
w, h = im.size
left = im.crop((0, 0, w // 2, h))
right = im.crop((w // 2, 0, w, h))
left = crop_subject(left)
right = crop_subject(right)
save(fit_pad(left, 32, 64), "props/lighthouse/ladder_raised.png")
save(fit_pad(right, 32, 64), "props/lighthouse/ladder_lowered.png")

# ---------- M36 配电箱接线面板 128x128 不透明 ----------
wp = Image.open(os.path.join(RAW, "wire_panel_raw.png")).convert("RGB")
wp = wp.crop((455, 420, 1015, 980))  # 裁到内部 3x3 凹槽面板
wp = wp.resize((128, 128), Image.NEAREST)
save(wp.convert("RGB"), "props/lighthouse/wire_panel.png")

# ---------- M48 暖黄光斑 32x32（径向硬阶梯 alpha，边角 alpha=0） ----------
spot = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
px = spot.load()
cx = cy = 15.5
for y in range(32):
    for x in range(32):
        d = math.hypot(x - cx, y - cy)
        if d <= 4:
            a = 255
        elif d <= 8:
            a = 192
        elif d <= 11:
            a = 128
        elif d <= 13:
            a = 64
        else:
            a = 0
        if a:
            px[x, y] = (255, 232, 160, a)
save(spot, "fx/light_spot.png")

print("P5 lighthouse done ->", OUT)

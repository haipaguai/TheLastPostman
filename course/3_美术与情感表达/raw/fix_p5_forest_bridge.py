# -*- coding: utf-8 -*-
# 修复 M11 bridge_planked：加强钢蓝背景抠除（border 连通 + 蓝色色相谓词），NEAREST fit_pad 96x48
import os
from collections import deque
from PIL import Image

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"
SRC = "bridge_planked_raw.png"
REL = "props/forest/bridge_planked.png"

im = Image.open(os.path.join(RAW, SRC)).convert("RGBA")
w, h = im.size
px = im.load()

# 背景基色：边框像素中位数
border = []
for x in range(w):
    border.append(px[x, 0]); border.append(px[x, h - 1])
for y in range(h):
    border.append(px[0, y]); border.append(px[w - 1, y])
border.sort(key=lambda c: (c[0] + c[1] + c[2]))
bg = border[len(border) // 2]
br, bgc, bb = bg[0], bg[1], bg[2]


def is_bg(c):
    r, g, b, a = c
    if a < 30:
        return True
    dist = abs(r - br) + abs(g - bgc) + abs(b - bb)
    if dist < 55:
        return True
    # 钢蓝/灰蓝色相：蓝占优且不饱和，排除暖木色与绿苔
    if b > r + 8 and b >= g - 3 and (max(r, g, b) - min(r, g, b)) < 55:
        return True
    return False


visited = [[False] * w for _ in range(h)]
dq = deque()
for x in range(w):
    for y in (0, h - 1):
        if is_bg(px[x, y]):
            visited[y][x] = True; dq.append((x, y))
for y in range(h):
    for x in (0, w - 1):
        if not visited[y][x] and is_bg(px[x, y]):
            visited[y][x] = True; dq.append((x, y))
while dq:
    x, y = dq.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx] and is_bg(px[nx, ny]):
            visited[ny][nx] = True; dq.append((nx, ny))

for y in range(h):
    for x in range(w):
        if visited[y][x] or px[x, y][3] < 30:
            r, g, b, _ = px[x, y]
            px[x, y] = (r, g, b, 0)

# 裁剪主体
xs, ys = [], []
for y in range(h):
    for x in range(w):
        if px[x, y][3] > 0:
            xs.append(x); ys.append(y)
box = (min(xs), min(ys), max(xs) + 1, max(ys) + 1)
im = im.crop(box)

# NEAREST fit_pad 96x48
tw, th = 96, 48
sw, sh = im.size
s = min(tw / sw, th / sh)
nw, nh = max(1, round(sw * s)), max(1, round(sh * s))
r = im.resize((nw, nh), Image.NEAREST)
canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
canvas.paste(r, ((tw - nw) // 2, (th - nh) // 2), r)

out = os.path.join(ART, REL)
os.makedirs(os.path.dirname(out), exist_ok=True)
canvas.save(out, "PNG")

# 复核蓝色残留
op = blue = 0
for y in range(th):
    for x in range(tw):
        pr, pg, pb, pa = canvas.getpixel((x, y))
        if pa > 0:
            op += 1
            if pb > pr + 15 and pb > pg + 5:
                blue += 1
print("saved:", out, canvas.size, canvas.mode, "opaque:", op, "blueish:", blue,
      "ratio:", round(blue / op, 3))

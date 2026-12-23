# -*- coding: utf-8 -*-
# 处理本轮 4 张成品：森林小屋（透明底 160x128）+ 灯塔三层背景（不透明 640x360）
# 全部 NEAREST 最近邻缩放；背景先中心裁 16:9；小屋角落 flood-fill 去白底，容差 ~40
import os
from collections import deque
from PIL import Image

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"

# ---------- 1. 小屋：白底抠除 + 裁剪 + 160x128 透明 ----------
def remove_bg_floodfill(im, tol=40):
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    visited = [[False] * w for _ in range(h)]
    q = deque()
    # 四角采样底色（取四角平均作为参考色更稳）
    refs = [px[0, 0], px[w - 1, 0], px[0, h - 1], px[w - 1, h - 1]]
    ref = tuple(sum(c[i] for c in refs) // 4 for i in range(3))
    for sx, sy in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        if not visited[sy][sx]:
            q.append((sx, sy))
            visited[sy][sx] = True
    while q:
        x, y = q.popleft()
        r, g, b, a = px[x, y]
        if all(abs(c - t) <= tol for c, t in zip((r, g, b), ref)):
            px[x, y] = (r, g, b, 0)
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                    visited[ny][nx] = True
                    q.append((nx, ny))
    return im

house = Image.open(os.path.join(RAW, "forest_house_raw.png"))
house = remove_bg_floodfill(house, tol=40)
bbox = house.getbbox()
house = house.crop(bbox)
# 等比缩放到 160x128 画布内，居中
TW, TH = 160, 128
ratio = min(TW / house.width, TH / house.height)
nw, nh = max(1, round(house.width * ratio)), max(1, round(house.height * ratio))
house = house.resize((nw, nh), Image.NEAREST)
canvas = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
canvas.paste(house, ((TW - nw) // 2, (TH - nh) // 2), house)
out = os.path.join(ART, "props", "forest", "forest_house.png")
os.makedirs(os.path.dirname(out), exist_ok=True)
canvas.save(out, "PNG")
print("house:", canvas.size, "alpha:", canvas.getchannel("A").getextrema())

# ---------- 2~4. 灯塔背景：16:9 中心裁切 + 640x360 不透明 ----------
def process_bg(name, out_name):
    im = Image.open(os.path.join(RAW, name)).convert("RGBA")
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
    im = im.resize((640, 360), Image.NEAREST)
    # 不透明：把半透明洞合成到底色（取左上像素色）
    base = Image.new("RGBA", im.size, im.getpixel((2, 2)))
    base.alpha_composite(im)
    rgb = base.convert("RGB")
    out = os.path.join(ART, "bg", out_name)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    rgb.save(out, "PNG")
    print(out_name, rgb.size, "opaque")

process_bg("lighthouse_l1_raw.png", "lighthouse_l1.png")
process_bg("lighthouse_l2_raw.png", "lighthouse_l2.png")
process_bg("lighthouse_l3_raw.png", "lighthouse_l3.png")

# -*- coding: utf-8 -*-
# 修复 P3 背景：剔除纯黑剪影毛边，内缩后按 16:9 居中裁切，NEAREST 缩放 640x360 不透明
import os
from PIL import Image

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"

im = Image.open(os.path.join(RAW, "lighthouse_bg_raw.png")).convert("RGBA")
w, h = im.size
px = im.load()

xs, ys = [], []
for y in range(h):
    for x in range(w):
        r, g, b, a = px[x, y]
        if a > 0 and not (r < 25 and g < 25 and b < 25):
            xs.append(x); ys.append(y)
b = (min(xs), min(ys), max(xs) + 1, max(ys) + 1)
im = im.crop(b)

# 内缩 2% 去掉边缘残留毛边
w, h = im.size
mx, my = int(w * 0.02), int(h * 0.02)
im = im.crop((mx, my, w - mx, h - my))

# 居中裁到 16:9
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

# 取顶部天空色作为不透明底，避免透明洞/半透明边转 RGB 后变黑
top = im.crop((0, 0, im.width, max(1, im.height // 8)))
tp = top.load()
rs = gs = bs = n = 0
for y in range(top.height):
    for x in range(top.width):
        r, g, b, a = tp[x, y]
        rs += r; gs += g; bs += b; n += 1
sky = (rs // n, gs // n, bs // n)
base = Image.new("RGBA", im.size, sky + (255,))
base.alpha_composite(im)
im = base.convert("RGB").resize((640, 360), Image.NEAREST)
p = os.path.join(ART, "bg", "lighthouse_bg.png")
os.makedirs(os.path.dirname(p), exist_ok=True)
im.save(p, "PNG")
print("bg fixed", im.size)

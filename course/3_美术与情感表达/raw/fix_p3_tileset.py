# -*- coding: utf-8 -*-
# 修复 P3 tileset：固定 4x5 网格内缩裁切，不做 bg_key，避免浅色石砖被抠出孔洞
import os
from PIL import Image

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"

src = Image.open(os.path.join(RAW, "lighthouse_tileset_raw.png")).convert("RGBA")
w, h = src.size
cols, rows = 4, 5
cw, ch = w // cols, h // rows
inset_x = int(cw * 0.10)
inset_y = int(ch * 0.12)

# 石砖墙3、石地面2、楼梯栏杆2、玻璃地板1、铁牌管线2
sel = [(0, 0), (0, 1), (0, 3),
       (1, 0), (2, 0),
       (1, 2), (2, 1),
       (2, 3),
       (3, 0), (3, 1)]

out = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
for idx, (r, c) in enumerate(sel):
    tile = src.crop((c * cw + inset_x, r * ch + inset_y,
                     (c + 1) * cw - inset_x, (r + 1) * ch - inset_y))
    tile = tile.resize((32, 32), Image.NEAREST)
    cx = (idx % 8) * 32
    cy = (idx // 8) * 32
    out.paste(tile, (cx, cy), tile)

p = os.path.join(ART, "tiles", "lighthouse", "lighthouse_tileset.png")
os.makedirs(os.path.dirname(p), exist_ok=True)
out.save(p, "PNG")
print("tileset fixed", out.size)

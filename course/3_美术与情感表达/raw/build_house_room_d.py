# -*- coding: utf-8 -*-
"""房间 D（二楼左侧书房）背景满帧重制：640×360 RGB 不透明 PNG，自包含可重复运行。

构图（以 house_room_d_raw.png 内景为主体）：
- 后墙正对镜头的门洞（raw 左起第二个门洞）保留原有木门框，只把门洞内部清成
  干净深暗凹龛（不含门板细节）；门扇由游戏 Sprite2D 叠加；
- 左侧墙上的斜透视门洞（raw 左起第一个门洞）抹除，连续墙纸/抹灰/踢脚/地板；
- 外圈死色留白由 house_room_d_src.png（Seedream 局部重绘的满帧书房）补齐，
  raw 内景以羽化遮罩贴回，墙/天花板/地板纹理一直铺到画幅四边；
- 保留 raw 主体：花纹墙纸 + 大面积剥落破墙、右墙四格窗冷青光、双壁灯、挂镜、
  挂画、天花板裂缝、踢脚线、旧木地板碎屑苔藓与光斑。

门扇嵌入矩形 rect（640×360 背景坐标，右/下开区间；主体 21×45）：
  door_room_2f_left_out  door_room_a.png  -> rect [171,131,219,246]
  （宽 48、高 115，门套内沿对齐；门槛底边 y=246 落在墙脚地板线）

自包含：在本目录执行  python build_house_room_d.py  即可重新生成，输出与交付 PNG 一致。
"""
import os
from PIL import Image, ImageFilter

RAW_DIR = os.path.dirname(os.path.abspath(__file__))
BG_DIR = r"E:\a code\Android_Project_Develop\game\assets\art\bg"
RAW = os.path.join(RAW_DIR, "house_room_d_raw.png")
SRC = os.path.join(RAW_DIR, "house_room_d_src.png")
OUT = os.path.join(BG_DIR, "house_room_d.png")

W, H = 640, 360

# ---- 交付 JSON（与游戏场景 ENTRIES 对齐） ----
DOORS = [
    {"id": "door_room_2f_left_out", "texture": "door_room_a.png", "rect": [171, 131, 219, 246]},
]
RECT = DOORS[0]["rect"]          # L, T, R, B（右/下开区间）

# raw 内景盒（贴回满帧底图的范围）
BOX = (56, 583, 49, 316)
# 左侧斜门洞擦除盒（该区域露出满帧底图的连续墙面）
HOLE = (80, 104, 150, 290)

# 凹龛暗部（上深下略反地板光，左右压暗）
OPEN_TOP = (24, 27, 33)
OPEN_BOT = (34, 35, 37)


def clean_recess(im: Image.Image) -> None:
    """把正门洞内部清成干净深暗凹龛，不含门板细节；保留 raw 门套木框。"""
    px = im.load()
    L, T, R, B = RECT
    for y in range(T, B):
        f = (y - T) / (B - T)
        for x in range(L, R):
            edge = min((x - L) / 3, (R - 1 - x) / 3, 1.0)
            base = tuple(round(OPEN_TOP[i] + (OPEN_BOT[i] - OPEN_TOP[i]) * f) for i in range(3))
            px[x, y] = tuple(round(base[i] * (0.72 + 0.28 * edge)) for i in range(3))
    # 门楣下沿压暗
    for y in range(T, T + 4):
        f = 1 - (y - T) / 4
        for x in range(L, R):
            px[x, y] = tuple(round(px[x, y][i] * (0.72 + 0.28 * f)) for i in range(3))


def build() -> Image.Image:
    raw = Image.open(RAW).convert("RGB")
    repaint = Image.open(SRC).convert("RGB").resize((W, H), Image.LANCZOS)

    bx0, bx1, by0, by1 = BOX
    hx0, hy0, hx1, hy1 = HOLE
    mask = Image.new("L", (W, H), 0)
    mp = mask.load()
    for y in range(by0, by1):
        for x in range(bx0, bx1):
            if hx0 <= x < hx1 and hy0 <= y < hy1:
                continue  # 斜门洞区域：用满帧底图的连续墙面
            mp[x, y] = 255
    mask = mask.filter(ImageFilter.GaussianBlur(10))

    out = Image.composite(raw, repaint, mask)
    clean_recess(out)
    return out


def main() -> None:
    out = build()
    assert out.size == (W, H) and out.mode == "RGB"
    os.makedirs(BG_DIR, exist_ok=True)
    out.save(OUT, format="PNG")
    print("room_d done ->", OUT, out.size)
    print("doors:", DOORS)


if __name__ == "__main__":
    main()

# -*- coding: utf-8 -*-
"""房间 C（二楼走廊）背景重建：满帧 640×360，自包含可重复运行。

布局（640×360 背景坐标系，右/下开区间）：
- 满帧底图：house_room_c_src.png（Seedream 扩图生成的满帧走廊：吊顶木梁到顶、
  墙纸/护墙板到左右边、木地板铺到底、左右双楼梯）；
- 中央主体：house_room_c_raw.png 内部区域（窗+木桌/油灯/茶具/书、椅子、挂画×2、
  壁灯、木桶、凳、小桌、箱、盆栽、墙纸、护墙板、木地板、两扇内门暗龛），
  以非背景像素遮罩合成到底图上，保留原始道具构图与内门；
- 左端：下行楼梯（从楼下延伸上来，台阶向左下方逐级下降，深色木踏板+亮边、
  车削栏杆柱、方形柱头新el柱、扶手）；右端：上行楼梯（向右上方升到右边缘）；
- 两端楼梯均无门扇/门框；背景只画木门框与暗门洞，门扇由游戏 Sprite2D 叠加。

内门嵌入矩形 rect（集成方据此反算 visual_offset / visual_scale）：
  door_room_2f_left  door_room_a.png  主体 21×45 -> rect [102,152,128,282]
  door_room_2f_right door_room_b.png  主体 25×57 -> rect [514,153,539,282]
楼梯热区：
  door_stairs_2f_down  [15,215,98,315]
  door_stairs_2f_up    [564,215,640,315]
"""
from PIL import Image, ImageFilter
import os

RAW_DIR = os.path.dirname(os.path.abspath(__file__))
BG_DIR = r"E:\a code\Android_Project_Develop\game\assets\art\bg"
RAW = os.path.join(RAW_DIR, "house_room_c_raw.png")
SRC = os.path.join(RAW_DIR, "house_room_c_src.png")
OUT = os.path.join(BG_DIR, "house_room_c.png")

W, H = 640, 360

# ---- 交付 JSON（与游戏场景 ENTRIES 对齐） ----
DOORS = [
    {"id": "door_room_2f_left", "texture": "door_room_a.png", "rect": [102, 152, 128, 282]},
    {"id": "door_room_2f_right", "texture": "door_room_b.png", "rect": [514, 153, 539, 282]},
]
HOTSPOTS = [
    {"id": "door_stairs_2f_down", "rect": [15, 215, 98, 315]},
    {"id": "door_stairs_2f_up", "rect": [564, 215, 640, 315]},
]

# 中央粘贴盒：盒内保留 raw 非背景像素，盒外完全使用满帧底图（底图自带双楼梯/墙/地板/吊顶）
X0, X1, Y0, Y1 = 80, 562, 40, 299

# raw 深藏青背景判定（diorama 外围纯色底）
_BG = (35, 43, 52)
_TOL = 7


def _is_bg(px: tuple) -> bool:
    return all(abs(px[i] - _BG[i]) <= _TOL for i in range(3))


def build() -> Image.Image:
    base = Image.open(SRC).convert("RGB").resize((W, H), Image.LANCZOS)
    raw = Image.open(RAW).convert("RGB")

    mask = Image.new("L", (W, H), 0)
    mp = mask.load()
    rp = raw.load()
    for y in range(Y0, Y1):
        for x in range(X0, X1):
            if not _is_bg(rp[x, y]):
                mp[x, y] = 255
    mask = mask.filter(ImageFilter.GaussianBlur(1.2))

    out = Image.composite(raw, base, mask)
    return out


def main() -> None:
    out = build()
    assert out.size == (W, H) and out.mode == "RGB"
    out.save(OUT, format="PNG")
    print("room_c done ->", OUT)
    print("doors:", DOORS)
    print("hotspots:", HOTSPOTS)


if __name__ == "__main__":
    main()

# -*- coding: utf-8 -*-
"""房间 F（三楼阁楼走廊）背景重制。

- 以 raw F 为底，完全恢复 raw：去掉旧版补丁矩形与两个假门。
- 右侧 raw 门洞（door_room_3f，贴图 door_room_c.png）：保留 raw 门框，
  洞内填深色阴影；门扇由游戏 Sprite2D 叠加，背景不含门扇。
- 左侧 raw 门洞（hotspot door_stairs_3f_down，回 2F）：保留 raw 木门框，
  洞内改画成向下的楼梯间（踏步亮边 + 立面暗部，近宽远窄透视）。
输出 640×360 RGB 不透明 PNG。在 raw 目录执行：python build_house_room_f.py
"""
from PIL import Image, ImageDraw
import os

RAW_DIR = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
BG_DIR = r"E:\a code\Android_Project_Develop\game\assets\art\bg"

W, H = 640, 360

# 左侧门洞内沿（含 raw 门框，门垛不重绘）
LEFT = (38, 158, 61, 307)   # L, T, R, B（右下开区间）
# 右侧门洞内沿（门扇 rect 与之对齐；背景洞内填阴影）
RIGHT = (563, 158, 598, 310)


def _shade(c, f):
    return tuple(max(0, min(255, round(ch * f))) for ch in c)


def paint_stairwell(im: Image.Image, rect) -> None:
    """在洞内绘制向下楼梯间：上部深暗井壁，底部踏步近大远小、逐级收窄变暗。"""
    l, t, r, b = rect
    cx = (l + r) / 2
    px = im.load()

    # 井壁底色：上深下略亮（反照地板光）
    top = (30, 33, 34)
    bot = (39, 43, 42)
    for y in range(t, b):
        f = (y - t) / (b - t)
        base = tuple(round(top[i] + (bot[i] - top[i]) * f) for i in range(3))
        for x in range(l, r):
            px[x, y] = base

    # 踏步：5 级，靠门槛（近侧）最宽最亮，向井内（远侧）逐级变窄变暗、左右收拢成斜边
    steps = 5
    step_h = 12
    tread_top = (94, 88, 75)
    tread_body = (71, 66, 57)
    side = (25, 28, 29)
    for s in range(steps):
        y1 = b - s * step_h
        y0 = y1 - step_h
        hx = 11 - s * 1.1
        xl = max(round(cx - hx), l)
        xr = min(round(cx + hx), r)
        f = 1.0 - s * 0.11
        # 两侧井壁（随踏步收窄形成斜边）
        for y in range(y0, y1):
            for x in range(l, xl):
                px[x, y] = side
            for x in range(xr, r):
                px[x, y] = side
        # 立面暗部（踏步垂面），远侧更暗
        riser = tuple(round(c * f) for c in (30, 28, 24))
        for y in range(y0 + 3, y1):
            for x in range(xl, xr):
                px[x, y] = riser
        # 踏步顶面（亮边 3px，带木板明暗，远侧压暗）
        for x in range(xl, xr):
            px[x, y0] = _shade(tread_top, f)
            px[x, min(y0 + 1, y1 - 1)] = _shade(tread_body, f)
            px[x, min(y0 + 2, y1 - 1)] = _shade(tread_body, f * 0.85)


def paint_opening_shadow(im: Image.Image, rect) -> None:
    """右侧门洞内填深阴影（门扇盖住；防止 raw 缝隙透光）。"""
    l, t, r, b = rect
    d = ImageDraw.Draw(im)
    d.rectangle([l, t, r - 1, b - 1], fill=(32, 34, 35))
    px = im.load()
    for y in range(t, b):
        f = (y - t) / (b - t)
        base = (32, 34, 35)
        for x in range(l, r):
            edge = (x - l) / max(1, r - l - 1)
            px[x, y] = tuple(round(base[i] * (1.10 - 0.25 * edge) + 6 * f) for i in range(3))


def main() -> None:
    im = Image.open(os.path.join(RAW_DIR, "house_room_f_raw.png")).convert("RGB")
    paint_stairwell(im, LEFT)
    paint_opening_shadow(im, RIGHT)
    im.save(os.path.join(BG_DIR, "house_room_f.png"), format="PNG")
    print("room_f done")


if __name__ == "__main__":
    main()

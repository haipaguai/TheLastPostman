# -*- coding: utf-8 -*-
"""住宅背景重制共享工具：死色边缘中位色平铺扩展、旧门洞贴片封补、新门洞绘制。
被 build_house_room_a..g.py 复用；输出仍为 640×360 RGB 不透明 PNG。
"""
from PIL import Image, ImageDraw
import os
import random

BG_DIR = r"E:\a code\Android_Project_Develop\game\assets\art\bg"
RAW_DIR = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"

W, H = 640, 360


def load_raw(k: str) -> Image.Image:
    return Image.open(os.path.join(RAW_DIR, f"house_room_{k}_raw.png")).convert("RGB")


def save_bg(im: Image.Image, k: str) -> None:
    im.save(os.path.join(BG_DIR, f"house_room_{k}.png"), format="PNG")


def _median(seq):
    s = sorted(seq)
    return s[len(s) // 2]


def border_dead(im: Image.Image):
    px = im.load()
    rs, gs, bs = [], [], []
    for x in range(0, W, 8):
        for y in (0, H - 1):
            c = px[x, y]
            rs.append(c[0]); gs.append(c[1]); bs.append(c[2])
    for y in range(0, H, 8):
        for x in (0, W - 1):
            c = px[x, y]
            rs.append(c[0]); gs.append(c[1]); bs.append(c[2])
    return (_median(rs), _median(gs), _median(bs))


def _is_dead(c, dead, tol=24):
    return abs(c[0] - dead[0]) + abs(c[1] - dead[1]) + abs(c[2] - dead[2]) <= tol


def _reflect(i: int, n: int) -> int:
    if n <= 0:
        return 0
    m = 2 * n
    i = i % m
    return i if i < n else m - i


def _band_color(im, x0, x1, y0, y1):
    px = im.load()
    rs, gs, bs = [], [], []
    for y in range(y0, y1, 2):
        for x in range(x0, x1, 2):
            c = px[x, y]
            rs.append(c[0]); gs.append(c[1]); bs.append(c[2])
    return (_median(rs), _median(gs), _median(bs))


def extend_box(im: Image.Image, box, seed: int,
               side_l: int = 2, side_r: int = 2) -> None:
    """盒内向四边扩展：贴盒边墙列/墙行取色 + 程序化斑驳噪声（不复制室内家具/纹样）。
    左右带按边列（可向内偏移 side_l/side_r 避开立柱/柜框），顶带按边行；越靠外略压暗；
    底带循环重复室内中段地板行（不做镜像，避免人字对称纹），保留板缝。
    box=(l, r, t, b, base_y)；盒内已有内容（含楼梯）保留不动。
    """
    l, r, t, b, base_y = box
    px = im.load()
    dead = border_dead(im)
    rng = random.Random(seed)

    def avg_col(x):
        return [tuple(sum(px[xx, y][c] for xx in (x - 1, x, x + 1)) // 3
                       for c in range(3)) for y in range(H)]

    def mottle(c, dist: int):
        f = max(0.75, 1.0 - 0.025 * dist)
        out = []
        for ch in c:
            v = ch * f + rng.randint(-15, 15)
            if rng.random() < 0.22:
                v += rng.randint(-18, 18)
            out.append(max(0, min(255, round(v))))
        return tuple(out)

    lc = avg_col(min(l + side_l, r - 1))
    rc = avg_col(max(r - side_r, l + 1))
    # 左边条
    for x in range(0, l):
        for y in range(H):
            if _is_dead(px[x, y], dead):
                px[x, y] = mottle(lc[y], l - x)
    # 右边条
    for x in range(r + 1, W):
        for y in range(H):
            if _is_dead(px[x, y], dead):
                px[x, y] = mottle(rc[y], x - r)
    # 顶带：贴盒上墙行取色（均值三行）
    top_rows = []
    for y in range(t, min(t + 3, b)):
        top_rows.append([px[x, y] for x in range(W)])
    for y in range(0, t):
        for x in range(W):
            if _is_dead(px[x, y], dead):
                c = tuple(sum(row[x][i] for row in top_rows) // len(top_rows)
                          for i in range(3))
                px[x, y] = mottle(c, t - y)
    # 底带：循环重复室内中段地板行（不取镜像），保留板缝
    f0, f1 = max(base_y - 2, b - 30), b - 15
    fspan = f1 - f0 + 1
    for y in range(b + 1, H):
        sy = f0 + ((y - b - 1) % fspan)
        for x in range(W):
            if _is_dead(px[x, y], dead):
                c = px[x, sy]
                px[x, y] = tuple(max(0, min(255, ch + rng.randint(-5, 5))) for ch in c)


def extend_bottom_floor(im: Image.Image, floor_row: int, seed: int, swath: int = 16) -> None:
    """地板向下镜像铺到 y=360，保留板条横向结构。"""
    px = im.load()
    rng = random.Random(seed)
    for y in range(floor_row + 1, H):
        sy = floor_row - _reflect(y - floor_row - 1, swath)
        for x in range(W):
            c = px[x, sy]
            px[x, y] = tuple(max(0, min(255, ch + rng.randint(-4, 4))) for ch in c)


def cover_patch(im: Image.Image, rect, patch) -> None:
    """用 patch 干净墙面区块镜像贴片封补旧门洞。rect/patch=(x0,y0,x1,y1)。"""
    px = im.load()
    x0, y0, x1, y1 = rect
    px0, py0, px1, py1 = patch
    pw, ph = px1 - px0 + 1, py1 - py0 + 1
    for y in range(y0, y1 + 1):
        sy = py0 + _reflect(y - y0, ph)
        for x in range(x0, x1 + 1):
            sx = px0 + _reflect(x - x0, pw)
            px[x, y] = px[sx, sy]


def cover_flat(im: Image.Image, rect, band, seed: int = 7) -> None:
    """按行取 band 干净墙面的平均色封补旧门洞（保留墙面纵向明暗，不带墙纸纹样）。
    rect/band=(x0,y0,x1,y1)。
    """
    px = im.load()
    x0, y0, x1, y1 = rect
    bx0, by0, bx1, by1 = band
    rng = random.Random(seed)
    for y in range(y0, y1 + 1):
        cols = [px[x, y] for x in range(bx0, bx1, 2) if by0 <= y <= by1]
        if not cols:
            cols = [_band_color(im, bx0, bx1, by0, by1)]
        col = tuple(sum(c[i] for c in cols) // len(cols) for i in range(3))
        for x in range(x0, x1 + 1):
            px[x, y] = tuple(max(0, min(255, ch + rng.randint(-6, 6))) for ch in col)


def draw_door(im: Image.Image, cx: int, base: int,
              w: int = 38, h: int = 68,
              frame=(74, 55, 38), opening=(30, 32, 37)) -> None:
    """墙面开门洞：深色门内 + 木框；底边齐平墙脚线 base。"""
    top = base - h
    d = ImageDraw.Draw(im)
    half = w // 2
    fw = 4
    d.rectangle([cx - half, top, cx + half, base], fill=opening)
    d.rectangle([cx - half - fw, top - fw, cx - half - 1, base], fill=frame)
    d.rectangle([cx + half + 1, top - fw, cx + half + fw, base], fill=frame)
    d.rectangle([cx - half - fw, top - fw, cx + half + fw, top - 1], fill=frame)
    dark = tuple(max(0, ch - 22) for ch in frame)
    d.line([cx - half, top, cx - half, base], fill=dark)
    d.line([cx + half, top, cx + half, base], fill=dark)

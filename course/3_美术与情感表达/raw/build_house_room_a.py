# -*- coding: utf-8 -*-
"""
住宅关 一楼 A 客厅背景重制（640×360 RGB 不透明 PNG）。

布局：
- door_house_exit    出口门：保留 raw 左侧门洞门框，门扇由游戏 Sprite2D 叠加，
                     rect 贴满 raw 左洞口内沿 [46,134,108,251]。
- door_kitchen_house 厨房门：raw 告示牌墙面改画同风格木门框（复制 raw 左门框像素），
                     rect [146,134,208,251]，洞口底边落墙脚线 y≈250。
- door_stairs_1f_up  楼梯热区：楼梯保持原样，无门扇无门框。
- 右侧 raw 门洞完全抹平为干净墙面；告示牌残留补成四周同肌理斑驳墙面；挂铃只留 1 个；
  木地板向下铺到 y=360。

修补素材以 base64 内嵌（右墙 57×171、告示牌墙面 79×23），脚本自包含可复现。
用法：在本目录执行  python build_house_room_a.py
"""
import os
import io
import base64
from PIL import Image

RAW_DIR = os.path.dirname(os.path.abspath(__file__))
BG_DIR = r"E:\a code\Android_Project_Develop\game\assets\art\bg"
W, H = 640, 360

# ---- 门洞 / 热区坐标（背景坐标系，右/下开区间） ----
EXIT_RECT = [46, 134, 108, 251]      # door_house_exit
KITCHEN_RECT = [146, 134, 208, 251]  # door_kitchen_house
STAIRS_RECT = [320, 195, 440, 275]   # door_stairs_1f_up

# raw 左门框完整外框（含洞口），厨房门框复制它
FRAME_SRC = (40, 122, 113, 252)      # x0,y0,x1,y1 闭区间
FRAME_DX = 100                        # 左框 -> 厨房框 平移量

PATCH_BOX = (583, 105, 640, 276)
PATCH_B64 = (
    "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"
)

NOTICE_BOX = (136, 111, 215, 134)
NOTICE_B64 = (
    "iVBORw0KGgoAAAANSUhEUgAAAE8AAAAXCAIAAADFi4VLAAAIfklEQVR4nF1Y264kVw21vXd1n5PJkAwRElIED/CDfBRIPPEFfAMS"
    "n5AQhGAYJZnJuXRVbTtay97V3SnlTLrr4vJleXm59e9//pM1DTONUI3RHr97Wi5+MhXTEerDRVU0IkTxUeWhRVMbvICzIiH4CxUc"
    "JobzIWJ5wiNcBCfyCN6PA9bcYcIUN79bLl/1i7o96eP7VfYIk1h41fqiKufx0nx80mW3DrPDm7Vfv/tD6LuXdfvr3/7y/x8+PPbz"
    "fJOMbQ8RNV1f16f/vLcf/TzMFA7oq59+8pOrNtu6bapD3bv4yWRppuEm3iVMEYXyyEjxryFZooHPKvgPAUamgMHjTjzCS/iMuIPG"
    "cDVEhtpwEQ3jf8L8XlxXGHaLbZgNa4/d3nY9m4i2zf2/H/41fDM1QXbUEI6iRHxfegtbrXVpZ940QvT7y/KqLYRfAznPiPLh3swY"
    "n3g4nFP6Su+rrMEvQAnDZTlR2AqGARIkjPgoL8/hn08XdbEvzzZkW2TZEC2MNmEETE3AfzPRDjhEqDng4aKGe9Uy13qtQ4haeHi3"
    "zqrg7Cptxw07cCiWnlqjL4wGL2SVJm4RW8WgRCeyCyiv666m59Oy7RtiIxSOEh9x4gmkUY22HbU+PYeNdf3qrG9MXhEEMCU+JJqo"
    "7qKeb/WxOyMPYA2vR/0VReJLNP0i0mJ4SHz2xa863yer2IdNV23pOdOTVaw6pNOJzAyRKauSlnn+j6AY+45soiDKZNaLs2X5ynqL"
    "hDjvSZyHq63RL0yChjTTc2sLXHE3dUMx6YS4uoAQ0i9PbyubmslVCcdHk2bmHt3HLk2GtDWW4Ugy6OVIf1UjwZqZQamrKYH5WV6R"
    "HenWAO84QDL2pfeiBD5WyEVlsp+z8fFI3uQosA6x7zfgcog0Fn9I7Hx4CVlCWriKrCg1TsKYRse70Lo+hmoD2JEDWG/Wzg8Pptov"
    "+7622MzCG1im2GP2022L0WF4W3XO3gcHM7bhEiNGsjSymsyUdiZICDgCr8ySE9gqZRPnbIQOnEG1Vkdm+CoMCfPxgBkiQ3oiLES2"
    "7WVpC91jV+vhdDoRbekq0jc7v99jiA01Q2vMiBMcx9CYLjkorcrFsICDiNjGkIZEBgAFz0x03/dmXUUv22VZFrNs7OQ60tiscfE8"
    "8ovy0jhBQLctkFMJXXFGH5oOkZ92wBI19P27b/9p+mbbL4ajoYE5O8IdYfWWVNOH9g1Tjz1uKI1xxFzppCB4zFS0y6yLuDhGJbsM"
    "qAn8zbZHSdf1Yg14JO1eO2qO54Pbj+a+stdEKZj5hvQJcjbLnF3Dx+vuA9cdd6NhCZ/TIwDs80awVKIIPABXQbXpw5U9Sy3U9IlI"
    "fi5Ig/PQKpgUA5SZiXQzC419DI3orY0xItBd5fQNO6cCuZJhMVjSbEUORiCl7RJPjpgxB8Fubtp+9/s/ui/tH9+gs8wGG7tGHgNK"
    "211lE+lz6ifGbocG3zgpPbusJhk/IXTk2YlF7xZj+Bhk7xw4dBb4R/kx9yaTo7xZ2TnEQM5pHHx+cOWNFuEle1UklaNIWWRfxzA5"
    "MVQd0A4yi1U+MDbrQxaUINNJeHE8J6YOYM3enRqqzLC1eCT11lQ5xh5vhdPu3peTNcsaZppqct+wYMqVrO4xm4neyje7DWrJ0Xtg"
    "gSWimYRvezSMJswbEimPdPU4eqea3bM/8iXM8DyKk+ckOkp7B8ScW5hHmA4b4UbeIROH44ie5AWtUBA5aH5mvyAxGWx2bzVW3gc0"
    "QTxRx5h9/fa06Pjfi168B0gbzVkCg2NvchBM9t/2j022H7blk3zuxDNJdVaT9+HMDVchG5mbgvw0yb5GNc0cTVrudqqD1lqpMHY1"
    "0nGjZnPvyKlVVHJIGsJhCk+QEzpWpFvHqPHtzSK/+eLrj/652EniuSoQxxglZJm2fpKLyfis2ZP7GqWoaTOMtFB/1Ws3lm7rX40V"
    "FBiAWjdNWmoNNvNgtBZOAXSTT1xgK2Q7pQDJg+HPMiX2j4LTAKTMkH7qTTubsGRJHXwIQiqXMoSlDVQ8XEsyE/zJgIGZRAanrzgJ"
    "LJZnEzMJ8Qjdd/cBEPfWW2vujqFYq8Kx59VywZQXihwpQMfdqurpcm1TtUiBhmtnyapHxA4sjS7aCMXMFgV+rZ9JFpj9EfoabRjw"
    "BpFNJkjVHiXWj5fe6NBSSlMBXtfA0trzarEaQuI6VDoi/654qc8l4X55odLN6Qo7ADmEuu1iA/tvQwMhezZrIcTIHb/0EKzFWzTM"
    "kAjj7j517UzLsbxVA9BPnLdbvFmzRZf1so4xOiSNne2c9U8/aSF7fq651AjH12vQ16oWPQOgVUiwYbjv+3ay08fRXjd5+5i23MXb"
    "fYSSoTDL/d+vj1+2NclzKp2kxkQnJeQUG5Dds2GSrm9lCDPD/EC+YZ1RI4WSf5Lx2VMmbtcJfqPS7uE7uelYuUpO1nf0a8jw5dkj"
    "nn/c4zlkmy2vc1pOD4nQ/hSLX2JrTTppCQGWKBvAOFur7EMf3jHk4eaNzjwtC6TPYHgIs569PkI00BVYm89RSx59cUjMez5MHKS8"
    "dsjSdVlgefi+7/t6eTom7e1BSGMQ9hC/9GWzfohwhgwqgiupGiYpFUMWSZYUSjWSYoL7NZlvXp0lvH7KjNcsLnxfU0HBnccUQbWq"
    "V7eL8xcMzAzdxff1xd3PD2f0rbQxtnaXIMWEyX4R6WrocrCzU9nmppyZV8tN9U5MTbe5rLAm1XMJgrn9HkJXbp/PlemwwN8D7nb8"
    "2cB3Wj0XchzZF2Wu3uAQNXDWpJ09dzife+VhkEfHbkxbKtHcNbBCj8AvNTTHt2CtqOzmjyIE6FREx09sTFV+8RiHEpobcyWCX0Ch"
    "MwMJkCSL3NGIs6lfJ7Lumnp2D6IiuPiLCSgW03Tukr8gAvkZ7cM0NNzk3foAAAAASUVORK5CYII="
)


def _smooth(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def paste_patch(im, box, b64: str, feather: int = 4) -> None:
    """内嵌修补素材贴入 box；上/左/右三边羽化过渡，底边藏在门框顶梁下不羽化。
    feather=0 时直接硬贴（用于右墙整块替换）。"""
    patch = Image.open(io.BytesIO(base64.b64decode(b64))).convert("RGB")
    if feather <= 0:
        im.paste(patch, (box[0], box[1]))
        return
    px = im.load()
    nx0, ny0, nx1, ny1 = box
    ppx = patch.load()
    for y in range(ny0, ny1):
        vy = _smooth((y - ny0) / feather)
        for x in range(nx0, nx1):
            vx = _smooth((x - nx0) / feather) * _smooth((nx1 - 1 - x) / feather)
            a = vx * vy
            if a <= 0:
                continue
            t = ppx[x - nx0, y - ny0]
            o = px[x, y]
            px[x, y] = tuple(round(o[i] * (1 - a) + t[i] * a) for i in range(3))


def extend_floor(im, row0: int, band: tuple) -> None:
    """木地板向下铺到 H：循环复制中段地板行（不做镜像），越往下略压暗，保留板缝。"""
    px = im.load()
    b0, b1 = band
    span = b1 - b0 + 1
    for y in range(row0, H):
        sy = b0 + (y - row0) % span
        f = 1.0 - 0.08 * (y - row0) / max(1, H - row0)
        for x in range(W):
            c = px[x, sy]
            px[x, y] = tuple(max(0, min(255, round(ch * f))) for ch in c)


def main() -> None:
    im = Image.open(os.path.join(RAW_DIR, "house_room_a_raw.png")).convert("RGB")
    px = im.load()

    # 1) 右侧 raw 门洞：内嵌修补素材抹成连续墙面，挂铃 x<=568 保留不动
    paste_patch(im, PATCH_BOX, PATCH_B64, feather=0)

    # 2) 告示牌残留：内嵌墙面素材羽化补成四周同肌理斑驳（梁体/洞口随后续门框覆盖）
    paste_patch(im, NOTICE_BOX, NOTICE_B64, feather=5)

    # 3) 复制 raw 左门框到厨房位置（同风格同配色旧化木纹）
    fx0, fy0, fx1, fy1 = FRAME_SRC
    for y in range(fy0, fy1 + 1):
        for x in range(fx0, fx1 + 1):
            px[x + FRAME_DX, y] = px[x, y]

    # 4) 厨房洞口重填深色门内阴影（盖住复制过来的旧室内杂物）
    kx0, ky0, kx1, ky1 = KITCHEN_RECT
    for y in range(ky0, ky1):
        for x in range(kx0, kx1):
            # 取自 raw 左洞口同高度的暗部
            px[x, y] = px[x - FRAME_DX, y]

    # 5) 木地板向下延续到 y=360
    extend_floor(im, 320, (274, 319))

    os.makedirs(BG_DIR, exist_ok=True)
    im.save(os.path.join(BG_DIR, "house_room_a.png"), format="PNG")
    print("room_a done", im.size)


if __name__ == "__main__":
    main()

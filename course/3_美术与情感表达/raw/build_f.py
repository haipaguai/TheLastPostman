# -*- coding: utf-8 -*-
import os
from PIL import Image
from collections import deque

RAW = r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART = r"E:\a code\Android_Project_Develop\game\assets\art"

def load_rgba(name):
    return Image.open(os.path.join(RAW, name)).convert("RGBA")

def bg_key(im, thresh=32):
    """Remove border-connected background similar to border color. Returns RGBA."""
    im = im.copy()
    w,h = im.size
    px = im.load()
    # estimate bg color from border pixels that are blank
    seeds=[]
    rs=gs=bs=n=0
    for x in range(w):
        for y in (0,h-1):
            r,g,b,a=px[x,y]
            if a<20:
                rs+=r; gs+=g; bs+=b; n+=1
    if n==0:
        for x in range(w):
            for y in (0,h-1):
                r,g,b,a=px[x,y]; rs+=r;gs+=g;bs+=b;n+=1
    bg=(rs/n,gs/n,bs/n)
    def is_bg(c):
        return abs(c[0]-bg[0])<thresh and abs(c[1]-bg[1])<thresh and abs(c[2]-bg[2])<thresh
    visited=[[False]*w for _ in range(h)]
    dq=deque()
    for x in range(w):
        for y in (0,h-1):
            r,g,b,a=px[x,y]
            if a<20 or is_bg((r,g,b)):
                visited[y][x]=True; dq.append((x,y))
    for y in range(h):
        for x in (0,w-1):
            r,g,b,a=px[x,y]
            if not visited[y][x] and (a<20 or is_bg((r,g,b))):
                visited[y][x]=True; dq.append((x,y))
    while dq:
        x,y=dq.popleft()
        for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
            nx,ny=x+dx,y+dy
            if 0<=nx<w and 0<=ny<h and not visited[ny][nx]:
                r,g,b,a=px[nx,ny]
                if a<20 or is_bg((r,g,b)):
                    visited[ny][nx]=True; dq.append((nx,ny))
    for y in range(h):
        for x in range(w):
            if visited[y][x]:
                r,g,b,a=px[x,y]
                px[x,y]=(r,g,b,0)
            else:
                r,g,b,a=px[x,y]
                if a<30:
                    px[x,y]=(r,g,b,0)
    return im

def bbox(im):
    w,h=im.size; px=im.load()
    xs=[]; ys=[]
    for y in range(h):
        for x in range(w):
            if px[x,y][3]>0:
                xs.append(x); ys.append(y)
    if not xs: return None
    return min(xs),min(ys),max(xs)+1,max(ys)+1

def crop_subject(im):
    b=bbox(im)
    if b is None: return im
    return im.crop(b)

def fit_pad(src, tw, th, preserve=True):
    """Nearest resize to fit target; transparent canvas centered."""
    sw,sh=src.size
    if preserve:
        s=min(tw/sw, th/sh)
        nw=max(1,round(sw*s)); nh=max(1,round(sh*s))
    else:
        nw,nh=tw,th
    r=src.resize((nw,nh), Image.NEAREST)
    canvas=Image.new("RGBA",(tw,th),(0,0,0,0))
    canvas.paste(r,((tw-nw)//2,(th-nh)//2),r)
    return canvas

def save(im, rel):
    p=os.path.join(ART,rel)
    os.makedirs(os.path.dirname(p),exist_ok=True)
    im.save(p,"PNG")
    return p

# ---------- F02 shed_collapsed 96x64 ----------
im=bg_key(load_rgba("shed_collapsed_raw.png"))
im=crop_subject(im)
save(fit_pad(im,96,64), "props/forest/shed_collapsed.png")

# ---------- F03 plank 32x16 ----------
im=bg_key(load_rgba("plank_raw.png"),thresh=40)
im=crop_subject(im)
save(fit_pad(im,32,16), "props/forest/plank.png")

# ---------- F04/F05 bridge side by side, split halves ----------
im=bg_key(load_rgba("bridge_broken_repaired_raw.png"),thresh=40)
w,h=im.size
left=im.crop((0,0,w//2,h)); right=im.crop((w//2,0,w,h))
left=crop_subject(left); right=crop_subject(right)
save(fit_pad(left,96,48), "props/forest/bridge_broken.png")
save(fit_pad(right,96,48), "props/forest/bridge_repaired.png")

# ---------- F06 port_sign 48x16 ----------
im=bg_key(load_rgba("port_sign_raw.png"),thresh=40)
im=crop_subject(im)
save(fit_pad(im,48,16), "props/forest/port_sign.png")

# ---------- F07 bowl 16x16 ----------
im=bg_key(load_rgba("bowl_raw.png"),thresh=40)
im=crop_subject(im)
save(fit_pad(im,16,16), "props/forest/bowl.png")

# ---------- F09 rain_drop 4x8 ----------
im=bg_key(load_rgba("rain_drop_raw.png"),thresh=40)
im=crop_subject(im)
rs=im.resize((2,8), Image.NEAREST)
rain=Image.new("RGBA",(4,8),(0,0,0,0))
rain.paste(rs,(1,0),rs)
save(rain, "fx/rain_drop.png")

# ---------- F08 forest_bg 640x360 opaque ----------
im=Image.open(os.path.join(RAW,"forest_bg_raw.png")).convert("RGB")
im=im.resize((640,360), Image.NEAREST)
save(im, "bg/forest_bg.png")

print("props done")

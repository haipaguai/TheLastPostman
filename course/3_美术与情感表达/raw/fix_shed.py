# -*- coding: utf-8 -*-
import os, statistics
from PIL import Image
from collections import deque

RAW=r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART=r"E:\a code\Android_Project_Develop\game\assets\art"
src=Image.open(os.path.join(RAW,"shed_collapsed_raw.png")).convert("RGBA")
w,h=src.size; px=src.load()

# bg reference from light blue-gray cluster
rs=[];gs=[];bs=[]
for y in range(h):
    for x in range(w):
        r,g,b,a=px[x,y]
        if a>0 and 115<=r<=165 and 145<=g<=185 and 145<=b<=185 and b>=r-2 and g>=r-2:
            rs.append(r);gs.append(g);bs.append(b)
ref=(statistics.median(rs),statistics.median(gs),statistics.median(bs))
def dist(c): return abs(c[0]-ref[0])+abs(c[1]-ref[1])+abs(c[2]-ref[2])

# global key (clear enclosed pockets) + drop semi-transparent bg halo
removed=0
for y in range(h):
    for x in range(w):
        r,g,b,a=px[x,y]
        if a>0 and (dist((r,g,b))<=30 or (a<220 and dist((r,g,b))<=45)):
            px[x,y]=(r,g,b,0); removed+=1

# connected-component filter: keep only components >=30 px (drop detached bg specks)
seen=[[False]*w for _ in range(h)]
for y in range(h):
    for x in range(w):
        if px[x,y][3]>0 and not seen[y][x]:
            dq=deque([(x,y)]); seen[y][x]=True; pts=[]
            while dq:
                cx,cy=dq.popleft(); pts.append((cx,cy))
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx,ny=cx+dx,cy+dy
                    if 0<=nx<w and 0<=ny<h and not seen[ny][nx] and px[nx,ny][3]>0:
                        seen[ny][nx]=True; dq.append((nx,ny))
            if len(pts)<30:
                for cx,cy in pts: px[cx,cy]=(px[cx,cy][0],px[cx,cy][1],px[cx,cy][2],0)

# crop subject bbox
xs=[];ys=[]
for y in range(h):
    for x in range(w):
        if px[x,y][3]>0: xs.append(x);ys.append(y)
x0,y0,x1,y1=min(xs),min(ys),max(xs)+1,max(ys)+1
crop=src.crop((x0,y0,x1,y1))
sw,sh=crop.size
s=min(96/sw,64/sh); nw=round(sw*s); nh=round(sh*s)
crop=crop.resize((nw,nh),Image.NEAREST)
out=Image.new("RGBA",(96,64),(0,0,0,0))
out.paste(crop,((96-nw)//2,(64-nh)//2),crop)

# verify
op=out.load(); W,H=out.size
res=0
for y in range(H):
    for x in range(W):
        r,g,b,a=op[x,y]
        if a>0 and dist((r,g,b))<=30: res+=1
corners=[op[0,0][3],op[W-1,0][3],op[0,H-1][3],op[W-1,H-1][3]]
print("removed",removed,"out",out.size,out.mode,"resid_bg",res,"corners",corners,
      "bbox",(min(xs),min(ys),max(xs),max(ys)))
p=os.path.join(ART,"props","forest","shed_collapsed.png")
out.save(p,"PNG")
print("saved",p,os.path.getsize(p),"B")

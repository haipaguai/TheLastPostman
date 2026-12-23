# -*- coding: utf-8 -*-
import os
from PIL import Image

RAW=r"E:\a code\Android_Project_Develop\course\3_美术与情感表达\raw"
ART=r"E:\a code\Android_Project_Develop\game\assets\art"

im=Image.open(os.path.join(RAW,"forest_tileset_raw.png")).convert("RGBA")
w,h=im.size; px=im.load()
mask=[[px[x,y][3]>0 for x in range(w)] for y in range(h)]

def bands(proj):
    res=[]; s=None
    for i,v in enumerate(proj):
        if v>0 and s is None: s=i
        elif v==0 and s is not None: res.append((s,i-1)); s=None
    if s is not None: res.append((s,len(proj)-1))
    return res

rowproj=[sum(mask[y]) for y in range(h)]
rbands=bands(rowproj)
cells=[]  # (row, x0,y0,x1,y1)
for ri,(y0,y1) in enumerate(rbands):
    colproj=[sum(mask[y][x] for y in range(y0,y1+1)) for x in range(w)]
    for (x0,x1) in bands(colproj):
        sub=[[mask[y][x] for x in range(x0,x1+1)] for y in range(y0,y1+1)]
        sproj=[sum(row) for row in sub]
        for (sy0,sy1) in bands(sproj):
            ys=[y for y in range(y0+sy0,y0+sy1+1) if any(mask[y][x] for x in range(x0,x1+1))]
            if not ys: continue
            yy0,yy1=min(ys),max(ys)
            if (x1-x0+1)*(yy1-yy0+1) < 1500:  # noise speck
                continue
            cells.append((ri,x0,yy0,x1,yy1))

print("cells:",len(cells))
for c in cells:
    ri,x0,y0,x1,y1=c
    print(" row",ri,"bbox",x0,y0,x1,y1,"w",x1-x0+1,"h",y1-y0+1)

# select per row
sel=[]
# row0 keep all props
for c in cells:
    if c[0]==0: sel.append(c)
# row1 grass first3, row2 dirt first3, row3 water first3, row4 bridge 2
for ri,n in ((1,3),(2,3),(3,3),(4,2)):
    rowc=[c for c in cells if c[0]==ri]
    sel.extend(rowc[:n])

# render into 256x128
out=Image.new("RGBA",(256,128),(0,0,0,0))
for idx,c in enumerate(sel):
    ri,x0,y0,x1,y1=c
    tile=im.crop((x0,y0,x1+1,y1+1))
    tw,th=tile.size
    aspect=tw/th
    if 0.8<=aspect<=1.25:
        tile=tile.resize((32,32),Image.NEAREST)
    else:
        s=min(32/tw,32/th); nw=max(1,round(tw*s)); nh=max(1,round(th*s))
        tile=tile.resize((nw,nh),Image.NEAREST)
    cx=(idx%8)*32; cy=(idx//8)*32
    out.paste(tile,(cx+(32-tile.width)//2, cy+(32-tile.height)//2),tile)

p=os.path.join(ART,"tiles","forest","forest_tileset.png")
os.makedirs(os.path.dirname(p),exist_ok=True)
out.save(p,"PNG")
print("saved",p,out.size)

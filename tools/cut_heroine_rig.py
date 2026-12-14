# Cuts the heroine's idle picture into cutout pieces (one drawing, so every
# pose stays the same girl). Holes behind moving parts are filled by inpaint.
import sys, json, os
import numpy as np, cv2
from PIL import Image, ImageDraw
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
im = np.array(Image.open(src).convert("RGBA"))
H, W = im.shape[:2]
def mask(poly, grow=0):
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon(poly, fill=255)
    a = np.array(m)
    if grow: a = cv2.dilate(a, np.ones((grow*2+1,)*2, np.uint8))
    return a > 0
HEAD = [(60,208),(56,160),(66,100),(78,55),(104,22),(140,6),(190,12),(232,32),(252,75),(258,140),(266,175),(258,202),(232,203),(214,192),(206,180),(150,180),(138,194),(118,210),(90,212)]
BODY = [(132,180),(224,180),(232,200),(246,228),(250,258),(232,282),(222,300),(236,340),(244,400),(246,428),(205,430),(170,432),(150,430),(104,430),(108,400),(122,345),(132,306),(110,280),(100,250),(104,222),(118,198)]
LEG_F = [(136,412),(163,412),(165,440),(164,470),(162,519),(115,520),(115,509),(121,494),(128,474),(132,452),(134,440)]
LEG_B = [(189,412),(211,412),(212,440),(215,464),(229,489),(246,499),(254,511),(251,520),(188,520),(188,490),(186,460),(187,440)]
CAPE_HULL = [(118,180),(232,180),(258,205),(268,262),(300,350),(340,476),(262,476),(205,466),(170,460),(118,466),(74,490),(32,482),(72,385),(92,262),(104,206)]
alpha = im[:,:,3] > 8
mh, mb, mf, mk = mask(HEAD), mask(BODY), mask(LEG_F), mask(LEG_B)
def save(name, rgba, pivot):
    ys, xs = np.nonzero(rgba[:,:,3] > 4)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max()+1, ys.max()+1
    Image.fromarray(rgba[y0:y1, x0:x1]).save(f"{out}/{name}.png")
    return {"name": name, "pos": [int(x0), int(y0)], "pivot": list(pivot)}
def piece(m):
    p = im.copy(); p[:,:,3] = np.where(m, p[:,:,3], 0); return p
def fill(p, hole, keep):
    # inpaint colour into `hole`, made opaque; `keep` = pixels used as source
    rgb = cv2.cvtColor(p[:,:,:3], cv2.COLOR_RGB2BGR)
    known = (p[:,:,3] > 200) & keep
    h = (hole & ~known).astype(np.uint8)*255
    rgb = cv2.inpaint(rgb, h, 7, cv2.INPAINT_TELEA)
    rgb = cv2.inpaint(rgb, h, 7, cv2.INPAINT_TELEA)
    p[:,:,:3] = cv2.cvtColor(rgb, cv2.COLOR_BGR2RGB)
    p[:,:,3] = np.where(hole, 255, p[:,:,3]); return p
hull = mask(CAPE_HULL); lost = alpha & ~(mh|mb|mf|mk|hull); print("lost px", int(lost.sum())); Image.fromarray((lost*255).astype(np.uint8)).save(f"{out}/lost.png")
meta = []
# cape: everything that is not head/body/legs inside the cape hull, interior filled
hull = mask(CAPE_HULL)
cape_src = alpha & hull & ~mh & ~mb & ~mf & ~mk
cape = piece(cape_src | (hull & ~cape_src))
cape[:,:,3] = np.where(cape_src, im[:,:,3], 0)
cape = fill(cape, hull & ~cape_src, cape_src)
meta.append(save("cape", cape, (178,188)))
# legs: drawn behind the body, their top tucked under the skirt
meta.append(save("leg_back", piece(alpha & mk), (200,420)))
meta.append(save("leg_front", piece(alpha & mf), (149,420)))
# body: torso + arms + skirt
meta.append(save("body", piece(alpha & mb & ~mh), (176,425)))
meta.append(save("head", piece(alpha & mh), (178,182)))
json.dump(meta, open(f"{out}/meta.json","w"), indent=1)
print(json.dumps(meta))


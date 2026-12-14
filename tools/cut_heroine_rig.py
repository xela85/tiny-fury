# Cuts a painted heroine picture into cutout pieces. Layers are listed back to
# front; each keeps the pixels of its polygon minus the layers in front of it,
# and the holes left inside its polygon are filled (median colour + inpaint).
import sys, json, os
import numpy as np, cv2
from PIL import Image, ImageDraw
src, out, spec = sys.argv[1], sys.argv[2], json.load(open(sys.argv[3]))
os.makedirs(out, exist_ok=True)
im = np.array(Image.open(src).convert("RGBA")); H, W = im.shape[:2]
alpha = im[:,:,3] > 8
def mask(poly):
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon([tuple(p) for p in poly], fill=255)
    return np.array(m) > 0
layers = spec["layers"]
masks = [mask(l["poly"]) for l in layers]
union = np.zeros_like(alpha)
for m in masks: union |= m
lost = alpha & ~union; print("lost px", int(lost.sum()))
Image.fromarray((lost*255).astype(np.uint8)).save(f"{out}/lost.png")
meta = []
for i, l in enumerate(layers):
    front = np.zeros_like(alpha)
    for m in masks[i+1:]: front |= m
    own = alpha & masks[i] & ~front
    if l.get("keep_all"): own = alpha & masks[i]
    p = im.copy(); p[:,:,3] = np.where(own, p[:,:,3], 0)
    hole = masks[i] & front & ~own if l.get("fill", True) else np.zeros_like(alpha)
    # only fill holes inside the picture's silhouette
    hole &= cv2.dilate(alpha.astype(np.uint8), np.ones((5,5),np.uint8)) > 0
    if hole.any():
        rgb = cv2.cvtColor(p[:,:,:3], cv2.COLOR_RGB2BGR)
        known = own & (p[:,:,3] > 200) & (rgb.sum(axis=2) > 180)
        h = hole.astype(np.uint8)
        rgb[h > 0] = np.median(rgb[known], axis=0).astype(np.uint8)
        band = (h > 0) & (cv2.dilate((h == 0).astype(np.uint8), np.ones((11,11),np.uint8)) > 0)
        rgb = cv2.inpaint(rgb, band.astype(np.uint8)*255, 5, cv2.INPAINT_TELEA)
        blur = cv2.GaussianBlur(rgb, (0,0), 2)
        rgb = np.where(h[...,None] > 0, blur, rgb).astype(np.uint8)
        p[:,:,:3] = cv2.cvtColor(rgb, cv2.COLOR_BGR2RGB)
        p[:,:,3] = np.where(hole, 255, p[:,:,3])
    ys, xs = np.nonzero(p[:,:,3] > 4)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max()+1, ys.max()+1
    Image.fromarray(p[y0:y1, x0:x1]).save(f"{out}/{l['name']}.png")
    meta.append({"name": l["name"], "pos": [int(x0), int(y0)], "pivot": l["pivot"]})
json.dump(meta, open(f"{out}/meta.json","w"), indent=1)
print(json.dumps(meta))

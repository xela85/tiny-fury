"""Cut each painted enemy into skeleton pieces (tools/enemy_rigs.json) and render
walk / jump / attack GIF previews of the cutout animation.
usage (repo root): python tools/preview_enemy_rigs.py <outdir> [name ...]
Writes <outdir>/parts/<name>/*.png + meta.json and <outdir>/rig_<anim>.gif."""
import json, math, sys
from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageDraw

SPEC = json.load(open("tools/enemy_rigs.json", encoding="utf-8"))
OUT = Path(sys.argv[1])
NAMES = [a for a in sys.argv[2:] if not a.startswith("--")] or list(SPEC)
PAD, CELL = 260, 250
FRAMES = {"walk": 16, "jump": 30, "attack": 30}


def source(name):
    d = Path("assets/ai") / name
    if "src" in SPEC[name]:
        return Path(SPEC[name]["src"])
    return next(d / f for f in ("idle.png", "walk_1.png", "fly_1.png") if (d / f).exists())


def mask(size, poly):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).polygon([tuple(p) for p in poly], fill=255)
    return np.array(m) > 0


# parts the klein picture really removed (tools/rig_fill/); the others keep the flat repaint
FILLED = {"glacier": ("trunk",), "ankylosaure": ("leg",)}


def keyed(rgb):
    """RGBA of a picture on a flat background (colour = median of the border)."""
    border = np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]])
    dist = np.linalg.norm(rgb.astype(np.float32) - np.median(border, axis=0), axis=2)
    a = np.clip((dist - 60) * 4, 0, 255).astype(np.uint8)
    return np.dstack([rgb, a])


def cut(name):
    spec = SPEC[name]
    im = np.array(Image.open(source(name)).convert("RGBA"))
    size = (im.shape[1], im.shape[0])
    for poly in spec.get("erase", []):
        im[mask(size, poly), 3] = 0
    alpha = im[..., 3] > 8
    masks = [mask(size, p[5]) for p in spec["parts"]]
    body_poly = mask(size, spec["body"])
    union, front = np.zeros_like(alpha), np.zeros_like(alpha)
    for part, m in zip(spec["parts"], masks):
        union |= m
        if part[3] == "front":
            front |= m
    body = im.copy()
    keep = alpha & (~union | body_poly)
    body[..., 3] = np.where(keep, body[..., 3], 0)
    hole = keep & front  # body hidden under a front piece: repaint it
    if hole.any():
        known = keep & ~hole & (body[..., :3].sum(axis=2) > 200) & (body[..., 3] > 200)
        _, labels = cv2.distanceTransformWithLabels((~known).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
        colours = np.zeros((labels.max() + 1, 3), np.uint8)
        colours[labels[known]] = body[..., :3][known]
        fill = cv2.GaussianBlur(colours[labels], (0, 0), 5)
        body[..., :3] = np.where(hole[..., None], fill, body[..., :3])
    fill = Path("tools/rig_fill") / f"{name}.png"
    if fill.exists():
        under = np.zeros_like(alpha)
        for part, m in zip(spec["parts"], masks):
            if part[1] in FILLED.get(name, ("arm",)):
                under |= m
        patch = keyed(np.array(Image.open(fill).convert("RGB")))
        body = np.where(under[..., None], patch, body)
    pieces = []
    for (pname, role, phase, layer, pivot, _), m in zip(spec["parts"], masks):
        p = im.copy()
        p[..., 3] = np.where(alpha & m, p[..., 3], 0)
        pieces.append((pname, role, phase, layer, pivot, p))
    folder = OUT / "parts" / name
    folder.mkdir(parents=True, exist_ok=True)
    body = tidy(body)
    pieces = [(*p[:5], tidy(p[5])) for p in pieces]
    Image.fromarray(body).save(folder / "body.png")
    for pname, *_, p in pieces:
        Image.fromarray(p).save(folder / f"{pname}.png")
    json.dump([{"name": p[0], "role": p[1], "phase": p[2], "layer": p[3], "pivot": p[4]} for p in pieces],
              open(folder / "meta.json", "w"), indent=1)
    return body, pieces


def tidy(rgba):
    """Drop the slivers a polygon leaves behind (tiny islands)."""
    solid = (rgba[..., 3] > 8).astype(np.uint8)
    n, labels, stats, _ = cv2.connectedComponentsWithStats(solid)
    if n > 2:
        areas = stats[1:, cv2.CC_STAT_AREA]
        for k, area in enumerate(areas, 1):
            if area < 0.06 * areas.max():
                rgba[labels == k, 3] = 0
    return rgba


def turn(pivot, deg=0.0, dx=0.0, dy=0.0, sx=1.0, sy=1.0):
    """3x3: scale then rotate (clockwise, degrees) around pivot, then move."""
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    to = np.array([[1, 0, -pivot[0]], [0, 1, -pivot[1]], [0, 0, 1]], float)
    rs = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0], [0, 0, 1]], float)
    back = np.array([[1, 0, pivot[0] + dx], [0, 1, pivot[1] + dy], [0, 0, 1]], float)
    return back @ rs @ to


def keys(t, values):
    """Smooth loop through equally spaced key values, t in 0..1."""
    n = len(values)
    i = int(t * n) % n
    f = t * n - int(t * n)
    f = f * f * (3 - 2 * f)
    return values[i] * (1 - f) + values[(i + 1) % n] * f


def track(t, times, values):
    """Keyframes at uneven times (smooth in and out of each key)."""
    for i in range(1, len(times)):
        if t <= times[i]:
            f = (t - times[i - 1]) / (times[i] - times[i - 1])
            f = f * f * (3 - 2 * f)
            return values[i - 1] * (1 - f) + values[i] * f
    return values[-1]


def pose(name, anim, t, role, phase, h):
    """Pose of one joint: kwargs of turn(). Characters face LEFT (negative = forward)."""
    u = h / 400.0  # pixel unit
    w = t * math.tau
    crab, flyer = name.startswith("crab"), name in ("pterodactyl", "krakoukass")
    side = -1 if phase == -1 else 1
    off = math.pi if phase == 1 else 0.0
    if anim == "walk":
        if flyer:
            if role == "wing":
                return dict(deg=side * 28 * math.sin(w), sy=1 - 0.12 * max(0, math.cos(w)))
            if role == "root":
                return dict(dy=14 * u * math.sin(w))
            if role == "leg":
                return dict(deg=8 * math.sin(w - 1))
            return dict(deg=3 * math.sin(w - 0.8))
        if role == "leg":
            amp = 7 if crab else (13 if name in ("glacier", "ankylosaure", "nuagosaure") else 18)
            return dict(deg=amp * math.sin(w + off), dy=-(16 if not crab else 12) * u * max(0, math.cos(w + off)))
        if role == "root":
            return dict()
        if role == "body":
            return dict(dy=-7 * u * abs(math.sin(w)), deg=2 * math.sin(w) if crab else 0.8 * math.sin(2 * w))
        return {"arm": dict(deg=14 * math.sin(w + off + math.pi)), "tail": dict(deg=10 * math.sin(w - 1)),
                "head": dict(deg=3 * math.sin(2 * w - 0.5)), "claw": dict(deg=side * 8 * math.sin(2 * w)),
                "trunk": dict(deg=9 * math.sin(w - 0.7)), "ear": dict(sx=1 - 0.1 * abs(math.sin(w))),
                "crown": dict(deg=3 * math.sin(w - 1))}.get(role, dict())
    # jump and attack: long anticipation, very fast move, squash on impact, settle
    if anim == "jump":
        # rest, deep crouch, take off, apex, falling, landing, rebound, rest
        def j(*v):
            return track(t, (0, .2, .3, .5, .68, .77, .87, 1), v)
        if role == "root":
            sy = j(1, .72, 1.2, 1.02, 1.1, .7, 1.08, 1)
            return dict(dy=j(0, 0, -50, -170, -90, 0, -10, 0) * u, sy=sy, sx=1 + (1 - sy) * .7)
        if role == "body":
            return dict(deg=j(0, 6, -9, -4, 3, 5, -2, 0))
        if role == "leg":
            fwd = 1 if phase == 0 else -1
            return dict(deg=fwd * j(0, 6, -12, 24, -8, 4, 0, 0), dy=j(0, 0, 0, -22, 0, 0, 0, 0) * u)
        if role == "arm":
            return dict(deg=(side if phase != 0 else 1) * j(0, -18, 16, 30, 20, -12, 4, 0))
        if role in ("wing", "claw"):
            return dict(deg=side * j(0, -18, 20, 32, 14, -16, 4, 0))
        return {"tail": dict(deg=j(0, -14, 10, 20, -6, -18, 8, 0)), "head": dict(deg=j(0, 9, -10, -4, 5, 11, -5, 0)),
                "trunk": dict(deg=j(0, -10, 14, 30, 18, -14, 6, 0)), "ear": dict(deg=j(0, -8, 10, 22, 16, -12, 4, 0)),
                "crown": dict(dy=j(0, 6, 4, -12, -30, 10, -4, 0) * u)}.get(role, dict())

    # attack: rest, wind up, hold, strike, impact, hold, recover, rest
    def k(*v):
        return track(t, (0, .28, .42, .52, .6, .74, .9, 1), v)
    if role == "root":
        sy = k(1, .86, .82, 1.1, .8, .98, 1.03, 1)
        if flyer:
            return dict(dx=k(0, 50, 60, -80, -120, -100, 10, 0) * u, dy=k(0, -55, -70, 40, 110, 80, -10, 0) * u)
        return dict(dx=k(0, 45, 55, -75, -110, -95, -15, 0) * u, dy=k(0, 0, 0, -45, 0, 0, 0, 0) * u,
                    sy=sy, sx=1 + (1 - sy) * .7)
    if role == "body":
        return dict(deg=0 if crab else k(0, 11, 14, -13, -17, -12, 3, 0))
    if role == "leg":
        lift = k(0, -6, -8, 26, -10, -6, 0, 0) if phase == 0 else k(0, 6, 8, -18, 12, 8, 0, 0)
        return dict(deg=lift * (0.4 if crab else 1.0))
    if role == "claw":
        return dict(deg=-side * k(0, -26, -34, 20, 34, 24, -4, 0), dy=k(0, -16, -24, -6, 8, 4, 0, 0) * u)
    if role == "arm":
        swing = k(0, -22, -28, 24, 32, 24, -4, 0)
        return dict(deg=swing if phase == 0 else (side if phase == -1 else 1) * swing * 0.75)
    if role == "wing":
        return dict(deg=side * k(0, 34, 42, -26, -36, -24, 10, 0))
    return {"head": dict(deg=k(0, 12, 15, -15, -18, -11, 4, 0)), "tail": dict(deg=k(0, -20, -26, 24, 30, 18, -8, 0)),
            "trunk": dict(deg=k(0, -12, -16, 30, 36, 24, -4, 0)), "ear": dict(deg=k(0, -12, -16, 18, 22, 12, -4, 0)),
            "crown": dict(deg=k(0, 8, 10, -10, -16, -8, 4, 0), dy=k(0, 0, 0, -10, -22, 0, 0, 0) * u)}.get(role, dict())


def warp(rgba, matrix, size):
    a = rgba.astype(np.float32) / 255.0
    a[..., :3] *= a[..., 3:]
    return cv2.warpAffine(a, matrix[:2], size, flags=cv2.INTER_LINEAR)


def render(name, anim, t, body, pieces):
    h, w = body.shape[:2]
    size = (w + 2 * PAD, h + 2 * PAD)
    foot = (w / 2, h)
    origin = np.array([[1, 0, PAD], [0, 1, PAD], [0, 0, 1]], float)
    root = origin @ turn(foot, **pose(name, anim, t, "root", 0, h))
    centre = (w / 2, h * 0.82)
    torso = root @ turn(centre, **pose(name, anim, t, "body", 0, h))
    canvas = np.zeros((size[1], size[0], 4), np.float32)

    def paint(layer):
        nonlocal canvas
        canvas = layer + canvas * (1 - layer[..., 3:])

    for where in ("back", "body", "front"):
        if where == "body":
            paint(warp(body, torso, size))
            continue
        for _, role, phase, lay, pivot, img in pieces:
            if lay != where:
                continue
            parent = root if role == "leg" else torso
            paint(warp(img, parent @ turn(pivot, **pose(name, anim, t, role, phase, h)), size))
    canvas[..., :3] /= np.maximum(canvas[..., 3:], 1e-4)
    return Image.fromarray((canvas * 255).clip(0, 255).astype(np.uint8), "RGBA")


rigs = {n: cut(n) for n in NAMES}
ANIMS = () if "--cut-only" in sys.argv else (("walk", "marche"), ("jump", "saut"), ("attack", "attaque"))
for anim, label in ANIMS:
    names = [n for n in NAMES if not (anim == "jump" and n in ("pterodactyl", "krakoukass"))]
    cols, count = 5, FRAMES[anim]
    tall = 330 if anim == "jump" else CELL
    rows = (len(names) + cols - 1) // cols
    grids = [Image.new("RGB", (cols * CELL, rows * tall), (222, 228, 236)) for _ in range(count)]
    for i, n in enumerate(names):
        body, pieces = rigs[n]
        frames = [render(n, anim, f / count, body, pieces) for f in range(count)]
        h, w = body.shape[:2]
        # one scale and one crop for the whole loop, so nothing slides
        boxes = [f.getchannel("A").getbbox() for f in frames] + [(PAD, PAD, PAD + w, PAD + h)]
        box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
        s = min((CELL - 10) / (box[2] - box[0]), (tall - 24) / (box[3] - box[1]))
        for f, fr in enumerate(frames):
            small = fr.crop(box)
            small = small.resize((int(small.width * s), int(small.height * s)), Image.LANCZOS)
            x, y = (i % cols) * CELL, (i // cols) * tall
            grids[f].paste(small, (x + (CELL - small.width) // 2, y + tall - 4 - small.height), small)
    for g in grids:
        d = ImageDraw.Draw(g)
        for i, n in enumerate(names):
            d.text(((i % cols) * CELL + 6, (i // cols) * tall + 4), n, fill=(20, 20, 40), font_size=15)
    ms = 60 if anim == "walk" else [45] * (count - 1) + [450]
    grids[0].save(OUT / f"rig_{label}.gif", save_all=True, append_images=grids[1:], duration=ms, loop=0)
    sheet = Image.new("RGB", (grids[0].width * 2, grids[0].height * 2))
    for k in range(4):
        sheet.paste(grids[int(count * (0.2, 0.4, 0.55, 0.77)[k])], ((k % 2) * grids[0].width, (k // 2) * grids[0].height))
    sheet.save(OUT / f"rig_{label}_poses.jpg", quality=85)
    print(label, len(names))

"""Coucou, the clock world boss: painted with FLUX.2 klein (local ComfyUI) and
cut into assets/ai/coucou/. His faces are edits of the same picture, so only the
face changes; his movements stay in scripts/enemies/coucou_boss.gd.
usage: python tools/paint/coucou.py <rawdir>   (generates what is missing)
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
import horloge_gen as g  # noqa: E402

OUT = Path("assets/ai/coucou")
ART = " Soft watercolour and gouache children's storybook painting, thin dark brown outlines, bright saturated colours. No text, no letters, no numbers."
KEY = " Whole object visible with a margin, on a perfectly flat solid pure green #00FF00 background, no ground, no shadow."
# name: (width, height, seed, description)
NEW = {
    "bird": (1024, 1024, 13, "A funny cute cuckoo bird boss for a video game, seen from the side facing LEFT: big round teal blue feathered "
             "body, cream belly, small crest of three orange dinosaur spikes on the head, big round expressive eyes, large golden "
             "yellow beak closed, pink cheeks, short fanned tail on the right, no wings, no legs."),
    "wing": (1024, 1024, 13, "One single teal blue cartoon bird wing with long rounded feathers, pointing to the right."),
    "chalet": (1024, 1024, 13, "The top of a giant carved wooden cuckoo clock seen straight from the front: a little Swiss chalet house "
               "with a steep roof decorated with carved leaves and pine cones, one small arched empty dark doorway high in the "
               "middle, and a round clock dial with plain dots and golden hands below the doorway."),
    "case": (640, 1536, 4, "A tall slim carved walnut grandfather clock cabinet seen straight from the front, with a tall empty dark "
             "glass window, golden trim, no dial, flat top."),
    "door": (768, 1024, 4, "A small closed arched wooden double door with two leaves, carved walnut with two tiny golden knobs, seen "
             "straight from the front."),
    "egg": (1024, 1024, 13, "One single cream white egg with turquoise blue speckles, upright."),
    "chick": (1024, 1024, 13, "A tiny cute fluffy yellow chick seen from the side facing left, sitting in a broken egg shell."),
}
# name: (source, seed, instruction)
EDITS = {
    "bird_open": ("bird", 3, "Open the bird's yellow beak very wide, as if it is shouting."),
    "bird_shocked": ("bird", 3, "Make the bird's eye huge and round with a tiny black pupil, very surprised, beak slightly open."),
    "bird_dizzy": ("bird", 3, "Replace the bird's eye with a black dizzy spiral, the bird looks stunned."),
    "chalet": ("chalet", 3, "Remove the two golden clock hands from the clock dial."),
}


def generate(raw: Path) -> None:
    for name, (w, h, seed, what) in NEW.items():
        if not (raw / f"{name}.png").exists():
            g.render(g.graph(what + ART + KEY, seed, w, h)).save(raw / f"{name}.png")
    for name, (source, seed, what) in EDITS.items():
        done = raw / f"{name}.done"
        if not done.exists():
            src = raw / f"{source}.png"
            w, h = Image.open(src).size
            g.render(g.edit_graph(src, "Edit the image: " + what + " Keep everything else exactly the same.", seed, w, h)) \
                .save(raw / f"{name}.png")
            done.touch()


def keyed(path: Path) -> Image.Image:
    a = np.asarray(Image.open(path).convert("RGB"), np.float32)
    r, gr, b = a[..., 0], a[..., 1], a[..., 2]
    green = gr - np.maximum(r, b)
    alpha = np.clip(1.0 - (green - 12.0) / 50.0, 0, 1)
    img = Image.fromarray(np.dstack([r, np.where(green > 0, np.maximum(r, b), gr), b, alpha * 255]).astype(np.uint8), "RGBA")
    img.putalpha(img.getchannel("A").filter(ImageFilter.MinFilter(3)))
    return img


def biggest(img: Image.Image) -> Image.Image:
    """Drops the doodles the model floats around the bird."""
    a = np.asarray(img).copy()
    _, labels, stats, _ = cv2.connectedComponentsWithStats((a[..., 3] > 16).astype(np.uint8))
    a[..., 3] = np.where(labels == 1 + np.argmax(stats[1:, cv2.CC_STAT_AREA]), a[..., 3], 0)
    return Image.fromarray(a, "RGBA")


def box(img: Image.Image):
    return img.getchannel("A").point(lambda v: 255 if v > 128 else 0).getbbox()


def main() -> None:
    raw = Path(sys.argv[1])
    generate(raw)
    OUT.mkdir(parents=True, exist_ok=True)
    faces = {n: biggest(keyed(raw / f"{n}.png")) for n in ("bird", "bird_open", "bird_shocked", "bird_dizzy")}
    boxes = [box(f) for f in faces.values()]
    union = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    w, h = union[2] - union[0], union[3] - union[1]
    for n, f in faces.items():
        f.crop(union).resize((440, round(440 * h / w)), Image.LANCZOS).save(OUT / f"{n}.png", optimize=True)
    for n, width in [("wing", 160), ("chalet", 512), ("case", 256), ("door", 128), ("egg", 96), ("chick", 128)]:
        im = keyed(raw / f"{n}.png")
        im = im.crop(box(im))
        if n == "wing":
            im = im.transpose(Image.FLIP_LEFT_RIGHT)  # shoulder on the left
        im = im.resize((width, round(width * im.height / im.width)), Image.LANCZOS)
        im.save(OUT / f"{n}.png", optimize=True)
        print(n, im.size)
    print("bird", Image.open(OUT / "bird.png").size)


if __name__ == "__main__":
    main()

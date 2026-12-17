"""Music world objects (drum, xylophone keys, dancing notes, animals, Maestro's
podium): painted with FLUX.2 klein and cut into assets/ai/musique/. White
pieces are tinted by the code, which also keeps moving them.
usage: python tools/paint/musique_objets.py <rawdir>   (generates what is missing)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter, ImageOps

sys.path.insert(0, str(Path(__file__).parent))
import horloge_gen as g  # noqa: E402
from coucou import ART, KEY, biggest, box, keyed  # noqa: E402

OUT = Path("assets/ai/musique")
# name: (width, height, seed, output width, description)
NEW = {
    "drum": (1536, 768, 4, 192, "A wide low toy marching drum, a short red cylinder much wider than tall, flat bottom, straight vertical "
             "sides, two golden rims, zig-zag cream ropes, cream skin on top, seen from the front."),
    "key": (1536, 512, 5, 224, "One single long horizontal xylophone bar made of white painted wood with light grey shading, rounded ends, "
            "one small grey screw near each end, seen straight from the front, only white and grey."),
    "beam": (1536, 512, 8, 256, "One single long horizontal plain smooth rounded bar, white with light grey watercolour shading, no screws, "
             "only white and grey."),
    "head": (1024, 1024, 5, 64, "One single musical note head: a plump tilted oval, white with light grey watercolour shading, thick "
             "dark outline, only white and grey."),
    "frog": (1024, 1024, 5, 128, "A cute happy green cartoon frog sitting, seen from the front, big eyes on top of the head, small "
             "closed smile, pale belly, no arms raised, no objects."),
    "stick": (1536, 512, 5, 48, "One single straight wooden drumstick lying perfectly horizontal, with a round golden ball at its right end, nothing else."),
    "bird": (1024, 1024, 5, 128, "A cute round little blue singing bird seen from the side facing right, beak closed, standing on a "
             "short wooden perch on a thin wooden pole."),
    "bunny": (1024, 1024, 5, 128, "A cute white cartoon bunny standing, facing right, both paws held forward at chest height, without "
              "ears: the top of the head is round and smooth, no objects."),
    "trumpet": (1024, 768, 5, 112, "A shiny golden toy trumpet seen from the side, mouthpiece on the left, wide bell on the right."),
    "podium": (1536, 512, 5, 288, "A low wide wooden conductor's podium seen straight from the front, rounded top edge, a small golden "
               "music note ornament in the middle."),
}
EDITS = {"bird_open": ("bird", 3, "Open the bird's beak wide, it is singing."),
         "podium_plain": ("podium", 3, "Remove the golden music note, leaving plain wood.")}
GREY = ("key", "beam", "head")
PINK = ("frog",)  # green animals: painted on magenta instead
KEY_PINK = KEY.replace("pure green #00FF00", "pure magenta #FF00FF")


def unpink(path: Path) -> Image.Image:
    a = np.asarray(Image.open(path).convert("RGB"), np.float32)
    r, gr, b = a[..., 0], a[..., 1], a[..., 2]
    pink = np.minimum(r, b) - gr
    alpha = np.clip(1.0 - (pink - 12.0) / 50.0, 0, 1)
    spill = np.clip(pink, 0, None)
    img = Image.fromarray(np.dstack([r - spill, gr, b - spill, alpha * 255]).astype(np.uint8), "RGBA")
    img.putalpha(img.getchannel("A").filter(ImageFilter.MinFilter(3)))
    return img


def main() -> None:
    raw = Path(sys.argv[1])
    for name, (w, h, seed, _, what) in NEW.items():
        if not (raw / f"{name}.png").exists():
            g.render(g.graph(what + ART + (KEY_PINK if name in PINK else KEY), seed, w, h)).save(raw / f"{name}.png")
    for name, (source, seed, what) in EDITS.items():
        if not (raw / f"{name}.png").exists():
            w, h = Image.open(raw / f"{source}.png").size
            g.render(g.edit_graph(raw / f"{source}.png", "Edit the image: " + what + " Keep everything else exactly the same.",
                                  seed, w, h)).save(raw / f"{name}.png")
    OUT.mkdir(parents=True, exist_ok=True)
    pair = {n: biggest(keyed(raw / f"{n}.png")) for n in ("bird", "bird_open")}
    boxes = [box(i) for i in pair.values()]
    union = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    for name in [*NEW, *EDITS]:
        width = NEW[EDITS.get(name, (name,))[0]][3]
        im = pair[name].crop(union) if name in pair else biggest((unpink if name in PINK else keyed)(raw / f"{name}.png"))
        if name not in pair:
            im = im.crop(box(im))
        if name in GREY:  # white enough to take the code's colour
            alpha = im.getchannel("A")
            im = ImageOps.autocontrast(im.convert("L"), cutoff=(2, 8)).point(lambda v: round(v * 0.9 + 25)).convert("RGBA")
            im.putalpha(alpha)
        im = im.resize((width, round(width * im.height / im.width)), Image.LANCZOS)
        if name == "podium":  # only the plain edit (no note to stretch) is used
            continue
        im.save(OUT / f"{name.removesuffix('_plain')}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()

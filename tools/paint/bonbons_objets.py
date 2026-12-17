"""Candy world machines (conveyor belt, lollipop lever): painted with FLUX.2
klein and cut into assets/ai/bonbons/. Code keeps moving them (turning
rollers, leaning lollipop, sliding chevrons).
usage: python tools/paint/bonbons_objets.py <rawdir>   (generates what is missing)
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import horloge_gen as g  # noqa: E402
from coucou import ART, KEY, biggest, box, keyed  # noqa: E402

OUT = Path("assets/ai/bonbons")
# name: (width, height, seed, output width, description)
NEW = {
    "belt": (1536, 512, 5, 256, "One single long horizontal smooth bar of milk chocolate with rounded ends and a glossy highlight, "
             "seen straight from the front, plain, no squares."),
    "roller": (1024, 1024, 5, 48, "A single round pink and white striped peppermint candy wheel seen straight from the front."),
    "wafer": (1024, 1024, 5, 96, "A single square golden waffle biscuit block seen straight from the front."),
    "lolly": (1024, 1024, 5, 128, "A single round red pink and white spiral swirl lollipop disc without stick, seen straight from the front."),
    "stick": (512, 1536, 5, 20, "One single thin straight vertical white lollipop stick, nothing else."),
    "gumdrop": (1024, 1024, 5, 56, "A single small pink sugared gumdrop candy sitting flat, seen from the front."),
}


def main() -> None:
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (w, h, seed, width, what) in NEW.items():
        if not (raw / f"{name}.png").exists():
            g.render(g.graph(what + ART + KEY, seed, w, h)).save(raw / f"{name}.png")
        im = biggest(keyed(raw / f"{name}.png"))
        im = im.crop(box(im))
        im = im.resize((width, round(width * im.height / im.width)), Image.LANCZOS)
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()

"""Clock world golden door and its lock plate, painted with FLUX.2 klein into
assets/sprites/tiles/horloge/painted/.
usage: python tools/paint/horloge_door.py <rawdir>   (generates what is missing)
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import horloge_gen as g  # noqa: E402
from coucou import ART, KEY, biggest, box, keyed  # noqa: E402

OUT = Path("assets/sprites/tiles/horloge/painted")
# name: (width, height, seed, output width, description)
NEW = {
    "door": (512, 1536, 5, 80, "A very tall narrow golden gate made of three thick vertical golden bars joined by four golden "
             "cross bands, straight flat top and bottom, seen straight from the front."),
    "lock": (1024, 1024, 5, 112, "A round dark bronze plate with a golden rivet rim, plain dark empty centre, seen straight from the front."),
}


def main() -> None:
    raw = Path(sys.argv[1])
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

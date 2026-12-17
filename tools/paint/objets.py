"""Last code-drawn objects (vines, buoys, molehill, ice, shell, moon ball, candy
jar, cream puff, candy, carrot, horseshoe post): painted with FLUX.2 klein into
assets/ai/objets/. White pieces are tinted by the code, which keeps moving them.
usage: python tools/paint/objets.py <rawdir>   (generates what is missing)
"""
import sys
from pathlib import Path

from PIL import Image, ImageOps

sys.path.insert(0, str(Path(__file__).parent))
import horloge_gen as g  # noqa: E402
from coucou import ART, KEY, biggest, box, keyed  # noqa: E402
from musique_objets import KEY_PINK, unpink  # noqa: E402

OUT = Path("assets/ai/objets")
# name: (width, height, seed, output width, description)
NEW = {
    "branch": (1536, 384, 5, 192, "One single horizontal thick brown tree branch without leaves."),
    "rope": (1536, 384, 5, 96, "One single short straight horizontal piece of green twisted jungle vine stem, without leaves."),
    "tuft": (1024, 1024, 5, 72, "A round tuft of big green jungle leaves."),
    "leaf": (1024, 768, 5, 28, "One single green leaf, lying horizontally, stem on the left."),
    "buoy": (1536, 512, 5, 160, "A single long horizontal inflatable pool float shaped like a fat capsule with red and white stripes, "
             "seen straight from the side."),
    "molehill": (1536, 768, 5, 208, "A low round mound of fresh brown soil, a molehill, with a few small pebbles."),
    "clod": (1024, 1024, 5, 20, "A single small brown clod of earth."),
    "ice": (1024, 1024, 5, 96, "A single square block of pale blue ice with white highlights, seen straight from the front."),
    "shell": (1024, 1024, 5, 80, "A single big pink conch seashell, fan shaped, seen from the front."),
    "moon": (1024, 1024, 5, 88, "A single round glowing pale pink moon ball with little craters."),
    "jar": (1024, 1152, 5, 136, "A single empty round glass candy jar with a pink lid, pale blue white glass, no candies inside, seen "
            "from the front."),
    "puff": (1024, 1024, 5, 80, "A single cute cream puff pastry with whipped cream and a red cherry on top."),
    "candy": (1536, 768, 9, 108, "A single plump oval boiled sweet in a twisted paper wrapper with fan ends on both sides, smooth with no hole, "
              "white with light grey shading, only white and grey."),
    "carrot": (768, 1152, 5, 52, "A single orange carrot pointing down with green leaves on top."),
    "post": (384, 1536, 5, 40, "A single upright thick wooden fence post with a round golden knob on top."),
    "horseshoe": (1024, 1024, 5, 56, "A single golden horseshoe with the opening at the top, with small nail holes."),
}
PINK = ("rope", "tuft", "leaf", "carrot")  # green things are painted on magenta
GREY = ("candy",)


def main() -> None:
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (w, h, seed, width, what) in NEW.items():
        if not (raw / f"{name}.png").exists():
            g.render(g.graph(what + ART + (KEY_PINK if name in PINK else KEY), seed, w, h)).save(raw / f"{name}.png")
        im = biggest((unpink if name in PINK else keyed)(raw / f"{name}.png"))
        im = im.crop(box(im))
        if name in GREY:  # white enough to take the code's colour
            alpha = im.getchannel("A")
            im = ImageOps.autocontrast(im.convert("L"), cutoff=(2, 8)).point(lambda v: round(v * 0.9 + 25)).convert("RGBA")
            im.putalpha(alpha)
        height = 16 if name == "rope" else max(1, round(width * im.height / im.width))  # the vine stem is fattened
        im = im.resize((width, height), Image.LANCZOS)
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()

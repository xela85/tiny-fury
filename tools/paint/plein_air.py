"""Volcano, Pony and Cloud world objects (raft, boulder, geyser mound, clouds,
balloons, kite, birds, show jumps, hay, water): painted with FLUX.2 klein into
assets/ai/plein_air/. White pieces are tinted by the code, which also keeps
moving them.
usage: python tools/paint/plein_air.py <rawdir>   (generates what is missing)
"""
import sys
from pathlib import Path

from PIL import Image, ImageOps

sys.path.insert(0, str(Path(__file__).parent))
import horloge_gen as g  # noqa: E402
from coucou import ART, KEY, biggest, box, keyed  # noqa: E402
from musique_objets import KEY_PINK, unpink  # noqa: E402

OUT = Path("assets/ai/plein_air")
# name: (width, height, seed, output width, description)
NEW = {
    "slab": (1536, 512, 5, 256, "One single long flat horizontal slab of dark brown volcanic rock with rounded rough ends, flat top, "
             "seen straight from the front, no lava."),
    "rim": (512, 1024, 5, 24, "A single small upright dark brown volcanic stone post, rounded top, seen from the front."),
    "boulder": (1024, 1024, 5, 128, "A single round brown volcanic boulder with a few cracks."),
    "mound": (1536, 768, 5, 256, "A low wide brown volcanic rock mound with a flat open top, like a tiny volcano, seen from the front, "
              "no smoke, no lava flowing."),
    "cloud": (1536, 768, 5, 256, "One single fluffy round white cartoon cloud with a flat bottom and soft light blue shading."),
    "balloon": (768, 1024, 5, 128, "A hot air balloon with pink and cream stripes and a small wicker basket."),
    "balloon2": (768, 1024, 8, 128, "A hot air balloon with orange and yellow stripes and a small wicker basket."),
    "kite": (1024, 1024, 5, 64, "A simple diamond kite without tail and without string, white with light grey shading, only white and grey."),
    "swallow": (1536, 768, 5, 72, "A small dark navy blue swallow bird seen from the front flying, both wings spread wide horizontally."),
    "hay": (1024, 768, 5, 72, "A single rectangular golden hay bale tied with two brown twines, seen straight from the front."),
    "pole": (1536, 384, 5, 192, "One single long horizontal plain smooth white wooden pole, light grey shading, only white and grey."),
    "stand": (384, 1536, 5, 28, "A single upright white wooden show jumping post with sky blue stripes and a small foot, no flag."),
    "hedge": (1536, 768, 5, 192, "A trimmed green leafy garden hedge with a few small pink flowers, seen straight from the front."),
    "block": (1536, 768, 5, 64, "A single rectangular white wooden toy building block with light grey shading, seen straight from "
              "the front, only white and grey."),
    "hail": (1024, 1024, 5, 96, "A single round hailstone ball of pale blue ice with white highlights."),
}
EDITS = {"happy_cloud": ("cloud", 3, "Add a small cute smiling face with two dot eyes on the cloud.", 160)}
GREY = ("kite", "pole", "block")
PINK = ("hedge",)  # green things are painted on magenta


def main() -> None:
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (w, h, seed, _, what) in NEW.items():
        if not (raw / f"{name}.png").exists():
            g.render(g.graph(what + ART + (KEY_PINK if name in PINK else KEY), seed, w, h)).save(raw / f"{name}.png")
    for name, (source, seed, what, _) in EDITS.items():
        if not (raw / f"{name}.png").exists():
            w, h = Image.open(raw / f"{source}.png").size
            g.render(g.edit_graph(raw / f"{source}.png", "Edit the image: " + what + " Keep everything else exactly the same.",
                                  seed, w, h)).save(raw / f"{name}.png")
    for name in [*NEW, *EDITS]:
        width = NEW[name][3] if name in NEW else EDITS[name][3]
        im = biggest((unpink if name in PINK else keyed)(raw / f"{name}.png"))
        im = im.crop(box(im))
        if name in GREY:  # white enough to take the code's colour
            alpha = im.getchannel("A")
            im = ImageOps.autocontrast(im.convert("L"), cutoff=(2, 8)).point(lambda v: round(v * 0.9 + 25)).convert("RGBA")
            im.putalpha(alpha)
        im = im.resize((width, max(1, round(width * im.height / im.width))), Image.LANCZOS)
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size)
    water(raw)


def water(raw: Path) -> None:
    """A stream band, mirrored so it tiles sideways."""
    if not (raw / "water.png").exists():
        g.render(g.graph("Seamless texture of calm clear blue stream water with light ripples, watercolour children's storybook "
                         "painting, full frame, no objects, no text.", 5, 1024, 512)).save(raw / "water.png")
    half = Image.open(raw / "water.png").convert("RGB").resize((128, 64), Image.LANCZOS)
    tile = Image.new("RGB", (256, 64))
    tile.paste(half, (0, 0))
    tile.paste(ImageOps.mirror(half), (128, 0))
    tile.save(OUT / "water.png", optimize=True)


if __name__ == "__main__":
    main()

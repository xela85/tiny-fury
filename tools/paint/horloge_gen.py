"""Raw watercolour paintings of the clock world (FLUX.2 klein 4B, Apache 2.0) from
a local ComfyUI (headless, 127.0.0.1:8188). horloge.py then cuts and assembles
them into the game textures.
usage: python tools/paint/horloge_gen.py <rawdir> [name ...]   env SEEDS=7,21
"""
import io
import json
import os
import sys
import time
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

from PIL import Image, ImageDraw

API = "http://127.0.0.1:8188"
STYLE = (" Soft watercolour and gouache painting for a children's storybook, visible paper grain and pigment washes, "
         "warm honey, amber and walnut colours, gentle warm light, hand-painted volume. No text, no letters, no numbers, "
         "no characters, no animals, no frame.")
ALONE = (" One single object, seen perfectly straight from the front, flat 2D game asset, whole object visible with a "
         "margin around it, on a perfectly flat solid pure green #00FF00 background, no ground, no cast shadow.")

# name: (width, height, keyed, description)
ASSETS = {
    "wall": (1792, 1024, False, "A perfectly flat wall of tall vertical dark walnut wood planks seen straight from the front, the planks fill the whole "
             "picture from edge to edge, soft golden candle glow in the middle, a few soft diagonal shafts of light, quiet, low contrast, "
             "no objects, no furniture."),
    "gear_a": (1024, 1024, True, "A big brass clockwork gear wheel with square teeth all around and five spokes, perfectly round."),
    "gear_b": (1024, 1024, True, "A brass clockwork cog wheel with many small teeth and six curved spokes, perfectly round."),
    "gear_c": (1024, 1024, True, "An old copper clockwork gear with eight thick teeth, four round holes and a centre axle, perfectly round."),
    "weight": (640, 1536, True, "A cuckoo clock weight: a carved brown wooden pine cone hanging from a long straight vertical brass chain that goes up to the top edge."),
    "beam": (1536, 512, True, "A long straight horizontal old wooden beam with round brass rivets and two brass bands, from left edge to right edge."),
    "floor": (1024, 1024, False, "A flat surface of warm honey-brown wooden floor boards seen straight from the front, four horizontal planks "
              "stacked, wood grain and knots, a few small brass nails, the texture fills the whole picture, even light."),
    "trim": (1536, 512, True, "A long straight horizontal polished brass rail with a row of round rivets, like the edge trim of a clock, from left edge to right edge, thin."),
    "face": (1024, 1024, True, "A round antique clock dial: cream parchment face with twelve plain dots instead of numbers, no hands, in a carved walnut and brass ring."),
    "plank": (1536, 512, True, "A short thick horizontal wooden plank platform with a brass cap at each end, perfectly level, seen straight from the side."),
    "bob": (1024, 1024, True, "A round polished brass pendulum disc with an engraved sun in the middle."),
    "tile": (1024, 1024, True, "A square floor tile: a cream parchment mini clock dial with two thin black hands and four plain tick marks, "
             "inside a square light wooden frame."),
}


def graph(prompt, seed, w, h):
    n = lambda c, **i: {"class_type": c, "inputs": i}
    return {
        "unet": n("UNETLoader", unet_name="flux-2-klein-4b-fp8.safetensors", weight_dtype="default"),
        "clip": n("CLIPLoader", clip_name="qwen_3_4b_fp4_flux2.safetensors", type="flux2"),
        "vae": n("VAELoader", vae_name="flux2-vae.safetensors"),
        "pos": n("CLIPTextEncode", clip=["clip", 0], text=prompt),
        "neg": n("ConditioningZeroOut", conditioning=["pos", 0]),
        "guide": n("CFGGuider", model=["unet", 0], positive=["pos", 0], negative=["neg", 0], cfg=1.0),
        "sampler": n("KSamplerSelect", sampler_name="euler"),
        "sigmas": n("Flux2Scheduler", steps=4, width=w, height=h),
        "noise": n("RandomNoise", noise_seed=seed),
        "empty": n("EmptyFlux2LatentImage", width=w, height=h, batch_size=1),
        "run": n("SamplerCustomAdvanced", noise=["noise", 0], guider=["guide", 0], sampler=["sampler", 0],
                 sigmas=["sigmas", 0], latent_image=["empty", 0]),
        "dec": n("VAEDecode", samples=["run", 0], vae=["vae", 0]),
        "save": n("SaveImage", images=["dec", 0], filename_prefix="tiny_fury_horloge/raw"),
    }


def render(g):
    body = json.dumps({"prompt": g, "client_id": uuid.uuid4().hex}).encode()
    pid = json.load(urllib.request.urlopen(urllib.request.Request(f"{API}/prompt", body)))["prompt_id"]
    while True:
        hist = json.load(urllib.request.urlopen(f"{API}/history/{pid}"))
        if pid in hist:
            status = hist[pid]["status"]
            if status["status_str"] != "success":
                sys.exit(json.dumps(status)[:2000])
            query = urllib.parse.urlencode(hist[pid]["outputs"]["save"]["images"][0])
            return Image.open(io.BytesIO(urllib.request.urlopen(f"{API}/view?{query}").read())).convert("RGB")
        time.sleep(1)


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    seeds = [int(s) for s in os.environ.get("SEEDS", "7,21").split(",")]
    for name in sys.argv[2:] or list(ASSETS):
        w, h, keyed, what = ASSETS[name]
        row = Image.new("RGB", (480 * len(seeds), 400), (60, 60, 60))
        for k, seed in enumerate(seeds):
            im = render(graph(what + STYLE + (ALONE if keyed else ""), seed, w, h))
            im.save(out / f"{name}_{seed}.png")
            thumb = im.copy()
            thumb.thumbnail((480, 400))
            row.paste(thumb, (480 * k, 0))
        ImageDraw.Draw(row).text((6, 4), f"{name} {seeds}", fill=(0, 0, 0))
        row.save(out / f"pick_{name}.jpg", quality=85)
        print(name, flush=True)


if __name__ == "__main__":
    main()

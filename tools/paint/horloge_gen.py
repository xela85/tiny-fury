"""Raw watercolour paintings of the clock world (FLUX.2 klein 4B, Apache 2.0) from
a local ComfyUI (headless, 127.0.0.1:8188). horloge.py then cuts and assembles
them into the game textures.
usage: python tools/paint/horloge_gen.py <rawdir> [name ...]
"""
import io
import json
import sys
import time
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

from PIL import Image

API = "http://127.0.0.1:8188"
# Moonlit indigo tower against warm brass: the cool / warm contrast also keeps
# the golden ground easy to read.
STYLE = (" Masterful storybook illustration, rich watercolour and gouache, luminous glazes, visible paper grain, dramatic but "
         "gentle light, deep indigo and teal shadows against warm golden glow, intricate clockwork details, magical and "
         "enchanting, for a children's game. No text, no letters, no numbers, no people, no animals.")
PART = " Masterful storybook illustration, rich watercolour and gouache, luminous highlights, visible paper grain. No text, no letters, no numbers."
ALONE = (" One single object seen straight from the front, whole object visible with a margin, on a perfectly flat solid pure "
         "green #00FF00 background, no cast shadow.")

# name: (width, height, style, keyed, seed, description)
ASSETS = {
    "window": (1792, 1024, STYLE, False, 29, "Inside a magical giant clock tower at night: in the centre one enormous round stained glass "
               "clock window with delicate golden tracery and plain dots instead of numbers, a starry moonlit blue sky glowing "
               "through the glass, around it dark carved wooden gothic arches and beams fading into deep indigo shadow at all "
               "edges, faint giant gears in the darkness, soft rays of moonlight."),
    "cluster": (1024, 1024, STYLE, True, 5, "An ornate cluster of three interlocking antique brass and copper clockwork gears with elegant "
                "curled filigree spokes, engraved, with small blue gem bearings, gleaming golden highlights."),
    "wheel": (1024, 1024, STYLE, True, 17, "One large ornate antique golden clock wheel with filigree sun and moon spokes and fine teeth "
              "all around, engraved brass, perfectly round, gleaming."),
    "lantern": (640, 1536, STYLE, True, 17, "An ornate hanging brass lantern with glowing warm amber glass, hanging from a long straight "
                "vertical chain that goes up to the top edge."),
    "bell": (1024, 1024, STYLE, True, 5, "A big antique bronze bell with engraved patterns hanging from a carved dark wooden yoke."),
    "trim": (1536, 512, STYLE, True, 5, "A long straight horizontal ornate polished gold rail with engraved art nouveau scrollwork and "
             "small blue enamel dots, from left edge to right edge, thin."),
    "floor": (1024, 1024, STYLE, False, 17, "A flat surface of rich warm chestnut wooden boards seen straight from the front, four "
              "horizontal planks stacked, delicate golden inlay scrolls, small brass nails, the texture fills the whole picture, "
              "even light."),
    "gear": (1024, 1024, PART, True, 17, "One ornate antique golden gear wheel with regular square teeth all around, six curled filigree "
             "spokes and a blue gem in the centre, perfectly round, no clock hands."),
    "gear_small": (1024, 1024, PART, True, 5, "One ornate antique golden gear wheel with regular square teeth all around, six curled "
                   "filigree spokes and a blue gem in the centre, perfectly round, no clock hands."),
    "plank": (1536, 512, PART, True, 5, "A short thick horizontal carved chestnut wood platform with ornate polished gold caps at each end "
              "and a thin gold top edge, perfectly level, seen straight from the side."),
    "face": (1024, 1024, PART, True, 7, "A round antique clock dial: cream parchment face with twelve plain dots instead of numbers, no "
             "hands, in a carved walnut and brass ring."),
    "bob": (1024, 1024, PART, True, 21, "A round polished brass pendulum disc with an engraved sun in the middle."),
    "tile": (1024, 1024, PART, True, 7, "A square floor tile: a cream parchment mini clock dial with two thin black hands and four plain "
             "tick marks, inside a square light wooden frame."),
}
# The model still writes roman numerals on the window: a second pass removes them.
CLEAN_WINDOW = ("Edit the image: remove every roman numeral, letter and number from the clock window and replace them with plain "
                "glowing stained glass and tiny golden stars. Keep everything else exactly the same.", 9)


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


def edit_graph(image: Path, prompt, seed, w, h):
    """graph() that repaints an existing picture (FLUX.2 reference latent)."""
    name = f"horloge_{image.name}"
    body = io.BytesIO(image.read_bytes()).getvalue()
    boundary = uuid.uuid4().hex
    form = (f'--{boundary}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\n'
            "Content-Type: image/png\r\n\r\n").encode() + body + (
            f'\r\n--{boundary}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{boundary}--\r\n').encode()
    urllib.request.urlopen(urllib.request.Request(f"{API}/upload/image", form,
                                                  {"Content-Type": f"multipart/form-data; boundary={boundary}"}))
    g = graph(prompt, seed, w, h)
    g["img"] = {"class_type": "LoadImage", "inputs": {"image": name}}
    g["lat"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["img", 0], "vae": ["vae", 0]}}
    for key, source in (("p", "pos"), ("q", "neg")):
        g[key] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": [source, 0], "latent": ["lat", 0]}}
    g["guide"]["inputs"].update(positive=["p", 0], negative=["q", 0])
    return g


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[2:] or list(ASSETS):
        w, h, style, keyed, seed, what = ASSETS[name]
        render(graph(what + style + (ALONE if keyed else ""), seed, w, h)).save(out / f"{name}.png")
        if name == "window":
            render(edit_graph(out / "window.png", *CLEAN_WINDOW, w, h)).save(out / "window.png")
        print(name, flush=True)


if __name__ == "__main__":
    main()

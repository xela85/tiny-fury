"""Third-size copies of the painted world art shown on the map
(assets/ui/map/<world>_<layer>.webp). The web build downloads these first;
the full-size art arrives with each world's pack (WorldPacks).
Usage: python3 tools/map_previews.py   (needs Pillow)"""
import pathlib
import re

from PIL import Image

root = pathlib.Path(__file__).resolve().parent.parent
src = (root / "scripts/ui/world_map.gd").read_text()
out = root / "assets/ui/map"
out.mkdir(parents=True, exist_ok=True)
for world, paths in re.findall(r'\t"(\w+)": \[("res://[^\]]+)\]', src):
	if world == "jungle":
		continue  # first world: its full art is in the first download
	for layer, p in enumerate(re.findall(r'res://([^"]+)', paths)):
		img = Image.open(root / p).convert("RGBA")
		small = img.resize((max(1, img.width // 3), max(1, img.height // 3)), Image.LANCZOS)
		small.save(out / f"{world}_{layer}.webp", "WEBP", quality=78, method=6)
		print(world, layer, small.size)

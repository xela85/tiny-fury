"""Cuts the rendered SVG art of the Menage world into game files.
  node tools/menage/render.mjs /tmp/art && python3 tools/menage/build.py /tmp/art
Rooms: 2160 px walls cross-faded into 1920 px seamless ones, stored at 2/3 size.
Characters: one drawing, exported piece by piece (tools/enemy_rigs_ready.json,
read by tools/export_enemy_rigs.py). CC0, made for Tiny Fury."""
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, "tools/paint")
import jardin  # noqa: E402

SRC = sys.argv[1]
PAINTED = "assets/sprites/tiles/menage/painted"
AI = "assets/ai/menage"
ROOMS = ["salon", "cuisine", "bain", "chambre"]


def load(name: str) -> Image.Image:
	return Image.open(f"{SRC}/{name}.png").convert("RGBA")


def save(img: Image.Image, path: str) -> None:
	os.makedirs(os.path.dirname(path), exist_ok=True)
	img.save(path)
	print(path, img.size)


def small(img: Image.Image, k: float) -> Image.Image:
	return img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)


def seamless(img: Image.Image, width: int) -> Image.Image:
	"""The part past `width` fades into the beginning."""
	a = np.asarray(img, np.float32)
	over = a.shape[1] - width
	t = np.linspace(0, 1, over)[None, :, None]
	out = a[:, :width].copy()
	out[:, :over] = a[:, width:] * (1 - t) + a[:, :over] * t
	return Image.fromarray(out.round().astype(np.uint8), "RGBA")


def rooms() -> None:
	for r in ROOMS:
		save(small(seamless(load(r + "Wall"), 1920), 2 / 3).convert("RGB"), f"{PAINTED}/{r}_wall.png")
		save(small(load(r + "Furniture"), 2 / 3), f"{PAINTED}/{r}_near.png")
	save(small(load("dust"), 0.5), f"{PAINTED}/dust.png")
	save(load("floor").convert("RGB"), f"{PAINTED}/floor.png")
	save(load("trim").convert("RGB"), f"{PAINTED}/trim.png")
	jardin.recolour(f"{PAINTED}/menage_atlas.png", [0.62, 0.38, 0.18], [0.95, 0.74, 0.42], [0.45, 0.28, 0.2], [0.8, 0.56, 0.36])


def rig(name: str, pieces: list, frames: list) -> dict:
	"""pieces: [file, role, phase, joint in the drawing], in draw order."""
	whole = load(name)
	box = whole.getchannel("A").getbbox()
	save(whole.crop(box), f"assets/ai/{name}/idle.png")
	out = []
	for part, role, phase, joint in pieces:
		img = load(f"{name}-{part}").crop(box)
		b = img.getchannel("A").getbbox()
		save(img.crop(b), f"assets/ai/{name}/rig/{part}.png")
		out.append([part, role, phase, [joint[0] - box[0], joint[1] - box[1]], [b[0], b[1]]])
	anims = ", ".join(f'{{\n"frames": [{{\n"duration": 1.0,\n"texture": ExtResource("idle")\n}}],\n"loop": true,\n"name": &"{f}",\n"speed": 5.0\n}}' for f in frames)
	with open(f"assets/ai/{name}/{name}_ai_frames.tres", "w", encoding="utf-8") as f:
		f.write(f'[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/ai/{name}/idle.png" id="idle"]\n\n[resource]\nanimations = [{anims}]\n')
	return {"size": [box[2] - box[0], box[3] - box[1]], "scale": 1.0, "pieces": out}


def objects() -> None:
	for n in ["idle", "angry", "plugged", "happy", "nozzle", "brush", "mop"]:
		save(small(load("boss_" + n), 0.75), f"{AI}/boss_{n}.png")
	for n in ["sock", "sponge", "tube_mouth", "tube_exit", "goo1", "goo2", "goo3", "stain1", "stain2", "doorway",
			"house_book1", "house_book2", "house_book3", "house_book4", "house_plate1", "house_plate2", "house_plate3",
			"house_towel1", "house_towel2", "house_towel3", "house_cube1", "house_cube2", "house_cube3", "house_cube4", "house_cube5"]:
		save(load(n), f"{AI}/{n}.png")
	for n in ["broom", "bucket", "spray", "books", "mug", "plates", "duck", "toothbrush", "blocks", "basket"]:
		img = load("m_" + n)
		save(small(img.crop(img.getchannel("A").getbbox()), 0.75), f"{AI}/prop_{n}.png")
	json.dump({
		"dust_sheep": rig("dust_sheep", [
			["leg_far_front", "leg", 1, [122, 222]], ["leg_far_back", "leg", 0, [250, 220]],
			["leg_near_front", "leg", 0, [152, 226]], ["leg_near_back", "leg", 1, [280, 226]],
			["body", "body", 0, [0, 0]], ["head", "head", 0, [118, 130]]], ["walk", "idle", "squashed"]),
		"moth": rig("moth", [
			["wing_far", "wing", 1, [172, 126]], ["legs_front", "leg", 0, [150, 186]], ["legs_back", "leg", 1, [210, 186]],
			["body", "body", 0, [0, 0]], ["head", "head", 0, [128, 150]], ["wing_near", "wing", 0, [182, 140]]], ["fly", "idle", "squashed"]),
	}, open("tools/enemy_rigs_ready.json", "w"), indent=1)



def map_front() -> None:
	"""Third layer of the card on the world map: her cleaning tools."""
	front = Image.new("RGBA", (1920, 1080))
	for n, x, h in [("bucket", 120, 330), ("spray", 640, 460), ("basket", 1010, 300), ("broom", 1560, 700)]:
		img = load("m_" + n)
		img = img.crop(img.getchannel("A").getbbox())
		img = small(img, h / img.height)
		front.alpha_composite(img, (x, 1070 - h))
	save(small(front, 2 / 3), f"{PAINTED}/map_front.png")


rooms()
objects()
map_front()

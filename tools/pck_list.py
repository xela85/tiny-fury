"""Lists a Godot 4 .pck (format 3-4): size per top-level group. Usage: python3 tools/pck_list.py file.pck [depth]"""
import struct
import sys
from collections import defaultdict

data = open(sys.argv[1], "rb").read()
depth = int(sys.argv[2]) if len(sys.argv) > 2 else 3
assert data[:4] == b"GDPC", "not a pck"
ver = struct.unpack_from("<I", data, 4)[0]
assert ver in (3, 4), f"pck format {ver}"
flags, base, dir_off = struct.unpack_from("<IQQ", data, 20)
count = struct.unpack_from("<I", data, dir_off)[0]
pos = dir_off + 4
sizes = defaultdict(int)
for _ in range(count):
	n = struct.unpack_from("<I", data, pos)[0]
	path = data[pos + 4:pos + 4 + n].rstrip(b"\0").decode()
	pos += 4 + n
	off, size = struct.unpack_from("<QQ", data, pos)
	pos += 8 + 8 + 16 + 4
	key = "/".join(path.replace("res://", "").split("/")[:depth])
	sizes[key] += size
for k, v in sorted(sizes.items(), key=lambda kv: -kv[1])[:int(sys.argv[3]) if len(sys.argv) > 3 else 25]:
	print(f"{v / 1048576:7.2f} MB  {k}")
print(f"{sum(sizes.values()) / 1048576:7.2f} MB  total, {count} files")

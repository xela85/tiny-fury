"""Turns the Godot web export (build/web) into a copy whose big files are cut
into parts of at most 30 MB (build/web_split), for hosts that cap file size
(e.g. a claude.ai artifact: 32 MiB a file). A tiny script added to index.html
rebuilds index.wasm and index.pck in memory when the engine fetches them.
Parts are named `<file>.<n>.wasm` and start with the 8-byte wasm header, so
hosts that only serve known types (by extension and content) accept them.
Usage: python3 tools/web_split.py [src] [dst]"""
import pathlib
import shutil
import sys

PART = 30 * 1024 * 1024
HEADER = b"\0asm\x01\0\0\0"
BIG = ("index.wasm", "index.pck")

src = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "build/web")
dst = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else "build/web_split")
shutil.rmtree(dst, ignore_errors=True)
shutil.copytree(src, dst, ignore=shutil.ignore_patterns(*BIG))

parts = {}
for name in BIG:
	data = (src / name).read_bytes()
	count = 0
	for i in range(0, len(data), PART):
		(dst / f"{name}.{count}.wasm").write_bytes(HEADER + data[i:i + PART])
		count += 1
	parts[name] = count

JOIN = """<script>
// Big files are split in parts (see tools/web_split.py): glue them back.
(() => {
	const PARTS = %s;
	const realFetch = window.fetch.bind(window);
	window.fetch = async (url, init) => {
		const name = String(url).split('/').pop().split('?')[0];
		if (!(name in PARTS)) return realFetch(url, init);
		const blobs = [];
		for (let i = 0; i < PARTS[name]; i++) {
			const r = await realFetch(name + '.' + i + '.wasm');
			if (!r.ok) return r;
			blobs.push((await r.blob()).slice(8));
		}
		const type = name.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
		return new Response(new Blob(blobs, {type}), {status: 200, headers: {'Content-Type': type}});
	};
})();
</script>
""" % repr(parts).replace("'", '"')

html = (dst / "index.html").read_text()
html = html.replace('<script src="index.js"></script>', JOIN + '<script src="index.js"></script>', 1)
(dst / "index.html").write_text(html)
print("parts:", parts)

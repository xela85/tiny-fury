extends Node
## Web build: the game downloads the title, the map and the first world, then
## fetches each other world (its levels, art and music) as a resource pack in
## the background, nearest worlds first. Everywhere else (editor, tests, the
## bot) every file is already there and every world is ready at once.
## Which world needs which file: scripts/world_packs_data.gd (cut at export by
## addons/world_packs). See docs/CHARGEMENT_PAR_MONDE.md.

signal world_ready(world: String)

const DIR := "user://world_packs/"
const Data := preload("res://scripts/world_packs_data.gd")

## world id -> {"scene": String, "state": int, "got": int, "size": int}
var _worlds := {}
var _queue: Array[String] = []
var _current := ""
var _http: HTTPRequest
var _base_url := ""
## A downloaded pack waiting for the map or title to be written and mounted.
var _pending := PackedByteArray()

enum State { MISSING, LOADING, READY, FAILED }
## Why the last attempt failed (the map draws it as that many dots, no text): 1 network error,
## 2 server answered something else than 200, 3 empty answer, 4 could not write the file,
## 5 the pack would not mount, 6 the request could not start.
enum Failure { NONE, NETWORK, STATUS, EMPTY, WRITE, MOUNT, START }


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for level: Dictionary in GameProgress.LEVELS:
		var id: String = level["id"]
		var here := ResourceLoader.exists(level["scene"])
		_worlds[id] = {"scene": level["scene"], "state": State.READY if here else State.MISSING, "got": 0, "size": 0, "failure": Failure.NONE}
	# Once the title is up, fetch the worlds from where she is on the map.
	if _worlds.values().any(func(w: Dictionary) -> bool: return w["state"] == State.MISSING):
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			prefetch_from(GameProgress.current_index(GameProgress.done_map())))


## Is this world playable now?
func is_ready(world: String) -> bool:
	return not _worlds.has(world) or _worlds[world]["state"] == State.READY


## Why the last attempt for this world failed (Failure.NONE if it did not).
func failure_of(world: String) -> int:
	return int(_worlds[world].get("failure", Failure.NONE)) if _worlds.has(world) else Failure.NONE


## More about the last failure: the HTTPRequest result code (network) or the HTTP status hundreds
## (4 or 5 for 4xx / 5xx). The map draws it as yellow dots.
func detail_of(world: String) -> int:
	return int(_worlds[world].get("detail", 0)) if _worlds.has(world) else 0


## Download progress of a world, 0..1 (1 when ready).
func progress(world: String) -> float:
	if is_ready(world):
		return 1.0
	var w: Dictionary = _worlds[world]
	return clampf(float(w["got"]) / float(maxi(w["size"], 1)), 0.0, 0.99) if w["size"] > 0 else 0.0


## Is a download under way for this world?
func is_loading(world: String) -> bool:
	return _worlds.has(world) and _worlds[world]["state"] == State.LOADING


## Asks for a world. `urgent` puts it at the head of the queue.
func request(world: String, urgent := false) -> void:
	if is_ready(world):
		return
	var w: Dictionary = _worlds[world]
	if w["state"] == State.FAILED:
		w["state"] = State.MISSING
	if _current == world:
		return
	_queue.erase(world)
	if urgent:
		_queue.push_front(world)
	else:
		_queue.append(world)
	_next()


## Queues every world still missing, in map order starting at `from_index`.
func prefetch_from(from_index: int) -> void:
	var n := GameProgress.LEVELS.size()
	for k in n:
		var id: String = GameProgress.LEVELS[(from_index + k) % n]["id"]
		request(id)


func _next() -> void:
	if _current != "" or _queue.is_empty():
		return
	_current = _queue.pop_front()
	_worlds[_current]["state"] = State.LOADING
	_worlds[_current]["got"] = 0
	_worlds[_current]["size"] = 0
	DirAccess.make_dir_recursive_absolute(DIR)
	if _http == null:
		_http = HTTPRequest.new()
		_http.use_threads = false
		# The browser decodes gzip itself; asking for it from Godot sets a header browsers refuse.
		_http.accept_gzip = false
		add_child(_http)
		_http.request_completed.connect(_on_done)
	if _base_url == "":
		_base_url = _page_dir()
	var err := _http.request(_base_url + Data.pack_name(_current))
	if err != OK:
		_fail(Failure.START)


func _process(_delta: float) -> void:
	if not _pending.is_empty() and _current != "" and not should_defer(_scene_path(), get_tree().paused):
		var body := _pending
		_pending = PackedByteArray()
		_install(body)
	if _current != "" and _http != null:
		_worlds[_current]["got"] = _http.get_downloaded_bytes()
		_worlds[_current]["size"] = _http.get_body_size()


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_worlds[_current]["detail"] = result
		_fail(Failure.NETWORK)
		return
	if code != 200:
		_worlds[_current]["detail"] = code / 100
		_fail(Failure.STATUS)
		return
	if body.is_empty():
		_fail(Failure.EMPTY)
		return
	# Writing and mounting a 6 MB pack freezes the page for a moment (no threads on the web):
	# never in the middle of a level, only once she is back on the map or the title.
	if should_defer(_scene_path(), get_tree().paused):
		_pending = body
		return
	_install(body)


## Pure: should the heavy part of a pack (write + mount) wait? True while a level is played.
static func should_defer(scene_path: String, paused: bool) -> bool:
	return scene_path.contains("/levels/") and not paused


func _scene_path() -> String:
	var scene := get_tree().current_scene
	return scene.scene_file_path if scene != null else ""


func _install(body: PackedByteArray) -> void:
	var path := DIR + Data.pack_name(_current)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_fail(Failure.WRITE)
		return
	f.store_buffer(body)
	f.close()
	if not ProjectSettings.load_resource_pack(path, true):
		_fail(Failure.MOUNT)
		return
	var id := _current
	_worlds[id]["failure"] = Failure.NONE
	_worlds[id]["state"] = State.READY
	_current = ""
	print("WorldPacks: %s ready (%d bytes)" % [id, body.size()])
	world_ready.emit(id)
	_next()
	if _current == "" and OS.has_feature("web") and str(JavaScriptBridge.eval("window.location.hash")) == "#packtest":
		_self_test()


## Web debug (page address ends with #packtest): once every pack is there, every
## level must load and build. Prints one PACKTEST line per world.
func _self_test() -> void:
	for level: Dictionary in GameProgress.LEVELS:
		var scene := load(level["scene"]) as PackedScene
		var node := scene.instantiate() if scene != null else null
		print("PACKTEST %s %s" % [level["id"], "ok" if node != null else "FAILED"])
		if node != null:
			node.free()


## A failed download is retried later (a bad connection must not stop her).
func _fail(reason: int = Failure.NETWORK) -> void:
	var id := _current
	_worlds[id]["state"] = State.FAILED
	_worlds[id]["failure"] = reason
	_current = ""
	var timer := get_tree().create_timer(5.0)
	timer.timeout.connect(func() -> void:
		if not is_ready(id) and _worlds[id]["state"] == State.FAILED:
			request(id))
	_next()


## Directory of the web page (where the packs sit next to index.html).
func _page_dir() -> String:
	if not OS.has_feature("web"):
		return ""
	var href := str(JavaScriptBridge.eval("window.location.href.split('#')[0].split('?')[0]"))
	return href.substr(0, href.rfind("/") + 1)

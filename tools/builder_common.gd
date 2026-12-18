extends RefCounted
## Shared by every tools/build_*_N_1.gd level builder: script / scene paths
## used by all worlds, and the helper that adds an owned node to the scene.
## Usage in a builder: `const Common := preload("res://tools/builder_common.gd")`.

const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"


## Adds `node` under `parent`, named and owned by `root` so it is saved.
static func add(root: Node, parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	node.owner = root
	return node

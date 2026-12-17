extends Node
## Clock world: the tower is exactly one screen wide. While she climbs inside
## it (below `top_y`), the camera stops at the tower's right wall
## (`tower_right`), so the empty space outside never shows. On the top floor
## the camera may follow her right, into the Cuckoo's arena.

@export var tower_right := 1920.0
@export var top_y := 0.0


## Pure: the camera's right limit for her body centre at `y`.
static func right_limit(y: float, top: float, tower: float, level_right: float) -> float:
	return tower if y > top else level_right


func _physics_process(_delta: float) -> void:
	var level := get_parent()
	var cam: Camera2D = level.get(&"camera")
	var p: Node2D = level.get(&"player")
	if cam == null or p == null or not cam.is_current():
		return
	var b: Rect2 = level.get(&"bounds")
	cam.limit_right = int(right_limit(p.global_position.y, top_y, tower_right, b.end.x))

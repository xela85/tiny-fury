extends "res://tests/test_case.gd"

const TouchControls := preload("res://scripts/ui/touch_controls.gd")


func test_every_button_is_on_screen_and_hittable() -> void:
	for size in [Vector2(1920, 1080), Vector2(2400, 1080), Vector2(1280, 720)]:
		var b := TouchControls.layout(size)
		for id in b:
			var c: Vector2 = b[id][0]
			assert_true(Rect2(Vector2.ZERO, size).has_point(c), "%s off screen at %s" % [id, size])
			assert_eq(TouchControls.button_at(b, c), id, "centre of %s" % id)


func test_no_buttons_overlap() -> void:
	var b := TouchControls.layout(Vector2(1920, 1080))
	var ids := b.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var gap: float = (b[ids[i]][0] as Vector2).distance_to(b[ids[j]][0]) - float(b[ids[i]][1]) - float(b[ids[j]][1])
			assert_true(gap > 0.0, "%s touches %s" % [ids[i], ids[j]])


func test_empty_space_hits_nothing() -> void:
	var b := TouchControls.layout(Vector2(1920, 1080))
	assert_eq(TouchControls.button_at(b, Vector2(960, 300)), &"")

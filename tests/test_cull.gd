extends "res://tests/test_case.gd"

const Cull := preload("res://scripts/fx/cull.gd")
const MusicAnimal := preload("res://scripts/level/music/music_animal.gd")

const VIEW := Rect2(0, 0, 1920, 1080)


func test_near_view_keeps_what_is_on_screen_or_just_outside() -> void:
	assert_true(Cull.near_view(Vector2(960, 540), VIEW, 0.0))
	assert_true(Cull.near_view(Vector2(-200, 540), VIEW, 300.0), "just left of the view, inside the margin")
	assert_true(Cull.near_view(Vector2(960, 1300), VIEW, 300.0), "just below the view")


func test_near_view_drops_what_is_far_away() -> void:
	assert_false(Cull.near_view(Vector2(-2000, 540), VIEW, 300.0))
	assert_false(Cull.near_view(Vector2(5000, 540), VIEW, 300.0))
	assert_false(Cull.near_view(Vector2(960, -900), VIEW, 300.0))


func test_off_screen_animal_does_not_redraw_but_wakes_up_on_screen() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var animal: Node2D = MusicAnimal.new()
	animal.position = Vector2(60000, 0)
	tree.root.add_child(animal)
	var clock_before: float = animal.get("_clock")
	animal._physics_process(0.5)
	assert_eq(animal.get("_clock"), clock_before, "off screen: no work")
	animal.position = Vector2(300, 300)
	animal._physics_process(0.5)
	assert_true(float(animal.get("_clock")) > clock_before, "on screen: the clock runs again")
	animal.free()

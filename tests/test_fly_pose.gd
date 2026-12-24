extends "res://tests/test_case.gd"
## She lies along the hose and the cannon's arc, her middle on the path.

const FlyPose := preload("res://scripts/fx/fly_pose.gd")


func test_head_or_nose_first() -> void:
	for dir: Vector2 in [Vector2.RIGHT, Vector2(1, -1), Vector2(-1, -2), Vector2.UP, Vector2.DOWN]:
		var head := Vector2.UP.rotated(FlyPose.angle_for(dir, false))
		assert_almost_eq(head.dot(dir.normalized()), 1.0, 0.001, "head first %s" % dir)
	assert_almost_eq(FlyPose.angle_for(Vector2.RIGHT, true), 0.0, 0.001, "the pony gallops level")
	assert_almost_eq(FlyPose.angle_for(Vector2.LEFT, true), 0.0, 0.001, "to the left too")
	assert_true(FlyPose.angle_for(Vector2(1, -1), true) < 0.0, "nose up on the way up")


func test_her_middle_stays_on_the_path() -> void:
	var p := Node2D.new()
	var v := Node2D.new()
	v.name = "Visual"
	p.add_child(v)
	for dir: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2(-1, 1)]:
		FlyPose.along(p, dir)
		assert_almost_eq((v.transform * -FlyPose.FEET).length(), 0.0, 0.01, "middle on the path")
	FlyPose.stand(p)
	assert_eq(v.rotation, 0.0, "upright again")
	assert_eq(v.position, FlyPose.FEET, "feet back on the floor")
	p.free()

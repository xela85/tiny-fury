extends "res://scripts/fx/power_prompt.gd"
## The power bubble of the final boss: shown when he says so (even if she
## already knows the power: which one to use now is the question).


## "" hides it.
func show_kind(which: String) -> void:
	var on := which != ""
	if on and which != kind:
		kind = which
		queue_redraw()
	if on != visible:
		visible = on
		queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		scale = Vector2.ONE * (1.0 + 0.08 * sin(_time * 6.0))

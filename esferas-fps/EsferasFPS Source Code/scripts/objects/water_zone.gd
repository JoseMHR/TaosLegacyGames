extends Area3D

func _ready():
	connect("body_entered", _on_body_entered)
	connect("body_exited", _on_body_exited)

func _on_body_entered(body):
	if body.has_method("set_in_water"):
		body.set_in_water(true)

func _on_body_exited(body):
	if body.has_method("set_in_water"):
		body.set_in_water(false)

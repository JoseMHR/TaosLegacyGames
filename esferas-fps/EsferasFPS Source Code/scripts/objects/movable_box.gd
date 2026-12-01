extends RigidBody3D

var original_linear_damp = 0.0
var original_angular_damp = 0.0

func _ready():
	add_to_group("time_affected")
	original_linear_damp = linear_damp
	original_angular_damp = angular_damp

func freeze_time():
	freeze = true

func slow_time():
	linear_damp = 10.0
	angular_damp = 10.0

func restore_time():
	freeze = false
	linear_damp = original_linear_damp
	angular_damp = original_angular_damp

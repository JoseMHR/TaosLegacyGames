extends AnimatableBody3D

@export var speed = 2.0
@export var move_direction = Vector3(0, 0, 0)
@export var move_distance = 5.0

var start_pos = Vector3.ZERO
var time = 0.0
var is_frozen = false
var time_scale = 1.0

func _ready():
	start_pos = global_transform.origin
	add_to_group("time_affected")
	
	var safety_zone = get_node_or_null("SafetyZone")
	if safety_zone:
		safety_zone.body_entered.connect(_on_safety_zone_body_entered)

func _on_safety_zone_body_entered(body):
	if body.name == "player":
		# Teleport player to top of platform
		body.global_transform.origin.y = global_transform.origin.y + 1.5

func _physics_process(delta):
	if is_frozen:
		return
		
	time += delta * speed * time_scale
	var offset = move_direction * sin(time) * move_distance
	global_transform.origin = start_pos + offset

func freeze_time():
	is_frozen = true

func slow_time():
	print("Elevator slow_time called")
	time_scale = 0.1

func restore_time():
	is_frozen = false
	time_scale = 1.0

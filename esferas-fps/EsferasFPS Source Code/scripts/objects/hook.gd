extends Node3D

signal hooked_static(target_point)
signal hooked_movable(target_object)
signal hook_finished

enum State {IDLE, EXTENDING, PULLING, RETRACTING}
var state = State.IDLE

@onready var head = $Head
@onready var arm = $Arm

var origin_body: Node3D # The player body to ignore
var start_position: Vector3 # Where the hook started (hand)

var max_distance = 20.0
var speed = 40.0
var current_dist = 0.0
var hit_object = null

func launch(source_body: Node3D, start_pos: Vector3, direction: Vector3):
	origin_body = source_body
	start_position = start_pos
	
	# Set hook root to start position
	global_transform.origin = start_pos
	
	# Set head to start position
	head.global_transform.origin = start_pos
	
	look_at(start_pos + direction)
	state = State.EXTENDING
	current_dist = 0.0
	hit_object = null
	show()

func _ready():
	# Arm is already set up in scene
	pass

func _process(delta):
	if state == State.IDLE:
		return
		
	# Update arm visual
	# Position arm halfway between start and head
	var head_pos = head.global_transform.origin
	var mid_point = (start_position + head_pos) / 2.0
	arm.global_transform.origin = mid_point
	
	# Scale arm length
	var dist = start_position.distance_to(head_pos)
	# Default BoxMesh size.z is 1.0, so scale.z = dist
	if dist > 0.01:
		arm.scale.z = dist
		arm.look_at(head_pos)
	else:
		arm.scale.z = 0.01
	
	if state == State.EXTENDING:
		var move_amount = speed * delta
		current_dist += move_amount
		head.translate(Vector3.FORWARD * move_amount)
		
		if current_dist >= max_distance:
			state = State.RETRACTING
			
	elif state == State.RETRACTING:
		# Retract towards the start position (Hand)
		var dir_to_origin = (start_position - head.global_transform.origin).normalized()
		var move_amount = speed * delta
		head.global_transform.origin += dir_to_origin * move_amount
		
		if head.global_transform.origin.distance_to(start_position) < 1.0:
			finish()

	elif state == State.PULLING:
		# In pulling state, the player script handles the movement, 
		# but we keep the hook visual attached to the target
		if hit_object and is_instance_valid(hit_object):
			if hit_object.is_in_group("hook_target_movable"):
				head.global_transform.origin = hit_object.global_transform.origin
			# For static, head stays where it hit
			
			# Update start_position to follow player hand if needed? 
			# For now, let's keep it simple. The line connects hand to target.
			# But if player moves, start_position should update? 
			# The player script should probably update the hook's start position or we fetch it.
			# Let's assume start_position is static for the duration of the hook for now, 
			# OR we can update it if we pass a Node3D as hand.
			pass
		else:
			finish()

func update_hand_position(pos: Vector3):
	start_position = pos

func _on_head_body_entered(body):
	if state != State.EXTENDING:
		return
		
	# Ignore the player
	if body == origin_body:
		return
		
	if body.is_in_group("hook_target_movable"):
		state = State.PULLING
		hit_object = body
		emit_signal("hooked_movable", body)
	else:
		# Treat everything else as static wall/floor
		state = State.PULLING
		hit_object = body
		emit_signal("hooked_static", head.global_transform.origin)

func finish():
	state = State.IDLE
	hide()
	emit_signal("hook_finished")
	queue_free()

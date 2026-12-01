extends RigidBody3D

const FORCE_MAGNITUDE = 15.0

func _ready():
	# Auto-delete after 3 seconds
	await get_tree().create_timer(3.0).timeout
	queue_free()

func _on_body_entered(body):
	if body == self:
		return
		
	if body is RigidBody3D:
		var direction = - global_transform.basis.z.normalized()
		body.apply_central_impulse(direction * FORCE_MAGNITUDE)
		
	# Destroy on impact with anything (except player maybe? handled by collision mask)
	queue_free()

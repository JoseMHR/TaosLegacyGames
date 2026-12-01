extends Area3D

const SPEED = 20.0
const FORCE_MAGNITUDE = 15.0
const LIFETIME = 3.0

var direction = Vector3.FORWARD

func _ready():
	# Auto-delete after lifetime
	await get_tree().create_timer(LIFETIME).timeout
	queue_free()

func _process(delta):
	position += direction * SPEED * delta

func _on_body_entered(body):
	if body is RigidBody3D:
		var impulse_dir = direction.normalized()
		body.apply_central_impulse(impulse_dir * FORCE_MAGNITUDE)
		# Don't destroy on movable objects, let it pass through or hit multiple?
		# User said "gust of wind", usually passes through.
		# But maybe it should dissipate? Let's let it pass through for now to hit multiple boxes.
		pass
		
	elif body is StaticBody3D:
		# Hit a wall/floor - Do nothing, let it pass through
		pass

func set_color(color: Color):
	# Update Mesh Material
	var mesh_instance = $MeshInstance3D
	if mesh_instance:
		var mat = mesh_instance.mesh.material
		if mat:
			if not mat.resource_local_to_scene:
				mat = mat.duplicate()
				mesh_instance.mesh.material = mat
			mat.albedo_color = Color(color.r, color.g, color.b, 0.2)
			mat.emission = color

	# Update Particles
	var particles = $AuraParticles
	if particles:
		var proc_mat = particles.process_material
		if proc_mat:
			if not proc_mat.resource_local_to_scene:
				proc_mat = proc_mat.duplicate()
				particles.process_material = proc_mat
			proc_mat.color = Color(color.r, color.g, color.b, 0.5)

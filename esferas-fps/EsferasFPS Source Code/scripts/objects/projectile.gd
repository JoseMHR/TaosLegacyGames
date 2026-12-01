extends RigidBody3D

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D

func _ready():
	# Auto-delete after 5 seconds
	await get_tree().create_timer(5.0).timeout
	queue_free()

func set_color(color: Color):
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	# Ensure mesh_instance is ready before accessing it
	if not is_node_ready():
		await ready
	if mesh_instance:
		mesh_instance.material_override = material

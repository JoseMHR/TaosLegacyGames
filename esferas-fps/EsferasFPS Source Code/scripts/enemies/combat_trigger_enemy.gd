extends StaticBody3D

signal player_nearby(is_near: bool)


@export var interaction_message: String = "Presiona accion para luchar"

var player_in_range: bool = false
var player_in_detection_zone: bool = false
var detection_timer: float = 0.0
const DETECTION_TIME: float = 5.0

@onready var detection_mesh_instance = $DetectionArea/DetectionMesh

func _ready():
	add_to_group("interactable")
	
	var area = get_node_or_null("InteractionArea")
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)
		
	var detect_area = get_node_or_null("DetectionArea")
	if detect_area:
		detect_area.body_entered.connect(_on_detection_entered)
		detect_area.body_exited.connect(_on_detection_exited)
		
	# Ensure mesh starts blue
	_update_detection_color(0.0)
	
	start_idle_animation()

var start_pos: Vector3

func start_idle_animation():
	var sprite = get_node_or_null("Sprite3D")
	if not sprite: return
	
	start_pos = sprite.position
	_perform_jump()

func _perform_jump():
	var sprite = get_node_or_null("Sprite3D")
	if not sprite: return
	
	var jump_duration = randf_range(0.4, 0.6)
	var target_x = start_pos.x + randf_range(-1.5, 1.5)
	
	var tw = create_tween()
	
	# Jump Up (First half of arc)
	var mid_x = (sprite.position.x + target_x) / 2.0
	tw.tween_property(sprite, "position:x", mid_x, jump_duration * 0.5)
	tw.parallel().tween_property(sprite, "position:y", start_pos.y + 0.5, jump_duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	# Fall Down (Second half of arc)
	tw.tween_property(sprite, "position:x", target_x, jump_duration * 0.5)
	tw.parallel().tween_property(sprite, "position:y", start_pos.y, jump_duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	# Wait and jump again
	tw.tween_callback(_perform_jump).set_delay(randf_range(0.2, 1.0))


func _process(delta):
	if player_in_detection_zone:
		detection_timer += delta
		
		# Update visual color
		var progress = detection_timer / DETECTION_TIME
		_update_detection_color(progress)
		
		if detection_timer >= DETECTION_TIME:
			# Trigger combat
			print("Detection complete! Force Combat.")
			interact() # Use existing start combat logic
			# Reset logic to prevent infinite looping instantly if combat ends
			detection_timer = 0.0
			player_in_detection_zone = false # Logic reset, will re-enter if player moves
	else:
		if detection_timer > 0:
			detection_timer -= delta * 2.0 # Cool down faster
			if detection_timer < 0: detection_timer = 0
			_update_detection_color(detection_timer / DETECTION_TIME)

func _update_detection_color(progress: float):
	if not detection_mesh_instance: return
	
	# Blue (0) -> Orange (0.5) -> Red (1.0)
	var color = Color(0, 0, 1, 0.3) # Start Blue
	
	if progress > 0:
		color = Color(0, 0, 1, 0.3).lerp(Color(1, 0, 0, 0.6), progress)

		
	# Override material color
	var mesh = detection_mesh_instance.mesh
	if mesh and mesh.material:
		# Important: dup material so we don't share instances if multiple enemies
		if not mesh.material.resource_local_to_scene:
			detection_mesh_instance.set_surface_override_material(0, mesh.material.duplicate())
		
		var mat = detection_mesh_instance.get_active_material(0)
		mat.albedo_color = color

func _on_body_entered(body):
	if body.name == "player":
		player_in_range = true
		player_nearby.emit(true)

func _on_body_exited(body):
	if body.name == "player":
		player_in_range = false
		player_nearby.emit(false)

func _on_detection_entered(body):
	if body.name == "player":
		player_in_detection_zone = true
		print("Player entered detection zone")
		
func _on_detection_exited(body):
	if body.name == "player":
		player_in_detection_zone = false
func interact():
	print("Combat Started!")
	# Find Combat UI in the scene tree
	var combat_ui = get_tree().root.find_child("CombatUI", true, false)
	if combat_ui and combat_ui.has_method("start_combat"):
		var sprite = get_node_or_null("Sprite3D")
		var texture = null
		if sprite:
			texture = sprite.texture
		combat_ui.start_combat(texture)
	else:
		print("Combat UI not found!")

func get_interaction_message() -> String:
	return interaction_message

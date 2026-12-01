extends AnimatableBody3D

## Puerta interactiva
## Detecta cuando el jugador está cerca y puede abrirse/cerrarse con el botón E

signal player_nearby(is_near: bool)

@export var open_angle: float = 90.0 ## Ángulo de apertura en grados
@export var open_speed: float = 2.0 ## Velocidad de apertura/cierre

var is_open: bool = false
var is_animating: bool = false
var initial_rotation: Vector3
var target_rotation: Vector3
var player_in_range: bool = false

func _ready():
	initial_rotation = rotation_degrees
	target_rotation = initial_rotation
	
	# Añadir a grupo de interactables
	add_to_group("interactable")
	
	# Conectar señales del Area3D
	var area = get_node_or_null("InteractionArea")
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)

func _physics_process(delta):
	if is_animating:
		# Animar la rotación de la puerta
		rotation_degrees = rotation_degrees.lerp(target_rotation, open_speed * delta)
		
		# Verificar si llegamos al objetivo
		if rotation_degrees.distance_to(target_rotation) < 0.1:
			rotation_degrees = target_rotation
			is_animating = false

func _on_body_entered(body):
	if body.name == "player":
		player_in_range = true
		player_nearby.emit(true)

func _on_body_exited(body):
	if body.name == "player":
		player_in_range = false
		player_nearby.emit(false)

## Interactuar con la puerta (abrir/cerrar)
func interact():
	if is_animating:
		return
	
	is_open = !is_open
	is_animating = true
	
	if is_open:
		# Abrir puerta (rotar en Y)
		target_rotation = initial_rotation + Vector3(0, open_angle, 0)
	else:
		# Cerrar puerta (volver a rotación inicial)
		target_rotation = initial_rotation

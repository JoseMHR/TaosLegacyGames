extends Area3D

## Plataforma de teletransporte
## Detecta cuando el jugador entra y cambia a la escena destino después de un breve delay

## Ruta de la escena a la que teletransportar
@export_file("*.tscn") var target_scene: String = ""

## Nodo destino para teletransporte local (opcional, si no hay escena)
@export var target_node_path: NodePath

## Nombre de la plataforma (para debugging)
@export var platform_name: String = "Teleport"

var player_in_area: bool = false
var can_teleport: bool = true
var body_to_teleport: Node3D = null

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

## Se llama cuando un cuerpo entra en el área de la plataforma
func _on_body_entered(body):
	if body.name == "player":
		player_in_area = true
		body_to_teleport = body
		# Small delay to prevent instant teleport
		await get_tree().create_timer(GameConstants.TELEPORT_DELAY).timeout
		if player_in_area and can_teleport:
			teleport()

## Se llama cuando un cuerpo sale del área de la plataforma
func _on_body_exited(body):
	if body.name == "player":
		player_in_area = false
		body_to_teleport = null

## Ejecuta el teletransporte a la escena destino o nodo destino
func teleport():
	can_teleport = false
	
	if not target_scene.is_empty():
		get_tree().change_scene_to_file(target_scene)
	elif not target_node_path.is_empty():
		var target_node = get_node_or_null(target_node_path)
		if target_node and body_to_teleport:
			body_to_teleport.global_position = target_node.global_position
			# Optional: Reset rotation or velocity if needed, but position is key
	else:
		push_error("No target scene or node set for teleport platform: " + platform_name)
	
	# Allow teleport again after a short cooldown (if local)
	if target_scene.is_empty():
		await get_tree().create_timer(1.0).timeout
		can_teleport = true

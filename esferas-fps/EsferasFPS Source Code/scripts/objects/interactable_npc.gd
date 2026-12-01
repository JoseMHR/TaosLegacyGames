extends StaticBody3D

## NPC interactivo
## Detecta cuando el jugador está cerca y muestra diálogo al presionar E

signal player_nearby(is_near: bool)
signal dialogue_triggered(dialogue_text: String)

@export var npc_name: String = "NPC"
@export var dialogue_text: String = "Hola Lázaro, ¿cómo estás?"
@export var interaction_message: String = "Pulsa E para hablar"

var player_in_range: bool = false

func _ready():
	# Añadir a grupo de interactables
	add_to_group("interactable")
	
	# Conectar señales del Area3D
	var area = get_node_or_null("InteractionArea")
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if body.name == "player":
		player_in_range = true
		player_nearby.emit(true)

func _on_body_exited(body):
	if body.name == "player":
		player_in_range = false
		player_nearby.emit(false)

## Interactuar con el NPC (mostrar diálogo)
func interact():
	if player_in_range:
		dialogue_triggered.emit(dialogue_text)
		print("NPC dice: ", dialogue_text)

## Obtener el mensaje de interacción personalizado
func get_interaction_message() -> String:
	return interaction_message

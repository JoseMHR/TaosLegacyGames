extends Area3D

@export var character_name: String = "Sarah"
@export var pickup_color: Color = Color(0.6, 0.2, 0.8, 1) # Purple

func _ready():
	body_entered.connect(_on_body_entered)
	
	_update_avatar()

func _update_avatar():
	var sprite = get_node_or_null("AvatarSprite")
	if not sprite: return
	
	var texture_path = "res://assets/avatar/av_" + character_name.to_lower() + ".png"
	var tex = load(texture_path)
	if tex:
		sprite.texture = tex
		
	var light = get_node_or_null("OmniLight3D")
	if light:
		light.light_color = pickup_color

func _on_body_entered(body):
	if body.name == "player":
		# Use the new Hub unlock function
		AbilityManager.unlock_character_hub(character_name)
		print("Unlocked character for Hubs: ", character_name)
		
		# Visual/Text Feedback
		if body.has_method("flash_screen"):
			body.flash_screen(Color.GREEN)
		if body.has_method("show_notification"):
			body.show_notification("Has desbloqueado a " + character_name)
			
		queue_free()

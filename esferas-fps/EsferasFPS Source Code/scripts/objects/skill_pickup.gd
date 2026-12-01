extends Area3D

@export var character_name: String = "Sarah"
@export var skill_key: String = "Q" # Q, R, F, or specific names
@export var pickup_color: Color = Color.GREEN

func _ready():
	body_entered.connect(_on_body_entered)
	
	_update_icon()
	_animate_float()

func _update_icon():
	var sprite = get_node_or_null("IconSprite")
	if not sprite: return
	
	var texture_path = ""
	
	match character_name:
		"Sarah":
			match skill_key:
				"R": texture_path = "res://assets/skills/hab_gancho.png"
				"Q": texture_path = "res://assets/skills/hab_mente.png"
				"F": texture_path = "res://assets/skills/hab_onda.png"
		"Taos":
			match skill_key:
				"R": texture_path = "res://assets/skills/hab_tiempo.png"
				"Q": texture_path = "res://assets/skills/hab_dash.png"
				"F": texture_path = "res://assets/skills/hab_espadazo.png"
		"Yui":
			match skill_key:
				"Fire": texture_path = "res://assets/skills/hab_fuego.png"
				"Water": texture_path = "res://assets/skills/hab_agua.png"
				"Wind": texture_path = "res://assets/skills/hab_viento.png"
				"Earth": texture_path = "res://assets/skills/hab_tierra.png"
				# Fallback legacy support if needed
				"R": texture_path = "res://assets/skills/hab_fuego.png"
				"Q": texture_path = "res://assets/skills/hab_agua.png"
				"F": texture_path = "res://assets/skills/hab_viento.png"
	
	if texture_path != "":
		var tex = load(texture_path)
		if tex:
			sprite.texture = tex
	
	# Set light color to match (optional tweak)
	var light = get_node_or_null("OmniLight3D")
	if light:
		light.light_color = pickup_color

func _animate_float():
	var sprite = get_node_or_null("IconSprite")
	if not sprite: return
	
	var tween = create_tween().set_loops()
	tween.tween_property(sprite, "position:y", 0.2, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sprite, "position:y", -0.2, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_body_entered(body):
	if body.name == "player":
		AbilityManager.unlock_skill(character_name, skill_key)
		print("Picked up skill: ", character_name, " ", skill_key)
		
		# Visual/Text Feedback
		if body.has_method("flash_screen"):
			body.flash_screen(Color.GREEN)
		if body.has_method("show_notification"):
			body.show_notification("Has adquirido la habilidad " + skill_key)
			
		queue_free()

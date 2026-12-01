extends Area3D

@onready var label = $Label3D

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.name == "player":
		if SaveManager:
			SaveManager.save_game()
			if label:
				label.text = "Game Saved!"
				label.modulate = Color(0, 1, 0)
				await get_tree().create_timer(2.0).timeout
				label.text = "Save Point"
				label.modulate = Color(1, 1, 1)

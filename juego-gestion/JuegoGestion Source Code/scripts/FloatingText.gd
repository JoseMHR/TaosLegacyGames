extends Label

func _ready():
	# Initial settings
	z_index = 100 # Ensure it's on top
	
	# Animate
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 50, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 1.0).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)

func setup(text_value: String, color: Color):
	text = text_value
	modulate = color

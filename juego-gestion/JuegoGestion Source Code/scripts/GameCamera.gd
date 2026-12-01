extends Camera2D

# Configurable zoom levels
@export var pc_zoom_level: Vector2 = Vector2(0.75, 0.75)
@export var mobile_zoom_level: Vector2 = Vector2(2.2, 2.2)

func _ready():
	adjust_zoom()

func adjust_zoom():
	# Check if we are on a mobile device (Android or iOS)
	var os_name = OS.get_name()
	if os_name == "Android" or os_name == "iOS":
		zoom = mobile_zoom_level
		print("Mobile device detected. Setting zoom to: ", mobile_zoom_level)
	else:
		zoom = pc_zoom_level
		print("PC/Other device detected. Setting zoom to: ", pc_zoom_level)

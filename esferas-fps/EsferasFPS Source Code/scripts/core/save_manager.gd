extends Node

const SAVE_PATH = "user://savegame.save"

var pending_load = false

func _ready():
	print("SaveManager initialized")

func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game():
	var save_data = {}
	
	# 1. AbilityManager Data (Characters, Skills)
	if AbilityManager:
		save_data["ability_manager"] = AbilityManager.get_save_data()
	
	# 2. Player Data (Stats, Position?) - Position usually reset to Save Point on load
	# We interpret "Start at Temple" as resetting position to Temple Spawn or the Save Point.
	# The user said "apareceremos en el templo".
	var player = _get_player()
	if player:
		save_data["player_stats"] = player.get_save_data()
	
	# Write to file
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		var json_string = JSON.stringify(save_data)
		file.store_string(json_string)
		print("Game Saved!")
		
		# Optional: Feedback UI
		# if player and player.game_ui: ...
	else:
		printerr("Failed to open save file for writing")

func load_and_continue():
	if not has_save_file():
		return
		
	pending_load = true
	# Load the Temple scene
	get_tree().change_scene_to_file("res://scenes/main/temple_world.tscn")
	
	# The actual data application happens after scene load, 
	# usually triggered by the Level or Player _ready calling back to SaveManager,
	# or SaveManager connecting to scene_changed signal.
	# For simplicity, let's have FirstPersonPlayer check SaveManager.pending_load in _ready.

func apply_load_data(player_node):
	if not pending_load:
		return
		
	if not has_save_file():
		return
		
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
		
	var content = file.get_as_text()
	var json = JSON.new()
	var error = json.parse(content)
	
	if error == OK:
		var data = json.data
		
		# Restore AbilityManager
		if data.has("ability_manager") and AbilityManager:
			AbilityManager.load_save_data(data["ability_manager"])
		
		# Restore Player Stats
		if data.has("player_stats") and player_node:
			player_node.load_save_data(data["player_stats"])
			
		print("Game Loaded!")
	else:
		printerr("JSON Parse Error: ", json.get_error_message())
	
	pending_load = false

func _get_player():
	return get_tree().get_first_node_in_group("player")

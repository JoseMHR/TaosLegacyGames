extends Node

@export var terrain_layer: TileMapLayer
@export var object_layer: TileMapLayer
@export var fog_layer: TileMapLayer
@export var building_container: Node2D
@export var game_ui: CanvasLayer

var selected_building: BuildingData
var grid_content: Dictionary = {} # Vector2i -> BuildingData

# Progression and Limits
var unlocked_buildings: Array[String] = [ID_AYTO] # IDs
var current_houses: int = 0
var max_houses: int = 0
var ayuntamientos_built: int = 0

# Tile Source IDs (From LevelTiles.tres)
const SOURCE_GRASS = 1
const SOURCE_TREE = 4
const SOURCE_STONE = 7
const SOURCE_GOLD = 8
const SOURCE_POLLUTION = 19
const SOURCE_WASTELAND = 6
const SOURCE_WATER_DEEP = 0
const SOURCE_WATER_SHALLOW = 5
const SOURCE_MOUNTAIN = 2

# Building IDs
const ID_AYTO = "ayto"
const ID_CASA = "casa"
const ID_CAMINO = "camino"
const ID_GRANJA = "granja"
const ID_GRANERO = "granero"
const ID_MINA = "mina"
const ID_TELAR = "telar"
const ID_MUELLE = "muelle"
const ID_CULTIVOS = "cultivos"
const ID_CORRAL = "corral"

# Configuration
const BUILDINGS_FREE_POPULATION = [ID_CASA, ID_AYTO, ID_CAMINO, ID_CULTIVOS, ID_CORRAL]


func _ready():
	if game_ui:
		game_ui.building_selected.connect(set_selected_building)
		call_deferred("update_ui_buildings")
	
	# Enhance Visuals
	call_deferred("enhance_mountains")
	
	# Initial selection: NONE
	selected_building = null
	
	print("GameManager Ready. Unlocked: ", unlocked_buildings)
	
	# Global Production Timer
	var timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.one_shot = false
	add_child(timer) # Fixed: Timer was not added to tree
	timer.timeout.connect(_calculate_production)
	
func enhance_mountains():
	# Hack to make mountains bigger (Sprite2D overlay)
	if not object_layer: return
	
	var mountain_tex = load("res://assets/tiles/mountain.png")
	if not mountain_tex:
		print("Mountain texture not found!")
		return
		
	var cells = object_layer.get_used_cells()
	for coords in cells:
		if object_layer.get_cell_source_id(coords) == SOURCE_MOUNTAIN:
			# Instantiate a sprite
			var spr = Sprite2D.new()
			spr.texture = mountain_tex
			spr.position = object_layer.map_to_local(coords)
			# Scale it up!
			spr.scale = Vector2(1.5, 1.5)
			# Adjust offset if needed (anchor bottom?)
			# Tiles usually centered. 
			spr.position.y -= 10 # Move up slightly due to scale?
			
			# Add to scene
			if building_container:
				building_container.add_child(spr)
			else:
				add_child(spr)

# Game Modes
const MODE_NONE = "none"
const MODE_BUILD = "build"
const MODE_GATHER = "recoger"
const MODE_CLEAN = "limpiar"
const MODE_PURIFY = "purificar"

var current_mode = MODE_NONE

func _calculate_production():
	var total_wood = 0
	var total_food = 0
	var total_stone = 0
	var total_gold = 0
	
	for coords in grid_content:
		var data = grid_content[coords]
		
		# Special Logic for Mina (Mine)
		if data.id == ID_MINA:
			# Mines check Object Layer for resources
			var source_id = -1
			if object_layer:
				source_id = object_layer.get_cell_source_id(coords)
				
			if source_id == SOURCE_STONE:
				total_stone += 1
			elif source_id == SOURCE_GOLD:
				total_gold += 1
			# If built on neither, no production
			continue

		if data.produces_resource != "None" and data.produces_resource != "population":
			match data.produces_resource:
				"wood": total_wood += data.production_amount
				"food": total_food += data.production_amount
				"stone": total_stone += data.production_amount
				"gold": total_gold += data.production_amount
	
	if total_wood > 0: Global.wood += total_wood
	if total_food > 0: Global.food += total_food
	if total_stone > 0: Global.stone += total_stone
	if total_gold > 0: Global.gold += total_gold

func set_selected_building(path: String):
	# Use ResourceLoader.exists logic for robustness (like in GameUI)
	if ResourceLoader.exists(path):
		selected_building = load(path)
		current_mode = MODE_BUILD
	else:
		print("Error: resource not found ", path)

func set_action_mode(mode: String):
	print("GameManager: Setting mode to ", mode)
	current_mode = mode
	selected_building = null
	# Global.message_log.emit("Mode set to: " + mode)

func update_ui_buildings():
	print("GameManager updating UI buildings...")
	if game_ui:
		if game_ui.has_method("refresh_buildings"):
			game_ui.refresh_buildings(unlocked_buildings)
		# Connect Action Signal if not already connected
		if not game_ui.action_selected.is_connected(set_action_mode):
			game_ui.action_selected.connect(set_action_mode)
			print("Connected action_selected signal")
	else:
		print("GameUI is null in GameManager")

func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not terrain_layer:
			return
		var mouse_pos = terrain_layer.get_local_mouse_position()
		var coords = terrain_layer.local_to_map(mouse_pos)
		
		# Debug:
		# Global.message_log.emit("Input Click: " + str(coords) + " Mode: " + current_mode)
		
		if current_mode == MODE_BUILD and selected_building:
			attempt_build(coords)
		elif current_mode == MODE_GATHER:
			check_resource_gather(coords)
		elif current_mode == MODE_CLEAN:
			attempt_clean(coords)
		elif current_mode == MODE_PURIFY:
			attempt_purify(coords)
			
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		# Cancel selection
		selected_building = null
		current_mode = MODE_NONE
		Global.message_log.emit("Accion cancelada.")

func attempt_purify(coords: Vector2i):
	# Purify target and neighbors (3x3 area)
	var area_cleared = false
	for x in range(-1, 2):
		for y in range(-1, 2):
			var target = coords + Vector2i(x, y)
			
			# Check Fog Layer for Pollution (High layer)
			var fog_source_id = -1
			if fog_layer:
				fog_source_id = fog_layer.get_cell_source_id(target)
			
			if fog_source_id == SOURCE_POLLUTION:
				# Remove pollution from Fog Layer
				fog_layer.set_cell(target, -1)
				# Do not change ground layer, just reveal what is underneath
				
				shake_visual(target, fog_layer)
				area_cleared = true
	
	if area_cleared:
		Global.message_log.emit("Zona purificada.")
	else:
		# var center_id = -1
		# if fog_layer: center_id = fog_layer.get_cell_source_id(coords)
		# Global.message_log.emit("Nada que purificar.")
		pass

var resource_health: Dictionary = {} # Vector2i -> int (Current Health)

func check_resource_gather(coords: Vector2i):
	# Resources like Tree, Stone, Gold are now in Object Layer
	var source_id = -1
	if object_layer:
		source_id = object_layer.get_cell_source_id(coords)
	
	if source_id == -1: return

	# Durability Check
	if not coords in resource_health:
		resource_health[coords] = 10 # Initialize Health
	
	resource_health[coords] -= 1
	var current_health = resource_health[coords]

	var res_name = ""
	var color = Color.WHITE
	
	if source_id == SOURCE_TREE:
		Global.wood += 10 # +10 per hit
		res_name = "Madera"
		color = Color("8B4513") # Marron
	elif source_id == SOURCE_STONE:
		Global.stone += 10 # +10 per hit
		res_name = "Piedra"
		color = Color("C0C0C0") # Plateado
	elif source_id == SOURCE_GOLD:
		Global.gold += 10 # +10 per hit
		res_name = "Oro"
		color = Color("FFD700") # Dorado
		
	# Visual Feedback on every hit
	shake_visual(coords, object_layer)
	show_floating_text(coords, "+10", color) # +10 generic text
	Global.message_log.emit("Recogiendo %s... (%d restantes)" % [res_name, current_health])

	if current_health <= 0:
		# Remove resource (set to empty in object layer)
		object_layer.set_cell(coords, -1)
		# Ensure there is grass underneath
		if terrain_layer.get_cell_source_id(coords) == -1:
			terrain_layer.set_cell(coords, SOURCE_GRASS, Vector2i(0, 0))
		
		# Cleanup Check
		resource_health.erase(coords)
		Global.message_log.emit("%s agotado!" % res_name)

func shake_visual(coords: Vector2i, layer: TileMapLayer):
	if not layer: return
	
	var source_id = layer.get_cell_source_id(coords)
	var tile_data = layer.tile_set.get_source(source_id)
	if not tile_data: return
	var texture = tile_data.texture
	
	var spr = Sprite2D.new()
	spr.texture = texture
	spr.position = layer.map_to_local(coords)
	
	add_child(spr)
	
	var tween = create_tween()
	tween.tween_property(spr, "rotation", deg_to_rad(15), 0.05)
	tween.tween_property(spr, "rotation", deg_to_rad(-15), 0.05)
	tween.tween_property(spr, "rotation", deg_to_rad(10), 0.05)
	tween.tween_property(spr, "rotation", deg_to_rad(-10), 0.05)
	tween.tween_property(spr, "rotation", 0.0, 0.05)
	tween.tween_callback(spr.queue_free)

func show_floating_text(coords: Vector2i, text: String, color: Color):
	var label = Label.new()
	label.set_script(load("res://scripts/FloatingText.gd"))
	if not label.get_script():
		print("Error loading FloatingText script")
		return
	
	label.position = terrain_layer.map_to_local(coords) - Vector2(20, 10) # Centering approximation
	label.setup(text, color)
	add_child(label)

func attempt_clean(coords: Vector2i):
	# Cleaning is for Wasteland, which is on Terrain Layer
	var source_id = terrain_layer.get_cell_source_id(coords)
	# Global.message_log.emit("Clean ID found: " + str(source_id))
	
	if source_id == SOURCE_WASTELAND:
		# Change to Grass
		terrain_layer.set_cell(coords, SOURCE_GRASS, Vector2i(0, 0))
		Global.message_log.emit("Suelo limpiado.")
	else:
		if source_id != -1:
			Global.message_log.emit("No se puede limpiar esto.")

func get_neighbor_ids(coords: Vector2i) -> Array[String]:
	var neighbors: Array[String] = []
	var offsets = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	for off in offsets:
		var n_coords = coords + off
		if n_coords in grid_content:
			neighbors.append(grid_content[n_coords].id)
	return neighbors

func attempt_build(coords: Vector2i):
	if not selected_building:
		Global.message_log.emit("Ningun edificio seleccionado")
		return

	if not _can_build_at(coords, selected_building):
		return

	build(coords)

func _can_build_at(coords: Vector2i, building: BuildingData) -> bool:
	# 1. Check Fog/Pollution
	if not _is_fog_clear(coords):
		return false

	# 2. Check Terrain Validity (and Object obstructions)
	if not _is_terrain_valid(coords, building):
		return false

	# 3. Check Occupancy (Buildings in grid)
	if coords in grid_content:
		Global.message_log.emit("Casilla ocupada.")
		return false

	# 4. Check Costs (Resources)
	if not _can_afford_resources(building):
		return false

	# 5. Check Limits (Houses)
	if not _check_house_limit(building):
		return false

	# 6. Check Population
	if not _check_population_requirements(building):
		return false

	# 7. Check Connectivity/Adjacency
	if not _check_connectivity_rules(coords, building):
		return false

	return true

func _is_fog_clear(coords: Vector2i) -> bool:
	if fog_layer:
		var fog_id = fog_layer.get_cell_source_id(coords)
		if fog_id != -1:
			if fog_id == SOURCE_POLLUTION:
				Global.message_log.emit("No se puede construir sobre Polucion.")
			else:
				# Global.message_log.emit("Zona no explorada.")
				pass
			return false
	return true

func _is_terrain_valid(coords: Vector2i, building: BuildingData) -> bool:
	var terrain_id = -1
	if terrain_layer:
		terrain_id = terrain_layer.get_cell_source_id(coords)
		
	var object_id = -1
	if object_layer:
		object_id = object_layer.get_cell_source_id(coords)
	
	# Check Obstructions in Object Layer (Trees, Stones, Mountain)
	if object_id != -1:
		# Telar is special: needs Tree
		if building.id == ID_TELAR:
			if object_id == SOURCE_TREE:
				return true
			else:
				Global.message_log.emit("Telar solo se puede construir en Bosque.")
				return false
				
		# Mina is special: needs Stone or Gold (Object Layer)
		if building.id == ID_MINA:
			if object_id == SOURCE_STONE or object_id == SOURCE_GOLD:
				return true
			else:
				Global.message_log.emit("Mina debe construirse sobre Piedra u Oro.")
				return false
		
		# General rule: Cannot build on top of existing objects (Trees, Mountains, etc)
		# Unless we want to allow auto-clearing? For now, strict check.
		Global.message_log.emit("Objeto bloqueando la construccion.")
		return false
	else:
		# If object layer is empty, special cases check
		if building.id == ID_TELAR:
			Global.message_log.emit("Telar solo se puede construir en Bosque.")
			return false
		if building.id == ID_MINA:
			Global.message_log.emit("Mina debe construirse sobre Piedra u Oro.")
			return false
	
	# Check Terrain Layer
	if terrain_id == SOURCE_WASTELAND:
		Global.message_log.emit("No se puede construir sobre Matorrales.")
		return false
		
	if building.id == ID_MUELLE:
		if terrain_id != SOURCE_WATER_SHALLOW:
			Global.message_log.emit("Muelle solo en agua poco profunda.")
			return false
		return true

	# General rule for everything else: No Water
	if terrain_id == SOURCE_WATER_DEEP or terrain_id == SOURCE_WATER_SHALLOW:
		Global.message_log.emit("No se puede construir en agua.")
		return false
		
	# Mountain is likely in object layer now, but checking just in case
	if terrain_id == SOURCE_MOUNTAIN:
		Global.message_log.emit("No se puede construir en montaña.")
		return false
		
	return true

func _can_afford_resources(building: BuildingData) -> bool:
	if building.id == ID_AYTO:
		if ayuntamientos_built > 0 and Global.gold < 1000:
			Global.message_log.emit("Oro insuficiente para Ayuntamiento (Req: 1000).")
			return false
	else:
		if Global.wood < building.wood_cost:
			Global.message_log.emit("Madera insuficiente.")
			return false
	return true

func _check_house_limit(building: BuildingData) -> bool:
	if building.id == ID_CASA:
		if current_houses >= max_houses:
			Global.message_log.emit("Limite de casas alcanzado (%d/%d)." % [current_houses, max_houses])
			return false
	return true

func _check_population_requirements(building: BuildingData) -> bool:
	if building.id not in BUILDINGS_FREE_POPULATION:
		if Global.population_used + 1 > Global.population:
			Global.message_log.emit("Poblacion insuficiente (Usado: %d/%d)." % [Global.population_used, Global.population])
			return false
	return true

func _check_connectivity_rules(coords: Vector2i, building: BuildingData) -> bool:
	var neighbors = get_neighbor_ids(coords)
	
	# Special rules first
	if building.id == ID_GRANJA:
		if ID_CAMINO not in neighbors:
			Global.message_log.emit("Granja debe estar junto a un Camino.")
			return false
		return true
		
	if building.id == ID_CULTIVOS:
		if not (ID_GRANERO in neighbors or ID_CULTIVOS in neighbors):
			Global.message_log.emit("Cultivos debe estar junto a Granero o Cultivos.")
			return false
		return true
		
	if building.id == ID_MUELLE:
		# Check adjacency to land
		var has_land = false
		for off in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n_id = -1
			if terrain_layer:
				n_id = terrain_layer.get_cell_source_id(coords + off)
			if n_id != SOURCE_WATER_DEEP and n_id != SOURCE_WATER_SHALLOW and n_id != -1:
				has_land = true
				break
		if not has_land:
			Global.message_log.emit("Muelle debe estar junto a tierra firme.")
			return false
		return true

	if building.id == ID_CAMINO:
		if not (ID_AYTO in neighbors or ID_CAMINO in neighbors):
			Global.message_log.emit("Camino debe estar junto a Ayuntamiento o Camino.")
			return false
		return true
		
	# General buildings
	if building.id != ID_AYTO:
		if not (ID_CAMINO in neighbors or neighbors.size() > 0):
			Global.message_log.emit("Edificio debe estar conectado (junto a Camino o Edificio).")
			return false
			
	return true

func build(coords: Vector2i):
	# Deduct Cost
	if selected_building.id == ID_AYTO:
		if ayuntamientos_built > 0:
			Global.gold -= 1000
	else:
		Global.wood -= selected_building.wood_cost

	# Instantiate
	var b_scene = preload("res://scenes/Building.tscn").instantiate()
	b_scene.position = terrain_layer.map_to_local(coords)
	
	# Visuals
	if selected_building.texture:
		var sprite = b_scene.get_node("Sprite2D")
		if sprite:
			sprite.texture = selected_building.texture
			var tex_size = selected_building.texture.get_size()
			if tex_size != Vector2.ZERO:
				sprite.scale = Vector2(64, 64) / tex_size
	
	var label = b_scene.get_node("Label")
	if label:
		label.text = selected_building.display_name
		
	# Instant Effects (Population)
	if selected_building.produces_resource == "population" and selected_building.production_amount > 0:
		Global.population += selected_building.production_amount
		Global.message_log.emit("Poblacion aumentada en " + str(selected_building.production_amount))

	# Population Usage
	if selected_building.id not in BUILDINGS_FREE_POPULATION:
		Global.population_used += 1

	building_container.add_child(b_scene)
	grid_content[coords] = selected_building
	Global.message_log.emit("Construido %s" % selected_building.display_name)
	
	# Post-Build Effects
	_on_building_processed(selected_building)

func _on_building_processed(data: BuildingData):
	var id = data.id
	var updated = false
	
	match id:
		ID_AYTO:
			ayuntamientos_built += 1
			max_houses += 2
			updated = _unlock(ID_CAMINO, updated)
			updated = _unlock(ID_CASA, updated)
		ID_CASA:
			current_houses += 1
			updated = _unlock(ID_TELAR, updated)
			updated = _unlock(ID_MINA, updated)
			updated = _unlock(ID_GRANERO, updated)
			updated = _unlock(ID_GRANJA, updated)
			updated = _unlock(ID_MUELLE, updated)
		ID_GRANERO:
			updated = _unlock(ID_CULTIVOS, updated)
		ID_GRANJA:
			updated = _unlock(ID_CORRAL, updated)
			
	if updated:
		update_ui_buildings()
		Global.message_log.emit("Nuevos edificios desbloqueados!")

func _unlock(new_id: String, current_state: bool) -> bool:
	if new_id not in unlocked_buildings:
		unlocked_buildings.append(new_id)
		return true
	return current_state

class_name FirstPersonPlayer
extends CharacterBody3D

## Controlador del jugador en primera persona
## Maneja movimiento, cámara, poderes y cambio de personajes
## Soporta controles de PC (WASD + mouse) y móvil (joystick + touchpad)

#region Properties
# ============================================================================
# REFERENCIAS A NODOS
# ============================================================================

@onready var head: Node3D = $head

## Referencia al joystick virtual para controles móviles
@export var joystick_touch_pad: Control

## Referencia a la UI del juego
var game_ui: Control = null

# ============================================================================
# VARIABLES DE MOVIMIENTO
# ============================================================================

## Gravedad obtenida de la configuración del proyecto
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

## Vector de entrada de movimiento
var movement_input_vector: Vector2 = Vector2.ZERO

## Velocidad de giro (radianes/segundo)
@export var turn_speed: float = 2.5

## Aceleración de giro (suavizado)
@export var turn_smoothing: float = 10.0

var _current_turn_velocity: float = 0.0

## Indica si el botón de salto fue presionado
var jump_just_pressed: bool = false

## Objeto interactable cercano (ej: puerta)
var nearby_interactable = null

## Referencia al label de mensaje de interacción
var interaction_message_label: Label = null

## Referencia al label de diálogo
var dialogue_label: Label = null

## Referencia al gestor de energía
var energy_manager: Node = null

## Indica si la habilidad Q está activa (para consumo continuo de energía)
var is_q_ability_active: bool = false

## Indica si la habilidad R de Taos está activa (Time Slow - consumo continuo)
var is_taos_r_active: bool = false

## Velocidad extra del dash que decae con el tiempo
var dash_velocity: Vector3 = Vector3.ZERO
var applied_dash_velocity: Vector3 = Vector3.ZERO

## Punto de reaparición (spawn)
var spawn_point: Vector3 = Vector3.ZERO

## Indica si el jugador está en el agua
var is_in_water: bool = false

## Contador de saltos para el doble salto de Sarah
var jump_count: int = 0

## Referencia al efecto visual del dash de Taos
var dash_effect: Control = null

const INTERACTION_REACH: float = 10.0

# ============================================================================
# HOOK (SARAH)
# ============================================================================

@export var hook_scene: PackedScene = preload("res://scenes/objects/hook.tscn")

## Hook activo actualmente
var active_hook = null

## Indica si el jugador está siendo jalado por el hook
var is_being_pulled: bool = false

## Punto objetivo al que el jugador está siendo jalado
var pull_target_point: Vector3 = Vector3.ZERO

## Velocidad al ser jalado por el hook
var pull_speed: float = GameConstants.HOOK_PULL_SPEED

# ============================================================================
# ESTADISTICAS (MONEY, EXP, LEVEL)
# ============================================================================

var money: int = 0
var experience: int = 0
var level: int = 1

func add_money(amount: int):
	money += amount
	print("Money added: ", amount, " Current Money: ", money)
	# Update UI if available
	if game_ui and game_ui.has_method("update_stats_ui"):
		game_ui.update_stats_ui(money, experience, level)

func add_experience(amount: int):
	experience += amount
	print("Experience added: ", amount, " Current Exp: ", experience)
	# Level up logic could go here later
	if game_ui and game_ui.has_method("update_stats_ui"):
		game_ui.update_stats_ui(money, experience, level)

func set_level(new_level: int):
	level = new_level
	print("Level set to: ", level)
	if game_ui and game_ui.has_method("update_stats_ui"):
		game_ui.update_stats_ui(money, experience, level)

func heal_to_max():
	current_health = max_health
	print("Healed to max: ", current_health)
	if game_ui and game_ui.has_method("update_health_ui"):
		game_ui.update_health_ui(current_health, max_health)

func take_damage(amount: int):
	current_health -= amount
	if current_health < 0: current_health = 0
	
	print("Player took damage: ", amount, " Current HP: ", current_health)
	
	# Update UI
	if game_ui and game_ui.has_method("update_health_ui"):
		game_ui.update_health_ui(current_health, max_health)
		
	# Visual Feedback (Red Flash)
	flash_screen(Color.RED)
	
	if current_health <= 0:
		die()

func die():
	print("Player Died!")
	# For now, just reset or log. Respawn logic can be added later.
	# Reset to max for convenience in this demo/test phase if requested, 
	# but user said "start combat with health out of combat".
	# If dead, maybe restart scene or respawn?
	# User didn't specify death behavior, only damage.
	# I'll just leave it at 0 for now or maybe small respawn logic?
	# Let's respawn at start point
	global_transform.origin = spawn_point
	current_health = max_health
	if game_ui and game_ui.has_method("update_health_ui"):
		game_ui.update_health_ui(current_health, max_health)

# ============================================================================
# PERSONAJES
# ============================================================================

## Personajes disponibles
enum Character {SARAH, TAOS, YUI, NONE}
## Personaje actualmente seleccionado
var current_character: Character = Character.NONE

# ============================================================================
# GRAVITY GUN (SARAH)
# ============================================================================

## Objeto actualmente sostenido por el Gravity Gun
var held_object: RigidBody3D = null

## Objeto actualmente resaltado (bajo el cursor)
var hovered_object: RigidBody3D = null

# ============================================================================
# HABILIDADES Y PODERES
# ============================================================================

## Escena del Force Strike
@export var force_strike_scene: PackedScene = preload("res://scenes/objects/force_strike.tscn")

## Indica si el Force Strike está disponible (cooldown)
var can_use_force: bool = true

## Indica si el Dash está disponible (cooldown)
var can_dash: bool = true

@export var projectile_scene: PackedScene = preload("res://scenes/objects/projectile.tscn")
#endregion

#region Lifecycle
@export var max_health: int = 100
var current_health: int = 100

func _ready():
	# Guardar posición inicial como spawn point
	spawn_point = global_transform.origin
	current_health = max_health

	# Buscar joystick si no está asignado
	if not joystick_touch_pad:
		joystick_touch_pad = get_node_or_null("../../ui/joystick_touch_pad")
		if not joystick_touch_pad:
			push_warning("Joystick virtual no encontrado - controles táctiles no disponibles")
	
	# Buscar Game UI para cambiar iconos (MOVIDO AL PRINCIPIO)
	game_ui = get_node_or_null("../../ui")

	# Initialize UI with default character (Sarah)
	# Using call_deferred because Game UI might not be ready yet (onready vars null)
	if game_ui:
		if game_ui.has_method("update_character_ui"):
			game_ui.call_deferred("update_character_ui", "None")
		if game_ui.has_method("update_stats_ui"):
			game_ui.call_deferred("update_stats_ui", money, experience, level)
		if game_ui.has_method("update_health_ui"):
			game_ui.call_deferred("update_health_ui", current_health, max_health)
	
	# Capturar mouse solo en PC
	var os_name = OS.get_name()
	if os_name in ["Windows", "macOS", "Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Configurar Actions (Mapping programático para soportar TouchScreenButtons)
	_setup_input_map()
	
	# Inicializar UI de personaje
	update_character_ui()
	
	# Buscar label de mensaje de interacción
	interaction_message_label = get_node_or_null("../../ui/interaction_message")
	
	# Buscar label de diálogo
	dialogue_label = get_node_or_null("../../ui/dialogue_label")
	if dialogue_label:
		dialogue_label.visible = false
	
	# Obtener referencia al EnergyManager
	energy_manager = get_node_or_null("/root/EnergyManager")
	if not energy_manager:
		push_warning("EnergyManager no encontrado - sistema de energía no disponible")
	else:
		# Conectar señal de energía agotada
		energy_manager.energy_depleted.connect(_on_energy_depleted)
	
	# Buscar efecto de dash
	dash_effect = get_node_or_null("../../ui/dash_effect")
	if not dash_effect:
		push_warning("Dash effect no encontrado - efecto visual no disponible")
		

	# Conectar señales de objetos interactables (diferido para asegurar que la escena esté cargada)
	call_deferred("connect_interactables")
	
	# Conectar señales de AbilityManager
	if AbilityManager:
		AbilityManager.character_unlocked.connect(_on_character_unlocked)
		AbilityManager.character_locked.connect(_on_character_locked)
		AbilityManager.skill_unlocked.connect(_on_skill_unlocked)
		if AbilityManager.has_signal("yui_loadout_changed"):
			AbilityManager.yui_loadout_changed.connect(_on_yui_loadout_changed)
	
	# Reset priority - Removed undeclared variable
	
	# Check for Test/Demo mode (God Mode)
	if AbilityManager:
		AbilityManager.check_test_mode()
	
	# Check for pending save load
	if SaveManager and SaveManager.has_method("apply_load_data"):
		SaveManager.apply_load_data(self)
		
	# Check initial state
	call_deferred("force_update_character")

func _setup_input_map():
	# Define action names and their default keys
	var input_actions = {
		"jump": KEY_SPACE,
		"ability_q": KEY_Q,
		"ability_e": KEY_E,
		"ability_r": KEY_R,
		"ability_f": KEY_F,
		"switch_1": KEY_1,
		"switch_2": KEY_2,
		"switch_3": KEY_3
	}
	
	for action in input_actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var ev = InputEventKey.new()
			ev.keycode = input_actions[action]
			InputMap.action_add_event(action, ev)

func connect_interactables():
	# Buscar todos los objetos interactables en la escena
	var interactables = get_tree().get_nodes_in_group("interactable")
	print("Conectando ", interactables.size(), " objetos interactables")
	for obj in interactables:
		if obj.has_signal("player_nearby"):
			if not obj.player_nearby.is_connected(_on_interactable_nearby):
				obj.player_nearby.connect(_on_interactable_nearby.bind(obj))
				print("Conectado a: ", obj.name)
#endregion

#region Input & Movement
# Camera Tilt Variables
var camera_tilt_index: int = 0 # 0=Center, -1=Down, 1=Up
var current_tilt_angle: float = 0.0

func _physics_process(delta):
	# Remove applied dash velocity from previous frame to avoid accumulation
	velocity -= applied_dash_velocity
	applied_dash_velocity = Vector3.ZERO
	
	# Handle Camera Tilt
	var target_angle = 0.0
	if camera_tilt_index == -1: target_angle = -45.0
	elif camera_tilt_index == 1: target_angle = 45.0
	
	current_tilt_angle = move_toward(current_tilt_angle, target_angle, 150.0 * delta)
	head.rotation_degrees.x = current_tilt_angle

	# Standard movement and look (REMOVED LOOK)
	# if joystick_touch_pad:
	# 	look(-joystick_touch_pad.get_touchpad_delta())
	
	# Consumir energía si la habilidad Q está activa (Sarah)
	if is_q_ability_active and current_character == Character.SARAH and held_object:
		if energy_manager:
			if not energy_manager.consume_energy_per_second(GameConstants.ENERGY_COST_FREEZE_PER_SEC, delta):
				# No hay suficiente energía, desactivar habilidad
				print("Energía agotada - desactivando Gravity Gun")
				drop_object()
				is_q_ability_active = false
	
	# Consumir energía si Time Slow está activo (Taos R)
	if is_taos_r_active and current_character == Character.TAOS:
		if energy_manager:
			if not energy_manager.consume_energy_per_second(GameConstants.ENERGY_COST_TIME_SLOW_PER_SEC, delta):
				# No hay suficiente energía, desactivar Time Slow
				print("Energía agotada - desactivando Time Slow")
				get_tree().call_group("time_affected", "restore_time")
				is_taos_r_active = false
				if dash_effect and dash_effect.has_method("stop_sustained_effect"):
					dash_effect.stop_sustained_effect()
	
	# Gravity Gun Logic
	update_hover()
	update_held_object(delta)
	
	if is_being_pulled:
		var dir = (pull_target_point - global_transform.origin).normalized()
		velocity = dir * pull_speed
		
		# Stop if close enough OR if hitting a wall OR hitting ceiling
		if global_transform.origin.distance_to(pull_target_point) < 1.5 or is_on_wall() or is_on_ceiling():
			is_being_pulled = false
			velocity = Vector3.ZERO
			if active_hook:
				active_hook.finish()
				active_hook = null
	else:
		# Add the gravity.
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			# Reset jump counter when on floor
			jump_count = 0

		# Handle jump.
		var can_jump = false
		var jump_velocity = GameConstants.JUMP_VELOCITY
		
		# Sarah can double jump
		if current_character == Character.SARAH:
			if AbilityManager.is_character_unlocked("Sarah"):
				can_jump = jump_count < 2
			else:
				can_jump = is_on_floor()
		# Taos has enhanced jump (1.5x) but single jump only
		elif current_character == Character.TAOS:
			can_jump = is_on_floor()
			if AbilityManager.is_character_unlocked("Taos"):
				jump_velocity = GameConstants.JUMP_VELOCITY * 1.5
		# Other characters have normal single jump
		else:
			can_jump = is_on_floor()
		
		# Apply water jump penalty
		if is_in_water:
			jump_velocity *= 0.5
		
		# Removed Input.is_key_pressed(KEY_SPACE) to prevent instant double jump
		if jump_just_pressed and can_jump:
			# If nearby interactable, jump is disabled via input check, but double check here
			if nearby_interactable == null:
				jump_just_pressed = false
				velocity.y = jump_velocity
				jump_count += 1

		# Get the input direction and handle the movement/deceleration.
		var input_dir = Vector2.ZERO
		if joystick_touch_pad:
			input_dir = joystick_touch_pad.get_joystick()
		
		# Add keyboard input
		if Input.is_key_pressed(KEY_W):
			input_dir.y -= 1
		if Input.is_key_pressed(KEY_S):
			input_dir.y += 1
		if Input.is_key_pressed(KEY_A):
			input_dir.x -= 1
		if Input.is_key_pressed(KEY_D):
			input_dir.x += 1
			
		# Normalize input if length > 1 to prevent faster diagonal movement
		if input_dir.length() > 1:
			input_dir = input_dir.normalized()
			
		# Apply character-specific speed multipliers
		var speed = GameConstants.PLAYER_SPEED
		if current_character == Character.TAOS:
			speed = GameConstants.PLAYER_SPEED * 1.5
		
		# Apply water slowdown
		if is_in_water:
			speed *= 0.5
			
		# TANK CONTROLS IMPLEMENTATION
		# Rotate based on X input (A/D or Joystick Left/Right) with smoothing
		var target_turn_velocity = - input_dir.x * turn_speed
		_current_turn_velocity = move_toward(_current_turn_velocity, target_turn_velocity, turn_smoothing * delta)
		
		if not is_zero_approx(_current_turn_velocity):
			rotate_y(_current_turn_velocity * delta)
			
		# Move forward/backward based on Y input (W/S or Joystick Up/Down)
		var direction = (transform.basis * Vector3(0, 0, input_dir.y)).normalized()
		
		# Reset head pitch to 0 just in case (OVERRIDDEN BY TILT)
		# head.rotation.x = 0 
		
		if direction:
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		else:
			velocity.x = move_toward(velocity.x, 0, speed)
			velocity.z = move_toward(velocity.z, 0, speed)

		# Apply dash velocity (Taos)
		if dash_velocity.length_squared() > 0.1:
			# Decay dash velocity
			dash_velocity = dash_velocity.move_toward(Vector3.ZERO, 50.0 * delta)
			velocity.x += dash_velocity.x
			velocity.z += dash_velocity.z
			applied_dash_velocity.x = dash_velocity.x
			applied_dash_velocity.z = dash_velocity.z
		else:
			dash_velocity = Vector3.ZERO
			applied_dash_velocity = Vector3.ZERO

	move_and_slide()
	
func _input(event):
	# Mouse motion for camera control (PC) - CRIPPLED FOR TANK CONTROLS
	# if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
	# 	rotate_y(-event.relative.x * GameConstants.MOUSE_SENSITIVITY)
	# 	head.rotate_x(-event.relative.y * GameConstants.MOUSE_SENSITIVITY)
	# 	head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))
	# Action inputs (Keyboard + Touch)
	if event.is_action_pressed("jump"):
		if nearby_interactable:
			# Context sensitive: Jump becomes Interact
			shoot_e()
		else:
			jump_just_pressed = true
	# Camera Tilt Z (Down) / C (Up) OR Actions
	elif (event is InputEventKey and event.keycode == KEY_Z and event.pressed and not event.echo) or event.is_action_pressed("cam_zoom_out"):
		camera_tilt_index = max(-1, camera_tilt_index - 1)
	elif (event is InputEventKey and event.keycode == KEY_C and event.pressed and not event.echo) or event.is_action_pressed("cam_zoom_in"):
		camera_tilt_index = max(-1, min(1, camera_tilt_index + 1))
		
	elif event.is_action_pressed("ability_q"):
		shoot_q()
	elif event.is_action_pressed("ability_e"):
		shoot_e()
	elif event.is_action_pressed("ability_r"):
		shoot_r()
	elif event.is_action_pressed("ability_f"):
		shoot_f()
	elif event.is_action_pressed("switch_1"):
		switch_to_sarah()
	elif event.is_action_pressed("switch_2"):
		switch_to_taos()
	elif event.is_action_pressed("switch_3"):
		switch_to_yui()

func look(_look_vector: Vector2) -> void:
	# Tank controls are active - Look disabled
	pass
#endregion

#region Interaction
func update_hover():
	if held_object:
		if hovered_object:
			unhighlight_object(hovered_object)
			hovered_object = null
		return

	var camera = head.get_node("Camera3D")
	var space_state = get_world_3d().direct_space_state
	var screen_center = get_viewport().get_visible_rect().size / 2
	var from = camera.project_ray_origin(screen_center)
	var to = from + camera.project_ray_normal(screen_center) * INTERACTION_REACH
	
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self.get_rid()]
	
	var result = space_state.intersect_ray(query)
	
	var new_hovered = null
	if result and result.collider is RigidBody3D:
		new_hovered = result.collider
	
	hovered_object = new_hovered

func highlight_object(obj):
	# Try to find a MeshInstance3D child to highlight
	for child in obj.get_children():
		if child is MeshInstance3D:
			var mat = child.get_active_material(0)
			if mat:
				# Create a duplicate to not affect other instances if shared
				# But for efficiency in this demo we might just modify if unique
				# Let's assume we can modify emission
				if not mat.resource_local_to_scene:
					mat = mat.duplicate()
					child.set_surface_override_material(0, mat)
				
				mat.emission_enabled = true
				mat.emission = Color(0, 1, 0) # Green glow
				mat.emission_energy_multiplier = 2.0

func unhighlight_object(obj):
	for child in obj.get_children():
		if child is MeshInstance3D:
			var mat = child.get_active_material(0)
			if mat:
				mat.emission_enabled = false

func grab_object(obj):
	held_object = obj
	hovered_object = null # Clear hovered so update_hover doesn't mess with it
	held_object.gravity_scale = 0.0 # Disable gravity while holding
	# Optional: Disable collision with player to prevent pushing yourself
	held_object.add_collision_exception_with(self)
	highlight_object(held_object)

func drop_object():
	if held_object:
		unhighlight_object(held_object)
		held_object.gravity_scale = 1.0 # Restore gravity
		held_object.remove_collision_exception_with(self)
		held_object = null

func throw_object():
	if held_object:
		unhighlight_object(held_object)
		var camera = head.get_node("Camera3D")
		var dir = - camera.global_transform.basis.z
		
		held_object.gravity_scale = 1.0
		held_object.remove_collision_exception_with(self)
		held_object.apply_central_impulse(dir * GameConstants.GRAVITY_GUN_THROW_FORCE)
		held_object = null

func update_held_object(_delta):
	if held_object:
		var camera = head.get_node("Camera3D")
		var target_pos = camera.global_transform.origin - camera.global_transform.basis.z * GameConstants.GRAVITY_GUN_HOLD_DISTANCE
		
		var current_pos = held_object.global_transform.origin
		var dir = target_pos - current_pos
		
		# Apply velocity to move towards target position
		# Using linear_velocity for smooth physics movement
		held_object.linear_velocity = dir * GameConstants.GRAVITY_GUN_GRAB_POWER


func _on_interactable_nearby(is_near: bool, obj):
	if is_near:
		nearby_interactable = obj
		
		# Change jump button to context icon
		if game_ui and game_ui.has_method("set_jump_button_state"):
			var interaction_type = "interact" # Default
			
			# Check for NPC (assuming NPCs are in "npc" group or have "start_dialogue" method/signal)
			if obj.is_in_group("npc") or obj.has_method("start_dialogue") or obj.has_signal("dialogue_triggered"):
				interaction_type = "talk"
			
			game_ui.set_jump_button_state(interaction_type)
			
		if interaction_message_label:
			# Usar mensaje personalizado si el objeto lo tiene
			if obj.has_method("get_interaction_message"):
				interaction_message_label.text = obj.get_interaction_message()
			else:
				interaction_message_label.text = "Pulsa Saltar para interactuar"
			interaction_message_label.visible = true

	else:
		if nearby_interactable == obj:
			nearby_interactable = null
			if interaction_message_label:
				interaction_message_label.visible = false
			if dialogue_label:
				dialogue_label.visible = false
			
			# Reset jump button to jump icon
			if game_ui and game_ui.has_method("set_jump_button_state"):
				game_ui.set_jump_button_state("jump")


func _on_dialogue_triggered(dialogue_text: String):
	if dialogue_label:
		dialogue_label.text = dialogue_text
		dialogue_label.visible = true
		# Ocultar diálogo después de 3 segundos
		await get_tree().create_timer(3.0).timeout
		if dialogue_label:
			dialogue_label.visible = false

func flash_screen(color: Color = Color.WHITE):
	if dash_effect and dash_effect.has_method("play_effect"):
		dash_effect.play_effect(color)

func show_notification(message: String):
	if game_ui and game_ui.has_method("show_notification"):
		game_ui.show_notification(message)
#endregion

#region Abilities
func find_closest_movable_object() -> RigidBody3D:
	var space_state = get_world_3d().direct_space_state
	var shape = SphereShape3D.new()
	shape.radius = 10.0 # Range automatico
	
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = global_transform
	query.exclude = [self.get_rid()]
	
	var results = space_state.intersect_shape(query)
	var closest_obj = null
	var closest_dist = 999.0
	
	for result in results:
		if result.collider is RigidBody3D:
			var dist = global_position.distance_to(result.collider.global_position)
			if dist < closest_dist:
				closest_dist = dist
				closest_obj = result.collider
				
	return closest_obj

func shoot_q():
	match current_character:
		Character.SARAH:
			# Verificar energía antes de activar/desactivar Gravity Gun
			if held_object:
				drop_object()
				is_q_ability_active = false
			else:
				# Auto-target closest movable object
				var target = find_closest_movable_object()
				
				# Check if Q is unlocked
				if not AbilityManager.is_skill_unlocked("Sarah", "Q"):
					print("Habilidad Q no desbloqueada")
					return

				# Verificar que haya energía suficiente para activar
				if energy_manager and energy_manager.has_energy(1.0):
					if target:
						grab_object(target)
						is_q_ability_active = true
					else:
						print("No object found nearby")
				else:
					print("No hay suficiente energía para usar Gravity Gun")
		Character.TAOS:
			# Dash - Consume 30 de energía (MOVED FROM F)
			if not AbilityManager.is_skill_unlocked("Taos", "Q"):
				print("Habilidad Q (Dash) no desbloqueada")
				return
				
			if not can_dash:
				return
			
			if energy_manager and energy_manager.has_energy(GameConstants.ENERGY_COST_DASH):
				if energy_manager.consume_energy(GameConstants.ENERGY_COST_DASH):
					var forward = - head.global_transform.basis.z
					# Remove Y component to dash horizontally
					forward.y = 0
					forward = forward.normalized()
					
					# Apply dash velocity (additive)
					dash_velocity = forward * 35.0
					
					# Trigger visual effect (White flash)
					if dash_effect and dash_effect.has_method("play_effect"):
						dash_effect.play_effect(Color.WHITE)
					
					can_dash = false
					await get_tree().create_timer(1.0).timeout
					can_dash = true
			else:
				print("No hay suficiente energía para Dash")
		Character.YUI:
			var skill_name = AbilityManager.get_yui_equipped_skill("Q")
			if not AbilityManager.is_skill_unlocked("Yui", skill_name):
				print("Habilidad Q (", skill_name, ") no desbloqueada")
				return
			_execute_yui_skill(skill_name)
		Character.NONE:
			print("Ningún personaje seleccionado (Q)")

func shoot_e():
	# Universal action button for all characters
	# Interact with nearby objects (doors, items, etc.)
	if nearby_interactable and nearby_interactable.has_method("interact"):
		nearby_interactable.interact()
		# Si es un NPC, conectar señal de diálogo
		if nearby_interactable.has_signal("dialogue_triggered"):
			if not nearby_interactable.dialogue_triggered.is_connected(_on_dialogue_triggered):
				nearby_interactable.dialogue_triggered.connect(_on_dialogue_triggered)
	else:
		print("No interactable object nearby")

## Dispara un proyectil del color y tamaño especificados
func shoot(color: Color, scale_modifier: float = 1.0): # Returns Variant (Projectile or null)
	if not projectile_scene:
		return null
		
	var projectile = projectile_scene.instantiate()
	get_parent().add_child(projectile)
	
	projectile.global_transform.origin = head.global_transform.origin - head.global_transform.basis.z * 1.0
	projectile.set_color(color)
	projectile.scale = Vector3.ONE * scale_modifier
	
	var direction = - head.global_transform.basis.z
	projectile.apply_central_impulse(direction * GameConstants.PROJECTILE_FORCE)
	return projectile

## Activa la habilidad R del personaje actual
func shoot_r():
	match current_character:
		Character.SARAH:
			if AbilityManager.is_skill_unlocked("Sarah", "R"):
				use_hook()
			else:
				print("Habilidad R (Gancho) no desbloqueada")
		Character.TAOS:
			print("Taos R pressed")
			
			if not AbilityManager.is_skill_unlocked("Taos", "R"):
				print("Habilidad R (Relentizar) no desbloqueada")
				return
			# Time Slow - Consume 40 por segundo (igual que Sarah Q)
			# Toggle logic: If active, deactivate
			if is_taos_r_active:
				get_tree().call_group("time_affected", "restore_time")
				is_taos_r_active = false
				if dash_effect and dash_effect.has_method("stop_sustained_effect"):
					dash_effect.stop_sustained_effect()
				return
				
			if not is_taos_r_active:
				if energy_manager and energy_manager.has_energy(1.0):
					is_taos_r_active = true
					
					# Visual effect
					if dash_effect and dash_effect.has_method("start_sustained_effect"):
						dash_effect.start_sustained_effect(Color.GREEN)
						
					get_tree().call_group("time_affected", "slow_time")
					
					# Max duration timer (optional, since energy limits it too)
					await get_tree().create_timer(6.0).timeout
					
					# Only restore if still active (might have been stopped by energy depletion or toggle)
					if is_taos_r_active:
						get_tree().call_group("time_affected", "restore_time")
						is_taos_r_active = false
						if dash_effect and dash_effect.has_method("stop_sustained_effect"):
							dash_effect.stop_sustained_effect()
				else:
					print("No hay suficiente energía para Time Slow")
		Character.YUI:
			var combo_skill = AbilityManager.get_yui_combo_skill()
			if combo_skill == "":
				print("No hay combo disponible (necesitas 2 elementos)")
				return
			_execute_yui_combo(combo_skill)
		Character.NONE:
			print("Ningún personaje seleccionado (R)")

func _execute_yui_combo(combo_name: String):
	if not energy_manager: return
	
	# Combo Skill Execution
	# "Smoke", "Meteor", "FireTornado", "Lightning", "Ice", "Plant"
	# Using 'shoot' for projectiles with "imagined" variations (scale, color)
	
	var cost = 50.0 # Higher cost for combos?
	
	if energy_manager.has_energy(cost):
		if energy_manager.consume_energy(cost):
			match combo_name:
				"Smoke":
					# Gray, Slow, Big
					# Ideally should linger, but for now projectile
					var p = shoot(Color.DIM_GRAY, 3.0)
					if p: p.gravity_scale = 0.5 # Floaty
				"Meteor":
					# Orange/Brown, Big, Heavy
					var p = shoot(Color(0.8, 0.4, 0.1), 4.0)
					if p: p.gravity_scale = 2.0 # Heavy
				"FireTornado":
					# OrangeRed, Medium, Fast spin? (Spin logic not in projectile, visual only)
					# Maybe shoot multiple? Just one for now.
					shoot(Color.ORANGE_RED, 2.5)
				"Lightning":
					# Yellow, Small, Very Fast
					var p = shoot(Color.YELLOW, 0.5)
					if p: p.apply_central_impulse(p.linear_velocity * 2.0) # Triple speed
				"Ice":
					# Cyan, Medium, Standard?
					shoot(Color.CYAN, 1.5)
				"Plant":
					# Green, Medium
					shoot(Color.GREEN, 1.5)
				_:
					print("Combo no implementado: ", combo_name)
	else:
		print("No hay suficiente energía para ", combo_name)

#endregion

#region Abilities
func shoot_f():
	match current_character:
		Character.SARAH:
			if held_object:
				throw_object()
				return
			# Verificar energía antes de usar Force Strike
			if not AbilityManager.is_skill_unlocked("Sarah", "F"):
				print("Habilidad F (Fuerza) no desbloqueada")
				return

			if energy_manager and energy_manager.has_energy(GameConstants.ENERGY_COST_FORCE_STRIKE):
				if energy_manager.consume_energy(GameConstants.ENERGY_COST_FORCE_STRIKE):
					use_force_strike() # Default White/Wind-ish
			else:
				print("No hay suficiente energía para usar Force Strike")
		Character.TAOS:
			# Normal Attack (Refactored) - Consume 20 de energía
			if not AbilityManager.is_skill_unlocked("Taos", "F"):
				print("Habilidad F (Espada) no desbloqueada")
				return
				
			if energy_manager and energy_manager.has_energy(20.0):
				if energy_manager.consume_energy(20.0):
					# Visual Effect Only for now
					if game_ui and game_ui.has_method("play_attack_effect"):
						game_ui.play_attack_effect()
					print("Taos Normal Attack Used!")
			else:
				print("No hay suficiente energía para Ataque Normal")
		Character.YUI:
			var skill_name = AbilityManager.get_yui_equipped_skill("F")
			if not AbilityManager.is_skill_unlocked("Yui", skill_name):
				print("Habilidad F (", skill_name, ") no desbloqueada")
				return
			_execute_yui_skill(skill_name)
		Character.NONE:
			print("Ningún personaje seleccionado (F)")

func _execute_yui_skill(skill_name: String):
	if not energy_manager: return
	
	# All Yui skills use generic colored projectiles now (Simplification request)
	# User: "fire: red ball, water: blue ball, earth: brown ball, wind: white ball"
	
	# We use the 'shoot' function which spawns a projectile_scene
	# Cost: Unified to 30 for simplicity or use specific constants if available?
	# Using 30 for all to be safe for now, can refine later.
	
	var cost = 30.0
	
	if energy_manager.has_energy(cost):
		if energy_manager.consume_energy(cost):
			match skill_name:
				"Earth":
					shoot(Color(0.6, 0.4, 0.2), 2.0) # Brown, slightly larger
				"Water":
					shoot(Color.BLUE, 2.0)
				"Fire":
					shoot(Color.RED, 2.0)
				"Wind":
					shoot(Color.WHITE, 2.0)
				_:
					print("Skill no implementado: ", skill_name)
	else:
		print("No hay suficiente energía para ", skill_name)

func use_force_strike(color: Color = Color.WHITE):
	if not can_use_force:
		return
		
	if not force_strike_scene:
		return
		
	var strike = force_strike_scene.instantiate()
	get_parent().add_child(strike)
	
	# Launch from hand position, slightly forward to avoid clipping
	var hand_offset = Vector3(0.5, -0.5, -1.0) # Adjusted for Area3D
	var hand_pos = head.global_transform * hand_offset
	strike.global_transform.origin = hand_pos
	
	if strike.has_method("set_color"):
		strike.set_color(color)
	
	# Raycast from camera center to find target (Same as hook)
	var camera = head.get_node("Camera3D")
	var space_state = get_world_3d().direct_space_state
	var screen_center = get_viewport().get_visible_rect().size / 2
	var from = camera.project_ray_origin(screen_center)
	var to = from + camera.project_ray_normal(screen_center) * 100.0
	
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self.get_rid()]
	
	var result = space_state.intersect_ray(query)
	var target_point = to
	
	if result:
		target_point = result.position
	
	var direction = (target_point - hand_pos).normalized()
	strike.direction = direction # Set direction for the script to handle movement
	strike.look_at(hand_pos + direction) # Rotate visual to face forward
	
	# Start cooldown
	can_use_force = false
	await get_tree().create_timer(1.0).timeout
	can_use_force = true

func use_hook():
	if active_hook:
		return
		
	if not hook_scene:
		return
		
	active_hook = hook_scene.instantiate()
	get_parent().add_child(active_hook)
	
	active_hook.connect("hooked_static", _on_hooked_static)
	active_hook.connect("hooked_movable", _on_hooked_movable)
	active_hook.connect("hook_finished", _on_hook_finished)
	
	# Calculate hand position (offset from camera)
	# Right, Down, Forward relative to camera
	var hand_offset = Vector3(0.5, -0.5, -1.0)
	var hand_pos = head.global_transform * hand_offset
	
	# Raycast from camera center to find target
	var camera = head.get_node("Camera3D")
	var space_state = get_world_3d().direct_space_state
	var screen_center = get_viewport().get_visible_rect().size / 2
	var from = camera.project_ray_origin(screen_center)
	var to = from + camera.project_ray_normal(screen_center) * 100.0
	
	var query = PhysicsRayQueryParameters3D.create(from, to)
	# Exclude player from raycast
	query.exclude = [self.get_rid()]
	
	var result = space_state.intersect_ray(query)
	var target_point = to
	
	if result:
		target_point = result.position
		
	var direction = (target_point - hand_pos).normalized()
	active_hook.launch(self, hand_pos, direction)

func _on_hooked_static(target_point):
	is_being_pulled = true
	pull_target_point = target_point

func _on_hooked_movable(target_object):
	# Pull object to player
	var dir = (global_transform.origin - target_object.global_transform.origin).normalized()
	target_object.apply_central_impulse(dir * 20.0) # Pull force
	
	# Retract hook after pulling
	if active_hook:
		active_hook.finish()
		active_hook = null

func _on_hook_finished():
	active_hook = null
#endregion

#region Character Switching
func on_jump_button_pressed():
	jump_just_pressed = true

func switch_to_sarah():
	print("Switch to Sarah")
	if not AbilityManager.is_character_unlocked("Sarah"):
		print("Sarah no está desbloqueada")
		return

	if current_character != Character.SARAH:
		current_character = Character.SARAH
		# Lógica específica para cambiar a Sarah
		if game_ui and game_ui.has_method("update_character_ui"):
			game_ui.update_character_ui("Sarah")
	update_character_ui()

func switch_to_taos():
	print("Switch to Taos")
	if not AbilityManager.is_character_unlocked("Taos"):
		print("Taos no está desbloqueado")
		return

	if current_character != Character.TAOS:
		current_character = Character.TAOS
		# Lógica específica para cambiar a Taos
		if game_ui and game_ui.has_method("update_character_ui"):
			game_ui.update_character_ui("Taos")
	update_character_ui()

func switch_to_yui():
	print("Switch to Yui")
	if not AbilityManager.is_character_unlocked("Yui"):
		print("Yui no está desbloqueada")
		return

	if current_character != Character.YUI:
		current_character = Character.YUI
		# Lógica específica para cambiar a Yui
		if game_ui and game_ui.has_method("update_character_ui"):
			game_ui.update_character_ui("Yui")
			
	# Drop object if holding one when switching to Yui
	if held_object:
		drop_object()
	update_character_ui()

#endregion

#region UI
func update_character_ui():
	# Delegate UI updates to the GameUI
	if game_ui and game_ui.has_method("update_character_ui"):
		var char_name = "None"
		match current_character:
			Character.SARAH: char_name = "Sarah"
			Character.TAOS: char_name = "Taos"
			Character.YUI: char_name = "Yui"
		game_ui.update_character_ui(char_name)
#endregion

#region Callbacks
## Callback cuando la energía se agota completamente
func _on_energy_depleted():
	print("¡Energía agotada!")
	# Si Sarah tiene un objeto agarrado, soltarlo
	if current_character == Character.SARAH and held_object:
		drop_object()
		is_q_ability_active = false
	# Si Taos tiene Time Slow activo, desactivarlo
	if current_character == Character.TAOS and is_taos_r_active:
		get_tree().call_group("time_affected", "restore_time")
		is_taos_r_active = false
		if dash_effect and dash_effect.has_method("stop_sustained_effect"):
			dash_effect.stop_sustained_effect()

func set_in_water(active: bool):
	is_in_water = active


	dash_velocity = Vector3.ZERO
	applied_dash_velocity = Vector3.ZERO
#endregion

func _on_character_unlocked(_char_name):
	call_deferred("force_update_character")

func _on_character_locked(_char_name):
	call_deferred("force_update_character")

func _on_skill_unlocked(_char_name, _skill_key):
	# Refresh UI to show the new skill icon immediately
	call_deferred("update_character_ui")

func _on_yui_loadout_changed(_slot, _skill_key):
	# Refresh UI to show the new equipped skill
	call_deferred("update_character_ui")


func force_update_character():
	var available = AbilityManager.get_available_characters()
	
	# If current character is "None" but we have available characters, switch to the first one
	if current_character == Character.NONE and not available.is_empty():
		var first = available[0]
		match first:
			"Sarah": switch_to_sarah()
			"Taos": switch_to_taos()
			"Yui": switch_to_yui()
		return

	# If current character is NOT None, but is no longer available (e.g. locked)
	var current_name = ""
	match current_character:
		Character.SARAH: current_name = "Sarah"
		Character.TAOS: current_name = "Taos"
		Character.YUI: current_name = "Yui"
	
	if current_name != "" and not current_name in available:
		print("Character ", current_name, " is no longer available. Switching...")
		if not available.is_empty():
			var first = available[0]
			match first:
				"Sarah": switch_to_sarah()
				"Taos": switch_to_taos()
				"Yui": switch_to_yui()
		else:
			# Fallback to None
			current_character = Character.NONE
			update_character_ui()

#region Save/Load
func get_save_data() -> Dictionary:
	return {
		"current_health": current_health,
		"max_health": max_health,
		"money": money,
		"experience": experience,
		"level": level,
		"current_character": current_character, # Save enum as int
		# Energy/Mana are handled by EnergyManager usually, but user asked to save them.
		# If EnergyManager is global, we should save its state there or here.
		# User: "cantidad de energia (en modo exploracion), y de la cantidad de mana (en modo combate)"
		# EnergyManager manages 'current_energy' and 'current_mana'. 
		# We should probably get that from EnergyManager.
		"energy_data": EnergyManager.get_save_data() if EnergyManager and EnergyManager.has_method("get_save_data") else {}
	}

func load_save_data(data: Dictionary):
	if data.has("current_health"): current_health = data["current_health"]
	if data.has("max_health"): max_health = data["max_health"]
	if data.has("money"): money = data["money"]
	if data.has("experience"): experience = data["experience"]
	if data.has("level"): level = data["level"]
	
	if data.has("current_character"):
		current_character = data["current_character"]
	
	# Restore Energy
	if data.has("energy_data") and EnergyManager and EnergyManager.has_method("load_save_data"):
		EnergyManager.load_save_data(data["energy_data"])
	
	# Apply Updates
	update_character_ui()
	if game_ui and game_ui.has_method("update_stats_ui"):
		game_ui.update_stats_ui(money, experience, level)
	if game_ui and game_ui.has_method("update_health_ui"):
		game_ui.update_health_ui(current_health, max_health)
	
	print("Player State Loaded")
#endregion

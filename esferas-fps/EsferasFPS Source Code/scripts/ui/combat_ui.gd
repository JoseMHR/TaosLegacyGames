extends Control

## Combat UI Manager
## Handles turn-based combat with ATB (Active Time Battle) system.

# Node References
@onready var background = $Background
@onready var transition_overlay = $TransitionOverlay
@onready var enemy_container = $EnemyContainer
@onready var enemy_texture_rect = $EnemyContainer/EnemyTexture
@onready var enemy_health_bar = $EnemyContainer/EnemyHealthBar
@onready var enemy_hp_label = $EnemyContainer/EnemyHealthBar/Label
@onready var enemy_name_label = $EnemyContainer/EnemyNameLabel
@onready var enemy_turn_bar = $EnemyContainer/EnemyTurnBar

# Updated paths for layout
@onready var player_health_bar = $PlayerStats/HBoxContainer/BarsContainer/HealthRow/PlayerHealthBar
@onready var player_hp_label = $PlayerStats/HBoxContainer/BarsContainer/HealthRow/PlayerHealthBar/HealthLabel
@onready var player_mana_bar = $PlayerStats/HBoxContainer/BarsContainer/ManaRow/PlayerManaBar
@onready var player_mp_label = $PlayerStats/HBoxContainer/BarsContainer/ManaRow/PlayerManaBar/ManaLabel
@onready var player_turn_bar = $PlayerStats/HBoxContainer/BarsContainer/TimeRow/PlayerTurnBar

@onready var player_portrait_btn = $PlayerStats/HBoxContainer/PlayerPortrait
@onready var portrait_border = $PlayerStats/HBoxContainer/PlayerPortrait/Border

@onready var dialogue_label = $DialoguePanel/DialogueLabel
@onready var victory_label = $VictoryLabel
@onready var game_over_label = $GameOverLabel
@onready var anim_player = $AnimationPlayer

# Buttons (New 5-Button Layout)
@onready var btn_top = $CrossButtons/BtnTop
@onready var btn_left = $CrossButtons/BtnLeft
@onready var btn_right = $CrossButtons/BtnRight
@onready var btn_bottom = $CrossButtons/BtnBottom
@onready var btn_switch = $CrossButtons/BtnSwitch

# Assets - Skills (Combat)
# Sarah
const ICON_S_TOP = preload("res://assets/skills_combat/ic_flecha.png")
const ICON_S_LEFT = preload("res://assets/skills_combat/ic_barrera.png")
const ICON_S_RIGHT = preload("res://assets/skills_combat/ic_onda.png")
const ICON_S_BOTTOM = preload("res://assets/skills_combat/ic_puñetazo.png")

# Taos
const ICON_T_TOP = preload("res://assets/skills_combat/ic_disparo.png")
const ICON_T_LEFT = preload("res://assets/skills_combat/ic_relentizar.png")
const ICON_T_RIGHT = preload("res://assets/skills_combat/ic_penetrante.png")
const ICON_T_BOTTOM = preload("res://assets/skills_combat/ic_espadazo.png")

# Yui
const ICON_Y_TOP = preload("res://assets/skills/hab_agua.png")
const ICON_Y_LEFT = preload("res://assets/skills/hab_viento.png")
const ICON_Y_RIGHT = preload("res://assets/skills/hab_fuego.png")
const ICON_Y_BOTTOM = preload("res://assets/skills/hab_tierra.png")

# Assets - Portraits
const ICON_SARAH = preload("res://assets/avatar/av_sarah.png")
const ICON_TAOS = preload("res://assets/avatar/av_taos.png")
const ICON_YUI = preload("res://assets/avatar/av_yui.png")
const ICON_PAUSE = preload("res://assets/icons/home.png")
const ICON_INVENTORY = preload("res://assets/icons/ic_inventario.png")
const SCENE_INFO_MENU = preload("res://scenes/menus/info_menu.tscn")

# Game State
var is_combat_active = false
var original_game_ui = null
var player_health = 100
var player_mana = 100
var max_mana = 100
var enemy_health = 100
var current_character_type = 0 # 0:Sarah, 1:Taos, 2:Yui

# ATB Variables
var player_atb = 0.0
var enemy_atb = 0.0
var atb_speed_player = 25.0 # % per second (approx 4 sec to fill)
var atb_speed_enemy = 20.0 # % per second (approx 5 sec to fill)
var is_atb_running = false

# Character Enum Mapping
enum Character {SARAH, TAOS, YUI}

# Combat Mechanics Variables
var is_defending_turn = false
var defense_phase = 0 # 0: None, 1: Telegraph, 2: QTE/Action
var current_attack_direction = 0 # -1: Left, 0: Center, 1: Right
var qte_tween: Tween
var input_start_pos = Vector2.ZERO
var input_hold_time = 0.0
var is_holding_input = false
var has_acted_defense = false # To prevent double actions

# Constants
const COLOR_AURA_PURPLE = Color(0.6, 0.0, 0.8, 0.3)
const COLOR_AURA_BLOCK = Color(0.0, 0.5, 1.0, 0.4) # Blue
const COLOR_AURA_BARRIER = Color(0.0, 0.8, 0.9, 0.2) # Cyan/Teal
const COLOR_TRANSPARENT = Color(0, 0, 0, 0)

# Dynamic UI Nodes
var aura_rect: ColorRect
var arrow_left: TextureRect
var arrow_right: TextureRect
var qte_container: Control
var qte_outer_ring: Panel
var qte_inner_ring: Panel
var qte_label: Label # Optional for feedback "BLOQUEO!"
var arrow_tween: Tween # For flashing arrows
var info_menu_instance: Control # For inventory menu
var cached_pause_menu: Node # Reference to main pause menu
var enemy_base_pos: Vector2 = Vector2.ZERO # Store original position

func _ready():
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS # Run while paused
	add_to_group("combat_ui") # For checking visibility from other menus
	
	_setup_dynamic_ui() # Initialize new UI elements

	# Adjust positions
	if enemy_texture_rect:
		enemy_texture_rect.position.y += 80
		enemy_base_pos = enemy_texture_rect.position
	
	# Adjust Bars
	if player_mp_label: player_mp_label.visible = false
	if player_mana_bar: player_mana_bar.custom_minimum_size.y = 15

	# Adjust Buttons
	if btn_switch:
		btn_switch.scale = Vector2(0.8, 0.8)
		btn_switch.pivot_offset = btn_switch.size / 2

	if player_portrait_btn:
		player_portrait_btn.pressed.connect(_on_portrait_pressed)

	# Ensure other panels are hidden
	if has_node("PlayerStats/SwitchMenu"):
		get_node("PlayerStats/SwitchMenu").visible = false
	
	if has_node("DialoguePanel"):
		get_node("DialoguePanel").visible = false

func _spawn_floating_text(text, color, pos = null):
	var label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 48)
	add_child(label)
	
	# Default pos: Center of screen
	if pos == null:
		label.set_anchors_preset(Control.PRESET_CENTER)
		label.global_position = get_viewport_rect().size / 2
		label.z_index = 100
	else:
		label.position = pos
		label.z_index = 100
	
	# Animate
	var tween = create_tween()
	tween.tween_property(label, "position:y", label.position.y - 100, 1.0)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(label.queue_free)


func _setup_dynamic_ui():
	# 1. Aura Overlay
	aura_rect = ColorRect.new()
	aura_rect.name = "AuraOverlay"
	aura_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	aura_rect.color = COLOR_TRANSPARENT
	aura_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(aura_rect)
	move_child(aura_rect, get_child_count() - 1)

	# 2. Arrows
	var arrow_tex = preload("res://assets/skills_combat/ic_flechaEsquiva.png")
	
	arrow_left = TextureRect.new()
	arrow_left.texture = arrow_tex
	arrow_left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow_left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arrow_left.custom_minimum_size = Vector2(200, 200)
	arrow_left.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	arrow_left.position.x = 80
	arrow_left.position.y -= 50
	arrow_left.flip_h = true
	arrow_left.visible = false
	add_child(arrow_left)
	
	arrow_right = TextureRect.new()
	arrow_right.texture = arrow_tex
	arrow_right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow_right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arrow_right.custom_minimum_size = Vector2(200, 200)
	arrow_right.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	arrow_right.flip_h = false
	arrow_right.position.x -= 208
	arrow_right.position.y -= 50
	arrow_right.visible = false
	add_child(arrow_right)
	
	# 3. QTE Container
	qte_container = CenterContainer.new()
	qte_container.name = "QTEContainer"
	qte_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	qte_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qte_container.visible = false
	add_child(qte_container)
	move_child(qte_container, get_child_count() - 1)
	
	# Rings
	# Outer Ring
	var sb_outer = StyleBoxFlat.new()
	sb_outer.bg_color = Color(0, 0, 0, 0)
	sb_outer.draw_center = false
	sb_outer.border_width_left = 8; sb_outer.border_width_top = 8; sb_outer.border_width_right = 8; sb_outer.border_width_bottom = 8
	sb_outer.border_color = Color(1, 1, 1, 1) # White
	sb_outer.set_corner_radius_all(300)
	sb_outer.anti_aliasing = true
	
	qte_outer_ring = Panel.new()
	qte_outer_ring.name = "OuterRing"
	qte_outer_ring.add_theme_stylebox_override("panel", sb_outer)
	qte_outer_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qte_outer_ring.custom_minimum_size = Vector2(300, 300)
	qte_outer_ring.size = Vector2(300, 300)
	qte_container.add_child(qte_outer_ring)
	
	# Inner Ring
	var sb_inner = StyleBoxFlat.new()
	sb_inner.bg_color = Color(1, 1, 1, 0.3)
	sb_inner.draw_center = true
	sb_inner.set_corner_radius_all(50)
	sb_inner.anti_aliasing = true
	
	qte_inner_ring = Panel.new()
	qte_inner_ring.name = "InnerRing"
	qte_inner_ring.add_theme_stylebox_override("panel", sb_inner)
	qte_inner_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qte_inner_ring.custom_minimum_size = Vector2(50, 50)
	qte_container.add_child(qte_inner_ring)

	_setup_combat_menus()

func _setup_combat_menus():
	# 4. Info/Inventory Button (Top Right, beside Pause)
	var btn_info = TextureButton.new()
	btn_info.texture_normal = ICON_INVENTORY
	btn_info.ignore_texture_size = true
	btn_info.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn_info.custom_minimum_size = Vector2(64, 64)
	btn_info.size = Vector2(64, 64)
	btn_info.position = Vector2(1000, 12) # Matches game_ui
	btn_info.modulate = Color(1, 1, 1, 0.8)
	btn_info.pressed.connect(_on_btn_info_pressed)
	add_child(btn_info)
	
	# 5. Pause/Home Button (Top Right Edge)
	var btn_pause = TextureButton.new()
	btn_pause.texture_normal = ICON_PAUSE
	btn_pause.ignore_texture_size = true
	btn_pause.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn_pause.custom_minimum_size = Vector2(64, 64)
	btn_pause.size = Vector2(64, 64)
	btn_pause.position = Vector2(1079, 12) # Matches game_ui
	btn_pause.modulate = Color(1, 1, 1, 0.45)
	btn_pause.pressed.connect(_on_btn_pause_pressed)
	add_child(btn_pause)
	
	# 6. Instance InfoMenu (Hidden)
	info_menu_instance = SCENE_INFO_MENU.instantiate()
	info_menu_instance.visible = false
	add_child(info_menu_instance)

func _process(delta):
	# FIX: Combat sets paused=true so we cannot check get_tree().paused generically.
	# Instead, check if the PAUSE MENU itself is visible.
	if cached_pause_menu and "visible" in cached_pause_menu and cached_pause_menu.visible:
		return
	
	# FIX: If Pause Menu closed (resumed), it sets paused=false.
	# But Combat NEEDS paused=true to freeze world.
	# Re-apply pause if we are in combat and it was lost.
	if is_combat_active and not get_tree().paused:
		get_tree().paused = true

	if is_combat_active:
		if is_atb_running:
			_update_atb(delta)
		
		# Handle Barrier Hold Logic
		if is_defending_turn and is_holding_input and not has_acted_defense:
			input_hold_time += delta
			if input_hold_time > 0.25: # Held for 250ms
				_trigger_barrier_visual()

func _input(event):
	if not is_combat_active or not is_defending_turn or has_acted_defense:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				input_start_pos = event.position
				is_holding_input = true
				input_hold_time = 0.0
			else:
				# Released
				is_holding_input = false
				_handle_input_release(event.position)

func _handle_input_release(release_pos):
	if has_acted_defense: return
	
	var drag_vector = release_pos - input_start_pos
	
	# 1. Check Swipe (Dodge)
	if drag_vector.length() > 50:
		var dir = 0
		if drag_vector.x > 30: dir = 1 # Swipe Right
		elif drag_vector.x < -30: dir = -1 # Swipe Left
		
		if dir != 0:
			_attempt_dodge(dir)
			return
	
	# 2. Check Tap (Block)
	# If we are here, it wasn't a swipe.
	if input_hold_time < 0.25:
		# Tap
		_attempt_block()
	else:
		# Held too long, effectively a "Barrier" attempt but released.
		# If user held long enough to trigger barrier visual, the logic in _process handles the drain.
		# But barrier EFFICIENCY is checked at moment of impact in _resolve_enemy_attack.
		pass


func _update_atb(delta):
	# Increment Player ATB
	if player_atb < 100:
		player_atb += atb_speed_player * delta
		if player_atb > 100: player_atb = 100
	
	# Increment Enemy ATB
	if enemy_atb < 100:
		enemy_atb += atb_speed_enemy * delta
		if enemy_atb > 100: enemy_atb = 100
	
	# Update UI
	if player_turn_bar: player_turn_bar.value = player_atb
	if enemy_turn_bar: enemy_turn_bar.value = enemy_atb
	
	# Check Turns
	_check_turn_readiness()

func start_combat(enemy_texture: Texture2D):
	# 1. Setup State
	visible = true
	is_combat_active = true
	
	# FIX: Ensure cursor is visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	_start_enemy_idle()
	
	background.texture = preload("res://assets/bg_images/bg_combatEx.png")
	transition_overlay.texture = preload("res://assets/bg_images/bg_goCombat.png")
	transition_overlay.visible = true
	transition_overlay.modulate.a = 1.0
	
	# Sync Health from Exploration
	var current_hp = 100
	var player_node = get_tree().root.find_child("player", true, false)
	if player_node and "current_health" in player_node:
		current_hp = player_node.current_health
	
	setup_stats(100, current_hp, 100) # Enemy 100, Player Current, Mana 100
	
	# Reset ATB
	player_atb = 0
	enemy_atb = 0
	is_atb_running = false # Wait for transition
	
	victory_label.visible = false
	game_over_label.visible = false
	enemy_container.visible = true
	$CrossButtons.visible = true
	enemy_texture_rect.modulate = Color(1, 1, 1, 1)
	
	dialogue_label.text = "¡Combate Iniciado!"
	
	if enemy_texture:
		enemy_texture_rect.texture = enemy_texture
	
	# 2. Get Player Character Info
	var player = get_tree().root.find_child("player", true, false)
	if player and "current_character" in player:
		current_character_type = player.current_character
	else:
		current_character_type = Character.SARAH # Default
		
	# 3. Update UI Icons
	_update_button_icons()
	_update_stats_display() # Ensure bars are init
	
	# 4. Handle World Pause
	var game_ui = get_tree().root.find_child("ui", true, false)
	if game_ui:
		original_game_ui = game_ui
		game_ui.visible = false
	
	get_tree().paused = true
	
	# 5. Play Transition
	var tween = create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(transition_overlay, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func():
		transition_overlay.visible = false
		is_atb_running = true # Start ATB
	)

func _check_turn_readiness():
	# Update Button States based on Player ATB
	var can_act = (player_atb >= 100)
	_set_buttons_enabled(can_act)
	
	if can_act:
		# Player is ready, waiting for input.
		# Ideally we pause Enemy ATB here if we want "Wait Mode",
		# or let it run if "Active Mode". 
		# For clearer UX, let's pause ATB while player decides?
		# User said: "Cuando este llena, podremos atacar". implies waiting.
		pass
	
	# Enemy Turn Trigger
	if enemy_atb >= 100:
		# Enemy acts immediately
		if not is_atb_running: return # Prevent double trigger if paused
		_enemy_turn()

func _set_buttons_enabled(enabled: bool):
	var alpha = 1.0 if enabled else 0.5
	var color = Color(1, 1, 1, alpha)
	
	if btn_top: btn_top.modulate = color; btn_top.disabled = !enabled
	if btn_left: btn_left.modulate = color; btn_left.disabled = !enabled
	if btn_right: btn_right.modulate = color; btn_right.disabled = !enabled
	if btn_bottom: btn_bottom.modulate = color; btn_bottom.disabled = !enabled
	
	# Switch button always active? or also limited by turn?
	# "El del medio siempre es lo mismo... para cambiar de personaje"
	# Usually switching is free or takes a turn. Let's make it free for now but maybe restricted?
	# Leaving it enabled for now.
	# Leaving it enabled for now.
	if btn_switch: btn_switch.disabled = false

func setup_stats(e_hp, p_hp, p_mana):
	enemy_health = e_hp
	player_health = p_hp
	player_mana = p_mana
	
	_update_stats_display()

func _update_stats_display():
	if enemy_health_bar:
		enemy_health_bar.value = enemy_health
		enemy_hp_label.text = str(int(enemy_health)) + "/100"
	
	if player_health_bar:
		player_health_bar.value = player_health
		player_hp_label.text = str(int(player_health)) + "/100"
	
	if player_mana_bar:
		player_mana_bar.value = player_mana
		player_mp_label.text = str(int(player_mana)) + "/" + str(max_mana)
	
	# ATB bars updated in process

func _update_button_icons():
	# Update Main Portrait
	if player_portrait_btn:
		if current_character_type == Character.SARAH: player_portrait_btn.texture_normal = ICON_SARAH
		elif current_character_type == Character.TAOS: player_portrait_btn.texture_normal = ICON_TAOS
		elif current_character_type == Character.YUI: player_portrait_btn.texture_normal = ICON_YUI
	
	# Update Skill Buttons
	match current_character_type:
		Character.SARAH:
			btn_top.texture_normal = ICON_S_TOP # Flecha
			btn_left.texture_normal = ICON_S_LEFT # Barrera
			btn_right.texture_normal = ICON_S_RIGHT # Onda
			btn_bottom.texture_normal = ICON_S_BOTTOM # Puñetazo
		Character.TAOS:
			btn_top.texture_normal = ICON_T_TOP # Disparo
			btn_left.texture_normal = ICON_T_LEFT # Relentizar
			btn_right.texture_normal = ICON_T_RIGHT # Penetrante
			btn_bottom.texture_normal = ICON_T_BOTTOM # Espadazo
		Character.YUI:
			btn_top.texture_normal = ICON_Y_TOP # Agua
			btn_left.texture_normal = ICON_Y_LEFT # Viento
			btn_right.texture_normal = ICON_Y_RIGHT # Fuego
			btn_bottom.texture_normal = ICON_Y_BOTTOM # Tierra
		_:
			# Fallback (Sarah)
			btn_top.texture_normal = ICON_S_TOP
			btn_left.texture_normal = ICON_S_LEFT
			btn_right.texture_normal = ICON_S_RIGHT
			btn_bottom.texture_normal = ICON_S_BOTTOM

func _on_portrait_pressed():
	# Optional: Open info? For now do nothing or maybe also switch?
	pass

func _on_btn_switch_pressed():
	if not is_combat_active: return
	
	# Cycle Character: Sarah -> Taos -> Yui -> Sarah
	var next_char = (current_character_type + 1) % 3
	current_character_type = next_char
	
	_update_button_icons()
	# dialogue_label.text = "¡Cambio a " + _get_char_name(current_character_type) + "!"

func _get_char_name(type):
	match type:
		Character.SARAH: return "Sarah"
		Character.TAOS: return "Taos"
		Character.YUI: return "Yui"
	return "???"

func _on_btn_top_pressed():
	if not _can_player_act(): return
	
	var skill_name = "Skill"
	match current_character_type:
		Character.SARAH: skill_name = "Flechazo"
		Character.TAOS: skill_name = "Disparo"
		Character.YUI: skill_name = "Agua"
	
	_execute_action(skill_name, 15, 10)

func _on_btn_left_pressed():
	if not _can_player_act(): return
	
	var skill_name = "Skill"
	match current_character_type:
		Character.SARAH: skill_name = "Barrera"
		Character.TAOS: skill_name = "Relentizar"
		Character.YUI: skill_name = "Viento"
		
	# Defensive or Utility
	# dialogue_label.text = "Usas " + skill_name + "!"
	_end_player_turn()

func _on_btn_right_pressed():
	if not _can_player_act(): return
	
	var skill_name = "Skill"
	match current_character_type:
		Character.SARAH: skill_name = "Onda"
		Character.TAOS: skill_name = "Penetrante"
		Character.YUI: skill_name = "Fuego"
	
	_execute_action(skill_name, 25, 20)

func _on_btn_bottom_pressed():
	if not _can_player_act(): return
	
	var skill_name = "Skill"
	match current_character_type:
		Character.SARAH: skill_name = "Puñetazo"
		Character.TAOS: skill_name = "Espadazo"
		Character.YUI: skill_name = "Tierra"
	
	_execute_action(skill_name, 10, 0) # Basic attack, low cost

func _can_player_act() -> bool:
	return is_combat_active and player_atb >= 100

func _execute_action(action_name, damage, mana_cost):
	if player_mana >= mana_cost:
		player_mana -= mana_cost
		_update_stats_display()
		# dialogue_label.text = "¡Usas " + action_name + "!"
		_deal_damage(damage)
	else:
		_spawn_floating_text("¡Falta Maná!", Color.LIGHT_BLUE)
		# Don't end turn if failed? Or treat as wasted?
		# For friendliness, let them try another action
		return

# --- Logic ---

func _deal_damage(amount):
	enemy_health -= amount
	_update_stats_display()
	
	# Floating Damage on Enemy
	# Position near top of enemy texture?
	# Using screen center slightly offset upwards
	var center = get_viewport_rect().size / 2
	var pos = center + Vector2(0, -150)
	_spawn_floating_text(str(int(amount)), Color.YELLOW, pos)
	
	# Hit Flash
	var tween = create_tween()
	tween.tween_property(enemy_texture_rect, "modulate", Color(5, 5, 5, 1), 0.1)
	tween.tween_property(enemy_texture_rect, "modulate", Color(1, 1, 1, 1), 0.1)
	
	if enemy_health <= 0:
		_win_combat()
	else:
		# Action complete, reset turn
		_end_player_turn()

func _end_player_turn():
	player_atb = 0 # Reset ATB
	_update_atb(0) # Update visual immediately

func _enemy_turn():
	is_atb_running = false
	is_defending_turn = true
	has_acted_defense = false
	is_holding_input = false
	defense_phase = 2 # Jump straight to Action Phase (Unified)
	
	# 1. Determine Attack
	var rand = randi() % 3
	# Map to specific directions
	# 0 -> Left (-1), 1 -> Center (0), 2 -> Right (1)
	if rand == 0: current_attack_direction = -1
	elif rand == 1: current_attack_direction = 0
	else: current_attack_direction = 1
	
	# 2. Unified Visuals (Arrow + QTE Rings)
	# Show Arrow (Directional)
	if current_attack_direction == -1: # Left
		arrow_left.visible = true
		_flash_arrow(arrow_left)
	elif current_attack_direction == 1: # Right
		arrow_right.visible = true
		_flash_arrow(arrow_right)
	
	# Start QTE Ring Animation (Timing for Block)
	qte_container.visible = true
	qte_outer_ring.custom_minimum_size = Vector2(300, 300)
	qte_outer_ring.reset_size()
	
	# Duration: 1.5s (Combined reaction time)
	var reaction_time = 1.5
	
	qte_tween = create_tween()
	qte_tween.tween_property(qte_outer_ring, "custom_minimum_size", Vector2(50, 50), reaction_time)
	
	
	# 3. Animate Wind-Up (Move Opposite to Attack)
	# Left Attack (-1) -> Move Right (+50)
	# Right Attack (1) -> Move Left (-50)
	# Center (0) -> Maybe scale or slight back step? Sticking to side logic for now.
	if enemy_texture_rect:
		var wind_up_offset = Vector2.ZERO
		if current_attack_direction == -1: wind_up_offset.x = 80
		elif current_attack_direction == 1: wind_up_offset.x = -80
		
		# Tween to wind-up position over QTE duration
		var tween = create_tween()
		tween.tween_property(enemy_texture_rect, "position", enemy_base_pos + wind_up_offset, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Wait for impact
	await get_tree().create_timer(reaction_time, true, false, true).timeout
	
	# Hide Visuals
	if arrow_tween: arrow_tween.kill()
	arrow_left.visible = false
	arrow_right.visible = false
	
	# 4. Impact Resolution
	_resolve_enemy_attack()

func _flash_arrow(node):
	node.modulate.a = 1.0
	if arrow_tween: arrow_tween.kill()
	arrow_tween = create_tween()
	arrow_tween.set_loops()
	arrow_tween.tween_property(node, "modulate:a", 0.2, 0.1)
	arrow_tween.tween_property(node, "modulate:a", 1.0, 0.1)

# Removed old _flash_node as arrows are now static during turn logic

func _trigger_barrier_visual():
	# Visual feedback for holding barrier
	aura_rect.color = COLOR_AURA_BARRIER
	
	if not aura_rect.has_node("Border"):
		var border = Panel.new()
		border.name = "Border"
		border.set_anchors_preset(Control.PRESET_FULL_RECT)
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.draw_center = false
		sb.border_width_left = 20; sb.border_width_top = 20; sb.border_width_right = 20; sb.border_width_bottom = 20
		sb.border_color = Color(0.0, 0.4, 1.0, 1.0) # Intense Blue
		border.add_theme_stylebox_override("panel", sb)
		aura_rect.add_child(border)
	else:
		aura_rect.get_node("Border").visible = true
		
		
	# dialogue_label.text = "¡Barrera!" -> Floating text? Or just visual?
	# Visual aura is enough feedback for "mode active".
	
	# Mana Drain

	player_mana -= 5.0 * get_process_delta_time()
	if player_mana < 0: player_mana = 0
	_update_stats_display()

func _attempt_dodge(direction):
	if defense_phase != 2: return # Too early/late
	
	# Center cannot be dodged
	if current_attack_direction == 0:
		dialogue_label.text = "¡No se puede esquivar!"
		return
		
	if direction == current_attack_direction:
		# SUCCESS
		has_acted_defense = true
		_defense_success("Dodge")
	else:
		# Wrong direction
		_spawn_floating_text("¡Fallo!", Color.RED)

func _attempt_block():
	if defense_phase != 2: return
	
	# Logic: Block success if Outer Ring is near Inner Ring size (50)
	
	var current_size = qte_outer_ring.custom_minimum_size.x
	var target_size = 50.0
	
	# Let's say tolerance is +20 pixels larger than target.
	# Range: [50, 70]
	
	if current_size >= target_size and current_size <= (target_size + 40.0):
		has_acted_defense = true
		_defense_success("Block")
	else:
		_spawn_floating_text("¡Muy pronto!", Color.GRAY)

func _defense_success(type):
	qte_container.visible = false
	if qte_tween: qte_tween.kill()
	
	# Clear visual border if it exists from barrier
	if aura_rect.has_node("Border"): aura_rect.get_node("Border").visible = false
	
	if type == "Dodge":
		_spawn_floating_text("¡ESQUIVA!", Color.GREEN)
		# Switch to Sarah
		_force_switch_character(Character.SARAH)
		# Immediate Resume
		await get_tree().create_timer(1.0, true, false, true).timeout
		_reset_enemy_cycle()
		
	elif type == "Block":
		_spawn_floating_text("¡BLOQUEO!", Color.CYAN)
		aura_rect.color = COLOR_AURA_BLOCK
		# Switch to Taos & Slow Enemy
		_force_switch_character(Character.TAOS)
		atb_speed_enemy *= 0.5 # Slow
		
		# Resume after delay
		await get_tree().create_timer(1.0, true, false, true).timeout
		atb_speed_enemy *= 2.0 # Restore
		
		# If this wait happens, we must ensure _resolve_enemy_attack doesn't trigger damage.
		# _resolve_enemy_attack will see `has_acted_defense = true` and do safe cleanup.
		# BUT we must call reset here because _resolve might return early.
		_reset_enemy_cycle()
		
func _resolve_enemy_attack():
	qte_container.visible = false
	is_defending_turn = false
	defense_phase = 0
	aura_rect.color = COLOR_TRANSPARENT
	if aura_rect.has_node("Border"): aura_rect.get_node("Border").visible = false
	
	# Determine Damage
	# 5. Animate Strike (Move Towards Attack)
	if enemy_texture_rect:
		var strike_target = enemy_base_pos
		if current_attack_direction == -1: strike_target.x -= 150 # Move Left
		elif current_attack_direction == 1: strike_target.x += 150 # Move Right
		
		var tween = create_tween()
		# Fast strike
		tween.tween_property(enemy_texture_rect, "position", strike_target, 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		# Hit pause?
		tween.tween_interval(0.1)
		# Return to base
		tween.tween_property(enemy_texture_rect, "position", enemy_base_pos, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	var damage = 25 # Base
	
	if has_acted_defense:
		# Already handled Success cases
		# Just ensure we don't double reset if _defense_success is handling it.
		# Actually, simpler: Let _defense_success handle the reset?
		# Or let this function ALWAYS be the one to reset if it runs?
		# Problem: "Block" has a 1.0s wait. If this runs instantly after 1.0s timer, it might clash.
		# Fix: If has_acted_defense, do nothing here (trust defense logic to reset), OR just return safe.
		return
	
	# Check Barrier (Hold)
	if is_holding_input and player_mana > 0:
		# Barrier Success
		damage *= 0.25 # 75% reduction
		_spawn_floating_text("¡BARRERA!", Color.BLUE)
		_force_switch_character(Character.YUI)
		_deal_player_damage(damage) # Apply reduced damage
	else:
		# FULL HIT
		_deal_player_damage(damage) # Apply full damage

func _deal_player_damage(amount):
	player_health -= amount
	if amount > 0:
		_spawn_floating_text("-" + str(int(amount)), Color.RED)
	
	# Shake
	var tween = create_tween()
	tween.tween_property(background, "position:x", background.position.x + 10, 0.05)
	tween.tween_property(background, "position:x", background.position.x - 10, 0.05)
	tween.tween_property(background, "position:x", background.position.x, 0.05)
	
	_update_stats_display()
	
	if player_health <= 0:
		_game_over()
	else:
		# Wait a moment so player reads damage, then reset
		await get_tree().create_timer(0.5, true, false, true).timeout
		_reset_enemy_cycle()

func _force_switch_character(new_char_enum):
	current_character_type = new_char_enum
	_update_button_icons()
	# Update player avatar visual if needed (button texture updates handled)

func _reset_enemy_cycle():
	enemy_atb = 0
	if enemy_turn_bar: enemy_turn_bar.value = 0
	player_mana += 5
	if player_mana > max_mana: player_mana = max_mana
	_update_stats_display()
	is_atb_running = true

# Replaced _enemy_turn above, deleting old
# Replaced _deal_player_damage above, deleting old equivalent logic


func _win_combat():
	is_combat_active = false
	is_atb_running = false
	victory_label.visible = true
	# Clean dialogue to not show "Victoria" duplicate
	# dialogue_label.text = ""
	$CrossButtons.visible = false
	
	# Fade out enemy
	var tween = create_tween()
	tween.tween_property(enemy_texture_rect, "modulate", Color(1, 1, 1, 0), 1.5)
	
	# FIX: process_always=true, process_in_physics=false, ignore_time_scale=true
	await get_tree().create_timer(2.0, true, false, true).timeout
	_exit_combat()

func _on_btn_pause_pressed():
	# Find pause menu in existing tree (common in Singleton/MainScene approach)
	# User wants "GAME PAUSES TOTALLY". Pause Menu usually sets tree.paused = true.
	# We rely on existing Pause Menu signal/method.
	# Try to find it by group or path (game_ui used ../../pause_menu)
	# Attempt 1: Search in group (if exists)
	# Attempt 2: Search by fixed path if known.
	# Attempt 3: Recursive find (safest for unknown structure)
	# Attempt 3: Recursive find (safest for unknown structure)
	if not cached_pause_menu:
		cached_pause_menu = get_tree().root.find_child("pause_menu", true, false)
	
	if cached_pause_menu and cached_pause_menu.has_method("show_pause_menu"):
		cached_pause_menu.show_pause_menu()
		# Tree will pause. _process() returns early via visibility check.
	else:
		printerr("CombatUI: Could not find 'pause_menu' node!")

func _on_btn_info_pressed():
	# Open Info Menu
	# Must PAUSE ATB manually since info menu likely doesn't pause tree (it's an overlay)
	is_atb_running = false
	if info_menu_instance:
		info_menu_instance.show()
		info_menu_instance.update_info()
		# Ensure mouse visible (it always is in combat, but safe to enforce)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func on_menu_closed():
	# Called by InfoMenu when closed
	is_atb_running = true # Resume Combat


func _start_enemy_idle():
	if not enemy_texture_rect: return
	
	# Reset scale first
	enemy_texture_rect.scale = Vector2.ONE
	# Ensure pivot is center for scaling
	enemy_texture_rect.pivot_offset = enemy_texture_rect.size / 2
	
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(enemy_texture_rect, "scale", Vector2(1.05, 0.95), 2.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(enemy_texture_rect, "scale", Vector2(1.0, 1.0), 2.0).set_trans(Tween.TRANS_SINE)

func _game_over():
	is_combat_active = false
	is_atb_running = false
	game_over_label.visible = true
	# dialogue_label.text = ""
	$CrossButtons.visible = false
	
	# FIX: process_always=true
	await get_tree().create_timer(3.0, true, false, true).timeout
	_exit_combat()

func _exit_combat():
	visible = false
	if original_game_ui:
		original_game_ui.visible = true
	
	# Sync Health back to Exploration
	var player_node = get_tree().root.find_child("player", true, false)
	if player_node and "current_health" in player_node:
		player_node.current_health = player_health
		# Update Exploration UI immediately
		if original_game_ui and original_game_ui.has_method("update_health_ui"):
			original_game_ui.update_health_ui(player_health, 100) # Assuming max 100
	
	get_tree().paused = false # Unpause game logic

# End of file

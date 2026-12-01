extends Control

#region UI References
# Action Buttons (HUD)
@onready var action_button_q = $right_side_buttons/action_button_q
@onready var action_button_f = $right_side_buttons/action_button_f
@onready var action_button_r = $right_side_buttons/action_button_r
@onready var jump_button = $right_side_buttons/jump_button

# Camera Controls
@onready var btn_cam_up = $right_side_buttons/btn_cam_up
@onready var btn_cam_down = $right_side_buttons/btn_cam_down

# Visual Effects
@onready var attack_effect = $attack_effect

# Stats & Portrait
@onready var player_portrait_btn = $PlayerStats/HBoxContainer/PortraitContainer/PlayerPortrait
@onready var info_button = $info_button

# Switch Menu (Character Selector)
@onready var switch_menu = $PlayerStats/SwitchMenu
@onready var btn_switch_s = $PlayerStats/SwitchMenu/BtnSarah
@onready var btn_switch_t = $PlayerStats/SwitchMenu/BtnTaos
@onready var btn_switch_y = $PlayerStats/SwitchMenu/BtnYui

# Labels
@onready var money_label = $PlayerStats/HBoxContainer/InfoContainer/MoneyContainer/MoneyLabel
@onready var exp_label = $PlayerStats/HBoxContainer/InfoContainer/ExpContainer/ExpLabel
@onready var level_label = $PlayerStats/HBoxContainer/PortraitContainer/LevelLabel
@onready var name_label = $PlayerStats/HBoxContainer/PortraitContainer/NameLabel
@onready var health_label = $PlayerStats/HBoxContainer/InfoContainer/BarsContainer/PlayerHealthBar/HealthLabel
@onready var health_bar = $PlayerStats/HBoxContainer/InfoContainer/BarsContainer/PlayerHealthBar
#endregion

#region Resources (Icons)
# Generic
var icon_jump = preload("res://assets/skills/ac_saltar.png")
var icon_interact = preload("res://assets/skills/ac_interectuar.png")
var icon_talk = preload("res://assets/skills/ac_hablar.png")

# Yui Skills (Elemental Balls)
var icon_yui_q_water = preload("res://assets/skills/hab_agua.png")
var icon_yui_r_fire = preload("res://assets/skills/hab_fuego.png")
var icon_yui_f_wind = preload("res://assets/skills/hab_viento.png")
var icon_yui_earth = preload("res://assets/skills/hab_tierra.png")

# Yui Combos
var icon_yui_smoke = preload("res://assets/skills/hab_humo.png")
var icon_yui_meteor = preload("res://assets/skills/hab_meteorito.png")
var icon_yui_fire_tornado = preload("res://assets/skills/hab_tornadoFuego.png")
var icon_yui_lightning = preload("res://assets/skills/hab_rayo.png")
var icon_yui_ice = preload("res://assets/skills/hab_hielo.png")
var icon_yui_plant = preload("res://assets/skills/hab_planta.png")

# Sarah Skills
var icon_sarah_r_hook = preload("res://assets/skills/hab_gancho.png")
var icon_sarah_q_mind = preload("res://assets/skills/hab_mente.png")
var icon_sarah_f_wave = preload("res://assets/skills/hab_onda.png")

# Taos Skills
var icon_taos_r_time = preload("res://assets/skills/hab_tiempo.png")
var icon_taos_q_dash = preload("res://assets/skills/hab_dash.png")
var icon_taos_f_sword = preload("res://assets/skills/hab_espadazo.png")
#endregion

#region Initialization
func _ready():
	# Connect signals manually to ensure clickability
	action_button_q.pressed.connect(_on_action_button_pressed.bind("ability_q"))
	action_button_f.pressed.connect(_on_action_button_pressed.bind("ability_f"))
	action_button_r.pressed.connect(_on_action_button_pressed.bind("ability_r"))
	
	# Jump / Interaction
	jump_button.pressed.connect(_on_action_button_pressed.bind("jump"))
	
	# Character Switching
	player_portrait_btn.pressed.connect(_on_portrait_pressed)
	if btn_switch_s: btn_switch_s.pressed.connect(_on_action_button_pressed.bind("switch_1"))
	if btn_switch_t: btn_switch_t.pressed.connect(_on_action_button_pressed.bind("switch_2"))
	if btn_switch_y: btn_switch_y.pressed.connect(_on_action_button_pressed.bind("switch_3"))

	# Menus
	if info_button: info_button.pressed.connect(_on_info_button_pressed)
	

#endregion

#region Update Logic
func update_health_ui(current: int, maximum: int):
	if health_label:
		health_label.text = str(current) + "/" + str(maximum)
	if health_bar:
		health_bar.max_value = maximum
		health_bar.value = current

func update_stats_ui(money: int, experience: int, level: int):
	if money_label:
		money_label.text = str(money)
	if exp_label:
		exp_label.text = str(experience)
	if level_label:
		level_label.text = "LV: " + str(level)

func update_character_ui(character_name: String):
	# Close switch menu on successful switch
	if switch_menu: switch_menu.visible = false
	
	if name_label:
		name_label.text = character_name
	
	match character_name:
		"Yui":
			_update_yui_ui()
		"Sarah":
			_update_sarah_ui()
		"Taos":
			_update_taos_ui()
		"None":
			_update_none_ui()
		_:
			# Default fallback (Taos)
			_update_taos_ui()
	
	_update_button_scales()

func _update_button_scales():
	# Enforce consistent scale for touch controls
	var scale_val = Vector2(0.45, 0.45)
	if action_button_r: action_button_r.scale = scale_val
	if action_button_q: action_button_q.scale = scale_val
	if action_button_f: action_button_f.scale = scale_val

func set_jump_button_state(state_type: String):
	# "jump", "interact", "talk"
	match state_type:
		"interact":
			jump_button.texture_normal = icon_interact
		"talk":
			jump_button.texture_normal = icon_talk
		_:
			jump_button.texture_normal = icon_jump
#endregion

#region Character Specific Updates
func _get_yui_icon(skill_name: String) -> Texture2D:
	match skill_name:
		"Water": return icon_yui_q_water
		"Fire": return icon_yui_r_fire
		"Wind": return icon_yui_f_wind
		"Earth": return icon_yui_earth
		"Smoke": return icon_yui_smoke
		"Meteor": return icon_yui_meteor
		"FireTornado": return icon_yui_fire_tornado
		"Lightning": return icon_yui_lightning
		"Ice": return icon_yui_ice
		"Plant": return icon_yui_plant
	return null

func _update_yui_ui():
	if player_portrait_btn:
		player_portrait_btn.texture_normal = preload("res://assets/avatar/av_yui.png")
		player_portrait_btn.modulate = Color(1, 1, 1, 1)
	
	# Q Slot Update
	if action_button_q:
		var q_skill = AbilityManager.get_yui_equipped_skill("Q")
		if AbilityManager.is_skill_unlocked("Yui", q_skill):
			action_button_q.texture_normal = _get_yui_icon(q_skill)
		else:
			action_button_q.texture_normal = null
			
	# F Slot Update
	if action_button_f:
		var f_skill = AbilityManager.get_yui_equipped_skill("F")
		if AbilityManager.is_skill_unlocked("Yui", f_skill):
			action_button_f.texture_normal = _get_yui_icon(f_skill)
		else:
			action_button_f.texture_normal = null

	# R Slot Update (Combo Skill)
	if action_button_r:
		var combo_skill = AbilityManager.get_yui_combo_skill()
		if combo_skill != "":
			action_button_r.texture_normal = _get_yui_icon(combo_skill)
			action_button_r.modulate = Color(1, 1, 1, 1)
		else:
			action_button_r.texture_normal = null
	
	_update_switch_visibilities("Yui")

func _update_sarah_ui():
	if player_portrait_btn:
		player_portrait_btn.texture_normal = preload("res://assets/avatar/av_sarah.png")
		player_portrait_btn.modulate = Color(1, 1, 1, 1)
	if action_button_r:
		action_button_r.texture_normal = icon_sarah_r_hook if AbilityManager.is_skill_unlocked("Sarah", "R") else null
	if action_button_q:
		action_button_q.texture_normal = icon_sarah_q_mind if AbilityManager.is_skill_unlocked("Sarah", "Q") else null
	if action_button_f:
		action_button_f.texture_normal = icon_sarah_f_wave if AbilityManager.is_skill_unlocked("Sarah", "F") else null
	
	_update_switch_visibilities("Sarah")

func _update_taos_ui():
	if player_portrait_btn:
		player_portrait_btn.texture_normal = preload("res://assets/avatar/av_taos.png")
		player_portrait_btn.modulate = Color(1, 1, 1, 1)
	if action_button_r:
		action_button_r.texture_normal = icon_taos_r_time if AbilityManager.is_skill_unlocked("Taos", "R") else null
	if action_button_q:
		action_button_q.texture_normal = icon_taos_q_dash if AbilityManager.is_skill_unlocked("Taos", "Q") else null
	if action_button_f:
		action_button_f.texture_normal = icon_taos_f_sword if AbilityManager.is_skill_unlocked("Taos", "F") else null
	
	_update_switch_visibilities("Taos")

func _update_none_ui():
	if player_portrait_btn:
		player_portrait_btn.texture_normal = preload("res://assets/icons/godot_white.png")
		player_portrait_btn.modulate = Color(0, 0, 0, 1)
	
	if action_button_r: action_button_r.texture_normal = null
	if action_button_q: action_button_q.texture_normal = null
	if action_button_f: action_button_f.texture_normal = null
	
	_update_switch_visibilities("None")

func _update_switch_visibilities(current_char: String):
	if btn_switch_y: btn_switch_y.visible = AbilityManager.is_character_unlocked("Yui") and current_char != "Yui"
	if btn_switch_s: btn_switch_s.visible = AbilityManager.is_character_unlocked("Sarah") and current_char != "Sarah"
	if btn_switch_t: btn_switch_t.visible = AbilityManager.is_character_unlocked("Taos") and current_char != "Taos"
#endregion

#region Input Handling
func _on_info_button_pressed():
	# Toggle Info Menu
	var info_menu = get_node_or_null("InfoMenu")
	if info_menu:
		if info_menu.visible:
			info_menu.hide()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			info_menu.show()
			info_menu.update_info()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(event):
	if event is InputEventKey and event.pressed and (event.keycode == KEY_I or event.keycode == KEY_ENTER):
		_on_info_button_pressed()

func _on_portrait_pressed():
	if switch_menu:
		switch_menu.visible = !switch_menu.visible

func _on_action_button_pressed(action_name):
	# Manually parse input event for the action
	var ev = InputEventAction.new()
	ev.action = action_name
	ev.pressed = true
	Input.parse_input_event(ev)
	
	await get_tree().create_timer(0.1).timeout
	var ev_release = InputEventAction.new()
	ev_release.action = action_name
	ev_release.pressed = false
	Input.parse_input_event(ev_release)


#endregion

#region Visual Effects
func play_attack_effect():
	if attack_effect:
		attack_effect.visible = true
		attack_effect.scale = Vector2(0.5, 0.5)
		attack_effect.modulate.a = 1.0
		
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(attack_effect, "scale", Vector2(1.2, 1.2), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tween.finished
		attack_effect.visible = false

func show_scene_name(scene_name: String):
	var scene_container = $SceneNameContainer
	var scene_label = $SceneNameContainer/SceneNameLabel
	
	if scene_container and scene_label:
		scene_label.text = scene_name
		scene_container.visible = true
		scene_container.modulate.a = 0.0
		
		var tween = create_tween()
		# Fade in
		tween.tween_property(scene_container, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		# Hold
		tween.tween_interval(2.0)
		# Fade out
		tween.tween_property(scene_container, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		
		await tween.finished
		scene_container.visible = false

func show_notification(message: String):
	var notif_label = get_node_or_null("NotificationLabel")
	if notif_label:
		notif_label.text = message
		notif_label.visible = true
		notif_label.modulate.a = 0.0
		
		var tween = create_tween()
		# Fade In
		tween.tween_property(notif_label, "modulate:a", 1.0, 0.5)
		# Hold
		tween.tween_interval(3.0)
		# Fade Out
		tween.tween_property(notif_label, "modulate:a", 0.0, 0.5)
		
		await tween.finished
		notif_label.visible = false
#endregion

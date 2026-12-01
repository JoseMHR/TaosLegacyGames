extends Control

#region UI References
@onready var stats_label = $MarginContainer/VBoxContainer/StatsLabel
@onready var close_button = $CloseButton
@onready var characters_container = $MarginContainer/VBoxContainer/CharactersContainer

# Containers
var row_sarah
var row_taos
var row_yui
#endregion

#region Resources (Avatars & Icons)
# Avatars
var av_sarah = preload("res://assets/avatar/av_sarah.png")
var av_taos = preload("res://assets/avatar/av_taos.png")
var av_yui = preload("res://assets/avatar/av_yui.png")

# Skill Icons
var icons = {
	"Sarah_Q": preload("res://assets/skills/hab_mente.png"),
	"Sarah_R": preload("res://assets/skills/hab_gancho.png"),
	"Sarah_F": preload("res://assets/skills/hab_onda.png"),
	"Taos_Q": preload("res://assets/skills/hab_dash.png"),
	"Taos_R": preload("res://assets/skills/hab_tiempo.png"),
	"Taos_F": preload("res://assets/skills/hab_espadazo.png"),
	"Yui_Water": preload("res://assets/skills/hab_agua.png"),
	"Yui_Fire": preload("res://assets/skills/hab_fuego.png"),
	"Yui_Wind": preload("res://assets/skills/hab_viento.png"),
	"Yui_Earth": preload("res://assets/skills/hab_tierra.png")
}

var combo_icons = {
	"Smoke": preload("res://assets/skills/hab_humo.png"),
	"Meteor": preload("res://assets/skills/hab_meteorito.png"),
	"FireTornado": preload("res://assets/skills/hab_tornadoFuego.png"),
	"Lightning": preload("res://assets/skills/hab_rayo.png"),
	"Ice": preload("res://assets/skills/hab_hielo.png"),
	"Plant": preload("res://assets/skills/hab_planta.png")
}
#endregion

#region State
# Selection State for Yui
var selected_yui_slot: String = "" # "Q" or "F"
#endregion

func _ready():
	print("InfoMenu _ready called")
	if characters_container:
		row_sarah = characters_container.get_node_or_null("RowSarah")
		row_taos = characters_container.get_node_or_null("RowTaos")
		row_yui = characters_container.get_node_or_null("RowYui")
		
		# Connect Yui's Interactive Elements
		if row_yui:
			_setup_yui_interactions()
	else:
		printerr("InfoMenu: CharactersContainer not found at expected path!")
		
	hide()

func _setup_yui_interactions():
	# Active Slots (Q, F)
	var active_slots = row_yui.get_node("ActiveSlots")
	if active_slots:
		var slot_q = active_slots.get_node("SlotQ")
		var slot_f = active_slots.get_node("SlotF")
		slot_q.pressed.connect(func(): _on_yui_slot_selected("Q"))
		slot_f.pressed.connect(func(): _on_yui_slot_selected("F"))
		
	# Pool (Water, Fire, Wind, Earth)
	var pool = row_yui.get_node("Pool")
	if pool:
		pool.get_node("Water").pressed.connect(func(): _on_yui_pool_selected("Water"))
		pool.get_node("Fire").pressed.connect(func(): _on_yui_pool_selected("Fire"))
		pool.get_node("Wind").pressed.connect(func(): _on_yui_pool_selected("Wind"))
		pool.get_node("Earth").pressed.connect(func(): _on_yui_pool_selected("Earth"))

#region Update Logic
func update_info():
	selected_yui_slot = "" # Reset selection on open
	_update_stats()
	_update_rows()

func _update_stats():
	var player = get_tree().get_first_node_in_group("player")
	var txt = " ESTADÍSTICAS "
	if player:
		txt += " | Nivel: " + str(player.level)
		txt += " | HP: " + str(player.current_health) + "/" + str(player.max_health)
		txt += " | Dinero: " + str(player.money)
		txt += " | XP: " + str(player.experience)
		
	if EnergyManager:
		txt += " | Energía: " + str(int(EnergyManager.current_energy))
		txt += " | Maná: " + str(int(EnergyManager.current_mana))
		
	if stats_label:
		stats_label.text = txt

func _update_rows():
	print("InfoMenu: Updating Rows...")
	_update_char_row("Sarah", row_sarah, av_sarah)
	_update_char_row("Taos", row_taos, av_taos)
	_update_yui_row() # Special handling for Yui

# Generic row updater for Sarah and Taos
func _update_char_row(char_name: String, row_node: Control, avatar: Texture2D):
	if not row_node: return
	
	var avatar_rect = row_node.get_node("Avatar")
	if avatar_rect:
		avatar_rect.texture = avatar
		if AbilityManager.is_character_unlocked(char_name):
			avatar_rect.modulate = Color(1, 1, 1, 1)
		else:
			avatar_rect.modulate = Color(0.2, 0.2, 0.2, 0.5)
			
	# Update Skills (Only Q, R, F)
	var skills_container = row_node.get_node("Skills")
	if skills_container:
		_update_skill_slot(char_name, "Q", skills_container.get_node("SkillQ"))
		_update_skill_slot(char_name, "R", skills_container.get_node("SkillR"))
		_update_skill_slot(char_name, "F", skills_container.get_node("SkillF"))

func _update_skill_slot(char_name: String, key: String, slot: TextureRect):
	if not slot: return
	
	var icon_key = char_name + "_" + key
	var icon = icons.get(icon_key)
	var is_unlocked = AbilityManager.is_skill_unlocked(char_name, key)
	
	if is_unlocked and icon:
		slot.texture = icon
		slot.modulate = Color(1, 1, 1, 1)
	else:
		slot.texture = null
#endregion

#region Yui Logic
func _update_yui_row():
	if not row_yui: return
	
	# Avatar
	var avatar_rect = row_yui.get_node("Avatar")
	if avatar_rect:
		avatar_rect.texture = av_yui
		if AbilityManager.is_character_unlocked("Yui"):
			avatar_rect.modulate = Color(1, 1, 1, 1)
		else:
			avatar_rect.modulate = Color(0.2, 0.2, 0.2, 0.5)
			
	# Active Slots (Q, F)
	# Note: Visual order is Q(1), F(2), R(3)
	var active_slots = row_yui.get_node("ActiveSlots")
	if active_slots:
		_update_yui_active_slot("Q", active_slots.get_node("SlotQ"))
		_update_yui_active_slot("F", active_slots.get_node("SlotF"))
		
		# Slot R (Combo Skill)
		var slot_r = active_slots.get_node("SlotR")
		if slot_r:
			var combo_name = AbilityManager.get_yui_combo_skill()
			if combo_name != "":
				var icon = combo_icons.get(combo_name)
				if icon:
					slot_r.texture = icon
					slot_r.modulate = Color(1, 1, 1, 1) # Full visibility
				else:
					slot_r.texture = null
			else:
				slot_r.texture = null
				slot_r.modulate = Color(1, 1, 1, 0.3) # Dimmed if empty

	# Pool (Water, Fire, Wind, Earth)
	var pool = row_yui.get_node("Pool")
	if pool:
		_update_yui_pool_item("Water", pool.get_node("Water"))
		_update_yui_pool_item("Fire", pool.get_node("Fire"))
		_update_yui_pool_item("Wind", pool.get_node("Wind"))
		_update_yui_pool_item("Earth", pool.get_node("Earth"))

func _update_yui_active_slot(slot_key: String, button: TextureButton):
	if not button: return
	
	var equipped_skill = AbilityManager.get_yui_equipped_skill(slot_key) # e.g. "Water"
	var icon_key = "Yui_" + equipped_skill
	var icon = icons.get(icon_key)
	
	button.texture_normal = icon
	
	# Visual Feedback for Selection
	if selected_yui_slot == slot_key:
		button.modulate = Color(1.2, 1.2, 0.5, 1) # Bright Yellow highlight
		button.scale = Vector2(1.1, 1.1)
		button.pivot_offset = button.size / 2
	else:
		button.modulate = Color(1, 1, 1, 1)
		button.scale = Vector2(1, 1)
		button.pivot_offset = Vector2.ZERO

func _update_yui_pool_item(skill_key: String, button: TextureButton):
	if not button: return
	
	var icon_key = "Yui_" + skill_key
	var icon = icons.get(icon_key)
	var is_unlocked = AbilityManager.is_skill_unlocked("Yui", skill_key)
	
	button.texture_normal = icon
	button.pivot_offset = button.size / 2
	
	if is_unlocked:
		button.disabled = false
		# Feedback: If waiting for input (slot selected), make them invite click
		if selected_yui_slot != "":
			button.modulate = Color(1, 1, 1, 1)
			button.scale = Vector2(1.05, 1.05)
		else:
			button.modulate = Color(0.8, 0.8, 0.8, 1)
			button.scale = Vector2(1, 1)
	else:
		button.modulate = Color(0.2, 0.2, 0.2, 0.5)
		button.disabled = true
		button.scale = Vector2(1, 1)

func _on_yui_slot_selected(slot_key: String):
	print("Yui: Selected Slot ", slot_key)
	# Toggle selection
	if selected_yui_slot == slot_key:
		selected_yui_slot = ""
	else:
		selected_yui_slot = slot_key
		
	_update_yui_row()

func _on_yui_pool_selected(skill_key: String):
	if selected_yui_slot == "":
		print("Yui: No slot selected, ignoring pool click")
		return
		
	if not AbilityManager.is_skill_unlocked("Yui", skill_key):
		print("Yui: Skill locked, cannot equip")
		return
		
	print("Yui: Assigning ", skill_key, " to Slot ", selected_yui_slot)
	AbilityManager.set_yui_loadout(selected_yui_slot, skill_key)
	
	selected_yui_slot = ""
	_update_yui_row()
#endregion

func _on_close_button_pressed():
	hide()
	await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if get_parent().has_method("on_menu_closed"):
		get_parent().on_menu_closed()

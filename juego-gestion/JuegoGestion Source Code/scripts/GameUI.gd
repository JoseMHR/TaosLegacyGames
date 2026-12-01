extends CanvasLayer

signal building_selected(building_path: String)
signal action_selected(mode: String)

@onready var gold_label = $TopPanel/HBoxContainer/GoldLabel
@onready var pop_label = $TopPanel/HBoxContainer/PopLabel
@onready var food_label = $TopPanel/HBoxContainer/FoodLabel
@onready var stone_label = $TopPanel/HBoxContainer/StoneLabel
@onready var wood_label = $TopPanel/HBoxContainer/WoodLabel
@onready var message_label = $BottomPanel/MessageLabel

# CONSTANTS FOR UI ICONS
const ICON_GOLD = "💰"
const ICON_POP = "👥"
const ICON_FOOD = "🍎"
const ICON_STONE = "🪨"
const ICON_WOOD = "🪵"

# New UI Elements
var sidebar_container: VBoxContainer
var action_grid: GridContainer
var buildings_grid: GridContainer
var toggle_button: Button
var toggle_action_button: Button

# Map ID to Resource Path for looking up what to show
var id_to_path = {
	"ayto": "res://resources/Ayuntamiento.tres",
	"casa": "res://resources/Casa.tres",
	"telar": "res://resources/Telar.tres",
	"granero": "res://resources/Granero.tres",
	"cultivos": "res://resources/Cultivos.tres",
	"granja": "res://resources/Granja.tres",
	"camino": "res://resources/Camino.tres",
	"corral": "res://resources/Corral.tres",
	"mina": "res://resources/Mina.tres",
	"muelle": "res://resources/Muelle.tres"
}

func _ready():
	Global.resources_changed.connect(update_ui)
	Global.message_log.connect(show_message)
	update_ui()
	
	# Explicitly remove old nodes if they still exist in the scene tree to prevent conflicts
	if has_node("BottomPanel/BuildingButtons"):
		var old_node = get_node("BottomPanel/BuildingButtons")
		old_node.visible = false
		old_node.queue_free() # Destroy it
	
	# Defer setup to ensure layout is ready
	call_deferred("setup_sidebar")
	call_deferred("apply_mobile_scaling")
	call_deferred("apply_styling")

func apply_mobile_scaling():
	if OS.get_name() in ["Android", "iOS"]:
		# DO NOT use scale() as it breaks anchors and causes overflow.
		# Instead, adjust Minimum Sizes and Font Sizes.
		# 1. Top Panel
		if has_node("TopPanel"):
			var top = get_node("TopPanel")
			top.custom_minimum_size.y = 80 # Double height
			
			# Adjust Bottom offset of Sidebar to match new Top Height? 
			# Actually sidebar uses offset_top=40. If Top is 80, we must update sidebar.
			if has_node("LeftSidebarPanel"):
				var side = get_node("LeftSidebarPanel")
				side.offset_top = 80
		
		# 2. Bottom Panel
		if has_node("BottomPanel"):
			var bot = get_node("BottomPanel")
			bot.custom_minimum_size.y = 120 # Larger bottom panel
			bot.offset_top = -120
			
			if has_node("LeftSidebarPanel"):
				var side = get_node("LeftSidebarPanel")
				side.offset_bottom = -120

		# 3. Increase Font Sizes for Labels
		if has_node("TopPanel/HBoxContainer"):
			for child in get_node("TopPanel/HBoxContainer").get_children():
				if child is Label:
					child.add_theme_font_size_override("font_size", 40) # Double font size from 20

		if message_label:
			message_label.add_theme_font_size_override("font_size", 32)

			
func apply_styling():
	# Create a "PREMIUM" theme style
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.1, 0.1, 0.15, 0.9) # Dark Blue/Grey
	panel_style.border_width_bottom = 2
	panel_style.border_width_top = 2
	panel_style.border_width_left = 2
	panel_style.border_width_right = 2
	panel_style.border_color = Color(0.8, 0.7, 0.2) # Gold
	panel_style.set_corner_radius_all(8)
	panel_style.shadow_size = 4
	panel_style.shadow_color = Color(0, 0, 0, 0.5)
	
	# Apply to existing panels
	if has_node("TopPanel"):
		var top = get_node("TopPanel")
		if top is Panel or top is PanelContainer:
			top.add_theme_stylebox_override("panel", panel_style)
		
		# Style Labels inside
		var hbox = top.get_node("HBoxContainer")
		if hbox:
			hbox.add_theme_constant_override("separation", 35) # Spacing
			for child in hbox.get_children():
				if child is Label:
					child.add_theme_color_override("font_color", Color(1, 1, 1))
					child.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
					child.add_theme_font_size_override("font_size", 20)
	
	if has_node("BottomPanel"):
		var bot = get_node("BottomPanel")
		if bot is Panel or bot is PanelContainer:
			bot.add_theme_stylebox_override("panel", panel_style)
			
	if sidebar_container and sidebar_container.get_parent():
		var side_panel = sidebar_container.get_parent()
		if side_panel is Panel or side_panel is PanelContainer:
			side_panel.add_theme_stylebox_override("panel", panel_style)
			
func setup_sidebar():
	# 1. Main Container Panel (Left Side)
	if sidebar_container: return

	var sidebar_panel = PanelContainer.new()
	sidebar_panel.name = "LeftSidebarPanel"
	add_child(sidebar_panel)
	
	# Force Anchors: Full Height, Left side fixed width
	sidebar_panel.anchor_left = 0.0
	sidebar_panel.anchor_top = 0.0
	sidebar_panel.anchor_bottom = 1.0
	# No overlap, no gap:
	# TopPanel is 40px height.
	sidebar_panel.offset_top = 40
	# BottomPanel is 80px height (anchor bottom, offset -80)
	sidebar_panel.offset_bottom = -80
	
	sidebar_panel.custom_minimum_size.x = 220
	sidebar_panel.offset_right = 220 # Force width
	
	# If mobile, adjust based on scaling
	if OS.get_name() in ["Android", "iOS"]:
		# On mobile we scale everything x2. 
		# The offsets might need adjustment if scale affects positions relative to anchors.
		# However, since we scale the PARENTs (containers), the internal offsets might be okay
		# But we previously increased offset_top to 100.
		# Let's trust the scale Factor logic, but ensure base fits.
		sidebar_panel.custom_minimum_size.x = 300
		sidebar_panel.offset_right = 300
		# If user wants "No gaps", we must respect the scaled TopPanel height.
		# If TopPanel is 40 scaled x2 -> 80 effective pixels?
		# Actually, if we scale the Node, the transform changes.
		# If we scale TopPanel x2, its visual height is 80.
		# So Sidebar (if scaled x2) should start at 40 (which becomes 80 visual).
		# So keeping 40 might be correct if Sidebar is ALSO scaled.
		pass
		sidebar_panel.offset_right = 300
	
	# sidebar_panel.self_modulate = Color(0, 0, 0, 0.8) # Removed favor of StyleBox
	
	# 2. VBox for Vertical Layout
	sidebar_container = VBoxContainer.new()
	sidebar_container.name = "SidebarContent"
	# Force VBox to fill the Panel
	sidebar_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar_panel.add_child(sidebar_container)
	
	# --- SECTION: ACTIONS ---
	toggle_action_button = Button.new()
	toggle_action_button.text = "Acciones"
	toggle_action_button.toggle_mode = true
	toggle_action_button.button_pressed = true
	toggle_action_button.custom_minimum_size.y = 40
	toggle_action_button.pressed.connect(_on_toggle_actions_pressed)
	sidebar_container.add_child(toggle_action_button)
	
	action_grid = GridContainer.new()
	action_grid.columns = 2
	sidebar_container.add_child(action_grid)
	
	# Action: Recoger
	var btn_gather = Button.new()
	btn_gather.text = "Recoger"
	btn_gather.custom_minimum_size = Vector2(90, 80)
	btn_gather.expand_icon = true
	btn_gather.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_gather.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	if FileAccess.file_exists("res://assets/tilesets/accion_recoger.png"):
		btn_gather.icon = load("res://assets/tilesets/accion_recoger.png")
	btn_gather.pressed.connect(func(): _on_action_pressed("recoger", "Recoger Recurso"))
	action_grid.add_child(btn_gather)
	
	# Action: Limpiar
	var btn_clean = Button.new()
	btn_clean.text = "Limpiar"
	btn_clean.custom_minimum_size = Vector2(90, 80)
	btn_clean.expand_icon = true
	btn_clean.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_clean.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	if FileAccess.file_exists("res://assets/tilesets/accion_limpiar.png"):
		btn_clean.icon = load("res://assets/tilesets/accion_limpiar.png")
	btn_clean.pressed.connect(func(): _on_action_pressed("limpiar", "Limpiar Suelo"))
	action_grid.add_child(btn_clean)
	
	# Action: Purificar
	var btn_purify = Button.new()
	btn_purify.text = "Purificar"
	btn_purify.custom_minimum_size = Vector2(90, 80)
	btn_purify.expand_icon = true
	btn_purify.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_purify.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	# Use pollution icon as placeholder if no specific icon
	if FileAccess.file_exists("res://assets/tilesets/accion_purificar.png"):
		btn_purify.icon = load("res://assets/tilesets/accion_purificar.png")
	elif FileAccess.file_exists("res://assets/tiles/pollution.png"):
		btn_purify.icon = load("res://assets/tiles/pollution.png")
	
	btn_purify.pressed.connect(func(): _on_action_pressed("purificar", "Purificar Zona"))
	action_grid.add_child(btn_purify)
	
	# --- SECTION: BUILDINGS ---
	
	# Toggle Button "Construcción"
	toggle_button = Button.new()
	toggle_button.text = "Construcción"
	toggle_button.toggle_mode = true
	toggle_button.button_pressed = true
	toggle_button.custom_minimum_size.y = 50
	toggle_button.pressed.connect(_on_toggle_pressed)
	sidebar_container.add_child(toggle_button)
	
	# 4. Scroll Container for Buildings (Expands)
	var scroll = ScrollContainer.new()
	scroll.name = "BuildingScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL # CRITICAL: Must expand
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 100 # Safety min height
	sidebar_container.add_child(scroll)
	
	# 5. Grid for Buttons
	buildings_grid = GridContainer.new()
	buildings_grid.name = "BuildingGrid"
	buildings_grid.columns = 2
	buildings_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buildings_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(buildings_grid)
	
	# Debug Layout
	print("Sidebar Setup. Anchors: ", sidebar_panel.anchor_bottom)

func _on_toggle_actions_pressed():
	if action_grid:
		action_grid.visible = toggle_action_button.button_pressed

func _on_toggle_pressed():
	# Find Scroll which is now likely 4th child (index 3)
	if sidebar_container:
		for child in sidebar_container.get_children():
			if child is ScrollContainer:
				child.visible = toggle_button.button_pressed

func _on_action_pressed(mode: String, label: String):
	action_selected.emit(mode)
	Global.message_log.emit("Modo: " + label)


func update_ui():
	# Use rich text or just nice string formatting
	if gold_label: gold_label.text = "%s %d" % [ICON_GOLD, Global.gold]
	if pop_label: pop_label.text = "%s %d/%d" % [ICON_POP, Global.population_used, Global.population]
	if food_label: food_label.text = "%s %d" % [ICON_FOOD, Global.food]
	if stone_label: stone_label.text = "%s %d" % [ICON_STONE, Global.stone]
	if wood_label: wood_label.text = "%s %d" % [ICON_WOOD, Global.wood]

func show_message(text: String):
	if message_label:
		message_label.text = text

func refresh_buildings(unlocked_ids: Array[String]):
	# Ensure UI exists
	if not buildings_grid:
		setup_sidebar()
	
	# Double check just in case setup failed or is pending
	if not buildings_grid:
		print("Error: Building Grid not ready yet")
		return

	print("Refreshing Buildings: ", unlocked_ids)
	
	# Clear existing
	for child in buildings_grid.get_children():
		child.queue_free()
	
	# Populate
	for id in unlocked_ids:
		print("Processing ID: ", id)
		if id in id_to_path:
			var path = id_to_path[id]
			# Use ResourceLoader.exists instead of FileAccess.file_exists
			# This is more robust for exported projects where files are packed (.remap)
			if not ResourceLoader.exists(path):
				print("Resource missing: ", path)
				continue
			
			var res = load(path)
			if not res:
				print("Failed to load: ", path)
				continue
			
			print("Adding Button for: ", res.display_name)
			var btn = Button.new()
			# Visuals
			# Base size 110x110 (Bigger than 90x90)
			var btn_size = 110
			if OS.get_name() in ["Android", "iOS"]:
				btn_size = 150 # Even bigger for mobile touch
				
			btn.custom_minimum_size = Vector2(btn_size, btn_size)
			btn.expand_icon = true
			btn.clip_text = true
			
			if res.texture:
				btn.icon = res.texture
				btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			
			btn.text = res.display_name
			btn.tooltip_text = res.display_name + "\nCoste: ???" # Could add cost info from Resource if available
			
			# Variable shadowing fix: 'name' -> 'b_name'
			btn.pressed.connect(func(): _on_building_button_pressed(path, res.display_name))
			buildings_grid.add_child(btn)
		else:
			print("ID not in id_to_path: ", id)

func _on_building_button_pressed(path: String, b_name: String):
	building_selected.emit(path)
	Global.message_log.emit("Seleccionado: " + b_name)

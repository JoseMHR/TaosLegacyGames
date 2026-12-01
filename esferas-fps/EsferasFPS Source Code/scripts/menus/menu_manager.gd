extends Control

@onready var main_menu: Control = $menu_margin/main_menu
@onready var about: Control = $menu_margin/about
@onready var options: Control = $menu_margin/options
@onready var credits: Control = $menu_margin/credits

# Botones del menú principal para navegación con teclado
# Botones del menú principal para navegación con teclado
@onready var continue_button = $menu_margin/main_menu/button_list_margin/button_list/continue_button
@onready var new_game_button = $menu_margin/main_menu/button_list_margin/button_list/new_game_button
@onready var fps_demo_button = $fps_demo_button
@onready var options_button = $menu_margin/main_menu/button_list_margin/button_list/options_button
@onready var credits_button = $menu_margin/main_menu/button_list_margin/button_list/credits_button
@onready var exit_button = $menu_margin/main_menu/button_list_margin/button_list/exit_button

var current_button_index = 0
var main_menu_buttons = []

func _ready():
	# FORZAR mouse visible - múltiples intentos
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	await get_tree().process_frame
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Check Save File
	var has_save = false
	if SaveManager:
		has_save = SaveManager.has_save_file()
	
	if continue_button:
		continue_button.visible = has_save
	
	# Configurar botones para navegación
	main_menu_buttons = []
	if has_save and continue_button:
		main_menu_buttons.append(continue_button)
		
	main_menu_buttons.append_array([
		new_game_button,
		fps_demo_button,
		options_button,
		credits_button,
		exit_button
	])
	
	# Dar foco al primer botón
	if main_menu_buttons.size() > 0:
		main_menu_buttons[0].grab_focus()
	
	# Load translations manually since they might not be imported
	var loader = load("res://scripts/menus/translation_loader.gd")
	if loader:
		loader.new().load_translations()
	
	# Set default locale to Spanish
	TranslationServer.set_locale("es")
	# TranslationServer.set_locale("es") # Redundant line removed

func _process(_delta):
	# Asegurar que el mouse esté visible cada frame
	if Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _input(event):
	# Navegación con teclado solo en el menú principal
	if not main_menu.visible:
		return
	
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_W or event.keycode == KEY_UP:
			# Mover hacia arriba
			current_button_index = (current_button_index - 1) % main_menu_buttons.size()
			main_menu_buttons[current_button_index].grab_focus()
		elif event.keycode == KEY_S or event.keycode == KEY_DOWN:
			# Mover hacia abajo
			current_button_index = (current_button_index + 1) % main_menu_buttons.size()
			main_menu_buttons[current_button_index].grab_focus()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			# Seleccionar opción
			main_menu_buttons[current_button_index].emit_signal("pressed")

func _on_continue_button_pressed():
	if SaveManager:
		SaveManager.load_and_continue()

func _on_new_game_button_pressed():
	# Reset state for new game
	if AbilityManager:
		AbilityManager.reset_all()
		
	get_tree().change_scene_to_file("res://scenes/main/island_world.tscn")

func _on_fps_demo_button_pressed():
	get_tree().change_scene_to_file("res://scenes/demos/first_person_demo.tscn")

func _on_options_button_pressed():
	main_menu.hide()
	fps_demo_button.hide()
	options.show()

func _on_credits_button_pressed():
	main_menu.hide()
	fps_demo_button.hide()
	credits.show()

func _on_exit_button_pressed():
	get_tree().quit()

func _on_about_button_pressed():
	main_menu.hide()
	fps_demo_button.hide()
	about.show()

func _on_back_button_pressed():
	main_menu.show()
	fps_demo_button.show()
	about.hide()

func _on_options_back_button_pressed():
	main_menu.show()
	fps_demo_button.show()
	options.hide()

func _on_credits_back_button_pressed():
	main_menu.show()
	fps_demo_button.show()
	credits.hide()

func _on_english_button_pressed():
	TranslationServer.set_locale("en")

func _on_spanish_button_pressed():
	TranslationServer.set_locale("es")

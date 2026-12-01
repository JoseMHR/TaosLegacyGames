extends CanvasLayer

## Menú de pausa del juego
## Se activa con la tecla ESC y permite reanudar, cambiar opciones o salir al menú principal

@onready var resume_button = $pause_panel/margin/vbox/resume_button
@onready var options_button = $pause_panel/margin/vbox/options_button
@onready var language_container = $pause_panel/margin/vbox/language_container
@onready var english_button = $pause_panel/margin/vbox/language_container/english_button
@onready var spanish_button = $pause_panel/margin/vbox/language_container/spanish_button
@onready var exit_button = $pause_panel/margin/vbox/exit_button

func _ready():
	hide()
	language_container.hide()
	
	# Connect buttons
	resume_button.pressed.connect(_on_resume_pressed)
	options_button.pressed.connect(_on_options_pressed)
	english_button.pressed.connect(_on_english_pressed)
	spanish_button.pressed.connect(_on_spanish_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

func _input(event):
	if event.is_action_pressed("ui_cancel"): # ESC key
		if visible:
			_on_resume_pressed()
		else:
			show_pause_menu()

## Muestra el menú de pausa y pausa el juego
func show_pause_menu():
	show()
	get_tree().paused = true
	# Liberar mouse solo en desktop
	var os_name = OS.get_name()
	if os_name in ["Windows", "macOS", "Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	language_container.hide()

## Oculta el menú de pausa y reanuda el juego
func _on_resume_pressed():
	hide()
	get_tree().paused = false
	# Capturar mouse solo en desktop
	var os_name = OS.get_name()
	if os_name in ["Windows", "macOS", "Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]:
		# Check if Combat is active
		var combat_nodes = get_tree().get_nodes_in_group("combat_ui")
		var is_combat = false
		for node in combat_nodes:
			if node.visible:
				is_combat = true
				break
		
		if is_combat:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

## Alterna la visibilidad del selector de idioma
func _on_options_pressed():
	language_container.visible = !language_container.visible

## Cambia el idioma a inglés
func _on_english_pressed():
	TranslationServer.set_locale("en")

## Cambia el idioma a español
func _on_spanish_pressed():
	TranslationServer.set_locale("es")

## Sale al menú principal
func _on_exit_pressed():
	get_tree().paused = false
	# Liberar mouse antes de volver al menú
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")

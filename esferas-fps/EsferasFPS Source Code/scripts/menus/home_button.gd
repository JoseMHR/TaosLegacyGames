extends TextureButton

## Botón de menú (antes "home")
## Abre el menú de pausa en lugar de volver al menú principal
## Esto permite a los usuarios móviles acceder al menú de pausa

func _on_pressed():
	# Buscar el menú de pausa en la escena
	var pause_menu = get_node_or_null("../../pause_menu")
	if pause_menu and pause_menu.has_method("show_pause_menu"):
		pause_menu.show_pause_menu()
	else:
		push_warning("No se encontró el menú de pausa")

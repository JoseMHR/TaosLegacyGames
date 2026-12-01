class_name PlatformUtils

## Utilidades para detección de plataforma y manejo de input específico de plataforma
## Centraliza la lógica de detección de SO para evitar código duplicado

## Lista de sistemas operativos considerados desktop
const DESKTOP_PLATFORMS: Array[String] = [
	"Windows",
	"macOS",
	"Linux",
	"FreeBSD",
	"NetBSD",
	"OpenBSD",
	"BSD"
]

## Detecta si el juego se está ejecutando en una plataforma desktop
## @return true si es Windows, macOS, Linux o BSD
static func is_desktop() -> bool:
	var os_name: String = OS.get_name()
	return os_name in DESKTOP_PLATFORMS

## Detecta si el juego se está ejecutando en una plataforma móvil
## @return true si es Android o iOS
static func is_mobile() -> bool:
	return not is_desktop()

## Configura el modo del mouse de forma segura según la plataforma
## Solo cambia el modo del mouse en plataformas desktop
## @param captured: true para capturar el mouse, false para liberarlo
static func set_mouse_captured(captured: bool) -> void:
	if not is_desktop():
		return
	
	if captured:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

## Obtiene el nombre legible de la plataforma actual
## @return Nombre de la plataforma (ej: "Windows", "Android")
static func get_platform_name() -> String:
	return OS.get_name()

## Verifica si el mouse está actualmente capturado
## @return true si el mouse está en modo capturado
static func is_mouse_captured() -> bool:
	return Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED

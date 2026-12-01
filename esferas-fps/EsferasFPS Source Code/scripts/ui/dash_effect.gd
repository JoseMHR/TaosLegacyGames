extends Control

## Efecto visual de borde blanco para el dash de Taos
## Se muestra brevemente cuando Taos usa su habilidad F

@onready var border: ColorRect = $Border

func _ready():
	# Asegurarse de que el efecto esté oculto al inicio
	visible = false
	modulate.a = 0.0

## Establece el color del borde
func set_effect_color(color: Color):
	if border:
		for child in border.get_children():
			if child is ColorRect:
				child.color = color

## Reproduce el efecto visual del dash (flash momentáneo)
func play_effect(color: Color = Color.WHITE):
	set_effect_color(color)
	visible = true
	
	# Crear tween para animar el efecto
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Fade in rápido
	tween.tween_property(self, "modulate:a", 1.0, 0.1)
	
	# Esperar un momento
	tween.chain()
	tween.tween_interval(0.15)
	
	# Fade out
	tween.chain()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	
	# Ocultar al finalizar
	tween.chain()
	tween.tween_callback(func(): visible = false)

## Inicia el efecto sostenido (se mantiene hasta que se detiene)
func start_sustained_effect(color: Color):
	set_effect_color(color)
	visible = true
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.2)

## Detiene el efecto sostenido
func stop_sustained_effect():
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.chain()
	tween.tween_callback(func(): visible = false)

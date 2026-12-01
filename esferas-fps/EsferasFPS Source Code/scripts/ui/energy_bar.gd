extends Control

## Script para controlar la visualización de la barra de energía
## Se conecta al EnergyManager para actualizar la UI en tiempo real

# ============================================================================
# REFERENCIAS A NODOS
# ============================================================================

@onready var energy_label: Label = $energy_label

# ============================================================================
# VARIABLES
# ============================================================================

## Referencia al gestor de energía
var energy_manager: Node = null

## Tween para animaciones suaves
var tween: Tween = null

# ============================================================================
# MÉTODOS DE CICLO DE VIDA
# ============================================================================

func _ready():
	# Obtener referencia al EnergyManager
	energy_manager = get_node("/root/EnergyManager")
	
	if energy_manager:
		# Conectar señales
		energy_manager.energy_changed.connect(_on_energy_changed)
		
		# Inicializar UI con valores actuales
		_on_energy_changed(energy_manager.current_energy, energy_manager.max_energy)
	else:
		push_error("EnergyManager no encontrado. Asegúrate de que esté configurado como AutoLoad.")

# ============================================================================
# MÉTODOS DE ACTUALIZACIÓN
# ============================================================================

## Actualiza la barra de energía cuando cambia el valor
## @param current: Energía actual
## @param maximum: Energía máxima
func _on_energy_changed(current: float, maximum: float) -> void:
	# Actualizar label de texto
	if energy_label:
		energy_label.text = "%d/%d" % [int(current), int(maximum)]
	
	# La barra es el propio nodo (ProgressBar)
	if tween:
		tween.kill()
	
	tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	
	# Animar el value
	tween.tween_property(self, "value", current, 0.2)
	
	# Color update might need StyleBox modification or modulation
	# ProgressBar uses themes, simple modulation might affect BG too.
	# For now, let's keep it simple and just update value.
	# If we want to change color based on value, we'd need to access the StyleBoxFlat.
	var style = get_theme_stylebox("fill")
	if style and style is StyleBoxFlat:
		var percentage = current / maximum if maximum > 0 else 0.0
		if percentage < 0.3:
			style.bg_color = Color(1.0, 0.5, 0.0) # Naranja
		elif percentage < 0.15:
			style.bg_color = Color(1.0, 0.0, 0.0) # Rojo
		else:
			style.bg_color = Color(1, 0.5, 0, 1) # Restore Orange (Original) or Green? Original was Orange.

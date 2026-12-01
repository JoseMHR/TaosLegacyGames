extends Node

## Gestor global del sistema de energía
## Controla el consumo, regeneración y estado de la energía del jugador

# ============================================================================
# SEÑALES
# ============================================================================

## Emitida cuando la energía cambia
signal energy_changed(current: float, max: float)

## Emitida cuando la energía se agota completamente
signal energy_depleted()

## Emitida cuando la energía se recupera después de estar agotada
signal energy_restored()

# ============================================================================
# PROPIEDADES
# ============================================================================

## Energía máxima del jugador
var max_energy: float = GameConstants.MAX_ENERGY

## Energía actual del jugador
var current_energy: float = GameConstants.MAX_ENERGY

## Velocidad de regeneración en unidades por segundo
var regeneration_rate: float = GameConstants.ENERGY_REGEN_RATE

## Indica si la energía puede regenerarse automáticamente
var is_regenerating: bool = true

## Indica si la energía está completamente agotada
var is_depleted: bool = false

# ============================================================================
# MÉTODOS PÚBLICOS
# ============================================================================

func _ready():
	# Inicializar energía al máximo
	current_energy = max_energy
	emit_signal("energy_changed", current_energy, max_energy)

func _process(delta):
	# Regenerar energía automáticamente si está habilitado
	if is_regenerating and current_energy < max_energy:
		regenerate(delta)

## Intenta consumir una cantidad específica de energía
## @param amount: Cantidad de energía a consumir
## @return: true si se pudo consumir, false si no hay suficiente energía
func consume_energy(amount: float) -> bool:
	if current_energy >= amount:
		current_energy -= amount
		current_energy = max(0.0, current_energy)
		
		if current_energy == 0.0 and not is_depleted:
			is_depleted = true
			emit_signal("energy_depleted")
		
		emit_signal("energy_changed", current_energy, max_energy)
		return true
	return false

## Consume energía de forma continua (para habilidades que se mantienen activas)
## @param amount_per_second: Cantidad de energía a consumir por segundo
## @param delta: Delta time del frame
## @return: true si se pudo consumir, false si se agotó la energía
func consume_energy_per_second(amount_per_second: float, delta: float) -> bool:
	var amount = amount_per_second * delta
	return consume_energy(amount)

## Verifica si hay suficiente energía disponible
## @param amount: Cantidad de energía a verificar
## @return: true si hay suficiente energía
func has_energy(amount: float) -> bool:
	return current_energy >= amount

## Regenera energía automáticamente
## @param delta: Delta time del frame
func regenerate(delta: float) -> void:
	var old_energy = current_energy
	current_energy += regeneration_rate * delta
	current_energy = min(current_energy, max_energy)
	
	# Si la energía se restauró desde 0, emitir señal
	if old_energy == 0.0 and current_energy > 0.0:
		is_depleted = false
		emit_signal("energy_restored")
	
	emit_signal("energy_changed", current_energy, max_energy)

## Obtiene el porcentaje actual de energía (0.0 a 1.0)
## @return: Porcentaje de energía actual
func get_energy_percentage() -> float:
	return current_energy / max_energy if max_energy > 0 else 0.0

## Restaura la energía al máximo
func restore_full_energy() -> void:
	current_energy = max_energy
	if is_depleted:
		is_depleted = false
		emit_signal("energy_restored")
	emit_signal("energy_changed", current_energy, max_energy)

## Establece si la regeneración automática está activa
## @param enabled: true para habilitar regeneración, false para deshabilitarla
func set_regeneration(enabled: bool) -> void:
	is_regenerating = enabled


# ============================================================================
# PERSISTENCE
# ============================================================================

func get_save_data() -> Dictionary:
	return {
		"current_energy": current_energy
	}

func load_save_data(data: Dictionary):
	if data.has("current_energy"):
		current_energy = data["current_energy"]

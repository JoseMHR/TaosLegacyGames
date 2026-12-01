extends Node

## Constantes globales del juego
## Centraliza todos los valores numéricos y configuraciones para facilitar ajustes

# ============================================================================
# MOVIMIENTO DEL JUGADOR
# ============================================================================

## Velocidad de movimiento del jugador en m/s
const PLAYER_SPEED: float = 5.0

## Velocidad del salto
const JUMP_VELOCITY: float = 4.5

# ============================================================================
# CÁMARA
# ============================================================================

## Sensibilidad de la cámara para controles táctiles
const LOOK_SENSITIVITY_TOUCH: float = 2.0

## Sensibilidad del mouse para PC
const MOUSE_SENSITIVITY: float = 0.002

# ============================================================================
# GRAVITY GUN (SARAH)
# ============================================================================

## Distancia a la que se mantiene el objeto agarrado
const GRAVITY_GUN_HOLD_DISTANCE: float = 3.0

## Poder de agarre del Gravity Gun
const GRAVITY_GUN_GRAB_POWER: float = 10.0

## Fuerza al lanzar objetos
const GRAVITY_GUN_THROW_FORCE: float = 20.0

## Distancia máxima para detectar objetos
const GRAVITY_GUN_REACH_DISTANCE: float = 10.0

# ============================================================================
# HOOK (SARAH)
# ============================================================================

## Velocidad al ser jalado por el hook
const HOOK_PULL_SPEED: float = 20.0

## Distancia mínima para dejar de ser jalado
const HOOK_STOP_DISTANCE: float = 1.5

## Distancia máxima del hook
const HOOK_MAX_DISTANCE: float = 100.0

## Fuerza de jalar objetos con el hook
const HOOK_PULL_FORCE: float = 20.0

# ============================================================================
# HABILIDADES Y COOLDOWNS
# ============================================================================

## Cooldown general de habilidades (Force Strike)
const ABILITY_COOLDOWN: float = 1.0

## Cooldown del dash de Taos
const DASH_COOLDOWN: float = 1.0

## Fuerza del dash de Taos
const DASH_FORCE: float = 100.0

# ============================================================================
# PODERES DE TIEMPO (TAOS)
# ============================================================================

## Duración del Time Freeze
const TIME_FREEZE_DURATION: float = 5.0

## Duración del Time Slow
const TIME_SLOW_DURATION: float = 6.0

# ============================================================================
# PROYECTILES
# ============================================================================

## Fuerza de los proyectiles
const PROJECTILE_FORCE: float = 20.0

# ============================================================================
# COLORES
# ============================================================================

## Color del proyectil de tierra (Yui)
const COLOR_EARTH: Color = Color(0.6, 0.4, 0.2)

## Color de resaltado de objetos
const COLOR_HIGHLIGHT: Color = Color(0, 1, 0)

## Energía de emisión para resaltado
const HIGHLIGHT_EMISSION_ENERGY: float = 2.0

# ============================================================================
# PLATAFORMAS DE TELETRANSPORTE
# ============================================================================

const TELEPORT_DELAY: float = 0.3

# ============================================================================
# SISTEMA DE ENERGÍA
# ============================================================================

## Energía máxima del jugador
const MAX_ENERGY: float = 100.0

## Velocidad de regeneración de energía (unidades por segundo)
const ENERGY_REGEN_RATE: float = 10.0

# Costos de energía - Sarah
## Costo de energía del Gravity Gun/Freeze por segundo (Sarah Q)
const ENERGY_COST_FREEZE_PER_SEC: float = 40.0

## Costo de energía del Force Strike (Sarah F)
const ENERGY_COST_FORCE_STRIKE: float = 25.0

# Costos de energía - Taos
## Costo de energía del Time Freeze (Taos Q)
const ENERGY_COST_TIME_FREEZE: float = 50.0

## Costo de energía del Time Slow por segundo (Taos R)
const ENERGY_COST_TIME_SLOW_PER_SEC: float = 40.0

## Costo de energía del Dash (Taos F)
const ENERGY_COST_DASH: float = 30.0

# Costos de energía - Yui
## Costo de energía del Earth Projectile (Yui Q)
const ENERGY_COST_EARTH_PROJECTILE: float = 30.0

## Costo de energía del Water Force Strike (Yui R)
const ENERGY_COST_WATER_STRIKE: float = 30.0

## Costo de energía del Fire Force Strike (Yui F)
const ENERGY_COST_FIRE_STRIKE: float = 30.0

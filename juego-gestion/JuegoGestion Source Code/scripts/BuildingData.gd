extends Resource
class_name BuildingData

@export var id: String = "building"
@export var display_name: String = "Building"
@export var texture: Texture2D
@export var wood_cost: int = 10
@export var population_required: int = 1
@export_enum("Casa", "Trabajo", "Muralla") var type: String = "Casa"

# Production stats
@export_enum("None", "wood", "food", "gold", "stone", "population") var produces_resource: String = "None"
@export var production_amount: int = 0
@export var production_interval: float = 5.0

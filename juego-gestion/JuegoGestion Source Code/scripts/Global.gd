extends Node

signal resources_changed
signal message_log(text: String)

var gold: int = 0:
	set(value):
		gold = value
		resources_changed.emit()

var population: int = 0:
	set(value):
		population = value
		resources_changed.emit()

var population_used: int = 0:
	set(value):
		population_used = value
		resources_changed.emit()

var food: int = 0:
	set(value):
		food = value
		resources_changed.emit()

var stone: int = 0:
	set(value):
		stone = value
		resources_changed.emit()

var wood: int = 0:
	set(value):
		wood = value
		resources_changed.emit()

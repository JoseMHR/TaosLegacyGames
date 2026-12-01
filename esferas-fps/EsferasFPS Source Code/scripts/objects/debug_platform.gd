extends Area3D

enum PlatformType {
	HEAL,
	LEVEL_1,
	ADD_EXP,
	ADD_MONEY
}

@export var platform_type: PlatformType = PlatformType.HEAL
@export var amount: int = 1000 # For money/exp

var active_bodies = []

func _ready():
	connect("body_entered", _on_body_entered)
	connect("body_exited", _on_body_exited)

func _on_body_entered(body):
	if body in active_bodies: return
	
	if body is CharacterBody3D: # Assuming player
		active_bodies.append(body)
		match platform_type:
			PlatformType.HEAL:
				if body.has_method("heal_to_max"):
					body.heal_to_max()
					print("Player healed")
			PlatformType.LEVEL_1:
				if body.has_method("set_level"):
					body.set_level(1)
					print("Player level set to 1")
			PlatformType.ADD_EXP:
				if body.has_method("add_experience"):
					body.add_experience(amount)
					print("Added ", amount, " exp")
			PlatformType.ADD_MONEY:
				if body.has_method("add_money"):
					body.add_money(amount)
					print("Added ", amount, " money")

func _on_body_exited(body):
	if body in active_bodies:
		active_bodies.erase(body)

extends Node

#region Signals
signal character_unlocked(character_name)
signal character_locked(character_name)
signal skill_unlocked(character_name, skill_key)
signal yui_loadout_changed(slot, skill_key)
#endregion

#region State and Data
var consolidated_characters: Array[String] = []
var unlocked_characters_hub: Array[String] = [] # Characters usable in Hubs
var current_temporary_character: String = ""

# Skills (Key: CharacterName, Value: Array of SkillKeys)
var unlocked_skills: Dictionary = {
	"Sarah": [],
	"Taos": [],
	"Yui": []
}

# Yui Loadout State
# Maps Slot Key ("Q", "F") to Skill Key ("Water", "Fire", "Wind", "Earth")
var yui_loadout: Dictionary = {
	"Q": "",
	"F": ""
}
#endregion

func _ready():
	print("AbilityManager initializes")

#region Character Availability
## Grants permanent access to a character
func consolidate_character(char_name: String):
	if not char_name in consolidated_characters:
		consolidated_characters.append(char_name)
		print("Character CONSOLIDATED: ", char_name)
		character_unlocked.emit(char_name)

## Grants access in Hubs (Temple, Truth, Proofs)
func unlock_character_hub(char_name: String):
	if not char_name in unlocked_characters_hub:
		unlocked_characters_hub.append(char_name)
		print("Character UNLOCKED for Hubs: ", char_name)
		character_unlocked.emit(char_name)

## Grants temporary access (e.g. inside a specific path)
func set_temporary_character(char_name: String):
	current_temporary_character = char_name
	print("Temporary character set: ", char_name)
	character_unlocked.emit(char_name)

## Clears temporary access (e.g. returning to temple)
func clear_temporary_character():
	var old_char = current_temporary_character
	current_temporary_character = ""
	print("Temporary character cleared")
	if old_char != "":
		character_locked.emit(old_char)

func _is_in_hub() -> bool:
	var current_scene_path = get_tree().current_scene.scene_file_path
	# Identify Hubs by filename keywords
	if "temple" in current_scene_path or "templo" in current_scene_path: return true
	if "truth" in current_scene_path or "verdad" in current_scene_path: return true
	if "intelligence" in current_scene_path or "inteligencia" in current_scene_path: return true
	if "time" in current_scene_path or "tiempo" in current_scene_path: return true
	if "strength" in current_scene_path or "fuerza" in current_scene_path: return true
	return false

## Check if character is available (Either consolidated OR is the current temporary OR unlocked in Hub)
func is_character_available(char_name: String) -> bool:
	if char_name == "None": return true
	if char_name in consolidated_characters: return true
	if char_name == current_temporary_character: return true
	
	if _is_in_hub() and char_name in unlocked_characters_hub:
		return true
		
	return false

# Deprecated/Alias for compatibility
func unlock_character(char_name: String):
	set_temporary_character(char_name)

func lock_character(char_name: String):
	if current_temporary_character == char_name:
		clear_temporary_character()

func lock_all_characters():
	clear_temporary_character()

func is_character_unlocked(char_name: String) -> bool:
	return is_character_available(char_name)

func get_available_characters() -> Array[String]:
	var list: Array[String] = []
	
	if current_temporary_character != "":
		list.append(current_temporary_character)
	
	for c in consolidated_characters:
		if not c in list:
			list.append(c)
			
	if _is_in_hub():
		for c in unlocked_characters_hub:
			if not c in list:
				list.append(c)
	
	# Sort for consistent order
	var sorted: Array[String] = []
	if "Sarah" in list: sorted.append("Sarah")
	if "Taos" in list: sorted.append("Taos")
	if "Yui" in list: sorted.append("Yui")
	return sorted
#endregion

#region Skills Management
func unlock_skill(char_name: String, skill_key: String):
	if not unlocked_skills.has(char_name):
		unlocked_skills[char_name] = []
	
	if not skill_key in unlocked_skills[char_name]:
		unlocked_skills[char_name].append(skill_key)
		print("Skill unlocked: ", char_name, " - ", skill_key)
		skill_unlocked.emit(char_name, skill_key)
		
		# Auto-equip logic for Yui
		if char_name == "Yui":
			# Only auto-equip elemental skills (ignore legacy Q/R/F keys if they come through)
			if skill_key in ["Water", "Fire", "Wind", "Earth"]:
				# Try Q slot first
				if yui_loadout["Q"] == "":
					set_yui_loadout("Q", skill_key)
				# Try F slot second
				elif yui_loadout["F"] == "":
					set_yui_loadout("F", skill_key)

func is_skill_unlocked(char_name: String, skill_key: String) -> bool:
	if not unlocked_skills.has(char_name):
		return false
	return skill_key in unlocked_skills[char_name]
#endregion

#region Yui Loadout Logic
func set_yui_loadout(slot: String, skill_key: String):
	if slot in ["Q", "F"]:
		yui_loadout[slot] = skill_key
		yui_loadout_changed.emit(slot, skill_key)
		print("Yui Loadout Updated: Slot ", slot, " -> ", skill_key)

func get_yui_equipped_skill(slot: String) -> String:
	return yui_loadout.get(slot, "")

func get_yui_combo_skill() -> String:
	var q = yui_loadout.get("Q", "")
	var f = yui_loadout.get("F", "")
	
	if q == "" or f == "":
		return ""
		
	# Sort to ensure order independence (e.g. [Fire, Water] vs [Water, Fire])
	var elements = [q, f]
	elements.sort() # Alphabetical sort
	
	var combo_key = elements[0] + "+" + elements[1]
	
	match combo_key:
		"Fire+Water": return "Smoke"
		"Earth+Fire": return "Meteor"
		"Fire+Wind": return "FireTornado"
		"Earth+Wind": return "Lightning"
		"Water+Wind": return "Ice"
		"Earth+Water": return "Plant"
		_:
			if q == f: return q + " Mastery"
			return ""
#endregion

#region System Functions (Save, Load, Reset)
func reset_all():
	consolidated_characters.clear()
	unlocked_characters_hub.clear()
	current_temporary_character = ""
	unlocked_skills = {
		"Sarah": [],
		"Taos": [],
		"Yui": []
	}
	yui_loadout = {"Q": "", "F": ""}

func get_save_data() -> Dictionary:
	return {
		"consolidated_characters": consolidated_characters,
		"unlocked_characters_hub": unlocked_characters_hub,
		"unlocked_skills": unlocked_skills,
		"current_temporary_character": current_temporary_character,
		"yui_loadout": yui_loadout
	}

func load_save_data(data: Dictionary):
	if data.has("consolidated_characters"):
		consolidated_characters.assign(data["consolidated_characters"])
	if data.has("unlocked_characters_hub"):
		unlocked_characters_hub.assign(data["unlocked_characters_hub"])
	if data.has("unlocked_skills"):
		unlocked_skills = data["unlocked_skills"]
	if data.has("current_temporary_character"):
		current_temporary_character = data["current_temporary_character"]
	if data.has("yui_loadout"):
		yui_loadout = data["yui_loadout"]

func check_test_mode():
	var current_scene = get_tree().current_scene
	if not current_scene: return
	
	var path = current_scene.scene_file_path
	var filename = path.get_file()
	
	# Check for "demos" folder or "test_" prefix
	if "demos/" in path or filename.begins_with("test_"):
		print("Test/Demo Mode detected: Unlocking God Mode")
		unlock_all_content()

func unlock_all_content():
	# Unlock Characters
	for char_name in ["Sarah", "Taos", "Yui"]:
		consolidate_character(char_name)
		
	# Unlock Skills
	unlock_skill("Sarah", "Q")
	unlock_skill("Sarah", "E")
	unlock_skill("Sarah", "R")
	unlock_skill("Sarah", "F")
	
	unlock_skill("Taos", "Q")
	unlock_skill("Taos", "E")
	unlock_skill("Taos", "R")
	unlock_skill("Taos", "F")
	
	# Yui Elements
	unlock_skill("Yui", "Water")
	unlock_skill("Yui", "Fire")
	unlock_skill("Yui", "Wind")
	unlock_skill("Yui", "Earth")
	
	# Also maintain legacy keys if needed for safety
	unlock_skill("Yui", "Q")
	unlock_skill("Yui", "R")
	unlock_skill("Yui", "F")
#endregion

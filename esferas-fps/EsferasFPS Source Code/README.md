# Pocket Godot - Project Template

Starter Kit for mobile game development using Godot.

## Project Structure

- `assets/`: Textures, models, fonts, and icons.
- `scenes/`:
	- `demos/`: Test rooms and main gameplay scenes.
	- `menus/`: UI screens (Main Menu, Pause Menu).
	- `objects/`: Prefabs for game entities (projectiles, hazards, interactables).
	- `ui/`: HUD and interface elements.
- `scripts/`:
	- `core/`: Global constants and managers (`GameConstants`, `EnergyManager`).
	- `players/`: Player controller logic (`FirstPersonPlayer`).
	- `objects/`: Scripts for game entities.
	- `menus/`: Logic for UI screens.
	- `ui/`: Logic for HUD elements.

## Key Scripts

### FirstPersonPlayer (`scripts/players/first_person_player.gd`)
The main controller script. It handles:
- **Movement**: WASD/Joystick, Jumping, Gravity.
- **Abilities**: Q, E, R, F skills for all characters.
- **Interaction**: Raycasting to interact with objects.
- **Character Switching**: Logic to swap between Sarah, Taos, and Yui.

The script is organized into regions (`#region`) for easier navigation in the Godot Editor.

### GameConstants (`scripts/core/game_constants.gd`)
Central configuration file. Modify this to tweak:
- Movement speeds and jump heights.
- Energy costs and regeneration rates.
- Ability durations and cooldowns.

## Characters & Abilities

### Sarah (Default)
- **Q (Gravity Gun)**: Pick up and throw objects. Consumes energy over time.
- **E (Hook)**: Grapple to walls or pull objects.
- **R (Hook)**: Same as E (currently).
- **F (Force Strike)**: Push enemies/objects away.
- **Passive**: Double Jump.

### Taos (Speed)
- **Q (Time Freeze)**: Freezes time for 5 seconds.
- **E (Interact)**: Standard interaction.
- **R (Time Slow)**: Slows time while active. Toggleable. Consumes energy.
- **F (Dash)**: Burst of speed. Preserves momentum.
- **Passive**: 1.5x Speed and Jump Height.

### Yui (Elementalist)
- **Q (Earth)**: Shoots an earth projectile.
- **E (Interact)**: Standard interaction.
- **R (Water)**: Shoots a water projectile.
- **F (Fire)**: Shoots a fire projectile.

## Test Rooms

- `scenes/demos/test_interactions_demo.tscn`: Main testing hub.
- `scenes/demos/test_others_demo.tscn` (Test Room 3): Contains hazards (Lava, Spikes) and Water.

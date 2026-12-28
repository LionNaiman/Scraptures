class_name ScraptureRuntime
extends Resource

signal health_changed
signal energy_changed


var definition: ScraptureDefinition
var current_health: int = 0:
	set(value):
		if current_health != value:
			current_health = value
			health_changed.emit()
# Only spent in battle; Battle refills it when a fight starts.
var current_energy: int = 0:
	set(value):
		value = clampi(value, 0, get_max_energy())
		if current_energy != value:
			current_energy = value
			energy_changed.emit()
var equipped_modules: Array[ModuleDefinition] = [] #this is the array that will be used to store the equipped modules

func initialize(scrapture_definition: ScraptureDefinition) -> void:
	definition = scrapture_definition
	current_health = definition.base_max_health #this is the command that will be sent to the current health variable
	current_energy = get_max_energy()

func equip_module(module: ModuleDefinition) -> bool:
	if not can_equip_module(module):
		return false

	equipped_modules.append(module)
	emit_changed()
	return true


func get_used_capacity() -> int:
	var total: int = 0

	for module: ModuleDefinition in equipped_modules:
		total += module.capacity_cost

	return total

func get_remaining_capacity() -> int:
	return definition.attachment_capacity - get_used_capacity() #this is the command that will be sent to the remaining capacity function

func can_equip_module(module: ModuleDefinition) -> bool:
	if equipped_modules.has(module): # only one of each module per Scrapture
		return false

	return module.capacity_cost <= get_remaining_capacity() #this is the command that will be sent to the can equip module function

func unequip_module(module: ModuleDefinition) -> bool: #this is the function that will be called to unequip a module
	if not equipped_modules.has(module):
		return false

	equipped_modules.erase(module)
	current_health = min(current_health, get_final_max_health()) #this is the command that will be sent to the current health variable
	current_energy = mini(current_energy, get_max_energy())
	emit_changed()
	return true 

func get_final_speed() -> int: #this is the function that will be called to get the final speed
	var final_speed: int = definition.base_speed

	for module: ModuleDefinition in equipped_modules:
		final_speed += module.speed_bonus

	return final_speed - get_weight_penalty()

func get_total_weight() -> int:
	var total: int = 0

	for module: ModuleDefinition in equipped_modules:
		total += module.weight

	return total

func get_weight_penalty() -> int: # Speed lost to weight above the carry limit
	return maxi(0, get_total_weight() - definition.carry_limit)

func get_final_max_health() -> int:
	var final_max_health: int = definition.base_max_health

	for module: ModuleDefinition in equipped_modules:
		final_max_health += module.max_health_bonus

	return final_max_health 

func get_max_energy() -> int:
	var max_energy: int = definition.base_energy

	for module: ModuleDefinition in equipped_modules:
		max_energy += module.power

	return maxi(1, max_energy)

func take_damage(amount: int) -> void: #lose health during battle function 
	if amount <= 0:
		return

	current_health = max(current_health - amount, 0)

func is_defeated() -> bool:
	return current_health <= 0

func get_granted_moves() -> Array[MoveDefinition]:
	var moves: Array[MoveDefinition] = []

	for module: ModuleDefinition in equipped_modules:
		if module.granted_move != null:
			moves.append(module.granted_move)

	return moves

class_name Battle
extends Node
signal battle_ended
signal battle_won(enemy: ScraptureRuntime)
signal recovery_requested
signal scrapture_captured(scrapture: ScraptureRuntime)
signal module_salvaged(module: ModuleDefinition)

enum BattleState {
	INACTIVE,
	WAITING_FOR_PLAYER_ACTION,
	RESOLVING,
	CHOOSING_REWARD,
	ENDED,
	DEFEATED,
	AWAITING_CONTINUE
}

enum BattleAction { 
	BASIC_ATTACK,
	GUARD,
	GRANTED_MOVE
}

const BASIC_ATTACK_DAMAGE: int = 4
const HEAVY_ATTACK_DAMAGE: int = 6
const GUARD_BLOCK_RATIO: float = 0.5
const BASIC_ATTACK_ENERGY_COST: int = 1
const GUARD_ENERGY_RESTORE: int = 2
const CAPTURED_HEALTH_RATIO: float = 0.25

var current_state: BattleState = BattleState.INACTIVE
var player_scrapture: ScraptureRuntime
var enemy_scrapture: ScraptureRuntime
var enemy_turn: int = 0
# What happened this round, in order. BattlePresenter plays it back.
var round_events: Array[Dictionary] = []
var round_move: MoveDefinition
var round_enemy_action: ScraptureDefinition.EnemyAction
var told_length: int = 0
var _is_presenting: bool = false
@onready var presenter: BattlePresenter = $BattleUI/BattleScreen/Presenter
@onready var player_energy_bar: ProgressBar = $BattleUI/BattleScreen/PlayerInfo/PlayerInfoBox/PlayerEnergyBar
@onready var player_health_label: Label = (
	$BattleUI/BattleScreen/PlayerInfo/PlayerInfoBox/PlayerHealthLabel
)

@onready var player_energy_label: Label = (
	$BattleUI/BattleScreen/PlayerInfo/PlayerInfoBox/PlayerEnergyLabel
)

@onready var enemy_health_label: Label = (
	$BattleUI/BattleScreen/EnemyInfo/EnemyInfoBox/EnemyHealthLabel
)
@onready var enemy_battle_sprite: AnimatedSprite2D = (
	$BattleUI/BattleScreen/EnemyBattleSprite
)
@onready var player_battle_sprite: AnimatedSprite2D = (
	$BattleUI/BattleScreen/PlayerBattleSprite
)
@onready var result_label: Label = (
	$BattleUI/BattleScreen/ResultLabel
)
@onready var battle_ui: CanvasLayer = $BattleUI # UI layer for the battle UI 
@onready var recover_button: Button = $BattleUI/BattleScreen/RecoverButton
@onready var continue_button: Button = $BattleUI/BattleScreen/ContinueButton
@onready var reward_menu: VBoxContainer = $BattleUI/BattleScreen/RewardMenu
@onready var capture_button: Button = $BattleUI/BattleScreen/RewardMenu/CaptureButton
@onready var salvage_button: Button = $BattleUI/BattleScreen/RewardMenu/SalvageButton
var module_move_buttons: Array[Button] = []

@onready var action_menu: VBoxContainer = (
	$BattleUI/BattleScreen/ActionMenu
)
@onready var basic_attack_button: Button = $BattleUI/BattleScreen/ActionMenu/BasicAttackButton
@onready var guard_button: Button = $BattleUI/BattleScreen/ActionMenu/GuardButton
@onready var player_health_bar: ProgressBar = (
	$BattleUI/BattleScreen/PlayerInfo/PlayerInfoBox/PlayerHealthBar
)

@onready var enemy_health_bar: ProgressBar = (
	$BattleUI/BattleScreen/EnemyInfo/EnemyInfoBox/EnemyHealthBar
)




func _ready() -> void:  #godot calls this func auto once battle.tcn enters the scene tree
	battle_ui.visible = false
	basic_attack_button.text = _get_action_text("Basic Attack", BASIC_ATTACK_ENERGY_COST)
	battle_ended.connect(_disconnect_combatants)


func _disconnect_combatants() -> void:
	player_scrapture.changed.disconnect(update_module_move_buttons)
	player_scrapture.energy_changed.disconnect(update_energy_display)
	for member: ScraptureRuntime in [player_scrapture, enemy_scrapture]:
		member.changed.disconnect(update_health_display)
		member.health_changed.disconnect(update_health_display)




func initialize(
	player: ScraptureRuntime,
	enemy: ScraptureRuntime
) -> void:
	player_scrapture = player
	player_scrapture.changed.connect(update_module_move_buttons)
	player_scrapture.current_energy = player_scrapture.get_max_energy()
	player_scrapture.energy_changed.connect(update_energy_display)
	enemy_scrapture = enemy
	enemy_turn = 0
	for member: ScraptureRuntime in [player, enemy]:
		member.changed.connect(update_health_display)
		member.health_changed.connect(update_health_display)
	presenter.reset()
	_set_battle_sprite(player_battle_sprite, player.definition, "back", "front")
	_set_battle_sprite(enemy_battle_sprite, enemy.definition, "front", "back")
	
	update_module_move_buttons()
	battle_ui.visible = true
	current_state = BattleState.WAITING_FOR_PLAYER_ACTION
	result_label.text = ""

	print(
		"Battle: ",
		player_scrapture.definition.display_name,
		" vs ",
		enemy_scrapture.definition.display_name
	)

	print("Waiting for player action.")
	var granted_moves: Array[MoveDefinition] = player_scrapture.get_granted_moves()

	for move: MoveDefinition in granted_moves:
		print("Granted move: ", move.display_name)
	update_health_display()
	result_label.text = ""
	_show_enemy_intent()
	_refresh_controls()
	if BattlePresenter.animated:
		_start_presenting()
		await presenter.play_intro(enemy_scrapture.definition.display_name)
		_stop_presenting()



# The player's Scrapture is seen from the back and the enemy from the front.
# If a creature has only the other view, that one is mirrored so it still faces its opponent.
func _set_battle_sprite(
	sprite: AnimatedSprite2D,
	definition: ScraptureDefinition,
	view: String,
	other_view: String
) -> void:
	var frames := definition.battle_sprite_frames
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE * definition.battle_sprite_scale
	sprite.modulate = definition.sprite_tint
	sprite.self_modulate = Color.WHITE
	sprite.flip_h = false
	if frames == null:
		return
	if frames.has_animation(view + "_idle"):
		sprite.play(view + "_idle")
	elif frames.has_animation(other_view + "_idle"):
		sprite.flip_h = true
		sprite.play(other_view + "_idle")


func is_active() -> bool:
	return (
		current_state != BattleState.INACTIVE
		and current_state != BattleState.ENDED
	)



# True while the last action is still being shown. The rules have already moved on.
func is_presenting() -> bool:
	return _is_presenting


func _start_presenting() -> void:
	_is_presenting = true
	_refresh_controls()


func _stop_presenting() -> void:
	_is_presenting = false
	update_health_display()
	_refresh_controls()


# Shows only what the player can do now.
func _refresh_controls() -> void:
	var can_choose := not _is_presenting
	action_menu.visible = current_state in [BattleState.WAITING_FOR_PLAYER_ACTION, BattleState.RESOLVING] or _is_presenting
	action_menu.modulate.a = 1.0 if can_choose else 0.45
	reward_menu.visible = can_choose and current_state == BattleState.CHOOSING_REWARD
	continue_button.visible = can_choose and current_state == BattleState.AWAITING_CONTINUE
	recover_button.visible = can_choose and current_state == BattleState.DEFEATED
	update_energy_display()
	for button: Button in [capture_button, continue_button, recover_button]:
		if button.is_visible_in_tree():
			button.grab_focus()
	presenter.set_threat(
		can_choose
		and current_state == BattleState.WAITING_FOR_PLAYER_ACTION
		and choose_enemy_action() == ScraptureDefinition.EnemyAction.HEAVY_ATTACK
	)


func _record(kind: String, by_player: bool, details: Dictionary = {}) -> void:
	var event := {
		"kind": kind,
		"by_player": by_player,
		"move": round_move if by_player else null,
		"text": result_label.text.substr(told_length).strip_edges(),
	}
	told_length = result_label.text.length()
	event.merge(details)
	round_events.append(event)


func choose_enemy_action() -> ScraptureDefinition.EnemyAction:
	var pattern := enemy_scrapture.definition.enemy_pattern
	if pattern.is_empty():
		return ScraptureDefinition.EnemyAction.ATTACK
	return pattern[enemy_turn % pattern.size()]


func get_enemy_damage(action: ScraptureDefinition.EnemyAction) -> int:
	if action == ScraptureDefinition.EnemyAction.HEAVY_ATTACK:
		return HEAVY_ATTACK_DAMAGE
	return BASIC_ATTACK_DAMAGE


# Heavy hits are announced one turn ahead so the player can respond.
func _show_enemy_intent() -> void:
	if choose_enemy_action() != ScraptureDefinition.EnemyAction.HEAVY_ATTACK:
		return
	if not result_label.text.is_empty():
		result_label.text += "\n"
	result_label.text += "%s is winding up a heavy hit!" % enemy_scrapture.definition.display_name


func get_first_scrapture() -> ScraptureRuntime: # trun order function which decides who gets the first move
	if player_scrapture.get_final_speed() >= enemy_scrapture.get_final_speed():
		return player_scrapture

	return enemy_scrapture



func perform_basic_attack(
	attacker: ScraptureRuntime,
	defender: ScraptureRuntime,
	damage: int = BASIC_ATTACK_DAMAGE
) -> void:
	if current_state != BattleState.RESOLVING:
		return

	var previous_health := defender.current_health
	defender.take_damage(damage)

	if not result_label.text.is_empty():
		result_label.text += "\n"

	result_label.text += (
		("Your " if attacker == player_scrapture else "Wild ")
		+ attacker.definition.display_name
		+ " dealt "
		+ str(previous_health - defender.current_health)
		+ " damage to "
		+ defender.definition.display_name
		+ "."
	)

	print(
		attacker.definition.display_name,
		" attacks ",
		defender.definition.display_name,
		" for ",
		damage,
		" damage."
	)

	print(
		defender.definition.display_name,
		" HP: ",
		defender.current_health
	)

	_record("attack", attacker == player_scrapture, {
		"damage": previous_health - defender.current_health,
		"health_after": defender.current_health,
		"health_text": _get_health_text(defender),
		"is_heavy": attacker == enemy_scrapture and round_enemy_action == ScraptureDefinition.EnemyAction.HEAVY_ATTACK,
		"is_defeated": defender.is_defeated(),
	})

	if defender.is_defeated():
		print(
			defender.definition.display_name,
			" was defeated."
		)
		end_battle(defender)

func get_energy_cost(action: BattleAction, move: MoveDefinition = null) -> int:
	if move != null:
		return move.energy_cost
	return BASIC_ATTACK_ENERGY_COST if action == BattleAction.BASIC_ATTACK else 0


func get_guarded_damage(damage: int, block_ratio: float = GUARD_BLOCK_RATIO) -> int:
	return maxi(1, int(damage * (1.0 - block_ratio)))




func end_battle(defeated_scrapture: ScraptureRuntime) -> void:
	if current_state != BattleState.RESOLVING:
		return
	var player_won := defeated_scrapture == enemy_scrapture
	if player_won:
		battle_won.emit(enemy_scrapture)
		result_label.text += "\nVictory! %s was defeated." % enemy_scrapture.definition.display_name
		if enemy_scrapture.definition.salvage_module != null:
			_show_reward_choice()
		else:
			_show_completed_result(result_label.text)
	else:
		current_state = BattleState.DEFEATED
		result_label.text += "\nDefeat! Your party can recover at the starting point."
		_refresh_controls()


func _show_reward_choice() -> void:
	current_state = BattleState.CHOOSING_REWARD
	capture_button.text = "Capture %s" % enemy_scrapture.definition.display_name
	salvage_button.text = "Salvage: %s" % enemy_scrapture.definition.salvage_module.display_name
	_refresh_controls()


# The state check lets only the first choice count.
func choose_capture() -> void:
	if _is_presenting or current_state != BattleState.CHOOSING_REWARD:
		return
	enemy_scrapture.current_health = ceili(
		enemy_scrapture.get_final_max_health() * CAPTURED_HEALTH_RATIO
	)
	_show_completed_result("Captured %s! It joined your party with %d Health." % [
		enemy_scrapture.definition.display_name, enemy_scrapture.current_health])
	scrapture_captured.emit(enemy_scrapture)
	if BattlePresenter.animated:
		_start_presenting()
		await presenter.play_capture(result_label.text)
		_stop_presenting()


func choose_salvage() -> void:
	if _is_presenting or current_state != BattleState.CHOOSING_REWARD:
		return
	var module := enemy_scrapture.definition.salvage_module
	_show_completed_result("Salvaged %s! %s added to your inventory." % [
		enemy_scrapture.definition.display_name, module.display_name])
	module_salvaged.emit(module)
	if BattlePresenter.animated:
		_start_presenting()
		await presenter.play_salvage(result_label.text, module.display_name)
		_stop_presenting()


func _show_completed_result(message: String) -> void:
	current_state = BattleState.AWAITING_CONTINUE
	result_label.text = message
	_refresh_controls()


func acknowledge_result() -> void:
	if _is_presenting or current_state != BattleState.AWAITING_CONTINUE:
		return
	current_state = BattleState.ENDED
	battle_ui.visible = false
	battle_ended.emit()


func _on_recover_button_pressed() -> void:
	if _is_presenting or current_state != BattleState.DEFEATED:
		return
	recovery_requested.emit()
	current_state = BattleState.ENDED
	battle_ui.visible = false
	battle_ended.emit()

func perform_basic_attack_round() -> void:
	perform_round(BattleAction.BASIC_ATTACK)


func perform_guard_round() -> void:
	perform_round(BattleAction.GUARD)



func perform_round(
	player_action: BattleAction,
	selected_move: MoveDefinition = null
) -> void:
	if _is_presenting or current_state != BattleState.WAITING_FOR_PLAYER_ACTION:
		return

	if (
		player_action == BattleAction.GRANTED_MOVE
		and selected_move == null
	):
		return

	var energy_cost := get_energy_cost(player_action, selected_move)
	if energy_cost > player_scrapture.current_energy:
		result_label.text = "Not enough Energy for %s." % (
			selected_move.display_name if selected_move != null else "Basic Attack"
		)
		_show_enemy_intent()
		return

	result_label.text = ""
	round_events.clear()
	round_move = selected_move
	told_length = 0
	if BattlePresenter.animated:
		_start_presenting()
	current_state = BattleState.RESOLVING

	var energy_before := player_scrapture.current_energy
	player_scrapture.current_energy -= energy_cost
	if player_action == BattleAction.GUARD:
		player_scrapture.current_energy += GUARD_ENERGY_RESTORE
	var energy_restored := player_scrapture.current_energy - energy_before

	var enemy_action := choose_enemy_action()
	round_enemy_action = enemy_action
	var enemy_damage := get_enemy_damage(enemy_action)
	enemy_turn += 1


	# Player Guard / Brace message
	if player_action == BattleAction.GUARD:
		if selected_move != null:
			print(
				player_scrapture.definition.display_name,
				" uses ",
				selected_move.display_name,
				" and guards."
			)

			result_label.text += (
				player_scrapture.definition.display_name
				+ " uses "
				+ selected_move.display_name
				+ " and guards."
			)
		else:
			print(
				player_scrapture.definition.display_name,
				" guards."
			)

			result_label.text += (
				player_scrapture.definition.display_name
				+ " guards."
			)

		if energy_restored > 0:
			result_label.text += " +%d Energy." % energy_restored
		_record("guard", true)


	# Enemy Guard message
	if enemy_action == ScraptureDefinition.EnemyAction.GUARD:
		print(
			enemy_scrapture.definition.display_name,
			" guards."
		)

		if not result_label.text.is_empty():
			result_label.text += "\n"

		result_label.text += (
			enemy_scrapture.definition.display_name
			+ " guards."
		)
		_record("guard", false)


	# Basic Attack vs Basic Attack
	if (
		player_action == BattleAction.BASIC_ATTACK
		and enemy_action != ScraptureDefinition.EnemyAction.GUARD
	):
		var first_scrapture: ScraptureRuntime = get_first_scrapture()

		if first_scrapture == player_scrapture:
			perform_basic_attack(
				player_scrapture,
				enemy_scrapture
			)

			if current_state == BattleState.RESOLVING:
				perform_basic_attack(
					enemy_scrapture,
					player_scrapture,
					enemy_damage
				)

		else:
			perform_basic_attack(
				enemy_scrapture,
				player_scrapture,
				enemy_damage
			)

			if current_state == BattleState.RESOLVING:
				perform_basic_attack(
					player_scrapture,
					enemy_scrapture
				)


	# Basic Attack vs Enemy Guard
	elif (
		player_action == BattleAction.BASIC_ATTACK
		and enemy_action == ScraptureDefinition.EnemyAction.GUARD
	):
		perform_basic_attack(
			player_scrapture,
			enemy_scrapture,
			get_guarded_damage(BASIC_ATTACK_DAMAGE)
		)


	# Player Guard vs Enemy Basic Attack
	elif (
		player_action == BattleAction.GUARD
		and enemy_action != ScraptureDefinition.EnemyAction.GUARD
	):
		var block_ratio := selected_move.block_ratio if selected_move != null else GUARD_BLOCK_RATIO
		perform_basic_attack(
			enemy_scrapture,
			player_scrapture,
			get_guarded_damage(enemy_damage, block_ratio)
		)


	# Module Move vs Enemy Guard
	elif (
		player_action == BattleAction.GRANTED_MOVE
		and enemy_action == ScraptureDefinition.EnemyAction.GUARD
	):
		print(
			player_scrapture.definition.display_name,
			" uses ",
			selected_move.display_name,
			"."
		)

		if not result_label.text.is_empty():
			result_label.text += "\n"

		result_label.text += (
			player_scrapture.definition.display_name
			+ " uses "
			+ selected_move.display_name
			+ "."
		)

		perform_basic_attack(
			player_scrapture,
			enemy_scrapture,
			get_guarded_damage(selected_move.damage)
		)


	# Module Move vs Enemy Basic Attack
	elif (
		player_action == BattleAction.GRANTED_MOVE
		and enemy_action != ScraptureDefinition.EnemyAction.GUARD
	):
		var first_scrapture: ScraptureRuntime = get_first_scrapture()

		if first_scrapture == player_scrapture:
			print(
				player_scrapture.definition.display_name,
				" uses ",
				selected_move.display_name,
				"."
			)

			if not result_label.text.is_empty():
				result_label.text += "\n"

			result_label.text += (
				player_scrapture.definition.display_name
				+ " uses "
				+ selected_move.display_name
				+ "."
			)

			perform_basic_attack(
				player_scrapture,
				enemy_scrapture,
				selected_move.damage
			)

			if current_state == BattleState.RESOLVING:
				perform_basic_attack(
					enemy_scrapture,
					player_scrapture,
					enemy_damage
				)

		else:
			perform_basic_attack(
				enemy_scrapture,
				player_scrapture,
				enemy_damage
			)

			if current_state == BattleState.RESOLVING:
				print(
					player_scrapture.definition.display_name,
					" uses ",
					selected_move.display_name,
					"."
				)

				if not result_label.text.is_empty():
					result_label.text += "\n"

				result_label.text += (
					player_scrapture.definition.display_name
					+ " uses "
					+ selected_move.display_name
					+ "."
				)

				perform_basic_attack(
					player_scrapture,
					enemy_scrapture,
					selected_move.damage
				)


	if current_state == BattleState.RESOLVING:
		current_state = BattleState.WAITING_FOR_PLAYER_ACTION
		_show_enemy_intent()

	if _is_presenting:
		await presenter.play_round(round_events)
		_stop_presenting()
	else:
		_refresh_controls()


func perform_granted_move_round(
	move: MoveDefinition = null
) -> void:
	if _is_presenting or current_state != BattleState.WAITING_FOR_PLAYER_ACTION:
		return

	var granted_moves: Array[MoveDefinition] = (
		player_scrapture.get_granted_moves()
	)

	if granted_moves.is_empty():
		print("No module-granted move available.")
		return

	var selected_move: MoveDefinition = move

	if selected_move == null:
		selected_move = granted_moves[0]

	if not granted_moves.has(selected_move):
		print("Move is not currently available.")
		return

	if selected_move.move_kind == MoveDefinition.MoveKind.GUARD:
		print(
			player_scrapture.definition.display_name,
			" uses ",
			selected_move.display_name,
			"."
		)

		perform_round(
		BattleAction.GUARD,
		selected_move
	)
		return

	perform_round(
		BattleAction.GRANTED_MOVE,
		selected_move
	)

func perform_granted_move_at_index(index: int) -> void:
	if _is_presenting or current_state != BattleState.WAITING_FOR_PLAYER_ACTION:
		return

	var granted_moves: Array[MoveDefinition] = (
		player_scrapture.get_granted_moves()
	)

	if index < 0 or index >= granted_moves.size():
		print("No granted move at index: ", index)
		return

	var selected_move: MoveDefinition = granted_moves[index]

	perform_granted_move_round(selected_move)


#----------------------------- UI ---------------------------

func update_health_display() -> void:
	if _is_presenting:
		return # The presenter moves the bars when each hit lands.
	player_health_label.text = _get_health_text(player_scrapture)
	enemy_health_label.text = _get_health_text(enemy_scrapture)
	player_health_bar.max_value = player_scrapture.get_final_max_health()
	enemy_health_bar.max_value = enemy_scrapture.get_final_max_health()
	BattlePresenter.set_bar(player_health_bar, player_scrapture.current_health)
	BattlePresenter.set_bar(enemy_health_bar, enemy_scrapture.current_health)


func _get_health_text(member: ScraptureRuntime) -> String:
	return "%s HP: %d / %d" % [
		member.definition.display_name, member.current_health, member.get_final_max_health()]


func update_module_move_buttons() -> void:
	for button in module_move_buttons:
		action_menu.remove_child(button)
		button.queue_free()
	module_move_buttons.clear()

	for move in player_scrapture.get_granted_moves():
		var button := Button.new()
		button.name = "ModuleMove%dButton" % (module_move_buttons.size() + 1)
		button.text = _get_action_text(move.display_name, move.energy_cost)
		button.pressed.connect(perform_granted_move_round.bind(move))
		action_menu.add_child(button)
		module_move_buttons.append(button)
	update_energy_display()


func _get_action_text(action_name: String, energy_cost: int) -> String:
	return "%s (%d)" % [action_name, energy_cost] if energy_cost > 0 else action_name


# Shows current Energy and disables the attacks it cannot pay for.
func update_energy_display() -> void:
	var energy := player_scrapture.current_energy
	player_energy_bar.max_value = player_scrapture.get_max_energy()
	player_energy_bar.value = energy
	player_energy_label.text = "Energy: %d / %d" % [energy, player_scrapture.get_max_energy()]
	guard_button.disabled = _is_presenting
	basic_attack_button.disabled = _is_presenting or energy < BASIC_ATTACK_ENERGY_COST
	var moves := player_scrapture.get_granted_moves()
	for i in module_move_buttons.size():
		# Unequipping changes Energy just before the buttons are rebuilt.
		if i < moves.size():
			module_move_buttons[i].disabled = _is_presenting or energy < moves[i].energy_cost

func _on_basic_attack_button_pressed() -> void:
	perform_basic_attack_round()


func _on_guard_button_pressed() -> void:
	perform_guard_round()

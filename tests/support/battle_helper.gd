extends RefCounted
# Shortcuts for tests that only need a battle to end.


static func win(battle: Battle) -> void:
	battle.current_state = Battle.BattleState.RESOLVING
	battle.enemy_scrapture.current_health = 0
	battle.end_battle(battle.enemy_scrapture)


static func capture(battle: Battle) -> void:
	win(battle)
	battle.choose_capture()
	battle.acknowledge_result()

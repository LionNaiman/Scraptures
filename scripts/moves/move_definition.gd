class_name MoveDefinition
extends Resource
enum MoveKind {
	DAMAGE,
	GUARD
}

# How the move looks in battle.
enum Effect {
	STRIKE,
	RAM,
	ARC
}

@export var display_name: String = ""
@export var damage: int = 0
@export var move_kind: MoveKind = MoveKind.DAMAGE
@export var energy_cost: int = 1
@export var effect: Effect = Effect.STRIKE

# Share of incoming damage a GUARD move stops: 0.5 blocks half, 0.75 blocks three quarters.
@export_range(0.0, 1.0, 0.05) var block_ratio: float = 0.5

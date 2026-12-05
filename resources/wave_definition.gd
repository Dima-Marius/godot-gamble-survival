class_name WaveDefinition
extends Resource

@export var enemies: Array[EnemyArchetype]
@export_range(0.1, 10.0) var spawn_interval: float = 1.4
@export_range(0, 10000) var gold_bonus: int = 15

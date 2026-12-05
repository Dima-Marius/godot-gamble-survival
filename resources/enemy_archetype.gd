class_name EnemyArchetype
extends Resource

@export var display_name: String
@export_range(1, 10000) var max_health: int = 65
@export_range(0.1, 20.0) var move_speed: float = 2.4
@export_range(1, 1000) var attack_damage: int = 9
@export_range(0.1, 10.0) var attack_interval: float = 1.2
@export_range(0, 1000) var gold_reward: int = 6
@export_range(0.1, 1.0) var body_radius: float = 0.42
@export_range(0.2, 3.0) var body_height: float = 1.4
@export var body_color: Color = Color("#c8463e")
@export var attack_profile := "melee"
@export var attack_reach := 2.4

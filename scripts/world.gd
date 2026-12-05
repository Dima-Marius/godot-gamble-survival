extends Node3D

@export var hero_speed: float = 5.0
@export var enemy_speed: float = 2.0
@export var enemy_stop_distance: float = 1.9

# A one-unit margin inside the 60 x 60 ground plane.
const MOVE_LIMIT := 29.0

@onready var camera: Camera3D = $Camera
@onready var hero: MeshInstance3D = $Hero
@onready var base: MeshInstance3D = $Base
@onready var enemy: MeshInstance3D = $Enemy
@onready var hero_destination: Vector3 = hero.position


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var hit: Variant = Plane(Vector3.UP, 0).intersects_ray(
			camera.project_ray_origin(event.position),
			camera.project_ray_normal(event.position)
		)
		if hit is Vector3:
			hero_destination = Vector3(
				clampf(hit.x, -MOVE_LIMIT, MOVE_LIMIT),
				hero.position.y,
				clampf(hit.z, -MOVE_LIMIT, MOVE_LIMIT)
			)


func _physics_process(delta: float) -> void:
	hero.position = hero.position.move_toward(hero_destination, hero_speed * delta)

	var destination := Vector3(base.position.x, enemy.position.y, base.position.z)
	if enemy.position.distance_to(destination) > enemy_stop_distance:
		enemy.position = enemy.position.move_toward(destination, enemy_speed * delta)

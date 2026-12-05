
extends Node3D

var camera: Camera3D
var hero: MeshInstance3D
var enemy: MeshInstance3D

var target_position := Vector3.ZERO
var base_position := Vector3(-5, 0, -5)

var move_speed := 5.0
var enemy_speed := 2.0
var camera_speed := 15.0


func _ready():
	create_ground()
	create_lighting()
	create_camera()
	create_hero()
	create_base()
	create_enemy()


func create_ground():
	var ground = MeshInstance3D.new()
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(60, 60)
	ground.mesh = mesh

	var material = StandardMaterial3D.new()
	material.albedo_color = Color("#526b42")
	ground.material_override = material

	add_child(ground)


func create_lighting():
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -35, 0)
	light.light_energy = 1.2
	light.shadow_enabled = true
	add_child(light)

	var world_environment = WorldEnvironment.new()
	var environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#29352d")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.4
	world_environment.environment = environment
	add_child(world_environment)


func create_camera():
	camera = Camera3D.new()
	add_child(camera)

	camera.position = Vector3(18, 24, 18)
	camera.look_at(Vector3.ZERO)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 22
	camera.make_current()


func create_hero():
	hero = MeshInstance3D.new()

	var mesh = CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.8
	hero.mesh = mesh

	var material = StandardMaterial3D.new()
	material.albedo_color = Color("#4287f5")
	hero.material_override = material

	add_child(hero)
	hero.position = Vector3(0, 0.9, 0)
	target_position = hero.position


func create_base():
	var base = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = Vector3(3, 3, 3)
	base.mesh = mesh

	var material = StandardMaterial3D.new()
	material.albedo_color = Color("#d4af37")
	base.material_override = material

	add_child(base)
	base.position = base_position + Vector3(0, 1.5, 0)


func create_enemy():
	enemy = MeshInstance3D.new()

	var mesh = CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.4
	enemy.mesh = mesh

	var material = StandardMaterial3D.new()
	material.albedo_color = Color("#c0392b")
	enemy.material_override = material

	add_child(enemy)
	enemy.position = Vector3(12, 0.7, -5)


func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			var origin = camera.project_ray_origin(event.position)
			var direction = camera.project_ray_normal(event.position)

			var ground_plane = Plane(Vector3.UP, 0)
			var hit = ground_plane.intersects_ray(origin, direction)

			if hit != null:
				target_position = Vector3(
					clampf(hit.x, -29, 29),
					0.9,
					clampf(hit.z, -29, 29)
				)

		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = maxf(10.0, camera.size - 2.0)

		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = minf(40.0, camera.size + 2.0)


func _process(delta):
	var direction = Vector3.ZERO

	var right = camera.global_transform.basis.x
	var forward = -camera.global_transform.basis.z

	right.y = 0
	forward.y = 0

	if Input.is_key_pressed(KEY_LEFT):
		direction -= right.normalized()
	if Input.is_key_pressed(KEY_RIGHT):
		direction += right.normalized()
	if Input.is_key_pressed(KEY_UP):
		direction += forward.normalized()
	if Input.is_key_pressed(KEY_DOWN):
		direction -= forward.normalized()

	camera.position += direction.normalized() * camera_speed * delta


func _physics_process(delta):
	hero.position = hero.position.move_toward(
		target_position,
		move_speed * delta
	)

	var destination = base_position + Vector3(0, 0.7, 0)

	if enemy.position.distance_to(destination) > 1.9:
		enemy.position = enemy.position.move_toward(
			destination,
			enemy_speed * delta
		)

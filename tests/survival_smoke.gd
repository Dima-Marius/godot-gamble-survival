extends SceneTree

const WorldScene := preload("res://scripts/world.gd")

var _failures := 0
var _death_count := 0
var _damage_total := 0
var _health_changes := 0
var _results: Array[bool] = []
var _spawns: Array[EnemyArchetype] = []
var _last_spawn_position := Vector3.ZERO
var _combat_attacks := 0


func _initialize() -> void:
	set_meta("baseline_fortune", true)
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	print(("PASS " if condition else "FAIL ") + description)
	if not condition:
		_failures += 1


func _ticks(count: int) -> void:
	for frame in count:
		await physics_frame


func _mouse(button: MouseButton, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = at
	event.global_position = at
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ground_click(world: WorldScene, destination: Vector3) -> void:
	_mouse(MOUSE_BUTTON_RIGHT, world.camera.unproject_position(destination))


func _enemy_click(world: WorldScene, enemy: SurvivalEnemy) -> void:
	_mouse(MOUSE_BUTTON_RIGHT, world.camera.unproject_position(enemy.global_position))


func _begin_run() -> WorldScene:
	var main := "res://scenes/world.tscn"
	if change_scene_to_file(main) != OK:
		_check(false, "load main scene from project settings")
		quit(1)
		return null
	await scene_changed
	var world := current_scene as WorldScene
	world.run_finished.connect(func(won: bool, _reason: String) -> void: _results.append(won))
	return world


func _test_health_and_director() -> void:
	var health := CombatHealth.new()
	health.max_health = 15
	root.add_child(health)
	health.died.connect(func() -> void: _death_count += 1)
	health.changed.connect(func(_value: int, _maximum: int) -> void: _health_changes += 1)
	health.damaged.connect(func(amount: int) -> void: _damage_total += amount)

	health.take_damage(7)
	_check(health.current_health == 8, "health applies damage")
	health.heal(99)
	_check(health.current_health == 15, "healing caps at maximum")
	health.take_damage(200)
	health.take_damage(3)
	health.heal(3)
	_check(
		health.current_health == 0 and _death_count == 1 and _damage_total == 22 and _health_changes == 3,
		"overkill, dead-state immunity and one death event"
	)
	health.free()

	var director := WaveDirector.new()
	director.waves = [load("res://resources/waves/wave_01.tres")]
	root.add_child(director)
	var tickets: Array[int] = []
	var bonuses: Array[int] = []
	director.spawn_requested.connect(func(_kind: EnemyArchetype, ticket: int) -> void: tickets.append(ticket))
	director.wave_completed.connect(func(bonus: int) -> void: bonuses.append(bonus))
	director.begin_wave(0)
	director.step(0.01)
	_check(tickets.size() == 1 and director.remaining_count() == 3, "director schedules one spawn at a time")
	_check(director.enemy_defeated(tickets[0]) and not director.enemy_defeated(tickets[0]), "duplicate kill ticket rejected")
	director.step(0.9)
	_check(tickets.size() == 1 and bonuses.is_empty(), "wave cannot clear with spawns still pending")
	director.step(0.9)
	director.step(1.7)
	_check(tickets.size() == 3 and bonuses.is_empty(), "wave cannot clear with enemies alive")
	director.enemy_defeated(tickets[1])
	director.enemy_defeated(tickets[2])
	director.step(0.1)
	director.step(0.1)
	_check(bonuses == [15], "wave rewards once")
	director.free()


func _test_camera_and_movement(world: WorldScene) -> void:
	var camera := world.camera
	_check(
		camera.projection == Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(camera.size, 22.0)
		and world.hero.position.is_equal_approx(Vector3(0, 0.9, 0))
		and world.base.position.is_equal_approx(Vector3(-5, 1.5, -5))
		and (world.get_node("Ground") as MeshInstance3D).mesh.get("size") == Vector2(60.0, 60.0),
		"original arena geometry, hero, base and camera starts"
	)
	_check(
		world.has_node("Sun") and world.has_node("WorldEnvironment"),
		"original light and environment present"
	)

	_ground_click(world, Vector3(3.0, 0.0, 2.0))
	await _ticks(55)
	_ground_click(world, Vector3(0.0, 0.0, 3.0))
	await _ticks(55)
	_check(world.hero.position.is_equal_approx(Vector3(0, 0.9, 3)), "right-click movement and redirect")
	_ground_click(world, Vector3(80, 0, -80))
	await _ticks(530)
	_check(world.hero.position.is_equal_approx(Vector3(29, 0.9, -29)), "movement clamps to arena bounds")

	var start := camera.position
	var right := camera.global_basis.x
	var forward := -camera.global_basis.z.slide(Vector3.UP)
	for entry in [[KEY_LEFT, -right], [KEY_RIGHT, right], [KEY_UP, forward], [KEY_DOWN, -forward]]:
		var before := camera.position
		_key(entry[0], true)
		for frame in 4:
			await process_frame
		_key(entry[0], false)
		await process_frame
		var moved := camera.position - before
		_check(
			moved.length() > 0.1 and moved.normalized().dot(entry[1].normalized()) > 0.99,
			"arrow pan " + OS.get_keycode_string(entry[0])
		)
	_check(is_equal_approx(camera.position.y, start.y), "camera keeps elevation")
	camera.position = start
	_mouse(MOUSE_BUTTON_WHEEL_UP, Vector2(5, 5))
	_check(is_equal_approx(camera.size, 20.0), "wheel up step")
	for notch in 20:
		_mouse(MOUSE_BUTTON_WHEEL_UP, Vector2(5, 5))
	_check(is_equal_approx(camera.size, 10.0), "near zoom limit")
	for notch in 20:
		_mouse(MOUSE_BUTTON_WHEEL_DOWN, Vector2(5, 5))
	_check(is_equal_approx(camera.size, 40.0), "far zoom limit")
	camera.size = 22.0
	_ground_click(world, Vector3.ZERO)
	await _ticks(510)
	_check(world.hero.position.is_equal_approx(Vector3(0, 0.9, 0)), "hero returns from test arena boundary")


func _test_targeting(world: WorldScene) -> void:
	_check(world.phase == WorldScene.Phase.PREPARATION and world.preparation_left > 0
		and world.preparation_duration == 30.0, "starts in 30-second preparation")
	_check(world.get_node("Enemies").get_child_count() == 0 and world.base_health.current_health == 500, "preparation has no enemies and base starts at 500 HP")
	world.director.spawn_requested.connect(
		func(archetype: EnemyArchetype, _ticket: int) -> void:
			_spawns.append(archetype)
			_last_spawn_position = (world.get_node("Enemies").get_child(-1) as Node3D).position
	)
	var frames_until_wave := ceili(world.preparation_left * 60.0)
	await _ticks(maxi(0, frames_until_wave - 3))
	_check(world.phase == WorldScene.Phase.PREPARATION and _spawns.is_empty(), "countdown does not transition early")
	await _ticks(8)
	var enemies := world.get_node("Enemies")
	_check(
		world.phase == WorldScene.Phase.SURVIVAL and _spawns.size() == 1
		and _spawns[0].display_name == "Grunt" and is_equal_approx(_last_spawn_position.x, 12.0),
		"preparation transitions into a progressive Grunt wave at the original entrance"
	)
	if enemies.get_child_count() == 0:
		return

	var enemy := enemies.get_child(0) as SurvivalEnemy
	world.hero.attacked.connect(func(_destination: Vector3) -> void: _combat_attacks += 1)
	_enemy_click(world, enemy)
	await _ticks(8)
	_check(
		world.hero.position.x > 0.2 and enemy.health.current_health == enemy.health.max_health
		and _combat_attacks == 0,
		"enemy right-click approaches and cannot hit from outside attack range"
	)
	_ground_click(world, Vector3(-2, 0, 2))
	await _ticks(45)
	_check(
		world.hero.position.is_equal_approx(Vector3(-2, 0.9, 2)) and _combat_attacks == 0,
		"terrain command cancels pursuit"
	)

	_enemy_click(world, enemy)
	for frame in 210:
		if _combat_attacks > 0:
			break
		await physics_frame
	_check(is_instance_valid(enemy) and _combat_attacks == 1 and enemy.health.current_health == 29, "one hit lands at attack range")
	if not is_instance_valid(enemy) or _combat_attacks == 0:
		return

	await _ticks(12)
	_check(is_instance_valid(enemy) and _combat_attacks == 1 and enemy.health.current_health == 29, "held attack respects interval")
	var old_gold := world.gold
	for frame in 40:
		if not is_instance_valid(enemy):
			break
		await physics_frame
	_check(not is_instance_valid(enemy) and _combat_attacks == 2, "repeat attack kills and frees enemy")
	_check(world.gold == old_gold + 6, "enemy death awards exactly one Grunt reward")


func _test_default_victory(world: WorldScene) -> void:
	var target: SurvivalEnemy
	var waves_entered: Array[int] = [1]
	var expected_gold := world.starting_gold
	var build_cells := [Vector2i(3, -4), Vector2i(3, -2), Vector2i(0, -4), Vector2i(0, -2)]
	var built := 0
	var expected_spawns: Array[EnemyArchetype] = []
	for wave in world.director.waves:
		expected_gold += wave.gold_bonus
		for enemy in wave.enemies:
			expected_spawns.append(enemy)
			expected_gold += enemy.gold_reward
	world.phase_changed.connect(
		func(phase: WorldScene.Phase) -> void:
			if phase == WorldScene.Phase.SURVIVAL:
				waves_entered.append(world.wave_index + 1)
	)

	# Play through the real attack cadence and stats, including every normal preparation.
	for frame in 60 * 600:
		if world.phase == WorldScene.Phase.VICTORY or world.phase == WorldScene.Phase.DEFEAT:
			break
		if world.phase == WorldScene.Phase.SURVIVAL and (not is_instance_valid(target) or not target.health.is_alive()):
			target = null
			var best_distance := INF
			for node in world.get_node("Enemies").get_children():
				var candidate := node as SurvivalEnemy
				var distance := candidate.global_position.distance_squared_to(world.base.global_position)
				if candidate.health.is_alive() and distance < best_distance:
					target = candidate
					best_distance = distance
			if target != null:
				world.hero.command_attack(target)
		elif world.phase == WorldScene.Phase.PREPARATION:
			if built < build_cells.size():
				var definition := world.building_catalog[built]
				if world.construction.place(definition, build_cells[built]) != null:
					expected_gold -= definition.cost
					built += 1
			# Move near the approach before each fresh wave.
			world.hero.command_move(Vector3(6, 0, -5))
		await physics_frame

	_check(waves_entered == [1, 2, 3, 4, 5, 6, 7, 8, 9, 10], "all ten waves start in order with preparation between waves")
	_check(_spawns == expected_spawns, "all enemy compositions and spawn orders match the resources")
	_check(
		world.phase == WorldScene.Phase.VICTORY and _results == [true],
		"victory emits exactly once using default combat values (wave %d, hero %d HP, fortress %d HP)"
		% [world.wave_index + 1, world.hero.health.current_health, world.base_health.current_health]
	)
	_check(built == 4 and world.gold == expected_gold, "full run gold matches kills, wave clears and four builds (%d)" % expected_gold)
	_check(world.get_node("Enemies").get_child_count() == 0, "victory leaves no remaining enemies")
	await _capture("victory")


func _restart(world: WorldScene) -> WorldScene:
	var button: Button = world.get_node("HUD").restart_button
	# Dispatch the normal GUI input, including a deliberate duplicate request.
	await process_frame
	_mouse(MOUSE_BUTTON_LEFT, button.get_global_rect().get_center())
	_mouse(MOUSE_BUTTON_LEFT, button.get_global_rect().get_center())
	for frame in 15:
		if not is_instance_valid(world):
			break
		await physics_frame
	if is_instance_valid(world):
		_check(false, "restart button reloads the configured run")
		quit(1)
		return null
	var fresh := current_scene as WorldScene
	await _ticks(2)
	_check(
		not is_instance_valid(world) and fresh.phase == WorldScene.Phase.PREPARATION
		and fresh.wave_index == 0 and fresh.gold == fresh.starting_gold
		and fresh.hero.health.current_health == fresh.hero.health.max_health and fresh.base_health.current_health == 500
		and is_equal_approx(fresh.camera.size, 22.0)
		and fresh.get_node("Enemies").get_child_count() == 0
		and fresh.get_node("CombatEffects").get_child_count() == 0
		and (fresh.get_node("HUD").get_node("NoticeTimer") as Timer).is_stopped(),
		"restart resets phase, wave, pools, gold, camera, enemies, effects and notification timer"
	)
	fresh.run_finished.connect(func(won: bool, _reason: String) -> void: _results.append(won))
	return fresh


func _test_base_defeat(world: WorldScene) -> void:
	# Leave the hero idle and let the normal attack loop destroy the fortress.
	for frame in 60 * 75:
		if world.phase == WorldScene.Phase.DEFEAT:
			break
		await physics_frame
	_check(world.phase == WorldScene.Phase.DEFEAT and world.base_health.current_health == 0, "enemies attack the base until defeat")
	var living := world.get_node("Enemies").get_child_count()
	world.base_health.take_damage(200)
	world.hero.health.take_damage(999)
	await _ticks(90)
	_check(
		_results == [true, false] and world.base_health.current_health == 0 and world.gold == world.starting_gold
		and world.get_node("Enemies").get_child_count() == living,
		"defeat emits once and stops spawning, damage and payouts"
	)
	await _capture("defeat")


func _test_hero_defeat(world: WorldScene) -> void:
	_ground_click(world, Vector3(-1.3, 0, -5))
	for frame in 60 * 80:
		if world.phase == WorldScene.Phase.DEFEAT:
			break
		await physics_frame
	_check(
		world.phase == WorldScene.Phase.DEFEAT and world.hero.health.current_health == 0
		and world.base_health.is_alive() and _results == [true, false, false],
		"close-range retaliation defeats the hero while the fortress stands (%d hero HP, %d base HP)"
		% [world.hero.health.current_health, world.base_health.current_health]
	)


func _test_crowding() -> void:
	var world := await _begin_run()
	if world == null:
		return

	var last_wave := world.director.waves[-1].duplicate() as WaveDefinition
	last_wave.enemies.resize(15)
	world.director.waves = [last_wave]
	world._start_early()
	var peak_enemies := 0
	var peak_overlaps := 0
	# Keep the base alive to measure the whole formation once pressure accumulates.
	for frame in 60 * 45:
		await physics_frame
		world.base_health.heal(500)
		var enemies := world.get_node("Enemies").get_children()
		peak_enemies = maxi(peak_enemies, enemies.size())
		if enemies.size() < 12:
			continue

		var overlaps := 0
		for i in enemies.size():
			var first := enemies[i] as SurvivalEnemy
			for j in range(i + 1, enemies.size()):
				var second := enemies[j] as SurvivalEnemy
				var spacing := (first.archetype.body_radius + second.archetype.body_radius) * 0.5
				if (first.position - second.position).slide(Vector3.UP).length_squared() < spacing * spacing:
					overlaps += 1
		peak_overlaps = maxi(peak_overlaps, overlaps)

	_check(
		peak_enemies == last_wave.enemies.size() and peak_overlaps <= 3,
		"fortress crowd keeps spacing (%d enemies, %d peak severely overlapping pairs)"
		% [peak_enemies, peak_overlaps]
	)
	await _capture("crowd")


func _capture(name: String) -> void:
	var folder := OS.get_environment("DG_CAPTURE_DIRECTORY")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return

	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_check(frame != null and frame.save_png(folder.path_join(name + ".png")) == OK, "render " + name)


func _run() -> void:
	_test_health_and_director()
	var world := await _begin_run()
	if world == null:
		return

	await _capture("preparation")
	await _test_camera_and_movement(world)
	await _test_targeting(world)
	await _capture("combat")
	if _failures > 0:
		quit(1)
		return

	await _test_default_victory(world)
	if world.phase != WorldScene.Phase.VICTORY:
		quit(1)
		return

	world = await _restart(world)
	if world == null:
		return
	await _test_base_defeat(world)
	if world.phase != WorldScene.Phase.DEFEAT:
		quit(1)
		return

	world = await _restart(world)
	if world == null:
		return
	await _test_hero_defeat(world)
	await _test_crowding()
	print("%d failed checks" % _failures)
	quit(0 if _failures == 0 else 1)

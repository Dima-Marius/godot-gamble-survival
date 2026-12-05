extends SceneTree

const WorldScene := preload("res://scripts/world.gd")
const ENEMY := preload("res://scenes/enemy.tscn")
const GRUNT := preload("res://resources/grunt.tres")

var _failed := 0


func _initialize() -> void:
	set_meta("baseline_fortune", true)
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	print(("PASS " if condition else "FAIL ") + message)
	if not condition:
		_failed += 1


func _ticks(count: int) -> void:
	for frame in count:
		await physics_frame


func _world() -> WorldScene:
	var scene := "res://scenes/world.tscn"
	if change_scene_to_file(scene) != OK:
		_check(false, "load main scene")
		quit(1)
		return null
	await scene_changed
	return current_scene as WorldScene


func _click(button: MouseButton, point: Vector2) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = point
	mouse.global_position = point
	mouse.button_index = button
	mouse.pressed = true
	root.push_input(mouse, true)
	mouse.pressed = false
	root.push_input(mouse, true)


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)


func _move_cursor(point: Vector2) -> void:
	var mouse := InputEventMouseMotion.new()
	mouse.position = point
	mouse.global_position = point
	root.push_input(mouse, true)


func _capture(name: String) -> void:
	var folder := OS.get_environment("DG_BUILD_CAPTURE")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_check(frame != null and frame.save_png(folder.path_join(name + ".png")) == OK, "render " + name)


func _fixtures(parent: Node3D, origin: Vector3) -> Array[Node]:
	var result: Array[Node] = []
	for offset in [Vector3(1.0, 0.7, 0), Vector3(2.0, 0.7, 0), Vector3(3.0, 0.7, 0), Vector3(25.0, 0.7, 0)]:
		var enemy := ENEMY.instantiate() as SurvivalEnemy
		enemy.configure(GRUNT)
		parent.add_child(enemy, true)
		enemy.position = origin + offset
		result.append(enemy)
	return result


func _test_transactions(world: WorldScene) -> void:
	var service := world.construction
	var arrow := world.building_catalog[0]
	var cannon := world.building_catalog[1]
	var wall := world.building_catalog[4]
	var opening := world.gold
	_check(world.preparation_duration == 30.0 and opening == 120, "construction defaults")
	for cell in [Vector2i(-3, -3), Vector2i.ZERO, Vector2i(12, 12)]:
		_check(service.place(wall, cell) == null and world.gold == opening, "reserved or outside cell %s spends nothing" % cell)
	var anchor := Vector2i(2, -2)
	var built := service.place(cannon, anchor)
	_check(built != null and world.gold == opening - cannon.cost, "valid two-cell placement charges exactly once")
	if built == null:
		return
	_check(service.place(wall, anchor + Vector2i.RIGHT) == null and service.place(wall, anchor) == null, "whole footprint rejects overlap")
	_check(service.place(arrow, Vector2i(0, -2)) == null and world.gold == opening - cannon.cost, "unaffordable request leaves gold intact")

	var gold := world.gold
	built.health.take_damage(30)
	var repair := service.repair_cost(built)
	_check(service.repair(built) and not service.repair(built) and world.gold == gold - repair, "repair restores HP and cannot charge twice")
	_check(built.health.current_health == cannon.max_health, "repair restores health")
	world._award_gold(1000)
	gold = world.gold
	var upgrade := built.upgrade_cost()
	_check(service.upgrade(built) and world.gold == gold - upgrade and built.level == 2, "upgrade charges once and increases level")
	_check(built.health.max_health > cannon.max_health and built.damage() > cannon.damage, "upgrade improves combat and maximum health")
	_check(service.upgrade(built) and not service.upgrade(built) and built.level == 3, "three-level cap")
	gold = world.gold
	var resale := service.sell_value(built)
	_check(service.sell(built) and not service.sell(built) and world.gold == gold + resale, "sell reimburses once")
	_check(service.place(wall, anchor + Vector2i.RIGHT) != null, "sale clears the full footprint")
	await _ticks(2)


func _test_towers(world: WorldScene) -> void:
	var service := world.construction
	world._award_gold(800)
	var placements := [Vector2i(-1, -5), Vector2i(1, -5), Vector2i(1, 0), Vector2i(4, -5)]
	var holder := Node3D.new()
	world.add_child(holder)
	for index in 4:
		var tower := service.place(world.building_catalog[index], placements[index])
		_check(tower != null, "place " + world.building_catalog[index].title)
		if tower == null:
			continue
		var units := _fixtures(holder, tower.global_position)
		var a := units[0] as SurvivalEnemy
		var b := units[1] as SurvivalEnemy
		var c := units[2] as SurvivalEnemy
		var distant := units[3] as SurvivalEnemy
		tower.step(0.02, units)
		_check(a.health.current_health == GRUNT.max_health - tower.damage(), "nearest target and damage for " + tower.definition.title)
		_check(a.health.last_attacker_id == tower.get_instance_id()
			and (a.health.last_damage_kind == CombatHealth.DamageKind.MAGICAL) == (index >= 2),
			"source and damage type for " + tower.definition.title)
		_check(distant.health.current_health == GRUNT.max_health, "range excludes distant target")
		match tower.definition.kind:
			BuildingDefinition.Kind.CANNON:
				_check(b.health.current_health == a.health.current_health and c.health.current_health == GRUNT.max_health, "cannon splashes only inside blast radius")
			BuildingDefinition.Kind.ARCANE:
				_check(b.health.current_health < GRUNT.max_health and c.health.current_health < GRUNT.max_health, "arcane chains twice without revisiting")
			BuildingDefinition.Kind.FROST:
				_check(a.current_speed() < GRUNT.move_speed, "frost slows movement")
				a.step(tower.definition.slow_duration + 0.1, world.base.position, world.base_health, world.hero, units)
				_check(is_equal_approx(a.current_speed(), GRUNT.move_speed), "frost expires")
		var after := a.health.current_health
		tower.step(tower.attack_interval() * 0.5, units)
		_check(a.health.current_health == after, "tower obeys cooldown")
		tower.health.take_damage(10000)
		tower.step(tower.attack_interval() * 2.0, units)
		_check(a.health.current_health == after and service.grid.building_at(tower.global_position) == null, "destroyed tower stops attacking and vacates grid")
		for enemy in units:
			enemy.queue_free()
	await _ticks(2)


func _test_ui(world: WorldScene) -> void:
	var hud := world.get_node("HUD/BuildHud")
	var menu := hud.get_node("Right/Stack/Menu") as Control
	_key(KEY_B)
	await process_frame
	_check(menu.visible, "B opens build menu")
	var arrow := menu.get_node("ArrowTower") as Button
	_click(MOUSE_BUTTON_LEFT, arrow.get_global_rect().get_center())
	var location := world.construction.grid.center(Rect2i(3, -2, 1, 1))
	var screen := world.camera.unproject_position(location)
	_move_cursor(world.camera.unproject_position(Vector3(-5, 0, -5)))
	await _ticks(4)
	var preview := world.get_node("BuildPreview") as BuildPreview
	var ghost := preview.get_child(1) as MeshInstance3D
	var preview_material := ghost.material_override as StandardMaterial3D
	_check(preview.visible and preview_material.albedo_color.r > preview_material.albedo_color.g, "invalid footprint preview is red")
	_move_cursor(screen)
	await _ticks(8)
	_check(preview.visible and preview_material.albedo_color.g > preview_material.albedo_color.r, "valid footprint preview is green")
	await _capture("placement")
	var hero_position := world.hero.global_position
	_click(MOUSE_BUTTON_RIGHT, screen)
	await _ticks(2)
	_check(world.hero.global_position.is_equal_approx(hero_position) and world.construction.get_child_count() == 0, "right-click cancels placement without moving hero")
	_click(MOUSE_BUTTON_LEFT, arrow.get_global_rect().get_center())
	_key(KEY_ESCAPE)
	await _ticks(2)
	_check(world.construction.get_child_count() == 0 and not world.get_node("BuildPreview").visible, "Escape cancels placement")
	_click(MOUSE_BUTTON_LEFT, arrow.get_global_rect().get_center())
	_click(MOUSE_BUTTON_LEFT, screen)
	await _ticks(6)
	_check(world.construction.get_child_count() == 1, "HUD selection and left-click place a tower")
	var tower := world.construction.get_child(0) as DefenseBuilding
	_click(MOUSE_BUTTON_LEFT, world.camera.unproject_position(Vector3(4, 0, 3)))
	await _ticks(2)
	_click(MOUSE_BUTTON_LEFT, world.camera.unproject_position(tower.global_position + Vector3.UP * 1.6))
	await _ticks(2)
	_check((hud.get_node("Right/Stack/Details") as Control).visible, "left-click a built tower to inspect it")
	var early := hud.get_node("Early") as Button
	_click(MOUSE_BUTTON_LEFT, early.get_global_rect().get_center())
	await _ticks(4)
	_check(world.phase == WorldScene.Phase.SURVIVAL and world.preparation_left == 0.0, "Start Wave Early enters survival")
	var before := world.gold
	_check(world.construction.place(world.building_catalog[4], Vector2i(0, -4)) == null, "construction closes during survival")
	for i in 60 * 15:
		if world.gold > before:
			break
		await physics_frame
	_check(world.gold > before, "normal tower kill pays player gold through wave ticket")
	await _capture("tower-combat")
	world.base_health.take_damage(10000)
	var restart := world.get_node("HUD").restart_button as Button
	await process_frame
	_click(MOUSE_BUTTON_LEFT, restart.get_global_rect().get_center())
	await _ticks(12)
	var fresh := current_scene as WorldScene
	_check(fresh != world and fresh.construction.get_child_count() == 0 and fresh.gold == fresh.starting_gold, "restart removes structures and resets gold")


func _test_navigation(world: WorldScene) -> void:
	var service := world.construction
	var wall := world.building_catalog[4]
	var obstacle := service.place(wall, Vector2i(2, -3))
	_check(obstacle != null, "place wall across approach")
	if obstacle == null:
		return
	# Force a hero command directly through the occupied cell.
	world.hero.global_position = Vector3(7, 0.9, -5)
	world.hero.command_move(Vector3(2, 0.9, -5))
	await _ticks(155)
	_check(world.hero.global_position.distance_to(Vector3(2, 0.9, -5)) < 0.35, "hero routes around wall")
	world.hero.global_position = Vector3(0, 0.9, 2)
	world.hero.command_move(world.hero.global_position)
	world._start_early()
	await _ticks(340)
	var first := world.get_node("Enemies").get_child(0) as SurvivalEnemy
	_check(first.position.x < 3.8 and obstacle.health.current_health == obstacle.health.max_health, "enemy routes around isolated wall")
	await _ticks(400)
	_check(world.base_health.current_health < 500, "detour still reaches fortress")


func _test_breach(world: WorldScene) -> void:
	world._award_gold(450)
	world.hero.global_position = Vector3(0, 0.9, 2)
	world.hero.command_move(world.hero.global_position)
	var wall := world.building_catalog[4]
	var ring: Array[DefenseBuilding] = []
	for x in range(-5, 0):
		for z in range(-5, 0):
			if x in [-5, -1] or z in [-5, -1]:
				var placed := world.construction.place(wall, Vector2i(x, z))
				if placed != null:
					ring.append(placed)
	_check(ring.size() == 16, "seal all approaches around the core")
	world._start_early()
	var first_damage := false
	for i in 60 * 14:
		await physics_frame
		for structure in ring:
			if is_instance_valid(structure) and structure.health.current_health < structure.health.max_health:
				first_damage = true
		if first_damage:
			break
	_check(first_damage and world.base_health.current_health == 500, "sealed route makes enemies attack a blocker")
	for i in 60 * 65:
		if world.base_health.current_health < 500:
			break
		await physics_frame
	_check(world.construction.get_child_count() < ring.size() and world.base_health.current_health < 500,
		"enemies breach naturally and reach fortress (%d walls, %d base HP)" % [world.construction.get_child_count(), world.base_health.current_health])


func _stress(world: WorldScene) -> void:
	world._award_gold(1000)
	for cell in [Vector2i(3, -4), Vector2i(0, -4), Vector2i(2, -1), Vector2i(-1, -5), Vector2i(-4, 0), Vector2i(4, -2)]:
		world.construction.place(world.building_catalog[world.construction.get_child_count() % 4], cell)
	var wave := WaveDefinition.new()
	for i in 72:
		wave.enemies.append(world.director.waves[-1].enemies[i % world.director.waves[-1].enemies.size()])
	wave.spawn_interval = 0.10
	world.director.waves = [wave]
	world._start_early()
	var peak := 0
	var peak_physics := 0.0
	var elapsed := Time.get_ticks_msec()
	for frame in 60 * 14:
		await physics_frame
		peak = maxi(peak, world.get_node("Enemies").get_child_count())
		peak_physics = maxf(peak_physics, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
		if frame == 375:
			await _capture("stress")
		if world.phase != WorldScene.Phase.SURVIVAL and frame > 5:
			break
	_check(peak >= 30 and world.construction.get_child_count() >= 4, "stress wave with multiple towers")
	print("STRESS peak living nodes %d, towers %d, elapsed wall time %d ms, peak sampled physics %.2f ms, display %s" % [
		peak, world.construction.get_child_count(), Time.get_ticks_msec() - elapsed, peak_physics * 1000.0, DisplayServer.get_name()
	])


func _run() -> void:
	var world := await _world()
	await _test_transactions(world)
	world = await _world()
	await _test_towers(world)
	world = await _world()
	await _test_ui(world)
	world = await _world()
	await _test_navigation(world)
	world = await _world()
	await _test_breach(world)
	world = await _world()
	await _stress(world)
	print("%d failed construction checks" % _failed)
	quit(0 if _failed == 0 else 1)

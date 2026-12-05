extends SceneTree

const WorldScene := preload("res://scripts/world.gd")
const TEST_WAVE := preload("res://resources/waves/wave_01.tres")
const GRUNT := preload("res://resources/grunt.tres")
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		_failed += 1


func _ticks(frames: int) -> void:
	for frame in frames:
		await physics_frame


func _picture(name: String) -> void:
	var folder := OS.get_environment("DG_ALPHA_CAPTURE")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_check(frame != null and frame.save_png(folder.path_join(name + ".png")) == OK, "render " + name)


func _start() -> WorldScene:
	var scene := str(ProjectSettings.get_setting("application/run/main_scene"))
	if change_scene_to_file(scene) != OK:
		quit(1)
		return null
	await scene_changed
	await _picture("menu")
	var menu := current_scene
	var buttons := menu.find_children("*", "Button", true, false)
	for node in buttons:
		var button := node as Button
		if button.text == "Play":
			button.pressed.emit()
			break
	await scene_changed
	return current_scene as WorldScene


func _features(world: WorldScene) -> void:
	var run := world.expedition
	_check(run != null and world.director.waves.size() == 20, "menu launches the 20-wave game")
	world._dismiss_curse()
	_check(run._sites.size() >= 9 and run._fall_sites.size() == 4, "authored deposits and meteor anchors load")
	var site := run._sites[0]
	var before := world.gold
	_check(run.order_at(site.global_position), "right-click path chooses the mining interaction")
	await _ticks(385)
	_check(world.gold > before and site._remaining < site.reserve, "hero walks to mine and deposits are depleted per harvest")
	var harvested_gold := world.gold
	run.gather_credit(WildernessSite.Kind.WOOD, 9)
	run.gather_credit(WildernessSite.Kind.STONE, 5)
	var definition := world.building_catalog[0]
	var first_wood := run.wood
	var placed := world.construction.place(definition, Vector2i(3, -4))
	_check(placed != null and run.wood == first_wood - 3 and world.gold < harvested_gold, "tower consumes one timber discount and its discounted gold")
	world._award_gold(130)
	var price := run.item_price(ExpeditionRun.CONTENT.gear[0])
	var damage := world.hero.effective_damage
	var gold := world.gold
	_check(run.buy(0) and not run.buy(0) and world.gold == gold - price and world.hero.effective_damage > damage, "equipment purchase is validated and changes combat")
	gold = world.gold
	_check(run.sell(0) and not run.sell(0) and world.gold == gold + floori(price * 0.55), "equipment refund is a one-time transaction")
	run.progress.earn(100)
	var health := world.hero.health.max_health
	var drafted := run.roll_draft()
	_check(run.progress.level >= 2 and run.progress.allocate(0) and run.progress.strength == 6 and drafted.size() == 3, "XP opens attribute allocation and seeded draft")
	run.refresh_stats()
	if drafted.is_empty():
		return
	var picked := drafted[0]
	_check(world.hero.health.max_health > health and run.choose_ability(picked) and not run.choose_ability(picked), "attribute bonuses and draft grant apply once")
	world.spawn_roaming(GRUNT, world.hero.global_position + Vector3(3.0, 0.0, 0.0))
	var peers := world.get_node("Enemies")
	var target := peers.get_child(peers.get_child_count() - 1) as SurvivalEnemy
	var life := target.health.current_health
	var mana := run.progress.mana
	_check(run.cast(0, target.global_position) and not run.cast(0, target.global_position), "cast consumes one cooldown")
	_check(target.health.current_health < life and run.progress.mana < mana, "cast applies actual damage and spends mana")

	for rarity in 3:
		run.spawn_meteor(rarity)
		await _ticks(54)
		var meteor := run.meteor
		_check(meteor != null and meteor.rarity == rarity and meteor.landing_left == 0.0, "meteor rarity %d lands on an authored tile" % rarity)
		if meteor != null:
			world.hero.global_position = meteor.global_position + Vector3(1.0, 0.0, 0.0)
			world.hero.command_move(world.hero.global_position)
			run.order_at(meteor.global_position)
			await _ticks(32)
			_check(run._guarded, "meteor attack summons roaming guards")
			meteor.health.take_damage(9999, world.hero)
			_check(run.stones_destroyed == rarity + 1 and run.meteor == null, "meteor reward claims once")
	_check(run.equipment.any(func(item: Dictionary) -> bool: return not item.is_empty()), "rare meteor can drop real equipment")
	if is_instance_valid(world) and world.phase == WorldScene.Phase.PREPARATION:
		run._hud.open("shop")
		await _picture("equipment")
		run._hud.close()
		var left := world.preparation_left
		world._expedition_key(KEY_ESCAPE)
		await process_frame
		_check(paused and is_equal_approx(left, world.preparation_left), "pause freezes preparation")
		for node in run._hud.find_children("*", "Button", true, false):
			var button := node as Button
			if button.text == "Resume":
				button.pressed.emit()
				break
		_check(not paused and not run._hud.is_open(), "Resume restores play")


func _bosses(world: WorldScene) -> void:
	world._dismiss_curse()
	world.hero.global_position = Vector3(-4, 0.9, -5)
	for id in ["boss_one", "boss_two"]:
		var definition := load("res://resources/enemies/%s.tres" % id) as EnemyArchetype
		world.spawn_roaming(definition, Vector3(-2, 0, -5))
		var units := world.get_node("Enemies")
		var boss := units.get_child(units.get_child_count() - 1) as SurvivalEnemy
		boss.roaming = false
		var before := world.hero.health.current_health
		boss.step(0.05, world.base.global_position, world.base_health, world.hero, [])
		_check(boss._windup > 0 and world.hero.health.current_health == before, "%s winds up before hitting" % definition.display_name)
		boss.step(1.3, world.base.global_position, world.base_health, world.hero, [])
		var expected := CombatHealth.DamageKind.MAGICAL if id == "boss_two" else CombatHealth.DamageKind.PHYSICAL
		_check(world.hero.health.current_health < before and world.hero.health.last_damage_kind == expected,
			"%s resolves its distinct attack" % definition.display_name)
		boss.queue_free()


func _stress(world: WorldScene) -> void:
	world._dismiss_curse()
	world._award_gold(1000)
	var cells := [Vector2i(1, -4), Vector2i(0, -2), Vector2i(3, -4), Vector2i(3, -2), Vector2i(-5, -4), Vector2i(-1, -5)]
	for index in cells.size():
		world.construction.place(world.building_catalog[0], cells[index])
	var wave := WaveDefinition.new()
	var durable := GRUNT.duplicate() as EnemyArchetype
	durable.move_speed = 0.90
	durable.max_health = 125
	for index in 112:
		wave.enemies.append(durable)
	wave.spawn_interval = 0.1
	world.director.waves = [wave]
	(world.get_node("EnemyEntrance") as Marker3D).position.x = 29
	world._start_early()
	var peak := 0
	var physics := 0.0
	var started := Time.get_ticks_msec()
	for frame in 870:
		await physics_frame
		peak = maxi(peak, world.get_node("Enemies").get_child_count())
		physics = maxf(physics, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
	_check(peak >= 90 and world.expedition.towers == 6, "stress holds at least 90 enemy nodes with six towers")
	print("ALPHA STRESS %d peak nodes, %d towers, %.2f ms sampled physics, %d ms elapsed, %s" % [
		peak, world.expedition.towers, physics * 1000, Time.get_ticks_msec() - started, DisplayServer.get_name()])


func _new_world() -> WorldScene:
	change_scene_to_file("res://scenes/world.tscn")
	await scene_changed
	return current_scene as WorldScene


func _complete_run(world: WorldScene) -> void:
	var target: SurvivalEnemy
	var built := 0
	var last_wave := -1
	var seen_bosses: Dictionary[String, bool] = {}
	var cells := [Vector2i(3, -4), Vector2i(3, -2), Vector2i(0, -4), Vector2i(0, -2),
		Vector2i(-1, -5), Vector2i(-5, -2), Vector2i(0, -6), Vector2i(-5, 0),
		Vector2i(-4, 0), Vector2i(2, -1), Vector2i(-3, -5), Vector2i(-5, -5),
		Vector2i(-1, -1), Vector2i(0, 0), Vector2i(4, -5), Vector2i(2, -5)]
	var order := [0, 1, 2, 3, 0, 1, 2, 3, 0, 2, 1, 3, 0, 2, 0, 3]
	var start := Time.get_ticks_msec()
	var peak := 0
	var cost := 0.0
	var captured := false
	for frame in 60 * 800:
		match world.phase:
			WorldScene.Phase.CURSE_REVEAL:
				world._dismiss_curse()
			WorldScene.Phase.PREPARATION:
				if last_wave != world.wave_index:
					last_wave = world.wave_index
					var run := world.expedition
					while built < cells.size():
						if world.construction.place(world.building_catalog[order[built]], cells[built]) == null:
							break
						built += 1
					if world.gold >= 130:
						world._spin_slots()
					while run.progress.points > 0:
						run.progress.allocate(0)
					run.refresh_stats()
					if run.draft_tokens > 0:
						var options := run.roll_draft()
						if not options.is_empty():
							run.choose_ability(options[0])
					if world.gold >= 125 and run.equipment[0].is_empty():
						run.buy(0)
					world.hero.command_move(Vector3(0, 0, -3))
				if world.preparation_left < 27.0:
					world._start_early()
			WorldScene.Phase.SURVIVAL:
				var enemies := world.get_node("Enemies").get_children()
				peak = maxi(peak, enemies.size())
				cost = maxf(cost, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
				if not is_instance_valid(target) or not target.health.is_alive() or target.roaming:
					target = null
					var best := INF
					for node in enemies:
						var unit := node as SurvivalEnemy
						var distance := unit.global_position.distance_squared_to(world.base.global_position)
						if not unit.roaming and unit.health.is_alive() and distance < best:
							target = unit
							best = distance
					if target != null:
						world.hero.command_attack(target)
				for node in enemies:
					var unit := node as SurvivalEnemy
					if unit.archetype.attack_profile.ends_with("_boss"):
						seen_bosses[unit.archetype.attack_profile] = true
				if is_instance_valid(target) and frame % 8 == 0:
					world.expedition.cast(0, target.global_position)
				if not captured and world.wave_index >= 9 and enemies.size() >= 4:
					captured = true
					await _picture("alpha-arena")
			WorldScene.Phase.VICTORY, WorldScene.Phase.DEFEAT:
				break
		await physics_frame
	_check(world.phase == WorldScene.Phase.VICTORY and world.wave_index == 19 and seen_bosses.size() == 2,
		"complete alpha run sees both bosses and wins all 20 waves (wave %d, %d hero HP, %d fortress HP, %d defenses)" % [
			world.wave_index + 1, world.hero.health.current_health, world.base_health.current_health, built])
	print("ALPHA PERF %d peak enemy nodes, %d defenses, %.2f ms sampled physics, %d ms elapsed, %s" % [
		peak, built, cost * 1000, Time.get_ticks_msec() - start, DisplayServer.get_name()])
	if world.phase == WorldScene.Phase.VICTORY or world.phase == WorldScene.Phase.DEFEAT:
		await _picture("summary")
		world.get_node("HUD").restart_button.pressed.emit()
		await scene_changed
		await _ticks(2)
		var fresh := current_scene as WorldScene
		_check(fresh.wave_index == 0 and fresh.expedition.kills == 0 and fresh.expedition.stones_destroyed == 0
			and fresh.expedition.wood == 0 and fresh.expedition.progress.level == 1, "restart resets alpha expedition state")


func _run() -> void:
	var world := await _start()
	if world == null:
		return
	await _features(world)
	world = await _new_world()
	await _bosses(world)
	world = await _new_world()
	await _stress(world)
	world = await _new_world()
	await _complete_run(world)
	print("%d alpha check failures" % _failed)
	quit(0 if _failed == 0 else 1)

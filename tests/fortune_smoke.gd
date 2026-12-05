extends SceneTree

const WorldScene := preload("res://scripts/world.gd")
const ARENA := preload("res://scenes/world.tscn")
const CATALOG := preload("res://resources/fortune_catalog.tres")
const GRUNT := preload("res://resources/grunt.tres")

var _failed := 0


func _initialize() -> void:
	set_meta("alpha_baseline", true)
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	print(("PASS " if condition else "FAIL ") + message)
	if not condition:
		_failed += 1


func _ticks(count: int) -> void:
	for frame in count:
		await physics_frame


func _fresh(curse := "") -> WorldScene:
	if current_scene != null:
		current_scene.queue_free()
		await process_frame
	var world := ARENA.instantiate() as WorldScene
	world._forced_curse = curse
	root.add_child(world)
	current_scene = world
	await process_frame
	return world


func _capture(name: String) -> void:
	var directory := OS.get_environment("DG_FORTUNE_CAPTURE")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_check(frame != null and frame.save_png(directory.path_join(name + ".png")) == OK, "render " + name)


func _click(button: Button) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_rect().get_center()
	event.global_position = event.position
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func _pick(world: WorldScene, id: String) -> void:
	world._forced_blessing = id
	world._spin_slots()


func _buy(fortune: FortuneRun, id: String, cap := 20) -> void:
	fortune.finish_spin()
	if fortune.buy_spin(100, 50, cap, id):
		fortune.grant_spin()


func _rules() -> void:
	var a := FortuneRun.new()
	var b := FortuneRun.new()
	a.configure(CATALOG, 804)
	b.configure(CATALOG, 804)
	var same := true
	for number in range(1, 21):
		a.begin_round(number)
		b.begin_round(number)
		same = same and a.curse.id == b.curse.id
		_buy(a, "")
		same = same and not b.begin_round(number)
	_check(same, "curse stream is reproducible and independent of slots; repeat rounds rejected")
	for blessing in CATALOG.blessings:
		var rules := FortuneRun.new()
		rules.configure(CATALOG, 15)
		rules.begin_round(1, "skip")
		_buy(rules, blessing.id)
		rules.grant_spin()
		var condition: bool = rules.stacks.get(blessing.id, 0) == 1
		var stat: String = blessing.get("stat", "")
		if not stat.is_empty():
			condition = condition and is_equal_approx(rules.value(stat, 100.0),
				(100.0 + float(blessing.get("flat", 0.0))) * (1.0 + float(blessing.get("add", 0.0))))
		else:
			match blessing.trigger:
				"kill_heal":
					condition = condition and rules.credited_kill() == int(blessing.amount)
				"kill_damage":
					for kill in int(blessing.every):
						rules.credited_kill()
					condition = condition and rules.value("hero_damage", 100.0) > 100.0
				"curse_loss_damage":
					rules.curse_gold_loss(int(blessing.every))
					condition = condition and rules.value("hero_damage", 100.0) > 100.0
				"explosion":
					condition = condition and int(rules.explosion_rule.amount) > 0
		_check(condition, "%s applies its documented effect once" % blessing.title)

	var capped := FortuneRun.new()
	capped.configure(CATALOG, 2)
	capped.begin_round(1, "inflation")
	_check(not capped.buy_spin(49, 50, 2) and capped.spins == 0, "unaffordable spin grants nothing")
	for pass_index in 2:
		_buy(capped, "merchant")
	_check(is_equal_approx(capped.value("construction_cost", 100.0), 108.0), "additive stacks multiply with Inflation")
	_check(capped.eligible_blessings().all(func(row: Dictionary) -> bool: return row.id != "merchant"), "maximum stack removed from weighted pool")
	capped.expire_curse()
	_check(is_equal_approx(capped.value("construction_cost", 100.0), 80.0), "curse expires while blessing persists")


func _reveal_and_slots() -> void:
	var world := await _fresh("skip")
	var hud := world.get_node("HUD/FortuneHud") as FortuneHud
	_check(world.phase == WorldScene.Phase.CURSE_REVEAL and world.gold == 120, "mandatory neutral opening has no resource effect")
	await _ticks(50)
	_check(world.preparation_left == 30.0 and world.phase == WorldScene.Phase.CURSE_REVEAL, "mandatory reveal does not spend preparation time")
	_click(hud._primary)
	await process_frame
	_check(hud._body.text.begins_with("SKIP") and is_equal_approx(hud._wheel.angle, TAU * 3.0 - hud._wheel.segment_center(0)),
		"button reveals authoritative result at the center of the weighted SKIP segment")
	await _capture("roulette")
	_click(hud._primary)
	await process_frame
	_check(world.phase == WorldScene.Phase.PREPARATION, "completed reveal dismisses from UI")
	_click(hud._open_slots)
	await process_frame
	world._forced_blessing = "soul"
	_click(hud._primary)
	_check(world.gold == 70 and world.fortune.stacks.get("soul", 0) == 1 and world.hero.health.max_health == 364, "slot button pays exactly once and changes actual maximum hero HP")
	world._spin_slots()
	_check(world.gold == 70 and world.fortune.spins == 1, "concurrent spin rejected")
	await _ticks(65)
	for index in 3:
		_check(hud._reels[index].text.ends_with(world.fortune.blessing_result.symbols[index]), "reel %d matches granted blessing" % (index + 1))
	await _capture("slots")
	_pick(world, "steel")
	await _ticks(65)
	_pick(world, "hands")
	_check(world.gold == 20 and world.fortune.spins == 2 and world.hero.effective_damage == 40, "two spins charge 100 gold and cap purchases for this prep")
	hud.close()
	world._start_early()
	await _ticks(4)
	_check(world.phase == WorldScene.Phase.SURVIVAL and is_equal_approx(world.hero.health.damage_received, 1.0), "SKIP applies no combat penalty and closes slots")


func _curses() -> void:
	var world := await _fresh("bankruptcy")
	_check(world.gold == 90 and world.fortune.round_number == 1, "Bankruptcy immediately deducts 25% of opening gold")
	world._begin_round()
	_check(world.gold == 90 and world.fortune.round_number == 1, "repeated reveal request cannot charge again")
	world._dismiss_curse()
	_pick(world, "sacrifice")
	var base := world.hero.effective_damage
	world._award_gold(600)
	world.construction.place(world.building_catalog[0], Vector2i(3, -4))
	_check(world.hero.effective_damage == base, "purchases never count as sacrifice")
	var balance := world.gold
	world.wave_index += 1
	world._begin_round()
	_check(world.gold == balance - floori(balance * 0.25)
		and world.hero.effective_damage == base + floori(floori(balance * 0.25) / 5.0), "Bankruptcy plus Golden Sacrifice increases real damage")

	world = await _fresh("inflation")
	world._dismiss_curse()
	_pick(world, "merchant")
	var arrow := world.building_catalog[0]
	var cost := world.construction.price_for(arrow)
	var gold := world.gold
	var tower := world.construction.place(arrow, Vector2i(3, -4))
	_check(cost == 67 and tower != null and world.gold == gold - cost, "Inflation and Merchant's Favor affect the actual purchase")
	if tower != null:
		world._award_gold(200)
		gold = world.gold
		_check(tower.upgrade_cost() == 60 and world.construction.upgrade(tower) and world.gold == gold - 60, "Inflation applies to actual tower upgrades")

	for id in ["rage", "fragile_fortress", "death_mark"]:
		world = await _fresh(id)
		world._dismiss_curse()
		var building := world.construction.place(world.building_catalog[0], Vector2i(3, -4))
		world._start_early()
		await _ticks(5)
		var enemy := world.get_node("Enemies").get_child(0) as SurvivalEnemy
		match id:
			"rage":
				_check(is_equal_approx(enemy.current_speed(), GRUNT.move_speed * 1.25)
					and is_equal_approx(enemy.fortune_attack_speed, 1.25), "Rage modifies live enemy movement and attack rates")
			"fragile_fortress":
				world.base_health.take_damage(20)
				building.health.take_damage(20)
				_check(world.base_health.current_health == 473 and building.health.current_health == building.health.max_health - 27, "Fragile Fortress increases real damage to core and towers")
			"death_mark":
				world.hero.health.take_damage(20)
				_check(world.hero.health.current_health == 297, "Death Mark increases real hero damage received")
		world._end_curse()
		_check(world.base_health.damage_received == 1.0 and world.hero.health.damage_received == 1.0, "temporary damage multipliers reset")

	world = await _fresh("betrayal")
	var hud := world.get_node("HUD/FortuneHud") as FortuneHud
	_check(hud._curse_text.contains("No eligible towers"), "ineligible Betrayal explicitly reveals no effect")
	world._dismiss_curse()
	tower = world.construction.place(world.building_catalog[0], Vector2i(3, -4))
	world.wave_index += 1
	world._begin_round()
	_check(tower.betrayal_marked and not tower.dormant, "Betrayal marks affected towers ahead of the wave")
	world._dismiss_curse()
	world._start_early()
	await _ticks(5)
	_check(tower.dormant, "Betrayal makes an eligible tower dormant in survival")
	world._end_curse()
	_check(not tower.dormant, "Betrayal restores tower after the wave")


func _blood_moon() -> void:
	var world := await _fresh("blood_moon")
	world._dismiss_curse()
	_pick(world, "collector")
	var wave := WaveDefinition.new()
	wave.enemies.assign([GRUNT, GRUNT, GRUNT, GRUNT])
	wave.spawn_interval = 0.12
	world.director.waves = [wave]
	world._start_early()
	await _ticks(65)
	var units := world.get_node("Enemies").get_children()
	_check(units.size() == 6 and world.director.remaining_count() == 6, "Blood Moon schedules and spawns six actual enemies instead of four")
	for node in units:
		(node as SurvivalEnemy).health.take_damage(1000)
	await _ticks(4)
	_check(world.hero.effective_damage == 38, "Blood Moon kills count toward Soul Collector")
	_check(world.phase == WorldScene.Phase.RESOLUTION and world.fortune.curse.is_empty(), "resolve expires curse before final victory")


func _stress() -> void:
	var world := await _fresh("blood_moon")
	world._dismiss_curse()
	_pick(world, "explosive")
	world._award_gold(1000)
	(world.get_node("EnemyEntrance") as Marker3D).position.x = 29.0
	var cells := [Vector2i(0, -4), Vector2i(3, -4), Vector2i(2, -1), Vector2i(-1, -5), Vector2i(-4, 0), Vector2i(4, -2)]
	for index in cells.size():
		world.construction.place(world.building_catalog[index % 4], cells[index])
	var grunt := GRUNT.duplicate() as EnemyArchetype
	grunt.max_health = 18
	var wave := WaveDefinition.new()
	for i in 48:
		wave.enemies.append(grunt)
	wave.spawn_interval = 0.08
	world.director.waves = [wave]
	var initial := world.gold
	var peak := 0
	var peak_physics := 0.0
	var peak_bursts := 0
	var captured := false
	var started := Time.get_ticks_msec()
	world._start_early()
	for frame in 60 * 23:
		await physics_frame
		var peers := world.get_node("Enemies").get_child_count()
		peak = maxi(peak, peers)
		peak_physics = maxf(peak_physics, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
		peak_bursts = maxi(peak_bursts, world._explosion_count)
		if not captured and peak_bursts >= 10:
			captured = true
			await _capture("blood-moon")
		if world.phase == WorldScene.Phase.VICTORY or world.phase == WorldScene.Phase.DEFEAT:
			break
	_check(world.phase == WorldScene.Phase.VICTORY and world.gold == initial + 72 * grunt.gold_reward + wave.gold_bonus,
		"Blood Moon and Explosive Death pay exactly 72 enemy bounties")
	_check(world._explosions.is_empty() and world._explosion_depth == 0, "explosion queue drains and resets depth")
	_check(peak >= 40 and peak_bursts >= 3 and peak_bursts <= 24, "dense wave triggers multiple bounded explosions on one tick")
	var sample := "%.2f ms" % (peak_physics * 1000) if peak_physics > 0 else "unavailable"
	print("FORTUNE STRESS 72 scheduled, %d peak live nodes, %d towers, %d peak bursts per tick, physics sample %s, %d ms elapsed, %s" % [
		peak, world.construction.get_child_count(), peak_bursts, sample, Time.get_ticks_msec() - started, DisplayServer.get_name()
	])


func _run_all_waves() -> void:
	var world := await _fresh("skip")
	var target: SurvivalEnemy
	var waves: Array[int] = []
	var cells := [Vector2i(3, -4), Vector2i(3, -2), Vector2i(0, -4), Vector2i(0, -2), Vector2i(-1, -5), Vector2i(2, -1)]
	var curses := ["skip", "rage", "bankruptcy", "inflation", "death_mark", "blood_moon", "fragile_fortress", "betrayal", "rage", "blood_moon"]
	var built := 0
	var handled_wave := -1
	world.phase_changed.connect(func(phase: WorldScene.Phase) -> void:
		if phase == WorldScene.Phase.SURVIVAL:
			waves.append(world.wave_index + 1)
	)
	for frame in 60 * 420:
		match world.phase:
			WorldScene.Phase.CURSE_REVEAL:
				world._dismiss_curse()
			WorldScene.Phase.PREPARATION:
				if handled_wave != world.wave_index:
					handled_wave = world.wave_index
					while built < cells.size():
						if world.construction.place(world.building_catalog[built % 4], cells[built]) == null:
							break
						built += 1
					if world.wave_index > 2 and world.gold >= 80:
						_pick(world, "explosive" if world.wave_index == 3 else "steel")
					if world.wave_index + 1 < curses.size():
						world._forced_curse = curses[world.wave_index + 1]
					world.hero.command_move(Vector3(6, 0, -5))
				if world.preparation_left < 26.0:
					world._start_early()
			WorldScene.Phase.SURVIVAL:
				if not is_instance_valid(target) or not target.health.is_alive():
					target = null
					var closest := INF
					for node in world.get_node("Enemies").get_children():
						var enemy := node as SurvivalEnemy
						var distance := enemy.global_position.distance_squared_to(world.base.global_position)
						if enemy.health.is_alive() and distance < closest:
							target = enemy
							closest = distance
					if target != null:
						world.hero.command_attack(target)
			WorldScene.Phase.VICTORY, WorldScene.Phase.DEFEAT:
				break
		await physics_frame
	_check(waves == [1, 2, 3, 4, 5, 6, 7, 8, 9, 10] and world.phase == WorldScene.Phase.VICTORY,
		"ten-wave Fortune run clears (wave %d, hero %d HP, fortress %d HP, gold %d)" % [
			world.wave_index + 1, world.hero.health.current_health, world.base_health.current_health, world.gold
		])
	if world.phase == WorldScene.Phase.VICTORY:
		await _capture("fortune-victory")
	else:
		world.base_health.take_damage(10000)
	await process_frame
	_click(world.get_node("HUD").restart_button)
	await _ticks(10)
	var fresh := current_scene as WorldScene
	_check(fresh != world and fresh.fortune.stacks.is_empty() and fresh.fortune.round_number == 1
		and fresh.fortune.spins == 0 and not fresh.fortune.spinning and fresh._explosions.is_empty()
		and fresh.construction.get_child_count() == 0, "restart resets blessings, pending work, round state and towers")
	fresh.base_health.take_damage(10000)
	_check(fresh.phase == WorldScene.Phase.DEFEAT and fresh.fortune.curse.is_empty(), "defeat during curse reveal closes effects")


func _run() -> void:
	_rules()
	await _reveal_and_slots()
	await _curses()
	await _blood_moon()
	await _stress()
	await _run_all_waves()
	print("%d failed fortune checks" % _failed)
	quit(0 if _failed == 0 else 1)

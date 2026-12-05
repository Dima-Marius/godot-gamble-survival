extends Node3D

signal phase_changed(phase: Phase)
signal gold_changed(amount: int)
signal round_display_changed(number: int, total: int, phase: String, detail: String)
signal announcement(message: String)
signal run_finished(won: bool, reason: String)

enum Phase { PREPARATION, SURVIVAL, VICTORY, DEFEAT, CURSE_REVEAL, RESOLUTION }

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MOVE_LIMIT := 29.0
const ENEMY_PICK_LAYER := 2
const BUILDING_PICK_LAYER := 4
const SPAWN_OFFSETS := [0.0, -1.65, 1.65]
const NEIGHBOR_CELL_SIZE := 3.0
const NEIGHBOR_GRID_THRESHOLD := 16
const FORTUNE_CATALOG := preload("res://resources/fortune_catalog.tres")
const MAX_EXPLOSION_DEPTH := 4
const MAX_EXPLOSIONS_PER_TICK := 24
const EXTENDED_WAVES := [preload("res://resources/waves/wave_11.tres"), preload("res://resources/waves/wave_12.tres"), preload("res://resources/waves/wave_13.tres"), preload("res://resources/waves/wave_14.tres"), preload("res://resources/waves/wave_15.tres"), preload("res://resources/waves/wave_16.tres"), preload("res://resources/waves/wave_17.tres"), preload("res://resources/waves/wave_18.tres"), preload("res://resources/waves/wave_19.tres"), preload("res://resources/waves/wave_20.tres")]
const ELITE := preload("res://resources/enemies/elite.tres")

@export_range(0.0, 120.0) var preparation_duration: float = 30.0
@export_range(0, 100000) var starting_gold: int = 120
@export_range(0, 1000) var hero_recovery_per_wave: int = 85
@export var building_catalog: Array[BuildingDefinition]
@export_range(0, 100000) var spin_cost := 50
@export_range(1, 10) var spins_per_preparation := 2
@export_range(1.75, 10.0) var curse_reveal_seconds := 2.85
@export_range(0.1, 5.0) var resolution_seconds := 0.65
@export var fortune_catalog: FortuneCatalog = FORTUNE_CATALOG

@onready var camera: Camera3D = $Camera
@onready var hero: SurvivalHero = $Hero
@onready var base: MeshInstance3D = $Base
@onready var base_health: CombatHealth = $Base/Health
@onready var director: WaveDirector = $WaveDirector
@onready var _enemies: Node3D = $Enemies
@onready var _spawn: Marker3D = $EnemyEntrance
@onready var _feedback: ArenaFeedback = $CombatEffects
@onready var _hud: SurvivalHud = $HUD
@onready var construction: ConstructionService = $Construction
@onready var _build_hud: ConstructionHud = $HUD/BuildHud
@onready var _preview: BuildPreview = $BuildPreview
@onready var _fortune_hud: FortuneHud = $HUD/FortuneHud

var phase := Phase.PREPARATION
var wave_index := 0
var gold := 0
var preparation_left := 0.0
var fortune := FortuneRun.new()
var fortune_enabled := true
var expedition: ExpeditionRun
var _phase_left := 0.0
var _spin_left := 0.0
var _hero_base_health := 0
var _forced_curse := ""
var _forced_blessing := ""
var _betrayed: Array[Node] = []
var _explosions: Array[Dictionary] = []
var _explosion_depth := 0
var _explosion_count := 0

var _click: Vector2
var _click_button: MouseButton
var _click_pending := false
var _restart_pending := false
var _last_display_value := -1
var _placing: BuildingDefinition
var _preview_cursor: Vector2
var _selected: DefenseBuilding
var _menu_open := false


func _ready() -> void:
	director.spawn_requested.connect(_spawn_enemy)
	director.wave_completed.connect(_complete_wave)
	hero.health.died.connect(_finish.bind(false, "Your hero fell."))
	base_health.died.connect(_finish.bind(false, "The fortress fell."))

	hero.health.changed.connect(_hud.set_hero_health)
	base_health.changed.connect(_hud.set_base_health)
	gold_changed.connect(_hud.set_gold)
	round_display_changed.connect(_hud.set_round)
	announcement.connect(_hud.announce)
	run_finished.connect(_hud.show_result)
	_hud.restart_requested.connect(_request_restart)
	construction.configure(building_catalog, hero, func() -> int: return gold, _award_gold)
	construction.placed.connect(_building_placed)
	construction.removed.connect(_building_removed)
	construction.shot.connect(_feedback.tower_shot)
	hero.navigation = construction.grid
	_build_hud.set_catalog(building_catalog)
	_build_hud.toggled.connect(_toggle_build_menu)
	_build_hud.build_requested.connect(_choose_building)
	_build_hud.action_requested.connect(_manage_building)
	_build_hud.early_requested.connect(_start_early)
	gold_changed.connect(_refresh_build_hud)

	_hud.set_hero_health(hero.health.current_health, hero.health.max_health)
	_hud.set_base_health(base_health.current_health, base_health.max_health)
	_feedback.watch_health(hero, hero.health, 1.28, 1.35, Color("#70d4ee"))
	_feedback.watch_health(base, base_health, 1.95, 2.75, Color("#efbb61"))
	hero.attacked.connect(
		func(destination: Vector3) -> void: _feedback.attack_at(hero.global_position, destination)
	)

	gold = starting_gold
	_hero_base_health = hero.health.max_health
	fortune_enabled = not (OS.is_debug_build() and get_tree().has_meta("baseline_fortune"))
	var seed_value := -1
	if OS.is_debug_build():
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--fortune-seed="):
				seed_value = argument.trim_prefix("--fortune-seed=").to_int()
			elif argument.begins_with("--force-curse="):
				_forced_curse = argument.trim_prefix("--force-curse=")
			elif argument.begins_with("--force-blessing="):
				_forced_blessing = argument.trim_prefix("--force-blessing=")
	fortune.configure(fortune_catalog, seed_value)
	fortune.stats_changed.connect(_sync_fortune_stats)
	construction.fortune = fortune
	_fortune_hud.dismissed.connect(_dismiss_curse)
	_fortune_hud.opening_slots.connect(_open_slots)
	_fortune_hud.spin_requested.connect(_spin_slots)
	gold_changed.connect(_refresh_slot_odds)
	if not (OS.is_debug_build() and (get_tree().has_meta("alpha_baseline") or get_tree().has_meta("baseline_fortune"))):
		director.waves = director.waves.duplicate()
		director.waves.append_array(EXTENDED_WAVES)
		expedition = ExpeditionRun.new()
		add_child(expedition)
		expedition.configure(self, seed_value)
		construction.material_discount = expedition.material_discount
		construction.material_payment = expedition.material_payment
	gold_changed.emit(gold)
	_begin_round()


func _input(event: InputEvent) -> void:
	if _placing == null:
		return
	if event is InputEventMouseMotion:
		_preview_cursor = event.position
	var cancel_key: bool = event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE
	var cancel_mouse: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	if cancel_key or cancel_mouse:
		_cancel_placement()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F7:
		print("Fortune round ", fortune.round_number, " · curse ", fortune.curse.get("id", ""),
			" · stacks ", fortune.stacks, " · ", _effective_stats())
		return
	if phase not in [Phase.PREPARATION, Phase.SURVIVAL] or _fortune_hud.is_modal_open():
		return
	if expedition != null and expedition._hud.is_open():
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			expedition._hud.close()
			get_viewport().set_input_as_handled()
		return
	if expedition != null and event is InputEventKey and event.pressed and not event.echo:
		if _expedition_key(event.keycode):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		_toggle_build_menu()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_LEFT]:
		_click = event.position
		_click_button = event.button_index
		_click_pending = true


func _process(_delta: float) -> void:
	if _placing == null:
		return
	var ground: Variant = _ground_at(_preview_cursor)
	if ground is Vector3:
		var anchor := construction.grid.cell_at(ground)
		var area := Rect2i(anchor, _placing.footprint)
		_preview.show_cell(construction.grid.center(area), area.size, construction.can_place(_placing, anchor))
	else:
		_preview.hide()


func _physics_process(delta: float) -> void:
	if not _run_active():
		return
	_explosion_count = _explosions.size()

	if phase == Phase.CURSE_REVEAL or phase == Phase.RESOLUTION:
		_phase_left -= delta
		if _phase_left <= 0.00001:
			if phase == Phase.CURSE_REVEAL:
				_dismiss_curse()
			else:
				_resolve_round()
		return

	if fortune.spinning:
		_spin_left -= delta
		if _spin_left <= 0.00001:
			fortune.finish_spin()
			_refresh_slot_odds(gold)

	if _click_pending:
		_click_pending = false
		_apply_click(_click, _click_button)
	hero.step(delta)
	if expedition != null:
		expedition.step(delta)
		if not _run_active():
			return

	if phase == Phase.PREPARATION:
		if expedition != null:
			for node in _enemies.get_children():
				var creature := node as SurvivalEnemy
				if creature.roaming and creature.health.is_alive():
					creature.step(delta, base.global_position, base_health, hero, [])
				if not _run_active():
					return
			_flush_explosions()
		preparation_left = maxf(0.0, preparation_left - delta)
		if preparation_left <= 0.00001:
			preparation_left = 0.0
			var elites: Array[EnemyArchetype] = []
			if fortune.curse.get("trigger", "") == "elites":
				for index in clampi(int(fortune.curse.amount), 1, 4):
					elites.append(ELITE)
			director.begin_wave(wave_index, fortune.value("enemy_population", 1.0), elites)
			_set_phase(Phase.SURVIVAL)
			for tower in _betrayed:
				if is_instance_valid(tower) and not tower.is_queued_for_deletion():
					(tower as DefenseBuilding).set_betrayal(true, true)
			_sync_fortune_stats()
			announcement.emit("Wave %d started" % (wave_index + 1))
		else:
			_update_round_display()
		return

	_flush_explosions()
	director.step(delta)
	if phase != Phase.SURVIVAL:
		return

	var peers := _enemies.get_children()
	construction.step(delta, peers)
	_flush_explosions()
	var buckets: Dictionary[Vector2i, Array] = {}
	if peers.size() > NEIGHBOR_GRID_THRESHOLD:
		for node in peers:
			var enemy := node as SurvivalEnemy
			if enemy.health.is_alive():
				var cell := _neighbor_cell(enemy.global_position)
				if not buckets.has(cell):
					buckets[cell] = []
				buckets[cell].append(enemy)

	for node in peers:
		var enemy := node as SurvivalEnemy
		if enemy.health.is_alive():
			var neighbors := peers if buckets.is_empty() else _nearby_enemies(enemy.global_position, buckets)
			enemy.step(delta, base.global_position, base_health, hero, neighbors)
		if not _run_active():
			break


func _neighbor_cell(position: Vector3) -> Vector2i:
	return Vector2i(floori(position.x / NEIGHBOR_CELL_SIZE), floori(position.z / NEIGHBOR_CELL_SIZE))


func _nearby_enemies(position: Vector3, buckets: Dictionary[Vector2i, Array]) -> Array[Node]:
	var result: Array[Node] = []
	var cell := _neighbor_cell(position)
	for x in range(-1, 2):
		for z in range(-1, 2):
			var adjacent := cell + Vector2i(x, z)
			if buckets.has(adjacent):
				result.append_array(buckets[adjacent])
	return result


func _ground_at(screen_position: Vector2) -> Variant:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	return Plane(Vector3.UP, 0).intersects_ray(origin, direction)


func _expedition_key(key: Key) -> bool:
	var slot := [KEY_Q, KEY_W, KEY_E, KEY_R].find(key)
	if slot >= 0:
		var point: Variant = _ground_at(get_viewport().get_mouse_position())
		if point is Vector3:
			expedition.cast(slot, point)
		return true
	match key:
		KEY_T: expedition._hud.open("draft")
		KEY_I: expedition._hud.open("shop")
		KEY_C: expedition._hud.open("stats")
		KEY_SPACE:
			var at := hero.global_position
			camera.global_position = Vector3(at.x + 18.0, 24.0, at.z + 18.0)
		KEY_ESCAPE:
			expedition._hud.open("pause")
			get_tree().paused = true
		_: return false
	return true


func _apply_click(screen_position: Vector2, button: MouseButton) -> void:
	var ground: Variant = _ground_at(screen_position)
	if ground is not Vector3:
		return

	if button == MOUSE_BUTTON_LEFT and _placing != null:
		var building := construction.place(_placing, construction.grid.cell_at(ground))
		if building != null:
			_cancel_placement()
			_select_building(building)
		else:
			announcement.emit("Can't build there")
		return

	var layer := BUILDING_PICK_LAYER if button == MOUSE_BUTTON_LEFT else ENEMY_PICK_LAYER
	if button == MOUSE_BUTTON_RIGHT and expedition != null:
		layer |= 8
	var query := PhysicsRayQueryParameters3D.create(camera.project_ray_origin(screen_position), ground, layer)
	query.collide_with_bodies = false
	query.collide_with_areas = true
	var intersection := get_world_3d().direct_space_state.intersect_ray(query)
	if button == MOUSE_BUTTON_LEFT:
		var picked := intersection.get("collider") as Area3D
		_select_building(picked.get_parent() as DefenseBuilding if picked != null else null)
		return

	if not intersection.is_empty():
		var area := intersection["collider"] as Area3D
		var site := area.get_parent() as WildernessSite
		if expedition != null and site != null and expedition.order_site(site):
			return
		var enemy := area.get_parent() as SurvivalEnemy
		if enemy != null and enemy.health.is_alive():
			if expedition != null:
				expedition.cancel_order()
			hero.command_attack(enemy)
			return

	if expedition != null and expedition.order_at(ground):
		return
	var limit := ExpeditionRun.MAX_RANGE if expedition != null else MOVE_LIMIT
	hero.command_move(Vector3(
		clampf(ground.x, -limit, limit), 0.0, clampf(ground.z, -limit, limit)
	))


func _spawn_enemy(archetype: EnemyArchetype, ticket: int) -> void:
	var origin := _spawn.global_position
	if expedition != null and wave_index >= 4:
		var path := (ticket + wave_index) % 4
		if path == 1:
			origin = Vector3(3, 0, -23)
		elif path == 2 and wave_index >= 8:
			origin = Vector3(-19, 0, 9)
	var lane_offset: float = SPAWN_OFFSETS[(ticket - 1) % SPAWN_OFFSETS.size()]
	_create_enemy(archetype, ticket, origin + Vector3(0, 0, lane_offset))


func spawn_roaming(archetype: EnemyArchetype, origin: Vector3) -> void:
	_create_enemy(archetype, -1, origin)


func _create_enemy(archetype: EnemyArchetype, ticket: int, origin: Vector3) -> void:
	var enemy := ENEMY_SCENE.instantiate() as SurvivalEnemy
	enemy.configure(archetype)
	enemy.roaming = ticket < 0
	enemy.patrol_anchor = origin
	(enemy.get_node("Health") as CombatHealth).max_health = maxi(1, roundi(fortune.value("enemy_health", archetype.max_health)))
	enemy.fortune_speed = fortune.value("enemy_speed", 1.0)
	enemy.fortune_attack_speed = fortune.value("enemy_attack_speed", 1.0)
	enemy.navigation = construction.grid
	_enemies.add_child(enemy, true)
	if expedition != null:
		expedition.dress_enemy(enemy)
	enemy.global_position = origin + Vector3.UP * maxf(archetype.body_radius, archetype.body_height * 0.5)
	enemy.telegraphed.connect(_feedback.mark_danger)
	enemy.fired.connect(func(point: Vector3) -> void:
		_feedback.attack_at(enemy.global_position, point, Color("#f0af84")))
	_feedback.watch_health(enemy, enemy.health, archetype.body_height * 0.5 + 0.35, 1.1, Color("#ef7466"))
	enemy.health.died.connect(_enemy_died.bind(enemy, ticket))


func _enemy_died(enemy: SurvivalEnemy, ticket: int) -> void:
	enemy.hide()
	enemy.queue_free()
	if (ticket >= 0 and (phase != Phase.SURVIVAL or not director.enemy_defeated(ticket))) or (ticket < 0 and not _run_active()):
		return

	var bounty := roundi(fortune.value("gold_reward", enemy.archetype.gold_reward))
	_award_gold(bounty)
	_feedback.gold_at(bounty, enemy.global_position)
	hero.health.heal(fortune.credited_kill())
	if expedition != null:
		expedition.credited_kill()
		if enemy.archetype.attack_profile.ends_with("_boss") or enemy.archetype == ELITE:
			expedition._drop_gear(2)
	if not fortune.explosion_rule.is_empty() and _explosion_depth < MAX_EXPLOSION_DEPTH and _explosion_count < MAX_EXPLOSIONS_PER_TICK:
		_explosion_count += 1
		_explosions.append({"position": enemy.global_position, "depth": _explosion_depth + 1})
	_update_round_display()


func _complete_wave(bonus: int) -> void:
	if phase != Phase.SURVIVAL:
		return

	_award_gold(bonus)
	announcement.emit("Wave %d cleared   +%d gold" % [wave_index + 1, bonus])
	var expired: String = fortune.curse.get("title", "")
	_end_curse()
	if fortune_enabled:
		_phase_left = resolution_seconds
		_set_phase(Phase.RESOLUTION)
		if not expired.is_empty() and expired != "SKIP":
			announcement.emit("Wave %d cleared · %s expired · +%d gold" % [wave_index + 1, expired, bonus])
	else:
		_resolve_round()


func _resolve_round() -> void:
	if wave_index + 1 == director.waves.size():
		_finish(true, "You defended the fortress through all %d waves." % director.waves.size())
	else:
		hero.health.heal(hero_recovery_per_wave)
		wave_index += 1
		_begin_round()


func _award_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)
	if expedition != null and amount > 0:
		expedition.earned_gold += amount
	gold_changed.emit(gold)


func _begin_round() -> void:
	if not fortune_enabled:
		_enter_preparation()
		return
	if not fortune.begin_round(wave_index + 1, _forced_curse):
		return

	preparation_left = preparation_duration
	_phase_left = curse_reveal_seconds
	_set_phase(Phase.CURSE_REVEAL)
	var curse := fortune.curse
	if curse.is_empty():
		_dismiss_curse()
		return
	var description: String = curse.get("description", "The round proceeds normally.")
	match curse.get("trigger", ""):
		"gold_loss":
			var loss := floori(gold * clampf(float(curse.amount), 0.0, 1.0))
			_award_gold(-loss)
			fortune.curse_gold_loss(loss)
			description += " Lost %d gold · immediate." % loss
		"dormant":
			var towers: Array[Node] = []
			for node in construction.get_children():
				var building := node as DefenseBuilding
				if not building.is_queued_for_deletion() and building.health.is_alive() and building.definition.damage > 0:
					towers.append(building)
			_betrayed = fortune.choose_towers(towers, float(curse.amount))
			for tower in _betrayed:
				(tower as DefenseBuilding).set_betrayal(true)
			description += " %d marked for this wave." % _betrayed.size() if not _betrayed.is_empty() else " No eligible towers. No effect."
		_:
			if curse.has("stat"):
				description += " Expires at wave clear."
	_fortune_hud.show_curse(fortune_catalog.curses, curse, description)


func _dismiss_curse() -> void:
	if phase == Phase.CURSE_REVEAL:
		_fortune_hud.close()
		_enter_preparation()
		if not fortune.curse.is_empty():
			announcement.emit("%s · %s" % [fortune.curse.title, fortune.curse.description])


func _end_curse() -> void:
	for tower in _betrayed:
		if is_instance_valid(tower) and not tower.is_queued_for_deletion():
			(tower as DefenseBuilding).set_betrayal(false)
	_betrayed.clear()
	fortune.expire_curse()


func _open_slots() -> void:
	if not fortune_enabled or phase != Phase.PREPARATION:
		return
	_cancel_placement()
	_click_pending = false
	_fortune_hud.open_slots()
	_refresh_slot_odds(gold)
	if not fortune.blessing_result.is_empty():
		_fortune_hud.show_blessing(fortune.blessing_result, false)


func _spin_slots() -> void:
	if not fortune_enabled or phase != Phase.PREPARATION:
		return
	if fortune.buy_spin(gold, spin_cost, spins_per_preparation, _forced_blessing):
		_award_gold(-spin_cost)
		fortune.grant_spin()
		if expedition != null:
			expedition.blessings_acquired += 1
		_spin_left = 0.90
		_fortune_hud.show_blessing(fortune.blessing_result)
		announcement.emit("Blessing gained · %s" % fortune.blessing_result.title)
		_refresh_slot_odds(gold)


func _refresh_slot_odds(balance: int) -> void:
	if _fortune_hud.is_slots_open():
		_fortune_hud.slot_odds(fortune.eligible_blessings(), balance, spin_cost,
			maxi(0, spins_per_preparation - fortune.spins), fortune.spinning)


func _sync_fortune_stats() -> void:
	hero.effective_damage = maxi(1, roundi(fortune.value("hero_damage", hero.attack_damage)))
	hero.effective_speed = maxf(0.1, fortune.value("hero_speed", hero.move_speed))
	hero.effective_interval = maxf(0.1, hero.attack_interval / maxf(0.05, fortune.value("hero_attack_speed", 1.0)))
	hero.health.set_maximum(roundi(fortune.value("hero_health", _hero_base_health)))
	var taking_damage := phase == Phase.SURVIVAL
	hero.health.damage_received = fortune.value("hero_damage_received", 1.0) if taking_damage else 1.0
	base_health.damage_received = fortune.value("structure_damage_received", 1.0) if taking_damage else 1.0
	for node in construction.get_children():
		(node as DefenseBuilding).health.damage_received = base_health.damage_received
	_refresh_build_hud(gold)
	_refresh_fortune_hud()


func _effective_stats() -> String:
	var damage := hero.effective_damage if hero.effective_damage > 0 else hero.attack_damage
	var speed := hero.effective_speed if hero.effective_speed > 0 else hero.move_speed
	var interval := hero.effective_interval if hero.effective_interval > 0 else hero.attack_interval
	return "%d attack · %.2fs attack interval · %.2f movement · %d max HP\nTowers: %.0f%% damage · %.0f%% speed\nConstruction: %.0f%% cost · Upgrades: %.0f%% cost · Kill gold: %.0f%%" % [
		damage, interval, speed, hero.health.max_health, fortune.value("tower_damage", 100.0),
		fortune.value("tower_attack_speed", 100.0), fortune.value("construction_cost", 100.0),
		fortune.value("upgrade_cost", 100.0), fortune.value("gold_reward", 100.0)
	]


func _refresh_fortune_hud() -> void:
	var notes := PackedStringArray([_effective_stats()])
	var icons := PackedStringArray()
	var count := 0
	for row in fortune_catalog.blessings:
		var rank: int = fortune.stacks.get(row.id, 0)
		if rank > 0:
			count += rank
			notes.append("%s ×%d/%d · %s" % [row.title, rank, int(row.cap), row.description])
			if icons.size() < 3:
				icons.append("%s%d" % [FortuneHud.ICONS[row.symbols[0]], rank])
	var curse_title: String = fortune.curse.get("title", "")
	if not curse_title.is_empty() and curse_title != "SKIP":
		curse_title += " · Wave %d" % (wave_index + 1)
	var duration := "Ends at wave clear." if fortune.curse.get("trigger", "") != "gold_loss" else "Applied once before preparation."
	var summary := "Blessings · %d" % count if icons.is_empty() else "Blessings · " + " ".join(icons)
	_fortune_hud.refresh(fortune_enabled and _run_active(), phase == Phase.PREPARATION, curse_title,
		"%s\n%s" % [fortune.curse.get("description", ""), duration], summary, "\n".join(notes))


func _flush_explosions() -> void:
	if _explosions.is_empty():
		return
	var rule := fortune.explosion_rule
	var targets := _enemies.get_children()
	var index := 0
	while index < _explosions.size():
		var burst := _explosions[index]
		index += 1
		_explosion_depth = burst.depth
		var origin: Vector3 = burst.position
		_feedback.fortune_burst(origin, float(rule.radius))
		var affected := 0
		for node in targets:
			var enemy := node as SurvivalEnemy
			if enemy.health.is_alive() and (enemy.global_position - origin).slide(Vector3.UP).length_squared() <= pow(float(rule.radius), 2):
				enemy.health.take_damage(int(rule.amount), hero, CombatHealth.DamageKind.MAGICAL)
				affected += 1
				if affected >= int(rule.target_cap):
					break
	_explosions.clear()
	_explosion_depth = 0


func _enter_preparation() -> void:
	preparation_left = preparation_duration
	_set_phase(Phase.PREPARATION)
	if expedition != null:
		expedition.begin_preparation(wave_index + 1)


func _set_phase(next: Phase) -> void:
	var changed := phase != next
	phase = next
	construction.enabled = phase == Phase.PREPARATION
	_build_hud.set_phase(construction.enabled, _run_active())
	if not construction.enabled:
		_menu_open = false
		_cancel_placement()
		if expedition != null and expedition._hud.is_open():
			expedition._hud.close()
	_refresh_build_hud(gold)
	_refresh_fortune_hud()
	_last_display_value = -1
	_update_round_display()
	if changed:
		phase_changed.emit(phase)


func _toggle_build_menu() -> void:
	if not construction.enabled:
		return
	_menu_open = not _menu_open
	_build_hud.show_menu(_menu_open)
	if _menu_open:
		_select_building(null)
	else:
		_cancel_placement()


func _choose_building(definition: BuildingDefinition) -> void:
	if construction.enabled and gold >= construction.price_for(definition):
		_placing = definition
		_preview_cursor = get_viewport().get_mouse_position()
		_select_building(null)
		_build_hud.show_menu(false)
		_build_hud.show_placement(definition)


func _cancel_placement() -> void:
	var reopen_menu := _placing != null and _menu_open and construction.enabled
	_placing = null
	_preview.hide()
	_build_hud.show_placement(null)
	if reopen_menu:
		_build_hud.show_menu(true)


func _start_early() -> void:
	if construction.enabled:
		preparation_left = 0.0


func _building_placed(building: DefenseBuilding) -> void:
	if expedition != null and building.definition.damage > 0:
		expedition.towers += 1
	var bar_height := 2.03 if building.definition.kind == BuildingDefinition.Kind.WALL else 3.26
	_feedback.watch_health(building, building.health, bar_height, 1.4, Color("#efbb61"))


func _building_removed(building: DefenseBuilding) -> void:
	if building == _selected:
		_select_building(null)


func _select_building(building: DefenseBuilding) -> void:
	if is_instance_valid(_selected):
		_selected.health.changed.disconnect(_selected_health_changed)
	_selected = building
	if is_instance_valid(_selected):
		_selected.health.changed.connect(_selected_health_changed)
		_menu_open = false
		_build_hud.show_menu(false)
	_refresh_build_hud(gold)


func _selected_health_changed(_current: int, _maximum: int) -> void:
	_refresh_build_hud(gold)


func _refresh_build_hud(balance: int) -> void:
	var repair := 0
	var resale := 0
	if is_instance_valid(_selected):
		repair = construction.repair_cost(_selected)
		resale = construction.sell_value(_selected)
	_build_hud.refresh(balance, _selected, construction.enabled, repair, resale, construction.price_for)


func _manage_building(action: StringName) -> void:
	match action:
		&"Upgrade": construction.upgrade(_selected)
		&"Repair": construction.repair(_selected)
		&"Sell": construction.sell(_selected)


func _update_round_display() -> void:
	var label: String
	var detail: String
	var value := 0
	match phase:
		Phase.CURSE_REVEAL:
			label = "Curse reveal"
			detail = "Preparation begins after the reveal"
		Phase.PREPARATION:
			value = ceili(maxf(0.0, preparation_left - 0.00001))
			label = "Preparation"
			detail = "Next wave in %ds" % value
		Phase.SURVIVAL:
			value = director.remaining_count()
			label = "Survival"
			detail = "Enemies remaining  %d" % value
		Phase.VICTORY:
			label = "Victory"
			detail = "All waves cleared"
		Phase.DEFEAT:
			label = "Defeat"
			detail = "Run ended"
		Phase.RESOLUTION:
			label = "Resolution"
			detail = "Wave cleared"
	if value == _last_display_value:
		return
	_last_display_value = value
	round_display_changed.emit(wave_index + 1, director.waves.size(), label, detail)


func _run_active() -> bool:
	return phase in [Phase.CURSE_REVEAL, Phase.PREPARATION, Phase.SURVIVAL, Phase.RESOLUTION]


func _finish(won: bool, reason: String) -> void:
	if not _run_active():
		return

	_click_pending = false
	director.stop()
	_end_curse()
	_explosions.clear()
	fortune.finish_spin()
	_fortune_hud.close()
	_set_phase(Phase.VICTORY if won else Phase.DEFEAT)
	if expedition != null:
		expedition._hud.hide()
		reason += "\nWave %d/%d · Level %d · %d kills\n%d gold earned · %d blessings · %d towers · %d stones" % [
			wave_index + 1, director.waves.size(), expedition.progress.level, expedition.kills, expedition.earned_gold,
			expedition.blessings_acquired, expedition.towers, expedition.stones_destroyed]
	run_finished.emit(won, reason)


func _request_restart() -> void:
	if _run_active() or _restart_pending:
		return
	_restart_pending = true
	_restart.call_deferred()


func _restart() -> void:
	var result := get_tree().reload_current_scene()
	if result != OK:
		_restart_pending = false
		push_error("Could not restart the survival run. Error %d" % result)

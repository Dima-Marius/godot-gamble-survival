extends Node3D

signal phase_changed(phase: Phase)
signal gold_changed(amount: int)
signal round_display_changed(number: int, total: int, phase: String, detail: String)
signal announcement(message: String)
signal run_finished(won: bool, reason: String)

enum Phase { PREPARATION, SURVIVAL, VICTORY, DEFEAT }

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MOVE_LIMIT := 29.0
const ENEMY_PICK_LAYER := 2
const SPAWN_OFFSETS := [0.0, -1.65, 1.65]

@export_range(0.0, 120.0) var preparation_duration: float = 20.0
@export_range(0, 100000) var starting_gold: int = 0
@export_range(0, 1000) var hero_recovery_per_wave: int = 85

@onready var camera: Camera3D = $Camera
@onready var hero: SurvivalHero = $Hero
@onready var base: MeshInstance3D = $Base
@onready var base_health: CombatHealth = $Base/Health
@onready var director: WaveDirector = $WaveDirector
@onready var _enemies: Node3D = $Enemies
@onready var _spawn: Marker3D = $EnemyEntrance
@onready var _feedback: ArenaFeedback = $CombatEffects
@onready var _hud: SurvivalHud = $HUD

var phase := Phase.PREPARATION
var wave_index := 0
var gold := 0
var preparation_left := 0.0

var _click: Vector2
var _click_pending := false
var _restart_pending := false
var _last_display_value := -1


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

	_hud.set_hero_health(hero.health.current_health, hero.health.max_health)
	_hud.set_base_health(base_health.current_health, base_health.max_health)
	_feedback.watch_health(hero, hero.health, 1.28, 1.35, Color("#70d4ee"))
	_feedback.watch_health(base, base_health, 1.95, 2.75, Color("#efbb61"))
	hero.attacked.connect(
		func(destination: Vector3) -> void: _feedback.attack_at(hero.global_position, destination)
	)

	gold = starting_gold
	gold_changed.emit(gold)
	_enter_preparation()


func _unhandled_input(event: InputEvent) -> void:
	if _run_active() and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_click = event.position
		_click_pending = true


func _physics_process(delta: float) -> void:
	if not _run_active():
		return

	if _click_pending:
		_click_pending = false
		_apply_click(_click)
	hero.step(delta)

	if phase == Phase.PREPARATION:
		preparation_left = maxf(0.0, preparation_left - delta)
		if preparation_left <= 0.00001:
			preparation_left = 0.0
			director.begin_wave(wave_index)
			_set_phase(Phase.SURVIVAL)
			announcement.emit("Wave %d started" % (wave_index + 1))
		else:
			_update_round_display()
		return

	director.step(delta)
	if phase != Phase.SURVIVAL:
		return

	var peers := _enemies.get_children()
	for node in peers:
		var enemy := node as SurvivalEnemy
		if enemy.health.is_alive():
			enemy.step(delta, base.global_position, base_health, hero, peers)
		if not _run_active():
			break


func _apply_click(screen_position: Vector2) -> void:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var ground: Variant = Plane(Vector3.UP, 0).intersects_ray(origin, direction)
	if ground is not Vector3:
		return

	var query := PhysicsRayQueryParameters3D.create(origin, ground, ENEMY_PICK_LAYER)
	query.collide_with_bodies = false
	query.collide_with_areas = true
	var intersection := get_world_3d().direct_space_state.intersect_ray(query)
	if not intersection.is_empty():
		var area := intersection["collider"] as Area3D
		var enemy := area.get_parent() as SurvivalEnemy
		if enemy != null and enemy.health.is_alive():
			hero.command_attack(enemy)
			return

	hero.command_move(Vector3(
		clampf(ground.x, -MOVE_LIMIT, MOVE_LIMIT), 0.0, clampf(ground.z, -MOVE_LIMIT, MOVE_LIMIT)
	))


func _spawn_enemy(archetype: EnemyArchetype, ticket: int) -> void:
	var enemy := ENEMY_SCENE.instantiate() as SurvivalEnemy
	enemy.configure(archetype)
	_enemies.add_child(enemy, true)
	var lane_offset: float = SPAWN_OFFSETS[(ticket - 1) % SPAWN_OFFSETS.size()]
	enemy.global_position = _spawn.global_position + Vector3(
		0.0, maxf(archetype.body_radius, archetype.body_height * 0.5), lane_offset
	)
	_feedback.watch_health(enemy, enemy.health, archetype.body_height * 0.5 + 0.35, 1.1, Color("#ef7466"))
	enemy.health.died.connect(_enemy_died.bind(enemy, ticket))


func _enemy_died(enemy: SurvivalEnemy, ticket: int) -> void:
	enemy.hide()
	enemy.queue_free()
	if phase != Phase.SURVIVAL or not director.enemy_defeated(ticket):
		return

	_award_gold(enemy.archetype.gold_reward)
	_feedback.gold_at(enemy.archetype.gold_reward, enemy.global_position)
	_update_round_display()


func _complete_wave(bonus: int) -> void:
	if phase != Phase.SURVIVAL:
		return

	_award_gold(bonus)
	announcement.emit("Wave %d cleared   +%d gold" % [wave_index + 1, bonus])
	if wave_index + 1 == director.waves.size():
		_finish(true, "You defended the fortress through all %d waves." % director.waves.size())
	else:
		hero.health.heal(hero_recovery_per_wave)
		wave_index += 1
		_enter_preparation()


func _award_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)


func _enter_preparation() -> void:
	preparation_left = preparation_duration
	_set_phase(Phase.PREPARATION)


func _set_phase(next: Phase) -> void:
	var changed := phase != next
	phase = next
	_last_display_value = -1
	_update_round_display()
	if changed:
		phase_changed.emit(phase)


func _update_round_display() -> void:
	var label: String
	var detail: String
	var value := 0
	match phase:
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
	if value == _last_display_value:
		return
	_last_display_value = value
	round_display_changed.emit(wave_index + 1, director.waves.size(), label, detail)


func _run_active() -> bool:
	return phase == Phase.PREPARATION or phase == Phase.SURVIVAL


func _finish(won: bool, reason: String) -> void:
	if not _run_active():
		return

	_click_pending = false
	director.stop()
	_set_phase(Phase.VICTORY if won else Phase.DEFEAT)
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

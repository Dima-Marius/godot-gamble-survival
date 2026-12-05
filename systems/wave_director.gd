class_name WaveDirector
extends Node

signal spawn_requested(archetype: EnemyArchetype, ticket: int)
signal wave_completed(gold_bonus: int)

@export var waves: Array[WaveDefinition]

var _wave: WaveDefinition
var _spawned := 0
var _until_spawn := 0.0
var _next_ticket := 0
var _living: Dictionary[int, bool] = {}
var _scheduled_count := 0
var _regular_count := 0
var _extra_enemies: Array[EnemyArchetype] = []


func begin_wave(index: int, population := 1.0, extras: Array[EnemyArchetype] = []) -> void:
	assert(_wave == null and _living.is_empty())
	_wave = waves[index]
	_spawned = 0
	_regular_count = ceili(_wave.enemies.size() * clampf(population, 0.0, 5.0))
	_extra_enemies = extras
	_scheduled_count = _regular_count + extras.size()
	_until_spawn = 0.0


func step(delta: float) -> void:
	if _wave == null:
		return
	if _spawned == _scheduled_count:
		if _living.is_empty():
			var gold_bonus := _wave.gold_bonus
			_wave = null
			wave_completed.emit(gold_bonus)
		return

	_until_spawn -= delta
	if _until_spawn <= 0.00001:
		var archetype := _wave.enemies[_spawned % _wave.enemies.size()] if _spawned < _regular_count else _extra_enemies[_spawned - _regular_count]
		_spawned += 1
		_next_ticket += 1
		_living[_next_ticket] = true
		_until_spawn += maxf(0.1, _wave.spawn_interval)
		spawn_requested.emit(archetype, _next_ticket)


func enemy_defeated(ticket: int) -> bool:
	return _living.erase(ticket)


func remaining_count() -> int:
	if _wave == null:
		return 0
	return _scheduled_count - _spawned + _living.size()


func stop() -> void:
	_wave = null
	_living.clear()

class_name FortuneRun
extends RefCounted

signal stats_changed

const LIMIT := 1000000.0

var catalog: FortuneCatalog
var curse: Dictionary = {}
var stacks: Dictionary[String, int] = {}
var round_number := 0
var spins := 0
var spinning := false
var blessing_result: Dictionary = {}
var _reward_pending := false

var _curse_rng := RandomNumberGenerator.new()
var _slot_rng := RandomNumberGenerator.new()
var _percent: Dictionary[String, float] = {}
var _factor: Dictionary[String, float] = {}
var _flat: Dictionary[String, float] = {}
var _personal: Array[Dictionary] = []
var _soul_kills := 0
var _gold_lost := 0
var _bonus_damage := 0
var _kill_heal := 0
var _soul_rule: Dictionary = {}
var _sacrifice_rule: Dictionary = {}
var explosion_rule: Dictionary = {}


func configure(data: FortuneCatalog, seed_value: int) -> void:
	catalog = data
	if seed_value >= 0:
		_curse_rng.seed = seed_value
		_slot_rng.seed = seed_value ^ 0x5EED
	else:
		_curse_rng.randomize()
		_slot_rng.randomize()


func begin_round(number: int, forced := "") -> bool:
	if number <= round_number:
		return false
	round_number = number
	spins = 0
	spinning = false
	_reward_pending = false
	blessing_result = {}
	curse = _roll(catalog.curses, _curse_rng, forced)
	_rebuild()
	return true


func expire_curse() -> void:
	if not curse.is_empty():
		curse = {}
		_rebuild()


func eligible_blessings() -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for row in catalog.blessings:
		if stacks.get(row.id, 0) < int(row.cap) and int(row.weight) > 0:
			pool.append(row)
	return pool


func buy_spin(balance: int, cost: int, maximum: int, forced := "") -> bool:
	if spinning or spins >= maximum or cost < 0 or balance < cost:
		return false
	var result := _roll(eligible_blessings(), _slot_rng, forced)
	if result.is_empty():
		return false
	spinning = true
	_reward_pending = true
	spins += 1
	blessing_result = result
	return true


func grant_spin() -> void:
	if _reward_pending:
		_reward_pending = false
		var id: String = blessing_result.id
		stacks[id] = stacks.get(id, 0) + 1
		_rebuild()


func finish_spin() -> void:
	spinning = false


func credited_kill() -> int:
	if not _soul_rule.is_empty():
		_soul_kills += 1
		if _soul_kills % maxi(1, int(_soul_rule.every)) == 0:
			_bonus_damage += int(_soul_rule.amount)
			stats_changed.emit()
	return _kill_heal


func curse_gold_loss(amount: int) -> void:
	if amount <= 0 or _sacrifice_rule.is_empty():
		return
	var threshold := maxi(1, int(_sacrifice_rule.every))
	var before := floori(float(_gold_lost) / threshold)
	_gold_lost += amount
	var after := floori(float(_gold_lost) / threshold)
	if before != after:
		_bonus_damage += (after - before) * int(_sacrifice_rule.amount)
		stats_changed.emit()


func value(stat: String, base: float) -> float:
	var flat: float = _flat.get(stat, 0.0) + (_bonus_damage if stat == "hero_damage" else 0)
	if stat == "ability_power" and curse.get("id", "") == "silence":
		base *= 1.0 + _flat.get("arcane_pressure", 0.0)
	var result: float = (base + flat) * (1.0 + _percent.get(stat, 0.0)) * _factor.get(stat, 1.0)
	return clampf(result, 0.0, LIMIT) if is_finite(result) else clampf(base, 0.0, LIMIT)


func set_personal_modifiers(modifiers: Array[Dictionary]) -> void:
	_personal = modifiers
	_rebuild()


func choose_towers(candidates: Array[Node], fraction: float) -> Array[Node]:
	var pool := candidates.duplicate()
	for index in range(pool.size() - 1, 0, -1):
		var other := _curse_rng.randi_range(0, index)
		var swapped: Node = pool[index]
		pool[index] = pool[other]
		pool[other] = swapped
	var count := ceili(pool.size() * clampf(fraction, 0.0, 1.0))
	return pool.slice(0, count)


func _roll(pool: Array[Dictionary], rng: RandomNumberGenerator, forced: String) -> Dictionary:
	var total := 0
	for row in pool:
		if row.id == forced and int(row.weight) > 0:
			return row
		total += maxi(0, int(row.weight))
	if total <= 0:
		return {}
	var roll := rng.randi_range(1, total)
	for row in pool:
		roll -= maxi(0, int(row.weight))
		if roll <= 0:
			return row
	return {}


func _rebuild() -> void:
	_percent.clear()
	_factor.clear()
	_flat.clear()
	_kill_heal = 0
	explosion_rule = {}
	_soul_rule = {}
	_sacrifice_rule = {}
	for row in catalog.blessings:
		var count: int = stacks.get(row.id, 0)
		if count == 0:
			continue
		var stat: String = row.get("stat", "")
		if not stat.is_empty():
			_add_stat(row, stat, count)
		match row.get("trigger", ""):
			"kill_heal": _kill_heal += int(row.amount) * count
			"kill_damage": _soul_rule = row
			"curse_loss_damage": _sacrifice_rule = row
			"explosion": explosion_rule = row
	for row in _personal:
		_add_stat(row, row.stat, 1)
	if _flat.get("death_echo", 0.0) > 0.0:
		var damage := maxi(1, roundi(36.0 * _flat["death_echo"]))
		if explosion_rule.is_empty():
			explosion_rule = {"amount": damage, "radius": 2.4, "target_cap": 6}
		else:
			explosion_rule = explosion_rule.duplicate()
			explosion_rule.amount += damage
	if curse.has("stat"):
		var stat: String = curse.stat
		_factor[stat] = _factor.get(stat, 1.0) * float(curse.factor)
		if curse.has("second_stat"):
			var second: String = curse.second_stat
			_factor[second] = _factor.get(second, 1.0) * float(curse.factor)
		if curse.has("third_stat"):
			var third: String = curse.third_stat
			_factor[third] = _factor.get(third, 1.0) * float(curse.factor)
	stats_changed.emit()


func _add_stat(row: Dictionary, stat: String, count: int) -> void:
	_percent[stat] = _percent.get(stat, 0.0) + float(row.get("add", 0.0)) * count
	_factor[stat] = _factor.get(stat, 1.0) * pow(float(row.get("factor", 1.0)), count)
	_flat[stat] = _flat.get(stat, 0.0) + float(row.get("flat", 0.0)) * count

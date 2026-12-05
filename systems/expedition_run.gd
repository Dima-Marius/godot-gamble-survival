class_name ExpeditionRun
extends Node3D

const CONTENT := preload("res://resources/alpha_catalog.tres")
const WILDERNESS := preload("res://scenes/wilderness.tscn")
const GUARD := preload("res://resources/runner.tres")
const RECIPES := ["Weapon", "Boots", "Armor", "Ring", "Tool", "Relic"]
const MAX_RANGE := 41.0

var host
var hero: SurvivalHero
var fortune: FortuneRun
var progress := HeroProgress.new()
var wood := 0
var stone := 0
var kills := 0
var earned_gold := 0
var towers := 0
var stones_destroyed := 0
var blessings_acquired := 0
var equipment: Array[Dictionary] = [{}, {}, {}, {}, {}, {}]
var abilities: Array[int] = [0, -1, -1, -1]
var ranks: Dictionary[int, int] = {0: 1}
var cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]
var draft_tokens := 1
var draft: Array[int] = []
var meteor: WildernessSite
var _rng := RandomNumberGenerator.new()
var _sites: Array[WildernessSite] = []
var _fall_sites: Array[Marker3D] = []
var _ordered: WildernessSite
var _work := 0.0
var _guarded := false
var _zones: Array[Dictionary] = []
var _last_level := 1
var _refresh_clock := 0.0
var _hud: ExpeditionHud


func configure(world: Node3D, seed_value: int) -> void:
	host = world
	hero = world.hero
	fortune = world.fortune
	if seed_value >= 0:
		_rng.seed = seed_value ^ 0x7A1E
	else:
		_rng.randomize()
	var landscape := WILDERNESS.instantiate()
	add_child(landscape)
	for child in landscape.get_children():
		if child is WildernessSite:
			_sites.append(child)
		elif child is Marker3D and String(child.name).ends_with("Fall"):
			_fall_sites.append(child)
	hero.attack_resolver = _resolve_attack
	hero.add_child(preload("res://scenes/hero_field_kit.tscn").instantiate())
	progress.changed.connect(_on_progress)
	_hud = ExpeditionHud.new()
	var canvas: CanvasLayer = world.get_node("HUD")
	canvas.add_child(_hud)
	canvas.move_child(_hud, canvas.get_node("FortuneHud").get_index())
	_hud.configure(self)
	refresh_stats()


func step(delta: float) -> void:
	_refresh_clock += delta
	if _refresh_clock >= 0.12:
		_refresh_clock = 0.0
		_hud.refresh()
	progress.tick(delta * fortune.value("mana_regen", 1.0))
	hero.health.tick_shield(delta)
	for index in cooldowns.size():
		cooldowns[index] = maxf(0.0, cooldowns[index] - delta)
	for site in _sites:
		site.step(delta)
	_step_meteor(delta)
	_step_zones(delta)
	_step_interaction(delta)


func begin_preparation(number: int) -> void:
	if number >= 2 and (number - 2) % 3 == 0 and not is_instance_valid(meteor):
		spawn_meteor()
	if number in [1, 5, 9] and not _fall_sites.is_empty():
		var marker := _fall_sites[(number / 4) % _fall_sites.size()]
		host.spawn_roaming(GUARD, marker.global_position + Vector3(3.0, 0, 2.0))


func order_at(point: Vector3) -> bool:
	cancel_order()
	if is_instance_valid(meteor) and meteor.landing_left <= 0.0 and _distance(meteor.global_position, point) <= 2.6:
		_ordered = meteor
	else:
		for site in _sites:
			if site.visible and _distance(site.global_position, point) <= 2.45:
				_ordered = site
				break
	if not is_instance_valid(_ordered):
		return false
	return order_site(_ordered)


func order_site(site: WildernessSite) -> bool:
	if not is_instance_valid(site) or not site.visible or site.landing_left > 0.0:
		return false
	cancel_order()
	_ordered = site
	var offset := (hero.global_position - _ordered.global_position).slide(Vector3.UP).normalized()
	hero.command_move(_ordered.global_position + offset * 1.5)
	return true


func cancel_order() -> void:
	_ordered = null
	_work = 0.0


func interaction_status() -> String:
	if not is_instance_valid(_ordered):
		return ""
	return "%s · %d%%" % [_ordered.title(), roundi(_work * 100.0)]


func marker_points() -> Array[Dictionary]:
	var points: Array[Dictionary] = [
		{"at": host.base.global_position, "color": Color("#ffd179"), "radius": 4.0},
		{"at": hero.global_position, "color": Color("#8be4ff"), "radius": 3.5}
	]
	for site in _sites:
		if site.visible:
			var color := Color("#a0ce9b") if site.kind == WildernessSite.Kind.WOOD else Color("#cec097")
			points.append({"at": site.global_position, "color": color, "radius": 2.0})
	if is_instance_valid(meteor):
		points.append({"at": meteor.global_position, "color": Color("#e0a9ff"), "radius": 5.0})
	for node in host.get_node("Enemies").get_children():
		var enemy := node as SurvivalEnemy
		if enemy.health.is_alive():
			points.append({"at": enemy.global_position, "color": Color("#d57f69"), "radius": 1.4})
	return points


func dress_enemy(enemy: SurvivalEnemy) -> void:
	var profile := enemy.archetype.attack_profile
	var head := SphereMesh.new()
	head.radius = enemy.archetype.body_radius * 0.53
	head.height = head.radius * 1.65
	head.radial_segments = 8
	head.rings = 4
	var helmet := StandardMaterial3D.new()
	helmet.albedo_color = enemy.archetype.body_color.darkened(0.35)
	var model := MeshInstance3D.new()
	model.mesh = head
	model.position.y = enemy.archetype.body_height * 0.48
	model.material_override = helmet
	enemy.add_child(model)
	if profile == "melee" and enemy.archetype.body_radius < 0.49:
		return
	var insignia := MeshInstance3D.new()
	var plate := PrismMesh.new()
	plate.size = Vector3(0.52, 0.64 if profile.ends_with("_boss") else 0.38, 0.48)
	insignia.mesh = plate
	insignia.position = Vector3(0.0, model.position.y + 0.22, 0.06)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#d0a079") if profile.ends_with("_boss") else enemy.archetype.body_color.lightened(0.20)
	insignia.material_override = brass
	enemy.add_child(insignia)


func gather_credit(kind: WildernessSite.Kind, amount: int) -> void:
	var type: String = ["mining", "harvesting", "quarrying"][kind]
	var value := maxi(0, roundi(fortune.value(type, fortune.value("gathering", amount))))
	match kind:
		WildernessSite.Kind.GOLD: host._award_gold(value)
		WildernessSite.Kind.WOOD: wood += value
		WildernessSite.Kind.STONE: stone += value


func material_discount(definition: BuildingDefinition, cost: int) -> int:
	if definition.damage == 0 and stone >= 3:
		return mini(8, cost)
	if definition.damage > 0 and wood >= 3:
		return mini(8, cost)
	return 0


func material_payment(definition: BuildingDefinition) -> void:
	if definition.damage == 0 and stone >= 3:
		stone -= 3
	elif definition.damage > 0 and wood >= 3:
		wood -= 3


func credited_kill() -> void:
	kills += 1
	progress.earn(12)


func roll_draft() -> Array[int]:
	if not draft.is_empty() or draft_tokens <= 0:
		return draft.duplicate()
	var candidates: Array[int] = []
	for row in CONTENT.abilities:
		var id: int = row.id
		if ranks.get(id, 0) < 3 and (row.kind == "passive" or abilities.has(id) or abilities.has(-1)):
			candidates.append(id)
	for index in mini(3, candidates.size()):
		var picked := _rng.randi_range(0, candidates.size() - 1)
		draft.append(candidates[picked])
		candidates.remove_at(picked)
	return draft.duplicate()


func choose_ability(id: int) -> bool:
	if draft_tokens <= 0 or id not in draft:
		return false
	var row := CONTENT.abilities[id]
	if row.kind != "passive" and id not in abilities:
		var slot := abilities.find(-1)
		if slot < 0:
			return false
		abilities[slot] = id
	ranks[id] = ranks.get(id, 0) + 1
	draft_tokens -= 1
	draft.clear()
	refresh_stats()
	return true


func item_price(row: Dictionary) -> int:
	return ceili(fortune.value("shop_cost", float(row.price)))


func buy(id: int) -> bool:
	if not host.construction.enabled or id < 0 or id >= CONTENT.gear.size():
		return false
	var item := CONTENT.gear[id]
	var slot: int = item.slot
	var cost := item_price(item)
	if not equipment[slot].is_empty() or host.gold < cost:
		return false
	equipment[slot] = item.duplicate()
	equipment[slot]["paid"] = cost
	host._award_gold(-cost)
	refresh_stats()
	return true


func sell(slot: int) -> bool:
	if not host.construction.enabled or slot < 0 or slot >= equipment.size() or equipment[slot].is_empty():
		return false
	var cost := floori(int(equipment[slot].get("paid", 0)) * 0.55)
	equipment[slot] = {}
	host._award_gold(cost)
	refresh_stats()
	return true


func refresh_stats() -> void:
	var mods: Array[Dictionary] = []
	for item in equipment:
		if not item.is_empty():
			mods.append(item)
	for id in ranks:
		var row := CONTENT.abilities[id]
		if row.kind == "passive":
			mods.append({"stat": row.stat, "flat": float(row.flat) * ranks[id]})
	mods.append({"stat": "hero_damage", "flat": float(progress.strength - 5) * 2.0})
	mods.append({"stat": "hero_health", "flat": float(progress.strength - 5) * 18.0})
	mods.append({"stat": "armor", "flat": float(progress.strength - 5) * 2.0})
	mods.append({"stat": "hero_attack_speed", "add": float(progress.agility - 5) * 0.035})
	mods.append({"stat": "crit_chance", "flat": float(progress.agility - 5) * 0.018})
	mods.append({"stat": "hero_speed", "add": float(progress.agility - 5) * 0.015})
	mods.append({"stat": "ability_power", "add": float(progress.intelligence - 5) * 0.07})
	mods.append({"stat": "gathering", "add": float(progress.intelligence - 5) * 0.045})
	mods.append({"stat": "construction_cost", "add": -float(progress.intelligence - 5) * 0.016})
	fortune.set_personal_modifiers(mods)
	hero.health.armor = fortune.value("armor", 0.0)


func cast(slot: int, point: Vector3) -> bool:
	if slot < 0 or slot >= abilities.size() or abilities[slot] < 0 or cooldowns[slot] > 0:
		return false
	var id := abilities[slot]
	var row := CONTENT.abilities[id]
	var kind: String = row.kind
	var origin := hero.global_position
	if row.reach > 0.0 and (_distance(origin, point) > float(row.reach) or absf(point.x) > MAX_RANGE or absf(point.z) > MAX_RANGE):
		return false
	var target: SurvivalEnemy
	if kind in ["chain", "execute", "drain"]:
		target = _nearest(point, 2.3)
		if target == null or _distance(origin, target.global_position) > float(row.reach) + 0.35:
			return false
	if kind == "blink" and host.construction.grid.building_at(point) != null:
		return false
	if kind == "pact" and hero.health.current_health <= int(row.power):
		return false
	if not progress.spend_mana(float(row.mana)):
		return false

	cooldowns[slot] = maxf(0.2, fortune.value("ability_cooldown", float(row.cooldown)))
	var damage := maxi(1, roundi(fortune.value("ability_power", float(row.power) * (1.0 + 0.24 * (ranks[id] - 1)))))
	match kind:
		"blink":
			cancel_order()
			hero.global_position = Vector3(point.x, origin.y, point.z)
			hero.command_move(hero.global_position)
			host._feedback.fortune_burst(point, 1.1)
		"shield": hero.health.grant_shield(damage, 5.0)
		"heal":
			hero.health.heal(damage)
			if _distance(origin, host.base.global_position) <= 7.5:
				host.base_health.heal(damage / 2)
			host._feedback.fortune_burst(origin, 2.4)
		"pact":
			hero.health.spend_health(int(row.power))
			progress.mana = minf(progress.max_mana(), progress.mana + 36.0)
			hero.health.grant_shield(damage * 2, 4.0)
		"meteor", "guardian", "cloud":
			if _zones.size() < 12:
				var marker: MeshInstance3D
				if kind == "guardian":
					marker = MeshInstance3D.new()
					var mesh := PrismMesh.new()
					mesh.size = Vector3(0.7, 1.3, 0.7)
					marker.mesh = mesh
					var jade := StandardMaterial3D.new()
					jade.albedo_color = Color("#99d3b8")
					marker.material_override = jade
					add_child(marker)
					marker.global_position = point + Vector3.UP * 0.65
				_zones.append({"at": point, "radius": float(row.radius), "damage": damage, "left": 1 if kind == "meteor" else 4,
					"time": 1.0 if kind == "meteor" else 0.15, "kind": kind, "marker": marker})
				host._feedback.fortune_burst(point, float(row.radius))
		"chain":
			_chain(target, damage)
		"execute", "drain":
			if kind == "execute" and target.health.current_health < target.health.max_health * 0.35:
				damage *= 2
			var applied := _hit(target, damage)
			if kind == "drain":
				hero.health.heal(applied / 2)
		_:
			_blast(origin if kind in ["self_blast", "frost"] else point, float(row.radius), damage, kind == "frost")
	if kind in ["ground", "self_blast", "frost", "chain", "execute", "drain"] and _rng.randf() < clampf(fortune.value("multicast", 0.0), 0.0, 0.85):
		_blast(point if row.reach > 0.0 else origin, maxf(2.0, float(row.radius)), maxi(1, damage / 2))
	return true


func spawn_meteor(forced_rarity := -1) -> void:
	if is_instance_valid(meteor) or _fall_sites.is_empty():
		return
	var sites := _fall_sites.filter(func(site: Marker3D) -> bool:
		return host.construction.grid.building_at(site.global_position) == null)
	if sites.is_empty():
		return
	var chosen: Marker3D = sites[_rng.randi_range(0, sites.size() - 1)]
	meteor = WildernessSite.new()
	meteor.kind = WildernessSite.Kind.METEOR
	var roll := _rng.randf()
	meteor.rarity = clampi(forced_rarity, 0, 2) if forced_rarity >= 0 else (0 if roll < 0.52 else (1 if roll < 0.88 else 2))
	meteor.landing_left = 0.85
	meteor.life_left = [35.0, 43.0, 52.0][meteor.rarity]
	meteor.position = chosen.global_position
	_guarded = false
	add_child(meteor)
	host._feedback.watch_health(meteor, meteor.health, 1.5, 1.8, Color("#cda7ff"))
	meteor.health.died.connect(_claim_meteor)
	host.announcement.emit("%s Chaos Stone incoming · see minimap" % ["Pale", "Runed", "Crowned"][meteor.rarity])


func _step_meteor(delta: float) -> void:
	if not is_instance_valid(meteor):
		return
	var falling := meteor.landing_left > 0
	meteor.step(delta)
	if falling and meteor.landing_left == 0.0:
		host._feedback.fortune_burst(meteor.global_position, 3.0)
	if meteor.life_left <= 0.0:
		_remove_meteor()


func _claim_meteor() -> void:
	if not is_instance_valid(meteor):
		return
	var rarity := meteor.rarity
	_remove_meteor()
	stones_destroyed += 1
	host._award_gold(roundi(fortune.value("chaos_reward", [64, 105, 155][rarity])))
	stone += 4 + rarity * 3
	progress.earn(32 + rarity * 18)
	if rarity > 0:
		_drop_gear(rarity)
	host.announcement.emit("Chaos Stone shattered · treasure recovered")


func _remove_meteor() -> void:
	if _ordered == meteor:
		cancel_order()
	meteor.queue_free()
	meteor = null


func _drop_gear(rarity: int) -> void:
	var choices: Array[Dictionary] = []
	for item in CONTENT.gear:
		if equipment[int(item.slot)].is_empty() and (item.rarity == "Epic" or (rarity == 1 and item.rarity == "Rare")):
			choices.append(item)
	if not choices.is_empty():
		var item := choices[_rng.randi_range(0, choices.size() - 1)].duplicate()
		item["paid"] = floori(float(item.price) * 0.5)
		equipment[int(item.slot)] = item
		refresh_stats()


func _step_interaction(delta: float) -> void:
	if not is_instance_valid(_ordered) or not _ordered.visible:
		cancel_order()
		return
	if _distance(_ordered.global_position, hero.global_position) > 2.3:
		return
	_work += delta * (2.1 if _ordered.kind == WildernessSite.Kind.METEOR else 0.72)
	if _work < 1.0:
		return
	_work -= 1.0
	var site := _ordered
	if site.kind == WildernessSite.Kind.METEOR:
		if not _guarded:
			_guarded = true
			for i in range(1 + site.rarity):
				host.spawn_roaming(GUARD, site.global_position + Vector3(0, 0, 2.5 + i * 1.2))
		host._feedback.attack_at(hero.global_position, site.global_position)
		site.health.take_damage(maxi(hero.attack_damage, hero.effective_damage), hero)
	else:
		gather_credit(site.kind, site.harvest())


func _on_progress() -> void:
	if progress.level > _last_level:
		draft_tokens += progress.level - _last_level
		_last_level = progress.level
		host.announcement.emit("Level %d · spend an attribute point and draft an ability" % progress.level)


func _step_zones(delta: float) -> void:
	for i in range(_zones.size() - 1, -1, -1):
		var zone := _zones[i]
		zone.time = float(zone.time) - delta
		if zone.time > 0.0:
			continue
		if zone.kind == "guardian":
			var target := _nearest(zone.at, zone.radius)
			if target != null:
				host._feedback.attack_at(zone.at + Vector3.UP, target.global_position, Color("#b5e9d8"))
				_hit(target, zone.damage)
		else:
			_blast(zone.at, zone.radius, zone.damage)
		zone.left = int(zone.left) - 1
		zone.time = 0.7
		if zone.left <= 0:
			if is_instance_valid(zone.marker):
				zone.marker.queue_free()
			_zones.remove_at(i)


func _blast(point: Vector3, radius: float, damage: int, slow := false) -> void:
	host._feedback.fortune_burst(point, radius)
	var hits := 0
	for node in host.get_node("Enemies").get_children():
		var enemy := node as SurvivalEnemy
		if enemy.health.is_alive() and _distance(point, enemy.global_position) <= radius:
			if slow:
				enemy.apply_slow(0.55, 2.8)
			_hit(enemy, damage)
			hits += 1
			if hits >= 14:
				break


func _nearest(point: Vector3, radius: float, excluded: Array[SurvivalEnemy] = []) -> SurvivalEnemy:
	var best := radius
	var found: SurvivalEnemy
	for node in host.get_node("Enemies").get_children():
		var enemy := node as SurvivalEnemy
		var distance := _distance(point, enemy.global_position)
		if distance <= best and enemy.health.is_alive() and enemy not in excluded:
			found = enemy
			best = distance
	return found


func _chain(target: SurvivalEnemy, damage: int) -> void:
	var seen: Array[SurvivalEnemy] = []
	var origin := hero.global_position
	for i in 3:
		if target == null:
			break
		seen.append(target)
		host._feedback.attack_at(origin, target.global_position, Color("#bbcbff"))
		origin = target.global_position
		_hit(target, maxi(1, roundi(damage * pow(0.74, i))))
		target = _nearest(origin, 4.0, seen)


func _resolve_attack(target: SurvivalEnemy, amount: int) -> void:
	var critical: bool = _rng.randf() < clampf(fortune.value("crit_chance", 0.05), 0.0, 0.80)
	if critical:
		amount = roundi(amount * fortune.value("crit_damage", 1.65))
	amount = roundi(amount * fortune.value("curse_power", 1.0)) if fortune.curse.get("id", "skip") != "skip" else amount
	var before := target.health.current_health
	target.health.take_damage(amount, hero)
	hero.health.heal(roundi((before - target.health.current_health) * clampf(fortune.value("lifesteal", 0.0), 0.0, 0.65)))
	if critical and fortune.value("crit_lightning", 0.0) > 0.0:
		var next := _nearest(target.global_position, 4.0, [target])
		if next != null:
			host._feedback.attack_at(target.global_position, next.global_position, Color("#cac9ff"))
			_hit(next, roundi(amount * fortune.value("crit_lightning", 0.0)))
	if fortune.value("extra_projectile", 0.0) > 0.0:
		var next := _nearest(target.global_position, 3.4, [target])
		if next != null:
			_hit(next, roundi(amount * fortune.value("extra_projectile", 0.0)))


func _hit(target: SurvivalEnemy, amount: int) -> int:
	var before := target.health.current_health
	target.health.take_damage(amount, hero, CombatHealth.DamageKind.MAGICAL)
	return before - target.health.current_health


func _distance(a: Vector3, b: Vector3) -> float:
	return (a - b).slide(Vector3.UP).length()

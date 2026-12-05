class_name ConstructionService
extends Node3D

signal placed(building: DefenseBuilding)
signal removed(building: DefenseBuilding)
signal shot(origin: Vector3, destination: Vector3, kind: BuildingDefinition.Kind, color: Color)

const BUILDING_SCENE := preload("res://scenes/defense_building.tscn")

@export_range(0.0, 1.0) var sell_fraction := 0.65
@export_range(0.0, 1.0) var repair_fraction := 0.55

var grid := DefenseGrid.new()
var enabled := true
var fortune: FortuneRun
var material_discount: Callable
var material_payment: Callable
var _catalog: Array[BuildingDefinition]
var _hero: Node3D
var _balance: Callable
var _change_gold: Callable


func configure(catalog: Array[BuildingDefinition], hero: Node3D, balance: Callable, change_gold: Callable) -> void:
	_catalog = catalog
	_hero = hero
	_balance = balance
	_change_gold = change_gold


func can_place(definition: BuildingDefinition, anchor: Vector2i) -> bool:
	return enabled and definition in _catalog and _affords(price_for(definition)) \
		and grid.fits(Rect2i(anchor, definition.footprint), _hero.global_position)


func place(definition: BuildingDefinition, anchor: Vector2i) -> DefenseBuilding:
	if not can_place(definition, anchor):
		return null
	var building := BUILDING_SCENE.instantiate() as DefenseBuilding
	var price := price_for(definition)
	var use_materials := price < _gold_price(definition)
	building.fortune = fortune
	building.configure(definition, Rect2i(anchor, definition.footprint), price)
	add_child(building)
	building.global_position = grid.center(building.footprint)
	grid.update_occupancy(building, true)
	building.health.died.connect(_remove.bind(building))
	building.shot.connect(shot.emit)
	if use_materials:
		material_payment.call(definition)
	_change_gold.call(-price)
	placed.emit(building)
	return building


func price_for(definition: BuildingDefinition) -> int:
	var cost := _gold_price(definition)
	return cost - int(material_discount.call(definition, cost)) if material_discount.is_valid() else cost


func _gold_price(definition: BuildingDefinition) -> int:
	return ceili(fortune.value("construction_cost", definition.cost)) if fortune != null else definition.cost


func upgrade(building: DefenseBuilding) -> bool:
	if not _owns_live(building) or not building.can_upgrade():
		return false
	var price := building.upgrade_cost()
	if not _affords(price):
		return false
	building.upgrade()
	_change_gold.call(-price)
	return true


func repair_cost(building: DefenseBuilding) -> int:
	var missing := building.health.max_health - building.health.current_health
	if missing <= 0:
		return 0
	return maxi(1, ceili(building.invested_gold * repair_fraction * float(missing) / building.health.max_health))


func repair(building: DefenseBuilding) -> bool:
	if not _owns_live(building):
		return false
	var price := repair_cost(building)
	if price == 0 or not _affords(price):
		return false
	building.health.heal(building.health.max_health)
	_change_gold.call(-price)
	return true


func sell_value(building: DefenseBuilding) -> int:
	return floori(building.invested_gold * sell_fraction)


func sell(building: DefenseBuilding) -> bool:
	if not _owns_live(building):
		return false
	var value := sell_value(building)
	_remove(building)
	_change_gold.call(value)
	return true


func step(delta: float, enemies: Array[Node]) -> void:
	for node in get_children():
		var building := node as DefenseBuilding
		if not building.is_queued_for_deletion():
			building.step(delta, enemies)


func _affords(price: int) -> bool:
	return _balance.is_valid() and price >= 0 and int(_balance.call()) >= price


func _owns_live(building: DefenseBuilding) -> bool:
	return enabled and is_instance_valid(building) and building.get_parent() == self \
		and not building.is_queued_for_deletion() and building.health.is_alive()


func _remove(building: DefenseBuilding) -> void:
	if building.is_queued_for_deletion():
		return
	grid.update_occupancy(building, false)
	building.hide()
	building.queue_free()
	removed.emit(building)

class_name DefenseGrid
extends RefCounted

class Route:
	var revision := -1
	var goal := Vector2i(-1000, -1000)
	var breach := false
	var cells: Array[Vector2i] = []
	var index := 0

const CELL_SIZE := 2.0
const BUILD_AREA := Rect2i(-5, -6, 11, 8)
const ARENA := Rect2i(-21, -21, 42, 42)
const CORE_AREA := Rect2i(-4, -4, 3, 3)

var revision := 0
var _occupied: Dictionary[Vector2i, DefenseBuilding] = {}
var _walk := AStarGrid2D.new()
var _breach := AStarGrid2D.new()


func _init() -> void:
	for grid in [_walk, _breach]:
		grid.region = ARENA
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()


func cell_at(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / CELL_SIZE), floori(point.z / CELL_SIZE))


func center(area: Rect2i) -> Vector3:
	var midpoint := Vector2(area.position) + Vector2(area.size) * 0.5
	return Vector3(midpoint.x * CELL_SIZE, 0.0, midpoint.y * CELL_SIZE)


func building_at(point: Vector3) -> DefenseBuilding:
	return _occupied.get(cell_at(point))


func fits(area: Rect2i, hero_position: Vector3) -> bool:
	if not area.has_area() or not BUILD_AREA.encloses(area) or area.intersects(CORE_AREA):
		return false
	var hero := Vector2(hero_position.x, hero_position.z) / CELL_SIZE
	if Rect2(Vector2(area.position), Vector2(area.size)).grow(0.25).has_point(hero):
		return false
	for x in range(area.position.x, area.end.x):
		for z in range(area.position.y, area.end.y):
			if _occupied.has(Vector2i(x, z)):
				return false
	return true


func update_occupancy(building: DefenseBuilding, occupied: bool) -> void:
	var area := building.footprint
	for x in range(area.position.x, area.end.x):
		for z in range(area.position.y, area.end.y):
			var cell := Vector2i(x, z)
			if occupied:
				_occupied[cell] = building
			else:
				_occupied.erase(cell)
			_walk.set_point_solid(cell, occupied)
			_breach.set_point_weight_scale(cell, 32.0 if occupied else 1.0)
	revision += 1


func has_buildings() -> bool:
	return not _occupied.is_empty()


func clear_line(origin: Vector3, destination: Vector3) -> bool:
	if _occupied.is_empty():
		return true
	var samples := maxi(1, ceili(Vector2(destination.x - origin.x, destination.z - origin.z).length() / 0.26))
	for i in range(1, samples + 1):
		if building_at(origin.lerp(destination, float(i) / samples)) != null:
			return false
	return true


func waypoint(origin: Vector3, destination: Vector3, route: Route, allow_breach := false) -> Vector3:
	var target := cell_at(destination).clamp(ARENA.position, ARENA.end - Vector2i.ONE)
	# Straight segments are only sampled when the destination or current cell changes.
	var source := cell_at(origin).clamp(ARENA.position, ARENA.end - Vector2i.ONE)
	if route.revision != revision or route.goal != target:
		route.revision = revision
		route.goal = target
		route.breach = false
		route.cells = _walk.get_id_path(source, target, not allow_breach)
		if route.cells.is_empty() and allow_breach:
			route.cells = _breach.get_id_path(source, target)
			route.breach = true
		route.index = 1

	if route.cells.size() <= route.index:
		return origin if building_at(destination) != null else destination

	var next := center(Rect2i(route.cells[route.index], Vector2i.ONE))
	next.y = origin.y
	if origin.distance_squared_to(next) <= 0.028 and route.index + 1 < route.cells.size():
		route.index += 1
		next = center(Rect2i(route.cells[route.index], Vector2i.ONE))
		next.y = origin.y
	elif route.index + 1 == route.cells.size() and route.cells[route.index] == target and not route.breach:
		# Enter the final cell at its center before turning toward an off-center goal.
		if source == target:
			return destination
	return next

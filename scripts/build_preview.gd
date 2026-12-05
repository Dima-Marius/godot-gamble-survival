class_name BuildPreview
extends Node3D

var _ghost := MeshInstance3D.new()
var _grid := MeshInstance3D.new()
var _material := StandardMaterial3D.new()


func _ready() -> void:
	var mesh := ImmediateMesh.new()
	var area := DefenseGrid.BUILD_AREA
	var scale := DefenseGrid.CELL_SIZE
	var line_material := StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.vertex_color_use_as_albedo = true
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, line_material)
	for x in range(area.position.x, area.end.x + 1):
		var color := Color(0.82, 0.81, 0.64, 0.54 if x in [area.position.x, area.end.x] else 0.22)
		_line(mesh, Vector3(x * scale, 0.045, area.position.y * scale), Vector3(x * scale, 0.045, area.end.y * scale), color)
	for z in range(area.position.y, area.end.y + 1):
		var color := Color(0.82, 0.81, 0.64, 0.54 if z in [area.position.y, area.end.y] else 0.22)
		_line(mesh, Vector3(area.position.x * scale, 0.045, z * scale), Vector3(area.end.x * scale, 0.045, z * scale), color)
	mesh.surface_end()
	_grid.mesh = mesh
	_grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grid)

	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var footprint := BoxMesh.new()
	_ghost.mesh = footprint
	_ghost.material_override = _material
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ghost)
	hide()


func show_cell(center: Vector3, size: Vector2i, valid: bool) -> void:
	var box := _ghost.mesh as BoxMesh
	box.size = Vector3(size.x * DefenseGrid.CELL_SIZE - 0.08, 0.15, size.y * DefenseGrid.CELL_SIZE - 0.08)
	_ghost.global_position = center + Vector3.UP * 0.12
	_material.albedo_color = Color("#58ef8778") if valid else Color("#ff50417d")
	show()


func _line(mesh: ImmediateMesh, a: Vector3, b: Vector3, color: Color) -> void:
	mesh.surface_set_color(color)
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)

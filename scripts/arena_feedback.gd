class_name ArenaFeedback
extends Node3D

const BAR_SHADER := preload("res://scenes/health_bar.gdshader")
const MAX_POPUPS_PER_TICK := 18
const MAX_BURST_RINGS_PER_TICK := 6

var _effect_tick := -1
var _popup_count := 0
var _ring_count := 0
var _burst_mesh: TorusMesh


func watch_health(
	actor: MeshInstance3D, health: CombatHealth, height: float, width: float, color: Color
) -> void:
	var bar := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, 0.27 if width > 2.0 else 0.15)
	bar.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = BAR_SHADER
	material.set_shader_parameter("fill_color", color)
	bar.material_override = material
	bar.position.y = height
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(bar)
	health.changed.connect(_set_health_fraction.bind(material))
	_set_health_fraction(health.current_health, health.max_health, material)

	var flash := StandardMaterial3D.new()
	flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash.albedo_color = Color(1.0, 0.84, 0.73, 0.0)
	actor.material_overlay = flash
	var current_flash: Array[Tween] = [null]
	health.damaged.connect(
		func(amount: int) -> void:
			if current_flash[0] != null:
				current_flash[0].kill()
			flash.albedo_color.a = 0.84
			current_flash[0] = actor.create_tween()
			current_flash[0].tween_property(flash, "albedo_color:a", 0.0, 0.16)
			_popup("−%d" % amount, actor.global_position + Vector3.UP * (height + 0.34), color.lightened(0.36))
	)


func attack_at(origin: Vector3, destination: Vector3, color := Color("#c2eaff"), width := 0.09) -> void:
	var direction := destination - origin
	if direction.slide(Vector3.UP).length_squared() < 0.0001:
		direction = Vector3.FORWARD * 0.35
	var slash := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, width, direction.length())
	slash.mesh = mesh
	slash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	slash.material_override = material
	add_child(slash)
	slash.global_position = origin + direction * 0.5
	slash.look_at(slash.global_position + direction)
	var tween := slash.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.14)
	tween.tween_callback(slash.queue_free)


func tower_shot(origin: Vector3, destination: Vector3, kind: BuildingDefinition.Kind, color: Color) -> void:
	attack_at(origin, destination, color.lightened(0.30), 0.15 if kind == BuildingDefinition.Kind.CANNON else 0.07)
	if kind == BuildingDefinition.Kind.ARCANE:
		var projectile := MeshInstance3D.new()
		var crystal := PrismMesh.new()
		crystal.size = Vector3(0.22, 0.27, 0.22)
		projectile.mesh = crystal
		projectile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = color.lightened(0.40)
		projectile.material_override = glow
		add_child(projectile)
		projectile.global_position = origin
		var flight := projectile.create_tween()
		flight.tween_property(projectile, "global_position", destination, 0.17)
		flight.tween_callback(projectile.queue_free)

	if kind == BuildingDefinition.Kind.CANNON:
		var blast := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.42
		sphere.height = 0.84
		blast.mesh = sphere
		blast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color("#ffa965ba")
		blast.material_override = material
		add_child(blast)
		blast.global_position = destination
		var tween := blast.create_tween().set_parallel()
		tween.tween_property(blast, "scale", Vector3.ONE * 3.5, 0.22)
		tween.tween_property(material, "albedo_color:a", 0.0, 0.22)
		tween.chain().tween_callback(blast.queue_free)


func gold_at(amount: int, origin: Vector3) -> void:
	if amount > 0:
		_popup("+%d g" % amount, origin + Vector3(0.45, 0.95, 0.0), Color("#ffd079"))


func fortune_burst(origin: Vector3, radius: float) -> void:
	_update_effect_budget()
	if _ring_count >= MAX_BURST_RINGS_PER_TICK:
		return
	_ring_count += 1
	if _burst_mesh == null:
		_burst_mesh = TorusMesh.new()
		_burst_mesh.inner_radius = 0.94
		_burst_mesh.outer_radius = 1.0
		_burst_mesh.rings = 16
		_burst_mesh.ring_segments = 5

	var ring := MeshInstance3D.new()
	ring.mesh = _burst_mesh
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("#e995586c")
	ring.material_override = material
	add_child(ring)
	ring.global_position = Vector3(origin.x, 0.12, origin.z)
	ring.scale = Vector3.ONE * radius * 0.20
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3.ONE * radius, 0.24)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.24)
	tween.chain().tween_callback(ring.queue_free)


func mark_danger(point: Vector3, radius: float, delay: float) -> void:
	if delay <= 0.0:
		fortune_burst(point, radius)
		return
	var marker := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = radius - 0.11
	ring.outer_radius = radius
	ring.rings = 27
	ring.ring_segments = 5
	marker.mesh = ring
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("#e56c55")
	marker.material_override = glow
	add_child(marker)
	marker.global_position = Vector3(point.x, 0.14, point.z)
	var wait := marker.create_tween()
	wait.tween_interval(delay)
	wait.tween_callback(marker.queue_free)


func _set_health_fraction(current: int, maximum: int, material: ShaderMaterial) -> void:
	material.set_shader_parameter("health_fraction", float(current) / float(maximum))


func _popup(message: String, origin: Vector3, color: Color) -> void:
	_update_effect_budget()
	if _popup_count >= MAX_POPUPS_PER_TICK:
		return
	_popup_count += 1
	var label := Label3D.new()
	label.text = message
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 34
	label.outline_size = 8
	label.pixel_size = 0.011
	label.modulate = color
	add_child(label)
	label.global_position = origin
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "global_position:y", origin.y + 0.8, 0.62)
	tween.tween_property(label, "modulate:a", 0.0, 0.42).set_delay(0.20)
	tween.tween_property(label, "outline_modulate:a", 0.0, 0.42).set_delay(0.20)
	tween.chain().tween_callback(label.queue_free)


func _update_effect_budget() -> void:
	var tick := Engine.get_physics_frames()
	if tick != _effect_tick:
		_effect_tick = tick
		_popup_count = 0
		_ring_count = 0

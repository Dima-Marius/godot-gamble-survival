class_name ArenaFeedback
extends Node3D

const BAR_SHADER := preload("res://scenes/health_bar.gdshader")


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


func attack_at(origin: Vector3, destination: Vector3) -> void:
	var direction := destination - origin
	if direction.slide(Vector3.UP).length_squared() < 0.0001:
		direction = Vector3.FORWARD * 0.35
	var slash := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, direction.length())
	slash.mesh = mesh
	slash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("#c2eaff")
	slash.material_override = material
	add_child(slash)
	slash.global_position = origin + direction * 0.5
	slash.look_at(slash.global_position + direction)
	var tween := slash.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.14)
	tween.tween_callback(slash.queue_free)


func gold_at(amount: int, origin: Vector3) -> void:
	if amount > 0:
		_popup("+%d g" % amount, origin + Vector3(0.45, 0.95, 0.0), Color("#ffd079"))


func _set_health_fraction(current: int, maximum: int, material: ShaderMaterial) -> void:
	material.set_shader_parameter("health_fraction", float(current) / float(maximum))


func _popup(message: String, origin: Vector3, color: Color) -> void:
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

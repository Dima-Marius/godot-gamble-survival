extends Camera3D

@export var pan_speed: float = 15.0

const ZOOM_STEP := 2.0
const MIN_SIZE := 10.0
const MAX_SIZE := 40.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				size = maxf(MIN_SIZE, size - ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				size = minf(MAX_SIZE, size + ZOOM_STEP)


func _process(delta: float) -> void:
	var right := global_basis.x.slide(Vector3.UP).normalized()
	var forward := (-global_basis.z).slide(Vector3.UP).normalized()
	var direction := Vector3.ZERO

	if Input.is_key_pressed(KEY_LEFT):
		direction -= right
	if Input.is_key_pressed(KEY_RIGHT):
		direction += right
	if Input.is_key_pressed(KEY_UP):
		direction += forward
	if Input.is_key_pressed(KEY_DOWN):
		direction -= forward

	position += direction.normalized() * pan_speed * delta
	position.x = clampf(position.x, -24.0, 60.0)
	position.z = clampf(position.z, -24.0, 60.0)

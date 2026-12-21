extends Camera3D
## Free-flying demo camera. Hold the right mouse button to look; WASD to move, Q and E for down
## and up, Shift to go faster.

const SPEED := 6.0
const LOOK := 0.003


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * LOOK
		rotation.x = clampf(rotation.x - event.relative.y * LOOK, -1.5, 1.5)


func _process(delta: float) -> void:
	var move := Vector3(_axis(KEY_A, KEY_D), 0.0, _axis(KEY_W, KEY_S))
	var fast := 4.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
	position += (basis * move + Vector3.UP * _axis(KEY_Q, KEY_E)) * SPEED * fast * delta


func _axis(minus: Key, plus: Key) -> float:
	return float(Input.is_physical_key_pressed(plus)) - float(Input.is_physical_key_pressed(minus))

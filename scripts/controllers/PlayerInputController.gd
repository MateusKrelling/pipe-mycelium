class_name PlayerInputController
extends Node
## Captura inputs do jogador e cede/retoma controle instantaneamente (Dual Mode).

signal manual_input_detected()
signal interact_requested()
signal attack_requested(direction: Vector3)
signal dash_requested(direction: Vector3)
signal bucket_call_requested()

var move_vector: Vector3 = Vector3.ZERO
var last_facing: Vector3 = Vector3.RIGHT


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_mode"):
		GameState.toggle_manual_mode()
		return

	if event.is_action_pressed("interact"):
		_activate_manual()
		interact_requested.emit()
	elif event.is_action_pressed("attack"):
		_activate_manual()
		attack_requested.emit(last_facing)
	elif event.is_action_pressed("dash"):
		_activate_manual()
		dash_requested.emit(last_facing)
	elif event.is_action_pressed("call_bucket"):
		bucket_call_requested.emit()


func _physics_process(_delta: float) -> void:
	var input_2d: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	move_vector = Vector3(input_2d.x, 0.0, input_2d.y)
	if move_vector.length_squared() > 0.01:
		move_vector = move_vector.normalized()
		last_facing = move_vector
		if not GameState.is_manual_mode:
			_activate_manual()


func _activate_manual() -> void:
	if not GameState.is_manual_mode:
		GameState.set_manual_mode(true)
	manual_input_detected.emit()

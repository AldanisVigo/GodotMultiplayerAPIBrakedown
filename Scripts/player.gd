# Author: Aldanis Vigo <aldanisvigo@gmail.com>

extends Sprite2D

var target_rotation_y: float
var last_sent_pos: Vector2
var last_sent_rot_y: float

func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	last_sent_pos = global_position
	last_sent_rot_y = rotation


func _physics_process(delta: float) -> void:
	# Only move if we own this player
	if not is_multiplayer_authority():
		return

	var input_dir = Vector2.ZERO
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1
	if Input.is_action_pressed("move_up"):
		input_dir.y -= 1
	if Input.is_action_pressed("move_down"):
		input_dir.y += 1

	if input_dir != Vector2.ZERO:
		translate(input_dir.normalized())

	_try_sync()


func _try_sync() -> void:
	if global_position.distance_to(last_sent_pos) > 1.0 or abs(rotation - last_sent_rot_y) > 0.03:
		rpc("sync_transform", global_position, rotation)
		last_sent_pos = global_position
		last_sent_rot_y = rotation


@rpc("any_peer", "unreliable_ordered")
func sync_transform(remote_pos: Vector2, remote_rot: float) -> void:
	print("Received sync transform request.")
	if is_multiplayer_authority():
		return
	global_position = global_position.lerp(remote_pos, 0.3)
	rotation = lerp_angle(rotation, remote_rot, 0.3)

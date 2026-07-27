extends Camera3D
class_name LerpCamera

## Attach directly to your Camera3D. Set `target_position` and either
## `target_look_at` (point to look at) or `target_rotation` (raw euler)
## from ANY other script — this just eases toward whatever you last set,
## every frame, until it arrives. No need to call anything else.
##
## Example from another script:
##   $Camera3D.target_position = Vector3(10, 5, -14)
##   $Camera3D.target_look_at = plug_socket.global_position
##
## To snap instantly instead of easing (e.g. on scene load), call
## snap_to_target() right after setting the target vars.

@export var position_lerp_speed: float = 4.0   # higher = snappier
@export var rotation_lerp_speed: float = 4.0
@export var use_look_at: bool = true            # true: aim via target_look_at
												  # false: aim via target_rotation

var target_position: Vector3
var target_look_at: Vector3
var target_rotation: Vector3  # euler, degrees — only used if use_look_at = false

var _target_basis: Basis


func _ready() -> void:
	target_position = global_position
	target_look_at = global_position + -global_transform.basis.z
	target_rotation = rotation_degrees


func _process(delta: float) -> void:
	var pos_t: float = 1.0 - exp(-position_lerp_speed * delta)
	var rot_t: float = 1.0 - exp(-rotation_lerp_speed * delta)

	global_position = global_position.lerp(target_position, pos_t)

	if use_look_at:
		if global_position.distance_to(target_look_at) > 0.001:
			var desired: Transform3D = global_transform.looking_at(target_look_at, Vector3.UP)
			global_transform.basis = global_transform.basis.slerp(desired.basis, rot_t)
	else:
		var current_rot := rotation_degrees
		rotation_degrees = current_rot.lerp(target_rotation, rot_t)


## Jumps straight to the current target values, no easing. Call after
## setting target_position/target_look_at/target_rotation if you want
## an instant cut instead of a smooth transition.
func snap_to_target() -> void:
	global_position = target_position
	if use_look_at:
		global_transform = global_transform.looking_at(target_look_at, Vector3.UP)
	else:
		rotation_degrees = target_rotation

extends Node3D
class_name GlassCover

## Attach to the hinge wrapper Node3D (see setup notes) — the mesh should
## be a child of THIS node, offset so the hinge edge sits at this node's
## local origin.

@export var open_angle_degrees: float = 100.0  # how far it swings open
@export var open_duration: float = 1.2  # bump this up further for an even slower swing
@export var hinge_axis: Vector3 = Vector3.RIGHT  # which local axis it
													# rotates around — X is
													# common for a "flip up"
													# cover; use Vector3.UP
													# for a "swing sideways"
													# cover instead

var _is_open := false


func open() -> void:
	if _is_open:
		return
	_is_open = true
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)   # smooth, no overshoot — gradual
	tween.set_ease(Tween.EASE_IN_OUT)   # slow start, slow finish, feels
										 # more like a real hinge lifting
	var target_rot: Vector3 = hinge_axis * open_angle_degrees
	tween.tween_property(self, "rotation_degrees", target_rot, open_duration)


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation_degrees", Vector3.ZERO, open_duration)

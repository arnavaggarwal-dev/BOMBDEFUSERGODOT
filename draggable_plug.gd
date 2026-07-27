extends Node3D
class_name DraggablePlug

## Attach to a wrapper Node3D that is the PARENT of your imported plug .obj.
## Add a CollisionObject3D (Area3D or StaticBody3D) as a child with a
## CollisionShape3D roughly matching the plug so it's clickable — set
## `input_ray_pickable = true` on it.
##
## Dragging is locked to the XZ plane — Y never changes. Make sure the
## plug's starting Y position already matches the socket's Y in the
## editor, since this script will never move it vertically.

@export var camera: Camera3D
@export var locked := false  # set true once plugged in, to stop further drag
@export var drag_sensitivity: float = 0.01  # world units per pixel of mouse motion

var _dragging := false
var _last_mouse_pos := Vector2.ZERO

signal drag_started
signal drag_ended


func _ready() -> void:
	for child in get_children():
		if child is CollisionObject3D:
			child.input_event.connect(_on_input_event)


func _on_input_event(_camera, event: InputEvent, _position: Vector3, _normal, _shape_idx) -> void:
	if locked:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_last_mouse_pos = get_viewport().get_mouse_position()
			emit_signal("drag_started")
		else:
			_dragging = false
			emit_signal("drag_ended")


func _process(_delta: float) -> void:
	if not _dragging or locked or not camera:
		return

	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dragging = false
		emit_signal("drag_ended")
		return

	var mouse_pos := get_viewport().get_mouse_position()
	var mouse_delta: Vector2 = mouse_pos - _last_mouse_pos
	_last_mouse_pos = mouse_pos

	# XZ-plane dragging: Y is never touched, so the plug slides flat
	# like it's on a table. Camera right/forward are flattened onto
	# the XZ plane so horizontal/vertical mouse motion still feels
	# relative to how you're looking at the scene.
	var right: Vector3 = camera.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()

	var forward: Vector3 = -camera.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()

	var move: Vector3 = right * mouse_delta.x * drag_sensitivity \
		+ forward * -mouse_delta.y * drag_sensitivity
	global_position += Vector3(move.x, 0.0, move.z)


## Call externally (e.g. on release near the wrong socket) to bounce
## the plug back if you want a "wrong socket" penalty feel.
func release_drag() -> void:
	_dragging = false

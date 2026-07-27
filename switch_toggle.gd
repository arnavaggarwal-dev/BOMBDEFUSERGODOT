extends Node3D
class_name SwitchToggle

## Structure per switch:
##   SwitchToggle (this script, on the outer Node3D)
##     - HingeArm (Node3D, position 0,0,0) — assign to lever_pivot below
##         - LeverMesh (MeshInstance3D, capsule) — offset OUTWARD from
##           HingeArm's origin, like a lever arm. Rotating HingeArm swings
##           this mesh around Switch1's origin correctly.
##     - LED (MeshInstance3D, capsule) — separate small indicator light,
##       stays fixed, does NOT go under HingeArm
##     - Area3D + CollisionShape3D — click target, input_ray_pickable on
##
## Assign lever_pivot (= HingeArm) and led_mesh in the Inspector. The
## orchestrator (SwitchSequenceGame) calls set_led()/set_interactive()/
## reset() on this directly — you don't need to wire anything else by hand.

@export var lever_pivot: Node3D  # rotate THIS on flip — should be an empty
								   # Node3D sitting at Switch1's origin,
								   # with your visible mesh as ITS CHILD,
								   # offset outward like a lever arm. Do
								   # NOT assign the mesh itself here —
								   # rotating a node always spins around
								   # its own origin, not the parent's.
@export var led_mesh: MeshInstance3D
@export var toggle_rotation_degrees: float = 40.0
@export var toggle_axis: Vector3 = Vector3.RIGHT
@export var led_off_color: Color = Color(0.25, 0.25, 0.25)
@export var led_on_color: Color = Color(0.2, 1.0, 0.2)
@export var led_glow_energy: float = 4.0

signal pressed(switch: SwitchToggle)
signal toggled(switch: SwitchToggle, is_on: bool)

var _flipped := false
var _interactive := false
var _led_mat: StandardMaterial3D


func _ready() -> void:
	_connect_collision_objects(self)

	if led_mesh:
		_led_mat = led_mesh.get_surface_override_material(0)
		if not _led_mat:
			_led_mat = StandardMaterial3D.new()
			led_mesh.set_surface_override_material(0, _led_mat)
		_led_mat.albedo_color = led_off_color
		_led_mat.emission_enabled = false


## Recursively finds any CollisionObject3D descendant (however deeply
## nested — e.g. under HingeArm) and wires up its input_event, instead
## of only checking direct children.
func _connect_collision_objects(node: Node) -> void:
	for child in node.get_children():
		if child is CollisionObject3D:
			child.input_event.connect(_on_input_event)
		_connect_collision_objects(child)


func _on_input_event(_camera, event: InputEvent, _pos: Vector3, _normal, _idx) -> void:
	if not _interactive:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		flip()
		emit_signal("pressed", self)


func set_interactive(value: bool) -> void:
	_interactive = value


## Rotates the lever pivot between its two positions.
func flip() -> void:
	_flipped = not _flipped
	var target_deg: Vector3 = toggle_axis * (toggle_rotation_degrees if _flipped else 0.0)
	if lever_pivot:
		var tween := create_tween()
		tween.tween_property(lever_pivot, "rotation_degrees", target_deg, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	emit_signal("toggled", self, _flipped)


func is_flipped() -> bool:
	return _flipped


## Sets the LED glowing green (true) or back to its normal unlit
## albedo (false). This is what both the sequence-flashing and the
## correct/incorrect feedback drive.
func set_led(on: bool) -> void:
	if not _led_mat:
		return
	if on:
		_led_mat.albedo_color = led_on_color
		_led_mat.emission_enabled = true
		_led_mat.emission = led_on_color
		_led_mat.emission_energy_multiplier = led_glow_energy
	else:
		_led_mat.albedo_color = led_off_color
		_led_mat.emission_enabled = false


## Resets lever position and LED to their starting state — called by
## the orchestrator at the start of each round.
func reset() -> void:
	_flipped = false
	if lever_pivot:
		lever_pivot.rotation_degrees = Vector3.ZERO
	set_led(false)

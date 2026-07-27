extends Node3D
class_name VerletCable

## Attach this to a Node3D. It draws + simulates a rope between a fixed
## anchor point and a moving target (your plug object), with gravity sag.
## Drop your plug .tscn/.obj as a child scene, assign it to `plug_node`,
## and drag it around with the mouse (or your own drag script) — the wire
## will follow.

@export var anchor_node: Node3D          # fixed socket point on the panel
@export var plug_node: Node3D            # the loose plug end (moves)
@export var segment_count: int = 10
@export var cable_radius: float = 0.015
@export var gravity: float = 9.8
@export var constraint_iterations: int = 4
@export var slack: float = 1.15          # >1 = rope hangs looser than a straight line

var points: Array[Vector3] = []
var prev_points: Array[Vector3] = []
var segment_length: float = 0.1

var mesh_instance: MeshInstance3D
var _initialized := false


func _ready() -> void:
	mesh_instance = MeshInstance3D.new()
	add_child(mesh_instance)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.1, 0.1)
	mat.roughness = 0.6
	mesh_instance.material_override = mat


func _init_points() -> void:
	if not anchor_node or not plug_node:
		return
	var start := anchor_node.global_position
	var end := plug_node.global_position
	var straight_len := start.distance_to(end)
	segment_length = (straight_len * slack) / float(segment_count - 1)

	points.clear()
	prev_points.clear()
	for i in range(segment_count):
		var t := float(i) / float(segment_count - 1)
		var p := start.lerp(end, t)
		points.append(p)
		prev_points.append(p)
	_initialized = true


func _physics_process(delta: float) -> void:
	if not anchor_node or not plug_node:
		return
	if not _initialized:
		_init_points()
		return

	# Recompute rest length in case the plug moved far (keeps cable from
	# stretching to infinity or going rigid when yanked).
	var straight_len: float = anchor_node.global_position.distance_to(plug_node.global_position)
	segment_length = max((straight_len * slack) / float(segment_count - 1), 0.001)

	_simulate(delta)
	_apply_constraints()
	_update_mesh()


func _simulate(delta: float) -> void:
	for i in range(1, points.size() - 1):
		var current := points[i]
		var velocity := current - prev_points[i]
		var next_pos := current + velocity + Vector3(0, -gravity, 0) * delta * delta
		prev_points[i] = current
		points[i] = next_pos

	# lock both ends to their live target positions every frame
	points[0] = anchor_node.global_position
	prev_points[0] = points[0]
	points[points.size() - 1] = plug_node.global_position
	prev_points[points.size() - 1] = points[points.size() - 1]


func _apply_constraints() -> void:
	for _iter in range(constraint_iterations):
		for i in range(points.size() - 1):
			var a := points[i]
			var b := points[i + 1]
			var delta_vec := b - a
			var dist := delta_vec.length()
			if dist < 0.0001:
				continue
			var diff := (dist - segment_length) / dist
			var offset := delta_vec * 0.5 * diff

			# keep endpoints pinned; only move free interior points
			if i != 0:
				points[i] += offset
			if i + 1 != points.size() - 1:
				points[i + 1] -= offset


func _update_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var radial_segments := 6
	var rings: Array[Array] = []

	for i in range(points.size()):
		var forward: Vector3
		if i == 0:
			forward = (points[1] - points[0]).normalized()
		elif i == points.size() - 1:
			forward = (points[i] - points[i - 1]).normalized()
		else:
			forward = (points[i + 1] - points[i - 1]).normalized()

		var up := Vector3.UP
		if abs(forward.dot(up)) > 0.99:
			up = Vector3.RIGHT
		var right := forward.cross(up).normalized()
		up = right.cross(forward).normalized()

		var ring: Array[Vector3] = []
		for j in range(radial_segments):
			var angle := TAU * float(j) / float(radial_segments)
			var offset := (right * cos(angle) + up * sin(angle)) * cable_radius
			ring.append(points[i] + offset - global_position)
		rings.append(ring)

	for i in range(rings.size() - 1):
		var ring_a: Array = rings[i]
		var ring_b: Array = rings[i + 1]
		for j in range(radial_segments):
			var j2 := (j + 1) % radial_segments
			var a1: Vector3 = ring_a[j]
			var a2: Vector3 = ring_a[j2]
			var b1: Vector3 = ring_b[j]
			var b2: Vector3 = ring_b[j2]

			st.add_vertex(a1); st.add_vertex(b1); st.add_vertex(a2)
			st.add_vertex(a2); st.add_vertex(b1); st.add_vertex(b2)

	st.generate_normals()
	mesh_instance.mesh = st.commit()


## Call this if the plug gets yanked hard/reset (e.g. after a fail state)
## to avoid a whip-lash snap on the next frame.
func reset_cable() -> void:
	_initialized = false


var _snapping := false
var _snap_t := 0.0
var _snap_duration := 0.25
var _snap_start_points: Array[Vector3] = []

## Freezes the sag and pulls the cable taut in a straight line between
## anchor and plug over `duration` seconds. Call when the plug locks
## into its socket.
func snap_straight(duration: float = 0.25) -> void:
	_snapping = true
	_snap_t = 0.0
	_snap_duration = duration
	_snap_start_points = points.duplicate()
	set_physics_process(false)


func _process(delta: float) -> void:
	if not _snapping:
		return
	_snap_t += delta
	var f: float = clamp(_snap_t / _snap_duration, 0.0, 1.0)
	var start: Vector3 = anchor_node.global_position
	var end: Vector3 = plug_node.global_position
	for i in range(points.size()):
		var t := float(i) / float(points.size() - 1)
		var straight := start.lerp(end, t)
		points[i] = _snap_start_points[i].lerp(straight, f)
	_update_mesh()
	if f >= 1.0:
		_snapping = false


## Re-enables sag simulation (e.g. if the plug gets pulled back out).
func unsnap() -> void:
	set_physics_process(true)
	_initialized = false

extends Node3D
class_name Viewport3DInput

## Attach to a Node3D that has:
##   - a child MeshInstance3D using a QuadMesh/PlaneMesh, material showing
##     your SubViewport's texture
##   - a child CollisionObject3D (Area3D or StaticBody3D) with a matching
##     CollisionShape3D, `input_ray_pickable` on
## Assign `viewport` to your SubViewport, and `mesh_instance` to the quad,
## so this can convert 3D click position -> 2D UV -> forwarded input event.
##
## This is the standard trick for making a SubViewport-on-a-quad ("3D
## screen") actually clickable — Godot doesn't do this automatically.

@export var viewport: SubViewport
@export var mesh_instance: MeshInstance3D  # needs a QuadMesh/PlaneMesh

var _quad_size: Vector2 = Vector2(1, 1)


func _ready() -> void:
	if mesh_instance and mesh_instance.mesh is QuadMesh:
		_quad_size = (mesh_instance.mesh as QuadMesh).size
	elif mesh_instance and mesh_instance.mesh is PlaneMesh:
		_quad_size = (mesh_instance.mesh as PlaneMesh).size

	for child in get_children():
		if child is CollisionObject3D:
			child.input_event.connect(_on_input_event)


func _on_input_event(_camera, event: InputEvent, click_position: Vector3, _normal, _shape_idx) -> void:
	if not viewport or not mesh_instance:
		return
	if not viewport.is_inside_tree():
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return

	# Convert the 3D hit point into the quad's local space, then into
	# normalized UV (0-1), then into pixel coords inside the viewport.
	var local_point: Vector3 = mesh_instance.to_local(click_position)
	var uv := Vector2(
		(local_point.x / _quad_size.x) + 0.5,
		0.5 - (local_point.y / _quad_size.y)  # quad Y is up, UV Y is down
	)
	uv = uv.clamp(Vector2.ZERO, Vector2.ONE)

	var viewport_pos: Vector2 = uv * Vector2(viewport.size)

	var forwarded: InputEvent = event.duplicate()
	if forwarded is InputEventMouseButton:
		(forwarded as InputEventMouseButton).position = viewport_pos
	elif forwarded is InputEventMouseMotion:
		(forwarded as InputEventMouseMotion).position = viewport_pos

	viewport.push_input(forwarded)

extends Area3D
class_name PlugSocket

## Attach to an Area3D placed at the correct socket location, with a small
## CollisionShape3D. Set this Area3D's collision layer/mask so it overlaps
## the plug's own Area3D (see DraggablePlug — add a CollisionShape3D there
## on a matching layer).

@export var plug: DraggablePlug
@export var connect_point: Node3D
@export var camera: LerpCamera            # assign your Camera3D (with
											# lerp_camera.gd) here
@export var camera_target: Node3D          # assign your "AftPlug" Marker3D
											# here — camera eases to its
											# position once the plug connects
@export var camera_look_at_node: Node3D    # what it should look at once
											# there (leave empty to keep
											# looking at whatever it was
											# already aimed at)  # exact spot the plug should snap to —
									 # add a Marker3D positioned precisely
									 # where the plug's connector should
									 # sit and assign it here. If left
									 # empty, falls back to this Socket
									 # node's own position (only correct
									 # if you moved the Socket node itself,
									 # not just its CollisionShape3D child).
@export var snap_duration: float = 0.2
@export var particle_color: Color = Color(1.0, 0.75, 0.15)  # spark orange
@export var particle_amount: int = 24
@export var particle_scale: float = 1.0  # multiplier — bump this up if your
										   # scene uses large world units
										   # (sparks invisible = usually this)
@export var spark_offset: Vector3 = Vector3(0, 0.5, 0)  # nudges the spawn
										   # point away from the connect
										   # point, in case it's sunk into
										   # the model geometry (occluded)
@export var solved_bonus_seconds: float = 15.0

signal solved(bonus_seconds: float)

var _consumed := false


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_area_entered)  # in case plug uses a StaticBody3D instead


func _on_area_entered(other: Node) -> void:
	if _consumed:
		return
	if other != plug and other.get_parent() != plug:
		return
	_consumed = true
	_snap_in()


func _snap_in() -> void:
	plug.locked = true
	plug.release_drag()

	var target: Node3D = connect_point if connect_point else self

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(plug, "global_position", target.global_position, snap_duration)
	tween.parallel().tween_property(plug, "global_rotation", target.global_rotation, snap_duration)
	tween.tween_callback(func():
		_spawn_sparks()
		if camera and camera_target:
			camera.target_position = camera_target.global_position
			if camera_look_at_node:
				camera.target_look_at = camera_look_at_node.global_position
		emit_signal("solved", solved_bonus_seconds)
	)


func _spawn_sparks() -> void:
	var spark_pos: Vector3 = (connect_point if connect_point else self).global_position + spark_offset

	var mesh_mat := StandardMaterial3D.new()
	mesh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_mat.emission_enabled = true
	mesh_mat.emission = particle_color
	mesh_mat.emission_energy_multiplier = 4.0
	mesh_mat.albedo_color = particle_color
	mesh_mat.no_depth_test = true
	mesh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var sphere := SphereMesh.new()
	sphere.radius = 0.15 * particle_scale
	sphere.height = 0.3 * particle_scale
	sphere.material = mesh_mat

	for i in range(particle_amount):
		var spark := MeshInstance3D.new()
		spark.mesh = sphere
		get_tree().current_scene.add_child(spark)
		spark.global_position = spark_pos

		var dir := Vector3(
			randf_range(-1.0, 1.0),
			randf_range(0.3, 1.0),
			randf_range(-1.0, 1.0)
		).normalized()
		var distance: float = randf_range(0.5, 2.0) * particle_scale
		var target_pos: Vector3 = spark_pos + dir * distance

		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "global_position", target_pos, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "scale", Vector3.ZERO, 0.4).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(spark.queue_free)

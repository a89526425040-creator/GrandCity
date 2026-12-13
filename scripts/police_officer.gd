extends CharacterBody3D

@export var target: Node3D
@export var game_controller: Node
@export var shirt_color: Color = Color(0.035, 0.07, 0.14)
@export var move_speed: float = 3.4
@export var shooting_range: float = 30.0

var health: float = 100.0
var _shoot_timer: float = 1.8
var _gravity: float = 18.0
var _health_fill: MeshInstance3D
var _health_bar: Node3D
var _pistol: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _walk_phase: float = 0.0

func _ready() -> void:
	_build_officer()

func _build_officer() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.82
	collision.shape = capsule
	collision.position.y = 0.91
	add_child(collision)

	var uniform := _mat(shirt_color, 0.12, 0.72)
	var trousers := _mat(Color(0.018, 0.03, 0.055), 0.08, 0.82)
	var skin := _mat(Color(0.66, 0.43, 0.3), 0.0, 0.88)
	var black := _mat(Color(0.012, 0.018, 0.027), 0.35, 0.38)
	var vest := _mat(Color(0.025, 0.055, 0.095), 0.15, 0.58)
	var badge := _mat(Color(0.9, 0.72, 0.24), 0.72, 0.25)
	var belt := _mat(Color(0.035, 0.04, 0.045), 0.35, 0.5)

	# Torso, tactical vest, collar and equipment.
	_add_capsule(Vector3(0, 1.13, 0), 0.3, 0.78, uniform)
	_add_box(Vector3(0, 1.22, -0.245), Vector3(0.48, 0.57, 0.16), vest)
	_add_box(Vector3(0, 0.84, 0), Vector3(0.56, 0.12, 0.42), belt)
	_add_box(Vector3(0.19, 1.32, -0.34), Vector3(0.12, 0.17, 0.035), badge)
	_add_box(Vector3(-0.2, 1.32, -0.34), Vector3(0.12, 0.17, 0.035), black)
	_add_box(Vector3(0, 1.53, -0.02), Vector3(0.22, 0.12, 0.25), uniform)

	# Head with ears, nose, eyes and a proper peaked police cap.
	_add_sphere(Vector3(0, 1.78, 0), 0.205, skin)
	_add_sphere(Vector3(0, 1.965, 0.015), 0.205, black)
	_add_box(Vector3(0, 1.91, -0.08), Vector3(0.46, 0.055, 0.34), uniform)
	_add_box(Vector3(0, 1.865, -0.205), Vector3(0.38, 0.035, 0.16), black)
	_add_sphere(Vector3(-0.205, 1.78, 0), 0.055, skin)
	_add_sphere(Vector3(0.205, 1.78, 0), 0.055, skin)
	_add_sphere(Vector3(-0.075, 1.82, -0.188), 0.022, black)
	_add_sphere(Vector3(0.075, 1.82, -0.188), 0.022, black)
	_add_sphere(Vector3(0, 1.76, -0.205), 0.035, skin)

	# Articulated arms and legs, with hands and boots.
	_left_arm = _limb(Vector3(-0.39, 1.31, 0), 0.115, 0.62, uniform)
	_right_arm = _limb(Vector3(0.39, 1.31, 0), 0.115, 0.62, uniform)
	_add_sphere(Vector3(-0.39, 0.96, -0.01), 0.095, skin)
	_add_sphere(Vector3(0.39, 0.96, -0.01), 0.095, skin)
	_left_leg = _limb(Vector3(-0.16, 0.53, 0), 0.105, 0.68, trousers)
	_right_leg = _limb(Vector3(0.16, 0.53, 0), 0.105, 0.68, trousers)
	_add_box(Vector3(-0.16, 0.13, -0.07), Vector3(0.23, 0.17, 0.38), black)
	_add_box(Vector3(0.16, 0.13, -0.07), Vector3(0.23, 0.17, 0.38), black)
	_add_box(Vector3(-0.43, 1.34, 0.02), Vector3(0.08, 0.18, 0.25), vest)
	_add_box(Vector3(0.43, 1.34, 0.02), Vector3(0.08, 0.18, 0.25), vest)

	_pistol = Node3D.new()
	_pistol.position = Vector3(0.4, 1.04, -0.22)
	add_child(_pistol)
	_pistol.add_child(_make_box(Vector3(0, 0.045, -0.14), Vector3(0.09, 0.09, 0.3), black))
	_pistol.add_child(_make_box(Vector3(0, -0.07, -0.035), Vector3(0.09, 0.19, 0.11), black))
	_pistol.add_child(_make_box(Vector3(0, 0.1, -0.17), Vector3(0.1, 0.035, 0.18), badge))

	_health_bar = Node3D.new()
	_health_bar.position = Vector3(0, 2.28, 0)
	add_child(_health_bar)
	var back := MeshInstance3D.new()
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(0.82, 0.09, 0.04)
	back.mesh = back_mesh
	back.material_override = _mat(Color(0.02, 0.02, 0.025), 0.0, 0.8)
	_health_bar.add_child(back)
	_health_fill = MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(0.74, 0.055, 0.05)
	_health_fill.mesh = fill_mesh
	_health_fill.position.z = -0.03
	_health_fill.material_override = _mat(Color(0.12, 0.85, 0.2), 0.0, 0.5)
	_health_bar.add_child(_health_fill)

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera) and is_instance_valid(_health_bar):
		_health_bar.look_at(camera.global_position, Vector3.UP)
	var ratio: float = clampf(health / 100.0, 0.0, 1.0)
	_health_fill.scale.x = ratio
	_health_fill.position.x = -0.37 * (1.0 - ratio)
	if is_instance_valid(target):
		var flat_offset: Vector3 = target.global_position - global_position
		flat_offset.y = 0.0
		if flat_offset.length() > 13.0:
			_walk_phase += delta * 8.0
			_left_leg.rotation.x = sin(_walk_phase) * 0.48
			_right_leg.rotation.x = -sin(_walk_phase) * 0.48
			_left_arm.rotation.x = -sin(_walk_phase) * 0.3
			_right_arm.rotation.x = sin(_walk_phase) * 0.3
		else:
			_left_leg.rotation.x = move_toward(_left_leg.rotation.x, 0.0, delta * 4.0)
			_right_leg.rotation.x = move_toward(_right_leg.rotation.x, 0.0, delta * 4.0)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		velocity = Vector3.ZERO
		return
	_shoot_timer = maxf(0.0, _shoot_timer - delta)
	var offset: Vector3 = target.global_position - global_position
	offset.y = 0.0
	var distance: float = offset.length()
	if distance > 0.1:
		var direction: Vector3 = offset.normalized()
		var desired_yaw: float = atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, minf(delta * 5.0, 1.0))
	if distance > 13.0:
		var forward: Vector3 = -global_transform.basis.z
		velocity.x = forward.x * move_speed
		velocity.z = forward.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 3.0)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()
	if distance <= shooting_range and distance >= 5.0 and _shoot_timer <= 0.0:
		_fire_at_player()
		_shoot_timer = randf_range(1.7, 2.2)

func _fire_at_player() -> void:
	if not is_instance_valid(target) or not target.visible:
		return
	var aim_height: float = [0.48, 1.08, 1.72][randi_range(0, 2)]
	var aim_point: Vector3 = target.global_position + Vector3(0, aim_height, 0)
	var origin: Vector3 = global_position + Vector3(0, 1.42, 0) - global_transform.basis.z * 0.35
	var query := PhysicsRayQueryParameters3D.create(origin, aim_point)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	if hit.get("collider") == target and is_instance_valid(game_controller):
		game_controller.call("_apply_police_bullet", hit.get("position"))

func take_damage(amount: float) -> void:
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		queue_free()

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _limb(at: Vector3, radius: float, height: float, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	add_child(pivot)
	var part := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position.y = -height * 0.32
	part.material_override = material
	pivot.add_child(part)
	return pivot

func _add_capsule(at: Vector3, radius: float, height: float, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position = at
	part.material_override = material
	add_child(part)

func _add_sphere(at: Vector3, radius: float, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	part.mesh = mesh
	part.position = at
	part.material_override = material
	add_child(part)

func _add_box(at: Vector3, dims: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dims
	part.mesh = mesh
	part.position = at
	part.material_override = material
	add_child(part)

func _make_box(at: Vector3, dims: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dims
	part.mesh = mesh
	part.position = at
	part.material_override = material
	return part

extends CharacterBody3D

@export var target: Node3D
@export var game_controller: Node
@export var shirt_color: Color = Color(0.035, 0.07, 0.14)
@export var move_speed: float = 3.8
@export var shooting_range: float = 34.0

var health: float = 100.0
var _shoot_timer: float = 1.1
var _gravity: float = 18.0
var _health_fill: MeshInstance3D
var _health_bar: Node3D
var _pistol: Node3D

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

	var uniform := _mat(shirt_color, 0.15, 0.7)
	var pants := _mat(Color(0.025, 0.04, 0.075), 0.1, 0.8)
	var skin := _mat(Color(0.68, 0.47, 0.34), 0.0, 0.86)
	var black := _mat(Color(0.018, 0.022, 0.028), 0.65, 0.3)
	var badge := _mat(Color(0.82, 0.68, 0.2), 0.7, 0.25)
	_add_capsule(Vector3(0, 1.12, 0), 0.31, 0.76, uniform)
	_add_sphere(Vector3(0, 1.78, 0), 0.22, skin)
	_add_box(Vector3(0, 1.34, -0.31), Vector3(0.18, 0.22, 0.035), badge)
	_add_box(Vector3(-0.4, 1.31, 0), Vector3(0.15, 0.58, 0.15), uniform)
	_add_box(Vector3(0.4, 1.31, 0), Vector3(0.15, 0.58, 0.15), uniform)
	_add_box(Vector3(-0.16, 0.48, 0), Vector3(0.17, 0.68, 0.18), pants)
	_add_box(Vector3(0.16, 0.48, 0), Vector3(0.17, 0.68, 0.18), pants)
	_add_box(Vector3(0, 2.02, 0), Vector3(0.42, 0.13, 0.42), black)
	_add_box(Vector3(0, 2.1, 0), Vector3(0.34, 0.06, 0.34), uniform)

	_pistol = Node3D.new()
	_pistol.position = Vector3(0.4, 1.35, -0.38)
	add_child(_pistol)
	_pistol.add_child(_make_box(Vector3(0, 0, -0.14), Vector3(0.1, 0.1, 0.28), black))
	_pistol.add_child(_make_box(Vector3(0, -0.09, -0.04), Vector3(0.09, 0.2, 0.1), black))

	_health_bar = Node3D.new()
	_health_bar.position = Vector3(0, 2.35, 0)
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

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera) and is_instance_valid(_health_bar):
		_health_bar.look_at(camera.global_position, Vector3.UP)
	var ratio: float = clampf(health / 100.0, 0.0, 1.0)
	_health_fill.scale.x = ratio
	_health_fill.position.x = -0.37 * (1.0 - ratio)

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
		_shoot_timer = randf_range(0.9, 1.35)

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

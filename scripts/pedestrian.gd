extends CharacterBody3D

@export var route: Array[Vector3] = []
@export var route_index: int = 0
@export var walk_speed: float = 2.2
@export var shirt_color: Color = Color(0.16, 0.28, 0.62)

var health: float = 100.0
var _gravity: float = 18.0
var _health_fill: MeshInstance3D
var _health_bar: Node3D

func _ready() -> void:
	if route.size() > 0:
		route_index = posmod(route_index, route.size())
		global_position = route[route_index]
	_build_person()

func _build_person() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.72
	collision.shape = capsule
	collision.position.y = 0.86
	add_child(collision)

	var skin := _mat(Color(0.72, 0.5, 0.36), 0.0, 0.85)
	var shirt := _mat(shirt_color, 0.0, 0.82)
	var trousers := _mat(Color(0.08, 0.1, 0.14), 0.0, 0.9)
	_add_capsule(Vector3(0, 1.08, 0), 0.29, 0.72, shirt)
	_add_sphere(Vector3(0, 1.72, 0), 0.2, skin)
	_add_box(Vector3(-0.36, 1.0, 0), Vector3(0.14, 0.58, 0.14), shirt)
	_add_box(Vector3(0.36, 1.0, 0), Vector3(0.14, 0.58, 0.14), shirt)
	_add_box(Vector3(-0.15, 0.43, 0), Vector3(0.16, 0.66, 0.17), trousers)
	_add_box(Vector3(0.15, 0.43, 0), Vector3(0.16, 0.66, 0.17), trousers)

	_health_bar = Node3D.new()
	_health_bar.position = Vector3(0, 2.18, 0)
	add_child(_health_bar)
	var back := MeshInstance3D.new()
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(0.95, 0.105, 0.045)
	back.mesh = back_mesh
	back.material_override = _mat(Color(0.035, 0.035, 0.04), 0.0, 0.8)
	_health_bar.add_child(back)
	_health_fill = MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(0.87, 0.065, 0.06)
	_health_fill.mesh = fill_mesh
	_health_fill.position.z = -0.035
	_health_fill.material_override = _mat(Color(0.12, 0.9, 0.22), 0.0, 0.5)
	_health_bar.add_child(_health_fill)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera) and is_instance_valid(_health_bar):
		_health_bar.look_at(camera.global_position, Vector3.UP)
	var ratio: float = clampf(health / 100.0, 0.0, 1.0)
	_health_fill.scale.x = ratio
	_health_fill.position.x = -0.435 * (1.0 - ratio)

func _physics_process(delta: float) -> void:
	if route.size() < 2:
		return
	var destination: Vector3 = route[route_index]
	var offset: Vector3 = destination - global_position
	offset.y = 0.0
	if offset.length() < 1.1:
		route_index = (route_index + 1) % route.size()
		destination = route[route_index]
		offset = destination - global_position
		offset.y = 0.0
	var direction: Vector3 = offset.normalized()
	if direction.length() > 0.05:
		var desired_yaw: float = atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, minf(delta * 3.0, 1.0))
		velocity.x = direction.x * walk_speed
		velocity.z = direction.z * walk_speed
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()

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

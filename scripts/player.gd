extends CharacterBody3D

signal traffic_bumped

@export var walk_speed: float = 6.0
@export var acceleration: float = 18.0
@export var mouse_sensitivity: float = 0.0025

var gravity: float = 18.0
var camera: Camera3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var walk_phase := 0.0
var _traffic_contacts: Dictionary = {}

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.82
	collision.shape = capsule
	collision.position.y = 0.91
	add_child(collision)

	var skin := _mat(Color(0.72, 0.48, 0.34), 0, 0.82)
	var shirt := _mat(Color(0.12, 0.22, 0.34), 0, 0.78)
	var pants := _mat(Color(0.075, 0.095, 0.13), 0, 0.88)
	var shoes := _mat(Color(0.025, 0.03, 0.035), 0, 0.65)
	_add_capsule(Vector3(0, 1.12, 0), 0.31, 0.76, shirt)
	_add_sphere(Vector3(0, 1.78, 0), 0.22, skin)
	_add_sphere(Vector3(0, 1.94, 0), 0.225, _mat(Color(0.055, 0.045, 0.04), 0, 0.9))
	left_arm = _limb(Vector3(-0.4, 1.32, 0), 0.15, 0.58, shirt)
	right_arm = _limb(Vector3(0.4, 1.32, 0), 0.15, 0.58, shirt)
	left_leg = _limb(Vector3(-0.17, 0.52, 0), 0.095, 0.62, pants)
	right_leg = _limb(Vector3(0.17, 0.52, 0), 0.095, 0.62, pants)
	_add_sphere(Vector3(-0.4, 1.03, 0), 0.105, skin)
	_add_sphere(Vector3(0.4, 1.03, 0), 0.105, skin)
	_add_box(Vector3(-0.17, 0.16, -0.035), Vector3(0.22, 0.16, 0.38), shoes)
	_add_box(Vector3(0.17, 0.16, -0.035), Vector3(0.22, 0.16, 0.38), shoes)

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector3(0, 2.45, 5.2)
	camera.rotation.x = deg_to_rad(-14)
	camera.current = true
	camera.fov = 72.0
	add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-70), deg_to_rad(65))

func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vector.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vector.x += 1.0
	input_vector = input_vector.normalized()
	var direction := (global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	velocity.x = move_toward(velocity.x, direction.x * walk_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * walk_speed, acceleration * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	if Input.is_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = 7.0
	move_and_slide()
	var current_traffic_contacts: Dictionary = {}
	for collision_index in range(get_slide_collision_count()):
		var hit := get_slide_collision(collision_index)
		var other := hit.get_collider()
		if other is Node3D and other.is_in_group("traffic"):
			var traffic_id := other.get_instance_id()
			current_traffic_contacts[traffic_id] = true
			if not _traffic_contacts.has(traffic_id):
				traffic_bumped.emit()
	_traffic_contacts = current_traffic_contacts
	if input_vector.length() > 0.05 and is_on_floor():
		walk_phase += delta * 9.5
		left_leg.rotation.x = sin(walk_phase) * 0.55
		right_leg.rotation.x = -sin(walk_phase) * 0.55
		left_arm.rotation.x = -sin(walk_phase) * 0.38
		right_arm.rotation.x = sin(walk_phase) * 0.38
	else:
		left_leg.rotation.x = move_toward(left_leg.rotation.x, 0, delta * 4)
		right_leg.rotation.x = move_toward(right_leg.rotation.x, 0, delta * 4)
		left_arm.rotation.x = move_toward(left_arm.rotation.x, 0, delta * 4)
		right_arm.rotation.x = move_toward(right_arm.rotation.x, 0, delta * 4)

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

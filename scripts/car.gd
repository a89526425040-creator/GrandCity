extends CharacterBody3D

@export var acceleration: float = 24.0
@export var max_speed: float = 32.0
@export var reverse_speed: float = 11.0
@export var steering_speed: float = 1.65

var speed: float = 0.0
var camera: Camera3D
var wheel_nodes: Array[MeshInstance3D] = []

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.25, 4.2)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)

	var paint := _mat(Color(0.56, 0.055, 0.035), 0.72, 0.24)
	var glass := _mat(Color(0.025, 0.075, 0.095), 0.55, 0.16)
	var rubber := _mat(Color(0.018, 0.02, 0.023), 0, 0.92)
	var chrome := _mat(Color(0.48, 0.52, 0.55), 0.88, 0.2)
	_add_box(Vector3(0, 0.85, 0), Vector3(2, 0.72, 4.2), paint)
	_add_box(Vector3(0, 1.42, -0.22), Vector3(1.68, 0.72, 1.95), paint)
	_add_box(Vector3(0, 1.48, -0.22), Vector3(1.58, 0.56, 1.82), glass)
	_add_box(Vector3(0, 1.47, -1.23), Vector3(1.48, 0.5, 0.055), glass)
	_add_box(Vector3(0, 1.47, 0.78), Vector3(1.48, 0.5, 0.055), glass)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(side * 0.84, 1.45, -0.22), Vector3(0.055, 0.48, 1.62), glass)
		_add_box(Vector3(side * 0.96, 0.78, -1.92), Vector3(0.035, 0.12, 0.42), chrome)
		_add_box(Vector3(side * 0.96, 0.78, 1.92), Vector3(0.035, 0.12, 0.42), chrome)
	for side in [-1.0, 1.0]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.39
			wheel_mesh.bottom_radius = 0.39
			wheel_mesh.height = 0.24
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(side * 1.02, 0.42, z)
			wheel.rotation.z = PI / 2.0
			wheel.material_override = rubber
			add_child(wheel)
			wheel_nodes.append(wheel)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.19
			hub_mesh.bottom_radius = 0.19
			hub_mesh.height = 0.255
			hub.mesh = hub_mesh
			hub.position = wheel.position
			hub.rotation.z = PI / 2.0
			hub.material_override = chrome
			add_child(hub)
	var headlight := _emission(Color(0.8, 0.88, 1.0))
	var tail_light := _emission(Color(1.0, 0.025, 0.012))
	for side in [-1.0, 1.0]:
		_add_box(Vector3(side * 0.68, 0.9, -2.13), Vector3(0.48, 0.2, 0.055), headlight)
		_add_box(Vector3(side * 0.68, 0.9, 2.13), Vector3(0.42, 0.18, 0.055), tail_light)
	_add_box(Vector3(0, 0.68, -2.14), Vector3(0.72, 0.18, 0.07), chrome)
	_add_box(Vector3(0, 0.74, 2.14), Vector3(0.7, 0.12, 0.07), chrome)

	camera = Camera3D.new()
	camera.name = "VehicleCamera"
	camera.position = Vector3(0, 3.5, 8.0)
	camera.rotation.x = deg_to_rad(-16)
	camera.fov = 74.0
	camera.current = false
	add_child(camera)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _emission(color: Color) -> StandardMaterial3D:
	var material := _mat(color, 0.2, 0.25)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.6
	return material

func _add_box(at: Vector3, dims: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dims
	part.mesh = mesh
	part.position = at
	part.material_override = material
	add_child(part)

func _physics_process(delta: float) -> void:
	var throttle := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		throttle += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		throttle -= 1.0
	speed = move_toward(speed, throttle * (max_speed if throttle >= 0.0 else reverse_speed), acceleration * delta)
	var steer := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer -= 1.0
	if absf(speed) > 0.5:
		rotate_y(steer * steering_speed * delta * signf(speed))
	var forward := -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y -= 18.0 * delta
	move_and_slide()
	speed = move_toward(speed, 0.0, 1.8 * delta)
	for wheel in wheel_nodes:
		wheel.rotate_x(speed * delta / 0.39)

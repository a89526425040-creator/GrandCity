extends CharacterBody3D

@export var acceleration: float = 24.0
@export var max_speed: float = 28.0
@export var reverse_speed: float = 10.0
@export var steering_speed: float = 1.65

var speed: float = 0.0
var camera: Camera3D

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.25, 4.2)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)

	_add_box(Vector3(0, 0.85, 0), Vector3(2.0, 0.75, 4.2), Color(0.68, 0.12, 0.08))
	_add_box(Vector3(0, 1.48, -0.25), Vector3(1.65, 0.72, 1.9), Color(0.12, 0.2, 0.25))
	for side in [-1.0, 1.0]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.38
			wheel_mesh.bottom_radius = 0.38
			wheel_mesh.height = 0.22
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(side * 1.02, 0.42, z)
			wheel.rotation.z = PI / 2.0
			var wheel_mat := StandardMaterial3D.new()
			wheel_mat.albedo_color = Color(0.035, 0.035, 0.04)
			wheel.material_override = wheel_mat
			add_child(wheel)

	camera = Camera3D.new()
	camera.name = "VehicleCamera"
	camera.position = Vector3(0, 3.2, 7.5)
	camera.rotation.x = deg_to_rad(-15)
	camera.fov = 72.0
	camera.current = false
	add_child(camera)

func _add_box(at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	part.mesh = box
	part.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = 0.25
	mat.roughness = 0.42
	part.material_override = mat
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
	speed = move_toward(speed, 0.0, 2.5 * delta)

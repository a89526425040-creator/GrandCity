extends CharacterBody3D

@export var target: Node3D
@export var pursuit_active: bool = true
@export var chase_speed: float = 15.0
@export var steering_rate: float = 2.8
@export var deployment_requested: bool = false

var _red_light: MeshInstance3D
var _blue_light: MeshInstance3D
var _light_phase: float = 0.0

func _ready() -> void:
	_build_police_vehicle()

func _build_police_vehicle() -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.25, 4.2)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)

	var body_mat := _mat(Color(0.86, 0.88, 0.9), 0.35, 0.3)
	var dark_mat := _mat(Color(0.025, 0.045, 0.075), 0.55, 0.24)
	var glass_mat := _mat(Color(0.018, 0.06, 0.09), 0.35, 0.16)
	var chrome := _mat(Color(0.55, 0.6, 0.64), 0.85, 0.2)
	_add_box(Vector3(0, 0.82, 0), Vector3(2.0, 0.72, 4.2), body_mat)
	_add_box(Vector3(0, 1.4, -0.2), Vector3(1.68, 0.72, 1.95), body_mat)
	_add_box(Vector3(0, 1.44, -0.2), Vector3(1.56, 0.55, 1.82), glass_mat)
	_add_box(Vector3(0, 0.9, -1.72), Vector3(2.02, 0.22, 0.42), dark_mat)
	_add_box(Vector3(0, 0.9, 1.72), Vector3(2.02, 0.22, 0.42), dark_mat)
	_add_box(Vector3(0, 1.1, -2.13), Vector3(1.35, 0.24, 0.07), chrome)
	for side in [-1.0, 1.0]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.38
			wheel_mesh.bottom_radius = 0.38
			wheel_mesh.height = 0.23
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(side * 1.02, 0.42, z)
			wheel.rotation.z = PI / 2.0
			wheel.material_override = dark_mat
			add_child(wheel)

	var bar := _mat(Color(0.08, 0.1, 0.13), 0.3, 0.25)
	_add_box(Vector3(0, 1.86, -0.2), Vector3(0.92, 0.13, 0.38), bar)
	var red_mat := _mat(Color(1.0, 0.025, 0.015), 0.1, 0.2)
	red_mat.emission_enabled = true
	red_mat.emission = Color(1.0, 0.01, 0.005)
	red_mat.emission_energy_multiplier = 2.5
	var blue_mat := _mat(Color(0.02, 0.2, 1.0), 0.1, 0.2)
	blue_mat.emission_enabled = true
	blue_mat.emission = Color(0.01, 0.12, 1.0)
	blue_mat.emission_energy_multiplier = 2.5
	_red_light = _make_box(Vector3(-0.27, 1.98, -0.2), Vector3(0.36, 0.17, 0.3), red_mat)
	_blue_light = _make_box(Vector3(0.27, 1.98, -0.2), Vector3(0.36, 0.17, 0.3), blue_mat)
	add_child(_red_light)
	add_child(_blue_light)

func _physics_process(delta: float) -> void:
	if not pursuit_active or not is_instance_valid(target):
		_brake_to_stop(delta)
	else:
		var offset: Vector3 = target.global_position - global_position
		offset.y = 0.0
		var distance: float = offset.length()
		if deployment_requested:
			_brake_to_stop(delta)
		elif distance > 5.0:
			var direction: Vector3 = offset.normalized()
			var desired_yaw: float = atan2(-direction.x, -direction.z)
			rotation.y = lerp_angle(rotation.y, desired_yaw, minf(delta * steering_rate, 1.0))
			var forward: Vector3 = -global_transform.basis.z
			velocity.x = forward.x * chase_speed
			velocity.z = forward.z * chase_speed
		else:
			_brake_to_stop(delta)
		velocity.y -= 18.0 * delta
		move_and_slide()
	_light_phase += delta * 9.0
	_red_light.visible = sin(_light_phase) > 0.0
	_blue_light.visible = sin(_light_phase) <= 0.0

func _brake_to_stop(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, chase_speed * delta * 3.5)
	velocity.z = move_toward(velocity.z, 0.0, chase_speed * delta * 3.5)
	velocity.y -= 18.0 * delta
	move_and_slide()

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _make_box(at: Vector3, dims: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dims
	part.mesh = mesh
	part.position = at
	part.material_override = material
	return part

func _add_box(at: Vector3, dims: Vector3, material: Material) -> void:
	add_child(_make_box(at, dims, material))

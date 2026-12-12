extends CharacterBody3D

@export var start_segment: int = 0
@export_range(0.0, 1.0) var start_progress: float = 0.0
@export var cruise_speed: float = 11.0
@export var paint_color: Color = Color(0.16, 0.28, 0.62)

var _segment: int = 0
var _route: Array[Vector3] = [
	Vector3(-160, 0.1, -160),
	Vector3(160, 0.1, -160),
	Vector3(160, 0.1, 160),
	Vector3(-160, 0.1, 160)
]

func _ready() -> void:
	add_to_group("traffic")
	add_to_group("traffic")
	_segment = posmod(start_segment, _route.size())
	var next_index := (_segment + 1) % _route.size()
	global_position = _route[_segment].lerp(_route[next_index], start_progress)
	_build_vehicle()

func _build_vehicle() -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.15, 3.8)
	collision.shape = shape
	collision.position.y = 0.68
	add_child(collision)

	var paint := _material(paint_color, 0.48, 0.3)
	var glass := _material(Color(0.025, 0.075, 0.095), 0.35, 0.18)
	var rubber := _material(Color(0.018, 0.02, 0.023), 0.0, 0.92)
	_add_box(Vector3(0, 0.62, 0), Vector3(1.9, 0.62, 3.8), paint)
	_add_box(Vector3(0, 1.12, -0.18), Vector3(1.58, 0.66, 1.8), paint)
	_add_box(Vector3(0, 1.14, -0.18), Vector3(1.49, 0.52, 1.68), glass)
	_add_box(Vector3(0, 1.12, -1.12), Vector3(1.45, 0.43, 0.06), glass)
	_add_box(Vector3(0, 1.12, 0.72), Vector3(1.45, 0.43, 0.06), glass)
	for side in [-1.0, 1.0]:
		for z in [-1.2, 1.2]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.34
			wheel_mesh.bottom_radius = 0.34
			wheel_mesh.height = 0.2
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(side * 0.96, 0.36, z)
			wheel.rotation.z = PI / 2.0
			wheel.material_override = rubber
			add_child(wheel)
	var headlight := _material(Color(0.8, 0.88, 1.0), 0.1, 0.2)
	headlight.emission_enabled = true
	headlight.emission = Color(0.8, 0.88, 1.0)
	headlight.emission_energy_multiplier = 1.0
	var tail_light := _material(Color(0.8, 0.025, 0.015), 0.1, 0.25)
	tail_light.emission_enabled = true
	tail_light.emission = Color(1.0, 0.02, 0.01)
	tail_light.emission_energy_multiplier = 1.0
	for side in [-1.0, 1.0]:
		_add_box(Vector3(side * 0.62, 0.72, -1.94), Vector3(0.35, 0.13, 0.05), headlight)
		_add_box(Vector3(side * 0.62, 0.72, 1.94), Vector3(0.32, 0.13, 0.05), tail_light)

func _physics_process(delta: float) -> void:
	var target := _route[(_segment + 1) % _route.size()]
	var to_target := target - global_position
	to_target.y = 0.0
	if to_target.length() < 2.0:
		_segment = (_segment + 1) % _route.size()
		target = _route[(_segment + 1) % _route.size()]
		to_target = target - global_position
		to_target.y = 0.0
	var direction := to_target.normalized()
	var target_yaw := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(delta * 3.0, 1.0))
	velocity = direction * cruise_speed
	move_and_slide()

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _add_box(at: Vector3, dimensions: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.position = at
	part.material_override = material
	add_child(part)

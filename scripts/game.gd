extends Node3D

var player: CharacterBody3D
var car: CharacterBody3D
var driving := false
var cash := 2500
var hud_label: Label
var prompt_label: Label
var mission_label: Label

func _ready() -> void:
	_build_environment()
	_build_city()
	_build_player()
	_build_car()
	_build_traffic()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(car):
		return
	if driving:
		prompt_label.text = "E — выйти из автомобиля"
	else:
		prompt_label.text = "E — сесть в автомобиль" if player.global_position.distance_to(car.global_position) < 4.0 else "WASD — движение   SPACE — прыжок"
	hud_label.text = "GRANDCITY     $ %s     ЗДОРОВЬЕ 100     РОЗЫСК: 0" % _format_cash(cash)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		if driving:
			_exit_car()
		elif player.global_position.distance_to(car.global_position) < 4.0:
			_enter_car()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.055, 0.13, 0.27)
	sky_mat.sky_horizon_color = Color(0.62, 0.72, 0.82)
	sky_mat.ground_bottom_color = Color(0.09, 0.105, 0.12)
	sky_mat.ground_horizon_color = Color(0.38, 0.42, 0.43)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.69, 0.82)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.ssao_enabled = true
	env.ssao_radius = 2.0
	env.ssao_intensity = 1.25
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43, -32, 0)
	sun.light_color = Color(1.0, 0.91, 0.78)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.shadow_blur = 2.0
	add_child(sun)

	var ground := StaticBody3D.new()
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(520, 520)
	ground_mesh.mesh = plane
	ground_mesh.material_override = _mat(Color(0.16, 0.205, 0.17), 0.0, 1.0)
	ground.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(520, 0.2, 520)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.1
	ground.add_child(ground_collision)
	add_child(ground)

	var sidewalk_mat := _mat(Color(0.48, 0.49, 0.47), 0, 1)
	var line_mat := _mat(Color(0.88, 0.83, 0.66), 0, 0.9)
	for road_coord in range(-240, 241, 80):
		_add_road(Vector3(float(road_coord), 0.015, 0), Vector3(16, 0.03, 520))
		_add_road(Vector3(0, 0.02, float(road_coord)), Vector3(520, 0.03, 16))
		for side in [-1.0, 1.0]:
			_add_box(Vector3(float(road_coord) + side * 8.8, 0.1, 0), Vector3(1.6, 0.2, 520), sidewalk_mat)
			_add_box(Vector3(0, 0.1, float(road_coord) + side * 8.8), Vector3(520, 0.2, 1.6), sidewalk_mat)
		for segment in range(-232, 233, 18):
			_add_box(Vector3(float(road_coord), 0.043, float(segment)), Vector3(0.13, 0.018, 5.5), line_mat)
			_add_box(Vector3(float(segment), 0.043, float(road_coord)), Vector3(5.5, 0.018, 0.13), line_mat)
	_build_street_furniture()

func _build_city() -> void:
	var palette := [Color(0.36, 0.39, 0.42), Color(0.49, 0.43, 0.36), Color(0.28, 0.35, 0.41), Color(0.54, 0.53, 0.48), Color(0.27, 0.30, 0.32), Color(0.42, 0.34, 0.29)]
	for x in range(-3, 3):
		for z in range(-3, 3):
			var seed_value := abs(x * 37 + z * 23)
			var height := 11.0 + float(seed_value % 11) * 2.8
			var width := 22.0 + float(seed_value % 4) * 3.0
			var depth := 22.0 + float((seed_value + 2) % 4) * 3.0
			var dims := Vector3(width, height, depth)
			var center := Vector3(float(x) * 80.0 + 40.0, height * 0.5, float(z) * 80.0 + 40.0)
			_create_building(center, dims, palette[seed_value % palette.size()], seed_value)

func _create_building(at: Vector3, dims: Vector3, tint: Color, seed_value: int) -> void:
	var building := StaticBody3D.new()
	building.position = at
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dims
	mesh.mesh = box
	mesh.material_override = _mat(tint, 0.08, 0.78)
	building.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dims
	collision.shape = shape
	building.add_child(collision)
	var trim := _make_box(Vector3(0, dims.y * 0.5 + 0.12, 0), Vector3(dims.x + 0.35, 0.24, dims.z + 0.35), _mat(tint.darkened(0.2), 0.1, 0.6))
	building.add_child(trim)

	var window_mat := _mat(Color(0.075, 0.16, 0.22), 0.32, 0.22)
	var lit_mat := _mat(Color(0.9, 0.66, 0.34), 0.1, 0.25)
	lit_mat.emission_enabled = true
	lit_mat.emission = Color(0.7, 0.38, 0.12)
	lit_mat.emission_energy_multiplier = 0.35
	for floor_index in range(1, int(dims.y / 3.0)):
		for column in range(2):
			var xp := -dims.x * 0.24 + float(column) * dims.x * 0.48
			var yp := -dims.y * 0.5 + floor_index * 3.0
			var front := _make_box(Vector3(xp, yp, -dims.z * 0.5 - 0.045), Vector3(1.15, 1.25, 0.07), lit_mat if (seed_value + floor_index + column) % 6 == 0 else window_mat)
			building.add_child(front)
			building.add_child(_make_box(Vector3(xp, yp, dims.z * 0.5 + 0.045), Vector3(1.15, 1.25, 0.07), window_mat))
			building.add_child(_make_box(Vector3(-dims.x * 0.5 - 0.045, yp, xp), Vector3(0.07, 1.25, 1.15), window_mat))
			building.add_child(_make_box(Vector3(dims.x * 0.5 + 0.045, yp, xp), Vector3(0.07, 1.25, 1.15), window_mat))
	var storefront := _make_box(Vector3(0, -dims.y * 0.5 + 1.25, -dims.z * 0.5 - 0.055), Vector3(dims.x * 0.72, 2.25, 0.09), _mat(Color(0.07, 0.12, 0.15), 0.3, 0.2))
	building.add_child(storefront)
	var sign_mat := _mat(Color(0.12, 0.35, 0.42), 0.2, 0.3)
	sign_mat.emission_enabled = true
	sign_mat.emission = Color(0.04, 0.16, 0.2)
	sign_mat.emission_energy_multiplier = 0.65
	building.add_child(_make_box(Vector3(0, -dims.y * 0.5 + 2.65, -dims.z * 0.5 - 0.12), Vector3(dims.x * 0.78, 0.42, 0.12), sign_mat))
	add_child(building)

func _build_street_furniture() -> void:
	for offset in range(-100, 101, 25):
		_add_lamp(Vector3(13.2, 0, float(offset)))
		_add_lamp(Vector3(-13.2, 0, float(offset)))
		_add_lamp(Vector3(float(offset), 0, 13.2))
		_add_lamp(Vector3(float(offset), 0, -13.2))
	for offset in range(-90, 91, 30):
		_add_tree(Vector3(15.8, 0, float(offset)))
		_add_tree(Vector3(-15.8, 0, float(offset)))
		_add_tree(Vector3(float(offset), 0, 15.8))
		_add_tree(Vector3(float(offset), 0, -15.8))

func _add_lamp(at: Vector3) -> void:
	var metal := _mat(Color(0.12, 0.14, 0.16), 0.75, 0.3)
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.055
	pole_mesh.bottom_radius = 0.085
	pole_mesh.height = 5.2
	pole.mesh = pole_mesh
	pole.position = at + Vector3(0, 2.6, 0)
	pole.material_override = metal
	add_child(pole)
	_add_box(at + Vector3(0.45, 5.05, 0), Vector3(0.95, 0.09, 0.12), metal)
	var lamp_mat := _mat(Color(1.0, 0.82, 0.55), 0, 0.2)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.62, 0.28)
	lamp_mat.emission_energy_multiplier = 1.2
	_add_box(at + Vector3(0.82, 4.98, 0), Vector3(0.42, 0.14, 0.28), lamp_mat)

func _add_tree(at: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 2.5
	trunk.mesh = trunk_mesh
	trunk.position = at + Vector3(0, 1.25, 0)
	trunk.material_override = _mat(Color(0.22, 0.13, 0.08), 0, 1)
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.35
	crown_mesh.height = 2.5
	crown.mesh = crown_mesh
	crown.position = at + Vector3(0, 3.15, 0)
	crown.material_override = _mat(Color(0.12, 0.28, 0.16), 0, 1)
	add_child(crown)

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

func _add_road(at: Vector3, dims: Vector3) -> void:
	_add_box(at, dims, _mat(Color(0.055, 0.064, 0.073), 0, 0.96))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(load("res://scripts/player.gd"))
	player.position = Vector3(0, 0.15, 8)
	add_child(player)

func _build_car() -> void:
	car = CharacterBody3D.new()
	car.name = "PlayerCar"
	car.set_script(load("res://scripts/car.gd"))
	car.position = Vector3(0, 0.1, 2)
	add_child(car)
	car.set_physics_process(false)

func _build_traffic() -> void:
	var traffic_colors := [Color(0.12, 0.24, 0.58), Color(0.72, 0.72, 0.68), Color(0.12, 0.12, 0.14), Color(0.62, 0.34, 0.08), Color(0.08, 0.34, 0.25)]
	for i in range(8):
		var traffic_car := CharacterBody3D.new()
		traffic_car.name = "TrafficCar_%02d" % i
		traffic_car.set_script(load("res://scripts/traffic_car.gd"))
		traffic_car.set("start_segment", i % 4)
		traffic_car.set("start_progress", 0.12 + float(i / 4) * 0.48)
		traffic_car.set("cruise_speed", 9.0 + float(i % 3) * 1.5)
		traffic_car.set("paint_color", traffic_colors[i % traffic_colors.size()])
		add_child(traffic_car)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_label = Label.new()
	hud_label.position = Vector2(24, 20)
	hud_label.add_theme_font_size_override("font_size", 22)
	hud_label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hud_label)
	prompt_label = Label.new()
	prompt_label.anchor_left = 0.5
	prompt_label.anchor_top = 1.0
	prompt_label.anchor_right = 0.5
	prompt_label.anchor_bottom = 1.0
	prompt_label.position = Vector2(-190, -62)
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(prompt_label)
	mission_label = Label.new()
	mission_label.text = "СВОБОДНЫЙ РЕЖИМ  •  ГОРОДСКОЙ РАЙОН"
	mission_label.position = Vector2(24, 54)
	mission_label.add_theme_font_size_override("font_size", 14)
	mission_label.add_theme_color_override("font_color", Color(0.78, 0.84, 0.9))
	layer.add_child(mission_label)

func _enter_car() -> void:
	driving = true
	car.set_physics_process(true)
	player.visible = false
	player.set_physics_process(false)
	player.camera.current = false
	car.camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _exit_car() -> void:
	driving = false
	car.set_physics_process(false)
	car.camera.current = false
	player.global_position = car.global_position + car.global_transform.basis.x * 2.2 + Vector3.UP * 0.2
	player.velocity = Vector3.ZERO
	player.visible = true
	player.set_physics_process(true)
	player.camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _format_cash(value: int) -> String:
	var raw := str(value)
	var result := ""
	while raw.length() > 3:
		result = " " + raw.substr(raw.length() - 3) + result
		raw = raw.substr(0, raw.length() - 3)
	return raw + result

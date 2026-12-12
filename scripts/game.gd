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
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(car):
		return
	if driving:
		prompt_label.text = "E — выйти из автомобиля"
	else:
		var distance := player.global_position.distance_to(car.global_position)
		prompt_label.text = "E — сесть в автомобиль" if distance < 4.0 else "WASD — движение   SPACE — прыжок"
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
	sky_mat.sky_top_color = Color(0.12, 0.28, 0.48)
	sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.82)
	sky_mat.ground_bottom_color = Color(0.12, 0.13, 0.15)
	sky_mat.ground_horizon_color = Color(0.48, 0.5, 0.48)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.7
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 260)
	ground_mesh.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.19, 0.23, 0.2)
	ground_mat.roughness = 1.0
	ground_mesh.material_override = ground_mat
	ground.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(260, 0.2, 260)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.1
	ground.add_child(ground_collision)
	add_child(ground)

	_add_road(Vector3(0, 0.015, 0), Vector3(18, 0.03, 220))
	_add_road(Vector3(0, 0.02, 0), Vector3(220, 0.03, 18))
	for i in range(-9, 10):
		if i == 0:
			continue
		_add_box_visual(Vector3(0, 0.04, i * 10.0), Vector3(0.16, 0.02, 4.0), Color(0.9, 0.78, 0.34))
		_add_box_visual(Vector3(i * 10.0, 0.04, 0), Vector3(4.0, 0.02, 0.16), Color(0.9, 0.78, 0.34))

func _build_city() -> void:
	var palette := [Color(0.42, 0.44, 0.46), Color(0.55, 0.48, 0.39), Color(0.34, 0.4, 0.46), Color(0.58, 0.57, 0.52), Color(0.3, 0.34, 0.36)]
	for x in range(-5, 6):
		for z in range(-5, 6):
			if abs(x) <= 1 or abs(z) <= 1:
				continue
			var height := 8.0 + float(((x * 17 + z * 11) % 7 + 7) % 7) * 2.2
			var size := Vector3(7.0, height, 7.0)
			var pos := Vector3(x * 20.0, height * 0.5, z * 20.0)
			_create_building(pos, size, palette[abs(x * 3 + z * 5) % palette.size()])

func _create_building(at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var building := StaticBody3D.new()
	building.position = at
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.82
	mesh_instance.material_override = mat
	building.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	building.add_child(collision)
	add_child(building)
	# Simple rows of lit windows make the block read as a city.
	var floors := int(dimensions.y / 3.0)
	for floor_index in range(1, floors):
		for side in [-1.0, 1.0]:
			var window := MeshInstance3D.new()
			var window_mesh := BoxMesh.new()
			window_mesh.size = Vector3(1.0, 1.1, 0.06)
			window.mesh = window_mesh
			window.position = Vector3(side * dimensions.x * 0.24, -dimensions.y * 0.5 + floor_index * 3.0, -dimensions.z * 0.5 - 0.04)
			var window_mat := StandardMaterial3D.new()
			window_mat.albedo_color = Color(0.16, 0.22, 0.27)
			window_mat.metallic = 0.2
			window.material_override = window_mat
			building.add_child(window)

func _add_road(at: Vector3, dimensions: Vector3) -> void:
	_add_box_visual(at, dimensions, Color(0.075, 0.085, 0.095))

func _add_box_visual(at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	part.mesh = box
	part.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.95
	part.material_override = mat
	add_child(part)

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

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_label = Label.new()
	hud_label.position = Vector2(24, 20)
	hud_label.add_theme_font_size_override("font_size", 22)
	hud_label.add_theme_color_override("font_color", Color(1, 1, 1))
	layer.add_child(hud_label)
	prompt_label = Label.new()
	prompt_label.anchor_left = 0.5
	prompt_label.anchor_top = 1.0
	prompt_label.anchor_right = 0.5
	prompt_label.anchor_bottom = 1.0
	prompt_label.position = Vector2(-190, -62)
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.add_theme_color_override("font_color", Color(1, 1, 1))
	layer.add_child(prompt_label)
	mission_label = Label.new()
	mission_label.text = "СВОБОДНЫЙ РЕЖИМ  •  ГОРОДСКОЙ РАЙОН"
	mission_label.position = Vector2(24, 54)
	mission_label.add_theme_font_size_override("font_size", 14)
	mission_label.add_theme_color_override("font_color", Color(0.78, 0.84, 0.9))
	layer.add_child(mission_label)

func _enter_car() -> void:
	driving = true
	player.visible = false
	player.set_physics_process(false)
	player.camera.current = false
	car.camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _exit_car() -> void:
	driving = false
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

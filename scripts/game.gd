extends Node3D

var player: CharacterBody3D
var car: CharacterBody3D
var driving := false
var cash := 2500
var hud_label: Label
var prompt_label: Label
var mission_label: Label
var shop_panel: PanelContainer
var shop_status: Label
var weapon_label: Label
var shop_position := Vector3(-18, 0, 18)
var selected_weapon := "Нет"
var weapon_model: Node3D
var traffic_hits := 0
var wanted_level: int = 0
var police_cars: Array[Node3D] = []
var error_label: Label
var error_timer: Timer
var player_spawn := Vector3(0, 0.15, 8)
var _traffic_contact_ids: Dictionary = {}
var pedestrians: Array[Node3D] = []
var player_health: float = 100.0
var health_bar: ProgressBar
var health_label: Label
var _police_damage_timer: float = 0.0
var _shoot_cooldown: float = 0.0
var _police_deployment_checked: Dictionary = {}

func _ready() -> void:
	_build_environment()
	_build_city()
	_build_player()
	_build_car()
	_build_traffic()
	_build_pedestrians()
	_build_weapon_shop()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(car):
		return
	if driving:
		prompt_label.text = "E — выйти из автомобиля"
	elif player.global_position.distance_to(shop_position) < 9.0:
		prompt_label.text = "E — открыть магазин оружия"
	else:
		prompt_label.text = "E — сесть в автомобиль" if player.global_position.distance_to(car.global_position) < 4.0 else "WASD — движение   SPACE — прыжок"
	_check_traffic_impacts()
	_update_player_health(delta)
	_update_police_deployment()
	_update_combat(delta)
	hud_label.text = "GRANDCITY     $ %s     РОЗЫСК: %s" % [_format_cash(cash), "★".repeat(wanted_level)]
	if is_instance_valid(health_bar):
		health_bar.value = player_health
		health_label.text = "ЗДОРОВЬЕ  %d / 100" % int(round(player_health))
	if is_instance_valid(weapon_label):
		weapon_label.text = "ОРУЖИЕ: %s  |  ЛКМ — стрелять" % selected_weapon

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and shop_panel.visible:
			shop_panel.hide()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.keycode == KEY_E:
			if shop_panel.visible:
				shop_panel.hide()
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif not driving and player.global_position.distance_to(shop_position) < 9.0:
				shop_panel.show()
				_refresh_shop_status()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			elif driving:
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
	var palette: Array[Color] = [Color(0.36, 0.39, 0.42), Color(0.49, 0.43, 0.36), Color(0.28, 0.35, 0.41), Color(0.54, 0.53, 0.48), Color(0.27, 0.30, 0.32), Color(0.42, 0.34, 0.29)]
	for x in range(-3, 3):
		for z in range(-3, 3):
			var seed_value: int = absi(x * 37 + z * 23)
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
	player.position = player_spawn
	add_child(player)

func _build_car() -> void:
	car = CharacterBody3D.new()
	car.name = "PlayerCar"
	car.set_script(load("res://scripts/car.gd"))
	car.position = Vector3(0, 0.1, 2)
	add_child(car)
	car.set_physics_process(false)

func _build_traffic() -> void:
	var traffic_colors := [Color(0.12, 0.24, 0.58), Color(0.72, 0.72, 0.68), Color(0.12, 0.12, 0.14), Color(0.62, 0.34, 0.08), Color(0.08, 0.34, 0.25), Color(0.55, 0.08, 0.07), Color(0.42, 0.44, 0.46), Color(0.78, 0.72, 0.52)]
	for i in range(28):
		var traffic_car := CharacterBody3D.new()
		traffic_car.name = "TrafficCar_%02d" % i
		traffic_car.set_script(load("res://scripts/traffic_car.gd"))
		traffic_car.set("start_segment", int(float(i) * 4.0 / 28.0))
		traffic_car.set("start_progress", fposmod(float(i) * 0.571, 1.0))
		traffic_car.set("cruise_speed", 8.5 + float(i % 6) * 1.15)
		traffic_car.set("paint_color", traffic_colors[i % traffic_colors.size()])
		add_child(traffic_car)

func _build_pedestrians() -> void:
	var shirts: Array[Color] = [Color(0.12, 0.28, 0.68), Color(0.62, 0.16, 0.12), Color(0.12, 0.42, 0.28), Color(0.65, 0.48, 0.16), Color(0.38, 0.2, 0.52), Color(0.24, 0.34, 0.38)]
	for i in range(30):
		var cell_x: int = -240 + (i % 6) * 80
		var cell_z: int = -240 + int(i / 6) * 80
		var route: Array[Vector3] = [Vector3(float(cell_x) + 10.0, 0.1, float(cell_z) + 10.0), Vector3(float(cell_x) + 70.0, 0.1, float(cell_z) + 10.0), Vector3(float(cell_x) + 70.0, 0.1, float(cell_z) + 70.0), Vector3(float(cell_x) + 10.0, 0.1, float(cell_z) + 70.0)]
		var npc := CharacterBody3D.new()
		npc.name = "Pedestrian_%02d" % i
		npc.set_script(load("res://scripts/pedestrian.gd"))
		npc.set("route", route)
		npc.set("route_index", i % route.size())
		npc.set("shirt_color", shirts[i % shirts.size()])
		npc.set("walk_speed", 1.8 + float(i % 5) * 0.22)
		add_child(npc)
		pedestrians.append(npc)

func _build_weapon_shop() -> void:
	var shop := StaticBody3D.new()
	shop.name = "WeaponShop"
	shop.position = shop_position
	var wall_mat := _mat(Color(0.12, 0.15, 0.18), 0.25, 0.65)
	var glass_mat := _mat(Color(0.025, 0.11, 0.15), 0.35, 0.18)
	var sign_mat := _mat(Color(0.05, 0.55, 0.68), 0.2, 0.25)
	sign_mat.emission_enabled = true
	sign_mat.emission = Color(0.02, 0.48, 0.7)
	sign_mat.emission_energy_multiplier = 1.8
	var body_mesh := _make_box(Vector3(0, 3.0, 0), Vector3(14, 6, 12), wall_mat)
	shop.add_child(body_mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(14, 6, 12)
	collision.shape = shape
	collision.position.y = 3.0
	shop.add_child(collision)
	shop.add_child(_make_box(Vector3(0, 4.2, -6.08), Vector3(8.8, 1.8, 0.12), glass_mat))
	shop.add_child(_make_box(Vector3(0, 5.2, -6.18), Vector3(9.8, 0.65, 0.18), sign_mat))
	var sign_text := Label3D.new()
	sign_text.text = "ОРУЖИЕ  •  AMMO"
	sign_text.position = Vector3(0, 5.2, -6.31)
	sign_text.font_size = 64
	sign_text.pixel_size = 0.012
	sign_text.modulate = Color(0.7, 0.96, 1.0)
	shop.add_child(sign_text)

	# Высокая светящаяся метка, чтобы магазин было видно издалека.
	var marker := Node3D.new()
	marker.name = "WeaponShopMarker"
	marker.position = Vector3(0, 6.0, 0)
	shop.add_child(marker)
	var beacon_mat := _mat(Color(0.05, 0.78, 1.0), 0.25, 0.2)
	beacon_mat.emission_enabled = true
	beacon_mat.emission = Color(0.02, 0.55, 1.0)
	beacon_mat.emission_energy_multiplier = 3.0
	var beacon := MeshInstance3D.new()
	var beacon_mesh := CylinderMesh.new()
	beacon_mesh.top_radius = 0.09
	beacon_mesh.bottom_radius = 0.16
	beacon_mesh.height = 3.2
	beacon.mesh = beacon_mesh
	beacon.position.y = 1.6
	beacon.material_override = beacon_mat
	marker.add_child(beacon)

	var marker_ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.48
	ring_mesh.outer_radius = 0.62
	marker_ring.mesh = ring_mesh
	marker_ring.position.y = 3.0
	marker_ring.material_override = beacon_mat
	marker.add_child(marker_ring)

	# Простая объёмная пиктограмма пистолета над вывеской.
	marker.add_child(_make_box(Vector3(0, 3.65, 0), Vector3(1.05, 0.16, 0.24), beacon_mat))
	marker.add_child(_make_box(Vector3(-0.2, 3.43, 0), Vector3(0.22, 0.42, 0.22), beacon_mat))
	marker.add_child(_make_box(Vector3(0.52, 3.65, 0), Vector3(0.28, 0.28, 0.28), beacon_mat))

	var marker_text := Label3D.new()
	marker_text.name = "WeaponShopMarkerText"
	marker_text.text = "ОРУЖИЕ\\nМАГАЗИН"
	marker_text.position = Vector3(0, 4.65, 0)
	marker_text.font_size = 76
	marker_text.pixel_size = 0.012
	marker_text.modulate = Color(0.72, 0.96, 1.0)
	marker_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(marker_text)
	add_child(shop)

	shop_panel = PanelContainer.new()
	shop_panel.name = "WeaponShopMenu"
	shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	shop_panel.position = Vector2(-220, -190)
	shop_panel.custom_minimum_size = Vector2(440, 380)
	shop_panel.hide()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.055, 0.075, 0.97)
	panel_style.border_color = Color(0.12, 0.62, 0.78)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 22
	panel_style.content_margin_right = 22
	panel_style.content_margin_top = 18
	panel_style.content_margin_bottom = 18
	shop_panel.add_theme_stylebox_override("panel", panel_style)
	var shop_layer := CanvasLayer.new()
	shop_layer.layer = 5
	add_child(shop_layer)
	shop_layer.add_child(shop_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	shop_panel.add_child(column)
	var title := Label.new()
	title.text = "ОРУЖЕЙНЫЙ МАГАЗИН"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color(0.35, 0.85, 1.0))
	column.add_child(title)
	shop_status = Label.new()
	shop_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_status.add_theme_font_size_override("font_size", 17)
	column.add_child(shop_status)
	_add_shop_item(column, "Пистолет", "Надёжное оружие на каждый день", 500)
	_add_shop_item(column, "Дробовик", "Мощный выстрел на близкой дистанции", 1200)
	_add_shop_item(column, "Штурмовая винтовка", "Универсальное автоматическое оружие", 2000)
	var close_button := Button.new()
	close_button.text = "Закрыть  [ESC]"
	close_button.custom_minimum_size.y = 42
	close_button.pressed.connect(func():
		shop_panel.hide()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	column.add_child(close_button)

func _add_shop_item(parent: VBoxContainer, weapon_name: String, description: String, price: int) -> void:
	var button := Button.new()
	button.text = "%s  —  $%d\n%s" % [weapon_name, price, description]
	button.custom_minimum_size.y = 66
	button.pressed.connect(_buy_weapon.bind(weapon_name, price))
	parent.add_child(button)

func _buy_weapon(weapon_name: String, price: int) -> void:
	if cash < price:
		shop_status.text = "Не хватает денег! Баланс: $%s" % _format_cash(cash)
		return
	cash -= price
	selected_weapon = weapon_name
	_equip_weapon_model()
	_refresh_shop_status()
	hud_label.text = "GRANDCITY     $ %s     ОРУЖИЕ: %s" % [_format_cash(cash), selected_weapon]

func _refresh_shop_status() -> void:
	shop_status.text = "Баланс: $%s     Выбрано: %s" % [_format_cash(cash), selected_weapon]

func _equip_weapon_model() -> void:
	if is_instance_valid(weapon_model):
		weapon_model.queue_free()
	weapon_model = Node3D.new()
	weapon_model.name = "EquippedWeapon"
	weapon_model.position = Vector3(0.43, 1.2, -0.28)
	player.add_child(weapon_model)
	var dark := _mat(Color(0.045, 0.055, 0.065), 0.65, 0.32)
	var metal := _mat(Color(0.22, 0.25, 0.28), 0.82, 0.24)
	var barrel_length := 0.48 if selected_weapon == "Пистолет" else (0.72 if selected_weapon == "Дробовик" else 0.95)
	weapon_model.add_child(_make_box(Vector3(0, 0, -0.18), Vector3(0.13, 0.13, barrel_length), dark))
	weapon_model.add_child(_make_box(Vector3(0, -0.11, -0.05), Vector3(0.11, 0.23, 0.14), metal))
	weapon_model.add_child(_make_box(Vector3(0, 0.08, -0.2), Vector3(0.16, 0.045, 0.24), metal))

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

	health_label = Label.new()
	health_label.position = Vector2(24, 78)
	health_label.add_theme_font_size_override("font_size", 16)
	health_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.62))
	layer.add_child(health_label)
	health_bar = ProgressBar.new()
	health_bar.position = Vector2(24, 102)
	health_bar.custom_minimum_size = Vector2(230, 18)
	health_bar.size = Vector2(230, 18)
	health_bar.min_value = 0
	health_bar.max_value = 100
	health_bar.value = 100
	layer.add_child(health_bar)
	weapon_label = Label.new()
	weapon_label.position = Vector2(24, 130)
	weapon_label.add_theme_font_size_override("font_size", 15)
	weapon_label.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	layer.add_child(weapon_label)
	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.anchor_left = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.position = Vector2(-7, -15)
	crosshair.add_theme_font_size_override("font_size", 25)
	crosshair.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(crosshair)

	error_label = Label.new()
	error_label.name = "VehicleImpactError"
	error_label.anchor_left = 0.5
	error_label.anchor_top = 0.38
	error_label.anchor_right = 0.5
	error_label.anchor_bottom = 0.38
	error_label.offset_left = -330
	error_label.offset_top = -70
	error_label.offset_right = 330
	error_label.offset_bottom = 70
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	error_label.add_theme_font_size_override("font_size", 30)
	error_label.add_theme_color_override("font_color", Color(1.0, 0.18, 0.12))
	error_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	error_label.add_theme_constant_override("shadow_offset_x", 3)
	error_label.add_theme_constant_override("shadow_offset_y", 3)
	error_label.text = "FATAL ERROR\\nVEHICLE IMPACT LIMIT EXCEEDED\\nRESPAWNING..."
	error_label.hide()
	layer.add_child(error_label)

	error_timer = Timer.new()
	error_timer.one_shot = true
	error_timer.wait_time = 2.8
	error_timer.timeout.connect(func(): error_label.hide())
	layer.add_child(error_timer)

func _update_police_deployment() -> void:
	if wanted_level <= 0 or not is_instance_valid(player):
		return
	for police_car in police_cars:
		if not is_instance_valid(police_car):
			continue
		var police_id: int = police_car.get_instance_id()
		if _police_deployment_checked.has(police_id):
			continue
		if police_car.global_position.distance_to(player.global_position) > 24.0:
			continue
		# Сначала патрульная машина полностью тормозит, затем открывается выход.
		police_car.set("deployment_requested", true)
		if police_car.velocity.length() > 0.45:
			continue
		police_car.set("pursuit_active", false)
		_police_deployment_checked[police_id] = true
		var exit_right: Vector3 = police_car.global_transform.basis.x
		for side in [-1.0, 1.0]:
			var officer := CharacterBody3D.new()
			officer.name = "ArmedPoliceOfficer_%d_%s" % [police_id, "L" if side < 0.0 else "R"]
			officer.set_script(load("res://scripts/police_officer.gd"))
			officer.set("target", player)
			officer.set("game_controller", self)
			officer.set("shirt_color", Color(0.035, 0.07, 0.14))
			add_child(officer)
			officer.global_position = police_car.global_position + exit_right * side * 2.2 + Vector3(0, 0.12, 0.0)

func _apply_police_bullet(hit_position: Vector3) -> void:
	if driving or not is_instance_valid(player):
		return
	var local_hit: Vector3 = player.to_local(hit_position)
	var multiplier: float = 1.0
	var zone: String = "тело"
	if local_hit.y >= 1.48:
		multiplier = 1.5
		zone = "голова"
	elif local_hit.y < 0.68:
		multiplier = 0.55
		zone = "ноги"
	var damage: float = 4.0 * multiplier
	player_health = maxf(0.0, player_health - damage)
	if is_instance_valid(health_bar):
		health_bar.value = player_health
		health_label.text = "ЗДОРОВЬЕ  %d / 100  (-%d: %s)" % [int(round(player_health)), int(round(damage)), zone]
	if player_health <= 0.0:
		player.global_position = player_spawn
		player.velocity = Vector3.ZERO
		player_health = 100.0

func _update_combat(delta: float) -> void:
	_shoot_cooldown = maxf(0.0, _shoot_cooldown - delta)
	if driving or (shop_panel != null and shop_panel.visible) or selected_weapon == "Нет":
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _shoot_cooldown <= 0.0:
		_fire_weapon()
		_shoot_cooldown = 0.34 if selected_weapon == "Пистолет" else (0.82 if selected_weapon == "Дробовик" else 0.12)

func _fire_weapon() -> void:
	if not is_instance_valid(player) or not is_instance_valid(player.camera):
		return
	var camera: Camera3D = player.camera
	var pellets: int = 7 if selected_weapon == "Дробовик" else 1
	var damage: float = 45.0 if selected_weapon == "Пистолет" else (16.0 if selected_weapon == "Дробовик" else 24.0)
	var space := get_world_3d().direct_space_state
	for pellet in range(pellets):
		var spread_x: float = randf_range(-0.075, 0.075) if pellets > 1 else 0.0
		var spread_y: float = randf_range(-0.055, 0.055) if pellets > 1 else 0.0
		var direction: Vector3 = (-camera.global_transform.basis.z + camera.global_transform.basis.x * spread_x + camera.global_transform.basis.y * spread_y).normalized()
		var origin: Vector3 = camera.global_position + direction * 0.45
		var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 100.0)
		query.exclude = [player.get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			continue
		var collider: Object = hit.get("collider")
		if collider != null and collider.has_method("take_damage"):
			collider.call("take_damage", damage)

func _update_player_health(delta: float) -> void:
	if driving or wanted_level <= 0:
		return
	_police_damage_timer = maxf(0.0, _police_damage_timer - delta)
	if _police_damage_timer > 0.0:
		return
	for police in police_cars:
		if is_instance_valid(police) and police.global_position.distance_to(player.global_position) < 5.8:
			player_health = maxf(0.0, player_health - 9.0)
			_police_damage_timer = 1.0
			if player_health <= 0.0:
				player.global_position = player_spawn
				player.velocity = Vector3.ZERO
				player_health = 100.0
			return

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
 
func _check_traffic_impacts() -> void:
	if shop_panel != null and shop_panel.visible:
		return
	var current_contacts: Dictionary = {}
	var impact_vehicle: bool = driving
	var impact_target: Node3D = car if impact_vehicle else player
	if not is_instance_valid(impact_target):
		return

	for traffic_car in get_tree().get_nodes_in_group("traffic"):
		if not is_instance_valid(traffic_car):
			continue
		# Проверяем пересечение в локальных координатах движущегося автомобиля.
		# Порог увеличен, чтобы столкновения на скорости не пропускались между кадрами.
		var local_target: Vector3 = traffic_car.to_local(impact_target.global_position)
		var touching: bool
		if impact_vehicle:
			touching = absf(local_target.x) < 2.15 and absf(local_target.z) < 3.65 and absf(local_target.y) < 2.0
		else:
			touching = absf(local_target.x) < 1.35 and absf(local_target.z) < 2.35 and absf(local_target.y) < 2.0
		if touching:
			var traffic_id: int = traffic_car.get_instance_id()
			current_contacts[traffic_id] = true
			if not _traffic_contact_ids.has(traffic_id):
				traffic_hits += 1
				if traffic_hits >= 5:
					_trigger_traffic_easter_egg(impact_vehicle)
					return
	_traffic_contact_ids = current_contacts

func _trigger_traffic_easter_egg(by_vehicle: bool) -> void:
	traffic_hits = 0
	wanted_level = mini(wanted_level + 1, 5)
	_update_police_pursuit()
	_traffic_contact_ids.clear()
	if by_vehicle:
		car.global_position = Vector3(0, 0.1, 2)
		car.global_rotation = Vector3.ZERO
		car.speed = 0.0
		car.velocity = Vector3.ZERO
		car.camera.current = true
	else:
		player.global_position = player_spawn
		player.velocity = Vector3.ZERO
		player.rotation.y = 0.0
		player.camera.rotation.x = deg_to_rad(-14)
	error_label.show()
	error_timer.start()



func _update_police_pursuit() -> void:
	var target: Node3D = car if driving else player
	var desired_count: int = 2 if wanted_level == 1 else wanted_level + 1
	while police_cars.size() < desired_count:
		var index: int = police_cars.size()
		var police := CharacterBody3D.new()
		police.name = "PolicePursuit_%02d" % index
		police.set_script(load("res://scripts/police_car.gd"))
		var angle: float = float(index) * TAU / float(maxi(desired_count, 2))
		police.position = target.global_position + Vector3(cos(angle) * 24.0, 0.1, sin(angle) * 24.0)
		police.set("target", target)
		add_child(police)
		police_cars.append(police)
	for police in police_cars:
		if is_instance_valid(police):
			police.set("target", target)
			police.set("pursuit_active", true)

func _format_cash(value: int) -> String:
	var raw := str(value)
	var result := ""
	while raw.length() > 3:
		result = " " + raw.substr(raw.length() - 3) + result
		raw = raw.substr(0, raw.length() - 3)
	return raw + result

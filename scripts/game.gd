extends Node3D

const Actor = preload("res://scripts/combat_actor.gd")
const KIT = "res://assets/packs/kaykit_dungeon/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/"
const WEAPONS = ["Rusted Kris", "Fang of the Hollow", "Nightglass Edge", "Vowbreaker"]
const WEAPON_IDS = ["rusted_kris", "fang_of_the_hollow", "nightglass_edge", "vowbreaker"]
const PRICES = [0, 400, 900, 1600, 50, 60, 500]
var rng := RandomNumberGenerator.new()
var world: Node3D
var hero: CharacterBody3D
var shadows: Array = []
var enemies: Array = []
var locked: Node3D
var camera: Camera3D
var camera_yaw := 0.0
var camera_pitch := -0.38
var camera_distance := 5.4
var room_title: Label
var room_title_timer := 0.0
var current_room := -1
var shake := 0.0
var stage := 0
var modal := true
var command := "Follow"
var gold := 0
var experience := 0
var level := 1
var points := 0
var stats := {"STR":10, "AGI":10, "VIT":10, "INT":10, "SENSE":10}
var mana := 180.0
var fury := 0.0
var potions := 3
var mana_potions := 2
var weapon := 0
var owned := [0]
var ember_buys := 0
var kills := 0
var elapsed := 0.0
var cooldowns := {"Q":0.0, "R":0.0, "F":0.0, "X":0.0, "dodge":0.0}
var ui: CanvasLayer
var hud: Label
var hud_bars: Array[ProgressBar] = []
var boss_bar: ProgressBar
var boss_title: Label
var message: Label
var prompt: Label
var panel: PanelContainer
var panel_box: VBoxContainer
var fade: ColorRect
var toast_timer := 0.0
var door_left: Node3D
var door_right: Node3D
var door_open := false
var transitioning := false
var merchant_position := Vector3(5, 0, -22)
var exit_position := Vector3(0, 0, -48)
var chest_positions: Array[Vector3] = []
var collected_chests: Array[int] = []
var heavy_start := 0
var voice_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var boss_music := false
var lock_marker: Label3D
var flurry_hits := 0
var flurry_timer := 0.0
var nearby_lights: Array[OmniLight3D] = []
var flicker_lights: Array = []
var menu_world: Node3D
var menu_time := 0.0
var light_timer := 0.0
var footstep_timer := 0.0
var software_mode := false
var selected_shadow_idx := 0
var last_attack_cmd_time := 0.0
var shift_press_time := 0.0
var is_sprinting := false

func _ready() -> void:
	software_mode = RenderingServer.get_video_adapter_name().to_lower().contains("llvmpipe")
	get_viewport().mesh_lod_threshold = 8.0 if software_mode else 2.0
	get_viewport().scaling_3d_scale = 0.5 if software_mode else 1.0
	if software_mode:
		get_window().size = Vector2i(1280, 720)
	rng.randomize()
	make_ui()
	voice_player = AudioStreamPlayer.new()
	add_child(voice_player)
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -16
	add_child(music_player)
	show_menu()

func new_game() -> void:
	gold = 0
	experience = 0
	level = 1
	points = 0
	stats = {"STR":10, "AGI":10, "VIT":10, "INT":10, "SENSE":10}
	mana = 180
	fury = 0
	potions = 3
	mana_potions = 2
	weapon = 0
	owned = [0]
	ember_buys = 0
	kills = 0
	elapsed = 0
	shadows.clear()
	load_stage(0)

func make_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Label.new()
	hud.position = Vector2(28, 22)
	hud.add_theme_font_size_override("font_size", 20)
	ui.add_child(hud)
	for i in range(3):
		var bar := ProgressBar.new()
		bar.position = Vector2(28, 215 + i * 18)
		bar.size = Vector2(260, 12)
		bar.show_percentage = false
		bar.modulate = [Color("d84a4a"), Color("4a7ad8"), Color("a35cf0")][i]
		ui.add_child(bar)
		hud_bars.append(bar)
	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(330, 32)
	boss_bar.size = Vector2(620, 14)
	boss_bar.show_percentage = false
	boss_bar.modulate = Color("e46140")
	ui.add_child(boss_bar)
	boss_title = Label.new()
	boss_title.position = Vector2(420, 5)
	ui.add_child(boss_title)
	message = Label.new()
	message.position = Vector2(300, 110)
	message.size.x = 700
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 22)
	message.modulate = Color("c3a4ff")
	room_title = Label.new()
	room_title.position = Vector2(240, 64)
	room_title.size.x = 800
	room_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_title.add_theme_font_size_override("font_size", 30)
	room_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	room_title.add_theme_constant_override("outline_size", 6)
	room_title.modulate = Color("e8c9a0")
	room_title.hide()
	ui.add_child(room_title)
	ui.add_child(message)
	prompt = Label.new()
	prompt.position = Vector2(250, 638)
	prompt.size.x = 800
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 20)
	ui.add_child(prompt)
	panel = PanelContainer.new()
	panel.position = Vector2(300, 95)
	panel.size = Vector2(680, 510)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.025, 0.06, 0.96)
	style.border_color = Color("8357c8")
	style.set_border_width_all(2)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	panel_box = VBoxContainer.new()
	panel_box.add_theme_constant_override("separation", 8)
	panel.add_child(panel_box)
	ui.add_child(panel)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	var glass_hud := preload("res://scripts/spire_hud.gd").new()
	glass_hud.game = self
	ui.add_child(glass_hud)
	hud.hide()
	message.hide()
	for bar in hud_bars:
		bar.hide()
	prompt.position = Vector2(930, 662)
	prompt.size.x = 330
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prompt.modulate = Color(0.75, 0.7, 0.85, 0.55)
	prompt.add_theme_font_size_override("font_size", 13)
	boss_bar.position.x = 390
	boss_title.position.x = 480

func clear_panel(heading: String) -> void:
	modal = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel.show()
	for child in panel_box.get_children():
		panel_box.remove_child(child)
		child.queue_free()
	var label := Label.new()
	label.text = heading
	label.add_theme_font_size_override("font_size", 28)
	label.modulate = Color("c9afff")
	panel_box.add_child(label)

func text_line(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_box.add_child(label)

func button(text: String, action: Callable, disabled := false) -> void:
	var control := Button.new()
	control.text = text
	control.disabled = disabled
	control.pressed.connect(action)
	panel_box.add_child(control)

func resume() -> void:
	panel.hide()
	modal = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func show_menu() -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	hero = null
	enemies.clear()
	shadows.clear()
	nearby_lights.clear()
	flicker_lights.clear()
	stage = 0
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	make_environment()
	build_plaza()
	camera = Camera3D.new()
	camera.fov = 58
	camera.current = true
	world.add_child(camera)
	menu_time = 0.0
	menu_camera(0.0)
	play_music("plaza")
	boss_bar.hide()
	boss_title.hide()
	clear_panel("A S H E N   S P I R E")
	panel.position = Vector2(60, 150)
	panel.size = Vector2(430, 10)
	text_line("A hunter. A gate. An army of shadows.")
	button("New Game", new_game)
	button("Continue", load_game, not FileAccess.file_exists(save_path()))
	button("Settings & Controls", show_settings)
	button("Bestiary & Combat Motions", func(): get_tree().change_scene_to_file("res://scenes/showcase.tscn"))
	button("Character Gallery", func(): get_tree().change_scene_to_file("res://scenes/animation_gallery.tscn"))
	button("Quit", func(): get_tree().quit())

func menu_camera(t: float) -> void:
	var angle := sin(t * 0.18) * 0.35
	camera.position = Vector3(sin(angle) * 11.0 + 2.0, 3.4 + sin(t * 0.3) * 0.3, 11.0 * cos(angle) + 4.0)
	camera.look_at(Vector3(0, 3.6, -11))

func show_settings() -> void:
	clear_panel("SETTINGS / CONTROLS")
	text_line("WASD move · Shift tap dodge / hold sprint · Space jump · Mouse orbit\nLMB combo (air slash in air) · Hold RMB heavy (falling slam in air)\nTab lock target · Z cycle shadow · 1 follow · 2 attack target (double-tap all) · 3 guard\nQ blink · R flurry · F dagger · X ultimate · G bind\nE interact · I stats · H health potion · J mana potion · Esc pause")
	text_line("Master volume")
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.05
	slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	slider.value_changed.connect(func(value): AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value, 0.0001))))
	panel_box.add_child(slider)
	button("Resume" if is_instance_valid(hero) else "Back", resume if is_instance_valid(hero) else show_menu)

func load_stage(number: int) -> void:
	var party := []
	for ally in shadows:
		if is_instance_valid(ally):
			party.append({"name":ally.title, "level":ally.level, "look":ally.look})
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	stage = number
	nearby_lights.clear()
	flicker_lights.clear()
	light_timer = 0
	enemies.clear()
	shadows.clear()
	locked = null
	collected_chests.clear()
	chest_positions.clear()
	door_open = false
	transitioning = false
	boss_music = false
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	make_environment()
	if stage == 0:
		build_plaza()
	else:
		build_floor()
	hero = Actor.new()
	hero.name = "Kaela"
	world.add_child(hero)
	hero.setup(self, "hero", "Kaela Voss", max_health(), hero_damage(), 4.2 * (1 + stats.AGI * 0.01))
	hero.position = Vector3(0, 0.2, 8 if stage == 0 else 5)
	hero.spawn_position = hero.position
	equip_weapon()
	for entry in party:
		spawn_shadow(entry.name, hero.position + SHADOW_SLOTS[shadows.size() % SHADOW_SLOTS.size()], entry.level, entry.look)
	if shadows.is_empty():
		spawn_shadow("Ser Vael", hero.position + SHADOW_SLOTS[0])
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 65
	world.add_child(camera)
	lock_marker = Label3D.new()
	lock_marker.text = "◇"
	lock_marker.font_size = 64
	lock_marker.pixel_size = 0.008
	lock_marker.modulate = Color("d3aaff")
	lock_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	world.add_child(lock_marker)
	play_music("plaza" if stage == 0 else "floor")
	resume()
	toast(["A Gate has chosen you. Enter the Ashen Spire.", "FLOOR 1  /  THE LOWER HALLS", "FLOOR 2  /  THE EMBER CHAPEL"][stage], 3.5)
	if stage == 0:
		audio("intro")
	else:
		audio("kaela_enter" if stage == 1 else "kaela_vharok")
	print("STAGE_READY ", stage)

func make_environment() -> void:
	var environment := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("120b0b") if stage == 1 else Color("07060d")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("a08672") if stage != 2 else Color("8a5a48")
	sky.ambient_light_energy = 1.35 if stage == 2 else 1.6
	sky.fog_enabled = true
	sky.fog_light_color = Color("2a1814") if stage == 1 else (Color("20142a") if stage != 2 else Color("2a0f12"))
	sky.fog_density = 0.011
	sky.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	sky.tonemap_exposure = 1.05
	sky.glow_enabled = true
	sky.glow_intensity = 0.8
	sky.glow_bloom = 0.08
	sky.adjustment_enabled = true
	sky.adjustment_contrast = 1.18
	sky.adjustment_saturation = 1.12
	environment.environment = sky
	world.add_child(environment)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48, -25, 0)
	moon.light_color = Color("c8b8c0") if stage == 1 else Color("a9a0d8")
	moon.light_energy = 1.6
	moon.shadow_enabled = not software_mode
	moon.directional_shadow_max_distance = 30.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	world.add_child(moon)

func block(at: Vector3, size: Vector3, color: Color, solid := true) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	var mat := castle_material()
	mesh.material_override = mat
	mesh.position = at
	world.add_child(mesh)
	if solid:
		mesh.create_trimesh_collision()
	return mesh

func castle_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/materials/castle_stone.gdshader")
	mat.set_shader_parameter("crack_glow", 0.9 if stage == 2 else 0.0)
	return mat

func obsidian_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("0b0a10")
	mat.metallic = 0.3
	mat.roughness = 0.55
	return mat

func kit(id: String, at: Vector3, scale_value := 1.0, rotation_value := 0.0) -> Node3D:
	if not ResourceLoader.exists(KIT + id + ".gltf"):
		return null
	var prop: Node3D = load(KIT + id + ".gltf").instantiate()
	world.add_child(prop)
	prop.position = at
	prop.scale = Vector3.ONE * scale_value
	prop.rotation.y = rotation_value
	for mesh in prop.find_children("*", "GeometryInstance3D", true, false):
		if id.begins_with("floor_") or id.begins_with("wall") or id == "column":
			mesh.material_override = castle_material()
		elif id in ["barrier", "stairs", "altar", "torch", "bed_decorated", "barrel_large", "chest"]:
			if id in ["barrier", "stairs", "altar"]:
				mesh.material_override = obsidian_material()
		mesh.visibility_range_end = 45.0
		mesh.visibility_range_end_margin = 3.0
	return prop

func light_at(at: Vector3, color: Color, energy := 2.0) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy * 3.8
	light.omni_range = 15
	light.distance_fade_enabled = true
	light.distance_fade_begin = 22
	light.distance_fade_length = 8
	kit("torch", at - Vector3(0, 0.3, 0), 0.8)
	world.add_child(light)
	nearby_lights.append(light)
	flicker_lights.append({"light":light, "base":energy * 3.8, "phase":rng.randf() * 10.0})
	var flame := CPUParticles3D.new()
	flame.position = at + Vector3(0, 0.12, 0)
	flame.amount = 8
	flame.lifetime = 0.7
	flame.direction = Vector3.UP
	flame.spread = 14
	flame.gravity = Vector3(0, 1.2, 0)
	flame.initial_velocity_min = 0.2
	flame.initial_velocity_max = 0.6
	flame.scale_amount_min = 0.5
	flame.scale_amount_max = 1.0
	var flame_ramp := Gradient.new()
	flame_ramp.colors = PackedColorArray([Color(color.lightened(0.5), 0.9), Color(color.darkened(0.4), 0.0)])
	flame.color_ramp = flame_ramp
	flame.mesh = glow_quad(0.3)
	flame.visibility_range_end = 26.0
	world.add_child(flame)
	var ember := MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.12
	orb.height = 0.32
	orb.radial_segments = 8
	orb.rings = 4
	ember.mesh = orb
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.material_override = mat
	ember.position = at
	world.add_child(ember)

func build_plaza() -> void:
	block(Vector3(0, -0.3, 0), Vector3(32, 0.6, 34), Color("30313b"))
	for x in [-15, 15]:
		block(Vector3(x, 1.4, 0), Vector3(1, 3, 33), Color("252632"))
		for z in [-12, -5, 2, 9]:
			var pillar := kit("column", Vector3(x * 0.8, 0, z), 1.7)
			for mesh in pillar.find_children("*", "GeometryInstance3D", true, false):
				mesh.material_override = obsidian_material()
			light_at(Vector3(x * 0.7, 2.6, z), Color("ff7a2e"), 2.2)
	block(Vector3(0, 2.5, -14), Vector3(30, 5, 1), Color("20212a"))
	for x in [-5.0, 5.0]:
		block(Vector3(x, 4, -12), Vector3(3.5, 8, 2.5), Color("24232e"))
	block(Vector3(0, 8, -12), Vector3(12, 1, 3), Color("33303d"))
	for x in [-6.5, 6.5]:
		brazier(Vector3(x, 0, -7))
	for x in [-9.0, 9.0]:
		brazier(Vector3(x, 0, 3))
	light_shaft(Vector3(0, 0, -9), 2.5, Color("9a6bff"))
	light_shaft(Vector3(-8, 0, 4), 1.4, Color("ff9a55"))
	light_shaft(Vector3(8, 0, 4), 1.4, Color("ff9a55"))
	var gate_path := "res://assets/models/spire_door.glb"
	if ResourceLoader.exists(gate_path):
		var gate: Node3D = load(gate_path).instantiate()
		world.add_child(gate)
		gate.position = Vector3(0, 0, -11)
		door_left = gate.find_child("DoorLeft", true, false)
		door_right = gate.find_child("DoorRight", true, false)
	else:
		door_left = block(Vector3(-1.6, 3.5, -11), Vector3(3.15, 7, 0.7), Color("38303f"), false)
		door_right = block(Vector3(1.6, 3.5, -11), Vector3(3.15, 7, 0.7), Color("38303f"), false)
	light_at(Vector3(0, 3, -10), Color("a36bff"), 4)
	particles(Vector3(0, 9, 0), Color("6c6478"), Vector3(14, 0, 15), Vector3(0.3, -0.7, 0), 160)
	particles(Vector3(0, 0.4, 0), Color("ff7a2e"), Vector3(13, 0, 14), Vector3(0.1, 1.2, 0), 70)
	for i in range(24):
		var x := rng.randf_range(-13, 13)
		if absf(x) > 4:
			block(Vector3(x, 0.15, rng.randf_range(-8, 12)), Vector3(rng.randf_range(0.3, 1.3), 0.3, 0.7), Color("49434b"))

func build_floor() -> void:
	preload("res://scripts/castle_levels.gd").new().build(self)

func brazier(at: Vector3) -> void:
	var bowl := MeshInstance3D.new()
	var cup := CylinderMesh.new()
	cup.top_radius = 0.5
	cup.bottom_radius = 0.28
	cup.height = 0.45
	cup.radial_segments = 10
	bowl.mesh = cup
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("0c0b10")
	iron.metallic = 0.5
	iron.roughness = 0.7
	bowl.material_override = iron
	bowl.position = at + Vector3(0, 1.0, 0)
	world.add_child(bowl)
	var stand := MeshInstance3D.new()
	var leg := CylinderMesh.new()
	leg.top_radius = 0.07
	leg.bottom_radius = 0.13
	leg.height = 1.0
	leg.radial_segments = 6
	stand.mesh = leg
	stand.material_override = iron
	stand.position = at + Vector3(0, 0.5, 0)
	world.add_child(stand)
	var fire := CPUParticles3D.new()
	fire.position = at + Vector3(0, 1.25, 0)
	fire.amount = 26
	fire.lifetime = 0.9
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.25
	fire.direction = Vector3.UP
	fire.spread = 12
	fire.gravity = Vector3(0, 1.6, 0)
	fire.initial_velocity_min = 0.4
	fire.initial_velocity_max = 1.1
	fire.scale_amount_min = 0.5
	fire.scale_amount_max = 1.3
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 0.75, 0.25, 0.9), Color(1, 0.25, 0.03, 0.0)])
	fire.color_ramp = ramp
	fire.mesh = glow_quad(0.38)
	world.add_child(fire)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 1.8, 0)
	light.light_color = Color("ff7a28")
	light.light_energy = 3.2
	light.omni_range = 12
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24
	light.distance_fade_length = 8
	world.add_child(light)
	nearby_lights.append(light)
	flicker_lights.append({"light":light, "base":3.2, "phase":rng.randf() * 10.0})

func glow_quad(size_value: float) -> QuadMesh:
	var radial := Gradient.new()
	radial.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = radial
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	texture.width = 48
	texture.height = 48
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(size_value, size_value)
	quad.material = material
	return quad

func light_shaft(at: Vector3, width: float, color: Color) -> void:
	var shaft := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = width * 0.25
	cone.bottom_radius = width
	cone.height = 9.0
	cone.radial_segments = 10
	cone.rings = 1
	shaft.mesh = cone
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/materials/light_shaft.gdshader")
	mat.set_shader_parameter("shaft_color", color)
	shaft.material_override = mat
	shaft.position = at + Vector3(0, 4.5, 0)
	shaft.visibility_range_end = 40.0
	world.add_child(shaft)

func bake_navigation() -> void:
	var region := NavigationRegion3D.new()
	var nav := NavigationMesh.new()
	nav.agent_radius = 0.5
	nav.cell_height = 0.25
	nav.agent_max_climb = 0.5
	nav.agent_height = 2.0
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	region.navigation_mesh = nav
	world.add_child(region)
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, source, world)
	NavigationServer3D.bake_from_source_geometry_data(nav, source)
	region.navigation_mesh = nav

func particles(at: Vector3, color: Color, area: Vector3, drift: Vector3, count: int) -> void:
	var effect := CPUParticles3D.new()
	effect.position = at
	effect.amount = count
	effect.lifetime = 8
	effect.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	effect.emission_box_extents = area
	effect.direction = drift.normalized()
	effect.initial_velocity_min = drift.length() * 0.7
	effect.initial_velocity_max = drift.length()
	effect.gravity = Vector3.ZERO
	effect.scale_amount_min = 0.015
	effect.scale_amount_max = 0.04
	effect.color = color
	var mesh := SphereMesh.new()
	mesh.radius = 1
	mesh.height = 2
	mesh.radial_segments = 4
	mesh.rings = 2
	effect.mesh = mesh
	world.add_child(effect)

func spawn_enemy(kind: String, at: Vector3) -> CharacterBody3D:
	var actor := Actor.new()
	world.add_child(actor)
	var names := {"imp":"Hollow Imp", "ghoul":"Ash Ghoul", "archer":"Cinder Archer", "hound":"Flame Hound", "warden":"The Horned Warden", "vharok":"Vharok, Lord of the Ember Chapel", "magus":"Hollow Magus"}
	var health: float = {"imp":55, "ghoul":125, "archer":75, "hound":80, "warden":1250, "vharok":2000, "magus":90}[kind]
	var power: float = {"imp":9, "ghoul":20, "archer":15, "hound":13, "warden":30, "vharok":30, "magus":16}[kind]
	var pace: float = {"imp":3.6, "ghoul":2.1, "archer":2.8, "hound":4.5, "warden":2.5, "vharok":2.8, "magus":2.6}[kind]
	actor.setup(self, kind, names[kind], health * (3.0 if stage == 2 else 2.4), power, pace)
	actor.position = at
	actor.spawn_position = at
	enemies.append(actor)
	return actor

const SHADOW_SLOTS := [Vector3(1.8, 0, 1.2), Vector3(-1.8, 0, 1.2), Vector3(3.0, 0, -0.4), Vector3(-3.0, 0, -0.4), Vector3(0, 0, 2.8)]

func shadow_slot(ally: Node3D) -> Vector3:
	return SHADOW_SLOTS[maxi(shadows.find(ally), 0) % SHADOW_SLOTS.size()]

# Older saves did not store a shadow's model, so recover it from its name.
func shadow_look(title: String) -> String:
	for pair in [["Imp", "imp"], ["Ghoul", "ghoul"], ["Archer", "archer"], ["Hound", "hound"], ["Warden", "warden"], ["Magus", "magus"]]:
		if pair[0] in title:
			return pair[1]
	return ""

func spawn_shadow(title: String, at: Vector3, shadow_level := 1, look := "") -> void:
	var ally := Actor.new()
	ally.look = look if look != "" else shadow_look(title)
	world.add_child(ally)
	ally.setup(self, "shadow", title, 180 * (1 + 0.08 * (shadow_level - 1)), 14 * (1 + 0.08 * (shadow_level - 1)), 4.5)
	ally.level = shadow_level
	ally.position = at
	ally.spawn_position = at
	shadows.append(ally)

func max_health() -> float:
	return 100.0 + stats.VIT * 10.0

func max_mana() -> float:
	return 100.0 + stats.INT * 8.0

func hero_damage() -> float:
	return [10, 18, 26, 35][weapon] * (1 + stats.STR * 0.02)

func crit_chance() -> float:
	return minf(0.8, stats.SENSE * 0.005)

func nearest_enemy(at: Vector3, radius: float) -> Node3D:
	var nearest: Node3D
	var best := radius
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead:
			var distance := at.distance_to(enemy.global_position)
			if distance < best:
				best = distance
				nearest = enemy
	return nearest

func _process(dt: float) -> void:
	if not is_instance_valid(hero):
		if is_instance_valid(camera) and modal:
			menu_time += dt
			menu_camera(menu_time)
			elapsed_flicker(dt)
		return
	if modal:
		return
	elapsed += dt
	light_timer -= dt
	for entry in flicker_lights:
		if is_instance_valid(entry.light):
			var t := elapsed * 9.0 + float(entry.phase)
			entry.light.light_energy = float(entry.base) * (0.82 + 0.12 * sin(t) + 0.08 * sin(t * 2.7 + 1.3))
	if light_timer <= 0:
		light_timer = 0.25
		nearby_lights.sort_custom(func(a, b): return a.position.distance_squared_to(hero.position) < b.position.distance_squared_to(hero.position))
		for index in range(nearby_lights.size()):
			var light := nearby_lights[index]
			light.visible = index < (4 if software_mode else 12) and light.position.distance_squared_to(hero.position) < 28 * 28
	footstep_timer -= dt
	if footstep_timer <= 0 and hero.is_on_floor() and Vector2(hero.velocity.x, hero.velocity.z).length() > 0.5:
		audio("step")
		footstep_timer = 0.32 if hero.velocity.length() > 5 else 0.48
	mana = minf(max_mana(), mana + dt * 3)
	hero.hp = minf(hero.max_hp, hero.hp + dt * stats.VIT * 0.025)
	for key in cooldowns:
		cooldowns[key] = maxf(0, cooldowns[key] - dt)
	if flurry_hits > 0:
		flurry_timer -= dt
		if flurry_timer <= 0:
			flurry_hits -= 1
			flurry_timer = 0.15
			hero.strike(0.45, 3.2, false, "Flurry")
	shake = maxf(0, shake - dt)
	var focus: Vector3 = hero.global_position + Vector3(0, 1.6, 0)
	var offset := Vector3(0, 0, camera_distance).rotated(Vector3.RIGHT, camera_pitch).rotated(Vector3.UP, camera_yaw)
	var desired := camera_destination(focus, offset)
	if desired.distance_to(focus) < camera.global_position.distance_to(focus):
		camera.global_position = desired
	else:
		camera.global_position = camera.global_position.lerp(desired, minf(1, dt * 12))
	camera.look_at(focus)
	if shake > 0:
		camera.h_offset = rng.randf_range(-shake, shake)
	else:
		camera.h_offset = 0
	lock_marker.visible = is_instance_valid(locked) and not locked.dead
	if lock_marker.visible:
		lock_marker.global_position = locked.global_position + Vector3(0, 3, 0)
	toast_timer = maxf(0, toast_timer - dt)
	update_room_title(dt)
	message.visible = false
	hud.text = "KAELA VOSS  /  LV.%d     GOLD %d\nHP %d / %d     MANA %d / %d\nFURY %d%%     XP %d / %d\n%s  ·  Potions %d / %d\nQ %.1f  R %.1f  F %.1f  X %s\n[I] Stats   [Esc] Pause" % [level, gold, hero.hp, hero.max_hp, mana, max_mana(), fury, experience, xp_required(), WEAPONS[weapon], potions, mana_potions, cooldowns.Q, cooldowns.R, cooldowns.F, "READY" if fury >= 100 else str(int(fury)) + "%"]
	boss_bar.hide()
	boss_title.hide()
	hud_bars[0].max_value = hero.max_hp
	hud_bars[0].value = hero.hp
	hud_bars[1].max_value = max_mana()
	hud_bars[1].value = mana
	hud_bars[2].max_value = 100
	hud_bars[2].value = fury
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.boss and not enemy.dead and hero.global_position.distance_to(enemy.global_position) < 20:
			boss_bar.show()
			boss_title.show()
			boss_bar.max_value = enemy.max_hp
			boss_bar.value = enemy.hp
			boss_title.text = enemy.title
			if not boss_music:
				play_music("boss")
				audio("warden_enter" if stage == 1 else "vharok_enter")
				boss_music = true
	prompt.text = interaction_hint()
	prompt.modulate.a = 1.0 if prompt.text.begins_with("[") else 0.45

func update_room_title(dt: float) -> void:
	room_title_timer = maxf(0.0, room_title_timer - dt)
	if stage > 0 and has_meta("floor_rooms"):
		var rooms: Array = get_meta("floor_rooms")
		for index in range(rooms.size()):
			var data: Dictionary = rooms[index]
			var d: Vector3 = hero.global_position - data.center
			if absf(d.x) < data.width * 2.0 and absf(d.z) < data.depth * 2.0:
				if index != current_room:
					current_room = index
					room_title.text = String(data.title).to_upper()
					room_title_timer = 3.0
				break
	room_title.visible = room_title_timer > 0.0 and not boss_title.visible
	room_title.modulate.a = clampf(room_title_timer / 1.2, 0.0, 1.0) * clampf((3.0 - room_title_timer) / 0.4, 0.0, 1.0)

func elapsed_flicker(dt: float) -> void:
	elapsed += dt
	for entry in flicker_lights:
		if is_instance_valid(entry.light):
			var t := elapsed * 9.0 + float(entry.phase)
			entry.light.light_energy = float(entry.base) * (0.82 + 0.12 * sin(t) + 0.08 * sin(t * 2.7 + 1.3))

func camera_destination(focus: Vector3, offset: Vector3) -> Vector3:
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.4
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, focus)
	query.motion = offset
	query.collision_mask = 1
	var motion := get_world_3d().direct_space_state.cast_motion(query)
	return focus + offset * maxf(0.0, motion[0] - 0.03)

func interaction_hint() -> String:
	if stage == 0:
		return "[E] Enter the Ashen Spire" if hero.position.distance_to(Vector3(0, 0, -8)) < 4 else "Approach the violet gate  ·  WASD move  /  Shift sprint"
	if hero.position.distance_to(merchant_position) < 3:
		return "[E] Soul Merchant / Save checkpoint"
	for index in range(chest_positions.size()):
		if index not in collected_chests and hero.position.distance_to(chest_positions[index]) < 2.5:
			return "[E] Open chest"
	if hero.position.distance_to(exit_position) < 4:
		return "[E] Ascend" if boss_dead() else "The boss seals these stairs"
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.dead and enemy.corpse_time > 0 and hero.position.distance_to(enemy.position) < 3:
			return "[G] Bind fresh corpse"
	return "Explore the halls  ·  Tab lock-on  /  E interact"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if modal and is_instance_valid(hero):
			resume()
		elif not modal:
			show_pause()
		return
	if modal or not is_instance_valid(hero) or hero.dead or transitioning:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * 0.003
		camera_pitch = clampf(camera_pitch - event.relative.y * 0.002, -1.1, -0.18)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and hero.attack_cooldown <= 0:
			if hero.is_in_air:
				hero.attack_cooldown = 0.4
				hero.play_action("Attack", 0.45)
				hero.strike(1.4, 3.2, false)
				hero.velocity.y = maxf(hero.velocity.y, 2.0)
			else:
				hero.combo = (hero.combo + 1) % 4
				hero.attack_cooldown = 0.33 / (1 + stats.AGI * 0.01)
				hero.strike(1.8 if hero.combo == 0 else 1.0, 3.0, hero.combo == 0)
				if weapon == 3 and hero.combo == 0:
					hero.strike(1.5, 5.0, true)
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				if hero.is_in_air:
					hero.air_slam = true
					hero.play_action("Heavy", 0.8)
				else:
					heavy_start = Time.get_ticks_msec()
			elif heavy_start > 0 and hero.attack_cooldown <= 0:
				var charge := clampf((Time.get_ticks_msec() - heavy_start) / 1000.0, 0.0, 1.5)
				hero.strike(1.5 + charge, 3.4, false, "Heavy")
				hero.attack_cooldown = 0.8
				shake = 0.2
				heavy_start = 0
	if event is InputEventKey:
		if event.physical_keycode == KEY_SHIFT:
			if event.pressed and not event.echo:
				shift_press_time = Time.get_ticks_msec() / 1000.0
				is_sprinting = true
			elif not event.pressed:
				var held := (Time.get_ticks_msec() / 1000.0) - shift_press_time
				is_sprinting = false
				# Tap Shift (< 0.22s) triggers dodge
				if held < 0.22 and cooldowns.dodge <= 0:
					hero.dodge_time = 0.32
					hero.invulnerable = 0.45
					hero.attack_time = 0.38
					flurry_hits = 0
					hero.play_action("Dodge", 0.38)
					cooldowns.dodge = maxf(0.45, 1.2 - stats.AGI * 0.01)
					audio("dodge")
		elif event.pressed and not event.echo:
			match event.physical_keycode:
				KEY_E: interact()
				KEY_TAB:
					locked = nearest_enemy(hero.position, 15 + stats.SENSE * 0.2)
				KEY_SPACE:
					if hero.is_on_floor():
						hero.velocity.y = 11.5
						hero.play_action("Jump_Start", 0.35)
						audio("dodge")
				KEY_Z:
					if shadows.size() > 0:
						selected_shadow_idx = (selected_shadow_idx + 1) % shadows.size()
						var s = shadows[selected_shadow_idx]
						toast("Targeting: " + s.title.replace(" · Bound", ""))
				KEY_Q: skill("Q")
				KEY_R: skill("R")
				KEY_F: skill("F")
				KEY_X: skill("X")
				KEY_G: bind_corpse()
				KEY_I: show_stats()
				KEY_H:
					if potions > 0 and hero.hp < hero.max_hp:
						potions -= 1
						hero.hp = minf(hero.max_hp, hero.hp + 150)
						audio("potion")
				KEY_J:
					if mana_potions > 0 and mana < max_mana():
						mana_potions -= 1
						mana = minf(max_mana(), mana + 120)
				KEY_1:
					command = "Follow"
					for s in shadows:
						if is_instance_valid(s):
							s.target = null
				KEY_2:
					var now := Time.get_ticks_msec() / 1000.0
					var is_double_tap: bool = (now - last_attack_cmd_time < 0.35)
					last_attack_cmd_time = now
					command = "Attack"
					if is_instance_valid(locked) and not locked.dead:
						if is_double_tap:
							toast("Shadow Legion: Focus Locked Target!")
							for s in shadows:
								if is_instance_valid(s):
									s.target = locked
						else:
							if shadows.size() > 0:
								var chosen = shadows[clampi(selected_shadow_idx, 0, shadows.size() - 1)]
								if is_instance_valid(chosen):
									chosen.target = locked
									toast(chosen.title.replace(" · Bound", "") + " -> Locked Target")
					else:
						toast("Shadow Legion: Attack!")
				KEY_3: command = "Guard"

func skill(key: String) -> bool:
	var cost: float = {"Q":20, "R":35, "F":10, "X":0}[key]
	if cooldowns[key] > 0 or mana < cost or (key == "X" and fury < 100):
		toast("Not ready", 0.9)
		return false
	if key == "Q" and (not is_instance_valid(locked) or locked.dead):
		toast("Lock a target first [Tab]")
		return false
	mana -= cost
	audio({"Q":"shadow_step", "R":"fang_flurry", "F":"dagger_throw", "X":"umbral_rend"}[key])
	cooldowns[key] = {"Q":6.0, "R":12.0, "F":4.0, "X":1.0}[key]
	var power: float = 1 + stats.INT * 0.02
	match key:
		"Q":
			var destination: Vector3 = locked.position - locked.visual.basis.z * 1.2
			var query := PhysicsRayQueryParameters3D.create(hero.position + Vector3.UP, destination + Vector3.UP, 1)
			if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				hero.position = destination
				hero.visual.rotation.y = locked.visual.rotation.y
				hero.strike(2 * power, 3.0, true, "Step")
				hero.invulnerable = 0.5
		"R":
			flurry_hits = 8
			flurry_timer = 0
		"F":
			hero.play_action("Throw", 0.48)
			var enemy := nearest_enemy(hero.position, 14)
			if enemy:
				projectile(hero, enemy, hero.damage * 1.6 * power)
		"X":
			fury = 0
			hero.invulnerable = 1
			hero.strike(6 * power, 7.0, true, "Rend")
			burst(hero.position, Color("b387ff"), 7)
	return true

func interact() -> void:
	if stage == 0:
		if hero.position.distance_to(Vector3(0, 0, -8)) < 4 and not transitioning:
			open_gate()
		return
	if hero.position.distance_to(merchant_position) < 3:
		save_game()
		audio("merchant")
		show_shop()
		return
	for index in range(chest_positions.size()):
		if index not in collected_chests and hero.position.distance_to(chest_positions[index]) < 2.5:
			collected_chests.append(index)
			var coins := rng.randi_range(75, 140)
			gold += coins
			potions += 1
			toast("Chest: +%d gold / +1 health potion" % coins)
			audio("coin")
			return
	if hero.position.distance_to(exit_position) < 4 and boss_dead():
		if stage == 1:
			transition_to(2)
		else:
			victory()

func open_gate() -> void:
	transitioning = true
	door_open = true
	audio("door")
	var tween := create_tween().set_parallel(true)
	tween.tween_property(door_left, "position:x", door_left.position.x - 3.5, 2)
	tween.tween_property(door_right, "position:x", door_right.position.x + 3.5, 2)
	burst(Vector3(0, 2, -10), Color("d1a9ff"), 5)
	await tween.finished
	transition_to(1)

func transition_to(number: int) -> void:
	transitioning = true
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.6)
	await tween.finished
	load_stage(number)
	create_tween().tween_property(fade, "color:a", 0.0, 0.8)

func boss_dead() -> bool:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.boss and not enemy.dead:
			return false
	return true

func enemy_killed(enemy: Node3D, attacker: Node3D) -> void:
	kills += 1
	var reward := 300 if enemy.kind == "warden" else (0 if enemy.kind == "vharok" else rng.randi_range(6, 10) if enemy.kind == "imp" else rng.randi_range(20, 28))
	gold += reward
	var reward_xp := 500 if enemy.boss else (68 if stage == 2 else 36)
	gain_xp(reward_xp)
	if is_instance_valid(attacker) and attacker.kind == "shadow":
		attacker.xp += reward_xp
	for ally in shadows:
		ally.xp += reward_xp / 4
		if ally.xp >= ally.level * 100:
			ally.xp = 0
			ally.level += 1
			ally.max_hp *= 1.08
			ally.damage *= 1.08
			ally.hp = ally.max_hp
	burst(enemy.position, Color("a66cf2"), 1)
	audio("coin")
	if enemy.boss:
		toast("Floor cleared. The stairs are open.", 6)
		audio("floor_clear")

func xp_required() -> int:
	return level * 65 + 35

func gain_xp(amount: int) -> void:
	experience += amount
	while experience >= xp_required():
		experience -= xp_required()
		level += 1
		points += 5
		hero.hp = hero.max_hp
		mana = max_mana()
		toast("LEVEL UP  /  +5 stat points [I]")
		audio("level_up")
		audio("level_chime")

func bind_corpse(forced_roll := -1.0) -> bool:
	if shadows.size() >= 3 + ember_buys:
		toast("Shadow slots full")
		return false
	for enemy in enemies:
		if not is_instance_valid(enemy) or not enemy.dead or enemy.corpse_time <= 0 or enemy.kind == "vharok" or hero.position.distance_to(enemy.position) > 3:
			continue
		enemy.corpse_time = 0
		enemy.visual.hide()
		var chance: float = (0.10 if enemy.boss else 0.30) + stats.INT * 0.015 - (0.1 if enemy.kind == "ghoul" else 0.0)
		var roll := rng.randf() if forced_roll < 0 else forced_roll
		burst(enemy.position, Color("a468ec"), 2)
		bind_smoke(enemy.position)
		if roll < clampf(chance, 0.05, 0.95):
			spawn_shadow(enemy.title + " · Bound", enemy.position, 1, enemy.kind)
			toast("Bind succeeded.")
			audio("bind_success")
			audio("shadow_rise")
			return true
		toast("Bind failed.")
		audio("bind_fail")
		return false
	toast("No fresh bindable corpse nearby")
	return false

func equip_weapon() -> void:
	hero.damage = hero_damage()
	preload("res://scripts/character_details.gd").equip_daggers(hero.visual, "res://assets/props/" + WEAPON_IDS[weapon] + ".glb")

func show_shop() -> void:
	clear_panel("SOUL MERCHANT  /  %d GOLD" % gold)
	text_line("Checkpoint saved. Trade wisely, hunter.")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	panel_box.add_child(grid)
	for index in range(1, 7):
		var card := PanelContainer.new()
		card.name = "ShopCard%d" % index
		card.custom_minimum_size = Vector2(308, 112)
		grid.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)
		var icon := TextureRect.new()
		icon.name = "ItemIcon%d" % index
		var item_id: String = WEAPON_IDS[index] if index <= 3 else ["health_potion", "mana_potion", "shadow_ember"][index - 4]
		icon.texture = load("res://assets/icons/" + item_id + ".png")
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(72, 90)
		row.add_child(icon)
		var details := VBoxContainer.new()
		row.add_child(details)
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 15)
		label.text = (WEAPONS[index] + "\n%d DMG · %.2f speed\n" % [[10, 18, 26, 35][index], [1.0, 1.05, 1.15, 1.0][index]] + ["", "10% lifesteal", "3s critical bleed", "4th-hit shockwave"][index]) if index <= 3 else ["Health potion\nRestore 55% HP", "Mana potion\nRestore 60% mana", "Shadow Ember\n+1 slot (%d/2 bought)" % ember_buys][index - 4]
		details.add_child(label)
		var purchase := Button.new()
		purchase.text = "Equip" if index <= 3 and index in owned else "Buy · %d gold" % PRICES[index]
		purchase.disabled = (index not in owned and gold < PRICES[index]) or (index == 6 and ember_buys >= 2)
		purchase.pressed.connect(buy.bind(index))
		details.add_child(purchase)
	button("Leave", resume)

func buy(index: int) -> bool:
	if index < 1 or index > 6:
		return false
	if index <= 3 and index in owned:
		weapon = index
		equip_weapon()
		show_shop()
		return true
	if gold < PRICES[index] or (index == 6 and ember_buys >= 2):
		return false
	gold -= PRICES[index]
	if index <= 3:
		owned.append(index)
		weapon = index
		equip_weapon()
	elif index == 4:
		potions += 1
	elif index == 5:
		mana_potions += 1
	else:
		ember_buys += 1
	save_game()
	show_shop()
	return true

func show_stats() -> void:
	clear_panel("KAEL  /  LV.%d  /  %d POINTS" % [level, points])
	text_line("HP %.0f · Mana %.0f · Damage %.1f · Crit %.1f%% · Bind %.1f%%" % [max_health(), max_mana(), hero_damage(), crit_chance() * 100, (0.3 + stats.INT * 0.015) * 100])
	var row := HBoxContainer.new()
	panel_box.add_child(row)
	for key in stats:
		var control := Button.new()
		control.text = "%s %d [+]" % [key, stats[key]]
		control.disabled = points <= 0
		control.pressed.connect(spend_point.bind(key))
		row.add_child(control)
	text_line("SHADOWS  /  %d of %d slots  ·  Command: %s" % [shadows.size(), 3 + ember_buys, command])
	for ally in shadows:
		button("%s Lv.%d · HP %d · %s" % [ally.title, ally.level, ally.hp, "Returns in %ds" % ally.respawn_time if ally.dead else "Release"], release_shadow.bind(ally), ally == shadows[0])
	button("Close", resume)

func spend_point(key: String) -> void:
	if points <= 0 or not stats.has(key):
		return
	points -= 1
	stats[key] += 1
	hero.max_hp = max_health()
	hero.damage = hero_damage()
	hero.speed = 4.2 * (1 + stats.AGI * 0.01)
	show_stats()

func release_shadow(ally: Node3D) -> void:
	shadows.erase(ally)
	ally.queue_free()
	show_stats()

func show_pause() -> void:
	clear_panel("PAUSED")
	button("Resume", resume)
	button("Settings & Controls", show_settings)
	button("Return to Menu", show_menu)
	button("Quit", func(): get_tree().quit())

func save_path() -> String:
	return "user://ashen_test_save.json" if has_meta("test_run") else "user://ashen_save.json"

func save_game() -> void:
	var party := []
	for ally in shadows:
		party.append({"name":ally.title, "level":ally.level, "look":ally.look})
	var data := {"version":1, "stage":stage, "gold":gold, "xp":experience, "level":level, "points":points, "stats":stats, "weapon":weapon, "owned":owned, "embers":ember_buys, "potions":potions, "mana_potions":mana_potions, "kills":kills, "elapsed":elapsed, "party":party}
	var file := FileAccess.open(save_path(), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func load_game() -> void:
	var file := FileAccess.open(save_path(), FileAccess.READ)
	if not file:
		return
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or data.get("version") != 1:
		text_line("Checkpoint is invalid; start a new game.")
		return
	gold = int(data.gold)
	experience = int(data.xp)
	level = int(data.level)
	points = int(data.points)
	stats = data.stats
	weapon = clampi(int(data.weapon), 0, 3)
	owned = data.owned
	ember_buys = clampi(int(data.embers), 0, 2)
	potions = int(data.potions)
	mana_potions = int(data.mana_potions)
	kills = int(data.kills)
	elapsed = float(data.elapsed)
	load_stage(clampi(int(data.stage), 1, 2))
	hero.position = merchant_position + Vector3(0, 0.2, 2)
	mana = max_mana()
	for ally in shadows:
		ally.queue_free()
	shadows.clear()
	for entry in data.party:
		spawn_shadow(entry.name, hero.position + SHADOW_SLOTS[shadows.size() % SHADOW_SLOTS.size()], int(entry.level), str(entry.get("look", "")))
	if shadows.is_empty():
		spawn_shadow("Ser Vael", hero.position + Vector3(2, 0, 1))

func defeat() -> void:
	clear_panel("THE SPIRE REMEMBERS")
	text_line("Kaela has fallen. Return to your last merchant checkpoint.")
	button("Continue", load_game, not FileAccess.file_exists(save_path()))
	button("New Game", new_game)
	button("Main Menu", show_menu)

func victory() -> void:
	boss_bar.hide()
	boss_title.hide()
	clear_panel("FLOOR 2 CLEARED — TO BE CONTINUED")
	text_line("Vharok has fallen. The Ashen Spire reaches higher.\n\nTime %d:%02d · Kills %d · Level %d · Gold %d\nShadows in your legion: %d · Dagger: %s" % [int(elapsed) / 60, int(elapsed) % 60, kills, level, gold, shadows.size(), WEAPONS[weapon]])
	audio("floor_clear")
	button("Main Menu", show_menu)
	button("Quit", func(): get_tree().quit())
	print("VICTORY_REACHED")

func toast(text: String, duration := 1.6) -> void:
	message.text = text
	toast_timer = duration

func burst(at: Vector3, color: Color, radius: float) -> void:
	var effect := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.75
	mesh.outer_radius = radius
	mesh.rings = 16
	mesh.ring_segments = 8
	effect.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	effect.material_override = mat
	effect.position = at + Vector3(0, 0.2, 0)
	world.add_child(effect)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(effect, "scale", Vector3(1.3, 0.2, 1.3), 0.25)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.3)
	tween.finished.connect(effect.queue_free)

func damage_number(at: Vector3, amount: int, critical: bool) -> void:
	var number := Label3D.new()
	number.text = str(amount) + ("!" if critical else "")
	number.position = at
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.font_size = 50 if critical else 34
	number.pixel_size = 0.008
	number.modulate = Color("ffd179") if critical else Color("e0c2ec")
	world.add_child(number)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(number, "position:y", at.y + 1.5, 0.7)
	tween.tween_property(number, "modulate:a", 0, 0.7)
	tween.finished.connect(number.queue_free)

func projectile(source: Node3D, destination: Node3D, power := -1.0) -> void:
	var orb := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	orb.mesh = mesh
	orb.position = source.position + Vector3.UP
	world.add_child(orb)
	var tween := orb.create_tween()
	tween.tween_property(orb, "position", destination.position + Vector3.UP, 0.3)
	tween.finished.connect(func():
		if is_instance_valid(destination) and not destination.dead and is_instance_valid(source):
			destination.hurt(source.damage if power < 0 else power, source)
		if is_instance_valid(orb):
			orb.queue_free())

func bleed(enemy: Node3D, amount: float) -> void:
	for i in range(3):
		await get_tree().create_timer(1.0).timeout
		if not is_instance_valid(enemy) or enemy.dead:
			return
		enemy.hurt(amount, hero)

func hit_sparks(at: Vector3, critical := false) -> void:
	var sparks := CPUParticles3D.new()
	sparks.position = at
	sparks.emitting = true
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 26 if critical else 14
	sparks.lifetime = 0.45
	sparks.direction = Vector3.UP
	sparks.spread = 180
	sparks.gravity = Vector3(0, -6, 0)
	sparks.initial_velocity_min = 2.5
	sparks.initial_velocity_max = 6.0
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 0.9, 0.45, 1) if critical else Color(1, 0.62, 0.2, 1), Color(1, 0.2, 0.02, 0)])
	sparks.color_ramp = ramp
	sparks.mesh = glow_quad(0.14)
	world.add_child(sparks)
	sparks.finished.connect(sparks.queue_free)

func smoke_burst(at: Vector3, color: Color, radius := 1.4) -> void:
	var smoke := CPUParticles3D.new()
	smoke.position = at + Vector3(0, 0.6, 0)
	smoke.emitting = true
	smoke.one_shot = true
	smoke.explosiveness = 0.9
	smoke.amount = 36
	smoke.lifetime = 0.9
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = radius * 0.35
	smoke.direction = Vector3.UP
	smoke.spread = 90
	smoke.gravity = Vector3(0, 0.8, 0)
	smoke.initial_velocity_min = radius
	smoke.initial_velocity_max = radius * 2.0
	smoke.scale_amount_min = 3.0
	smoke.scale_amount_max = 6.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(color, 0.55), Color(color.darkened(0.6), 0.0)])
	smoke.color_ramp = ramp
	smoke.mesh = glow_quad(0.3)
	world.add_child(smoke)
	smoke.finished.connect(smoke.queue_free)

func slash_trail(from: Vector3, forward: Vector3, color: Color, reach := 2.8, wide := false) -> void:
	var trail := MeshInstance3D.new()
	var arc := TorusMesh.new()
	arc.inner_radius = reach * 0.78
	arc.outer_radius = reach
	arc.rings = 24
	arc.ring_segments = 6
	trail.mesh = arc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.lightened(0.3), 1.0)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 6.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail.material_override = mat
	trail.position = from + Vector3(0, 1.1, 0) + forward * 0.4
	trail.rotation = Vector3(deg_to_rad(80) if wide else deg_to_rad(35), atan2(forward.x, forward.z), randf_range(-0.5, 0.5))
	trail.scale = Vector3(0.9, 0.7, 0.9)
	world.add_child(trail)
	var tween := trail.create_tween().set_parallel(true)
	tween.tween_property(trail, "scale", Vector3(1.15, 0.2, 1.15), 0.32)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.26)
	tween.tween_property(mat, "emission_energy_multiplier", 0.0, 0.26)
	tween.chain().tween_callback(trail.queue_free)

func weapon_color() -> Color:
	return [Color("c7a3ff"), Color("ff4a52"), Color("55d6ff"), Color("ff9a2e")][weapon]

func bind_smoke(at: Vector3) -> void:
	smoke_burst(at, Color("8a4bff"), 1.8)

func ignite_edges() -> void:
	var center: Vector3 = get_meta("arena_center", Vector3.ZERO)
	for x in [-18, 18]:
		particles(center + Vector3(x, 0.1, 0), Color("ff6a28"), Vector3(0.6, 0, 11), Vector3(0, 2.4, 0), 140)
		var wall_light := OmniLight3D.new()
		wall_light.position = center + Vector3(x * 0.9, 2.2, 0)
		wall_light.light_color = Color("ff5a1a")
		wall_light.light_energy = 5.5
		wall_light.omni_range = 14
		world.add_child(wall_light)
		flicker_lights.append({"light":wall_light, "base":5.5, "phase":rng.randf() * 10.0})
	for z in [-9, -3, 3, 9]:
		for x in [-17, 17]:
			var column := CPUParticles3D.new()
			column.position = center + Vector3(x, 0.2, z)
			column.amount = 28
			column.lifetime = 1.0
			column.direction = Vector3.UP
			column.spread = 8
			column.gravity = Vector3(0, 2.2, 0)
			column.initial_velocity_min = 1.0
			column.initial_velocity_max = 2.6
			column.scale_amount_min = 1.5
			column.scale_amount_max = 3.5
			var ramp := Gradient.new()
			ramp.colors = PackedColorArray([Color(1, 0.7, 0.2, 0.85), Color(0.9, 0.12, 0.02, 0.0)])
			column.color_ramp = ramp
			column.mesh = glow_quad(0.5)
			world.add_child(column)
	burst(center, Color("ff5a1a"), 14.0)
	shake = 0.5

func audio(id: String) -> void:
	var path := "res://assets/audio/voice/" + id + ".mp3"
	var player := voice_player
	if not ResourceLoader.exists(path):
		path = "res://assets/audio/sfx/" + id + ".mp3"
		if not ResourceLoader.exists(path) or get_tree().get_nodes_in_group("active_sfx").size() >= 12:
			return
		player = AudioStreamPlayer.new()
		add_child(player)
		player.add_to_group("active_sfx")
		player.volume_db = -20 if id == "step" else -8
		player.finished.connect(player.queue_free)
	if ResourceLoader.exists(path):
		player.stream = load(path)
		player.play()

func play_music(id: String) -> void:
	var track: String = {"plaza":"plaza", "floor":"floor_battle", "boss":"boss_epic"}.get(id, id)
	var path := "res://assets/audio/music/" + track + ".ogg"
	if not ResourceLoader.exists(path):
		return
	var outgoing := music_player
	music_player = AudioStreamPlayer.new()
	add_child(music_player)
	music_player.stream = load(path)
	music_player.stream.loop = true
	music_player.pitch_scale = 1.0
	music_player.volume_db = -60.0
	music_player.play()
	var crossfade := create_tween().set_parallel(true)
	crossfade.tween_property(music_player, "volume_db", -16.0, 1.2)
	if is_instance_valid(outgoing):
		crossfade.tween_property(outgoing, "volume_db", -60.0, 1.2)
		crossfade.finished.connect(outgoing.queue_free)

func stop_audio() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null

func _exit_tree() -> void:
	stop_audio()

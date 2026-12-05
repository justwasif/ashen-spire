extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(900, 1100)
	var studio := Node3D.new()
	root.add_child(studio)
	var env := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("14141f")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("d8dbe6")
	settings.ambient_light_energy = 1.0
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = settings
	studio.add_child(env)
	for data in [[Vector3(-30, -30, 0), Color("ffffff"), 2.2], [Vector3(-12, 150, 0), Color("cfd3de"), 1.1], [Vector3(-8, 40, 0), Color("e6e6ea"), 0.6]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = data[0]
		light.light_color = data[1]
		light.light_energy = data[2]
		studio.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 30
	studio.add_child(camera)
	camera.make_current()
	var details := preload("res://scripts/character_details.gd")
	var kaela: Node3D = load("res://assets/models/kaela.glb").instantiate()
	studio.add_child(kaela)
	details.apply_cel_shading(kaela)
	details.equip_daggers(kaela, "res://assets/props/rusted_kris.glb")
	var player := kaela.find_child("AnimationPlayer", true, false) as AnimationPlayer
	player.play("Idle")
	player.seek(0.45, true)
	player.pause()
	var views := [
		["front", 0, Vector3(0, 0.9, 0), 4.6],
		["side", 90, Vector3(0, 0.9, 0), 4.6],
		["back", 180, Vector3(0, 0.9, 0), 4.6],
		["face", 0, Vector3(0, 1.38, 0), 1.0],
		["kris-closeup", 20, Vector3(0, 1.0, 0), 1.7],
	]
	for view in views:
		kaela.rotation_degrees.y = view[1]
		camera.position = view[2] + Vector3(0.0, 0.1, view[3])
		camera.look_at(view[2])
		for i in 8:
			await process_frame
		var path := "res://mel-images/kaela-%s.png" % view[0]
		var image := root.get_texture().get_image()
		if image == null or image.get_width() == 0:
			push_error("empty viewport at " + path)
			quit(1)
			return
		assert(image.save_png(path) == OK)
		print("CAPTURE ", path)
	quit()

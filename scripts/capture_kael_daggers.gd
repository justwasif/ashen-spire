extends SceneTree

const DAGGERS := ["rusted_kris", "fang_of_the_hollow", "nightglass_edge", "vowbreaker"]
const ANGLES := [0, 60, 120, 180, 240, 300]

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

	print("CAPTURE loading kael")
	var kael: Node3D = load("res://assets/models/kael.glb").instantiate()
	studio.add_child(kael)
	details.apply_cel_shading(kael)
	details.equip_daggers(kael, "res://assets/props/vowbreaker.glb")
	var player := kael.find_child("AnimationPlayer", true, false) as AnimationPlayer
	player.play("Idle")
	player.seek(0.45, true)
	player.pause()
	print("CAPTURE kael ready")
	for view in [["full", Vector3(0, 0.9, 0), 4.6], ["close", Vector3(0, 1.58, 0), 1.25]]:
		for angle in ANGLES:
			kael.rotation_degrees.y = angle
			camera.position = view[1] + Vector3(0.0, 0.1, view[2])
			camera.look_at(view[1])
			for i in 8:
				await process_frame
			var path := "res://mel-images/kael-turntable-%s-%03d.png" % [view[0], angle]
			var image := root.get_texture().get_image()
			if image == null or image.get_width() == 0:
				push_error("empty viewport at " + path)
				quit(1)
				return
			assert(image.save_png(path) == OK)
			print("CAPTURE ", path)
	kael.free()

	for id in DAGGERS:
		var dagger: Node3D = load("res://assets/props/" + id + ".glb").instantiate()
		studio.add_child(dagger)
		dagger.rotation_degrees.z = -90
		dagger.position = Vector3(0.0, 0.0, 0.0)
		for angle in ANGLES:
			dagger.rotation_degrees.y = angle
			camera.position = Vector3(0, 0.02, 0.95)
			camera.look_at(Vector3(0.0, 0.0, 0.0))
			for i in 8:
				await process_frame
			var path := "res://mel-images/dagger-%s-%03d.png" % [id, angle]
			assert(root.get_texture().get_image().save_png(path) == OK)
			print("CAPTURE ", path)
		dagger.free()
	quit()

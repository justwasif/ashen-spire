extends SceneTree

const MODELS := ["kaela", "ser_vael", "imp", "ghoul", "archer", "hound", "warden", "vharok"]
const TITLES := ["KAEL VOSS", "SER VAEL · THE ASHEN KNIGHT", "HOLLOW IMP", "ASH GHOUL", "CINDER ARCHER", "FLAME HOUND", "THE HORNED WARDEN", "VHAROK · LORD OF THE EMBER CHAPEL"]

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var prefix := "upgrade-"
	if "baseline" in OS.get_cmdline_user_args():
		prefix = "baseline-"
	root.size = Vector2i(1100, 1100)
	var studio := Node3D.new()
	root.add_child(studio)
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("10121d")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("b4bbd2")
	settings.ambient_light_energy = 0.65
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = settings
	studio.add_child(environment)
	for data in [[Vector3(-30, -30, 0), Color("c6d6ed"), 1.8], [Vector3(-15, 130, 0), Color("9974e8"), 1.25], [Vector3(-10, 40, 0), Color("eab385"), 0.7]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = data[0]
		light.light_color = data[1]
		light.light_energy = data[2]
		studio.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 33
	studio.add_child(camera)
	camera.make_current()
	var canvas := CanvasLayer.new()
	root.add_child(canvas)
	var heading := Label.new()
	heading.position = Vector2(32, 28)
	heading.add_theme_font_size_override("font_size", 28)
	heading.modulate = Color("ddc5ff")
	canvas.add_child(heading)
	for index in MODELS.size():
		var id: String = MODELS[index]
		var model: Node3D = load("res://assets/models/" + id + ".glb").instantiate()
		studio.add_child(model)
		if prefix == "upgrade-":
			if id == "kaela":
				preload("res://scripts/character_details.gd").equip_daggers(model, "res://assets/props/rusted_kris.glb")
			if id in ["ser_vael", "vharok"]:
				preload("res://scripts/character_details.gd").add_sword_aura(model, id == "vharok")
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		player.play("Idle")
		player.seek(0.45, true)
		player.pause()
		await process_frame
		var height := 1.95
		if id == "imp": height = 1.7
		if id == "ghoul": height = 2.65
		if id == "hound": height = 1.7
		if id == "warden": height = 4.5
		if id == "vharok": height = 5.1
		var target := Vector3(0, height * 0.48, 0)
		camera.position = target + Vector3(height * 0.7, height * 0.16, height * 1.95)
		camera.look_at(target)
		heading.text = TITLES[index]
		for frame in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		var path := "res://mel-images/" + prefix + id + ".png"
		assert(root.get_texture().get_image().save_png(path) == OK)
		print("CAPTURE ", path)
		model.free()
	canvas.free()
	studio.free()
	quit()

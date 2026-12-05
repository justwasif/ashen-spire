extends SceneTree

func _initialize() -> void:
	call_deferred("render_icons")

func render_icons() -> void:
	for item in ["rusted_kris", "fang_of_the_hollow", "nightglass_edge", "vowbreaker", "health_potion", "mana_potion", "shadow_ember"]:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(192, 192)
		viewport.own_world_3d = true
		viewport.transparent_bg = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var model: Node3D = load("res://assets/props/" + item + ".glb").instantiate()
		viewport.add_child(model)
		var bounds := AABB()
		var first := true
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = model.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
		var target := bounds.get_center()
		var extent := bounds.size.length()
		var camera := Camera3D.new()
		viewport.add_child(camera)
		camera.position = target + Vector3(0.45, 0.2, 1.4) * extent
		camera.look_at(target)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = extent * 1.25
		camera.make_current()
		var environment := WorldEnvironment.new()
		var settings := Environment.new()
		settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		settings.ambient_light_color = Color("bac4dd")
		settings.ambient_light_energy = 0.7
		environment.environment = settings
		viewport.add_child(environment)
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-35, -25, 0)
		light.light_energy = 1.5
		viewport.add_child(light)
		for frame in range(4):
			await process_frame
			await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		assert(image.get_used_rect().size.x > 0, "Empty shop render: " + item)
		assert(image.save_png("res://assets/icons/" + item + ".png") == OK)
		viewport.free()
	print("PASS: rendered seven textured Blockbench item icons")
	quit()

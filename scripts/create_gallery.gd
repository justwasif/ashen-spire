extends SceneTree

func _initialize() -> void:
	var root := Node3D.new()
	root.name = "AnimationGallery"
	root.set_script(load("res://scripts/animation_gallery.gd"))
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("10121f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a4add5")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	root.add_child(env_node)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, -30, 0)
	key.light_energy = 1.8
	key.shadow_enabled = true
	root.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 140, 0)
	fill.light_color = Color("9264ef")
	fill.light_energy = 0.8
	root.add_child(fill)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 7, 13)
	camera.rotation_degrees.x = -25
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.5
	camera.current = true
	root.add_child(camera)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 25)
	ground.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("171b2c")
	floor_mat.roughness = 0.85
	ground.material_override = floor_mat
	root.add_child(ground)
	for row in range(2):
		var model_path: String = ["kaela", "ser_vael"][row]
		for col in range(4):
			var clip: String = ["Idle", "Run", "Attack", "Death"][col]
			var pos := Vector3((col - 1.5) * 3.1, 0, 2.2 - row * 4.3)
			var actor: Node3D = load("res://assets/models/" + model_path + ".glb").instantiate()
			actor.name = model_path + "_" + clip
			actor.position = pos
			actor.set_meta("clip", clip)
			actor.add_to_group("gallery_actor", true)
			root.add_child(actor)
			var plinth := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 1.15
			mesh.bottom_radius = 1.2
			mesh.height = 0.12
			plinth.mesh = mesh
			plinth.position = pos - Vector3(0, 0.06, 0)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("29263d")
			plinth.material_override = mat
			root.add_child(plinth)
			var label := Label3D.new()
			label.text = ("KAEL VOSS" if row == 0 else "SER VAEL") + "\n" + clip.to_upper()
			label.position = pos + Vector3(0, 2.45, 0)
			label.font_size = 50
			label.pixel_size = 0.005
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.modulate = Color("c8b5ee")
			root.add_child(label)
	var canvas := CanvasLayer.new()
	root.add_child(canvas)
	var title := Label.new()
	title.text = "ASHEN SPIRE  /  CHARACTER STUDIES\nCC0 humanoid motion · customised Blender costumes · in-place run preview"
	title.position = Vector2(30, 20)
	title.add_theme_font_size_override("font_size", 22)
	canvas.add_child(title)
	var help := Label.new()
	help.text = "SPACE  pause / resume       R  restart all clips       ESC  close gallery"
	help.position = Vector2(30, 665)
	canvas.add_child(help)
	for child in root.find_children("*", "", true, false):
		if child.owner == null:
			child.owner = root
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	assert(ResourceSaver.save(packed, "res://scenes/animation_gallery.tscn") == OK)
	print("Saved gallery with eight animated character instances")
	root.free()
	quit()
